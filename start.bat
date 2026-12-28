@echo off
title Blocky Bot
cd /d "%~dp0"
if not exist package.json goto notextracted

where node >nul 2>nul
if errorlevel 1 goto nonode
node -e "const [a,b]=process.versions.node.split('.').map(Number);process.exit(a>22||(a===22&&b>=12)?0:1)"
if errorlevel 1 goto nonode

if exist node_modules\@discordjs\voice goto token
echo Installing, please wait...
call npm install
if not "%errorlevel%"=="0" goto failed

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
exit /b

:notextracted
echo Extract the whole ZIP to a folder first, then open start.bat from that folder.
pause
