#!/bin/bash
# Scatti della luce di una zona (godot/tests/scatti_luce.gd, lì l'uso), sotto il render.lock e con la guardia della memoria.
#   tools/luce/scatti_luce.sh zona=tecnici cartella=/tmp/prova viste=tutte stati=viva,morta
# Per provare le luci dal vivo senza ricaricare la zona a ogni prova: banco=/tmp/banco (vedi _banco in scatti_luce.gd).
# RISOLUZIONE (960x540 di serie; 1920x1080 per le cartoline), LOG (/tmp/scatti_luce.log).
export RISOLUZIONE=${RISOLUZIONE:-960x540} LOG=${LOG:-/tmp/scatti_luce.log}
bash "$(dirname "$0")/../memoria_di_scorta.sh"
export LIMITE_MB=${LIMITE_MB:-29000}
[[ "$*" == *banco=* ]] && export ATTESA_FERMO=1000000   # il banco sta fermo ad aspettare
exec bash "$(dirname "$0")/../scatto_sicuro.sh" res://tests/scatti_luce.gd "$@"
