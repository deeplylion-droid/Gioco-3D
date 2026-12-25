#!/bin/bash
# pezzi.sh <nome> <preset> <limite ms> <occhio> <limite s>
S=/tmp/claude-0/s/039842774802/scratchpad/082; export XDG_DATA_HOME=$S/vero/dati_spot_con
exec 9>/home/user/tools/render.lock; flock 9
PRESET=$2 LIMITE_MS=$3 OCCHIO=$4 MALLOC_ARENA_MAX=1 timeout $5 xvfb-run -a -s "-screen 0 320x180x24" godot --path /home/user/wt/ov083/godot --rendering-driver vulkan --resolution 320x180 --script res://tests/run.gd -- res://tests/_dbg_pezzi.gd > $S/pezzi_$1.log 2>&1 9>&-
echo "$1 esce $?"; grep -E "RISULTATO|SCRIPT ERROR|Parse" $S/pezzi_$1.log | cut -c1-200; grep "^ERROR" $S/pezzi_$1.log | sort | uniq -c | sort -rn | head -4 | cut -c1-160
