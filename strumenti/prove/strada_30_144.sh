#!/usr/bin/env bash
# La strada intera a 30 e a 144 fotogrammi al secondo (la fisica resta a 60): che cosa dipende dai fotogrammi.
S=/tmp/claude-0/s/039842774802/scratchpad/pos80; L=/home/user/tools/render.lock; cd /home/user/wt/pos1 || exit 1
echo "inizio $(date -u +%T)" > $S/giro32.txt
for f in 30 144; do
  mkdir -p $S/uv32_$f; export XDG_DATA_HOME=$S/uv32_$f
  flock -o $L timeout 6000 godot --headless --path godot --fixed-fps $f --script res://tests/run.gd -- res://tests/test_strada_080.gd > $S/giro32.$f.log 2>&1
  echo "strada a $f esce $? | $(date -u +%T)" >> $S/giro32.txt
  grep -E "FALLITO|SCRIPT ERROR|RISULTATO|Scorciatoie|scorciatoia" $S/giro32.$f.log | cut -c1-260 | sort | uniq -c | head -30 >> $S/giro32.txt
done
echo "fine $(date -u +%T)" >> $S/giro32.txt
