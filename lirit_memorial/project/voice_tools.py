#!/usr/bin/env python3
"""Lirit Balaban's original voice: extraction, cleanup, acoustic analysis, transcription.

Strict rules this tool enforces:
  * Only the original recording is used: no synthesis, no voice cloning, no pitch or timbre change.
  * Cleanup is limited to: high-pass (rumble), gentle FFT noise reduction, loudness normalisation.
  * Subtitle text comes only from (a) a speech-recognition model run on the recording itself,
    then human-checked, or (b) a transcript a person typed while listening. Never guessed.

Commands:
  python3 voice_tools.py prepare  <video>   # copies the video, extracts original + cleaned WAV
  python3 voice_tools.py analyze            # speech segments, pitch, speaking rate -> voice_analysis.md
  python3 voice_tools.py transcribe         # faster-whisper, if a model is available -> transcript.json
  python3 voice_tools.py frames             # contact sheet of frames from the speech segments, for checking
"""
import json
import os
import shutil
import subprocess
import sys
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "source")
AUD = os.path.join(ROOT, "audio")
PRJ = os.path.join(ROOT, "project")
ORIG_WAV = os.path.join(AUD, "original_audio.wav")
CLEAN_WAV = os.path.join(AUD, "original_audio_clean.wav")
VIDEO = os.path.join(SRC, "lirit_original_video.mp4")


def run(cmd):
    print("+", " ".join(cmd))
    subprocess.run(cmd, check=True)


def read_wav(path):
    with wave.open(path) as w:
        sr = w.getframerate()
        ch = w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    if ch > 1:
        x = x.reshape(-1, ch).mean(1)
    return x, sr


def prepare(video):
    os.makedirs(SRC, exist_ok=True)
    ext = os.path.splitext(video)[1].lower() or ".mp4"
    dst = os.path.join(SRC, "lirit_original_video" + ext)
    if os.path.abspath(video) != os.path.abspath(dst):
        shutil.copy2(video, dst)
    # 1) Exact original audio, lossless PCM, original sample rate and channels
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", dst, "-vn", "-acodec", "pcm_s16le", ORIG_WAV])
    # 2) Cleaned copy: rumble high-pass, light FFT denoise, de-click; no pitch or timbre change
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", ORIG_WAV, "-af",
         "highpass=f=70,afftdn=nr=10:nf=-40:tn=1,"
         "loudnorm=I=-16:TP=-1.5:LRA=11",
         "-ar", "48000", "-ac", "1", "-acodec", "pcm_s16le", CLEAN_WAV])
    print("Original audio :", ORIG_WAV)
    print("Cleaned audio  :", CLEAN_WAV)


def speech_segments(x, sr, frame=0.03, min_speech=0.6, min_gap=0.35):
    hop = int(sr * frame)
    n = len(x) // hop
    rms = np.sqrt((x[: n * hop].reshape(n, hop) ** 2).mean(1) + 1e-12)
    db = 20 * np.log10(rms)
    floor = np.percentile(db, 15)
    thr = max(floor + 12, np.percentile(db, 60) - 6)
    active = db > thr
    segs, start = [], None
    for i, a in enumerate(active):
        if a and start is None:
            start = i
        if not a and start is not None:
            segs.append([start * frame, i * frame])
            start = None
    if start is not None:
        segs.append([start * frame, n * frame])
    merged = []
    for s in segs:
        if merged and s[0] - merged[-1][1] < min_gap:
            merged[-1][1] = s[1]
        else:
            merged.append(s)
    return [s for s in merged if s[1] - s[0] >= min_speech], db, thr


def f0_track(x, sr, fmin=70, fmax=450, frame=0.04, hop=0.01):
    """Small YIN pitch tracker. Returns F0 in Hz for voiced frames."""
    N, H = int(sr * frame), int(sr * hop)
    tmin, tmax = int(sr / fmax), int(sr / fmin)
    out = []
    for i in range(0, len(x) - N - tmax, H):
        w = x[i: i + N + tmax]
        if np.sqrt((w[:N] ** 2).mean()) < 0.01:
            continue
        d = np.array([((w[:N] - w[t: t + N]) ** 2).sum() for t in range(tmin, tmax)])
        cmnd = d * np.arange(1, len(d) + 1) / (np.cumsum(d) + 1e-12)
        k = int(np.argmin(cmnd))
        if cmnd[k] < 0.15:
            out.append(sr / (k + tmin))
    return np.array(out)


def syllable_rate(x, sr, segs):
    """Speaking-rate estimate: peaks of the 300-3000 Hz energy envelope (syllable nuclei)."""
    from scipy.signal import butter, sosfiltfilt, find_peaks
    sos = butter(4, [300, 3000], btype="band", fs=sr, output="sos")
    env = np.abs(sosfiltfilt(sos, x))
    k = int(sr * 0.02)
    env = np.convolve(env, np.ones(k) / k, mode="same")[:: int(sr / 100)]
    total_peaks, total_time = 0, 0.0
    for a, b in segs:
        e = env[int(a * 100): int(b * 100)]
        if len(e) < 10:
            continue
        p, _ = find_peaks(e, distance=9, prominence=np.max(e) * 0.12)
        total_peaks += len(p)
        total_time += b - a
    return total_peaks / max(total_time, 1e-6)


def analyze():
    x, sr = read_wav(CLEAN_WAV if os.path.exists(CLEAN_WAV) else ORIG_WAV)
    segs, db, thr = speech_segments(x, sr)
    voiced = np.concatenate([x[int(a * sr): int(b * sr)] for a, b in segs]) if segs else x
    f0 = f0_track(voiced[: sr * 120], sr)
    rate = syllable_rate(x, sr, segs)
    spec = np.abs(np.fft.rfft(voiced[: sr * 60] * np.hanning(min(len(voiced), sr * 60))))
    freqs = np.fft.rfftfreq(min(len(voiced), sr * 60), 1 / sr)
    centroid = float((spec * freqs).sum() / (spec.sum() + 1e-12))
    st = 12 * np.log2(f0 / np.median(f0)) if len(f0) else np.array([0])
    res = {
        "duration_s": round(len(x) / sr, 2),
        "speech_total_s": round(sum(b - a for a, b in segs), 2),
        "segments": [[round(a, 2), round(b, 2)] for a, b in segs],
        "f0_median_hz": round(float(np.median(f0)), 1) if len(f0) else None,
        "f0_p10_p90_hz": [round(float(np.percentile(f0, 10)), 1), round(float(np.percentile(f0, 90)), 1)] if len(f0) else None,
        "intonation_std_semitones": round(float(np.std(st)), 2),
        "syllables_per_second": round(rate, 2),
        "spectral_centroid_hz": round(centroid),
    }
    json.dump(res, open(os.path.join(PRJ, "voice_analysis.json"), "w"), indent=2)
    with open(os.path.join(PRJ, "voice_analysis.md"), "w") as f:
        f.write("# Acoustic analysis of the original recording\n\n")
        f.write("Measured by signal processing on the recording itself. Nothing here is guessed.\n\n")
        for k, v in res.items():
            if k != "segments":
                f.write(f"- **{k}**: {v}\n")
        f.write("\n## Detected speech segments (seconds)\n\n| # | start | end | length |\n|---|---|---|---|\n")
        for i, (a, b) in enumerate(res["segments"], 1):
            f.write(f"| {i} | {a} | {b} | {round(b - a, 2)} |\n")
    print(json.dumps(res, indent=2))


def transcribe():
    try:
        from faster_whisper import WhisperModel
    except ImportError:
        sys.exit("faster-whisper is not installed: pip install faster-whisper. It also needs the model "
                 "(e.g. large-v3, downloaded from huggingface.co). Without it, type the transcript "
                 "by hand in project/transcript.json while listening.")
    model = WhisperModel(os.environ.get("WHISPER_MODEL", "large-v3"), device="cpu", compute_type="int8")
    segs, _ = model.transcribe(ORIG_WAV, language="he", word_timestamps=True, vad_filter=True)
    out = []
    for s in segs:
        out.append({"start": round(s.start, 2), "end": round(s.end, 2), "text": s.text.strip(),
                    "words": [{"w": w.word, "s": round(w.start, 2), "e": round(w.end, 2)} for w in s.words],
                    "verified_by_human": False})
    json.dump(out, open(os.path.join(PRJ, "transcript.json"), "w"), ensure_ascii=False, indent=2)
    print(f"{len(out)} segments -> project/transcript.json (check each one, then set verified_by_human=true)")


def frames():
    """Frames from each speech segment, to check that Lirit is the one speaking."""
    from PIL import Image
    res = json.load(open(os.path.join(PRJ, "voice_analysis.json")))
    tiles = []
    tmp = os.path.join(PRJ, "_frame.jpg")
    for a, b in res["segments"][:24]:
        t = (a + b) / 2
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-loglevel", "error", "-ss", str(t), "-i", VIDEO,
                        "-frames:v", "1", "-vf", "scale=-2:320", tmp], check=True)
        tiles.append(Image.open(tmp).copy())
    os.remove(tmp)
    if not tiles:
        return
    w = max(t.width for t in tiles)
    cols = 6
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * w, rows * 320), "white")
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % cols) * w, (i // cols) * 320))
    sheet.save(os.path.join(PRJ, "speech_segments_contact_sheet.jpg"))


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "prepare":
        prepare(sys.argv[2])
    elif cmd == "analyze":
        analyze()
    elif cmd == "transcribe":
        transcribe()
    elif cmd == "frames":
        frames()
    else:
        print(__doc__)
