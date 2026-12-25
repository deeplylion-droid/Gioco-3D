#!/usr/bin/env bash
# Porta una copia di lavoro (senza git) da un commit a un ramo: solo i file cambiati, senza cancellare niente.
# Uso: aggiorna_copia.sh <cartella della copia> <commit di prima> <ramo, es. lavoro/ottanta>
set -u
C="$1"; DA="$2"; RAMO="$3"; S=/tmp/claude-0/s/039842774802/scratchpad/copia_$(basename "$C")_$$; mkdir -p "$S/agg"
cd /home/user/Gioco-3D && git fetch -q origin "$RAMO"
A=$(git rev-parse "origin/$RAMO")
git diff --name-only --diff-filter=d "$DA" "$A" -- godot tools docs/tecnico docs/visione/bilanci > "$S/elenco.txt"
split -l 600 "$S/elenco.txt" "$S/parte_"
for p in "$S"/parte_*; do git archive "$A" $(cat "$p") | tar -x -C "$S/agg"; done
(cd "$S/agg" && find . -type f | sed 's|^\./||' | while read -r f; do mkdir -p "$C/$(dirname "$f")"; mv -f "$f" "$C/$f"; done)
git diff --name-only --diff-filter=D "$DA" "$A" -- godot tools | sed 's/^/tolto nel ramo: /'
echo "$(wc -l < "$S/elenco.txt") file, $(basename "$C") = $(git rev-parse --short "$A")"
