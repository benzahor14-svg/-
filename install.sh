#!/usr/bin/env bash
# התקנה ועדכון של בלוקי בשרת Ubuntu/Debian. הרצה חוזרת מעדכנת, ושומרת את הטוקן והשירים.
set -euo pipefail

BRANCH="claude/brave-knuth-a7cxtw"
APP=/opt/blocky
SONGS=/var/lib/blocky/songs
CONFIG=/etc/blocky.env
NODE=/opt/blocky-node

[ "$(id -u)" = 0 ] || { echo "Run this as root (add sudo)."; exit 1; }
command -v systemctl >/dev/null || { echo "This needs a Linux server with systemd (Ubuntu 24.04)."; exit 1; }
case "$(uname -m)" in x86_64) ARCH=x64 ;; aarch64) ARCH=arm64 ;; *) echo "Unsupported CPU: $(uname -m)"; exit 1 ;; esac

if [ ! -f "$CONFIG" ]; then
  echo "Paste the bot token and press Enter (it stays hidden):"
  read -rs TOKEN </dev/tty
  TOKEN="$(printf %s "$TOKEN" | tr -d '[:space:]')"
  [[ "$TOKEN" =~ ^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$ ]] || { echo "That does not look like a bot token. Run the command again."; exit 1; }
  (umask 077; printf 'DISCORD_TOKEN=%s\nSONGS_DIR=%s\n' "$TOKEN" "$SONGS" >"$CONFIG")
fi

echo "[1/4] Tools"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq curl ca-certificates xz-utils >/dev/null

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "[2/4] Node.js"
curl -fsSL https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt -o "$WORK/sums"
FILE="$(grep -o "node-v[0-9.]*-linux-$ARCH.tar.xz" "$WORK/sums" | head -1)"
if [ ! -x "$NODE/bin/node" ] || [ "node-$("$NODE/bin/node" -v)-linux-$ARCH.tar.xz" != "$FILE" ]; then
  curl -fsSL "https://nodejs.org/dist/latest-v24.x/$FILE" -o "$WORK/$FILE"
  (cd "$WORK" && grep " $FILE\$" sums | sha256sum -c --quiet)
  mkdir "$WORK/node" && tar -xJf "$WORK/$FILE" -C "$WORK/node" --strip-components=1
  rm -rf "$NODE" && mv "$WORK/node" "$NODE" && chmod 755 "$NODE"
fi
export PATH="$NODE/bin:$PATH"

echo "[3/4] Bot"
id blocky >/dev/null 2>&1 || useradd --system --home-dir /var/lib/blocky --shell /usr/sbin/nologin blocky
mkdir -p "$SONGS" "$WORK/app"
chown -R blocky:blocky /var/lib/blocky
curl -fsSL "https://codeload.github.com/benzahor14-svg/-/tar.gz/refs/heads/$BRANCH" | tar -xz -C "$WORK/app" --strip-components=1
(cd "$WORK/app" && npm ci --omit=dev --no-audit --no-fund --loglevel=error)
rm -rf "$APP.old"
[ ! -d "$APP" ] || mv "$APP" "$APP.old"
mv "$WORK/app" "$APP" && chmod 755 "$APP"
rm -rf "$APP.old"

echo "[4/4] Service"
cat >/etc/systemd/system/blocky.service <<UNIT
[Unit]
Description=Blocky Discord bot
After=network-online.target
Wants=network-online.target

[Service]
User=blocky
WorkingDirectory=$APP
EnvironmentFile=$CONFIG
ExecStart=$NODE/bin/node src/index.js
Restart=always
RestartSec=10
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
ReadWritePaths=/var/lib/blocky

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --quiet blocky
systemctl restart blocky
sleep 8
if systemctl is-active --quiet blocky; then
  echo; echo "DONE. Blocky is running, and starts by itself after a reboot."
else
  echo; echo "Blocky did not start. Last messages:"
  journalctl -u blocky -n 15 --no-pager -o cat
  echo; echo "If the token is wrong: rm $CONFIG   and run the install command again."
  exit 1
fi
