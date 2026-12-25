#!/usr/bin/env bash
# Arrivo, morte, ripartenza e permanenza col renderer vero e llvmpipe alleggerito (LP_PERF: niente ombreggiatura dei pixel): le immagini non
# contano, contano i thread, i RID, le pipeline e gli errori. Uso: leggero.sh <nome> --path|--main-pack <cosa> <secondi massimi> <argomenti>
S=/tmp/claude-0/s/039842774802/scratchpad/stallo; L=/home/user/tools/render.lock
n="$1"; modo="$2"; P="$3"; max="$4"; shift 4
mkdir -p $S/uvl_$n; export XDG_DATA_HOME=$S/uvl_$n
export LP_PERF="${LP_PERF:-no_shade,no_tex,no_blend,no_depth,no_rast_linear}"
exec 9>$L; flock 9
i=$(date +%s); : > $S/l.$n.mem
xvfb-run -a -s "-screen 0 640x360x24" godot $modo "$P" --rendering-driver vulkan --resolution 640x360 -- "$@" --registro-prova=$S/l.$n.prova > $S/l.$n.log 2>&1 9>&- &
X=$!; prima=0; fermo=0; esito="uscito"
while kill -0 $X 2>/dev/null; do
  sleep 5
  G=$(pgrep -f "^godot $modo $P --rendering-driver vulkan" | head -1); [ -z "$G" ] && continue
  c=$(awk '{print $14+$15}' /proc/$G/stat 2>/dev/null || echo 0); m=$(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) / 1024 ))
  echo "$(( $(date +%s) - i )) cpu $c rss $(( $(awk '/VmRSS/{print $2}' /proc/$G/status 2>/dev/null || echo 0) / 1024 )) libera $m" >> $S/l.$n.mem
  if [ $((c - prima)) -lt 12 ]; then fermo=$((fermo + 5)); else fermo=0; fi; prima=$c
  if [ $fermo -ge 90 ]; then esito=FERMO; timeout 120 gdb -p $G -batch -ex "set pagination off" -ex "thread apply all bt 40" > $S/l.$n.gdb 2>&1; kill -9 $G; break; fi
  if [ $m -lt 900 ]; then esito="MEMORIA"; kill -9 $G; break; fi
  if [ $(( $(date +%s) - i )) -gt $max ]; then esito="TEMPO"; kill -9 $G; break; fi
done
wait $X 2>/dev/null; u=$?
echo "$n: $esito (uscita $u) in $(( $(date +%s) - i )) s, $(date -u +%T) | $(grep -cE 'PROVA: ARRIVATO a' $S/l.$n.prova) arrivato, $(grep -cE 'ARRIVATO DOPO LA MORTE' $S/l.$n.prova) di nuovo, $(grep -cE 'PROVA: RESTATO' $S/l.$n.prova) restato | errori: $(grep -cE 'SCRIPT ERROR|ERROR: BUG|signal' $S/l.$n.log) | rss max $(awk '{print $5}' $S/l.$n.mem | sort -n | tail -1)" >> $S/leggero.txt
