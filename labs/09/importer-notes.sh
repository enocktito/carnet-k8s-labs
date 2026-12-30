#!/usr/bin/env bash
# Recharge les 40 000 notes de démonstration dans Carnet (et donc dans Redis).
#   ./importer-notes.sh [namespace]
set -euo pipefail
ns="${1:-ch09}"
kubectl exec -n "$ns" deploy/carnet-api -- sh -c \
  '/carnet-api export | tail -n 1 > /tmp/notes.json && wget -qO- --post-file /tmp/notes.json localhost:8080/import'
