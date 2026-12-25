#!/usr/bin/env bash
# Aspetta che cambi lo stato di un run della CI: esce al primo job rosso, quando un job indicato finisce, o alla fine del run.
# Uso: aspetta_ci.sh <run> [job da aspettare, es. "test (1)"]
R="$1"; J="${2:-}"
while true; do
  T=$(gh api "repos/deeplylion-droid/Gioco-3D/actions/runs/$R/jobs?per_page=60" --jq '.jobs[] | "\(.name)|\(.status)|\(.conclusion)"' 2>/dev/null)
  if [ -n "$T" ]; then
    if echo "$T" | grep -q "|failure"; then echo "ROSSO: $(echo "$T" | grep '|failure' | tr '\n' ' ')"; break; fi
    if [ -n "$J" ] && echo "$T" | grep -qF "$J|completed"; then echo "FINITO: $(echo "$T" | grep -F "$J|")"; break; fi
    S=$(gh api "repos/deeplylion-droid/Gioco-3D/actions/runs/$R" --jq '.status + " " + (.conclusion // "-")' 2>/dev/null)
    case "$S" in completed*) echo "RUN $S"; echo "$T"; break;; esac
  fi
  sleep 45
done
date -u +%T
