"""I suoni della vasca dello show (docs/visione/reparti/show_vasca.md, intervento 11 e sezione 4).

- sigla_c, sigla_b, sigla_a: la stessa frase della sigla (4 battiti d'intro e 6 battute a 96 BPM, 17,5 s) in tre voci,
  il carillon coi denti rotti, l'organetto, la banda di bordo. La cadenza non c'è: si ferma sempre sospesa sul Sol7.
- campana_*: le cinque campane tubolari (sol si do re mi, la tonalità della sigla rovinata: quattro semitoni sotto).
- canto_*: la gola di lei (genera_canto_sirena.py) che canta le stesse note; do_sbagliato è mezzo tono sopra.
- applausi: due manine sole, cinque paia, le mani bagnate di lei. Gomma che stride, scoppio, relè, nastro, catena, cavo.

Uso: /home/user/tools/blender-venv/bin/python assets_src/show/genera_show.py [nome ...]
Scrive godot/assets/show/suoni/<nome>.ogg (mono).
"""
import os
import sys

import numpy as np

RADICE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(RADICE, 'assets_src', 'audio'))
from comune import ir_sala  # noqa: E402
from genera_canto_sirena import sdoppia, voce  # noqa: E402
from genera_lei import _norm  # noqa: E402
from genera_musica import (ACC_A, ACCORDI, BASSI, FRASE_A_1_6, basso, carillon, cassa, hz, legnetto, organo)  # noqa: E402
from lib_audio import (SR, bitcrush, bp, env_ad, env_points, eq, f32, fade, hp, lp, mix_into, n_of,  # noqa: E402
                       normalize_lufs, resonator_bank, reverb, smooth_noise, t_axis, varispeed, white, write_ogg)

USCITA = os.path.join(RADICE, 'godot', 'assets', 'show', 'suoni')
BATTITO = 60.0 / 96.0
TR = -4
NOTE = {'sol': 79, 'si': 83, 'do': 84, 're': 86, 'mi': 88}


def altoparlante(rng, x, basso_hz, alto_hz, sporco=1.8):
    """Una tromba di bordo vecchia: banda stretta, saturazione, un filo di nastro che ondeggia."""
    n = len(x)
    t = t_axis(n)
    s = 1 + 0.004 * np.sin(2 * np.pi * 0.55 * t) + 0.0012 * np.sin(2 * np.pi * 7.1 * t)
    # il nastro prende velocità in 0,35 s
    s *= 1 - 0.7 * np.exp(-t / 0.09)
    y = varispeed(x, s)[:n]
    y = bp(y, basso_hz, alto_hz, 2)
    y = eq(y, [('peak', 1500, 1.0, 4), ('peak', 650, 2.0, -3)])
    y = np.tanh(y / (np.abs(y).max() + 1e-9) * sporco) * 0.6
    y = bitcrush(y, 11, 2) * 0.35 + y * 0.65
    y = y + hp(white(n, rng), 2500) * 0.003
    return f32(y)


def sigla(rng, quale):
    n = n_of(17.5)
    out = np.zeros(n + n_of(4.0))

    def at(b):
        return n_of(b * BATTITO)
    acc = ['C', 'C'] + ACC_A[:12]
    denti = {5, 16, 27}
    for k, (b, m, d) in enumerate(FRASE_A_1_6):
        f = hz(m + TR)
        if quale == 'c':
            if k in denti:
                continue
            c = rng.choice([0, 0, -28, 32])
            mix_into(out, carillon(rng, hz(m + TR, c), 1.0, 1.0), at(4 + b))
        elif quale == 'b':
            mix_into(out, organo(rng, f, d * BATTITO * 0.92, 0.55, 5.2, 0.005), at(4 + b))
        else:
            # la banda: un ottone tondo (seghe filtrate) e il raddoppio un'ottava sotto
            for o, g in ((0, 0.5), (-12, 0.6)):
                nn = n_of(d * BATTITO * 0.9 + 0.08)
                ph = 2 * np.pi * np.cumsum(np.full(nn, hz(m + TR + o)) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t_axis(nn)))) / SR
                x = sum(np.sin(h * ph) / h ** 0.9 for h in range(1, 9))
                e = env_points([(0, 0), (0.035, 1), (d * BATTITO * 0.7, 0.75), (nn / SR, 0)], nn)
                mix_into(out, lp(x, 2400) * e * g * 0.5, at(4 + b))
    for k, nome in enumerate(acc):
        b0 = k * 2.0
        r, q = BASSI[nome]
        if quale != 'c':
            mix_into(out, basso(rng, hz((r if k % 2 == 0 else q) + 12 + TR), BATTITO * 0.8, 0.7), at(b0))
        for nn in ACCORDI[nome]:
            for bb in ((b0 + 1.0,) if quale == 'c' else (b0 + 1.0, b0 + 1.5)):
                if quale == 'c':
                    mix_into(out, carillon(rng, hz(nn + TR), 0.22, 1.0), at(bb))
                else:
                    mix_into(out, organo(rng, hz(nn + TR), BATTITO * 0.35, 0.2, 4.3, 0.006), at(bb))
        if quale == 'a':
            mix_into(out, cassa(rng, 0.9), at(b0))
            mix_into(out, legnetto(rng, 0.5), at(b0 + 1))
    out = out[:n]
    y = altoparlante(rng, out, 260 if quale != 'a' else 160, 4800 if quale == 'c' else 3600)
    # si strappa: mai una dissolvenza, un taglio di nastro negli ultimi 60 ms
    return fade(y, 0.02, 0.06)


def campana(rng, nome):
    """Una campana tubolare: parziali di un tubo libero (il quadrato dei dispari), battimento, colpo d'acqua."""
    f = hz(NOTE[nome] + TR - 12)
    dur = 6.5 if nome != 'do' else 9.0
    n = n_of(dur)
    e = np.zeros(n)
    k = n_of(0.012)
    e[:k] = lp(white(k, rng), 3800) * env_ad(k, 0.0005, 0.010)
    rap = np.array([4.0, 6.25, 9.0, 12.25, 16.0, 20.25]) / 8.0
    fr, de, ga = [], [], []
    for i, r in enumerate(rap):
        for c in (-0.0006, 0.0006):
            fr.append(f * r * 2 * (1 + c))
            de.append((4.8 if nome != 'do' else 7.5) / (1 + 0.55 * i))
            ga.append([0.30, 0.55, 1.0, 0.45, 0.35, 0.18][i])
    x = resonator_bank(e, fr, de, ga)
    x = x / (np.abs(x).max() + 1e-9)
    sch = hp(white(n_of(0.25), rng), 1800) * env_ad(n_of(0.25), 0.004, 0.18) * 0.05
    mix_into(x, sch, 0)
    if nome == 'do':
        t = t_axis(n)
        x += 0.35 * np.sin(2 * np.pi * f * 0.5 * t) * env_ad(n, 0.03, 5.0)
    return fade(reverb(x, ir_sala(), wet=0.22, dry=1.0, tail=True)[:n_of(dur + 1.0)], 0.0, 0.8)


def canto(rng, note, scivola=0.09):
    """Lei canta: [(durata, midi della sigla, cent, vocale)]."""
    t = 0.0
    out = []
    for d, m, c, v in note:
        out.append((t, d, hz(m + TR - 12, c), v))
        t += d
    x = _norm(voce(rng, out, t + 0.5, scivola))
    n = len(x)
    # attacco più svelto: sono note, non sospiri
    x = x * env_points([(0, 1.7), (0.4, 1.0), (n / SR, 1.0)], n)
    x = sdoppia(x, cent=10.0, quanto=0.25)
    return fade(reverb(f32(x), ir_sala(), wet=0.25, dry=1.0, tail=True)[:n_of(t + 1.6)], 0.01, 0.7)


def mano_che_batte(rng, piccola=1.0, bagnata=0.3):
    n = n_of(0.16)
    x = bp(white(n, rng), 700 * piccola, 3400 * piccola, 2) * env_ad(n, 0.001, 0.055 / piccola)
    x += resonator_bank(np.r_[1.0, np.zeros(n - 1)], [900 * piccola, 1500 * piccola], [0.03, 0.02], [0.5, 0.3]) * 0.4
    if bagnata:
        x += bp(white(n, rng), 1800, 7000, 2) * env_points([(0, 0), (0.006, 1), (0.10, 0)], n) * bagnata
    return x / (np.abs(x).max() + 1e-9)


def applauso(rng, paia, dur, piccola, bagnata, passo=(0.26, 0.34), entra=0.0):
    out = np.zeros(n_of(dur + 0.5))
    for p in range(paia):
        t = entra * p + rng.uniform(0, 0.15)
        base = rng.uniform(*passo)
        k = piccola * rng.uniform(0.92, 1.1)
        fine = dur - rng.uniform(0, 0.7)
        while t < fine:
            mix_into(out, mano_che_batte(rng, k, bagnata) * rng.uniform(0.6, 1.0), n_of(t))
            t += base * rng.uniform(0.94, 1.07)
    return reverb(out, ir_sala(), wet=0.40, dry=0.8, tail=True)


def gomma(rng):
    """La gomma stretta: uno stridio che sale a scatti (attrito che attacca e molla), sempre più acuto e più fitto."""
    dur = 3.5
    n = n_of(dur)
    t = t_axis(n)
    k = t / dur
    f = 190 * (1 + 2.3 * k ** 1.6) * (1 + 0.05 * smooth_noise(n, 9.0, rng) + 0.03 * smooth_noise(n, 40.0, rng))
    ph = np.cumsum(f) / SR
    saw = 2 * (ph % 1.0) - 1
    x = bp(saw, 350, 5200, 2) * 0.7 + bp(saw * white(n, rng), 900, 5000, 2) * 0.35
    morde = np.clip(smooth_noise(n, 5.0, rng) * 1.3 + 0.15 + 0.8 * k, 0, 1) ** 1.4
    x = x * morde * (0.25 + 0.75 * k)
    x += lp(white(n, rng), 160) * 0.6 * k * morde
    return reverb(fade(f32(x), 0.05, 0.01), ir_sala(), wet=0.12, dry=1.0, tail=False)


def scoppio(rng):
    """BANG, poi un secondo e mezzo di orecchie che fischiano, con la sala che torna da lontano."""
    n = n_of(3.6)
    x = np.zeros(n)
    k = n_of(0.5)
    b = white(k, rng) * env_ad(k, 0.0004, 0.10) + lp(white(k, rng), 220) * env_ad(k, 0.002, 0.38) * 3.0
    b = np.tanh(b * 2.4)
    mix_into(x, b, 0)
    sbatte = bp(white(n_of(0.5), rng), 300, 2600, 2) * env_ad(n_of(0.5), 0.01, 0.35) * (0.5 + 0.5 * np.sin(2 * np.pi * 34 * t_axis(n_of(0.5))))
    mix_into(x, sbatte * 0.5, n_of(0.05))
    x = reverb(x, ir_sala(), wet=0.45, dry=1.0, tail=False)[:n]
    t = t_axis(n)
    x = np.array(x, dtype=np.float64)
    if x.ndim == 2:
        x = x.mean(axis=1)
    x[n_of(0.12):] *= np.linspace(0.35, 0.9, n - n_of(0.12))
    x += 0.030 * np.sin(2 * np.pi * 4150 * t) * env_points([(0, 0), (0.05, 1), (0.9, 0.7), (2.2, 0), (3.6, 0)], n)
    return fade(f32(x), 0, 0.5)


def rele(rng):
    x = np.zeros(n_of(1.2))
    for t0, g in ((0.0, 1.0), (0.021, 0.45)):
        e = np.zeros(n_of(0.5))
        e[:40] = white(40, rng)
        mix_into(x, resonator_bank(e, [140, 310, 720, 1900, 3300], [0.16, 0.10, 0.05, 0.03, 0.02], [1, .8, .5, .35, .2]) * g, n_of(t0))
    return reverb(f32(x / np.abs(x).max()), ir_sala(), wet=0.35, dry=1.0, tail=True)


def nastro(rng):
    """Il nastro che si strappa: la nota crolla, uno strappo, la coda che frusta la bobina."""
    n = n_of(1.8)
    t = t_axis(n)
    f = hz(77 + TR) * np.clip(1 - (t / 0.35) ** 2, 0.05, 1)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env_points([(0, .5), (0.25, .45), (0.36, 0), (1.8, 0)], n)
    k = n_of(0.09)
    mix_into(x, hp(white(k, rng), 1500) * env_ad(k, 0.001, 0.06) * 0.9, n_of(0.30))
    for i in range(11):
        k = n_of(0.03)
        mix_into(x, bp(white(k, rng), 1200, 6000, 2) * env_ad(k, 0.001, 0.014) * 0.5 * (1 - i / 13), n_of(0.45 + i * 0.075 * (1 + i * 0.05)))
    return altoparlante(rng, f32(x), 260, 5200, 1.3)


def catena(rng):
    n = n_of(4.0)
    x = np.zeros(n)
    t = 0.0
    while t < 3.4:
        e = np.zeros(n_of(0.25))
        e[:30] = white(30, rng)
        g = min(1.0, t / 0.4) * (1.0 if t < 2.8 else 0.6)
        mix_into(x, resonator_bank(e, list(np.array([620, 1480, 2700, 4300]) * rng.uniform(0.92, 1.08)), [0.05, 0.04, 0.03, 0.02], [1, .8, .5, .3]) * g * rng.uniform(.5, 1), n_of(t))
        t += rng.uniform(0.045, 0.075)
    x = x / np.abs(x).max()
    x += lp(white(n, rng), 120) * 0.5 * env_points([(0, 0), (0.3, 1), (3.0, 1), (3.6, 0), (4, 0)], n)
    return reverb(f32(x), ir_sala(), wet=0.4, dry=0.8, tail=True)


def cavo(rng):
    n = n_of(1.4)
    e = np.zeros(n)
    e[:60] = white(60, rng)
    x = resonator_bank(e, [92, 187, 420, 1150, 2600], [0.5, 0.3, 0.15, 0.07, 0.04], [1, .7, .6, .5, .4])
    x = x / np.abs(x).max()
    k = n_of(0.35)
    x[:k] += bp(white(k, rng), 900, 6000, 2) * env_ad(k, 0.002, 0.16) * 0.4
    return reverb(f32(x), ir_sala(), wet=0.3, dry=1.0, tail=True)


def sgonfia(rng):
    """Il gommone che scappa: il fiato che esce dal buco, la gomma che sbatte sempre più lenta."""
    n = n_of(2.8)
    t = t_axis(n)
    k = t / 2.8
    f = bp(white(n, rng), 700, 6500, 2) * (1 - k) ** 1.3
    sb = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(46 * (1 - 0.75 * k)) / SR))
    p = np.sin(2 * np.pi * np.cumsum(430 * (1 - 0.6 * k) * (1 + 0.05 * smooth_noise(n, 12, rng))) / SR) * 0.25 * (1 - k)
    return reverb(fade(f32(f * sb + p * sb), 0.01, 0.3), ir_sala(), wet=0.2, dry=1.0, tail=True)


SUONI = {}
for q in 'abc':
    SUONI['sigla_' + q] = (lambda rng, q=q: sigla(rng, q), -21.0)
for q in NOTE:
    SUONI['campana_' + q] = (lambda rng, q=q: campana(rng, q), -19.0 if q != 'do' else -16.0)
    SUONI['canto_' + q] = (lambda rng, q=q: canto(rng, [(0.95 if q != 'do' else 2.2, NOTE[q], -8 if q != 'do' else 0, 'a')]), -23.0)
SUONI.update({
    'canto_do_sbagliato': (lambda rng: canto(rng, [(0.35, NOTE['si'], 0, 'o'), (1.1, NOTE['do'], 100, 'a')]), -22.0),
    'canto_gioia': (lambda rng: canto(rng, [(0.16, 84, 0, 'u'), (0.16, 88, 0, 'a'), (0.35, 91, 10, 'a')], 0.05), -25.0),
    'canto_smorfia': (lambda rng: canto(rng, [(0.22, 82, 0, 'o'), (0.55, 78, -60, 'u')], 0.12), -25.0),
    'canto_fine_giusta': (lambda rng: canto(rng, [(0.62, 89, 0, 'a'), (0.31, 88, 0, 'a'), (0.31, 86, 0, 'o'), (0.31, 86, 0, 'a'),
                                                  (0.31, 83, 0, 'o'), (0.31, 79, 0, 'u'), (0.31, 83, 0, 'o'), (2.6, 84, 0, 'a')]), -23.0),
    'applauso_due': (lambda rng: applauso(rng, 1, 1.7, 1.45, 0.0), -27.0),
    'applauso_cinque': (lambda rng: applauso(rng, 5, 3.6, 1.4, 0.05, entra=0.35), -24.0),
    'applauso_lei': (lambda rng: applauso(rng, 1, 8.0, 0.55, 0.8, passo=(0.80, 0.80)), -22.0),
    'gomma_stride': (gomma, -20.0), 'scoppio': (scoppio, -13.0), 'rele': (rele, -20.0), 'nastro_strappa': (nastro, -21.0),
    'sgonfia': (sgonfia, -22.0), 'catena': (catena, -23.0), 'cavo_salta': (cavo, -19.0),
})


def main():
    os.makedirs(USCITA, exist_ok=True)
    solo = sys.argv[1:]
    for i, (nome, (fn, liv)) in enumerate(SUONI.items()):
        if solo and nome not in solo:
            continue
        x = np.asarray(fn(np.random.default_rng(700 + i)), dtype=np.float64)
        if x.ndim == 2:
            x = x.mean(axis=1)
        x = normalize_lufs(f32(x), liv, -1.0, short=not nome.startswith('sigla'))
        write_ogg(os.path.join(USCITA, nome + '.ogg'), x, 5.0)
        print(f'{nome}: {len(x) / SR:.2f} s, picco {np.abs(x).max():.2f}', flush=True)


if __name__ == '__main__':
    main()
