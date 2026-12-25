#!/usr/bin/env bash
# Cuoce la memoria di una zona (acqua, ferro, mani, lei). Uso: bash tools/superfici/cuoci_memoria.sh interni
# Da rifare quando cambia la geometria o si sposta una sorgente. La zona e' in assets_src/superfici/memoria/<zona>.json
set -euo pipefail
R="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; T=$(mktemp -d)
flock /home/user/tools/render.lock timeout 200 godot --headless --path "$R/godot" --script res://tests/superfici/triangoli_zona.gd -- "$1" "$T/t.bin" 2>&1 | grep -E "^triangoli|ERROR" || true
/home/user/tools/blender-venv/bin/python "$R/tools/superfici/cuoci_memoria.py" "$1" "$T/t.bin"
rm -rf "$T"
