"""Suoni degli interni della build di stupore (docs/visione/reparti/interni.md):
- goccia_mi, _sol, _do, _si, _la: le cinque gocce delle docce, ognuna intonata (la prima battuta della sigla: Mi5 Sol5 Do6
  Si5 La5 Sol5), ognuna nel suo recipiente (secchiello, vassoio, barattolo, tazza, bacinella);
- goccia_stonata: l'ultima, sulla paperella: un sol calante di mezzo tono, di gomma;
- stoffa_flop: un asciugamano bagnato che cade su un altro, alle spalle; stoffa_scivola: il telo del regalo; tenda_scorre;
- carta_strappo: la striscia di carta da parati che viene via;
- carillon_lanterna_loop: la sigla da un carillon di latta che si ferma prima dell'ultima nota e ricomincia;
- fischietto_risposta: un altro fischietto, lontanissimo, nella sala.
Solo sintesi e campioni CC0 di Kenney già usati. Uscita: godot/audio/interni/."""
import numpy as np

from comune import ir_nave, ir_sala, salva
from genera_effetti import impulso
from genera_giocatore import norm
from lib_audio import (bp, env_ad, env_points, fade, hp, lp, make_ir, mix_into, mono, n_of, pink, read_audio, resonator_bank, reverb,
                       reverb_loop, smooth_noise, t_axis, white)

CART = 'interni'
NOTE = {'mi': 659.26, 'sol': 783.99, 'do': 1046.5, 'si': 987.77, 'la': 880.0}
# (rapporti dei modi, smorzamenti, guadagni): latta, vassoio, barattolo di vetro, tazza, bacinella
CORPI = {
    'mi': ([1, 2.41, 3.9, 5.2], [.55, .22, .12, .06], [1, .35, .2, .1]),
    'sol': ([1, 1.52, 2.7, 4.4], [.8, .5, .3, .15], [1, .28, .22, .12]),
    'do': ([1, 2.76, 5.4], [.9, .35, .14], [1, .3, .12]),
    'si': ([1, 2.2, 3.6], [.45, .2, .1], [1, .32, .16]),
    'la': ([1, 1.98, 3.1, 4.6], [.6, .3, .16, .08], [1, .4, .18, .1]),
}


def goccia(rng, f, corpo, gomma=False):
    n = n_of(1.5)
    out = np.zeros(n)
    # la goccia: la bolla che si chiude (tono che sale) e il ticchettio dell'impatto
    t = t_axis(n_of(0.05))
    bolla = np.sin(2 * np.pi * (f * 0.55 * t + f * 5.0 * t * t)) * env_ad(len(t), 0.001, 0.04)
    mix_into(out, bolla * 0.30, n_of(0.006))
    k = n_of(0.012)
    mix_into(out, norm(bp(white(k, rng), 1800, 9000, 2) * env_ad(k, 0.0003, 0.008)) * (0.10 if gomma else 0.22), 0)
    r, d, g = corpo
    ris = resonator_bank(impulso(1.4), np.array(r) * f, np.array(d) * (0.16 if gomma else 1.0), g)
    mix_into(out, norm(ris) * (0.8 if not gomma else 0.65), n_of(0.004))
    if gomma:   # la paperella: un «plop» sordo e un filo di fischio
        t = t_axis(n_of(0.16))
        mix_into(out, np.sin(2 * np.pi * (f * 0.5 * t - f * 0.35 * t * t)) * env_ad(len(t), 0.002, 0.12) * 0.55, 0)
    ir = make_ir(1.6, seed=21)
    return fade(hp(mono(reverb(out, ir, wet=0.28, dry=1.0)), 180), 0.0, 0.25)


def flop(rng, peso=1.0):
    n = n_of(0.6); out = np.zeros(n)
    for quando, amp, taglio in ((0.0, 1.0, 420), (0.045, 0.6, 700), (0.13, 0.35, 520)):
        k = n_of(0.20)
        mix_into(out, lp(pink(k, rng), taglio * peso, 3) * env_ad(k, 0.004, 0.13) * amp, n_of(quando))
    k = n_of(0.3)
    mix_into(out, bp(white(k, rng), 1500, 5200, 2) * env_ad(k, 0.02, 0.16) * 0.055, n_of(0.01))
    return fade(mono(reverb(norm(out), make_ir(1.4, seed=5), wet=0.22)), 0, 0.2)


def fruscio(rng, durata, lo, hi, colpi):
    n = n_of(durata)
    x = bp(white(n, rng), lo, hi, 2) * (0.35 + 0.65 * smooth_noise(n, colpi, rng, 2) ** 2)
    return norm(x)


def strappo(rng):
    n = n_of(1.15)
    # la fibra che cede: tanti piccoli scatti, sempre più fitti, sopra un fruscio
    out = fruscio(rng, 1.15, 900, 7500, 38) * env_points([(0, 0), (.05, .5), (.5, .8), (.95, 1), (1.1, 0), (1.15, 0)], n) * 0.6
    t = 0.03
    while t < 1.05:
        k = n_of(0.006)
        mix_into(out, bp(white(k, rng), 1200, 9500, 2) * env_ad(k, 0.0002, 0.004) * rng.uniform(0.2, 0.9), n_of(t))
        t += rng.uniform(0.003, 0.022) * (1.2 - 0.6 * t)
    return fade(norm(out), 0.0, 0.05)


def carillon(rng):
    """Battute 1-4 della sigla in Do, un'ottava sopra, un filo stonate; manca l'ultimo do. Si ripete dopo un respiro."""
    from genera_musica import FRASE_A_1_6
    bat = 0.62
    n = n_of(16 * bat + 1.4); out = np.zeros(n)
    for b, m, d in FRASE_A_1_6:
        if b >= 14:       # l'ultimo do non arriva mai
            break
        f = 440.0 * 2 ** ((m - 69) / 12) * 2 * 2 ** (rng.normal(0, 9) / 1200)
        k = n_of(1.6)
        nota = resonator_bank(impulso(1.6), np.array([1.0, 2.0, 5.4, 8.9]) * f, [0.75, 0.3, 0.08, 0.03], [1.0, 0.16, 0.22, 0.08])
        mix_into(out, norm(nota)[:k] * rng.uniform(0.7, 1.0), n_of(0.05 + b * bat + rng.normal(0, 0.012)))
        s = n_of(0.004)
        mix_into(out, bp(white(s, rng), 2500, 9000) * env_ad(s, .0002, .003) * 0.12, n_of(0.05 + b * bat))
    mec = bp(pink(n, rng), 700, 2600) * (0.4 + 0.6 * (np.sin(2 * np.pi * 5.0 * t_axis(n)) > 0.92)) * 0.035
    return mono(reverb_loop(hp(out + mec, 300), make_ir(0.9, seed=9), wet=0.14))


def main():
    rng = np.random.default_rng(1224)
    for nome, f in NOTE.items():
        salva(CART, f'goccia_{nome}', goccia(rng, f, CORPI[nome]), loudness=-22.0, corto=True)
    salva(CART, 'goccia_stonata', goccia(rng, NOTE['sol'] * 2 ** (-0.62 / 12), CORPI['la'], gomma=True), loudness=-21.0, corto=True)
    salva(CART, 'stoffa_flop', flop(rng), loudness=-20.0, corto=True)
    n = n_of(1.3)
    sc = fruscio(rng, 1.3, 500, 5200, 9) * env_points([(0, 0), (.15, .6), (.7, 1), (1.0, .5), (1.3, 0)], n)
    mix_into(sc, flop(rng, 0.8)[:n_of(0.5)] * 0.7, n_of(0.78))
    salva(CART, 'stoffa_scivola', fade(norm(sc), 0, .1), loudness=-23.0, corto=True)
    n = n_of(0.9)
    td = fruscio(rng, 0.9, 1200, 7000, 14) * env_points([(0, 0), (.1, .7), (.6, .8), (.9, 0)], n) * 0.35
    for k in range(9):       # gli anelli sull'asta
        r = resonator_bank(impulso(0.12), np.array([2300., 3700., 5900.]) * rng.uniform(.92, 1.08), [.03, .02, .012], [1, .6, .3])
        mix_into(td, norm(r) * rng.uniform(.15, .4), n_of(0.05 + k * 0.075 + rng.uniform(0, .02)))
    salva(CART, 'tenda_scorre', fade(norm(td), 0, .1), loudness=-24.0, corto=True)
    salva(CART, 'carta_strappo', strappo(rng), loudness=-21.0, corto=True)
    salva(CART, 'carillon_lanterna_loop', carillon(rng), loudness=-26.0)
    from comune import AUDIO
    import os
    fis = read_audio(os.path.join(AUDIO, 'effetti', 'fischietto.ogg'))
    lon = mono(reverb(lp(hp(fis, 900), 2600), ir_sala(), wet=0.9, dry=0.12))
    salva(CART, 'fischietto_risposta', fade(norm(lon), 0.0, 1.0), loudness=-30.0, corto=True)


if __name__ == '__main__':
    main()
