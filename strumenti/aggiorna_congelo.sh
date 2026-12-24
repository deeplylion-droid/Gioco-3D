#!/usr/bin/env bash
# Porta /home/user/wt/congelo alla punta di lavoro/stupore (solo i file cambiati, senza cancellare niente).
# Uso: aggiorna_congelo.sh <commit di prima>
S=/tmp/claude-0/s/039842774802/scratchpad; cd /home/user/Gioco-3D && git fetch -q origin lavoro/stupore
git diff --name-only --diff-filter=d "$1" origin/lavoro/stupore -- godot tools > "$S/agg.txt"
mkdir -p "$S/agg"; split -l 700 "$S/agg.txt" "$S/agg_parte_"
for p in "$S"/agg_parte_*; do git archive origin/lavoro/stupore $(cat "$p") | tar -x -C "$S/agg"; mv "$p" "$S/usato_$(basename "$p")"; done
(cd "$S/agg" && find . -type f | sed 's|^\./||' | while read -r f; do mkdir -p "/home/user/wt/congelo/$(dirname "$f")"; mv -f "$f" "/home/user/wt/congelo/$f"; done)
git diff --name-only --diff-filter=D "$1" origin/lavoro/stupore -- godot tools | sed 's/^/tolto nel ramo: /'
echo "$(wc -l < "$S/agg.txt") file, congelo = $(git rev-parse --short origin/lavoro/stupore)"
