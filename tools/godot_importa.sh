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
  rm -f "$log"
}
importa
python3 tools/godot_vram_textures.py "$P"
importa
# (alcune texture estratte, come quelle della medusa, nascono solo con la seconda importazione: un altro giro)
python3 tools/godot_vram_textures.py "$P"
importa
echo "godot_importa: importazione finita (texture estratte in VRAM)"
