@echo off
setlocal
title Video downloader
cd /d "%~dp0"
set PYTHONUTF8=1
if not exist app.py (
  echo Please extract the whole ZIP first, then run this file from the extracted folder.
  goto fail
)
if not exist tools\uv.exe (
  echo First run: downloading what is needed. This can take a few minutes...
  if not exist tools mkdir tools
  curl.exe -fsSL -o tools\uv.zip https://github.com/astral-sh/uv/releases/latest/download/uv-x86_64-pc-windows-msvc.zip || goto fail
  "%SystemRoot%\System32\tar.exe" -xf tools\uv.zip -C tools || goto fail
  del tools\uv.zip
)
echo Starting...
rem Refreshing yt-dlp keeps it working when video sites change.
tools\uv.exe run --no-project --python 3.12 --refresh-package yt-dlp --with-requirements requirements.txt python local.py || goto fail
exit /b 0
:fail
echo.
echo Something went wrong. Check the internet connection and try again.
if not defined NO_BROWSER pause
exit /b 1
