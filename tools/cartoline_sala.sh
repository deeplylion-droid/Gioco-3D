#!/usr/bin/env bash
# Il banco delle cartoline della sala (godot/tests/cartoline_sala.gd): resta acceso e prende ordini.
#   bash tools/cartoline_sala.sh accendi [opzioni] [1280x720]      (in sottofondo: tiene il render.lock finché è acceso)
#   bash tools/cartoline_sala.sh ordina "scatto 1_soglia:lampo" "scatto 9_cupola:respiro"
#   bash tools/cartoline_sala.sh spegni
cd "$(dirname "$0")/.."
B=${BANCO:-/home/user/tools/banco_sala}
mkdir -p "$B"
case "$1" in
accendi)
  python3 tools/banco_sala.py godot/tests/banco_sala_tmp.tscn
  rm -f "$B/ordini.txt" "$B/diario.txt"
  R=${3:-960x540}
  export GALLIVM_PERF=nopt
  export LP_NATIVE_VECTOR_WIDTH=${LP_NATIVE_VECTOR_WIDTH:-256}
  flock /home/user/tools/render.lock xvfb-run -a -s "-screen 0 ${R}x24" godot --path godot --audio-driver Dummy \
    --rendering-driver vulkan --fixed-fps 60 --resolution "$R" --script res://tests/run.gd -- \
    res://tests/cartoline_sala.gd "$B" "${2:-alto}" > "$B/uscita.txt" 2>&1
  echo "banco finito ($?)" >> "$B/diario.txt" ;;
ordina)
  shift
  n=$(grep -c FATTO "$B/diario.txt")
  printf '%s\n' "$@" > "$B/ordini.tmp" && mv "$B/ordini.tmp" "$B/ordini.txt"
  for i in $(seq 1 ${ATTESA:-110}); do
    sleep 1
    if [ "$(grep -c FATTO "$B/diario.txt")" -gt "$n" ] || grep -q 'banco finito\|spenta' "$B/diario.txt"; then break; fi
  done
  tail -n $(($# + 1)) "$B/diario.txt"
  grep -E 'SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR.*(gd|shader)' "$B/uscita.txt" | tail -4 ;;
spegni) echo esci > "$B/ordini.txt" ;;
esac
