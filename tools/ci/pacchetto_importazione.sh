#!/usr/bin/env bash
# I due pacchetti del primo lavoro della CI:
#   cartella      tutto quello che serve ai lavori dopo (godot/ importato, tools/, docs/), senza .git: scaricarlo dura meno di un
#                 minuto, un checkout quasi tre (la cartella pesa 2 GB)
#   importazione  solo quello che l'importazione ha creato o cambiato, per tools/importazione_pronta.sh
# Uso: pacchetto_importazione.sh cartella|importazione <dove metterlo>
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p "$2"
git rev-parse HEAD > "$2/commit.txt"
case "$1" in
  cartella) tar --exclude=__pycache__ -cf - godot tools docs/release docs/tecnico | zstd -1 -T0 -q -f -o "$2/cartella.tar.zst" ;;
  importazione) (cd godot && git ls-files -o -m -z . | tar --null -T - -cf -) | zstd -3 -T0 -q -f -o "$2/importazione.tar.zst" ;;
  *) echo "uso: $0 cartella|importazione <dove>"; exit 2 ;;
esac
ls -la "$2"
