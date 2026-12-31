#!/bin/bash
# robustezza.sh <thread del pool> <nuova|corsa|continua|f9> <quante> [dal giro]: tante partite di chi ha fretta, ognuna da un processo nuovo, senza schermo
# e coi thread di chi gioca (la CI ne ha 4, e certi blocchi con 4 non esistono: docs/tecnico/thread/LEGGIMI.md). Stampa i tempi e il peggiore; chi non
# arriva in LIMITE secondi è un blocco: si dice dove stavano i suoi thread, e alla fine si esce con 1.
set -u; FILI=$1; COSA=$2; QUANTE=$3; DAL=${4:-1}; LIMITE=${LIMITE:-180}
cd "$(dirname "$0")/../.." || exit 2
R=${REGISTRI:-build/registri}/robustezza_${COSA}_$FILI; mkdir -p "$R"
[ -f godot/override.cfg ] && cp godot/override.cfg "$R/override.prima"
rimetti() { if [ -f "$R/override.prima" ]; then mv "$R/override.prima" godot/override.cfg; else rm -f godot/override.cfg; fi; }
trap rimetti EXIT
printf '[threading]\n\nworker_pool/max_threads=%s\n' "$FILI" > godot/override.cfg
male=0; arrivate=0; tempi=(); morti=(); scatti=()
for ((k = DAL; k < DAL + QUANTE; k++)); do
  f=$R/$k.txt; dati=$(mktemp -d); t0=$(date +%s)
  # (coi magazzini di malloc di serie: con uno solo, come nelle prove col renderer, chi compila e chi gioca si aspettano a vicenda)
  XDG_DATA_HOME=$dati env -u MALLOC_ARENA_MAX godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/tecnica/partita_di_fretta.gd "$COSA" "$k" > "$f" 2>&1 &
  p=$!
  while kill -0 $p 2>/dev/null && [ $(($(date +%s) - t0)) -lt "$LIMITE" ]; do sleep 1; done
  if kill -0 $p 2>/dev/null; then
    { echo "FERMO DOPO $LIMITE s"; for t in /proc/$p/task/*; do echo "  $(cat "$t/comm") $(sed 's/.*) //; s/ .*//' "$t/stat") $(cat "$t/wchan")"; done; } >> "$f" 2>/dev/null
    kill -9 $p
  fi
  wait $p 2>/dev/null; e=$?
  riga=$(grep -m1 '^PARTITA ' "$f")
  if [ $e = 0 ] && [ -n "$riga" ]; then
    arrivate=$((arrivate + 1)); echo "  ok  $k: ${riga#PARTITA }"
    tempi+=("$(sed 's/.*si gioca dopo \([0-9]*\) ms.*/\1/' <<< "$riga")"); scatti+=($(grep -o 'fotogramma più lungo [0-9]*' <<< "$riga" | grep -o '[0-9]*$'))
    m=$(sed -n 's/.*si rigioca dopo \([0-9]*\) ms.*/\1/p' <<< "$riga"); [ -n "$m" ] && morti+=("$m")
  else
    male=$((male + 1)); echo "  FALLITO $k: esce $e dopo $(($(date +%s) - t0)) s"; tail -25 "$f" | sed 's/^/        /'
  fi
  # (chi è arrivato a una porta prima della sua zona)
  grep -h '^AttesaZone: .* pronta dopo' "$f" | sed 's/^/        /'
  # (gli errori degli script contano: una partita che arriva con un pezzo rotto non è riuscita)
  if grep -q 'SCRIPT ERROR\|ERROR: BUG\|  FALLITO' "$f"; then male=$((male + 1)); echo "  FALLITO $k: errori"; grep -m5 -A2 'SCRIPT ERROR\|ERROR: BUG\|  FALLITO' "$f" | sed 's/^/        /'; fi
  rm -rf "$dati"
done
ordina() { printf '%s\n' "$@" | sort -n; }
if [ ${#tempi[@]} -gt 0 ]; then
  echo "TEST: si gioca dopo $(ordina "${tempi[@]}" | sed -n "$((${#tempi[@]} / 2 + 1))p") ms (mediana), $(ordina "${tempi[@]}" | tail -1) ms il peggiore; fotogramma più lungo $(ordina "${scatti[@]}" | tail -1) ms"
fi
[ ${#morti[@]} -gt 0 ] && echo "TEST: morti, si rigioca dopo $(ordina "${morti[@]}" | sed -n "$((${#morti[@]} / 2 + 1))p") ms (mediana), $(ordina "${morti[@]}" | tail -1) ms il peggiore"
echo "TEST: $arrivate partite «$COSA» su $QUANTE arrivate con $FILI thread, $male falliti"
[ $male = 0 ]
