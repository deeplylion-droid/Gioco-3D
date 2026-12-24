"""I suoni del risveglio nella sala pompe (build di stupore, tecnici 2 e 3): il cuore-pompa in tre voci (goccia, sole,
cuore), il suo ultimo colpo, i banchi di lampade che tornano, il taglio, l'orecchio che fischia, i tre colpetti della
paperella, i sei passetti di gomma, i passi sulla griglia, e lei che prova a finire la sigla.
La voce è la gola di genera_canto_sigla.py. Le note: Re, Si, Sol, Si, lente, poi il Do finale mezzo tono sopra: l'unica
nota sbagliata, sempre quella (docs/visione/DECISIONI.md, motivo 2).
Uso: blender-venv/bin/python assets_src/audio/genera_risveglio.py; poi catalogo.py e licenze.py."""
import numpy as np
from comune import ir_nave, ir_piccola, ir_sala, salva
from genera_canto_sigla import TRASPORTO, hz
from genera_canto_sirena import nastro, sdoppia, sottacqua, voce
from genera_lei import _norm
from genera_tecnici import _schianto, _tonfo
from lib_audio import (SR, bp, brown, comb, env_ad, env_points, f32, fade, hp, lp, mix_into, n_of, resonator_bank, reverb,
                       t_axis, white)
CART = 'tecnici'


def tum(rng, f, ferro, acqua, dur=0.62):
    """Una camera che si riempie: il colpo basso, la lamiera della pompa che risuona, un sorso d'acqua."""
    n = n_of(dur)
    x = np.zeros(n)
    mix_into(x, _tonfo(f * 1.9, f, .34, .30), 0, 1.0)
    mix_into(x, _tonfo(f * 1.5, f * .8, .26, .22), n_of(.105), .55)            # la seconda valvola
    e = np.zeros(n); e[:n_of(.004)] = rng.normal(size=n_of(.004))
    x += ferro * resonator_bank(f32(e), [f * 5.1, f * 7.9, f * 12.3], [.22, .15, .09], [1, .6, .35])[:n]
    a = bp(white(n, rng), 260, 900, 2) * env_points([(0, 0), (.09, 1), (.2, .35), (dur, 0)], n)
    x += acqua * a * (0.6 + 0.4 * np.sin(2 * np.pi * 21 * t_axis(n)))
    return fade(lp(x, 2600, 2), 0.001, .12)


def ultimo(rng):
    """Il cuore che si ferma: lo stesso colpo, più lento e più in fondo, e l'acqua che cala nei tubi."""
    x = np.zeros(n_of(1.7))
    mix_into(x, _tonfo(74, 31, .6, .5), 0, 1.0)
    mix_into(x, _tonfo(52, 27, .5, .4), n_of(.20), .5)
    n = len(x)
    g = bp(brown(n, rng), 90, 420, 2); g = g / np.abs(g).max()
    x += .16 * g * env_points([(0, 0), (.25, 1), (1.7, 0)], n)
    return fade(reverb(f32(x), ir_nave(), wet=.35, dry=.8, tail=True)[:n_of(2.6)], .001, .8)


def banco(rng, tono):
    """Un banco di lampade che si riattacca: il teleruttore, poi i filamenti che cantano un attimo."""
    n = n_of(.9); x = np.zeros(n)
    mix_into(x, _schianto(rng, .05, 700, 5200, .03), 0, .9)
    mix_into(x, _tonfo(190 * tono, 85, .12, .08), 0, .8)
    mix_into(x, _schianto(rng, .03, 1500, 7000, .02), n_of(.032), .4)
    t = t_axis(n); h = sum(np.sin(2 * np.pi * 100 * k * t + k) / k for k in (1, 2, 3, 5, 7))
    x += .10 * h * env_points([(0, 0), (.03, 1), (.25, .4), (.9, 0)], n)
    return fade(reverb(f32(x), ir_sala(), wet=.16, dry=1, tail=False), .0005, .2)


def taglio(rng):
    """La corrente che va via tutta insieme: un colpo secco e niente dopo."""
    n = n_of(.34); x = np.zeros(n)
    mix_into(x, _tonfo(130, 40, .2, .12), 0, 1)
    mix_into(x, _schianto(rng, .06, 300, 6500, .035), 0, .8)
    return fade(f32(x), .0003, .08)


def fischio(rng):
    """L'orecchio che fischia dopo il volume pieno: due seni alti e vicini, appena."""
    n = n_of(3.6); t = t_axis(n)
    x = np.sin(2 * np.pi * 5230 * t) + .5 * np.sin(2 * np.pi * 5236.5 * t + 1) + .22 * np.sin(2 * np.pi * 7410 * t)
    return fade(f32(x * env_points([(0, 0), (.25, 1), (1.4, .7), (3.6, 0)], n)), .05, .8)


def colpetti(rng):
    """La paperella appoggiata per bene sul cemento: tre colpetti di plastica cava."""
    x = np.zeros(n_of(1.3))
    for k, t0 in enumerate((.0, .24, .62)):
        n = n_of(.16); e = np.zeros(n); e[:n_of(.0025)] = rng.normal(size=n_of(.0025))
        c = resonator_bank(f32(e), [610 + 25 * k, 1130, 1980, 3300], [.035, .028, .016, .010], [1, .7, .4, .2])[:n]
        mix_into(x, c, n_of(t0), (.8, .7, 1.0)[k])
    return fade(reverb(f32(x), ir_nave(), wet=.20, dry=1, tail=True)[:n_of(2.2)], .0005, .8)


def passetti(rng):
    """Sei passetti di stivaletti di gomma bagnati, di corsa e in punta di piedi."""
    x = np.zeros(n_of(1.7)); t0 = 0.0
    for k in range(6):
        n = n_of(.13)
        s = bp(white(n, rng), 500, 2600, 2) * env_ad(n, .003, .045)
        mix_into(x, _tonfo(170 + 14 * (k % 2), 90, .06, .04), n_of(t0), .7)
        mix_into(x, f32(s / np.abs(s).max()), n_of(t0), .45)
        f = env_points([(0, 880 + 120 * rng.random()), (.05, 1340 + 200 * rng.random())], n_of(.05))     # la gomma
        mix_into(x, f32(np.sin(2 * np.pi * np.cumsum(f) / SR) * env_ad(n_of(.05), .008, .03)), n_of(t0 + .055), .14)
        t0 += .165 + .012 * rng.normal()
    return fade(reverb(f32(x), ir_nave(), wet=.26, dry=1, tail=True)[:n_of(2.6)], .0005, .9)


def passo_griglia(rng, tono=1.0):
    """Qualcosa di pesante sulla griglia di ferro, da sotto: il peso, le sbarre che suonano, polvere."""
    n = n_of(1.3); x = np.zeros(n)
    mix_into(x, _tonfo(95 * tono, 44, .3, .22), 0, 1.0)
    e = np.zeros(n); e[:n_of(.006)] = rng.normal(size=n_of(.006))
    f = np.array([212, 339, 517, 783, 1210, 1740]) * tono * rng.uniform(.98, 1.02, 6)
    x += .55 * resonator_bank(f32(e), list(f), [.55, .42, .33, .22, .15, .10], [1, .8, .6, .5, .3, .2])[:n]
    x += .10 * bp(white(n, rng), 2500, 8000, 2) * env_points([(0, 0), (.05, 1), (.4, .2), (1.3, 0)], n)
    return fade(reverb(f32(x), ir_nave(), wet=.3, dry=.9, tail=True)[:n_of(2.2)], .001, .8)


def lei(rng):
    """Re, Si, Sol, Si, lente; una pausa in cui prende fiato; poi il Do, mezzo tono troppo alto, tenuto."""
    D6, B5, G5, C6 = 86, 83, 79, 84
    note = [(.0, 1.02, hz(D6 + TRASPORTO, -12), 'a'), (1.02, .92, hz(B5 + TRASPORTO, -18), 'o'), (1.94, .92, hz(G5 + TRASPORTO, 6), 'a'),
            (2.86, 1.20, hz(B5 + TRASPORTO, -9), 'u'), (4.34, 2.6, hz(C6 + 1 + TRASPORTO, 0), 'a')]
    x = _norm(voce(rng, note, 7.4, scivola=.16))
    x = nastro(rng, x, quanto=.005, velocita=.3)
    x = sdoppia(x, cent=12.0, quanto=.32)
    y = f32(hp(sottacqua(x, chiuso=1900.0), 80, 2))
    tubo = lp(comb(lp(y, 1300, 2), .0067, .6, damp=.5), 1500, 2)
    y = .8 * y + .12 * tubo
    return fade(reverb(f32(y), ir_sala(), wet=.30, dry=.9, tail=True)[:n_of(8.6)], .05, 1.6)


def main():
    print('Risveglio (build di stupore)')
    for k, (f, fe, ac) in enumerate(((58, .10, .10), (66, .16, .06), (47, .12, .12))):
        salva(CART, ('cuore_goccia', 'cuore_sole', 'cuore_cuore')[k], tum(np.random.default_rng(20 + k), f, fe, ac), loudness=-19, corto=True)
    salva(CART, 'cuore_ultimo', ultimo(np.random.default_rng(31)), loudness=-15, corto=True)
    for k in range(3):
        salva(CART, f'banco_lampade_{k + 1:02d}', banco(np.random.default_rng(40 + k), 1 + .1 * k), loudness=-15, corto=True)
    salva(CART, 'corrente_taglio', taglio(np.random.default_rng(50)), loudness=-11, picco=-1.6, corto=True)
    salva(CART, 'orecchio_fischio', fischio(np.random.default_rng(51)), loudness=-38)
    salva(CART, 'paperella_colpetti', colpetti(np.random.default_rng(52)), loudness=-20, corto=True)
    salva(CART, 'passetti_gomma', passetti(np.random.default_rng(53)), loudness=-20, corto=True)
    for k in range(2):
        salva(CART, f'passo_griglia_{k + 1:02d}', passo_griglia(np.random.default_rng(60 + k), 1 - .07 * k), loudness=-17, corto=True)
    salva('lei', 'lei_finisce_la_sigla', lei(np.random.default_rng(1997)), loudness=-22, qualita=5)


if __name__ == '__main__':
    main()
