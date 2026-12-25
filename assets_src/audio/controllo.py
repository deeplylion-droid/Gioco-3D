"""L'officina: chi non ha orecchie deve avere numeri. Legge ogni file di godot/audio/ DOPO la compressione (come lo sente
il gioco) e lo boccia se ha un difetto che si sente:

  picco    picco vero (4x) sopra -1,0 dBTP: sulle casse gratta
  coda     gli ultimi 4 ms sopra -46 dB dal picco: il suono finisce con uno scatto
  giunta   nei cicli, la novità dello spettro alla ripetizione oltre 1,25 volte quella tipica: si sente il giro
  cc       componente continua sopra 0,002: uno scatto quando parte e quando si ferma
  famiglia una variante lontana più di 3 LU dalla mediana delle sue sorelle (passo_metallo_01, _02...)
  settima  la coda della sigla chiusa sul do (mi re re si sol si DO): prima dello show non deve succedere in nessun file
  altezza  i suoni intonati (altezze.json) lontani più di 30 centesimi dalla nota scritta

Le eccezioni volute stanno in controllo_ammessi.json, ognuna col suo perché.

Uso: python assets_src/audio/controllo.py            tutto (circa mezzo minuto); esce con 1 se c'è un rosso
     python assets_src/audio/controllo.py --prova    prova che il controllo veda i difetti (file sbagliati apposta)
     python assets_src/audio/controllo.py lei/morso  solo questi
Servono numpy, scipy e ffmpeg (o il modulo soundfile, che basta nella CI).
"""
import glob
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy import signal
from scipy.io import wavfile

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from lib_audio import SR, f32, lufs_max, mono, n_of, read_audio, to_db  # noqa: E402

AUDIO = os.path.join(QUI, '..', '..', 'godot', 'audio')
PICCO, CODA, GIUNTA, CC, FAMIGLIA, CENT, CHIUSA = -1.0, -46.0, 1.25, 0.002, 3.0, 30.0, 0.7
## mi re re si sol si, e il do che la chiuderebbe
CODA_SIGLA = [88, 86, 86, 83, 79, 83, 84]


def picco_vero(x) -> float:
    return to_db(float(np.abs(signal.resample_poly(x, 4, 1, axis=0)).max()))


def giunta(x) -> float:
    """Il ciclo suonato due volte: la novità dello spettro alla giunta contro quella tipica dentro il ciclo."""
    m = mono(x)
    y = np.concatenate([m, m])
    h = 256
    _, _, S = signal.stft(y, SR, nperseg=1024, noverlap=1024 - h)
    L = np.log10(np.abs(S) + 1e-5)
    d = np.maximum(L[:, 1:] - L[:, :-1], 0).sum(axis=0)
    k = int(len(m) / h)
    a = d[max(0, k - 3):k + 3].max()
    dentro = np.r_[d[4:k - 6], d[k + 6:-4]]
    # (nei cicli che battono, un colpo caduto sulla giunta è un colpo come gli altri: conta solo se li supera)
    return float(a / np.percentile(dentro, 95)) if a > dentro.max() * 1.1 else 1.0


def ascolta(f: str):
    """Il file com'è nel gioco. I WAV in ciclo si leggono girando su se stessi (ffmpeg sporcherebbe i bordi)."""
    if not f.endswith('_loop.wav'):
        return read_audio(f, 2)
    sr, x = wavfile.read(f)
    x = x.astype(np.float64) / 32768
    x = x if sr == SR else signal.resample(x, len(x) * SR // sr, axis=0)
    return f32(x if x.ndim == 2 else np.stack([x, x], axis=1))


def coda(x) -> float:
    m = np.abs(mono(x))
    return to_db(float(m[-n_of(.004):].max() / (m.max() + 1e-9)))


# --- le altezze -------------------------------------------------------------------------------

_P0, _P1, _PASSO = 40, 104, 0.25         # la griglia delle note, in semitoni


def _note(x, h=1024):
    """Quanto suona ogni nota in ogni istante (0-1, 1 la più forte del momento). Solo note vere: una cresta dello spettro
    che esce di almeno 15 dB da quello che ha intorno (il rumore non ne ha), con l'altezza interpolata."""
    m = signal.resample_poly(mono(x).astype(np.float64), 1, 2)
    sr, nf, h = SR // 2, 4096, h // 2
    f, _, S = signal.stft(m, sr, nperseg=nf, noverlap=nf - h)
    L = 20 * np.log10(np.abs(S) + 1e-9)
    k = np.arange(2, L.shape[0] - 2)
    cresta = (L[k] >= L[k - 1]) & (L[k] > L[k + 1])
    intorno = signal.medfilt2d(L[:, ::4], (31, 1)).repeat(4, axis=1)[:, :L.shape[1]]
    cresta &= L[k] > intorno[k] + 15
    d = .5 * (L[k - 1] - L[k + 1]) / (L[k - 1] - 2 * L[k] + L[k + 1] - 1e-9)
    q = 69 + 12 * np.log2(np.maximum((k[:, None] + np.clip(d, -.5, .5)) * sr / nf, 1) / 440)
    nn = int((_P1 - _P0) / _PASSO)
    i, t = np.where(cresta & (q > _P0) & (q < _P1 - 1))
    N = np.zeros((nn, L.shape[1]))
    np.maximum.at(N, (np.round((q[i, t] - _P0) / _PASSO).astype(int), t), 10 ** (L[k][i, t] / 20))
    forza = N.max(axis=0)
    return N / (forza + 1e-9), forza, h / sr


def coda_chiusa(x, dove=False):
    """Quanto somiglia alla coda chiusa della sigla (0-1) il punto più somigliante del file, in ogni tono e a ogni
    velocità fra 0,16 e 0,75 s a nota. Ogni nota deve esserci (conta la peggiore), e deve ATTACCARE dove tocca a lei."""
    if len(x) < n_of(1.0):
        return (0.0, None) if dove else 0.0
    N, forza, dt = _note(x)
    a = _cerca_coda(N, forza, dt, lambda t, d, nota: not _e_il_suo(x, t, d, nota))
    # una voce ha armoniche più forti della nota: si sommano su chi le genera
    V = np.zeros_like(N)
    for h, g in ((1, 1), (2, .9), (3, .75), (4, .6), (5, .5), (6, .4)):
        o = int(round(12 * np.log2(h) / _PASSO))
        M = np.maximum.reduce([N, np.roll(N, 1, axis=0), np.roll(N, -1, axis=0)])
        V[:N.shape[0] - o] += g * M[o:]
    b = _cerca_coda(V / (V.max(axis=0) + 1e-9), forza, dt, lambda t, d, nota: _e_voce(x, t, d, nota))
    r = max(a, b, key=lambda q: q[0])
    return r if dove else r[0]


def _e_il_suo(x, t, d, nota) -> bool:
    """L'ultima nota, letta tenuta, sta mezzo tono sopra il do: è lei che sbaglia, come deve."""
    from ricette import altezza_voce
    m = mono(x)

    def scarto(k, attesa):
        a = t + k * d
        if a + .12 >= len(m) / SR:
            return None
        return (69 + 12 * np.log2(max(altezza_voce(m, a, .16), 1) / 440) - attesa + 6) % 12 - 6
    # quanto è calante o crescente la frase intera (le altre sei), poi la settima rispetto a quella
    sei = [q for q in (scarto(k + .55, nota + n - CODA_SIGLA[0]) for k, n in enumerate(CODA_SIGLA[:6])) if q is not None and abs(q) < 1]
    ultima = [q for q in (scarto(k, nota + CODA_SIGLA[6] - CODA_SIGLA[0]) for k in (6.8, 7.1, 7.4, 7.7)) if q is not None]
    return len(sei) >= 3 and bool(ultima) and .4 < float(np.median(ultima) - np.median(sei)) < 1.6


def _e_voce(x, t, d, nota) -> bool:
    """La prova del nove per una voce: le altezze lette una per una (autocorrelazione) sono davvero quelle, a meno di ottave.
    Una somma di armoniche si può sbagliare; la settima e almeno cinque delle altre sei devono esserci."""
    from ricette import altezza_voce
    m = mono(x)
    vere = 0
    for k, q in enumerate(CODA_SIGLA):
        a = t + (k + .55) * d
        if a + .1 > len(m) / SR:
            return False
        f = altezza_voce(m, a, min(.16, d * .8))
        c = (69 + 12 * np.log2(f / 440 if f > 0 else 1) - (nota + q - CODA_SIGLA[0]) + 6) % 12 - 6
        ok = abs(c) < .55
        vere += ok
        if k == 6 and not ok:
            return False
    return vere >= 6 and not _e_il_suo(x, t, d, nota)


def _cerca_coda(N, forza, dt, prova=None):
    vivo = forza > forza.max() * 10 ** (-40 / 20)
    netto = np.where(vivo[None], N, 0)
    N = np.maximum.reduce([netto, np.roll(netto, 1, axis=0), np.roll(netto, -1, axis=0)])     # +-37 centesimi
    rel = [int(round((p - CODA_SIGLA[0]) / _PASSO)) for p in CODA_SIGLA]
    T = N.shape[1]
    meglio, dov = 0.0, None
    vicini = np.arange(-3, 4)

    def intonata(r, t, pos):
        """Le sette note stanno tutte entro 40 centesimi dalla stessa scala: è lei solo se la settima è un do, non un do diesis."""
        dev = []
        for k in range(7):
            i = np.clip(r + rel[k] + vicini, 0, N.shape[0] - 1)
            w = netto[i, max(0, t + pos[k] - 2):t + pos[k] + 3].sum(axis=1)
            w = w * (w > w.max() * .5)
            dev.append(float((w * vicini).sum() / (w.sum() + 1e-9)) * _PASSO)
        return np.abs(np.array(dev) - np.median(dev)).max() < .4

    for d in np.geomspace(.16, .75, 34):
        pos = [int(round((k + .4) * d / dt)) for k in range(7)]
        if pos[-1] >= T:
            break
        prima = max(1, int(round(.55 * d / dt)))
        n = T - pos[-1]
        for r in range(-min(rel), N.shape[0]):
            s = np.ones(n)
            for k in range(7):
                riga = N[r + rel[k]]
                v = riga[pos[k]:pos[k] + n]
                if k and rel[k] != rel[k - 1]:       # la nota nuova: prima non c'era così forte
                    j = pos[k] - prima
                    v = np.clip(v - .5 * riga[max(j, 0):max(j, 0) + n], 0, 1) / .75
                if k == 6:       # la settima si ferma lì: chi ci passa scivolando verso il do diesis non conta
                    for dopo in (.45, .95):
                        q = pos[6] + int(round(dopo * d / dt))
                        w = np.zeros(n)
                        f = riga[q:q + n]
                        w[:len(f)] = f
                        v = np.minimum(v, np.clip(w * 1.6, 0, 1))
                s = np.minimum(s, v)
                if s.max() <= meglio:
                    break
            for _ in range(12):
                if s.max() <= max(meglio, .3):
                    break
                t = int(s.argmax())
                if intonata(r, t, pos) and (prova is None or prova(t * dt, d, _P0 + r * _PASSO)):
                    meglio, dov = float(s[t]), (t * dt, d, _P0 + r * _PASSO)
                    break
                s[max(0, t - 1):t + 2] = 0
    return min(meglio, 1.0), dov


def altezza(x, da=0.0, a=None) -> float:
    """La nota (MIDI, coi centesimi) più forte fra [da] e [a] secondi."""
    m = mono(x)[n_of(da):n_of(a) if a else None].astype(np.float64)
    n = max(len(m), SR * 2)
    S = np.abs(np.fft.rfft(m * np.hanning(len(m)), n * 4))
    f = np.fft.rfftfreq(n * 4, 1 / SR)
    S[f < 45] = 0
    k = int(S.argmax())
    return 69 + 12 * np.log2(f[k] / 440)


# --- il giro ----------------------------------------------------------------------------------

def esamina(nome: str, x, altezze: dict) -> dict:
    rossi = {}
    p = picco_vero(x)
    if p > PICCO:
        rossi['picco'] = p
    c = float(abs(mono(x).mean()))
    if c > CC:
        rossi['cc'] = c
    if nome.endswith('_loop'):
        g = giunta(x)
        if g > GIUNTA:
            rossi['giunta'] = g
    elif coda(x) > CODA:
        rossi['coda'] = coda(x)
    s = coda_chiusa(x)
    if s > CHIUSA:
        rossi['settima'] = s
    for da, a, nota in altezze.get(nome, []):
        cent = (altezza(x, da, a) - nota) * 100
        if abs(cent) > CENT:
            rossi['altezza'] = cent
    return rossi


def prova() -> bool:
    """Suoni sbagliati apposta: ognuno deve far scattare il suo rosso, e quello pulito nessuno."""
    t = np.arange(SR * 4) / SR
    buono = .3 * np.sin(2 * np.pi * 440 * t) * np.exp(-t * 3)

    def frase(note, d, trasporto=0.0):
        x = np.zeros(n_of(d * (len(note) + 3)))
        for k, m in enumerate(note):
            f = 440 * 2 ** ((m + trasporto - 69) / 12)
            y = np.sin(2 * np.pi * f * t) * np.exp(-t * 4) + .3 * np.sin(4 * np.pi * f * t) * np.exp(-t * 7)
            i = n_of(.1 + k * d)
            y = y[:len(x) - i]
            x[i:i + len(y)] += y * .2
        return x

    def canta(ultima):
        from ricette import CODA, _norm, hz, voce
        note = [(k * .4 + .5, .4, hz(m - 24), v) for k, (m, v) in enumerate(CODA)] + [(2.9, 1.2, hz(ultima - 24), 'u')]
        return .3 * _norm(voce(np.random.default_rng(1), [(0, .5, note[0][2], 'a')] + note, 4.7, scivola=.11))[n_of(.5):]
    casi = [
        ('pulito', 'x', buono, None), ('picco', 'x', buono * 3.3, 'picco'), ('coda', 'x', buono[:SR // 3], 'coda'),
        ('cc', 'x', buono + .01, 'cc'),
        ('giunta', 'x_loop', np.r_[.2 * np.sin(2 * np.pi * 200.3 * t[:SR * 2 - 77])], 'giunta'),
        ('sigla chiusa', 'x', frase(CODA_SIGLA, .25), 'settima'),
        ('sigla chiusa, lenta e due ottave sotto', 'x', frase(CODA_SIGLA, .5, -24.0), 'settima'),
        ('sigla chiusa, tre semitoni e mezzo sopra', 'x', frase(CODA_SIGLA, .3, -8.5), 'settima'),
        ('sigla chiusa, cantata da lei', 'x', canta(84), 'settima'),
        ('cantata da lei, mezzo tono sopra', 'x', canta(85), None),
        ('sei note', 'x', frase(CODA_SIGLA[:6], .25), None),
        ('la sua, mezzo tono sopra', 'x', frase(CODA_SIGLA[:6] + [85], .25), None),
    ]
    bene = True
    for titolo, nome, x, atteso in casi:
        r = esamina(nome, x.astype(np.float32), {})
        r.pop('cc', None) if atteso != 'cc' else None
        ok = (atteso in r) if atteso else not (set(r) - {'coda'})
        bene &= ok
        print(('  bene  ' if ok else '  MALE  ') + titolo, {k: round(v, 3) for k, v in r.items()})
    return bene


def leggi_json(nome, vuoto):
    p = os.path.join(QUI, nome)
    return json.load(open(p, encoding='utf-8')) if os.path.exists(p) else vuoto


def _nome(f: str) -> str:
    return os.path.basename(os.path.dirname(f)) + '/' + os.path.splitext(os.path.basename(f))[0]


def _uno(f: str, altezze: dict):
    x = ascolta(f)
    return _nome(f), esamina(_nome(f), x, altezze), lufs_max(x)


def main() -> int:
    if '--prova' in sys.argv:
        return 0 if prova() else 1
    solo = [a for a in sys.argv[1:] if not a.startswith('--')]
    altezze, ammessi = leggi_json('altezze.json', {}), leggi_json('controllo_ammessi.json', {})
    files = [f for e in ('ogg', 'wav') for f in glob.glob(os.path.join(AUDIO, '*', '*.' + e)) if '/anteprima/' not in f]
    files = sorted(f for f in files if not solo or any(_nome(f).startswith(s) for s in solo))
    rossi, forza = {}, {}

    with ProcessPoolExecutor(os.cpu_count()) as ex:
        for nome, r, l in ex.map(_uno, files, [altezze] * len(files), chunksize=6):
            forza[nome] = l
            if r:
                rossi[nome] = r
    famiglie = {}
    for n in forza:
        if n[-3] == '_' and n[-2:].isdigit():
            famiglie.setdefault(n[:-3], []).append(n)
    for n, fr in famiglie.items():
        med = float(np.median([forza[k] for k in fr]))
        for k in fr:
            if abs(forza[k] - med) > FAMIGLIA:
                rossi.setdefault(k, {})['famiglia'] = forza[k] - med
    aperti = 0
    for n in sorted(rossi):
        for che, v in rossi[n].items():
            perche = ammessi.get(n, {}).get(che)
            if perche is None:
                aperti += 1
                print(f'ROSSO  {n:42s} {che:9s} {v:8.2f}')
    vecchi = [f'{n} {c}' for n in ammessi for c in ammessi[n] if c not in rossi.get(n, {})] if not solo else []
    print(f'{len(files)} file, {aperti} rossi, {sum(len(v) for v in ammessi.values())} ammessi col motivo'
          + (f'; ammessi che non servono più: {vecchi}' if vecchi else ''))
    return 1 if aperti else 0


if __name__ == '__main__':
    sys.exit(main())
