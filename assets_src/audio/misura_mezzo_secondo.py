"""Lei si riconosce in mezzo secondo, a occhi chiusi? Prende il primo mezzo secondo di ogni suono (da quando si sente), ne fa il
ritratto (quanto è vicino a una voce, dove stanno le gole, come si muove) e chiede ai suoni più simili di chi è, togliendo dal mazzo
le varianti dello stesso suono. Dice quante volte lei è presa per lei, chi le ruba il posto, e quali suoi suoni si confondono.
Uso: misura_mezzo_secondo.py [--tutti]"""
import glob
import os
import re
import sys

import numpy as np

from comune import AUDIO
from lib_audio import SR, mono, n_of, read_audio

CARTELLE = {'lei': 1, 'bambini': 0, 'effetti': 0, 'fiume': 0, 'giocatore': 0, 'interni': 0, 'tecnici': 0, 'torre': 0, 'enigmi': 0,
            'ambiente': 0, 'piscina': 0, 'infermeria': 0, 'squalo': 0}
WIN, HOP, BANDE = 2048, 512, 26


def mel(n):
    m = np.linspace(2595 * np.log10(1 + 60 / 700), 2595 * np.log10(1 + 10000 / 700), BANDE + 2)
    f = 700 * (10 ** (m / 2595) - 1)
    k = np.fft.rfftfreq(n, 1 / SR)
    return np.array([np.clip(np.minimum((k - a) / (b - a), (c - k) / (c - b)), 0, 1) for a, b, c in zip(f, f[1:], f[2:])])


FILTRI = mel(WIN)
DCT = np.cos(np.pi / BANDE * (np.arange(BANDE) + .5)[None] * np.arange(1, 14)[:, None])


def ritratto(x):
    s = np.abs(x)
    da = int(np.argmax(s > s.max() * .05))
    x = x[da:da + n_of(.5)]
    x = np.pad(x, (0, max(0, n_of(.5) - len(x))))
    q = np.stack([x[i:i + WIN] * np.hanning(WIN) for i in range(0, len(x) - WIN, HOP)])
    p = np.abs(np.fft.rfft(q)) ** 2
    e = np.log(p @ FILTRI.T + 1e-6 * p.sum(1).max() + 1e-12)
    c = e @ DCT.T
    # la voce: quanto si ripete (0-1), e a che altezza
    r = np.fft.irfft(np.abs(np.fft.rfft(q, 2 * WIN)) ** 2)[:, :WIN]
    w = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(WIN), 2 * WIN)) ** 2)[:WIN]
    r = r / (r[:, :1] + 1e-12) * w[0] / (w + 1e-9)
    z = r[:, SR // 900:SR // 70]
    canta, alt = z.max(1), np.log2(SR / (z.argmax(1) + SR // 900) / 100)
    pesi = p.sum(1) / (p.sum() + 1e-12)
    g = np.log(p.sum(1) + 1e-9)
    return np.concatenate([(c * pesi[:, None]).sum(0), c.std(0) * .5, [(canta * pesi).sum() * 3, (alt * pesi).sum() * (canta * pesi).sum(), alt.std(), g.std()]])


def main():
    nomi, chi, V = [], [], []
    for c, di_lei in CARTELLE.items():
        for p in sorted(glob.glob(f'{AUDIO}/{c}/*.ogg')):
            nomi.append(f'{c}/{os.path.basename(p)[:-4]}')
            chi.append(di_lei)
            V.append(ritratto(mono(read_audio(p, 1)).astype(float)))
    V, chi = np.array(V), np.array(chi)
    V = (V - V.mean(0)) / (V.std(0) + 1e-9)
    fam = np.array([re.sub(r'_\d\d$', '', n) for n in nomi])
    quanti_suoi, quanti_altri = chi.sum(), (1 - chi).sum()
    peso = np.where(chi == 1, 1 / quanti_suoi, 1 / quanti_altri)      # (gli altri sono di più: ogni parte conta uguale)
    voto = np.zeros(len(nomi))
    vicino = []
    for i in range(len(nomi)):
        d = ((V - V[i]) ** 2).sum(1)
        d[fam == fam[i]] = np.inf
        k = np.argsort(d)[:9]
        voto[i] = (peso[k] * chi[k]).sum() / peso[k].sum()
        vicino.append(nomi[next(j for j in k if chi[j] != chi[i])] if (chi[k] != chi[i]).any() else '')
    canto = np.array([bool(re.search(r'canto|firma|ninna|conta|sigla|settima|note|mm|cucu|visita|risata|urlo', n)) for n in nomi])
    for titolo, m in (('la sua voce', (chi == 1) & canto), ('il suo corpo (mani, fiato, acqua)', (chi == 1) & ~canto)):
        ok = voto[m] > .5
        print(f'{titolo}: {ok.sum()} su {m.sum()} ({100 * ok.mean():.0f}%) prese per lei')
    falsi = (chi == 0) & (voto > .5)
    print(f'gli altri presi per lei: {falsi.sum()} su {(chi == 0).sum()} ({100 * falsi.sum() / (chi == 0).sum():.0f}%)')
    n = None if '--tutti' in sys.argv else 24
    for titolo, m in (('SUOI CHE SI CONFONDONO', (chi == 1) & (voto <= .5)), ('ALTRI CHE SEMBRANO LEI', falsi)):
        print(titolo)
        visti = {}
        for i in np.flatnonzero(m):
            visti.setdefault(fam[i], []).append((voto[i], vicino[i]))
        for f, v in sorted(visti.items(), key=lambda q: -len(q[1]))[:n]:
            print(f'  {f} x{len(v)}  ({v[0][1]})')


if __name__ == '__main__':
    main()
