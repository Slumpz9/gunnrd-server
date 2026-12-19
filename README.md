# GUNNRD online test server

The built game and its match server, packaged for one small Ubuntu server. This is a test setup for playing with
friends by room code. It is not the game's editable source.

## Set up a server

On a fresh Ubuntu 24.04 (or later) server, as root:

    curl -sL https://raw.githubusercontent.com/Slumpz9/gunnrd-server/main/install.sh | bash

Then open `http://142.93.188.191/` and press PLAY ONLINE. QUICK PLAY joins a public match with whoever is online. To play with friends,
one player presses CREATE ROOM and reads out the code; the others type it and press JOIN ROOM.

With a domain that points at the server, for https:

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

## Limits

No accounts: anyone with the address can play, and anyone with a room's code can join that room. In public matches
players are shown call signs, not typed names, and a player who stands still for 90 seconds is replaced by a bot. At most 16 rooms
and 160 connections. Without a domain nothing is encrypted.

All rights reserved.
