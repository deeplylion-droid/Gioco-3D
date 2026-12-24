#!/bin/bash
# Scatti delle rapide: tools/scatti_rapide.sh <cartella> <viste,con,la,virgola> [preset]   (RISOLUZIONE=960x540)
cd "$(dirname "$0")/../godot" || exit 1
flock /home/user/tools/render.lock timeout ${TEMPO:-240} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --resolution ${RISOLUZIONE:-960x540} --fixed-fps 60 \
	--script res://tests/run.gd -- res://tests/scatti_rapide.gd "$@" 2>&1 | grep -v "ALSA\|audio\|^   at\|^     GDS\|^ *$" | grep -i "error\|salvato\|warn" | sort | uniq -c | head -${RIGHE:-20}
