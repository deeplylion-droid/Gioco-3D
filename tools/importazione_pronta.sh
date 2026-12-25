#!/usr/bin/env bash
# Scarica l'importazione del progetto già fatta da GitHub (workflow «Importazione pronta») e la estrae in godot/, così
# su una macchina nuova non si aspetta quasi un'ora. Poi Godot importa solo quello che è cambiato.
# Uso: bash tools/importazione_pronta.sh   (dalla radice del repository; se non riesce, fa l'importazione normale)
set -uo pipefail
cd "$(dirname "$0")/.."
REPO="deeplylion-droid/Gioco-3D"
TMP="$(mktemp -d /home/user/importazione.XXXX 2>/dev/null || mktemp -d)"
esito=1
# Sono più di 4 GB e la connessione può cadere a metà: si riprende da dove era arrivata, con un indirizzo nuovo ogni volta
# (quello firmato scade), finché la misura è quella giusta.
scarica() {
  local id="$1" dove="$2" misura="$3" url fatti
  for _ in $(seq 1 25); do
    fatti=$(stat -c %s "$dove" 2>/dev/null || echo 0)
    [ "$fatti" -ge "$misura" ] && return 0
    url=$(curl -sI -H "Authorization: Bearer ${GH_TOKEN:-${GITHUB_TOKEN:-x}}" "https://api.github.com/repos/$REPO/actions/artifacts/$id/zip" \
      | tr -d '\r' | sed -n 's/^[Ll]ocation: //p' | tail -1)
    [ -n "$url" ] && curl -sS -C - -o "$dove" "$url" 2>/dev/null
    sleep 2
  done
  [ "$(stat -c %s "$dove" 2>/dev/null || echo 0)" -ge "$misura" ]
}
ID=$(gh api "repos/$REPO/actions/artifacts?name=importazione-pronta&per_page=5" --jq '[.artifacts[] | select(.expired|not)][0].id' 2>/dev/null || true)
if [ -n "${ID:-}" ] && [ "$ID" != "null" ]; then
  MISURA=$(gh api "repos/$REPO/actions/artifacts/$ID" --jq .size_in_bytes 2>/dev/null || echo 1)
  for prova in 1 2 3; do
    if { scarica "$ID" "$TMP/pacchetto.zip" "$MISURA" || gh api "repos/$REPO/actions/artifacts/$ID/zip" > "$TMP/pacchetto.zip"; } && python3 -c "import sys,zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$TMP/pacchetto.zip" "$TMP"; then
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
python3 tools/texture_comuni.py rinfresca || true   # l'elenco delle texture condivise vale all'importazione dei modelli
exec bash tools/godot_importa.sh godot
