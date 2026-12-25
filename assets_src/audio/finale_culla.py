"""I suoni del finale «Tutti giù per terra», di sintesi. Finché la squadra audio non mette i suoi nel catalogo, il finale usa questi.
Uso: blender-venv/bin/python assets_src/audio/finale_culla.py [nomi]   ->  godot/audio/finale/*.ogg (serve ffmpeg)
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy.signal import butter, lfilter
from scipy.io import wavfile

SR = 44100
FUORI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'audio', 'finale')
rng = np.random.default_rng(1997)
T = lambda s: np.arange(int(s * SR)) / SR  # noqa: E731
rumore = lambda s: rng.normal(0, 1, int(s * SR))  # noqa: E731


def fil(x, f, tipo='low', q=2):
    b, a = butter(q, np.array(f) / (SR / 2), tipo)
    return lfilter(b, a, x)


def modi(s, lista):
    """Un corpo colpito: (frequenza, durata, forza)."""
    t = T(s)
    return sum(f3 * np.sin(2 * np.pi * f1 * t + rng.uniform(0, 6)) * np.exp(-t / d) for f1, d, f3 in lista)


def metti(tela, x, quando, g=1.0):
    i = int(quando * SR)
    n = min(len(x), len(tela) - i)
    tela[i:i + n] += x[:n] * g


def stanza(x, coda=0.5, g=0.16):
    """La stanza di mosaico: piccola, bagnata."""
    n = int(coda * SR)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / SR / (coda * 0.22))
    ir = fil(ir, [250, 5200], 'band')
    y = np.convolve(np.pad(x, (0, n)), ir / np.sqrt((ir ** 2).sum()))[:len(x) + n]
    return np.pad(x, (0, n)) + g * y


def scrivi(nome, x, picco=0.7):
    if sys.argv[1:] and nome not in sys.argv[1:]:
        return
    x = x - x.mean()
    x = x / np.abs(x).max() * picco
    n = int(0.004 * SR)
    x[-n * 4:] *= np.linspace(1, 0, n * 4)
    os.makedirs(FUORI, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix='.wav') as w:
        wavfile.write(w.name, SR, (x * 32767).astype(np.int16))
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w.name, '-c:a', 'libvorbis', '-q:a', '5', os.path.join(FUORI, nome + '.ogg')], check=True)
    print(nome, '%.2f s' % (len(x) / SR))


# il clic della lanterna: lo scatto e la molla
x = np.zeros(int(0.3 * SR))
metti(x, fil(rumore(0.02), 2500, 'high') * np.exp(-T(0.02) / 0.003), 0.0)
metti(x, modi(0.2, [(2350, .018, .8), (3900, .012, .5), (820, .03, .5)]), 0.001)
metti(x, modi(0.12, [(3100, .01, .5), (1700, .014, .4)]), 0.055, 0.55)
scrivi('finale_lanterna', stanza(x, 0.4))

# un passo del girotondo: dodici piedini, non proprio insieme, di gomma e di stoffa
x = np.zeros(int(0.5 * SR))
for i in range(12):
    q = 0.02 + abs(rng.normal(0, 0.030))
    pie = fil(rumore(0.09), [180, 1500], 'band') * np.exp(-T(0.09) / 0.016) + 1.5 * modi(0.09, [(rng.uniform(95, 150), .022, 1.0)])
    metti(x, pie, q + (0.11 if i % 2 else 0), rng.uniform(0.4, 1.0))
scrivi('finale_piedini', stanza(x, 0.35, 0.2), 0.42)

# il colpo della nave: casca il mondo
t = T(3.2)
x = np.sin(2 * np.pi * np.cumsum(46 * np.exp(-t * 0.5) + 24) / SR) * np.exp(-t / 0.8) + 0.5 * modi(3.2, [(61, 1.1, 1), (97, .8, .6), (148, .6, .4), (233, .35, .25)])
x += 0.35 * fil(rumore(3.2), 420) * np.exp(-t / 0.25)
scrivi('finale_colpo_nave', stanza(x, 0.9, 0.12), 0.85)

# giù tutti: sei sederini
x = np.zeros(int(0.8 * SR))
for i in range(6):
    b = 1.4 * modi(0.25, [(rng.uniform(70, 96), .06, 1)]) + 0.7 * fil(rumore(0.25), [120, 900], 'band') * np.exp(-T(0.25) / 0.035)
    metti(x, b, 0.02 + 0.055 * i + rng.uniform(0, 0.02), rng.uniform(0.6, 1))
scrivi('finale_giu', stanza(x, 0.4, 0.2), 0.6)

# la tela che cede, e il fondo della culla che si ferma sul Do
t = T(1.3)
f0 = 130.81 * (1 + 0.16 * np.exp(-t / 0.10))
tum = np.sin(2 * np.pi * np.cumsum(f0) / SR) * np.exp(-t / 0.33) + 0.35 * np.sin(2 * np.pi * np.cumsum(f0 * 2.0) / SR) * np.exp(-t / 0.14)
x = np.zeros(int(1.6 * SR))
metti(x, fil(rumore(0.5), [300, 2600], 'band') * np.sin(np.pi * np.clip(T(0.5) / 0.5, 0, 1)) ** 2, 0.0, 0.16)
for i in range(14):
    metti(x, modi(0.05, [(rng.uniform(500, 1300), .006, 1)]), 0.05 + 0.025 * i + rng.uniform(0, .02), 0.10)
metti(x, tum, 0.24, 1.0)
scrivi('finale_tela', x, 0.7)

# la nave che si ferma: un respiro enorme che si spegne in mezzo secondo, e un'ultima lamiera
t = T(2.6)
x = fil(rumore(2.6), 150) * 6 * np.where(t < 0.5, 1.0, np.exp(-(t - 0.5) / 0.10))
x += 0.5 * np.sin(2 * np.pi * np.cumsum(58 - 20 * np.clip(t / 0.9, 0, 1)) / SR) * np.exp(-np.clip(t - 0.35, 0, 9) / 0.22)
metti(x, modi(1.2, [(212, .5, .5), (331, .35, .3), (497, .2, .15)]), 1.15, 0.10)
scrivi('finale_quiete', x * np.clip(t / 0.05, 0, 1), 0.6)

# toc: una nocca su una tanica di plastica piena, a venti centimetri dall'orecchio
for nome, k in (('tre_colpi', 1.0),):
    x = np.zeros(int(0.6 * SR))
    metti(x, modi(0.5, [(178 * k, .075, 1.0), (263 * k, .050, .55), (421 * k, .028, .40), (790 * k, .012, .30)]), 0.0)
    metti(x, fil(rumore(0.02), [900, 4200], 'band') * np.exp(-T(0.02) / 0.0022), 0.0, 0.45)
    # l'acqua dentro risponde
    tt = T(0.35)
    metti(x, np.sin(2 * np.pi * np.cumsum(310 + 420 * tt) / SR) * np.exp(-tt / 0.05), 0.045, 0.10)
    scrivi(nome, x, 0.75)

# il flash: clac, lo schiocco del tubo, e il condensatore che si ricarica salendo
x = np.zeros(int(2.8 * SR))
metti(x, fil(rumore(0.05), 1200, 'high') * np.exp(-T(0.05) / 0.006), 0.0, 0.8)
metti(x, modi(0.12, [(1450, .016, 1), (2900, .009, .7), (610, .02, .7)]), 0.0, 0.9)
t = T(2.6)
metti(x, np.sin(2 * np.pi * np.cumsum(2100 + 5200 * (1 - np.exp(-t / 1.1))) / SR) * np.clip(t / 0.3, 0, 1) * np.exp(-t / 1.5), 0.12, 0.05)
scrivi('finale_flash', x, 0.8)

# il motorino della Polaroid: gli ingranaggi e la foto che esce fra i rulli
t = T(1.45)
gira = 118 + 16 * np.sin(2 * np.pi * 1.1 * t)
fase = 2 * np.pi * np.cumsum(gira) / SR
x = (0.6 * np.sign(np.sin(fase)) + 0.5 * np.sin(fase * 7.02) + 0.35 * np.sin(fase * 13.1)) * (0.8 + 0.2 * np.sin(2 * np.pi * 23 * t))
x = fil(x, [260, 3800], 'band') + 0.25 * fil(rumore(1.45), [1500, 6500], 'band') * np.clip((t - 0.25) / 0.2, 0, 1)
x *= np.clip(t / 0.03, 0, 1) * np.clip((1.45 - t) / 0.06, 0, 1)
x = np.concatenate([x, np.zeros(int(0.2 * SR))])
metti(x, modi(0.12, [(980, .012, 1), (2050, .008, .6)]), 1.45, 0.9)
scrivi('finale_motorino', x, 0.42)

# la settima nota: il Do, a bocca chiusa, asciutta, di qualcuno che ha cinque anni
t = T(2.3)
vib = 1 + 0.007 * np.sin(2 * np.pi * 5.1 * t + 0.5) * np.clip((t - 0.5) / 0.6, 0, 1) + 0.004 * fil(rumore(2.3), 6) * 30 * 0.05
f = 523.25 * 2 ** (-0.6 / 12 * np.exp(-t / 0.07)) * vib
fase = 2 * np.pi * np.cumsum(f) / SR
x = sum(a * np.sin(fase * k + k) for k, a in ((1, 1.0), (2, .20), (3, .07), (4, .03)))
x = fil(x, 900) + 0.05 * fil(rumore(2.3), [400, 1400], 'band')
x *= np.clip(t / 0.09, 0, 1) ** 1.5 * np.exp(-np.clip(t - 1.2, 0, 9) / 0.42) * (1 + 0.06 * np.sin(2 * np.pi * 3.3 * t))
scrivi('finale_nota', x, 0.45)

# una candelina che si spegne da sola: un soffio corto, senza bocca, e lo stoppino che frigge
t = T(0.75)
x = fil(rumore(0.75), [260, 1500], 'band') * np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.055)
fr = fil(rumore(0.75), [3200, 9000], 'band') * (np.abs(fil(rumore(0.75), 60)) * 9) ** 1.5
x = x + 0.10 * fr * np.clip((t - 0.05) / 0.05, 0, 1) * np.exp(-t / 0.20)
scrivi('candelina', x, 0.4)
