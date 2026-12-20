#!/usr/bin/env bash
# GUNNRD online test: fetches this kit onto a fresh Ubuntu server and sets it up.
# Run as root on the server (for example in the provider's browser console):
#
#   curl -sL https://raw.githubusercontent.com/Slumpz9/gunnrd-server/main/install.sh | bash
#
# That serves the game encrypted at https://142-93-188-191.sslip.io/ and, unencrypted, at http://142.93.188.191/.
# With a name of your own that already points at the server:
#
#   curl -sL https://raw.githubusercontent.com/Slumpz9/gunnrd-server/main/install.sh | bash -s play.example.com
#
# Safe to run again: it fetches the newest kit and sets it up over the old one.
set -euo pipefail
ADDRESS="142.93.188.191"
# The name the game is served at, encrypted. Default: a free name that needs no sign-up (sslip.io answers a name made of
# an address with that address). Give another name as the argument once you have one that points at this server.
NAME="${1:-${ADDRESS//./-}.sslip.io}"
[ "$(id -u)" = 0 ] || { echo "Run this as root (put sudo before bash)."; exit 1; }
echo "== fetching the GUNNRD kit (about 60 MB)"
rm -rf /root/gunnrd-kit.new
mkdir -p /root/gunnrd-kit.new
curl -fsSL https://github.com/Slumpz9/gunnrd-server/archive/refs/heads/main.tar.gz | tar -xz -C /root/gunnrd-kit.new --strip-components=1
[ -f /root/gunnrd-kit.new/setup.sh ] && [ -f /root/gunnrd-kit.new/site/index.html ] || { echo "The download is incomplete. Run the same command again."; exit 1; }
rm -rf /root/gunnrd-kit
mv /root/gunnrd-kit.new /root/gunnrd-kit
chmod +x /root/gunnrd-kit/setup.sh
exec /root/gunnrd-kit/setup.sh "$ADDRESS" "$NAME"
