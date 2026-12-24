#!/bin/bash
# Gli scatti nuovi che le squadre hanno spinto in docs/visione/scatti/, rimpiccioliti per guardarli.
#   tools/griglia/anteprime.sh <cartella> <ramo>...     (senza lavoro/); salta quelli già presi con lo stesso contenuto
cd "$(dirname "$0")/../.." || exit 1
C=$1; shift; mkdir -p "$C/visti"
for r in "$@"; do
	git fetch -q --depth 1 origin "+lavoro/$r:refs/remotes/origin/lavoro/$r" 2>/dev/null
	git ls-tree -r "origin/lavoro/$r" docs/visione/scatti 2>/dev/null | while read -r _ _ sha f; do
		[ -e "$C/visti/$sha" ] && continue
		o="$C/${r}__$(basename "$f")"; git cat-file blob "$sha" > "$o"; touch "$C/visti/$sha"
		python3 -c "import sys;from PIL import Image;i=Image.open(sys.argv[1]).convert('RGB');i.thumbnail((1400,1400));i.save(sys.argv[1],quality=88);print(sys.argv[1],i.size)" "$o"
	done
done
