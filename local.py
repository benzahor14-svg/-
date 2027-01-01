"""Run the downloader on this computer and open it in the browser."""
import os
import socket
import threading
import webbrowser

os.environ["LOCAL"] = "1"
os.environ.setdefault("MAX_MB", "4000")

import uvicorn

from app import app


def free_port() -> int:
    for port in range(8000, 8020):
        with socket.socket() as sock:
            # Something already listening means the port is taken.
            if sock.connect_ex(("127.0.0.1", port)) != 0:
                return port
    raise SystemExit("No free port found. Close other copies and try again.")


if __name__ == "__main__":
    port = int(os.environ.get("PORT") or free_port())
    address = f"http://localhost:{port}"
    print(f"\n  Ready: {address}\n  Keep this window open. Close it to stop.\n", flush=True)
    if not os.environ.get("NO_BROWSER"):
        threading.Timer(1.5, webbrowser.open, [address]).start()
    uvicorn.run(app, host="127.0.0.1", port=port, log_level="warning")
