#!/bin/bash
# Rigira le inquadrature dei semi dello spot nel set vero: la sala della v0.6.1, quella dello spot approvato.
# Uso (dalla radice): bash tools/spot/set_061/gira.sh <cartella delle riprese>      poi: python3 tools/spot/semi_spot.py <cartella>
# La prima volta importa tutto il progetto vecchio (circa 25 minuti), poi le riprese ne prendono altri 30.
set -e
QUI=$(cd "$(dirname "$0")/../../.." && pwd); D=$(mkdir -p "$1" && cd "$1" && pwd); W=${SET_061:-/home/user/wt/spot061}
if [ ! -d "$W/godot" ]; then
	git -C "$QUI" worktree add -f --no-checkout "$W" v0.6.1
	git -C "$W" sparse-checkout set godot; git -C "$W" checkout -q
fi
mkdir -p "$W/godot/assets/spotset"
cp "$QUI"/assets_src/spot/semi/set_061/* "$QUI/assets_src/spot/semi/costume_pulito.jpg" "$W/godot/assets/spotset/"
cp "$QUI/godot/assets/models/mascotte/mostro_squalo_A_rig.glb" "$W/godot/assets/spotset/squalo.glb"
cp "$QUI"/tools/spot/set_061/*.gd "$W/godot/scripts/spot/"
flock /home/user/tools/render.lock godot --headless --path "$W/godot" --import > /dev/null 2>&1
gira() {
	flock /home/user/tools/render.lock xvfb-run -a -s "-screen 0 1280x720x24" godot --path "$W/godot" --rendering-driver vulkan \
		--resolution 1280x720 --fixed-fps 30 --script res://tests/run.gd -- res://scripts/spot/regia_set.gd 5_8_jilly "$@" 2>&1 | grep -E "SET (pronto|fatto)|SCRIPT ERROR" || true
}
gira 1 "$D/bagnino" A 498-569 bagnino
gira 2 "$D/festaA" A 570-779
gira 1 "$D/festaB" B 712-779
VOLTATI=1 gira 1 "$D/volA" A 776-779
VOLTATI=1 gira 1 "$D/volB" B 776-779
