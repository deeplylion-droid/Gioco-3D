"""I suoni della mente di lei (jilly-mente, 24 dicembre): il gorgoglio che corre nel tubo, la manata sull'acqua, le tre note
in su di quando ti trova, la nota che cala quando è delusa, il sospiro, la gomma dei giocattoli grandi. La voce è la gola
sintetica del canto (voce() di genera_canto_sirena.py): niente voce umana. Poi catalogo.py e licenze.py.
Uso: /home/user/tools/blender-venv/bin/python assets_src/audio/genera_lei_mente.py"""
import numpy as np

from comune import ir_nave, ir_sala, salva
from genera_canto_sigla import hz
from genera_canto_sirena import nastro, sdoppia, sottacqua, voce
from genera_lei import _norm
from lib_audio import (SR, bp, brown, comb, env_ad, env_points, f32, fade, hp, limiter, lp, mix_into, n_of, pink,
                       resonator_bank, reverb, smooth_noise, varispeed, white)

NOTA = 'la mente di lei (24 dicembre), sintesi del progetto: '


def m1(x):
    return x.mean(axis=1) if x.ndim == 2 else x


def gorgoglio(rng, dur=3.4):
    """Qualcosa di grosso che passa nell'acqua di un tubo: massa d'acqua spinta, bolle grandi che si staccano, il ferro."""
    n = n_of(dur)
    corpo = bp(brown(n, rng), 60, 420, 2) * (0.55 + 0.45 * smooth_noise(n, 3.0, rng))
    corpo *= env_points([(0, 0), (0.5, 0.7), (dur * 0.55, 1.0), (dur, 0)], n)
    bolle = np.zeros(n)
    t = 0.15
    while t < dur - 0.5:
        f = float(rng.uniform(95, 260))
        k = n_of(rng.uniform(0.09, 0.2))
        a = np.arange(k) / SR
        b = np.sin(2 * np.pi * (f * a + f * 1.6 * a * a)) * np.exp(-a * rng.uniform(16, 30)) * np.minimum(a / 0.006, 1)
        mix_into(bolle, b, n_of(t), float(rng.uniform(0.25, 1.0)))
        t += float(rng.exponential(0.11)) + 0.03
    x = _norm(corpo) * 0.8 + _norm(bolle) * 0.75
    tubo = comb(lp(x, 900, 2), 0.0046, 0.7, damp=0.55) * 0.35 + comb(lp(x, 900, 2), 0.0071, 0.66, damp=0.6) * 0.3
    return fade(m1(reverb(lp(x * 0.6 + tubo, 1100, 2), ir_nave(), wet=0.4, dry=0.8, tail=True)), 0.02, 0.6)


def manata(rng):
    """Un palmo aperto sull'acqua, e l'onda che arriva sulle piastrelle."""
    n = n_of(2.4)
    x = np.zeros(n)
    k = n_of(0.05)
    colpo = hp(white(k, rng), 500, 2) * np.exp(-np.arange(k) / SR * 90)
    mix_into(x, colpo, 0, 1.0)
    k = n_of(0.35)
    a = np.arange(k) / SR
    mix_into(x, np.sin(2 * np.pi * (118 * a - 90 * a * a)) * np.exp(-a * 13), n_of(0.004), 1.1)
    k = n_of(1.0)
    mix_into(x, bp(pink(k, rng), 500, 5200, 2) * env_ad(k, 0.03, 0.55), n_of(0.02), 0.9)
    k = n_of(1.7)
    onda = bp(pink(k, rng), 300, 3000, 2) * env_points([(0, 0), (0.5, 0.5), (0.8, 0.42), (1.7, 0)], k)
    mix_into(x, onda * (0.7 + 0.3 * smooth_noise(k, 14.0, rng)), n_of(0.45), 0.55)
    return m1(reverb(f32(x), ir_sala(), wet=0.22, dry=1.0, tail=True))


def canta(rng, note, dur, chiuso=2600.0, coda=0.25):
    x = _norm(voce(rng, note, dur, scivola=0.07))
    x = sdoppia(nastro(rng, x, quanto=0.004, velocita=0.5), cent=12.0, quanto=0.3)
    return m1(reverb(f32(sottacqua(x, chiuso=chiuso)), ir_sala(), wet=coda, dry=1.0, tail=True))


def gomma(rng, dur, liscia):
    """Vinile gonfio che striscia sulle piastrelle bagnate: attacca e scivola."""
    n = n_of(dur)
    f = 155 + 60 * smooth_noise(n, 5.0, rng) + 25 * np.sin(2 * np.pi * 3.1 * np.arange(n) / SR)
    fase = np.cumsum(f) / SR
    dente = (fase % 1.0) * 2 - 1
    x = bp(dente, 220, 1900, 2) * np.clip(smooth_noise(n, 9.0, rng) * 1.3 + 0.35, 0, 1)
    x = _norm(x) * (0.35 if liscia else 0.6) + _norm(bp(pink(n, rng), 400, 3500, 2)) * 0.3
    x *= env_points([(0, 0), (0.06, 1), (dur * 0.6, 0.7), (dur, 0)], n)
    return m1(reverb(f32(x), ir_sala(), wet=0.15, dry=1.0, tail=True))


def tonfo(rng, grande):
    """Un gonfiabile che tocca terra: sordo, pieno d'aria, con un rimbalzo piccolo."""
    n = n_of(0.9 if grande else 0.22)
    x = np.zeros(n)
    for t0, g in ([(0.0, 1.0), (0.26, 0.4), (0.42, 0.18)] if grande else [(0.0, 1.0)]):
        k = min(n_of(0.24 if grande else 0.12), n - n_of(t0))
        a = np.arange(k) / SR
        f = 82 if grande else 310
        mix_into(x, np.sin(2 * np.pi * f * a * (1 - 0.6 * a)) * np.exp(-a * (17 if grande else 42)), n_of(t0), g)
        mix_into(x, bp(pink(k, rng), 150, 1200, 2) * np.exp(-a * 38), n_of(t0), g * 0.7)
    return m1(reverb(f32(x), ir_sala(), wet=0.18 if grande else 0.08, dry=1.0, tail=True))


def sospiro(rng):
    n = n_of(1.9)
    x = bp(pink(n, rng), 350, 2300, 2) * env_points([(0, 0), (0.35, 1), (0.8, 0.6), (1.9, 0)], n)
    v = _norm(voce(rng, [(0.0, 1.8, hz(55), 'o')], 1.9, scivola=0.5)) * env_points([(0, 0), (0.3, 0.5), (1.9, 0)], n)
    return m1(reverb(f32(_norm(x) * 0.7 + varispeed(v, np.linspace(1.0, 0.86, n))[:n] * 0.45), ir_sala(), wet=0.2, dry=1.0, tail=True))


def main():
    g = np.random.default_rng
    for k in range(3):
        salva('lei', f'gorgoglio_tubo_{k + 1:02d}', limiter(gorgoglio(g(2400 + k)), -4), loudness=-27.0, nota=NOTA + 'il gorgoglio che corre nel tubo')
    for k in range(2):
        salva('lei', f'lei_manata_{k + 1:02d}', limiter(manata(g(2410 + k)), -2), loudness=-19.0, nota=NOTA + 'la manata sull\'acqua')
    # tre note in su (do-mi-sol nel registro della sua gola, un po' stonate): contenta
    salva('lei', 'lei_tre_note', limiter(canta(g(2420), [(0.05, .24, hz(60, -8), 'u'), (.29, .24, hz(64, 6), 'u'), (.53, .75, hz(67, 14), 'a')], 1.5), -4),
          loudness=-22.0, nota=NOTA + 'tre note in su, quando ti trova')
    salva('lei', 'lei_nota_cala', limiter(canta(g(2421), [(0.05, .5, hz(62), 'o'), (.55, 1.3, hz(58, -40), 'u')], 2.0), -4),
          loudness=-24.0, nota=NOTA + 'una nota che cala, delusa')
    # cucù: due note verso l'angolo sbagliato
    salva('lei', 'lei_cucu', limiter(canta(g(2422), [(0.05, .34, hz(67, 5), 'u'), (.42, .8, hz(63, -10), 'u')], 1.4), -4),
          loudness=-23.0, nota=NOTA + 'due note, cucù')
    salva('lei', 'lei_sospiro', limiter(sospiro(g(2423)), -4), loudness=-28.0, nota=NOTA + 'un sospiro')
    salva('effetti', 'gomma_striscia', limiter(gomma(g(2430), 1.3, False), -4), loudness=-25.0, nota=NOTA + 'un gonfiabile grande che striscia')
    salva('effetti', 'gomma_cigola', limiter(gomma(g(2431), 0.28, True), -4), loudness=-32.0, nota=NOTA + 'vinile che cigola nel gesto')
    for k in range(2):
        salva('effetti', f'gomma_cade_{k + 1:02d}', limiter(tonfo(g(2432 + k), True), -3), loudness=-22.0, nota=NOTA + 'un gonfiabile grande che cade')
    salva('effetti', 'gomma_tocca', limiter(tonfo(g(2435), False), -4), loudness=-28.0, nota=NOTA + 'una paperella che saltella')

    # la conta: dieci note della sigla, una per volta, contate piano (l'ultima mezzo tono sopra, e quella giusta)
    from genera_musica import FINE_A2
    mel = [m for _b, m, _d in FINE_A2][-10:]
    for k, (m, n) in enumerate(zip(mel, 'abcdefghil')):
        ultima = n == 'l'
        for nome, alza in (('l', 100.0), ('l_giusta', 0.0)) if ultima else ((n, float(g(2450 + k).normal(0, 9))),):
            d = 1.3 if ultima else 0.62
            salva('lei', f'lei_conta_{nome}', limiter(canta(g(2450 + k), [(0.03, d, hz(m - 16, alza), 'uao'[k % 3])], d + 0.25, coda=0.3), -4),
                  loudness=-24.0, nota=NOTA + 'la conta, nota ' + nome)
    # un'unghia sul vetro dell'oblò
    n = n_of(0.35)
    a = np.arange(n) / SR
    v = sum(np.sin(2 * np.pi * f * a) * np.exp(-a * d) * q for f, d, q in ((2150, 60, 1.0), (3420, 85, .5), (5230, 120, .25), (410, 45, .6)))
    salva('lei', 'vetro_colpetto', limiter(m1(reverb(f32(lp(v, 5200, 2)), ir_sala(), wet=0.12, dry=1.0, tail=True)), -4), loudness=-28.0, nota=NOTA + "un'unghia sul vetro")


if __name__ == '__main__':
    main()
