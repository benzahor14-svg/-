"""Video downloader: paste a link, get a file."""
import ipaddress
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import uuid
from pathlib import Path
from urllib.parse import quote, urlparse

import imageio_ffmpeg
from fastapi import Body, FastAPI
from fastapi.responses import FileResponse, JSONResponse, StreamingResponse
from yt_dlp import YoutubeDL
from yt_dlp.utils import DownloadError

MAX_BYTES = int(os.environ.get("MAX_MB", "220")) * 1024 * 1024
PAGE = Path(__file__).parent / "index.html"
# Set by local.py: files are saved straight into the Downloads folder.
LOCAL = os.environ.get("LOCAL") == "1"
SAVE_TO = Path(os.environ.get("SAVE_TO") or Path.home() / "Downloads")
HEIGHTS = {"1080": 1080, "720": 720, "480": 480}

app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)


class UserError(Exception):
    """An error whose text is shown to the visitor."""


def check_url(url: str) -> str:
    url = url.strip()
    if "://" not in url:
        url = "https://" + url
    try:
        parsed = urlparse(url)
        host = parsed.hostname
    except ValueError:
        host = None
    if not host or parsed.scheme not in ("http", "https"):
        raise UserError("זה לא נראה כמו קישור. העתיקו את הכתובת המלאה של הסרטון.")
    # Keep visitors from using the server to reach private networks.
    try:
        addresses = {info[4][0] for info in socket.getaddrinfo(host, None)}
    except (socket.gaierror, UnicodeError):
        addresses = set()  # the download itself will report an unknown host
    if any(not ipaddress.ip_address(a.split("%")[0]).is_global for a in addresses):
        raise UserError("אי אפשר להוריד מהכתובת הזאת.")
    return url


def explain(error: Exception) -> str:
    text = str(error).lower()
    if "not a bot" in text or "429" in text:
        return "האתר חוסם כרגע הורדות מהשרת הזה. נסו שוב מאוחר יותר או סרטון מאתר אחר."
    if "unsupported url" in text or "no video" in text:
        return "לא מצאתי סרטון בקישור הזה. ודאו שזה קישור לסרטון עצמו."
    if "private" in text or "login" in text or "log in" in text or "sign in" in text or "cookies" in text:
        return "הסרטון פרטי או דורש התחברות, ולכן אי אפשר להוריד אותו."
    if "drm" in text:
        return "הסרטון מוגן מפני העתקה (DRM) ואי אפשר להוריד אותו."
    if "unavailable" in text or "404" in text or "removed" in text:
        return "הסרטון לא זמין. אולי הוא נמחק או שהקישור שגוי."
    return "ההורדה נכשלה. בדקו את הקישור ונסו שוב."


def fetch(url: str, quality: str, folder: str, hook=None) -> Path:
    """Try the fast parallel download first, then the plain one."""
    try:
        return fetch_once(url, quality, folder, hook, fast=True)
    except DownloadError as error:
        if "not a bot" in str(error).lower() or "unsupported url" in str(error).lower():
            raise
        print("fast download failed, retrying:", error, flush=True)
    for leftover in Path(folder).iterdir():
        leftover.unlink()
    return fetch_once(url, quality, folder, hook, fast=False)


def fetch_once(url: str, quality: str, folder: str, hook, fast: bool) -> Path:
    options = {
        "outtmpl": os.path.join(folder, "%(title).80B.%(ext)s"),
        "noplaylist": True,
        "playlist_items": "1",
        "quiet": True,
        "no_warnings": True,
        "noprogress": True,
        "cachedir": False,
        "socket_timeout": 20,
        "max_filesize": MAX_BYTES,
        "ffmpeg_location": imageio_ffmpeg.get_ffmpeg_exe(),
        "match_filter": lambda info, *, incomplete=False: (
            "live" if info.get("is_live") else None
        ),
    }
    if hook:
        options["progress_hooks"] = [hook]
    if fast:
        # "dashy" splits YouTube files into pieces that can download side by side.
        options["concurrent_fragment_downloads"] = 8
        options["extractor_args"] = {"youtube": {"formats": ["dashy"]}}
    try:
        import deno  # YouTube needs a JavaScript runtime

        options["js_runtimes"] = {"deno": {"path": deno.find_deno_bin()}}
    except (ImportError, FileNotFoundError):
        pass

    if quality == "mp3":
        options["format"] = "bestaudio/best"
        options["postprocessors"] = [
            {"key": "FFmpegExtractAudio", "preferredcodec": "mp3", "preferredquality": "192"}
        ]
    else:
        # H.264 + AAC in MP4 plays on every phone and computer.
        options["format"] = "bv*+ba/b"
        options["format_sort"] = [f"res:{HEIGHTS.get(quality, 1080)}", "vcodec:h264", "acodec:aac"]
        options["merge_output_format"] = "mp4"
        options["postprocessors"] = [{"key": "FFmpegVideoRemuxer", "preferedformat": "mp4"}]

    with YoutubeDL(options) as ydl:
        ydl.extract_info(url, download=True)
    files = [p for p in Path(folder).iterdir() if p.is_file() and p.suffix != ".part"]
    if not files:
        raise UserError(
            f"אי אפשר להוריד את הסרטון: הוא גדול מ-{MAX_BYTES // 1024 // 1024} מגה או שהוא שידור חי. נסו איכות נמוכה יותר."
        )
    return max(files, key=lambda p: p.stat().st_size)


@app.get("/api/download")
def download(url: str = "", quality: str = "1080", token: str = ""):
    """Errors come back as JSON; success sets a cookie so the page knows the file started."""
    folder = tempfile.mkdtemp(prefix="video-")
    try:
        path = fetch(check_url(url), quality, folder)
        size = path.stat().st_size
    except Exception as error:
        shutil.rmtree(folder, ignore_errors=True)
        if not isinstance(error, UserError):
            print("download failed:", type(error).__name__, error, flush=True)
        message = str(error) if isinstance(error, UserError) else explain(error)
        status = 400 if isinstance(error, (UserError, DownloadError)) else 500
        return JSONResponse({"error": message}, status_code=status)

    def stream():
        try:
            with path.open("rb") as file:
                while chunk := file.read(256 * 1024):
                    yield chunk
        finally:
            shutil.rmtree(folder, ignore_errors=True)

    mime = "audio/mpeg" if path.suffix == ".mp3" else "video/mp4"
    response = StreamingResponse(stream(), media_type=mime)
    response.headers["Content-Length"] = str(size)
    response.headers["Cache-Control"] = "no-store"
    response.headers["Content-Disposition"] = (
        f"attachment; filename=\"video{path.suffix}\"; filename*=UTF-8''{quote(path.name, safe='')}"
    )
    if re.fullmatch(r"[a-z0-9]{1,32}", token):
        response.set_cookie(f"dl_{token}", "1", max_age=120, path="/", samesite="lax")
    return response


jobs: dict[str, dict] = {}


def run_job(job: dict, url: str, quality: str) -> None:
    def hook(event):
        total = event.get("total_bytes") or event.get("total_bytes_estimate")
        done = event.get("downloaded_bytes") or 0
        video = (event.get("info_dict") or {}).get("vcodec") != "none"
        job.update(
            part="video" if video else "audio",
            percent=min(100, round(done * 100 / total)) if total else None,
            speed=event.get("speed"),
            state="finishing" if event["status"] == "finished" else "downloading",
        )

    folder = tempfile.mkdtemp(prefix="video-")
    try:
        path = fetch(check_url(url), quality, folder, hook)
        SAVE_TO.mkdir(parents=True, exist_ok=True)
        target, number = SAVE_TO / path.name, 1
        while target.exists():
            number += 1
            target = SAVE_TO / f"{path.stem} ({number}){path.suffix}"
        shutil.move(path, target)
        job.update(state="done", file=target.name)
    except UserError as error:
        job.update(state="error", error=str(error))
    except Exception as error:
        print("download failed:", type(error).__name__, error, flush=True)
        detail = re.sub(r"\x1b\[[0-9;]*m", "", str(error))[:240]
        job.update(state="error", error=explain(error), detail=detail)
    finally:
        shutil.rmtree(folder, ignore_errors=True)


if LOCAL:
    # JSON bodies keep other websites from starting downloads here.
    @app.post("/api/jobs")
    def start_job(url: str = Body(), quality: str = Body()):
        job_id = uuid.uuid4().hex
        jobs[job_id] = {"state": "starting"}
        threading.Thread(target=run_job, args=(jobs[job_id], url, quality), daemon=True).start()
        return {"id": job_id}

    @app.get("/api/jobs/{job_id}")
    def read_job(job_id: str):
        return jobs.get(job_id) or JSONResponse({"error": "not found"}, status_code=404)

    @app.post("/api/open-folder")
    def open_folder(confirm: bool = Body(embed=True)):
        if sys.platform == "win32":
            os.startfile(SAVE_TO)
        else:
            subprocess.Popen(["open" if sys.platform == "darwin" else "xdg-open", str(SAVE_TO)])
        return {"ok": True}


@app.get("/")
def home():
    return FileResponse(PAGE)
