"""Parti comuni ai generatori: percorsi, salvataggio con normalizzazione e registro dei file
(che alla fine diventa il catalogo per Godot e l'elenco delle licenze)."""
from __future__ import annotations

import json
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from lib_audio import (SR, f32, hp, limiter, lp, lufs, lufs_max, make_ir, mono, normalize_lufs,  # noqa: E402,F401
                       n_of, read_audio, write_ogg)

RADICE = os.path.abspath(os.path.join(QUI, '..', '..'))
AUDIO = os.path.join(RADICE, 'godot', 'audio')
KENNEY = os.path.join(QUI, 'sorgenti', 'kenney')
REGISTRO = os.path.join(QUI, 'registro.json')

_IR_CACHE: dict = {}


def ir_sala(seed: int = 7):
    """Riverbero della sala principale: enorme, piastrellata, con l'acqua (circa 3,8 s)."""
    k = ('sala', seed)
    if k not in _IR_CACHE:
        _IR_CACHE[k] = make_ir(rt60=3.8, predelay=0.035, hf_damp=0.55, early=18, early_span=0.12,
                               brightness=7000, seed=seed)
    return _IR_CACHE[k]


def ir_nave(seed: int = 11):
    """Corridoi e scafo di metallo lontani: coda lunga e scura."""
    k = ('nave', seed)
    if k not in _IR_CACHE:
        _IR_CACHE[k] = make_ir(rt60=5.0, predelay=0.06, hf_damp=0.8, early=10, early_span=0.2,
                               brightness=3500, lf_rt_mul=1.3, seed=seed)
    return _IR_CACHE[k]


def ir_piccola(seed: int = 5):
    """Stanza piccola (per i suoni dell'interfaccia e della musica pulita)."""
    k = ('piccola', seed)
    if k not in _IR_CACHE:
        _IR_CACHE[k] = make_ir(rt60=0.9, predelay=0.012, hf_damp=0.4, early=10, early_span=0.04,
                               brightness=9000, seed=seed)
    return _IR_CACHE[k]


def kenney(nome: str, canali: int = 1) -> np.ndarray:
    """Legge un file dei pacchetti Kenney (CC0) copiati in sorgenti/kenney/."""
    return read_audio(os.path.join(KENNEY, nome), canali)


def _carica_registro() -> dict:
    if os.path.exists(REGISTRO):
        with open(REGISTRO, encoding='utf-8') as f:
            return json.load(f)
    return {}


def salva(cartella: str, nome: str, x: np.ndarray, *, loudness: float | None = None, corto: bool = False,
          picco: float = -1.0, qualita: float = 4.0, fonte: str = 'sintesi', nota: str = '') -> str:
    """Normalizza (loudness integrata, o massima su 100 ms se corto=True), limita il picco
    e scrive godot/audio/<cartella>/<nome>.ogg. Registra il file per catalogo e licenze."""
    x = f32(x)
    if loudness is not None:
        x = normalize_lufs(x, loudness, picco, short=corto)
    else:
        p = float(np.abs(x).max())
        if p > 0:
            x = x * (10 ** (picco / 20) / p)
    if float(np.abs(x).max()) > 10 ** (picco / 20) + 1e-4:
        x = limiter(x, picco)
    scrivi(cartella, nome, x, qualita)
    registra(cartella, nome, x, fonte=fonte, nota=nota)
    return percorso(cartella, nome)


def percorso(cartella: str, nome: str) -> str:
    """Il file del suono: .wav se c'è (i cicli che in ogg si sentono girare), se no .ogg."""
    base = os.path.join(AUDIO, cartella, nome)
    return base + ('.wav' if os.path.exists(base + '.wav') else '.ogg')


def rifinisci(x: np.ndarray, ciclo: bool = False) -> np.ndarray:
    """Quello che ogni suono deve avere (controllo.py lo misura): niente componente continua, e una coda che muore."""
    from controllo import CC, CODA, coda
    x = f32(x)
    if abs(float(mono(x).mean())) > CC * .6:
        x = f32(x - x.mean(axis=0)) if ciclo or len(x) < SR * .3 else hp(x, 18, 1)
        if len(x) < SR * .3 and not ciclo:      # (corto: tolta la media, i bordi devono tornare a zero)
            k = n_of(.002)
            r = np.linspace(0, 1, k)[:, None] if x.ndim == 2 else np.linspace(0, 1, k)
            x[:k] *= r
            x[-k:] *= r[::-1]
    c = coda(x)
    if not ciclo and c > CODA - 4:
        # più il taglio era netto, più lunga la dissolvenza: da 6 ms a un terzo del suono, mai oltre 0,45 s
        k = min(int(len(x) / 3), n_of(.45 if c > -34 and len(x) > SR else .012 if len(x) < SR * .1 else .1))
        e = np.cos(np.linspace(0, np.pi / 2, k)) ** 2
        x = x.copy()
        x[-k:] *= e[:, None] if x.ndim == 2 else e
        x = np.concatenate([x, np.zeros((n_of(.02),) + x.shape[1:], np.float32)])      # (il fiato che serve all'ogg)
    return x


def scrivi(cartella: str, nome: str, x: np.ndarray, qualita: float = 4.0) -> None:
    """Scrive il file rifinito e lo riascolta dopo la compressione: se il picco vero buca -1 dBTP abbassa, e se il ciclo
    in ogg si sente girare lo scrive in WAV a 16 bit (Godot lo importa in QOA: la giunta resta quella del disegno)."""
    from controllo import CODA, GIUNTA, PICCO, coda, giunta, picco_vero
    ciclo = nome.endswith('_loop')
    x = rifinisci(x, ciclo)
    base = os.path.join(AUDIO, cartella, nome)
    for _ in range(4):
        write_ogg(base + '.ogg', x, qualita)
        y = read_audio(base + '.ogg', 2)
        p = picco_vero(y)
        if not ciclo and coda(y) > CODA:         # (l'ogg sporca gli ultimi campioni: gli si dà un po' di niente)
            x = np.concatenate([x, np.zeros((n_of(.025),) + x.shape[1:], np.float32)])
            continue
        if p <= PICCO:
            break
        x = f32(x * 10 ** ((PICCO - p - .15) / 20))
    if ciclo and giunta(y) > GIUNTA:
        os.remove(base + '.ogg')
        scrivi_wav(base + '.wav', x)
    elif os.path.exists(base + '.wav'):
        os.remove(base + '.wav')


def scrivi_wav(path: str, x: np.ndarray, intero: bool = False) -> None:
    """WAV a 16 bit; i cicli lunghi e scuri (niente sopra i 9 kHz) a metà campioni, girando su se stessi."""
    from scipy import signal
    from scipy.io import wavfile
    sr = SR
    X = np.abs(np.fft.rfft(mono(x))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    if not intero and len(x) > SR * 8 and len(x) % 2 == 0 and X[f > 9000].sum() < X.sum() * 1e-5:
        x, sr = signal.resample(x, len(x) // 2, axis=0), SR // 2       # (FFT: è già un ciclo, resta un ciclo)
    rng = np.random.default_rng(0)
    y = x * 32767 + rng.random(x.shape) - rng.random(x.shape)
    wavfile.write(path, sr, np.clip(np.round(y), -32768, 32767).astype(np.int16))


def registra(cartella: str, nome: str, x: np.ndarray, *, fonte: str = 'sintesi', nota: str = '') -> None:
    """Segna godot/audio/<cartella>/<nome>.ogg (il segnale [x], già scritto) nel registro, per catalogo e licenze. La
    usa salva(); da sola, per i file scritti da un altro script (i passi: assets_src/passi/genera_passi.py)."""
    reg = _carica_registro()
    reg[f'{cartella}/{nome}'] = {
        'file': f'res://audio/{cartella}/{os.path.basename(percorso(cartella, nome))}',
        'canali': 2 if x.ndim == 2 else 1,
        'durata': round(len(x) / SR, 3),
        'loop': nome.endswith('_loop'),
        'fonte': fonte,
        'nota': nota,
        'lufs': round(lufs(x), 1) if len(x) > SR * 0.5 else None,
        'lufs_max': round(lufs_max(x), 1),
    }
    with open(REGISTRO, 'w', encoding='utf-8') as f:
        json.dump(dict(sorted(reg.items())), f, indent=1, ensure_ascii=False)
    print(f'  {cartella}/{nome}  {len(x) / SR:5.2f}s  {"stereo" if x.ndim == 2 else "mono  "}  '
          f'maxM {lufs_max(x):6.1f}')
