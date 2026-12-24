"""«Canta dal primo secondo» (docs/visione/reparti/audio.md, 4): sotto la pioggia lei canticchia sempre, a bocca chiusa, e
nessuno la può sentire finché la pioggia non tace.

Il canto (ambiente/canto_nascosto_loop) dura esattamente quanto la pioggia della cupola e nel gioco i due girano insieme in
un AudioStreamSynchronized: quello che si calcola qui, istante per istante, vale per sempre. La regola: in ogni banda
critica il canto sta sotto la soglia di mascheramento della pioggia (il livello della banda in quel momento, meno 6 dB: un
rumore copre un tono fino a lì). Il file si tiene forte (-30 LUFS); quanto va abbassato nel gioco sta in
godot/addons/audio/nascosta.json insieme agli istanti delle frasi (per la rivelazione: la voce non comincia, continua).

Uso: genera_nascosta.py              fa il canto e la tabella
     genera_nascosta.py --controlla  (CI) sui file compressi del gioco: a pioggia piena si sente lo 0% del tempo, con la pioggia
                                     18 dB sotto almeno l'80%; esce con 1 se no
"""
import json
import os
import sys

import numpy as np
from scipy import signal
from scipy.ndimage import uniform_filter1d

from comune import RADICE, f32, ir_sala, percorso, scrivi_wav
from controllo import ascolta
from lib_audio import SR, db, lp, lufs, mix_into, mono, n_of, normalize_lufs, reverb, stereo

TABELLA = os.path.join(RADICE, 'godot', 'addons', 'audio', 'nascosta.json')
BARK = [20, 100, 200, 300, 400, 510, 630, 770, 920, 1080, 1270, 1480, 1720, 2000, 2320, 2700, 3150, 3700, 4400, 5300, 6400,
        7700, 9500, 12000, 15500]
# la coda, due ottave sotto: mi re re si sol si; ogni tre frasi ci prova: do diesis
CODA = [64, 62, 62, 59, 55, 59]
SBAGLIATA = 61
# (89,7 battiti al minuto: quattro battute sono un rollio di Nave)
NOTA, SESTA, SETTIMA = .669, 1.338, 2.007


def hz(m, c=0.0):
    return 440 * 2 ** ((m - 69 + c / 100) / 12)


def canto(n):
    from genera_canto_sirena import voce
    from genera_lei import _norm
    rng = np.random.default_rng(1988)
    out, frasi = np.zeros(n), []
    t, k = 1.5, 0
    while t < n / SR - 9:
        note, u, inizi = [], 0.0, []
        for m, d in list(zip(CODA, [NOTA] * 5 + [SESTA])) + ([(SBAGLIATA, SETTIMA)] if k % 3 == 2 else []):
            inizi.append(round(t + u, 3))
            note.append((u, d, hz(m, rng.normal(0, 7)), 'u'))
            u += d
        x = lp(lp(_norm(voce(rng, note, u + .5, scivola=.2)), 900, 2), 1300, 2)
        x = mono(reverb(x, ir_sala(), wet=.25, dry=1, tail=True))
        mix_into(out, x, n_of(t))
        frasi.append({'note': inizi[:6], 'settima': round(t + 5 * NOTA + SESTA, 3), 'ci_prova': k % 3 == 2})
        t += u + 2.6
        k += 1
    return normalize_lufs(f32(out[:n]), -30), frasi


def bande(x, nf=4096, h=1024):
    f, _, S = signal.stft(mono(x), SR, nperseg=nf, noverlap=nf - h, window='hann')
    P = np.abs(S) ** 2
    return np.array([P[(f >= a) & (f < b)].sum(axis=0) for a, b in zip(BARK[:-1], BARK[1:])])


def sopra_soglia(pioggia, c):
    """Per ogni istante in cui canta, di quanti dB la banda più esposta supera la soglia della pioggia (canto com'è)."""
    R = uniform_filter1d(bande(pioggia), 9, axis=1)
    H = bande(c)
    k = min(R.shape[1], H.shape[1])
    R, H = R[:, :k], H[:, :k]
    m = 10 * np.log10(H + 1e-18) - (10 * np.log10(R + 1e-18) - 6.0)
    canta = H.sum(axis=0) > H.sum(axis=0).max() * 1e-3
    return m.max(axis=0)[canta]


def main():
    pioggia = ascolta(percorso('ambiente', 'pioggia_cupola_loop'))
    dove = percorso('ambiente', 'canto_nascosto_loop')
    if '--controlla' in sys.argv:
        c, t = ascolta(dove), json.load(open(TABELLA, encoding='utf-8'))
        male = len(c) != len(pioggia)
        print(f'{len(c)} campioni come la pioggia: {not male}')
        p = sopra_soglia(pioggia, c * db(t['sotto_db']))
        for giu, lo, hi in ((0, 0, 0), (-12, .3, .75), (-18, .8, 1)):
            q = float((p - giu > 0).mean())
            ok = lo <= q <= hi
            male |= not ok
            print(f"{'  bene ' if ok else '  ROSSO'} pioggia {giu:+d} dB: si sente il {100 * q:.1f}% del tempo")
        for m in (0, 3):
            print(f'        con +{m} dB di margine, a pioggia piena: {100 * float((p + m > 0).mean()):.1f}%')
        return int(male)
    c, frasi = canto(len(pioggia))
    base = os.path.join(RADICE, 'godot', 'audio', 'ambiente', 'canto_nascosto_loop.wav')
    scrivi_wav(base, np.asarray(c), intero=True)
    c = ascolta(base)
    p = sopra_soglia(pioggia, c)
    sotto = -float(p.max()) - .3
    json.dump({'_': 'Scritto da assets_src/audio/genera_nascosta.py. sotto_db: quanto abbassare il canto perché la pioggia lo copra '
                    'sempre; frasi: gli istanti (s) delle sei note e del posto della settima.', 'durata': len(c) / SR,
               'sotto_db': round(sotto, 2), 'frasi': frasi}, open(TABELLA, 'w', encoding='utf-8'), indent=1, ensure_ascii=False)
    print(f'{len(frasi)} frasi, canto a {lufs(stereo(c * db(sotto))):.1f} LUFS sotto una pioggia a {lufs(pioggia):.1f}')
    from comune import registra
    registra('ambiente', 'canto_nascosto_loop', mono(c), nota='lei a bocca chiusa, sotto la soglia di mascheramento della pioggia')
    sys.argv.append('--controlla')
    return main()


if __name__ == '__main__':
    sys.exit(main())
