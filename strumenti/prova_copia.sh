#!/usr/bin/env bash
# Importa una copia di lavoro, controlla gli script e lancia dei test come fa la CI (tools/ci/test.py esegui).
# Uso: prova_copia.sh <cartella> <file esito> [--senza-import] <parole dei test...>
C="$1"; E="$2"; shift 2; L=/home/user/tools/render.lock; D=$(dirname "$E"); N=$(basename "$E" .txt)
cd "$C" || exit 1
echo "inizio $(date -u +%T)" > "$E"
if [ "${1:-}" = --senza-import ]; then shift; else
  flock -o $L timeout 1800 bash tools/godot_importa.sh godot > "$D/$N.import.log" 2>&1; echo "importazione esce $? $(date -u +%T)" >> "$E"
fi
flock -o $L timeout 900 godot --headless --path godot --script res://tests/check_scripts.gd > "$D/$N.check.log" 2>&1
echo "check_scripts esce $? | errori di shader $(grep -c 'SHADER ERROR' "$D/$N.check.log") | $(date -u +%T)" >> "$E"
grep -A1 "Parse Error\|Compile Error" "$D/$N.check.log" | grep -v '^--' | cut -c1-220 | head -20 >> "$E"
if [ $# -gt 0 ]; then
  python3 -u tools/ci/test.py esegui "$@" </dev/null > "$D/$N.test.log" 2>&1
  grep -E "^TEST:|ROSSO|AVVISO|^    (  )?(KO|FALLITO|NO)" "$D/$N.test.log" | cut -c1-260 >> "$E"
fi
echo "fine $(date -u +%T)" >> "$E"
