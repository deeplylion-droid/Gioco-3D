"""La lancia del 24 dicembre: grilletto, colpo, sputo, manometro, tosse a vuoto e gli impatti per materiale.
Uso: python genera_lancia.py && python catalogo.py"""
import numpy as np

from comune import kenney, make_ir, salva  # noqa: F401
from genera_giocatore import bollicina, clic_torcia
from lib_audio import (bp, comb, env_ad, env_points, fade, hp, lp, mix_into, mono, n_of, resonator_bank, reverb,
                       soft_clip, t_axis, white)

CART = 'giocatore'
STANZA = make_ir(rt60=1.1, predelay=0.014, hf_damp=0.6, early=12, early_span=0.05, brightness=5000, seed=24)
FERRO = make_ir(rt60=2.6, predelay=0.03, hf_damp=0.7, early=10, early_span=0.1, brightness=3500, seed=25)


def schiaffo(rng, dur=0.35, basso=0.8, alto=1.0):
    """L'acqua che si schiaccia: la botta larga, poi la pioggia."""
    n = n_of(dur)
    botta = lp(white(n, rng), 900, 2) * env_ad(n, 0.002, 0.09) * basso
    pioggia = bp(white(n, rng), 1800, 9000, 2) * env_points([(0, 0), (0.004, 1), (0.06, 0.45), (dur, 0)], n) * 0.35 * alto
    out = botta * 1.6 + pioggia
    for _ in range(12):
        mix_into(out, bollicina(rng, rng.uniform(900, 3200), rng.uniform(0.004, 0.012), rise=0.6) * 0.1,
                 n_of(rng.uniform(0.03, dur * 0.7)))
    return out


def modi(rng, freqs, decs, gains, dur, eccita=0.004):
    n = n_of(dur)
    exc = np.zeros(n)
    k = n_of(eccita)
    exc[:k] = white(k, rng) * np.hanning(k)
    return resonator_bank(exc, [f * rng.uniform(0.985, 1.015) for f in freqs], decs, gains)


def norm(x, p=1.0):
    return x / max(1e-9, np.abs(x).max()) * p


def coda(x, ir, wet):
    """Un'ombra di stanza sola: il riverbero vero lo mette il gioco. Mono: i suoni stanno nel posto dove colpisci."""
    y = mono(reverb(np.r_[x, np.zeros(n_of(0.1))], ir, wet * 0.5, 1.0))
    e = np.abs(y)
    vivo = np.nonzero(e > e.max() * 0.004)[0]
    return fade(y[:min(len(y), vivo[-1] + n_of(0.05))], 0, 0.15)


def grilletto(rng):
    out = np.zeros(n_of(0.09))
    c = clic_torcia(rng, True)
    out[:min(len(c), len(out))] += c[:len(out)]
    return fade(hp(out, 900), 0, 0.03)


def colpo(rng, i):
    """Un pugno: il tonfo della pressione che si libera nel tubo, lo strappo dell'aria, l'acqua che parte tutta insieme."""
    n = n_of(0.55)
    t = t_axis(n)
    f = 58 + 95 * np.exp(-t / 0.028)
    tonfo = np.sin(2 * np.pi * np.cumsum(f) / 44100) * env_ad(n, 0.002, 0.2)
    strappo = bp(white(n, rng), 500, 7000, 2) * env_points([(0, 0), (0.003, 1), (0.05, 0.8), (0.18, 0.4), (0.3, 0.06), (0.55, 0)], n)
    tubo = comb(lp(white(n, rng), 2500, 2) * env_ad(n, 0.002, 0.14), 1 / (168.0 + 9 * i), 0.72) * 0.35
    molla = norm(modi(rng, [410, 1130, 2350], [0.06, 0.04, 0.02], [1, .5, .3], 0.55), 0.18)
    return coda(soft_clip(tonfo * 1.1 + strappo * 0.75 + tubo + molla, 1.7), STANZA, 0.18)


def sputo(rng):
    n = n_of(0.22)
    pf = bp(white(n, rng), 700, 5500, 2) * env_points([(0, 0), (0.004, 1), (0.05, 0.5), (0.22, 0)], n)
    for _ in range(4):
        mix_into(pf, bollicina(rng, rng.uniform(900, 2200), 0.01, rise=0.8) * 0.3, n_of(rng.uniform(0.02, 0.14)))
    return fade(pf, 0, 0.04)


def manometro(rng):
    """L'ago che arriva in cima e tocca il fermo: un «tic» piccolo di vetro e ottone."""
    a = norm(modi(rng, [2950, 5320, 7900], [0.05, 0.03, 0.015], [1, 0.5, 0.25], 0.16, 0.0012), 1.0)
    b = norm(modi(rng, [1480], [0.02], [1], 0.16, 0.002), 0.35)
    return fade(a + b, 0, 0.04)


def tosse(rng):
    """A vuoto: la pompa prende aria, un singhiozzo e due gocce."""
    n = n_of(0.34)
    aria = comb(bp(white(n, rng), 250, 2200, 2) * env_points([(0, 0), (0.01, 1), (0.07, 0.2), (0.1, 0.7), (0.16, 0), (0.34, 0)], n),
                1 / rng.uniform(170, 215), 0.7)
    out = norm(aria, 0.8)
    for t0 in (0.18, 0.27):
        mix_into(out, bollicina(rng, rng.uniform(1300, 2400), 0.012, rise=1.0) * 0.35, n_of(t0))
    return fade(out, 0, 0.05)


def metallo(rng, i):
    """Il gong della lamiera: modi inarmonici larghi, che battono fra loro, e il ventaglio sopra."""
    b = [92, 78, 113][i]
    f = [b, b * 1.51, b * 1.53, b * 2.37, b * 3.12, b * 4.66, b * 6.9, b * 9.4]
    g = norm(modi(rng, f, [1.5, 1.2, 1.2, .8, .6, .35, .2, .12], [1, .8, .75, .55, .45, .3, .2, .14], 2.2, 0.006))
    out = g * 0.95
    mix_into(out, schiaffo(rng, 0.4, 0.5, 1.2) * 0.55, 0)
    return coda(out, FERRO, 0.35)


def grata(rng, i):
    b = [340, 415][i]
    f = [b, b * 1.41, b * 2.21, b * 3.3, b * 4.9, b * 7.1]
    g = norm(modi(rng, f, [.35, .3, .22, .16, .1, .06], [1, .9, .7, .5, .35, .25], 0.8, 0.003))
    out = g * 0.7
    # l'acqua passa e cade sotto
    mix_into(out, schiaffo(rng, 0.45, 0.25, 1.0) * 0.6, 0)
    for _ in range(14):
        mix_into(out, bollicina(rng, rng.uniform(700, 2000), 0.012, rise=0.4) * 0.13, n_of(rng.uniform(0.15, 0.6)))
    return coda(out, FERRO, 0.22)


def vetro(rng, i):
    b = [610, 740][i]
    g = norm(modi(rng, [b, b * 2.32, b * 4.25, b * 6.63], [.22, .16, .1, .05], [1, .6, .35, .2], 0.6, 0.002))
    out = g * 0.5
    n = n_of(0.6)
    lastra = bp(white(n, rng), 1200, 5000, 2) * env_points([(0, 0), (0.01, .9), (0.12, .5), (0.6, 0)], n)
    out = out + lastra * 0.45 + np.pad(schiaffo(rng, 0.3, 0.7, 0.6), (0, n - n_of(0.3))) * 0.6
    return coda(out, STANZA, 0.2)


def piastrella(rng, i):
    b = [1250, 1480, 1120][i]
    g = norm(modi(rng, [b, b * 1.9, b * 3.4], [.03, .02, .012], [1, .6, .4], 0.35, 0.0015))
    return coda(g * 0.5 + schiaffo(rng, 0.35, 0.9, 1.3), STANZA, 0.28)


def gomma(rng, i):
    """Lo squittio: la gomma gonfia che cede e scivola sotto il getto."""
    n = n_of(0.42)
    t = t_axis(n)
    f0 = [430, 560][i]
    f = f0 * (1 + 0.75 * np.exp(-((t - 0.07) / 0.05) ** 2) + 0.05 * np.sin(2 * np.pi * 31 * t))
    ph = 2 * np.pi * np.cumsum(f) / 44100
    squit = np.tanh(2.2 * np.sin(ph) + 0.8 * np.sin(2.01 * ph)) * env_points([(0, 0), (0.02, .3), (0.06, 1), (0.16, .35), (0.3, 0), (0.42, 0)], n)
    tum = np.sin(2 * np.pi * (95 + 60 * np.exp(-t / 0.03)) * t) * env_ad(n, 0.002, 0.13)
    out = lp(squit, 4200) * 0.33 + tum * 0.9
    mix_into(out, schiaffo(rng, 0.3, 0.5, 0.5) * 0.45, 0)
    return coda(out, STANZA, 0.15)


def tessuto(rng, i):
    n = n_of(0.4)
    fl = lp(white(n, rng), 650 + 200 * i, 2) * env_points([(0, 0), (0.006, 1), (0.08, .45), (0.4, 0)], n) * 2.2
    inz = bp(white(n, rng), 900, 2600, 2) * env_points([(0, 0), (0.03, .5), (0.2, .3), (0.4, 0)], n) * 0.22
    return fade(fl + inz, 0, 0.1)


def pelle(rng, i):
    """La pelle di lei: gomma viva che sfrigola, e sotto un gemito cortissimo che cala."""
    n = n_of(0.8)
    t = t_axis(n)
    sfr = np.zeros(n)
    for _ in range(170):
        mix_into(sfr, hp(white(n_of(0.004), rng), 3500) * rng.uniform(.2, 1), n_of(abs(rng.normal(0, 0.22))))
    f = [510, 455][i] * np.exp(-t * 0.8) * (1 + 0.012 * np.sin(2 * np.pi * 6.2 * t))
    ph = 2 * np.pi * np.cumsum(f) / 44100
    voce = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.22 * np.sin(3 * ph)) * env_points([(0, 0), (0.05, .5), (0.2, 1), (0.55, .3), (0.8, 0)], n)
    out = sfr * 0.5 + lp(voce, 1900) * 0.2
    mix_into(out, schiaffo(rng, 0.35, 1.0, 0.6) * 0.8, 0)
    return coda(out, FERRO, 0.3)


def fiato_scappa(rng):
    """Il fiato che scappa: un singhiozzo d'aria, poi l'aria che rientra di corsa."""
    n = n_of(0.95)
    fuori = bp(white(n, rng), 500, 2600, 2) * env_points([(0, 0), (0.02, 1), (0.13, 0.25), (0.22, 0), (0.95, 0)], n)
    dentro = bp(white(n, rng), 900, 4200, 2) * env_points([(0, 0), (0.24, 0), (0.55, .75), (0.72, .2), (0.95, 0)], n)
    corpo = comb(fuori + dentro * 0.8, 1 / 510.0, 0.45)
    return fade(corpo, 0, 0.1)


def fa_la_pompa(rng, i):
    """Lei fa il verso della pompa a bocca chiusa: un «mmpf» che sale, con le labbra che vibrano. Gommoso, vicino, sbagliato."""
    n = n_of(0.62)
    t = t_axis(n)
    f = [300, 335][i] * (1 + 0.42 * (1 - np.exp(-t / 0.09))) * np.exp(-t * 0.35)
    ph = 2 * np.pi * np.cumsum(f) / 44100
    voce = np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph) + 0.1 * np.sin(5 * ph)
    labbra = 0.72 + 0.28 * np.sign(np.sin(2 * np.pi * 27 * t))
    e = env_points([(0, 0), (0.03, .5), (0.1, 1), (0.4, .7), (0.62, 0)], n)
    soffio = bp(white(n, rng), 700, 3800, 2) * env_points([(0, 0), (0.05, .2), (0.12, 1), (0.42, .5), (0.62, 0)], n)
    return fade(lp(voce * labbra * e, 1500) * 0.5 + soffio * labbra * 0.16, 0, 0.06)


def tanica_bussa(rng):
    """Tre nocche su plastica piena d'acqua, da dentro: sordo, vicino, con una bolla dietro."""
    c = norm(modi(rng, [148, 236, 410, 905], [.09, .07, .04, .02], [1, .7, .45, .2], 0.5, 0.003))
    out = lp(c, 1400) + 0.0
    mix_into(out, bollicina(rng, 420, 0.03, rise=0.5) * 0.12, n_of(0.09))
    mix_into(out, bollicina(rng, 610, 0.02, rise=0.6) * 0.08, n_of(0.17))
    return fade(out, 0, 0.1)


def main():
    rng = np.random.default_rng(2412)
    salva(CART, 'lancia_grilletto', grilletto(rng), loudness=-25, corto=True, qualita=3)
    for i in range(3):
        salva(CART, f'lancia_colpo_{i + 1:02d}', colpo(rng, i), loudness=-13, corto=True, qualita=4)
    for i in range(2):
        salva(CART, f'lancia_sputo_{i + 1:02d}', sputo(rng), loudness=-21, corto=True, qualita=3)
    salva(CART, 'lancia_manometro', manometro(rng), loudness=-25, corto=True, qualita=3)
    salva(CART, 'fiato_scappa', fiato_scappa(rng), loudness=-17, corto=True, qualita=3)
    salva(CART, 'tanica_bussa', tanica_bussa(rng), loudness=-15, corto=True, qualita=4)
    for i in range(2):
        salva('lei', f'lei_fa_la_pompa_{i + 1:02d}', fa_la_pompa(rng, i), loudness=-17, corto=True, qualita=4)
    for i in range(3):
        salva(CART, f'lancia_tosse_{i + 1:02d}', tosse(rng), loudness=-19, corto=True, qualita=3)
    for nome, fn, quanti, l in [('metallo', metallo, 3, -14), ('grata', grata, 2, -16), ('vetro', vetro, 2, -16),
                                ('piastrella', piastrella, 3, -15), ('gomma', gomma, 2, -15), ('tessuto', tessuto, 2, -18),
                                ('lei', pelle, 2, -14)]:
        for i in range(quanti):
            salva(CART, f'getto_su_{nome}_{i + 1:02d}', fn(rng, i), loudness=l, corto=True, qualita=4)


if __name__ == '__main__':
    main()
