#!/bin/bash
# rifà il mostro-squalo A2 da capo: pesi, controlli, GLB. Con "foglio" rifà anche il foglio delle pose (Blender, col lucchetto).
set -e
cd "$(dirname "$0")"
PY=${PY:-/home/user/tools/blender-venv/bin/python}
export SQUALO2_LAVORO=${SQUALO2_LAVORO:-/tmp/squalo2} OMP_NUM_THREADS=${OMP_NUM_THREADS:-2}
$PY pesi.py
$PY controlli.py
$PY esporta.py --pose
$PY controlli.py --glb
$PY risveglio.py --esporta      # la scena dell'inizio nel modello del gioco, e i suoi tempi
if [ "$1" = foglio ]; then
	for g in 0,1,2 3,4,5 6,7,8 9,40,50; do flock /home/user/tools/render.lock timeout 235 $PY foglio.py scatta $g 560 30; done
	$PY foglio.py monta ../../../docs/report/mascotte/squalo2/pose_estreme.jpg 560
	$PY foglio.py bocca ../../../docs/report/mascotte/squalo2/bocca_da_vicino.jpg 560
fi
