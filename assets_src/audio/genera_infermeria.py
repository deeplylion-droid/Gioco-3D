"""Suoni dell'infermeria e delle pozze (squadra infermeria, 24 dicembre 2026; docs/visione/reparti/infermeria_pozze.md).

- lei_visita: la morte «La visita», una traccia sola di 6,3 s coi tempi della scena (TEMPI, uguali in
  scripts/ui/morte_visita.gd): la mano si chiude (0), tre strappi sul grigliato (0,4), l'acqua sopra la testa e il mondo
  a 400 Hz (1,2), affondi col tuo cuore, la sigla nell'orecchio (1,5), la nota sbagliata (2,7), l'ultima nota che cala e muore
  (3,4-4,2), niente (fino a 5,5), stoffa bagnata che si strappa (5,5), l'urlo (6,0-6,3).
- lei_visita_breve: dalla seconda morte (1,1 s): la presa, l'acqua, l'urlo.
- pozza_mi, _re, _si, _sol: le quattro note di vetro delle pozze (la coda della sigla nel minore, audio.md); pozza_tonfo:
  il rosa, il do che non suona, e ogni colore tolto: un tonfo vuoto.
- lei_nocca: la nocca di lei sotto il pavimento dell'infermeria (tre varianti).
- applauso_bagnato: tre battute lente di mani bagnate e molli.
- lei_tasta: il palmo che cerca sul grigliato (quattro varianti).
- orecchio_cuore_loop, orecchio_stoffa_loop, orecchio_nenia: quello che si sente col fonendoscopio.
- turno_campanello: il quadretto della sala d'attesa chiama il prossimo.
- stanza_si_svuota: l'infermeria allagata che si svuota dalla grata (6 s).

Solo sintesi, più i campioni CC0 di Kenney già usati. Deterministico. Uscita: godot/audio/infermeria/.
Uso: blender-venv/bin/python genera_infermeria.py [nomi]; poi catalogo.py."""
import sys
import numpy as np

from comune import SR, ir_nave, ir_piccola, ir_sala, kenney, salva
from genera_canto_sigla import hz, TRASPORTO
from genera_canto_sirena import sdoppia, nastro, voce
from genera_effetti import cigolio_metallo, impulso
from genera_lei import _norm, bolla_grossa, dito, mano, morso_gola, strappo
from genera_proposte import bollicina
from lib_audio import (brown, bp, db, env_ad, env_points, f32, fade, hp, limiter, lp, make_loop, mix_into, n_of, pan, pitch,
                       resonator_bank, reverb, smooth_noise, stereo, t_axis, varispeed, white)

CART = 'infermeria'
TEMPI = dict(strappi=0.4, sotto=1.2, dito=2.7, viso=3.4, spegne=3.4, pollice=4.7, cede=5.5, fauce=6.0, nero=6.3)
MI, RE, SI, SOL, DO = 76 - 1, 74, 71, 67, 72     # nel minore il mi è bemolle


def al(x, g):
    return _norm(x) * db(g)


def cuore(rng, forza=1.0):
    """Un battito sentito da dentro la testa: tum-tà."""
    out = np.zeros(n_of(0.5))
    for t0, f, g in ((0, 47, 1.0), (0.24, 58, 0.62)):
        k = n_of(0.2)
        tt = t_axis(k)
        fr = f * (1 + 1.1 * np.exp(-tt / 0.018))
        x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * env_ad(k, 0.004, 0.16)
        x += lp(white(k, rng), 160, 2) * env_ad(k, 0.002, 0.05) * 0.5
        mix_into(out, x * g * forza, n_of(t0))
    return f32(out)


def presa_e_strappi(rng, dur):
    out = np.zeros((n_of(dur), 2))
    # la mano che si chiude sullo stivale: gomma e acqua, il fiato che esce, il corpo sul metallo
    mix_into(out, stereo(al(pitch(kenney('impactSoft_medium_001.ogg'), -4), -2)), 0)
    mix_into(out, stereo(al(dito(rng, 1.0, palmo=True), -5)), 0)
    k = n_of(0.34)
    fiato = bp(white(k, rng), 380, 1900, 2) * env_points([(0, 0), (0.02, 1), (0.12, 0.45), (0.34, 0)], k)
    mix_into(out, stereo(al(fiato, -10)), n_of(0.07))
    grata = resonator_bank(impulso(0.7), np.array([143, 231, 388, 611, 954, 1490]), [0.5, 0.4, 0.3, 0.2, 0.14, 0.1], [1, .9, .7, .5, .3, .2])
    mix_into(out, stereo(al(grata, -5)), n_of(0.16))
    # tre strappi: il guanto e la lancia che grattano le maglie
    for i, t0 in enumerate((0.40, 0.66, 0.93)):
        d = 0.21
        k = n_of(d)
        maglie = np.zeros(k)
        for q in np.arange(0, d, 0.0115 - 0.0014 * i):
            tt = resonator_bank(impulso(0.03), rng.uniform(0.94, 1.06) * np.array([1250, 2100, 3400]), [0.012, 0.008, 0.005], [1, .7, .4])
            mix_into(maglie, tt * rng.uniform(0.4, 1.0), n_of(q))
        gr = bp(white(k, rng), 700, 4200, 2) * 0.35 + _norm(maglie) * 0.7
        gr *= env_points([(0, 0), (0.02, 1), (0.13, 0.7), (d, 0)], k)
        mix_into(out, pan(al(gr, -7 + i), [-0.35, 0.3, -0.1][i]), n_of(t0))
        mix_into(out, stereo(al(pitch(kenney('impactSoft_medium_003.ogg'), -6), -9)), n_of(t0))
    return out


def tuffo_sotto(rng, dur=1.0):
    """L'acqua che si chiude sopra la testa."""
    k = n_of(dur)
    fc = env_points([(0, 5200), (0.10, 2600), (0.28, 520), (dur, 330)], k)
    from lib_audio import tv_biquad
    x = tv_biquad(white(k, rng), 'lowpass', fc, np.full(k, 0.8)) * env_points([(0, 0), (0.02, 1), (0.2, 0.6), (dur, 0)], k)
    sub = np.sin(2 * np.pi * np.cumsum(env_points([(0, 88), (0.5, 38), (dur, 32)], k)) / SR) * env_points([(0, 0), (0.05, 1), (dur, 0)], k)
    return f32(_norm(x) * 0.8 + sub * 0.6)


def urlo(rng, d=0.30):
    """L'urlo pieno: il gioco ha già il suo (jumpscare_glitch): qui la gola e la fauce che si apre tutta insieme."""
    x = morso_gola(rng, True)
    a = n_of(0.62)
    c = x[a:a + n_of(d)]
    k = len(c)
    f = np.linspace(690, 1180, k) * (1 + 0.03 * smooth_noise(k, 30, rng))
    g = np.tanh(3.5 * (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.8 * np.sin(2 * np.pi * np.cumsum(f * 1.498) / SR) + 0.6 * np.sin(2 * np.pi * np.cumsum(f * 0.5) / SR)))
    g = bp(g * (0.7 + 0.5 * np.abs(smooth_noise(k, 70, rng))), 260, 5200, 2)
    y = stereo(_norm(g)) * 0.8 + _norm(c) * 0.7 + stereo(_norm(bp(white(k, rng), 900, 7000, 2))) * 0.35
    return np.tanh(y * 1.6) * env_points([(0, 0), (0.008, 1), (d - 0.012, 1), (d, 0)], k)[:, None]


def frase_visita(rng):
    """Nell'orecchio: mi, re, si, sol; poi l'ultima, sbagliata di mezzo tono, tenuta. (inizi da 0 = 1,5 s della scena)."""
    note = [(0.0, 0.28, hz(MI + TRASPORTO + 12), 'u'), (0.28, 0.28, hz(RE + TRASPORTO + 12), 'u'), (0.56, 0.28, hz(SI + TRASPORTO + 12), 'o'),
            (0.84, 0.36, hz(SOL + TRASPORTO + 12), 'o'), (1.20, 1.9, hz(DO + 1 + TRASPORTO + 12), 'a')]
    x = _norm(voce(rng, note, 3.1, scivola=0.10))
    x = sdoppia(nastro(rng, x, 0.006, 0.4), cent=11, quanto=0.35)
    # muore: l'altezza cala e il volume va a niente in 0,8 s, da 1,9 (= 3,4 della scena)
    a = n_of(1.9)
    coda = x[a:]
    vel = np.concatenate([np.linspace(1.0, 0.84, n_of(0.8)), np.full(max(len(coda) - n_of(0.8), 0), 0.84)])[:len(coda)]
    y = varispeed(coda, vel)[:n_of(0.8)]
    y = y * (1 - np.linspace(0, 1, len(y))) ** 1.8
    return f32(np.concatenate([x[:a], y]))


def lei_visita(rng):
    T = TEMPI
    dur = 8.2
    out = np.zeros((n_of(dur), 2))
    mix_into(out, presa_e_strappi(rng, 1.4), 0)
    mix_into(out, stereo(al(tuffo_sotto(rng, 1.1), -3)), n_of(T['sotto'] - 0.06))
    # sott'acqua: un fondo quasi niente, bolle che salgono via, il cuore
    k = n_of(T['cede'] - T['sotto'])
    fondo = lp(brown(k, rng), 120, 2) * env_points([(0, 0), (0.3, 1), (2.2, 0.7), (2.95, 0.12), (T['cede'] - T['sotto'], 0.10)], k)
    mix_into(out, stereo(al(fondo, -19)), n_of(T['sotto']))
    t = T['sotto'] + 0.12
    while t < 2.9:
        g = (1 - (t - T['sotto']) / 1.9)
        b = bolla_grossa(rng, rng.uniform(170, 420), scoppio=False) if rng.random() < 0.3 else bollicina(rng, rng.uniform(500, 1500), rng.uniform(0.012, 0.03), rise=0.7)
        mix_into(out, pan(al(lp(b, 1400), -15 - 14 * (1 - g)), rng.uniform(-0.7, 0.7)), n_of(t))
        t += rng.exponential(0.055 + 0.16 * (1 - g))
    for i, tb in enumerate((1.62, 2.24, 2.90, 3.62, 4.42, 5.05)):
        mix_into(out, stereo(al(cuore(rng), [-11, -11, -12, -14, -17, -19][i])), n_of(tb))
    # la sigla, dentro l'orecchio destro: vicinissima, senza stanza
    f = frase_visita(rng)
    f = hp(f, 130, 2)
    v = np.stack([lp(f, 1500) * 0.55, f], axis=1)
    mix_into(out, _norm(v) * db(-8.5), n_of(1.5))
    # il dito sotto il mento: la pelle che striscia sulla pelle
    k = n_of(0.55)
    stri = bp(white(k, rng), 240, 1500, 2) * (0.6 + 0.4 * np.abs(smooth_noise(k, 24, rng))) * env_points([(0, 0), (0.12, 1), (0.4, 0.6), (0.55, 0)], k)
    mix_into(out, pan(al(stri, -21), -0.3), n_of(T['dito']))
    # il pollice sull'occhio: un appoggio morbido, a sinistra
    mix_into(out, pan(al(lp(dito(rng, 1.0, palmo=True), 700), -20), -0.8), n_of(T['pollice'] + 0.12))
    # la pelle che cede, un centimetro alla volta
    for i, (t0, d) in enumerate(((5.50, 0.055), (5.62, 0.06), (5.72, 0.07), (5.81, 0.07), (5.89, 0.11))):
        mix_into(out, pan(al(lp(strappo(rng, d), 5200), -17 + 2.2 * i), 0.15), n_of(t0))
    mix_into(out, urlo(rng, T['nero'] - T['fauce']) * db(-0.5), n_of(T['fauce']))
    # nel nero, bolle
    k = n_of(1.9)
    mix_into(out, stereo(al(lp(brown(k, rng), 140, 2) * env_points([(0, 0), (0.05, 1), (1.9, 0)], k), -22)), n_of(T['nero']))
    t = T['nero'] + 0.10
    while t < dur - 0.5:
        g = (t - T['nero']) / 1.5
        b = bollicina(rng, rng.uniform(420, 1300), rng.uniform(0.014, 0.035), rise=0.6)
        mix_into(out, pan(al(lp(b, 1300), -18 - 16 * g), rng.uniform(-0.6, 0.6)), n_of(t))
        t += rng.exponential(0.05 + 0.2 * g)
    return fade(limiter(out, -1.0), 0, 0.4)


def lei_visita_breve(rng):
    dur = 1.9
    out = np.zeros((n_of(dur), 2))
    mix_into(out, presa_e_strappi(rng, 1.4)[:n_of(0.42)] * env_points([(0, 1), (0.36, 1), (0.42, 0)], n_of(0.42))[:, None], 0)
    mix_into(out, stereo(al(tuffo_sotto(rng, 0.7), -3)), n_of(0.34))
    for i, t0 in enumerate((0.60, 0.68, 0.75)):
        mix_into(out, stereo(al(strappo(rng, 0.07), -12 + 2 * i)), n_of(t0))
    mix_into(out, urlo(rng, 0.28) * db(-0.5), n_of(0.80))
    return fade(limiter(out, -1.0), 0, 0.4)


def vetro(rng, m):
    """Una nota di vetro bagnato, la coda lunga: il dito sull'orlo di un bicchiere e un tocco."""
    f = hz(m)
    d = 3.4
    k = n_of(d)
    tt = t_axis(k)
    x = np.zeros(k)
    for r, g, dec in ((1, 1.0, 2.6), (2.0, 0.20, 1.6), (2.756, 0.24, 1.0), (4.07, 0.10, 0.5), (5.40, 0.09, 0.3)):
        for det in (-0.7, 0.7):
            x += np.sin(2 * np.pi * (f * r + det * (0.5 + 0.2 * r)) * tt + rng.uniform(0, 6.3)) * g * 0.5 * np.exp(-tt * 6.9 / dec / 2.2)
    x *= 1 - np.exp(-tt / 0.012)
    x *= 1 + 0.10 * np.sin(2 * np.pi * 4.3 * tt)
    mix_into(x, al(bollicina(rng, f * 1.5, 0.018, rise=0.5), -20), 0)
    y = reverb(lp(x, 5200), ir_sala(), wet=0.34, dry=0.8, tail=True)
    return fade(y[:n_of(4.2)], 0, 0.8)


def tonfo(rng):
    """Vuoto: la vasca senza nota."""
    k = n_of(0.8)
    x = resonator_bank(impulso(0.8), np.array([67, 104, 171, 262]), [0.34, 0.24, 0.14, 0.08], [1, .7, .4, .2])
    x = _norm(x) + lp(white(k, rng), 300, 2)[:len(x)] * env_ad(len(x), 0.003, 0.12) * 0.7
    return fade(reverb(x, ir_sala(), wet=0.3, dry=0.9, tail=True)[:n_of(1.8)], 0, 0.6)


def nocca(rng, i):
    """Toc, da sotto: osso molle sul ferro bagnato, il pozzetto che risponde."""
    x = np.zeros(n_of(0.9))
    c = lp(pitch(kenney('impactSoft_medium_00%d.ogg' % i), 5 - i), 1900)
    mix_into(x, al(c, -2), 0)
    ferro = resonator_bank(impulso(0.6), np.array([212, 355, 598, 911]) * (1 + 0.03 * i), [0.22, 0.15, 0.09, 0.05], [1, .7, .4, .2])
    mix_into(x, al(ferro, -6), 0)
    y = lp(reverb(x, ir_piccola(), wet=0.45, dry=0.7, tail=True), 1500)
    return fade(y[:n_of(1.0)], 0, 0.3)


def applauso(rng):
    dur = 3.5
    out = np.zeros((n_of(dur), 2))
    for t0, g in ((0.55, 0), (1.50, -1), (2.45, -3)):
        for s, dt in ((-0.12, 0.0), (0.12, 0.007)):
            k = n_of(0.09)
            sc = bp(white(k, rng), 500, 2600, 2) * env_ad(k, 0.0012, 0.07)
            mix_into(out, pan(al(sc, -5 + g), s), n_of(t0 + dt))
        mix_into(out, stereo(al(lp(pitch(kenney('impactSoft_medium_002.ogg'), -2), 1400), -3 + g)), n_of(t0))
        mix_into(out, stereo(al(dito(rng, 1.0, palmo=True), -8 + g)), n_of(t0 + 0.004))
        # le mani che si staccano, appiccicate
        sl = pitch(kenney('slime_000.ogg'), 2)[:n_of(0.22)]
        mix_into(out, stereo(al(sl * np.linspace(0, 1, len(sl)) ** 2, -19 + g)), n_of(t0 + 0.42))
    y = reverb(out, ir_sala(), wet=0.22, dry=1.0, tail=True)
    return fade(y[:n_of(4.2)], 0, 0.6)


def tasta(rng, i):
    x = np.zeros((n_of(0.95), 2))
    mano(rng, x[:, 0], 0.0, 0.9)
    x[:, 1] = x[:, 0]
    fer = resonator_bank(impulso(0.5), np.array([143, 231, 388, 611]) * (1 + 0.02 * i), [0.3, 0.22, 0.15, 0.1], [1, .8, .6, .4])
    mix_into(x, stereo(al(fer, -13)), n_of(0.24))
    k = n_of(0.4)
    st = bp(white(k, rng), 300, 1700, 2) * env_points([(0, 0), (0.1, 1), (0.4, 0)], k)
    mix_into(x, stereo(al(st, -18)), n_of(0.42))
    return fade(x.mean(1), 0, 0.2)


def orecchio_cuore(rng):
    """Lento (52), dentro la lana: quello che non dovrebbe esserci."""
    per = 60 / 52
    n = n_of(per * 4)
    x = np.zeros(n + n_of(1))
    for i in range(4):
        mix_into(x, cuore(rng, 1.0 + 0.06 * rng.standard_normal()), n_of(per * i + 0.05))
    y = x[:n]
    y[:n_of(1)] += x[n:n + n_of(1)]
    tubo = resonator_bank(np.pad(y, (0, 0)), np.array([95, 190, 310]), [0.05, 0.04, 0.03], [1, .4, .2])[:n]
    return f32(_norm(y) * 0.8 + _norm(tubo) * 0.3 + lp(white(n, rng), 200, 2) * 0.01)


def orecchio_stoffa(rng):
    """Ovatta che si assesta, e il mare lontano."""
    d = 7.0
    k = n_of(d + 1)
    mare = lp(brown(k, rng), 260, 2) * (0.55 + 0.45 * np.sin(2 * np.pi * t_axis(k) / 3.5))
    st = bp(white(k, rng), 500, 2200, 2) * np.clip(smooth_noise(k, 2.2, rng) - 0.55, 0, 1) ** 1.5
    return make_loop(f32(_norm(mare) * 0.7 + _norm(st) * 0.28), d, 1.0)


def orecchio_nenia(rng):
    """Dall'altra parte del muro: mi, re, si, sol, a bocca chiusa. L'ultima non arriva."""
    note = [(0.0, 0.9, hz(MI + TRASPORTO), 'u'), (0.9, 0.9, hz(RE + TRASPORTO), 'u'), (1.8, 0.9, hz(SI - 12 + TRASPORTO + 12), 'u'), (2.7, 2.0, hz(SOL + TRASPORTO), 'u')]
    x = lp(_norm(voce(rng, note, 4.9, scivola=0.25)), 620, 2)
    return fade(reverb(x, ir_nave(), wet=0.4, dry=0.7, tail=True)[:n_of(6.5)], 0.05, 1.5)


def svuota(rng):
    """L'acqua che scende per 5 s e se ne va dalla grata: il gorgo, il risucchio finale, le gocce."""
    dur = 7.5
    k = n_of(dur)
    out = np.zeros((k, 2))
    base = np.stack([lp(white(k, rng), 900, 2), lp(white(k, rng), 900, 2)], axis=1)
    out += _norm(base) * db(-15) * env_points([(0, 0.5), (1, 1), (4.2, 0.9), (5.1, 0.25), (6, 0), (dur, 0)], k)[:, None]
    t = 0.1
    while t < 5.1:
        u = t / 5.1
        b = bolla_grossa(rng, rng.uniform(70, 130) * (1 + 1.6 * u ** 3), scoppio=True)
        mix_into(out, pan(al(b, -13 + 6 * u), rng.uniform(-0.25, 0.25)), n_of(t))
        t += rng.uniform(0.09, 0.24) * (1.25 - 0.75 * u)
    d = 0.9
    kk = n_of(d)
    f = env_points([(0, 160), (0.5, 420), (d, 760)], kk)
    ris = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.12 * np.sin(2 * np.pi * 17 * t_axis(kk)))) / SR) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 17 * t_axis(kk))))
    ris = lp(ris + bp(white(kk, rng), 300, 1600, 2) * 0.7, 1800) * env_points([(0, 0), (0.1, 1), (0.7, 0.8), (d, 0)], kk)
    mix_into(out, stereo(al(ris, -9)), n_of(4.75))
    from genera_lei import gocce
    g = np.zeros(k)
    gocce(rng, g, 5.3, 7.0, 9, 1.5)
    mix_into(out, stereo(g * 1.6), 0)
    return fade(reverb(out, ir_piccola(), wet=0.2, dry=1.0, tail=True)[:n_of(8.0)], 0.02, 0.8)


def turno(rng):
    """Il campanello della sala d'attesa: due note piccole, la seconda un quarto di tono calante."""
    k = n_of(2.4)
    tt = t_axis(k)
    x = np.zeros(k)
    for da, m in ((0.0, SOL), (0.42, MI - 12 - 0.45)):
        f = hz(m)
        y = np.zeros(k)
        for r, g, dec in ((1, 1.0, 0.9), (2.0, 0.35, 0.5), (3.01, 0.16, 0.3), (5.1, 0.07, 0.12)):
            y += np.sin(2 * np.pi * f * r * tt) * g * np.exp(-tt * 3.2 / dec)
        y *= 1 - np.exp(-tt / 0.003)
        mix_into(x, y, n_of(da))
    x = bp(_norm(x), 420, 3200, 2)          # un altoparlante da poco
    return fade(reverb(x, ir_piccola(), wet=0.25, dry=0.9, tail=True)[:n_of(2.6)], 0, 0.5)


def main():
    q = sys.argv[1:]
    def si(n):
        return not q or n in q
    R = np.random.default_rng
    if si('visita'):
        salva(CART, 'lei_visita', lei_visita(R(101)), picco=-0.5, qualita=6, nota='La visita, 6,3 s')
        salva(CART, 'lei_visita_breve', lei_visita_breve(R(102)), picco=-0.5, qualita=6, nota='dalla seconda morte')
    if si('note'):
        for i, (n, m) in enumerate((('mi', MI), ('re', RE), ('si', SI), ('sol', SOL))):
            salva(CART, 'pozza_' + n, vetro(R(110 + i), m), loudness=-26, corto=True, nota='nota di vetro delle pozze')
        salva(CART, 'pozza_tonfo', tonfo(R(115)), loudness=-24, corto=True, nota='la pozza che non suona')
    if si('nocca'):
        for i in range(3):
            salva(CART, 'lei_nocca_%02d' % (i + 1), nocca(R(120 + i), i), loudness=-20, corto=True, nota='bussa da sotto il pavimento')
    if si('applauso'):
        salva(CART, 'applauso_bagnato', applauso(R(130)), loudness=-16, corto=True, nota='tre battute, lente')
    if si('tasta'):
        for i in range(4):
            salva(CART, 'lei_tasta_%02d' % (i + 1), tasta(R(140 + i), i), loudness=-19, corto=True, nota='il palmo che cerca')
    if si('orecchio'):
        salva(CART, 'orecchio_cuore_loop', orecchio_cuore(R(150)), loudness=-20, corto=True, nota='il cuore dell\'agnellino')
        salva(CART, 'orecchio_stoffa_loop', orecchio_stoffa(R(151)), loudness=-28, nota='ovatta e mare')
        salva(CART, 'orecchio_nenia', orecchio_nenia(R(152)), loudness=-24, nota='la sigla dietro il muro')
    if si('turno'):
        salva(CART, 'turno_campanello', turno(R(170)), loudness=-24, corto=True, nota='chiamano il prossimo')
    if si('svuota'):
        salva(CART, 'stanza_si_svuota', svuota(R(160)), loudness=-17, nota='l\'infermeria che si svuota')


if __name__ == '__main__':
    main()
