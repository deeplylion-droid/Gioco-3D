"""Il foglio dell'anteprima: la registrazione del livello vero (godot/tests/audio/anteprima_quarto.gd) col suono nuovo e con quello
della 0.6.1, una sopra l'altra: forma d'onda, quanto è forte istante per istante, e che cosa succede. E gli ascolti in OGG.
Uso: foglio_anteprima.py <cartella dove scrivere> [cartella di user://banco]"""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.io import wavfile

from lib_audio import SR, _ms_blocks, db, limiter, lufs, mono, n_of, write_ogg

L, H = 1600, 900


def leggi(d, nome):
    sr, x = wavfile.read(f'{d}/{nome}.wav')
    dati = json.load(open(f'{d}/{nome}.json'))
    x = x.astype(np.float64) / 32768
    k = len(x) / sr / dati['durata']
    # col volume generale di serie: quello che esce davvero dalle casse
    return x * db(dati['generale_db']), [(n, t * k) for n, t in dati['segni']], dati['generale_db']


def main():
    fuori = sys.argv[1]
    d = sys.argv[2] if len(sys.argv) > 2 else sorted(glob.glob(os.path.expanduser('~/.local/share/godot/app_userdata/*/banco')), key=os.path.getmtime)[-1]
    os.makedirs(fuori, exist_ok=True)
    font = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s) if os.path.exists('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf') else ImageFont.load_default(s)
    im = Image.new('RGB', (L, H), (14, 16, 20))
    g = ImageDraw.Draw(im)
    righe = [('anteprima_vecchia', '0.6.1', (120, 128, 140)), ('anteprima', 'adesso', (238, 158, 190))]
    x0, w = 70, L - 90
    print('| momento | ' + ' | '.join(t for _, t, _ in righe) + ' |\n|---|---|---|')
    tab = {}
    for k, (nome, titolo, col) in enumerate(righe):
        x, segni, gen = leggi(d, nome)
        dur = len(x) / SR
        y0 = 60 + k * 420
        g.text((x0, y0 - 40), f'{titolo}: quanto è forte (LUFS su 0,1 s, col volume di serie)', font=font(20), fill=(235, 235, 235))
        ms = -0.691 + 10 * np.log10(_ms_blocks(x, .1, .05) + 1e-12)
        gy = lambda v: y0 + 330 * (1 - (np.clip(v, -90, -10) + 90) / 80)
        for q in (-20, -40, -60, -80):
            g.line([(x0, gy(q)), (x0 + w, gy(q))], fill=(38, 42, 50))
            g.text((12, gy(q) - 9), str(q), font=font(15), fill=(150, 155, 165))
        m = np.abs(mono(x))
        for i in range(w):
            a, b = int(i / w * len(m)), int((i + 1) / w * len(m)) + 1
            p = m[a:b].max()
            t = 20 * np.log10(p + 1e-6)
            g.line([(x0 + i, y0 + 330), (x0 + i, gy(max(t, -90)))], fill=tuple(c // 4 for c in col))
        g.line([(x0 + i * .05 / dur * w, gy(v)) for i, v in enumerate(ms)], fill=col, width=2)
        for j, (n, t) in enumerate(segni):
            px = x0 + t / dur * w
            g.line([(px, y0), (px, y0 + 338)], fill=(70, 78, 92))
            g.text((px + 3, y0 + 334 + (j % 2) * 20), n, font=font(15), fill=(205, 210, 220))
            fine = segni[j + 1][1] if j + 1 < len(segni) else dur
            v = -0.691 + 10 * np.log10(_ms_blocks(x[n_of(t):n_of(fine)], .1, .05) + 1e-12)
            tab.setdefault(n, []).append(f'{np.median(v):.0f} (da {np.percentile(v, 3):.0f} a {v.max():.0f})')
        print('  ', titolo, f'integrata {lufs(x):.1f}, generale {gen:.1f} dB', file=sys.stderr)
        # l'ascolto: la dinamica com'è, alzata tutta insieme di quanto si può
        write_ogg(f'{fuori}/{"prima" if k == 0 else "dopo"}.ogg', limiter(np.asarray(x * db(9), dtype=np.float32), -1.0), 3)
    for n, v in tab.items():
        print(f'| {n} | ' + ' | '.join(v) + ' |')
    im.save(f'{fuori}/anteprima.jpg', quality=88)


if __name__ == '__main__':
    main()
