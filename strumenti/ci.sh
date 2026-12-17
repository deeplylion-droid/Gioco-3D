#!/usr/bin/env bash
# Letture della CI con gh api (il server GitHub MCP non c'è più).
# Uso:  ci.sh run <branch> [quanti]     ultimi run di un branch
#       ci.sh stato <run_id>            stato di un run
#       ci.sh passi <run_id>            passi non verdi o in corso del run (compatto)
#       ci.sh coda <run_id> [righe]     coda del log dei job falliti
R=deeplylion-droid/Gioco-3D
case "$1" in
  run)   gh api "repos/$R/actions/runs?branch=$2&per_page=${3:-3}" --jq '.workflow_runs[] | "\(.id)  \(.name)  \(.status)/\(.conclusion // "-")  \(.head_sha[0:8])  \(.run_started_at) -> \(.updated_at)"' ;;
  stato) gh api "repos/$R/actions/runs/$2" --jq '"\(.id)  \(.name)  \(.status)/\(.conclusion // "-")  \(.head_branch)  \(.head_sha[0:8])  \(.run_started_at) -> \(.updated_at)"' ;;
  passi) gh api "repos/$R/actions/runs/$2/jobs?per_page=30" --jq '.jobs[] | "JOB \(.id) \(.name) \(.status)/\(.conclusion // "-")", (.steps[] | select(.conclusion != "success" and .conclusion != "skipped") | "   \(.number) \(.status)/\(.conclusion // "-") \(.started_at // "") \(.name[0:90])")' ;;
  coda)  for j in $(gh api "repos/$R/actions/runs/$2/jobs?per_page=30" --jq '.jobs[] | select(.conclusion=="failure") | .id'); do echo "== job $j"; gh api "repos/$R/actions/jobs/$j/logs" 2>/dev/null | tail -n "${3:-40}" | cut -c1-400; done ;;
  *) echo "uso: ci.sh run|stato|passi|coda ..." ;;
esac
