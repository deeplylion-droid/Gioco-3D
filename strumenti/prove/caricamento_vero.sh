#!/bin/bash
# vero2.sh <nome> <cartella con godot/> <preset> <limite interno ms> <limite esterno s> <base della cache> [argomento]
S=/tmp/claude-0/s/039842774802/scratchpad/082; n=$1; P=$2/godot; pr=$3; max=$5
D=$S/vero/dati_$n; mkdir -p $D/godot $S/vero/$n; [ -e $D/godot/app_userdata ] || cp -r $S/vero/$6/godot/app_userdata $D/godot/
for v in $D/godot/app_userdata/*/vulkan; do [ -e "$v" ] && mv "$v" $S/vero/vulkan_$n.$(date +%s); done; export XDG_DATA_HOME=$D
exec 9>/home/user/tools/render.lock; flock 9
i=$(date +%s); : > $S/vero/$n.mem
xvfb-run -a -s "-screen 0 640x360x24" env LIMITE_MS=$4 MALLOC_ARENA_MAX=1 godot --path $P --rendering-driver vulkan --resolution 640x360 --script res://tests/run.gd -- res://tests/_dbg_caricamento.gd $S/vero/$n $pr $7 > $S/vero/$n.log 2>&1 9>&- &
X=$!; esito=uscito
while kill -0 $X 2>/dev/null; do
  sleep 2
  G=$(pgrep -f "^godot --path $P --rendering-driver vulkan" | head -1); [ -z "$G" ] && continue
  m=$(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) / 1024 )); echo "$(( $(date +%s) - i )) libera $m righe $(wc -l < $S/vero/$n.log)" >> $S/vero/$n.mem
  if [ $m -lt 1500 ]; then esito=MEMORIA; kill -9 $G; break; fi
  if [ $(( $(date +%s) - i )) -gt $max ]; then esito=TEMPO; kill -9 $G; break; fi
done
wait $X 2>/dev/null; echo "$n: $esito in $(( $(date +%s) - i )) s | $(tail -1 $S/vero/$n.mem) | $(date -u +%T)" | tee -a $S/vero/esiti.txt
