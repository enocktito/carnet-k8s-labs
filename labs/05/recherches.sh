#!/usr/bin/env bash
# Envoie N recherches différentes à Carnet : ./recherches.sh 5000
set -u
cd "$(dirname "$0")"
source labs/05/tunnel.sh
n="${1:-5000}"
ouvrir_tunnel
curl -s -o /dev/null "localhost:$PORT_TUNNEL/search?q=mot[1-$n]" || true
