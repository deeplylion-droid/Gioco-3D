#!/usr/bin/env bash
# L'importazione del progetto (tutto quello che Godot ha creato o cambiato in godot/) in un file solo, da passare a un
# altro lavoro della CI o a una macchina nuova (tools/importazione_pronta.sh).
# Uso: pacchetto_importazione.sh fai <cartella>      pacchetto_importazione.sh estrai <cartella>
set -euo pipefail
cd "$(dirname "$0")/../.."
case "$1" in
  fai)
    mkdir -p "$2"
    # (senza le copie sporche: __pycache__ e simili stanno fuori da godot/)
    (cd godot && git ls-files -o -m -z . | tar --null -T - -cf - | zstd -3 -T0 -q -f -o "$2/importazione.tar.zst")
    git rev-parse HEAD > "$2/commit.txt"
    ls -la "$2"
    ;;
  estrai)
    zstd -d -q -c "$2/importazione.tar.zst" | tar -xf - -C godot
    if [ "$(cat "$2/commit.txt")" != "$(git rev-parse HEAD)" ]; then echo "l'importazione è di un altro commit"; exit 1; fi
    rm -f "$2/importazione.tar.zst"
    df -h / | tail -1
    ;;
  *) echo "uso: $0 fai|estrai <cartella>"; exit 2 ;;
esac
