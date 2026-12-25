"""I suoni delle quinte dello show, tutti sintetizzati (nessun campione): godot/assets/show_quinte/audio/*.ogg.
Il carillon a manovella suona la sigla del gioco (lo spartito di assets_src/audio/genera_musica.py) e si ferma sempre una
nota prima dell'ultimo Do. La pioggia che applaude ha gli stessi istanti in due versioni: gocce e battiti di mani.
Uso: /home/user/tools/blender-venv/bin/python assets_src/show_quinte/suoni.py"""
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '..', 'audio'))
from lib_audio import *  # noqa: E402,F401,F403
from lib_audio import SR, env_ad, env_points, f32, hp, lp, bp, make_ir, make_loop, mix_into, mono, n_of, normalize_lufs, resonator_bank, reverb, smooth_noise, t_axis, white, write_ogg  # noqa: E402
import genera_musica as G  # noqa: E402

USCITA = os.path.join(QUI, '..', '..', 'godot', 'assets', 'show_quinte', 'audio')
os.makedirs(USCITA, exist_ok=True)
R = np.random.default_rng(24)
STANZA = make_ir(rt60=1.5, predelay=0.02, hf_damp=0.6, early=14, early_span=0.06, brightness=5000, seed=3)


def salva(nome, x, lufs_, corto=False):
    x = normalize_lufs(f32(x), lufs_, short=corto)
    write_ogg(os.path.join(USCITA, nome + '.ogg'), x, 4.0)
    print(nome, round(len(x) / SR, 2), 's')


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def carillon():
    mel, _acc, _f = G.spartito(False)
    mel = [m for m in mel if m[0] >= 4.0]
    b0 = mel[0][0]
    mel = mel[:-1]                              # mai l'ultima nota
    beat = 0.5
    x = np.zeros(n_of((mel[-1][0] - b0) * beat + 5.0))
    for b, m, _d in mel:
        s = R.normal(0, 0.008)
        mix_into(x, G.carillon(R, hz(m + 12), 0.8 + 0.2 * R.random(), rotto=0.6), max(0, n_of((b - b0) * beat + s)))
    # la manovella: denti e un cigolio per giro
    t = t_axis(len(x))
    k = 0.0
    while k < len(x) / SR - 0.2:
        c = white(n_of(0.008), R) * env_ad(n_of(0.008), 0.0003, 0.005) * (0.05 + 0.03 * R.random())
        mix_into(x, hp(c, 2200), n_of(k))
        k += 0.055 + R.normal(0, 0.003)
    giro = 0.5 + 0.5 * np.sin(2 * np.pi * 0.9 * t)
    x += bp(white(len(x), R), 900, 1500) * 0.012 * giro ** 6
    salva('carillon_manovella', reverb(f32(x), STANZA, 0.18), -20)


def nota():
    salva('nota_carillon', reverb(G.carillon(R, 440.0, 1.0, 0.4), STANZA, 0.35), -18, True)


def ventola():
    n = n_of(5.0)
    t = t_axis(n)
    x = lp(white(n, R), 700) * 0.5 + bp(white(n, R), 1800, 3200) * 0.08 * (1 + 0.5 * np.sin(2 * np.pi * 23 * t))
    x += 0.05 * np.sin(2 * np.pi * 100 * t) + 0.02 * np.sin(2 * np.pi * 300 * t)
    salva('ventola_loop', make_loop(f32(x), 4.0, 0.8), -30)


def tuono_di_lamiera():
    n = n_of(2.6)
    t = t_axis(n)
    w = smooth_noise(n, 9.0, R, 3)
    e = white(n, R) * env_points([(0, 0), (0.04, 1), (0.5, 0.55), (2.6, 0)], n) * (0.5 + 0.5 * np.abs(w))
    f = [61, 97, 148, 211, 320, 473, 690, 1010, 1520]
    x = resonator_bank(f32(e), f, [0.5] * 5 + [0.3] * 4, [1, .9, .8, .7, .55, .4, .3, .2, .12])
    salva('lamiera_tuono', reverb(f32(x * (1 + 0.6 * np.sin(2 * np.pi * 5.3 * t + 2 * w))), STANZA, 0.3), -17, True)


def tosse():
    x = np.zeros(n_of(1.4))
    for t0, a in ((0.05, 1.0), (0.42, 0.7)):
        n = n_of(0.2)
        e = white(n, R) * env_points([(0, 0), (0.012, 1), (0.06, 0.45), (0.2, 0)], n)
        v = resonator_bank(f32(e), [520, 1350, 2700, 4100], [0.02, 0.016, 0.012, 0.01], [1, .7, .4, .2])
        g = np.sin(2 * np.pi * np.cumsum(np.linspace(330, 250, n)) / SR) * env_ad(n, 0.01, 0.12) * 0.3
        mix_into(x, f32((v / np.max(np.abs(v)) + g) * a), n_of(t0))
    salva('tosse', reverb(f32(x), STANZA, 0.35), -26, True)


def nodo():
    x = np.zeros(n_of(2.6))
    # la cima che scorre e strappa
    for i in range(9):
        c = bp(white(n_of(0.03), R), 700, 2600) * env_ad(n_of(0.03), 0.001, 0.025)
        mix_into(x, f32(c * (0.35 + 0.06 * i)), n_of(0.02 + 0.028 * i * (1 - 0.03 * i)))
    # la stoffa pesante e bagnata che scappa di lato
    n = n_of(0.9)
    s = lp(white(n, R), 2600) * env_points([(0, 0), (0.10, 1), (0.35, 0.5), (0.9, 0)], n) * (1 + 0.7 * smooth_noise(n, 34, R))
    mix_into(x, f32(s * 0.9), n_of(0.22))
    for t0, a, f in ((0.78, 1.0, 92), (1.02, 0.45, 118), (1.16, 0.22, 126)):      # la boa sul legno
        m = n_of(0.25)
        mix_into(x, f32((np.sin(2 * np.pi * f * t_axis(m)) * env_ad(m, 0.002, 0.16) + lp(white(m, R), 900) * env_ad(m, 0.001, 0.04) * 0.5) * a), n_of(t0))
    salva('nodo_cede', reverb(f32(x), STANZA, 0.22), -18, True)


def applauso():
    """Pioggia sullo scafo e applauso: gli stessi istanti. pioggia_scafo_loop e applauso_loop si incrociano."""
    dur, coda = 9.0, 1.0
    n = n_of(dur + coda)
    istanti = np.sort(R.uniform(0, dur + coda - 0.06, 5200))
    forza = R.random(5200) ** 2.2
    grosso = 1 + 0.35 * smooth_noise(n, 0.35, R)
    p, a = np.zeros(n), np.zeros(n)
    gocce = [f32(resonator_bank(f32(np.r_[1.0, np.zeros(n_of(0.03))]), [f, f * 2.3], [0.012, 0.006], [1, .4])) for f in R.uniform(1500, 5200, 24)]
    mani = []
    for i in range(40):
        m = n_of(0.05)
        f = R.uniform(750, 1700)
        c = bp(white(m, R), f * 0.7, f * 1.9) * env_ad(m, 0.0006, R.uniform(0.012, 0.028))
        mani.append(f32(c / (np.max(np.abs(c)) + 1e-9)))
    for i, (t0, w) in enumerate(zip(istanti, forza)):
        g = grosso[min(n - 1, int(t0 * SR))]
        mix_into(p, gocce[i % 24], int(t0 * SR), 0.5 * w * g)
        mix_into(a, mani[i % 40], int(t0 * SR), 0.6 * w * g)
    p += bp(white(n, R), 400, 6000) * 0.05
    a += bp(white(n, R), 500, 3000) * 0.012
    salva('pioggia_scafo_loop', make_loop(f32(p), dur, coda), -28)
    salva('applauso_loop', make_loop(reverb(f32(a), STANZA, 0.4, tail=False), dur, coda), -25)
    m = n_of(4.2)
    mista = p[:m] * env_points([(0, 0), (0.5, .4), (2.6, 1), (4.2, 0)], m) + a[:m] * 1.3 * env_points([(0, 0), (0.4, 1), (1.7, .9), (3.0, 0), (4.2, 0)], m)
    salva('pioggia_applauso', mista, -24)


def piccoli():
    x = np.zeros(n_of(0.16))
    for t0, f in ((0.0, 2600), (0.022, 3300)):
        mix_into(x, f32(resonator_bank(f32(np.r_[1.0, np.zeros(n_of(0.05))]), [f, f * 1.7], [0.01, 0.006], [1, .5])), n_of(t0))
    salva('palpebra_tic', x, -26, True)
    x = np.zeros(n_of(1.6))
    for i in range(34):
        f = R.uniform(2400, 5200)
        mix_into(x, f32(resonator_bank(f32(np.r_[1.0, np.zeros(n_of(0.12))]), [f, f * 1.48, f * 2.2], [0.05, 0.03, 0.02], [1, .6, .3])), n_of(abs(R.normal(0.5, 0.28)) % 1.4), R.uniform(0.1, 0.5))
    x += bp(white(len(x), R), 500, 1600) * env_points([(0, 0), (0.5, 0.05), (1.6, 0)], len(x))
    salva('attaccapanni', reverb(f32(x), STANZA, 0.15), -27, True)
    n = n_of(1.5)
    t = t_axis(n)
    x = np.sin(2 * np.pi * np.cumsum(46 + 24 * np.exp(-t / 0.05)) / SR) * env_ad(n, 0.004, 0.9) + lp(white(n, R), 300) * env_ad(n, 0.002, 0.1) * 0.6
    salva('grancassa', reverb(f32(x), STANZA, 0.35), -22, True)
    # la risatina del bambino in cabina: tre soffi con la voce, corti
    x = np.zeros(n_of(1.0))
    for i, f0 in enumerate((520, 560, 500)):
        m = n_of(0.11)
        tt = t_axis(m)
        voce = sum(np.sin(2 * np.pi * f0 * (1 + 0.04 * np.sin(2 * np.pi * 9 * tt)) * k * tt) / k ** 1.3 for k in range(1, 8))
        v = resonator_bank(f32(voce * 0.15 + white(m, R) * 0.25), [900, 1700, 3300], [0.012, 0.01, 0.008], [1, .7, .35]) * env_points([(0, 0), (0.015, 1), (0.05, .6), (0.11, 0)], m)
        mix_into(x, f32(v / np.max(np.abs(v))), n_of(0.05 + 0.15 * i), 0.9 - 0.15 * i)
    salva('risatina', reverb(lp(f32(x), 3400), STANZA, 0.45), -27, True)


if __name__ == '__main__':
    for f in (carillon, nota, ventola, tuono_di_lamiera, tosse, nodo, applauso, piccoli):
        f()
