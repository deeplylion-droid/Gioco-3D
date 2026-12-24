#!/bin/bash
# Il giro ripreso dagli occhi del giocatore: tools/film_rapide.sh <cartella> [da] [a] [passo]
cd "$(dirname "$0")/../godot" || exit 1
flock /home/user/tools/render.lock timeout ${TEMPO:-500} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver vulkan --resolution ${RISOLUZIONE:-480x270} --fixed-fps 10 \
	--script res://tests/run.gd -- res://tests/film_rapide.gd "$@" 2>&1 | grep -v "ALSA\|audio" | grep -i "error\|salvato" | tail -${RIGHE:-5}
