#!/bin/bash
# Un test delle rapide senza schermo: tools/rapide_prova.sh test_rapide_strada [argomenti]. Prima controlla che gli script si compilino.
cd "$(dirname "$0")/../godot" || exit 1
exec 9>/home/user/tools/render.lock; flock 9
for f in godot scripts/rapide/*.gd; do [ -f "$f" ] && [ ! -f "$f.uid" ] && { timeout 200 godot --headless --path . --import >/dev/null 2>&1; break; }; done
E=$(timeout 40 godot --headless --path . --script res://tests/rapide_compila.gd 2>&1 | grep -A1 "Parse Error\|Compile Error" | head -12)
[ -n "$E" ] && { echo "$E"; exit 1; }
[ -z "${1:-}" ] && exit 0
timeout ${TEMPO:-100} godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- res://tests/$1.gd "${@:2}" 2>&1 | grep -v "^ *at: \|^ *GDScript\|^ *$" | grep "ok  \|KO\|rror\|^[A-Z]" | grep -v "^Godot\|ObjectDB" | head -${RIGHE:-60}
