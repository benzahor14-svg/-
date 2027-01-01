#!/bin/bash
cd "$(dirname "$0")" || exit 1
fail() { echo; echo "Something went wrong. Check the internet connection and try again."; exit 1; }
if [ ! -x tools/uv ]; then
  echo "First run: downloading what is needed. This can take a few minutes..."
  mkdir -p tools
  arch=$(uname -m); [ "$arch" = arm64 ] && arch=aarch64
  curl -fsSL "https://github.com/astral-sh/uv/releases/latest/download/uv-$arch-apple-darwin.tar.gz" \
    | tar -xz -C tools --strip-components 1 || fail
fi
echo "Starting..."
# Refreshing yt-dlp keeps it working when video sites change.
tools/uv run --no-project --python 3.12 --refresh-package yt-dlp --with-requirements requirements.txt python local.py || fail
