#!/bin/bash
# Gli scatti della griglia di una parte del capitolo (godot/tests/griglia/scatti_griglia.gd), sotto il render.lock.
#   tools/griglia/scatta.sh <parte> <cartella> [viste|cartoline]
# PROGETTO: la radice di un altro checkout (per esempio la 0.6.1) da fotografare con le stesse viste; PRESET (alto);
# RISOLUZIONE (640x360; 1280x720 per le cartoline).
set -eu
QUI=$(cd "$(dirname "$0")/../.." && pwd); P=$(cd "${PROGETTO:-$QUI}" && pwd)
[ "$P" = "$QUI" ] || { mkdir -p "$P/godot/tests/griglia"; cp "$QUI"/godot/tests/griglia/*.gd "$P/godot/tests/griglia/"; }
export VISTE=${VISTE:-$QUI/docs/griglia/viste.json} RISOLUZIONE=${RISOLUZIONE:-640x360} LIMITE_MB=${LIMITE_MB:-14000}
export LOG=${LOG:-/tmp/griglia_$1.log}
C=$(mkdir -p "$2" && cd "$2" && pwd)
exec bash "$P/tools/scatto_sicuro.sh" res://tests/griglia/scatti_griglia.gd "$1" "$C" "${3:-}"
