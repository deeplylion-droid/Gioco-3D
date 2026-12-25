#!/usr/bin/env bash
# I due pacchetti del primo lavoro della CI:
#   cartella      tutto quello che serve ai lavori dopo (godot/ importato, tools/, docs/), senza .git: scaricarlo dura meno di un
#                 minuto, un checkout quasi tre (la cartella pesa 2 GB)
#                 Senza le immagini e i modelli originali, che al gioco non servono più (legge quelli importati)
#   sorgenti      le immagini e i modelli originali, che servono solo a esportare
#   importazione  solo quello che l'importazione ha creato o cambiato, per tools/importazione_pronta.sh
# Uso: pacchetto_importazione.sh cartella|sorgenti|importazione <dove metterlo>
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p "$2"
# un'immagine o un modello col suo .import accanto
sorgenti() { find godot -path godot/.godot -prune -o -type f -name '*.import' -print | sed 's/\.import$//' | grep -iE '\.(glb|png|jpe?g|webp|exr|hdr)$' | while read -r f; do [ -f "$f" ] && echo "$f"; done; true; }
git rev-parse HEAD > "$2/commit.txt"
case "$1" in
  cartella) tar --exclude=__pycache__ --exclude-from=<(sorgenti) --no-wildcards --anchored -cf - godot tools docs/release docs/tecnico docs/visione/bilanci assets_src/audio assets_src/superfici/memoria | zstd -1 -T0 -q -f -o "$2/cartella.tar.zst" ;;
  sorgenti) sorgenti | tar -cf - -T - | zstd -1 -T0 -q -f -o "$2/sorgenti.tar.zst" ;;
  importazione) (cd godot && git ls-files -o -m -z . | tar --null -T - -cf -) | zstd -3 -T0 -q -f -o "$2/importazione.tar.zst" ;;
  *) echo "uso: $0 cartella|sorgenti|importazione <dove>"; exit 2 ;;
esac
ls -la "$2"
