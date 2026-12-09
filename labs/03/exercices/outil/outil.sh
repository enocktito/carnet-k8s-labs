#!/bin/sh
# Affiche la date et le nom de la machine toutes les 10 secondes.
while true; do
  echo "$(date -u +%H:%M:%S) outil 2.1 sur $(hostname)"
  sleep 10
done
