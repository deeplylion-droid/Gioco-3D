"""I suoni dei giochi dei bambini (visione «bambini e squalo», 24 dicembre), tutti di sintesi, bassi e da mettere nello spazio. Nessuna voce
vera: la risatina è la gola sintetica di lei, più corta e più in su, sentita attraverso la lana bagnata.
- bambini/risatina_01..06: quattro-sei colpetti di gola che scendono; bambini/cera_cola: la cera molle che scivola sulle piastrelle;
- bambini/clic_lanterna: l'interruttore e il gas che prende; bambini/manina: la lana zuppa che si stringe intorno alla tua mano (finale);
- bambini/acqua_testa_01..03: l'acqua che sciaborda dentro la testa del cubo; effetti/vetroresina_01..03: la statua che si volta.
Uso: blender-venv/bin/python genera_bambini_giochi.py"""
import numpy as np
from comune import ir_nave, ir_piccola, salva
from genera_ambiente import bollicina
from genera_effetti import impulso
from genera_lei import gola, tratto
from lib_audio import SR, bp, env_points, f32, fade, hp, lp, mix_into, mono, n_of, resonator_bank, reverb, smooth_noise, white


def norm(x): p = float(np.abs(x).max()); return x / p if p > 0 else x


def risatina(k):
    rng = np.random.default_rng(4100 + k); n = [5, 4, 6, 3, 5, 4][k]; f0 = [430, 470, 405, 500, 450, 385][k]; passo = [.125, .14, .112, .16, .13, .15][k]
    out = np.zeros(n_of(n * passo * 1.25 + .5)); t = .04
    for i in range(n):
        d = rng.uniform(.075, .105) * (1.35 if i == n - 1 else 1); m = n_of(d + .05); f = f0 * (1.16 - .055 * i) * rng.uniform(.97, 1.03)
        g = gola(rng, d + .05, env_points([(0, f * 1.10), (d * .35, f), (d + .05, f * .86)], m), jitter=.03, shimmer=.12, sotto=0.0, aspira=.55)[:m]
        v = tratto(rng, g, [(520, 4.0, 1.0), (1500, 5.0, .55), (3300, 6.0, .16)], moto=.05, velocita=3.0)[:m]
        h = bp(white(m, rng), 900, 3600, 2) * env_points([(0, 0), (.012, 1), (.045, 0)], m) * .22          # la «h»
        e = env_points([(0, 0), (.014, 1), (d * .5, .7), (d + .05, 0)], m); mix_into(out, (norm(v) * e + h) * (1 - .09 * i) * rng.uniform(.85, 1.05), n_of(t)); t += passo * rng.uniform(.9, 1.15) * (1 + .05 * i)
    x = lp(out, 2300, 2); return f32(fade(mono(reverb(x, ir_piccola(), wet=.16)), .004, .15))


def cera():
    rng = np.random.default_rng(4200); n = n_of(1.3); e = env_points([(0, 0), (.08, 1), (.5, .5), (1.3, 0)], n)
    x = lp(bp(white(n, rng), 180, 1500, 2) * (.5 + .5 * smooth_noise(n, 7, rng)) * e, 1500, 2) * .5
    for _ in range(34): mix_into(x, bollicina(rng, rng.uniform(260, 900), rng.uniform(.012, .04), rise=.4) * rng.uniform(.08, .3), n_of(rng.uniform(.03, 1.0)))
    return f32(fade(x, .01, .2))


def clic():
    rng = np.random.default_rng(4300); n = n_of(.9); x = np.zeros(n)
    for t, a in ((.0, 1.0), (.034, .55)): mix_into(x, resonator_bank(impulso(.05), [1850, 3900, 620], [.006, .004, .012], [1, .5, .5]) * a, n_of(t))
    mix_into(x, lp(bp(white(n_of(.7), rng), 220, 2600, 2) * env_points([(0, 0), (.05, 1), (.16, .35), (.7, 0)], n_of(.7)), 1900, 2) * .35, n_of(.05)); return f32(fade(x, .001, .1))


def manina():
    rng = np.random.default_rng(4400); n = n_of(1.6); e = env_points([(0, 0), (.12, .9), (.4, .5), (.75, 1), (1.6, 0)], n)
    x = lp(white(n, rng) * (.4 + .6 * np.abs(smooth_noise(n, 22, rng))) * e, 900, 2) * .8
    for _ in range(22): mix_into(x, bollicina(rng, rng.uniform(380, 1300), rng.uniform(.006, .02), rise=.6) * rng.uniform(.05, .2), n_of(rng.uniform(.1, 1.2)))
    for t in (.95, 1.2, 1.42): mix_into(x, bollicina(rng, rng.uniform(700, 1100), .03, rise=.9) * .22, n_of(t))      # tre gocce che cadono
    return f32(fade(x, .02, .2))


def testa(k):
    rng = np.random.default_rng(4500 + k); n = n_of(1.5); s = np.sin(2 * np.pi * np.arange(n) / SR * rng.uniform(1.1, 1.6) + rng.uniform(0, 6)); e = np.clip(s, 0, 1) ** 1.5 * env_points([(0, 0), (.2, 1), (1.1, .8), (1.5, 0)], n)
    x = bp(white(n, rng), 240, 1100, 2) * e * .5
    for _ in range(26): t = rng.uniform(.05, 1.35); mix_into(x, bollicina(rng, rng.uniform(300, 950), rng.uniform(.01, .035), rise=.7) * rng.uniform(.05, .3) * (.3 + e[min(n_of(t), n - 1)]), n_of(t))
    return f32(fade(resonator_bank(x, [430, 780], [.03, .02], [.5, .3]) * .4 + x, .02, .2))      # (dentro una scatola di ceramica)


def vetroresina(k):
    rng = np.random.default_rng(4600 + k); n = n_of(1.5); d = .5; x = np.zeros(n); t = .03
    while t < d + .1:      # attrito a scatti fini: una plastica cava e secca, non legno
        a = np.sin(np.pi * min(t / (d + .1), 1)) ** .6; mix_into(x, resonator_bank(impulso(.03), [rng.uniform(300, 380), rng.uniform(820, 980), 2100], [.03, .016, .006], [1, .6, .25]) * a * rng.uniform(.3, 1), n_of(t)); t += rng.uniform(.012, .034)
    mix_into(x, resonator_bank(impulso(.1), [128, 210, 465], [.09, .07, .04], [1, .6, .3]) * 1.1, n_of(d + .12))         # il piedistallo che si posa
    for _ in range(9): mix_into(x, resonator_bank(impulso(.02), [rng.uniform(2500, 5200)], [.004], [1]) * rng.uniform(.03, .12), n_of(d + rng.uniform(.15, .8)))     # briciole
    y = mono(reverb(x, ir_nave(), wet=.18))[:n_of(2.4)]; return f32(fade(y, .003, .9))


def tubo():
    n = n_of(1.8); x = np.zeros(n); mix_into(x, resonator_bank(impulso(.05), [196, 412, 655, 1130], [.42, .30, .18, .07], [1, .7, .45, .2]), 0)
    return f32(fade(mono(reverb(lp(x, 1500, 2), ir_nave(), wet=.35))[:n_of(2.2)], .001, .8))      # (nocche piccole, attraverso il tubo)


for k in range(6): salva('bambini', f'risatina_{k + 1:02d}', risatina(k), loudness=-25, corto=True, qualita=5, nota="la risatina dell'agnellino dietro le zampe")
salva('bambini', 'cera_cola', cera(), loudness=-23, corto=True, qualita=5, nota='la faccia di cera del cubo che cola')
salva('bambini', 'clic_lanterna', clic(), loudness=-20, corto=True, qualita=5, nota='la lanterna del cubo')
salva('bambini', 'manina', manina(), loudness=-24, corto=True, qualita=5, nota='la manina di lana bagnata che prende la tua, nel finale')
for k in range(3): salva('bambini', f'acqua_testa_{k + 1:02d}', testa(k), loudness=-27, corto=True, qualita=5, nota="l'acqua dentro la testa del cubo")
for k in range(3): salva('effetti', f'vetroresina_{k + 1:02d}', vetroresina(k), loudness=-22, corto=True, qualita=5, nota='una statua che si volta alle tue spalle')
salva('effetti', 'tubo_colpo', tubo(), loudness=-23, corto=True, qualita=5, nota='qualcuno batte sul tubo, dall altra parte')
