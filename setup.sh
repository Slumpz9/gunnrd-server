#!/usr/bin/env bash
# GUNNRD online test: sets up a fresh Ubuntu server (22.04 or later) to serve the game and run its match rooms.
#
#   sudo ./setup.sh 203.0.113.5                             plain http on the server's own address (not encrypted)
#   sudo ./setup.sh 203.0.113.5 203-0-113-5.sslip.io        https at a free name that needs no sign-up (sslip.io turns
#                                                           such a name into the address in it); the address still works
#   sudo ./setup.sh play.example.com                        a domain of your own pointed at this server: https only
#   sudo ./setup.sh                      no domain, and the address is taken from this machine's first network address
#
# Run it from the unpacked kit folder. Safe to run again (a new kit, or to add the domain later).
# It installs Node and the Caddy web server from Ubuntu's own packages, puts the game in /opt/gunnrd, runs the match
# server as its own user that can do nothing else, starts both at boot, and opens only ports 22, 80 and 443.
set -euo pipefail
trap 'echo; echo "setup.sh stopped at line $LINENO. Nothing after that line was done. Send this screen to whoever is helping you."' ERR

# The arguments, in any order: the server's own address (numbers) and, or, a name that points at it.
DOMAIN=""; ADDRESS=""
for arg in "$@"; do
  if [[ "$arg" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then ADDRESS="$arg"; else DOMAIN="$arg"; fi
done
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ "$(id -u)" = 0 ] || { echo "Run this with sudo."; exit 1; }
[ -f "$HERE/gunnrd-server.mjs" ] && [ -f "$HERE/site/index.html" ] || { echo "Run this from the unpacked kit folder (gunnrd-server.mjs and site/ must be beside it)."; exit 1; }
if [ -n "$DOMAIN" ] && ! [[ "$DOMAIN" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,}$ ]]; then echo "That does not look like a domain name: $DOMAIN"; exit 1; fi

echo "== installing Node, Caddy and the firewall (a minute or two; it waits if the server is busy updating itself)"
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a
apt-get -o DPkg::Lock::Timeout=600 update -qq
apt-get -o DPkg::Lock::Timeout=600 install -y -qq nodejs caddy ufw curl >/dev/null
NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
[ "$NODE_MAJOR" -ge 18 ] || { echo "Node $NODE_MAJOR is too old (18 or later is needed). Use Ubuntu 24.04 or later."; exit 1; }

echo "== putting the game in /opt/gunnrd"
id -u gunnrd >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin gunnrd
mkdir -p /opt/gunnrd
rm -rf /opt/gunnrd/site.new
cp -r "$HERE/site" /opt/gunnrd/site.new
cp "$HERE/gunnrd-server.mjs" /opt/gunnrd/gunnrd-server.mjs.new
rm -rf /opt/gunnrd/site.old
[ -d /opt/gunnrd/site ] && mv /opt/gunnrd/site /opt/gunnrd/site.old
mv /opt/gunnrd/site.new /opt/gunnrd/site
mv /opt/gunnrd/gunnrd-server.mjs.new /opt/gunnrd/gunnrd-server.mjs
rm -rf /opt/gunnrd/site.old
chown -R root:root /opt/gunnrd
chmod -R a+rX /opt/gunnrd

# With a name: https at the name (Caddy fetches and renews the certificate). With the address as well, the address
# goes on working over plain http beside it, so nothing is lost if the certificate is slow to come or is refused.
if [ -n "$DOMAIN" ] && [ -n "$ADDRESS" ]; then
  SITES="$DOMAIN http://$ADDRESS"; ORIGIN="https://$DOMAIN,http://$ADDRESS"; URL="https://$DOMAIN/"
elif [ -n "$DOMAIN" ]; then
  SITES="$DOMAIN"; ORIGIN="https://$DOMAIN"; URL="https://$DOMAIN/"
else
  IP="${ADDRESS:-$(hostname -I | awk '{print $1}')}"
  SITES=":80"; ORIGIN="http://$IP"; URL="http://$IP/"
fi

echo "== the match server (a service that restarts itself)"
cat > /etc/systemd/system/gunnrd.service <<UNIT
[Unit]
Description=GUNNRD match rooms
After=network.target

[Service]
User=gunnrd
Group=gunnrd
Environment=PORT=8787 ARENA=yardnew MODE=tdm PROXIED=1 ORIGINS=$ORIGIN PLAYERS=/var/lib/gunnrd/players.json
# (players' IDs and friends lists: /var/lib/gunnrd, made by systemd, this service's alone; the server keeps a copy for each of the last seven days beside it)
StateDirectory=gunnrd
StateDirectoryMode=0700
ExecStart=/usr/bin/node /opt/gunnrd/gunnrd-server.mjs
Restart=always
RestartSec=2
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
PrivateDevices=true
MemoryMax=1200M

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable -q gunnrd
systemctl restart gunnrd

echo "== the web server"
{
  echo "# GUNNRD online test (written by setup.sh)"
  echo "(gunnrd) {"
  echo "	root * /opt/gunnrd/site"
  echo "	encode zstd gzip"
  echo "	@rooms path /ws /health"
  echo "	reverse_proxy @rooms 127.0.0.1:8787"
  echo "	@page path / /index.html"
  echo "	header @page Cache-Control \"no-cache\""
  echo "	file_server"
  echo "}"
  for site in $SITES; do echo "$site {"; echo "	import gunnrd"; echo "}"; done
} > /etc/caddy/Caddyfile.new
# (the new settings replace the old only if the web server accepts them: otherwise the game stays up as it was)
caddy validate --adapter caddyfile --config /etc/caddy/Caddyfile.new >/dev/null 2>&1 || { caddy validate --adapter caddyfile --config /etc/caddy/Caddyfile.new || true; echo "The web server's new settings were not accepted (above). The old ones are still in use."; exit 1; }
mv /etc/caddy/Caddyfile.new /etc/caddy/Caddyfile
systemctl enable -q caddy
systemctl restart caddy

echo "== the firewall: 22, 80 and 443 only"
ufw allow 22/tcp >/dev/null
ufw allow 80/tcp >/dev/null
ufw allow 443/tcp >/dev/null
ufw --force enable >/dev/null

sleep 2
echo
if curl -s --max-time 5 http://127.0.0.1:8787/health | grep -q '"ok":true'; then echo "The match server is running."; else echo "The match server did not answer. See: journalctl -u gunnrd -n 50"; fi
if systemctl is-active -q caddy; then echo "The web server is running."; else echo "The web server is not running. See: journalctl -u caddy -n 50"; fi
echo
echo "Open this in a browser:  $URL"
if [ -n "$DOMAIN" ]; then
  echo "(Encrypted. The certificate is fetched in the background: give it a minute. If the page will not open,"
  echo " see  journalctl -u caddy -n 30${ADDRESS:+ ; meanwhile http://$ADDRESS/ still works, without encryption}.)"
else
  echo "(Plain http: fine for a first test with friends, not encrypted.)"
fi
echo "Logs:    journalctl -u gunnrd -f"
echo "Status:  curl -s http://127.0.0.1:8787/health"
