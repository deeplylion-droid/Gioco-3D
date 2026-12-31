#!/bin/bash
# Rifà la pianta e la roccia delle rapide e le importa. tools/rapide_roccia.sh [passo 0.12] [triangoli 420000]
cd "$(dirname "$0")/.." && python3 assets_src/rapide/pianta.py | tail -3
flock /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python assets_src/rapide/roccia.py ${1:-0.12} ${2:-420000} | tail -1
/home/user/tools/blender-venv/bin/python assets_src/rapide/settori.py godot/assets/rapide/roccia_rapide.glb 8 | tail -1
flock /home/user/tools/render.lock timeout 300 godot --headless --path godot --import 2>&1 | grep -i "error" | head -5
flock /home/user/tools/render.lock timeout 100 godot --headless --path godot --script res://tests/rapide_collisioni.gd 2>&1 | grep "collisioni rapide"
