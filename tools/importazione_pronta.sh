#!/usr/bin/env bash
# Scarica l'importazione del progetto già fatta da GitHub (workflow «Importazione pronta») e la estrae in godot/, così
# su una macchina nuova non si aspetta quasi un'ora. Poi Godot importa solo quello che è cambiato.
# Uso: bash tools/importazione_pronta.sh   (dalla radice del repository; se non riesce, fa l'importazione normale)
set -uo pipefail
cd "$(dirname "$0")/.."
REPO="deeplylion-droid/Gioco-3D"
TMP="$(mktemp -d /home/user/importazione.XXXX 2>/dev/null || mktemp -d)"
esito=1
ID=$(gh api "repos/$REPO/actions/artifacts?name=importazione-pronta&per_page=5" --jq '[.artifacts[] | select(.expired|not)][0].id' 2>/dev/null || true)
if [ -n "${ID:-}" ] && [ "$ID" != "null" ]; then
  for prova in 1 2 3; do
    if gh api "repos/$REPO/actions/artifacts/$ID/zip" > "$TMP/pacchetto.zip" && python3 -c "import sys,zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$TMP/pacchetto.zip" "$TMP"; then
      rm -f "$TMP/pacchetto.zip"
      command -v zstd >/dev/null || apt-get install -y -q zstd >/dev/null 2>&1
      if zstd -d -q -c "$TMP/importazione.tar.zst" | tar -xf - -C godot; then esito=0; echo "importazione pronta estratta (commit $(cut -c1-8 "$TMP/commit.txt"))"; fi
      break
    fi
    sleep $((prova * 5))
  done
fi
rm -rf "$TMP"
if [ $esito -ne 0 ]; then
  echo "importazione pronta non disponibile: faccio quella normale (lunga)"
  exec bash tools/godot_importa.sh godot
fi
# Nel pacchetto ci sono anche i file del repository che l'importazione cambia (i .import): sono quelli del commit del
# pacchetto, e coprirebbero le versioni nuove. Si rimettono quelli di qui, poi la conversione rifà le stesse modifiche.
git ls-files -m -z godot | xargs -0 -r git checkout -q --
python3 tools/godot_vram_textures.py godot
exec bash tools/godot_importa.sh godot
