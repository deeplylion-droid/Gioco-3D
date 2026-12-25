#!/usr/bin/env python3
"""I semi dello spot (docs/visione/reparti/apertura.md, 3.5 e 4), girati DENTRO il set vero dello spot approvato: la sala della
v0.6.1, con la sua luce e le sue ombre. Qui si montano al posto degli stessi fotogrammi di assets_src/spot/spot_060.ogv.
Durata, voce, musica e sottotitoli non cambiano.
  16,6-19,0  il bagnino preme tre volte sul petto di un manichino da soccorso, a bordo piscina
  19,0-26,0  la stessa carrellata su Jilly, con sei cappellini di spalle e una sedia da adulto vuota
  34,2       quattro fotogrammi: sono tutti voltati verso di te
spot.ogv è la prima volta; spot_b.ogv è la seconda, con la settima sedia occupata.

Rifare le riprese (circa 40 minuti): tools/spot/set_061/gira.sh. Montare: python3 tools/spot/semi_spot.py <cartella delle riprese>"""
import os, shutil, subprocess, sys
D = sys.argv[1]
PRIMA, ESCE = 'assets_src/spot/spot_060.ogv', os.environ.get('ESCE', 'godot/assets/spot/')
QUALITA = os.environ.get('QUALITA', '5.2')
T = os.path.join(D, 'montaggio'); shutil.rmtree(T, ignore_errors=True)
os.makedirs(T + '/A'); os.makedirs(T + '/B'); os.makedirs(T + '/base')
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', PRIMA, '-fps_mode', 'cfr', '-r', '30', '-start_number', '0', T + '/base/%04d.png'], check=True)
quanti = len(os.listdir(T + '/base')); assert quanti == 1290, quanti
# fotogramma dello spot -> ripresa: [primo, ultimo, cartella, primo file]
MONTA = {'A': [(498, 569, 'bagnino', 498), (570, 779, 'festaA', 570), (1026, 1029, 'volA', 776)]}
MONTA['B'] = [(498, 569, 'bagnino', 498), (570, 711, 'festaA', 570), (712, 779, 'festaB', 712), (1026, 1029, 'volB', 776)]
for v, file in (('A', 'spot.ogv'), ('B', 'spot_b.ogv')):
    for i in range(quanti):
        da = f'{T}/base/{i:04d}.png'
        for a, b, c, p in MONTA[v]:
            if a <= i <= b: da = f'{D}/{c}/{p + i - a:04d}.png'
        os.symlink(os.path.abspath(da), f'{T}/{v}/{i:04d}.png')
    # un denoise leggero: la grana, le righe e il tracking li mette dal vivo lo shader (shaders/spot/vhs.gdshader)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-framerate', '30', '-start_number', '0', '-i', f'{T}/{v}/%04d.png',
        '-vf', 'hqdn3d=2:1:3:3,format=yuv420p', '-an', '-r', '30', '-c:v', 'libtheora', '-q:v', QUALITA, '-g', '120', ESCE + file], check=True)
    print(file, round(os.path.getsize(ESCE + file) / 1e6, 1), 'MB', flush=True)
