# GUNNRD online test server

The built game and its match server, packaged for one small Ubuntu server. This is a test setup for playing with
friends by room code. It is not the game's editable source.

## Set up a server

On a fresh Ubuntu 24.04 (or later) server, as root:

    curl -sL https://raw.githubusercontent.com/Slumpz9/gunnrd-server/main/install.sh | bash

Then open `https://142-93-188-191.sslip.io/` (encrypted; the certificate is fetched in the first minute). That free
name needs no sign-up: sslip.io answers a name made of an address with that address. `http://142.93.188.191/` goes on
working beside it, unencrypted, in case the certificate is slow to come or is refused.

PLAY finds a public match. To play with friends, open CUSTOM MATCH: one player presses CREATE ROOM and reads out the
code, the others press JOIN BY CODE. FRIENDS in the lobby gives a player ID to add friends by, see who is online, and
invite or join them; it works at the encrypted address only.

With a name of your own that points at the server:

    curl -sL https://raw.githubusercontent.com/Slumpz9/gunnrd-server/main/install.sh | bash -s play.example.com

Running the command again updates the server to the newest kit.

## What is here

| File | What it is |
|---|---|
| `site/` | The game (the online build) |
| `gunnrd-server.mjs` | The match server in one file; needs only Node 18 or later |
| `setup.sh` | Installs Node, Caddy and a firewall from Ubuntu's packages, and runs both as services |
| `install.sh` | Downloads this kit onto the server and runs `setup.sh` |

## Looking after it

    journalctl -u gunnrd -f                 the match server's log
    curl -s http://127.0.0.1:8787/health    rooms and players right now
    systemctl restart gunnrd                restart the match server
    journalctl -u caddy -n 30               the web server's log (certificate trouble shows here)
    ls /var/lib/gunnrd                      players' IDs and friends lists, and the daily copies

The server keeps a copy of `players.json` for each of the last seven days it changed (`players.json.backup-<day>`). If
the file is missing or damaged when the server starts, it uses the newest good copy by itself. The copies are on the
same server: they do not help if the whole server is lost.

## Limits

To try this kit on your own computer instead of a server (Node 20 or newer): download the repository, run
`node preview.mjs` in its folder and open the address it prints. It listens on your own computer only.

Anyone with the address can make a room, and anyone with a room's code can join it. At most 16 rooms and 160
connections. A player ID has no password: it is a key kept in the player's own browser, and the server keeps only a
hash of it, the ID, the chosen name and the friends list (`/var/lib/gunnrd/players.json`). There is no blocking or
reporting of players yet.

All rights reserved.
