@echo off
title Blocky Bot
cd /d "%~dp0"

where node >nul 2>nul
if errorlevel 1 goto nonode
node -e "const [a,b]=process.versions.node.split('.').map(Number);process.exit(a>22||(a===22&&b>=12)?0:1)"
if errorlevel 1 goto nonode

if exist node_modules\discord.js goto token
echo Installing, please wait...
call npm install
if errorlevel 1 goto failed

:token
if exist .env goto run
echo.
echo Paste the NEW bot token here (right click = paste) and press Enter:
set "TOKEN="
set /p "TOKEN="
if not defined TOKEN goto token
>.env echo DISCORD_TOKEN=%TOKEN%
set "TOKEN="
cls

:run
echo Bot is starting. Keep this window open!
echo.
node src/index.js
echo.
echo The bot stopped. If the token is wrong, delete the file .env and open start.bat again.
pause
exit /b

:nonode
echo Node.js 22.12 or newer is missing. Install the LTS version, then open start.bat again.
start "" https://nodejs.org
pause
exit /b

:failed
echo Install failed. Copy the error above and send it to Claude.
pause
