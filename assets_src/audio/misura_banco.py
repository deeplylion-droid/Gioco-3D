"""Misura la registrazione del banco (godot/tests/audio/banco_suono.gd) e la giudica: chi non ha orecchie ha numeri.
Uso: python assets_src/audio/misura_banco.py [cartella] [--ogg file.ogg]     esce con 1 se qualcosa è rosso"""
import glob
import json
import os
import sys

import numpy as np
from scipy import signal
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib_audio import SR, _ms_blocks, lufs, mono, n_of  # noqa: E402

male = 0


def giudica(ok, testo):
    global male
    male += not ok
    print(('  bene  ' if ok else '  ROSSO ') + testo)


def coda(x):
    """RT60 dalla pendenza fra -5 e -25 dB (Schroeder), sopra i 250 Hz."""
    m = signal.sosfilt(signal.butter(2, 250, 'high', fs=SR, output='sos'), mono(x))
    i = int(np.abs(m).argmax())
    m = m[i + n_of(.12):]            # (via il colpo diretto: si misura la stanza)
    fondo = (m[-n_of(.3):] ** 2).mean()
    e = np.cumsum(np.maximum(m ** 2 - fondo, 0)[::-1])[::-1]
    e = 10 * np.log10(e / (e[0] + 1e-20) + 1e-12)
    a, b = int(np.argmax(e < -5)), int(np.argmax(e < -25))
    return 3 * (b - a) / SR, 10 * np.log10((m[:n_of(.5)] ** 2).mean() + 1e-15)


def terzi(x):
    f, p = signal.welch(mono(x), SR, nperseg=8192)
    fc = [100 * 2 ** (k / 3) for k in range(16)]
    return np.array([10 * np.log10(p[(f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))].sum() + 1e-20) for c in fc])


def leggi(d, nome, segni):
    sr, x = wavfile.read(os.path.join(d, nome))
    x = x.astype(np.float64) / 32768
    if sr != SR:
        x = signal.resample_poly(x, SR, sr, axis=0)
    dati = json.load(open(os.path.join(d, segni)))
    # (il driver finto non va all'ora esatta: 1% in un minuto. I segni si riportano sull'orologio della registrazione)
    k = len(x) / SR / dati['durata']
    pezzi = {}
    for n, a, b in dati['segni']:
        pezzi.setdefault(n, []).append(x[n_of(a * k):n_of(b * k)])
    return x, dati, {n: np.concatenate(p) for n, p in pezzi.items()}


def banda(x, lo, hi):
    f, p = signal.welch(mono(x), SR, nperseg=4096)
    return 10 * np.log10(p[(f >= lo) & (f < hi)].sum() + 1e-20)


def di_lei(d):
    from ricette import CODA, scarti
    x, dati, y = leggi(d, 'lei.wav', 'lei.json')
    m = {n: float(np.median(-0.691 + 10 * np.log10(_ms_blocks(v, .1, .025) + 1e-12))) for n, v in y.items()}
    picco = {n: float((-0.691 + 10 * np.log10(_ms_blocks(v, .1, .025) + 1e-12)).max()) for n, v in y.items()}
    # nel silenzio cade apposta una goccia dalla manica: il silenzio è quello che c'è intorno, e la goccia deve restare piccola
    for n in ('lontana', 'vicina'):
        v = -0.691 + 10 * np.log10(_ms_blocks(y['silenzio_' + n], .04, .01) + 1e-12)
        m['silenzio_' + n] = float(np.percentile(v, 30))
        giudica(v.max() < -28, f"la goccia nel silenzio ({n}): {v.max():.0f}, mai un colpo")
    print('LUFS (0,1 s): ' + ', '.join(f'{n} {v:.1f}' for n, v in m.items()))
    giudica(m['firma_vicina'] < m['firma_lontana'] - 1.5, f"più è vicina più canta piano: {m['firma_lontana']:.1f} a 6 m, {m['firma_vicina']:.1f} a 1,2 m")
    aria = [banda(y[n], 5000, 9000) - banda(y[n], 150, 1500) for n in ('firma_lontana', 'firma_vicina')]
    giudica(aria[1] - aria[0] >= 12, f"e più è fiato: l'aria sale di {aria[1] - aria[0]:.0f} dB rispetto alla voce")
    giudica(m['firma_lontana'] > m['fondo'] + 6, f"a 6 m esce dal fondo di {m['firma_lontana'] - m['fondo']:.0f} LU")
    for n in ('lontana', 'vicina'):
        giudica(m['silenzio_' + n] < -55, f"il silenzio ({n}): {m['silenzio_' + n]:.0f}")
        giudica(picco['mano_' + n] - m['silenzio_' + n] > 30, f"dal silenzio al colpo ({n}): {picco['mano_' + n] - m['silenzio_' + n]:.0f} LU")
    v = np.concatenate([mono(y['firma_lontana']), mono(y['spegne_lontana'])])
    # (nella stanza le code si sovrappongono: la mediana di sette letture dentro ogni nota)
    c = [float(np.median([scarti(v, [(i * .4 + .02 + q, .3, n - 24)])[0] for q in np.linspace(0, .12, 7)])) for i, (n, _) in enumerate(CODA[:5])]
    giudica(sum(abs(q) < 60 for q in c) >= 4, 'le cinque note, dal Master (centesimi): ' + ' '.join('%+.0f' % q for q in c))
    giudica(m['niente'] < m['pioggia'] - 25, f"il mare trattiene il fiato: da {m['pioggia']:.0f} a {m['niente']:.0f}")
    giudica(m['voce'] > m['niente'] + 8 and m['voce'] < m['pioggia'] + 4, f"e sotto c'è una voce: {m['voce']:.0f}")
    # a metà frase: si sentono re, si, sol e si, due ottave sotto
    f, p = signal.welch(mono(y['voce']), SR, nperseg=16384)
    note = [float(p[(f > hz * .985) & (f < hz * 1.015)].max() / np.median(p[(f > hz * .8) & (f < hz * 1.2)])) for hz in (440 * 2 ** ((n - 69) / 12) for n in (62, 59, 55))]
    # (soglia a 6 dB: registrato in tempo reale su una macchina carica il sol a volte esce a 9 dB, giusto sul vecchio limite)
    giudica(min(note) > 4, 'è la coda della sigla: re, si, sol fuori dal resto di ' + ', '.join('%.0f dB' % (10 * np.log10(v)) for v in note))
    giudica(picco['ricade'] > m['voce'] + 12, f"il mare ricade e la copre: {picco['ricade']:.0f}")


def main():
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    d = arg[0] if arg else sorted(glob.glob(os.path.expanduser('~/.local/share/godot/app_userdata/*/banco')), key=os.path.getmtime)[-1]
    if '--lei' in sys.argv:
        di_lei(d)
        print(f'{male} rossi')
        return 1 if male else 0
    x, dati, y = leggi(d, 'banco.wav', 'segni.json')
    forte = {n: -0.691 + 10 * np.log10(_ms_blocks(v, .1, .025) + 1e-12) for n, v in y.items()}
    L = {n: lufs(y[n]) for n in ('fermo', 'passi', 'lei_lontana', 'sala', 'infermeria')}
    sil, mano = float(np.median(forte['silenzio'])), float(forte['mano'].max())
    print('LUFS: ' + ', '.join(f'{n} {v:.1f}' for n, v in L.items()) + f', silenzio {sil:.1f}, mano {mano:.1f} (volume generale {dati["generale_db"]:.1f} dB, da aggiungere)')
    giudica(-48 <= L['fermo'] <= -40, f"sotto coperta, fermo: {L['fermo']:.1f} (-44 +-4)")
    giudica(L['infermeria'] < L['fermo'] - 5, f"in infermeria la nave tace: {L['infermeria']:.1f}")
    giudica(-35 <= L['sala'] <= -27, f"in sala piove: {L['sala']:.1f}")
    giudica(L['passi'] > L['fermo'] + 6, f"i passi escono dal fondo: {L['passi']:.1f}")
    s = terzi(y['lei_lontana']) - terzi(y['fermo'])
    giudica((s > 6).sum() >= 3, f'la sua voce lontana supera il fondo di 6 dB in {(s > 6).sum()} terzi (almeno 3)')
    giudica(sil <= -55, f'il silenzio: {sil:.1f} (sotto -55)')
    giudica(mano - sil >= 30, f'dal silenzio alla mano: {mano - sil:.0f} LU (almeno 30)')
    code = {}
    for n, (lo, hi) in {'sala': (3.0, 5.0), 'pompe': (1.1, 2.0), 'docce': (.7, 1.5)}.items():
        code[n] = coda(y['coda_' + n])
        giudica(lo <= code[n][0] <= hi, f'coda di {n}: {code[n][0]:.2f} s ({lo}-{hi})')
    for n in ('infermeria', 'stanzino'):
        giudica(coda(y['coda_' + n])[1] < code['docce'][1] - 12, f"{n} è asciutta: coda {coda(y['coda_' + n])[1] - code['docce'][1]:.0f} dB sotto le docce")

    def alti(v):
        h = signal.sosfilt(signal.butter(4, 3500, 'high', fs=SR, output='sos'), mono(v))
        return 10 * np.log10((h ** 2).sum() + 1e-15), 10 * np.log10((mono(v) ** 2).max() + 1e-15)
    a, b, c = (alti(y['lato_' + k]) for k in ('davanti', 'spalle', 'muro'))
    giudica(a[1] > -60 and b[1] > -60, f'i colpi di lato si sentono ({a[1]:.0f}, {b[1]:.0f} dB)')
    giudica(3 <= a[0] - b[0] <= 20, f'alle spalle è più scuro: {a[0] - b[0]:.1f} dB sopra i 3.500 Hz')
    giudica(15 <= a[0] - c[0] <= 70, f'dietro il muro: {a[0] - c[0]:.1f} dB in meno sopra i 3.500 Hz')
    giudica(20 * np.log10(np.abs(x).max()) < 0, 'niente satura')
    print(f'{male} rossi')
    return 1 if male else 0


if __name__ == '__main__':
    sys.exit(main())
