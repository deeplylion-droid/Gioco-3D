#!/usr/bin/env python3
"""I semi dello spot (docs/visione/reparti/apertura.md, 3.5 e 4): le figure disegnate da tests/apertura/regia_semi.gd si montano
sopra le riprese approvate (assets_src/spot/spot_060.ogv). Durata, voce, musica e sottotitoli non cambiano.
  16,6-19,0  il bagnino preme tre volte sul petto di un pupazzo (sopra un fotogramma dell'inquadratura 3, da vicino)
  19,0-26,0  davanti a Jilly, di spalle, sei cappellini e una sedia da adulto vuota
  34,2       quattro fotogrammi: sono tutti voltati verso di te
spot.ogv è la prima volta; spot_b.ogv è la seconda, con la settima sedia occupata .
Uso (dalla radice): python3 tools/spot/semi_spot.py [cartella dei PNG]     (circa 10 minuti)"""
import os, shutil, subprocess, sys
D = sys.argv[1] if len(sys.argv) > 1 else '/home/user/spot_semi'
PRIMA, ESCE = 'assets_src/spot/spot_060.ogv', 'godot/assets/spot/'
PEZZI = {'bagnino': (498, 72), 'festa': (570, 210), 'voltati': (1026, 4)}     # primo fotogramma nello spot, quanti
ESCE = os.environ.get('ESCE', ESCE)
PULITO = os.environ.get('PULITO', 'hqdn3d=3:2:6:4,scale=960:540:flags=lanczos')
QUALITA = os.environ.get('QUALITA', '4')
for v in 'AB':
    for nome, (_, quanti) in PEZZI.items():
        c = f'{D}/{v}/{nome}'
        if v == 'B' and nome == 'bagnino': continue
        if os.path.isdir(c) and len(os.listdir(c)) == quanti: continue
        shutil.rmtree(c, ignore_errors=True)
        subprocess.run(['flock', '/home/user/tools/render.lock', 'xvfb-run', '-a', '-s', '-screen 0 320x240x24', 'godot', '--path', 'godot',
            '--rendering-driver', 'vulkan', '--resolution', '160x120', '--fixed-fps', '30', '--script', 'res://tests/run.gd', '--',
            'res://tests/apertura/regia_semi.gd', nome, v, c], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print(v, nome, len(os.listdir(c)), flush=True)
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', PRIMA, '-vf', 'select=eq(n\\,270)', '-frames:v', '1', f'{D}/fermo.png'], check=True)
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-loop', '1', '-framerate', '30', '-t', '2.4', '-i', f'{D}/fermo.png', '-framerate', '30', '-i', f'{D}/A/bagnino/%04d.png',
    '-filter_complex', '[0:v][1:v]overlay=format=auto,crop=720:405:560:315,scale=1280:720:flags=lanczos,unsharp=5:5:0.6,format=yuv420p[v]', '-map', '[v]', '-c:v', 'mjpeg', '-q:v', '2', f'{D}/bagnino.avi'], check=True)
for v, file in (('A', 'spot.ogv'), ('B', 'spot_b.ogv')):
    ing = ['-i', PRIMA, '-i', f'{D}/bagnino.avi', '-framerate', '30', '-i', f'{D}/{v}/festa/%04d.png', '-framerate', '30', '-i', f'{D}/{v}/voltati/%04d.png']
    f, qui = ['[0:v]setpts=N/30/TB[p0]'], 'p0'
    for k, nome in enumerate(PEZZI):
        f.append(f'[{k + 1}:v]setpts=PTS+{PEZZI[nome][0]}/30/TB[s{k}]')
        f.append(f'[{qui}][s{k}]overlay=eof_action=pass:repeatlast=0:format=auto[p{k + 1}]'); qui = f'p{k + 1}'
    # video pulito: la grana e le righe del nastro le mette lo shader (shaders/spot/vhs.gdshader); il rumore cotto dentro pesava 40 MB
    f.append(f'[{qui}]{PULITO},format=yuv420p[v]')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *ing, '-filter_complex', ';'.join(f), '-map', '[v]', '-an', '-r', '30',
        '-c:v', 'libtheora', '-q:v', QUALITA, '-g', '120', ESCE + file], check=True)
    print(file, os.path.getsize(ESCE + file) // 1048576, 'MB', flush=True)
