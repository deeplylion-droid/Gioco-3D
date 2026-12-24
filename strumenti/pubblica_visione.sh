#!/usr/bin/env bash
# Mette su lavoro/stupore i documenti dei reparti (tutti quelli presenti), le decisioni e le prove raccolte.
# Uso: pubblica_visione.sh "<titolo del commit>"
# Il repository è pubblico: da racconto.md esce solo il paragrafo «la verità della casa» (2.3), che il gioco non dirà mai.
set -euo pipefail
S=/tmp/claude-0/s/039842774802/scratchpad; L=/home/user/lettura/visione; C=/home/user/coordinatore/visione
cd /home/user/Gioco-3D
git fetch -q --filter=blob:none origin +refs/heads/lavoro/stupore:refs/remotes/origin/lavoro/stupore
mkdir -p $S/imp/pub; rm -f $S/imp/pub/*.md
printf '%s\n' "$1 [skip ci]" > $S/imp/msg_pv
A=()
for f in $L/*.md; do
  n=$(basename $f); p=$f
  if [ "$n" = racconto.md ]; then
    p=$S/imp/pub/$n
    python3 - "$f" "$p" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf-8").read()
righe = t.split("\n")
fuori = [r for r in righe if not r.startswith("**12 agosto 1997**")]
if len(righe) - len(fuori) != 1:
    raise SystemExit("racconto.md: il paragrafo della verità non si riconosce più, controlla prima di pubblicare")
fuori = ["(Il paragrafo con la verità sta fuori dal repository, che è pubblico: ce l'ha il direttore creativo. Chi ha un dubbio di coerenza chiede.)"
         if r.startswith("### 2.3") else r for r in fuori]
i = [k for k, r in enumerate(righe) if r.startswith("### 2.3")][0]
fuori.insert(i, righe[i])
t = "\n".join(fuori)
t = t.replace("La 2.3 dice quello che il gioco non dirà mai, e il repository è pubblico: chi dirige decida se tenerla fuori.", "La 2.3 è tenuta fuori dal repository.")
open(sys.argv[2], "w", encoding="utf-8").write(t)
PY
  fi
  A+=("docs/visione/reparti/$n=$p")
done
for f in $C/*.md; do [ "$(basename $f)" = SQUADRE.md ] || A+=("docs/visione/$(basename $f)=$f"); done
if [ -d $S/labs ]; then while IFS= read -r f; do A+=("labs/visione/${f#$S/labs/}=$f"); done < <(find $S/labs -type f); fi
SHA=$(python3 /home/user/coordinatore/strumenti/aggiungi.py origin/lavoro/stupore $S/imp/msg_pv "${A[@]}" | tail -1)
[ -n "${PROVA:-}" ] && { echo "prova: $SHA"; exit 0; }
git push origin $SHA:refs/heads/lavoro/stupore 2>&1 | tail -1
echo $SHA
