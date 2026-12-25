#!/usr/bin/env bash
# Prepara Godot in un lavoro della CI: il binario e i template (dalla cache se ci sono) e, davanti al godot vero,
# l'involucro che rilancia una volta solo il crash noto del renderer finto (docs/tecnico/crash_renderer_finto.md).
set -euo pipefail
cd "$(dirname "$0")/../.."
bash tools/godot_ci_setup.sh
mkdir -p "$HOME/godot-involucro"
install -m 755 tools/ci/godot_involucro.sh "$HOME/godot-involucro/godot"
# GITHUB_PATH mette davanti l'ultima riga: l'involucro sta prima del godot vero
echo "$GODOT_BIN_DIR" >> "$GITHUB_PATH"
echo "$HOME/godot-involucro" >> "$GITHUB_PATH"
