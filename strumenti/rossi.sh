#!/bin/bash
# rossi.sh <run>: i test rossi dei lavori finiti di un giro della CI, dai registri
R=deeplylion-droid/Gioco-3D
gh api "repos/$R/actions/runs/$1/jobs?per_page=40" --jq '.jobs[]|select(.conclusion=="failure")|[.id,.name]|@tsv' | while read -r id n; do
  echo "=== $n ($id)"; gh api "repos/$R/actions/jobs/$id/logs" 2>/dev/null | sed 's/^[0-9TZ:.-]* //' > /tmp/rossi_$id.txt
  grep -E "ROSSO|rosso:|^ *KO |FALLITO|esce [1-9]|Error: Process|non c'è|controllo_" /tmp/rossi_$id.txt | sort | uniq -c | sort -rn | cut -c1-260 | head -${2:-25}
done
