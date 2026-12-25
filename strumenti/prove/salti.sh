#!/bin/bash
S=/tmp/claude-0/s/039842774802/scratchpad/082; export XDG_DATA_HOME=$S/vero/dati_spot_con
exec 9>/home/user/tools/render.lock; flock 9
PRESET=$1 MALLOC_ARENA_MAX=1 timeout 100 xvfb-run -a -s "-screen 0 320x180x24" godot --path /home/user/wt/ov083/godot --rendering-driver vulkan --resolution 320x180 --script res://tests/run.gd -- res://tests/_dbg_salti.gd > $S/salti_$1.log 2>&1 9>&-
echo "preset $1 esce $?"; grep -E "RISULTATO|SCRIPT ERROR" $S/salti_$1.log
