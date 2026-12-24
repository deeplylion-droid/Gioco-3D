#!/usr/bin/env bash
# Mette su lavoro/stupore i documenti dei reparti (tutti quelli presenti), le decisioni e le prove raccolte.
# Uso: pubblica_visione.sh "<titolo del commit>"
set -euo pipefail
S=/tmp/claude-0/s/039842774802/scratchpad; L=/home/user/lettura/visione; C=/home/user/coordinatore/visione
cd /home/user/Gioco-3D
git fetch -q --filter=blob:none origin +refs/heads/lavoro/stupore:refs/remotes/origin/lavoro/stupore
printf '%s\n' "$1 [skip ci]" > $S/imp/msg_pv
A=()
for f in $L/*.md; do A+=("docs/visione/reparti/$(basename $f)=$f"); done
for f in $C/*.md; do [ "$(basename $f)" = SQUADRE.md ] || A+=("docs/visione/$(basename $f)=$f"); done
if [ -d $S/labs ]; then while IFS= read -r f; do A+=("labs/visione/${f#$S/labs/}=$f"); done < <(find $S/labs -type f); fi
SHA=$(python3 /home/user/coordinatore/strumenti/aggiungi.py origin/lavoro/stupore $S/imp/msg_pv "${A[@]}" | tail -1)
git push origin $SHA:refs/heads/lavoro/stupore 2>&1 | tail -1
echo $SHA
