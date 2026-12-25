#!/usr/bin/env bash
# Aspetta che un run della CI sia finito del tutto (anche con dei rossi già visti), poi stampa i lavori non verdi. Uso: aspetta_fine.sh <run>
while true; do
  S=$(gh api "repos/deeplylion-droid/Gioco-3D/actions/runs/$1" --jq '.status + " " + (.conclusion // "-") + " tentativo " + (.run_attempt|tostring)' 2>/dev/null)
  case "$S" in completed*) echo "RUN $S"; break;; esac
  sleep 45
done
gh api "repos/deeplylion-droid/Gioco-3D/actions/runs/$1/jobs?per_page=60" --jq '.jobs[] | select(.conclusion!="success") | "\(.name)|\(.conclusion)"'
date -u +%T
