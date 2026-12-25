#!/bin/bash
# Importa il progetto Godot come la CI: prima importazione, texture estratte dai GLB in VRAM
# compressa (tools/godot_vram_textures.py), seconda importazione, e di nuovo conversione e importazione
# (alcune texture estratte nascono solo con la seconda).
# Senza il passaggio in mezzo le texture estratte restano Lossless, cioè non compresse in memoria
# video: sul renderer software (llvmpipe) sono circa 5 GB in più e la sala non entra in memoria.
# Uso: bash tools/godot_importa.sh [cartella del progetto, predefinita: godot]
set -e
cd "$(dirname "$0")/.."
P=${1:-godot}
GODOT=${GODOT:-godot}
# In CI un'importazione che esce con un errore ferma tutto e si vede il perché; in una sessione si va avanti.
importa() {
  local log; log="$(mktemp)"
  if ! "$GODOT" --headless --path "$P" --import > "$log" 2>&1 && [ "${GITHUB_ACTIONS:-}" = true ]; then
    tail -60 "$log"; echo "::error::l'importazione del progetto esce con un errore"; exit 1
  fi
  grep -oE "resolved to res://.* couldn't be imported" "$log" | sed -E "s/^resolved to //; s/ couldn't be imported$//" >> "$INCORPORATE" || true
  rm -f "$log"
}
# Da zero, qualche texture dei GLB non fa in tempo a essere estratta, e Godot la mette NON compressa dentro il modello
# («It will be loaded directly instead, uncompressed»): le importazioni dopo comprimono il file estratto ma il modello
# resta com'era (25 dicembre: 16 texture dei bambini e di lei, 53 MB in più nella sola infermeria). Qui i modelli colpiti si
# rifanno, adesso che le loro texture ci sono.
INCORPORATE="$(mktemp)"
rifai_modelli() {
  python3 - "$P" "$INCORPORATE" <<'PY'
import glob, os, sys
progetto, elenco = sys.argv[1:]
modelli = set()
for riga in {r.strip() for r in open(elenco, encoding="utf-8") if r.strip()}:
    cartella, nome = os.path.split(riga.removeprefix("res://"))
    glb = [f for f in os.listdir(os.path.join(progetto, cartella)) if f.endswith((".glb", ".gltf")) and nome.startswith(f.rsplit(".", 1)[0] + "_")]
    if not glb:
        sys.exit(f"::error::{riga}: non so di che modello è")
    modelli.add(max(glb, key=len))
for m in sorted(modelli):
    for f in glob.glob(os.path.join(progetto, ".godot/imported", glob.escape(m) + "-*")):
        os.remove(f)
print(f"modelli con texture non compresse incorporate, da rifare: {len(modelli)} {' '.join(sorted(modelli))}")
PY
}
importa
python3 tools/godot_vram_textures.py "$P"
importa
# (alcune texture estratte, come quelle della medusa, nascono solo con la seconda importazione: un altro giro)
python3 tools/godot_vram_textures.py "$P"
importa
if [ -s "$INCORPORATE" ]; then
  rifai_modelli
  : > "$INCORPORATE"
  importa
  if [ -s "$INCORPORATE" ]; then
    echo "::error::texture ancora incorporate non compresse nei modelli:"; sort -u "$INCORPORATE"
    exit 1
  fi
fi
rm -f "$INCORPORATE"
echo "godot_importa: importazione finita (texture estratte in VRAM)"
