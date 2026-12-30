#!/usr/bin/env bash
# Envoie un export de notes à la route d'import de Carnet : ./import.sh export-equipe.json
set -u
cd "$(dirname "$0")"
source labs/05/tunnel.sh
f="${1:?fichier à importer}"
ouvrir_tunnel
curl -s -o /dev/null -X POST "localhost:$PORT_TUNNEL/import" --data-binary "@$f" || true
