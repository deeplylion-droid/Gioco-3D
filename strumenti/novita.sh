#!/bin/bash
# novita.sh [secondi]: aspetta la prima novità (un commit di una squadra, un giro o un lavoro finito) e la dice. Al massimo i secondi dati (predefinito 280).
set -u; FINE=$(( $(date +%s) + ${1:-280} )); STATO=/tmp/novita_stato.txt
foto() {
  for b in scena sala materiali regole squalo collaudo-mezzo collaudo-fine; do echo "commit $b $(git -C /home/user/wt/z/$b log --format='%h %s' -1 | cut -c1-110)"; done
  gh api "repos/deeplylion-droid/Gioco-3D/actions/runs?per_page=14" --jq '.workflow_runs[] | select(.status=="completed") | "giro \(.id) \(.head_branch) \(.head_sha[0:10]) \(.status) \(.conclusion // "-")"' 2>/dev/null
}
[ -f $STATO ] || foto > $STATO
while :; do
  foto > $STATO.nuovo
  if [ "$(wc -l < $STATO.nuovo)" -gt 7 ] && ! diff -q $STATO $STATO.nuovo >/dev/null; then date -u +%H:%M:%S; diff $STATO $STATO.nuovo | grep '^>' ; mv $STATO.nuovo $STATO; exit 0; fi
  [ $(date +%s) -ge $FINE ] && { date -u +"%H:%M:%S niente di nuovo"; exit 0; }
  sleep 25
done
