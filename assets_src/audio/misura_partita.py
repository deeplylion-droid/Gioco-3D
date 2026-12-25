"""Dove la partita è piatta: per ogni posto di banco_partita.gd il livello da fermo, camminando, e quanto si muove (LU fra il 5 e il
95 per cento, su 0,4 s). Sotto i 5 LU da fermi e con meno di 6 LU fra passi e fondo il posto è segnato PIATTO."""
import glob
import os
import sys

import numpy as np

from lib_audio import SR, _ms_blocks, n_of
from misura_banco import leggi

d = sys.argv[1] if len(sys.argv) > 1 else sorted(glob.glob(os.path.expanduser('~/.local/share/godot/app_userdata/*/banco')), key=os.path.getmtime)[-1]
print('| stanza · posto | fermo | passi | si muove di | |\n|---|---|---|---|---|')
righe = []
for f in sorted(glob.glob(d + '/partita_*.wav')):
    n = os.path.basename(f)[:-4]
    for nome, x in leggi(d, n + '.wav', n + '.json')[2].items():
        v = lambda y, w=.4: -0.691 + 10 * np.log10(_ms_blocks(y, w, .1) + 1e-12)
        passi, fermo = v(x[n_of(.3):n_of(2.5)], .1), v(x[n_of(3.3):])
        mosso = np.percentile(fermo, 95) - np.percentile(fermo, 5)
        righe.append((nome, np.median(fermo), np.percentile(passi, 90), mosso))
for nome, a, b, m in sorted(righe):
    print(f"| {nome} | {a:.0f} | {b:.0f} | {m:.0f} LU | {'PIATTO' if m < 5 and b - a < 6 else ''} |")
