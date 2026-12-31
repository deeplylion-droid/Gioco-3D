#!/bin/bash
# unisci_squadra.sh <ramo> "<messaggio>": unisce il ramo di una squadra in lavoro/misto (worktree wt/z/misto). Se ci sono conflitti li elenca e si ferma lì.
python3 /home/user/coordinatore/strumenti/storia_intera.py >/dev/null; set -u; cd /home/user/wt/z/misto || exit 1
[ -z "$(git status --porcelain)" ] || { echo "il ramo comune ha file cambiati:"; git status --short | head; exit 1; }
MSG="$2

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Ub9Z8mJaiFbdfRfYi8QhGz"
if git merge --no-ff -q -m "$MSG" "$1"; then git log --oneline -1 | cat; else git diff --name-only --diff-filter=U; echo "CONFLITTI: risolvere in $(pwd), poi git commit --no-edit"; exit 2; fi
