#!/usr/bin/env bash
# La prova delle pipeline (gruppo 1 della CI) in locale, con un allocatore diverso ogni volta: memoria contro CPU spesa.
# Uso: misura.sh <nome> <secondi massimi> [VAR=valore ...]
S=/tmp/claude-0/s/039842774802/scratchpad/gruppo1; L=/home/user/tools/render.lock
P=/home/user/wt/ov082/godot
n="$1"; max="$2"; shift 2
mkdir -p $S/dati_$n; export XDG_DATA_HOME=$S/dati_$n
exec 9>$L; flock 9
i=$(date +%s); : > $S/$n.mem
xvfb-run -a -s "-screen 0 320x180x24" env "$@" godot --path $P --rendering-driver vulkan --resolution 320x180 --script res://tests/run.gd -- res://tests/test_riscaldamento_pipeline.gd > $S/$n.log 2>&1 9>&- &
X=$!; esito="uscito"
while kill -0 $X 2>/dev/null; do
  sleep 5
  G=$(pgrep -f "^godot --path $P --rendering-driver vulkan --resolution 320x180" | head -1); [ -z "$G" ] && continue
  c=$(awk '{print $14+$15}' /proc/$G/stat 2>/dev/null || echo 0); m=$(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) / 1024 ))
  echo "$(( $(date +%s) - i )) cpu $c rss $(( $(awk '/VmRSS/{print $2}' /proc/$G/status 2>/dev/null || echo 0) / 1024 )) libera $m righe $(wc -l < $S/$n.log)" >> $S/$n.mem
  if [ $m -lt 700 ]; then esito="MEMORIA"; kill -9 $G; break; fi
  if [ $(( $(date +%s) - i )) -gt $max ]; then esito="TEMPO"; kill -9 $G; break; fi
done
wait $X 2>/dev/null; u=$?
echo "$n: $esito (uscita $u) in $(( $(date +%s) - i )) s, $(date -u +%T) | $(tail -1 $S/$n.mem) | rss max $(awk '{print $5}' $S/$n.mem | sort -n | tail -1)" | tee -a $S/misure.txt
