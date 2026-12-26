#!/bin/sh
# מעתיק את הבוט של אילת לתוך התהליך הקבוע. מריצים אחרי כל שינוי ב-eilat-discord
cd "$(dirname "$0")" && rm -rf presence/eilat && mkdir -p presence/eilat && cp -r ../eilat-discord/src ../eilat-discord/package.json ../eilat-discord/package-lock.json ../eilat-discord/logo.png presence/eilat/
