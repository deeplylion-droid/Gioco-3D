#!/bin/bash
# I semi dello spot (scenes/spot/spot_semi.json): si girano solo quei pezzi e si montano dentro lo spot approvato, ai loro
# secondi. Durata, voce, musica e sottotitoli non cambiano. L'originale resta in assets_src/spot/spot_060.ogv.
#   bash tools/spot/registra_semi.sh             gira tutto e rifà spot.ogv e spot_b.ogv (la settima sedia occupata)
#   bash tools/spot/registra_semi.sh gira A s_festa   gira un pezzo solo, versione A o B
#   bash tools/spot/registra_semi.sh monta       solo il montaggio, coi pezzi già girati
set -e
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="${SPOT_OUT:-/home/user/spot_registrazione}"; PREP="${SPOT_PREP:-2}"; FPS=30; RIS="${SPOT_RIS:-1280x720}"
PRIMA="$QUI/assets_src/spot/spot_060.ogv"; mkdir -p "$OUT/A" "$OUT/B" "$(dirname "$PRIMA")"
[ -f "$PRIMA" ] || cp "$QUI/godot/assets/spot/spot.ogv" "$PRIMA"
JSON="$QUI/godot/scenes/spot/spot_semi.json"
gira() {   # versione, segmento
	flock /home/user/tools/render.lock env SPOT_SETTIMA=$([ "$1" = B ] && echo 1 || echo 0) xvfb-run -a -s "-screen 0 ${RIS}x24" \
		godot --path "$QUI/godot" --rendering-driver vulkan --resolution "$RIS" --fixed-fps $FPS --write-movie "$OUT/$1/$2.avi" \
		--script res://tests/run.gd -- res://scripts/spot/regia_spot.gd "$2" "$PREP" 2>&1 | grep -E "SCRIPT ERROR|spot:|Done" -A1 | head -6
	ls -la "$OUT/$1/$2.avi"
}
monta() {  # versione, uscita
	python3 - "$JSON" "$OUT" "$1" "$2" "$PRIMA" "$PREP" <<'P'
import json, subprocess, sys
js, out, v, uscita, prima, prep = sys.argv[1:]
import os
pezzi = []
for s in json.load(open(js))['segmenti']:
    q = s['inquadrature'][0]
    f = f"{out}/{v}/{s['nome']}.avi"
    if not os.path.exists(f): f = f"{out}/A/{s['nome']}.avi"
    pezzi.append((round(q['inizio'] * 30), round(q['durata'] * 30), f))
pezzi.sort()
ingressi, filtri, etichette, qui = ['-i', prima], [], [], 0
def taglia(sorg, da, quanti):
    k = len(etichette)
    filtri.append(f"[{sorg}:v]trim=start_frame={da}:end_frame={da + quanti},setpts=PTS-STARTPTS,fps=30,format=yuv420p,setsar=1[p{k}]" if quanti else f"[{sorg}:v]trim=start_frame={da},setpts=PTS-STARTPTS,fps=30,format=yuv420p,setsar=1[p{k}]")
    etichette.append(f"[p{k}]")
for i, (da, quanti, f) in enumerate(pezzi):
    if da > qui: taglia(0, qui, da - qui)
    ingressi += ['-i', f]; taglia(i + 1, round(float(prep) * 30), quanti); qui = da + quanti
taglia(0, qui, 0)
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *ingressi, '-filter_complex', ';'.join(filtri) + ';' + ''.join(etichette) + f"concat=n={len(etichette)}:v=1:a=0,noise=alls=2:allf=t[v]", '-map', '[v]', '-an', '-r', '30', '-c:v', 'libtheora', '-q:v', '8', uscita], check=True)
print(uscita, os.path.getsize(uscita) // 1024, 'KB', subprocess.run(['ffprobe', '-v', 'error', '-count_packets', '-show_entries', 'stream=nb_read_packets', '-of', 'csv=p=0', uscita], capture_output=True, text=True).stdout.strip(), 'fotogrammi')
P
}
case "$1" in
	gira) gira "$2" "$3" ;;
	monta) monta A "$QUI/godot/assets/spot/spot.ogv"; [ -f "$OUT/B/s_festa.avi" ] && monta B "$QUI/godot/assets/spot/spot_b.ogv" ;;
	*) for s in s_bagnino s_festa s_voltati; do gira A $s; done; for s in s_festa s_voltati; do gira B $s; done; bash "$0" monta ;;
esac
