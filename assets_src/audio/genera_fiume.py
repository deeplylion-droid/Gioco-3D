"""Suoni della giostra del fiume lento (build di stupore, docs/visione/reparti/risalita_fiume.md). Solo sintesi, più i campioni CC0 di
Kenney già usati. Deterministico. Uscita: godot/audio/fiume/ (poi catalogo.py e licenze.py).

- lucina_tic_01..04: lo scatto di una lampadina che si accende (relè piccolo, vetro). - rele_clac: il relè delle scene.
- vinile_stride_01..03: il vinile della ciambella sotto il peso; vinile_unghie: quattro unghie che ci scorrono sopra.
- vinile_aria: perde aria e fischia. - onda_gonfia: il gonfiarsi dell'acqua, senza schiuma.
- chiusa_schianto: la paratia che cade nell'acqua; chiusa_colpi: due colpi da dietro.
- applauso_nastro: applauso registrato, dagli altoparlanti; applauso_mani: una sola coppia di mani, bagnate.
- carillon_ninna: la sigla lenta che si scarica e si ferma una nota prima della fine; carillon_festa: svelta, si ferma di colpo.
- lei_ninna_a, _b, _c: lei canta la fine della sigla, l'ultima nota mezzo tono sopra; ogni volta un tono più bassa.
- lei_mano_vinile: la sua mano bagnata che si appoggia; asciugamano: la spugna tirata su; tre_colpetti.
- nocche_sbarre_01..05: le nocche di lei che scorrono sotto le sbarre della griglia, tre o quattro per passo, da sott'acqua.
- tela_quinta_01..03: una tela dipinta che respira sul suo telaio.
Uso: /home/user/tools/blender-venv/bin/python assets_src/audio/genera_fiume.py [nomi...]"""
import sys
import numpy as np
from comune import ir_nave, ir_piccola, ir_sala, kenney, salva
from genera_canto_sirena import nastro, sdoppia, voce
from genera_effetti import cigolio_gomma, cigolio_metallo, colpo_metallico, impulso
from genera_giocatore import norm, passo_acqua, strato_bagnato
from genera_musica import FINE_A2, FRASE_A_1_6, carillon, hz
from lib_audio import (SR, bp, colored, env_ad, env_points, f32, fade, hp, lp, mix_into, n_of, pitch, resonator_bank, reverb,
                       smooth_noise, soft_clip, tv_biquad, varispeed, white)
CART = 'fiume'


def lucina_tic(rng, i):
    n = n_of(0.16)
    out = np.zeros(n)
    k = n_of(0.02)
    scatto = bp(white(k, rng), 1800, 7000) * env_ad(k, 0.0003, 0.006)
    mix_into(out, norm(scatto) * 0.6, 0)
    vetro = resonator_bank(impulso(0.15), np.array([3150, 4720, 6900]) * (1 + 0.03 * i), [0.05, 0.035, 0.02], [1, .5, .3])
    mix_into(out, norm(vetro)[:n] * 0.35, n_of(0.002))
    corpo = resonator_bank(impulso(0.1), [410 + 20 * i, 880], [0.03, 0.02], [1, .5])
    mix_into(out, norm(corpo)[:n] * 0.4, 0)
    return fade(out, 0, 0.03)


def rele_clac(rng):
    out = np.zeros(n_of(0.9))
    for t, g, p in ((0.0, 1.0, 1.0), (0.055, 0.55, 1.25)):
        c = resonator_bank(impulso(0.3), np.array([190, 520, 1240, 2650]) * p, [0.09, 0.06, 0.04, 0.02], [1, .8, .6, .4])
        mix_into(out, norm(c) * g, n_of(t))
        k = n_of(0.03)
        mix_into(out, norm(bp(white(k, rng), 900, 6000)) * env_ad(k, 0.0004, 0.01) * 0.7 * g, n_of(t))
    n = n_of(0.7)
    ronzio = np.sin(2 * np.pi * 100 * np.arange(n) / SR) + 0.5 * np.sin(2 * np.pi * 300 * np.arange(n) / SR)
    mix_into(out, ronzio * env_points([(0, 0), (0.05, 1), (0.7, 0)], n) * 0.05, n_of(0.06))
    return reverb(out, ir_piccola(), wet=0.25)[:n_of(1.4)]


def vinile_stride(rng, i):
    x = cigolio_gomma(rng, 0.9 + 0.25 * i, 210 + 40 * i, 130 + 18 * i)
    return fade(lp(x, 3800), 0.02, 0.25)


def vinile_unghie(rng):
    n = n_of(1.7)
    out = np.zeros(n)
    for j in range(4):
        f = 620 + 170 * j + rng.uniform(-30, 30)
        m = n_of(1.25 + 0.1 * j)
        passo = 1 + 0.5 * smooth_noise(m, 9, rng)
        stick = np.maximum(0, np.sin(2 * np.pi * np.cumsum(38 * passo) / SR)) ** 6     # attacca e scivola
        g = white(m, rng) * stick
        y = tv_biquad(g, 'bandpass', np.linspace(f * 1.25, f * 0.8, m) * (1 + 0.05 * smooth_noise(m, 5, rng)), 14)
        mix_into(out, norm(y) * env_points([(0, 0), (0.06, 1), (0.8, 0.7), (m / SR, 0)], m) * (0.8 - 0.1 * j), n_of(0.05 * j))
    mix_into(out, norm(cigolio_gomma(rng, 1.3, 170, 120)) * 0.5, n_of(0.1))
    return fade(hp(out, 90), 0.01, 0.2)


def vinile_aria(rng):
    n = n_of(2.4)
    f = np.linspace(2350, 1500, n) * (1 + 0.03 * smooth_noise(n, 12, rng))
    x = tv_biquad(white(n, rng), 'bandpass', f, 22) * 1.0
    x = norm(x) * 0.8 + norm(hp(white(n, rng), 2500)) * 0.22
    sf = 1 - 0.4 * np.maximum(0, np.sin(2 * np.pi * np.cumsum(np.linspace(16, 7, n)) / SR)) ** 3
    return fade(x * sf * env_points([(0, 0), (0.03, 1), (1.6, 0.7), (2.4, 0)], n), 0.005, 0.4)


def onda_gonfia(rng):
    n = n_of(3.6)
    e = env_points([(0, 0), (2.3, 1), (2.8, 0.8), (3.6, 0)], n, 'lin') ** 2
    bassa = tv_biquad(colored(n, rng, -4), 'lowpass', 90 + 260 * e, 0.9)
    scia = tv_biquad(white(n, rng), 'bandpass', 380 + 500 * e, 0.8)
    x = norm(bassa) * e + norm(scia) * e * 0.16
    for _ in range(9):
        t = rng.uniform(1.4, 3.0)
        k = n_of(0.09)
        tt = np.arange(k) / SR
        mix_into(x, np.sin(2 * np.pi * (240 * tt + 1300 * tt * tt)) * env_ad(k, 0.004, 0.05) * rng.uniform(.03, .08), n_of(t))
    return fade(x, 0.2, 0.4)


def chiusa_schianto(rng):
    out = np.zeros(n_of(3.6))
    n = n_of(0.55)
    catena = np.zeros(n)
    for j in range(16):
        c = colpo_metallico(rng, 0.4, j)[:n_of(0.12)]
        mix_into(catena, norm(c) * rng.uniform(.3, .7), n_of(0.03 * j + rng.uniform(0, .01)))
    mix_into(out, catena * np.linspace(0.3, 1, n) * 0.5, 0)
    lam = resonator_bank(impulso(2.6), np.array([41, 63, 97, 148, 231, 380, 610]), [1.9, 1.6, 1.3, 0.9, 0.6, 0.4, 0.25],
                         [1, 1, .9, .7, .5, .35, .25])
    mix_into(out, soft_clip(norm(lam) * 1.4, 1.6), n_of(0.55))
    k = n_of(1.9)
    acqua = bp(white(k, rng), 180, 5200) * env_points([(0, 0), (0.015, 1), (0.25, 0.5), (1.9, 0)], k)
    mix_into(out, norm(acqua) * 0.75, n_of(0.56))
    return fade(reverb(out, ir_sala(), wet=0.3)[:n_of(4.4)], 0, 0.8)


def chiusa_colpi(rng):
    out = np.zeros(n_of(2.4))
    for t, g in ((0.0, 1.0), (0.62, 0.8)):
        lam = resonator_bank(impulso(1.1), np.array([52, 88, 133, 214, 340]), [.9, .7, .5, .35, .2], [1, .9, .7, .4, .25])
        mix_into(out, soft_clip(norm(lam) * 1.2, 1.3) * g, n_of(t))
        k = n_of(0.08)
        mix_into(out, norm(lp(white(k, rng), 700)) * env_ad(k, .001, .03) * .6 * g, n_of(t))
    return fade(reverb(out, ir_sala(), wet=0.25)[:n_of(2.8)], 0, 0.6)


def _mani(rng, bagnate=False):
    k = n_of(0.09)
    f = rng.uniform(900, 1700) * (0.6 if bagnate else 1)
    x = bp(white(k, rng), f * 0.55, f * 2.2) * env_ad(k, 0.0006, 0.022 if bagnate else 0.014)
    return norm(x)


def applauso_nastro(rng):
    d = 3.4
    out = np.zeros(n_of(d))
    for p in range(46):
        r, t, g = rng.uniform(3.6, 5.4), rng.uniform(0, 0.4), rng.uniform(.2, 1)
        while t < d - .15:
            mix_into(out, _mani(rng) * g * rng.uniform(.7, 1), n_of(t))
            t += rng.normal(1 / r, .012)
    out *= env_points([(0, 0), (0.5, 1), (2.3, .9), (3.4, 0)], len(out))
    out = varispeed(out, 1 + 0.02 * np.sin(2 * np.pi * 0.9 * np.arange(len(out)) / SR))
    # l'altoparlantino a tromba e il nastro
    out = soft_clip(norm(bp(out, 480, 3100, 3)) * 2.2, 1.5) + 0.012 * hp(white(len(out), rng), 2000)
    # e il nastro finisce di colpo
    return fade(out, 0.01, 0.02)


def applauso_mani(rng):
    out = np.zeros(n_of(5.2))
    t = 0.0
    for j in range(7):
        mix_into(out, _mani(rng, True) * (1 - 0.07 * j), n_of(t))
        g = norm(strato_bagnato(rng, 0.7))
        mix_into(out, g[:n_of(0.25)] * 0.35, n_of(t + 0.01))
        t += 0.52 + 0.035 * j * j * 0.5
    return fade(reverb(out, ir_sala(), wet=0.35)[:n_of(5.6)], 0, 0.8)


def _suona_carillon(rng, note, tempo, rotto=0.35, giu=0.0):
    """note = [(battito, midi, durata)], tempo(battito) = secondi per battito."""
    eventi, t, prima = [], 0.0, note[0][0]
    for b, m, d in note:
        q = prima
        while q < b - 1e-6:
            t += tempo(q) * min(0.25, b - q)
            q += 0.25
        prima = b
        eventi.append((t, m))
    out = np.zeros(n_of(t + 3.2))
    for t, m in eventi:
        mix_into(out, carillon(rng, hz(m, rng.normal(-8, 7) - giu * t), 0.8 * rng.uniform(.75, 1), rotto), n_of(t))
        # la molla: il ticchettio del pettine
        k = n_of(0.012)
        mix_into(out, bp(white(k, rng), 2500, 6000) * env_ad(k, .0005, .005) * .1, n_of(t + .02))
    return out, t


def carillon_ninna(rng):
    note = [x for x in FRASE_A_1_6 if x[0] < 16] + FINE_A2
    note = [(b if b < 16 else b - 8, m, d) for b, m, d in note][:-1]          # senza l'ultimo do
    b1 = note[-1][0]
    x, t = _suona_carillon(rng, note, lambda b: 0.56 + 0.95 * (b / b1) ** 3.2, 0.5, giu=2.2)
    return fade(reverb(lp(x, 6500), ir_nave(), wet=0.3)[:n_of(t + 4.0)], 0, 1.2)


def carillon_festa(rng):
    note = [x for x in FRASE_A_1_6 if x[0] < 20]
    x, t = _suona_carillon(rng, note, lambda b: 0.40, 0.8, giu=0)
    x = x[:n_of(t + 0.09)]                                                     # si ferma di colpo, a metà di una nota
    return fade(reverb(norm(x), ir_nave(), wet=0.22)[:n_of(t + 1.6)], 0, 0.6)


def lei_ninna(rng, giu):
    note, t = [], 0.0
    pezzo = [n for n in FRASE_A_1_6 if 12 <= n[0] < 16] + FINE_A2
    for k, (b, m, d) in enumerate(pezzo):
        dur = max(0.44, d * 0.86) * (2.0 if k == len(pezzo) - 1 else rng.uniform(.95, 1.08))
        # l'ultima nota, mezzo tono sopra (140: il nastro e lo scivolo la tiravano giù a un quarto di tono, e quasi suonava giusta)
        alza = 140 if k == len(pezzo) - 1 else 0
        note.append((t, dur, hz(m - 19 - giu, rng.normal(-6, 9) + alza), str(rng.choice(['u', 'o', 'u', 'a']))))
        t += dur
    x = norm(voce(rng, note, t + 0.5, scivola=0.2))
    x = sdoppia(nastro(rng, x, 0.005, 0.3), 12.0, quanto=0.3)
    x = lp(hp(x, 90), 2600)
    return fade(reverb(x, ir_nave(), wet=0.3)[:n_of(t + 2.2)], 0.15, 1.4)


def lei_mano_vinile(rng):
    out = np.zeros(n_of(2.6))
    k = n_of(0.35)
    mix_into(out, norm(lp(white(k, rng), 420)) * env_ad(k, .004, .12), 0)
    mix_into(out, norm(strato_bagnato(rng, 1.0)) * 0.6, n_of(0.01))
    mix_into(out, norm(cigolio_gomma(rng, 1.8, 120, 78)) * 0.75, n_of(0.12))
    for _ in range(12):
        g = norm(resonator_bank(impulso(.1), [rng.uniform(700, 1900)], [.05], [1]))
        mix_into(out, g * rng.uniform(.04, .14), n_of(rng.uniform(.3, 2.3)))
    return fade(out, 0, .4)


def asciugamano(rng):
    n = n_of(2.2)
    x = bp(colored(n, rng, -2), 250, 3600) * (0.4 + 0.6 * np.abs(smooth_noise(n, 7, rng)))
    return fade(norm(x) * env_points([(0, 0), (.3, .7), (1.2, 1), (1.7, .35), (2.2, 0)], n), .02, .3)


def tre_colpetti(rng):
    out = np.zeros(n_of(2.2))
    for j in range(3):
        k = n_of(.25)
        x = norm(lp(white(k, rng), 260 - 25 * j)) * env_ad(k, .003, .07) + norm(lp(white(k, rng), 1300)) * env_ad(k, .001, .015) * .25
        mix_into(out, x * (1 - .12 * j), n_of(.55 * j))
    return fade(out, 0, .3)


def nocche_sbarre(rng, i):
    """tre o quattro sbarre toccate in fila: osso bagnato sul ferro, sentito attraverso l'acqua; l'ultima resta a vibrare"""
    out = np.zeros(n_of(1.1))
    quante = 3 + i % 2
    t = 0.0
    for j in range(quante):
        f0 = rng.uniform(300, 345) * (1 + 0.045 * j)
        ferro = resonator_bank(impulso(.8), f0 * np.array([1, 2.76, 5.4, 8.9]), np.array([.16, .10, .05, .02]) * (1.9 if j == quante - 1 else 1), [1, .55, .28, .1])
        k = n_of(.05)
        osso = norm(bp(white(k, rng), 500, 2100)) * env_ad(k, .0006, .011)
        g = (.62 + .38 * j / quante) * rng.uniform(.85, 1.1)
        mix_into(out, norm(ferro) * .55 * g, n_of(t))
        mix_into(out, osso * .5 * g, n_of(t))
        t += rng.uniform(.062, .084) * (1 + .10 * j)
    for _ in range(3):      # (le bolle che si staccano dalla mano)
        b = norm(resonator_bank(impulso(.1), [rng.uniform(500, 1100)], [.04], [1]))
        mix_into(out, b * rng.uniform(.05, .12), n_of(rng.uniform(.05, .6)))
    x = lp(out, 2600) * .8 + out * .2
    x = reverb(x, ir_piccola(), wet=.22)[:n_of(1.3)]
    x = x.mean(axis=1) if x.ndim > 1 else x      # (mono: viene da un punto preciso)
    return fade(x, 0, .3)


def tela_quinta(rng, i):
    n = n_of(2.4)
    x = lp(colored(n, rng, -4), 420) * env_points([(0, 0), (.35, 1), (.8, .35), (1.3, .7), (2.4, 0)], n)
    out = norm(x) * .8
    for t in (rng.uniform(.3, .5), rng.uniform(1.1, 1.5)):      # (il legno del telaio)
        mix_into(out, norm(cigolio_metallo(rng, .5, i, 3.0))[:n_of(.5)] * .10, n_of(t))
        k = n_of(.12)
        mix_into(out, norm(lp(white(k, rng), 300)) * env_ad(k, .004, .04) * .35, n_of(t))
    return fade(out, .05, .5)


TUTTI = {
    'rele_clac': (rele_clac, -15, 1), 'vinile_unghie': (vinile_unghie, -17, 1), 'vinile_aria': (vinile_aria, -20, 1),
    'onda_gonfia': (onda_gonfia, -17, 1), 'chiusa_schianto': (chiusa_schianto, -10, 1), 'chiusa_colpi': (chiusa_colpi, -13, 1),
    'applauso_nastro': (applauso_nastro, -20, 1), 'applauso_mani': (applauso_mani, -19, 1),
    'carillon_ninna': (carillon_ninna, -24, 0), 'carillon_festa': (carillon_festa, -22, 0),
    'lei_mano_vinile': (lei_mano_vinile, -18, 1), 'asciugamano': (asciugamano, -24, 1), 'tre_colpetti': (tre_colpetti, -20, 1),
}


def main():
    solo = sys.argv[1:]
    for k, (nome, (f, l, corto)) in enumerate(TUTTI.items()):
        if not solo or nome in solo:
            x = f(np.random.default_rng(500 + k))
            salva(CART, nome, x, loudness=l, corto=bool(corto))
            print(nome, '%.1f s' % (len(x) / SR), flush=True)
    for i in range(4):
        if not solo or 'lucina_tic' in solo:
            salva(CART, 'lucina_tic_%02d' % (i + 1), lucina_tic(np.random.default_rng(600 + i), i), loudness=-22, corto=True)
    for i in range(5):
        if not solo or 'nocche_sbarre' in solo:
            salva(CART, 'nocche_sbarre_%02d' % (i + 1), nocche_sbarre(np.random.default_rng(660 + i), i), loudness=-21, corto=True)
    for i in range(3):
        if not solo or 'tela_quinta' in solo:
            salva(CART, 'tela_quinta_%02d' % (i + 1), tela_quinta(np.random.default_rng(680 + i), i), loudness=-28, corto=True)
    for i in range(3):
        if not solo or 'vinile_stride' in solo:
            salva(CART, 'vinile_stride_%02d' % (i + 1), vinile_stride(np.random.default_rng(620 + i), i), loudness=-20, corto=True)
        if not solo or 'lei_ninna' in solo:
            x = lei_ninna(np.random.default_rng(640), 2 * i)
            salva(CART, 'lei_ninna_' + 'abc'[i], x, loudness=-27)
            print('lei_ninna', '%.1f s' % (len(x) / SR), flush=True)


if __name__ == '__main__':
    main()
