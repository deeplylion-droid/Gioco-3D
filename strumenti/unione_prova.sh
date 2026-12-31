#!/bin/bash
# unione_prova.sh <ramo da spingere, o -> <ramo di partenza> <ramo...>: unisce in memoria i rami uno dopo l'altro (senza worktree) e, se si chiede, spinge il risultato: serve a far girare la CI
# su quello che le squadre hanno già, prima delle consegne. Si ferma al primo conflitto e dice quali file.
set -u; cd /home/user/Gioco-3D || exit 1
DOVE=$1; P=$(git rev-parse "$2"); shift 2
for r in "$@"; do
  S=$(git rev-parse "$r"); if git merge-base --is-ancestor "$S" "$P"; then echo "$r: già dentro"; continue; fi
  F=$(git merge-tree --write-tree --name-only "$P" "$S"); e=$?
  if [ $e != 0 ]; then echo "$r: CONFLITTI"; echo "$F" | sed -n '2,/^$/p'; exit 2; fi
  P=$(printf 'Unione di prova: %s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01Ub9Z8mJaiFbdfRfYi8QhGz\n' "$r" | git commit-tree "$(echo "$F" | head -1)" -p "$P" -p "$S" -F -)
  echo "$r: unito ($(git diff --shortstat "$P^1" "$P"))"
done
echo "$P"
[ "$DOVE" = - ] || { git push -q -f origin "$P:refs/heads/$DOVE" 2>&1 | grep -v "^remote" ; echo "spinto su $DOVE"; }
