"""Le cose della nave che erano mute: i suoni chiesti dai reparti (docs/visione/richieste_audio.md). Di sintesi, dalla stessa
fisica: colpi (modi di risonanza), attriti (strappi e scivoli), stoffe, carte, acque, motorini, carillon.
Uso: genera_cose.py [nome ...]     (l'inizio del nome; senza: tutti). Ogni suono ha il suo seme: rifarne uno non cambia gli altri."""
import json
import sys
import zlib

import numpy as np

import ricette as R
from comune import QUI, ir_piccola, ir_sala, kenney, salva
from genera_ambiente import bollicina
from genera_musica import carillon
from lib_audio import (SR, bp, brown, env_ad, env_points, f32, fade, hp, lp, make_loop, mix_into, mono, n_of, pink, resonator_bank,
                       reverb, smooth_noise, t_axis, trim_silence, tv_biquad, varispeed, white)

M = R.metti


def colpo(r, modi, dec, gua=None, scatto=.004, rumore=.12, dur=None, fermo=False):
    """Una cosa colpita: i suoi modi (Hz), quanto durano (s), e il rumore del contatto."""
    modi = np.array(modi, float) * (1 if fermo else r.uniform(.96, 1.04))
    dec = np.broadcast_to(np.asarray(dec, float), modi.shape)
    n = n_of(dur or max(dec) * 1.5 + .05)
    e = np.zeros(n)
    k = n_of(scatto)
    e[:k] = np.hanning(k)
    e[:k * 3] += white(k * 3, r) * rumore * np.linspace(1, 0, k * 3)
    return f32(fade(resonator_bank(e, modi, dec, gua if gua is not None else 1 / np.arange(1, len(modi) + 1) ** .6), 0, .02))


def attrito(r, dur, f0, f1, q=9, ritmo=6.0, armoniche=(1, 2, 3, 5), corpo=None, ruvido=.2, vaga=.25):
    """Una cosa che striscia su un'altra: attacca e scivola."""
    n = n_of(dur)
    f = np.geomspace(f0, f1, n) * (1 + vaga * smooth_noise(n, 2.4, r))
    g = np.clip(smooth_noise(n, ritmo, r) + .3, 0, 1) ** 1.4
    x = (2 * ((np.cumsum(f) / SR) % 1) - 1) * g + white(n, r) * ruvido * g
    y = sum(tv_biquad(x, 'bandpass', f * a, q) / a ** .8 for a in armoniche)
    if corpo:
        y = y * .6 + resonator_bank(y, corpo, [.08] * len(corpo), [.4 / (i + 1) for i in range(len(corpo))])
    return f32(fade(y * env_points([(0, 0), (dur * .12, 1), (dur * .8, .8), (dur, 0)], n), .01, .05))


def fruscio(r, dur, lo, hi, colpi=2, grana=30.0):
    """Stoffa, carta, cerata: gesti di rumore con la loro grana."""
    n = n_of(dur)
    e = np.zeros(n)
    for i in range(colpi):
        c = (i + .5) / colpi * dur + r.uniform(-.1, .1) * dur / colpi
        w = dur / colpi * r.uniform(.3, .5)
        e += np.exp(-.5 * ((t_axis(n) - c) / (w * .6)) ** 2) * r.uniform(.6, 1)
    return f32(fade(bp(white(n, r), lo, hi, 1) * e * (.45 + .55 * np.clip(smooth_noise(n, grana, r) + .2, 0, 1)), .01, .05))


def crepitio(r, dur, ritmo0, ritmo1, modi, dec=.006, sale=True):
    """Schiocchi che si infittiscono: strappi, crepe, nastro, cera che si sbriciola."""
    y = np.zeros(n_of(dur + .1))
    t = 0.0
    while t < dur:
        u = t / dur
        c = resonator_bank(np.r_[1.0, np.zeros(n_of(dec * 4))], np.array(modi) * r.uniform(.85, 1.18), [dec] * len(modi), [1 / (i + 1) ** .5 for i in range(len(modi))])
        mix_into(y, c * r.uniform(.25, 1) * ((.4 + .6 * u) if sale else (1 - .7 * u)), n_of(t))
        t += r.uniform(.3, 1.7) / (ritmo0 + (ritmo1 - ritmo0) * u)
    return f32(fade(y, 0, .03))


def bolle(r, dur, quante, f0, f1):
    y = np.zeros(n_of(dur + .2))
    for _ in range(quante):
        mix_into(y, bollicina(r, r.uniform(f0, f1), r.uniform(.015, .05), rise=r.uniform(.05, .3), dur=.18) * r.uniform(.2, 1), n_of(r.uniform(0, dur)))
    return f32(fade(y, 0, .05))


def scroscio(r, dur, lo=300, hi=5000, attacco=.05, muore=.6):
    n = n_of(dur)
    return f32(fade(bp(white(n, r), lo, hi, 1) * env_points([(0, 0), (attacco, 1), (dur * muore, .4), (dur, 0)], n) * (.7 + .3 * smooth_noise(n, 14, r)), 0, .06))


def motore_loop(r, f, dur=3.0, denti=9, ruvido=.3, xf=.4):
    n = n_of(dur + xf)
    f = round(f * dur) / dur
    ph = 2 * np.pi * f * t_axis(n)
    x = sum(a * np.sin(k * ph + r.uniform(0, 6)) for k, a in ((1, 1), (2, .5), (denti, .3), (denti * 2, .12)))
    return make_loop(f32(x * .4 + bp(white(n, r), 300, 3000, 1) * ruvido * (.7 + .3 * np.sin(ph))), dur, xf)


def carillon_note(r, note, passo, stanco=0.0):
    d = passo * len(note) + 2.4
    y = np.zeros(n_of(d))
    for i, m in enumerate(note):
        if m:
            mix_into(y, carillon(r, R.hz(m, r.normal(0, 6 + 14 * stanco)), .8, stanco), n_of(i * passo * (1 + stanco * i / len(note) * .5)))
    return f32(fade(y, 0, .4))


CODA = [m for m, _ in R.CODA]
FERRO, LATTA, LEGNO, PLASTICA = [310, 742, 1380, 2210, 3400], [520, 1180, 1960, 3150, 4700], [190, 410, 760, 1240], [240, 530, 910, 1500]
VETRO = [1240, 2730, 4100, 6300]

# nome: (cartella, quanti, LUFS, corto, ricetta)
COSE = {
    # luce, menu, interfaccia
    'smalto': ('interfaccia', 5, -26, 1, lambda r: M(.2, [(colpo(r, [1650, 3300, 5100], [.03, .02, .012]), 0), (colpo(r, [420, 880], .03) * .4, .012)])),
    'cera': ('interfaccia', 6, -30, 1, lambda r: fruscio(r, r.uniform(.14, .24), 1400, 5200, 1, 140)),
    'foglio': ('interfaccia', 3, -28, 1, lambda r: fruscio(r, .5, 900, 7500, 3, 60)),
    'foto_esce': ('interfaccia', 2, -28, 1, lambda r: M(.6, [(fruscio(r, .45, 1500, 8000, 1, 90), 0), (colpo(r, PLASTICA, .03) * .3, .42)])),
    'pastello_rotola': ('interfaccia', 2, -32, 1, lambda r: M(1.1, [(colpo(r, LEGNO, .02) * (.9 ** i), .05 + i * (.055 + .006 * i)) for i in range(11)])),
    'lumino_clic': ('effetti', 2, -26, 1, lambda r: colpo(r, [1300, 2700], [.03, .02])),
    'vetro_scalda': ('effetti', 4, -32, 1, lambda r: colpo(r, VETRO, [.12, .08, .05, .03], scatto=.0008)),
    'sospiro_muro': ('lei', 2, -36, 1, lambda r: lp(R.fiato(r, False, 2.2, 0), 900, 2)),
    'vetro_crepa': ('effetti', 3, -16, 1, lambda r: M(1.1, [(colpo(r, VETRO, [.3, .2, .14, .08], scatto=.0007, rumore=.6), 0), (crepitio(r, .7, 60, 12, [2900, 5200, 7600], .004, False) * .6, .02)])),
    'vetro_ghiaccio': ('effetti', 2, -28, 0, lambda r: crepitio(r, 2.4, 14, 60, [3800, 6100, 8800], .003)),
    'vetro_bussate': ('lei', 3, -20, 1, lambda r: M(1.3, [(colpo(r, [410, 980, 2150], [.06, .04, .02], rumore=.3) * f, i * .36 + r.uniform(-.01, .01)) for i, f in enumerate((.8, .85, 1))])),
    'vetro_toc': ('lei', 3, -22, 1, lambda r: colpo(r, [410, 980, 2150], [.06, .04, .02], rumore=.3)),
    'vetro_fiato': ('lei', 2, -30, 1, lambda r: R.fiato(r, False, 1.5, 0)),
    'vetro_colpo_onda': ('effetti', 2, -18, 1, lambda r: M(2.2, [(R.mare_colpo(r, .4)[:n_of(2)], 0), (scroscio(r, 1.8, 500, 6000), .03)])),
    'vetri_tremano': ('effetti', 3, -26, 0, lambda r: M(3.2, [(colpo(r, np.array(VETRO) * r.uniform(.5, 1), .05, scatto=.0008) * r.uniform(.1, 1) * np.exp(-t / 1.1), t) for t in np.sort(r.uniform(0, 2.9, 130))])),
    'gomma_vetro': ('effetti', 1, -26, 1, lambda r: attrito(r, .7, R.hz(84), R.hz(84), 18, 3, (1, 2, 3), VETRO, .05, .006)),
    'tubo_catodico_loop': ('effetti', 1, -38, 0, lambda r: motore_loop(r, 100, 2, 7, .1) + 0),
    'passo_scalzo': ('bambini', 6, -30, 1, lambda r: M(.2, [(lp(R.corpo_pavimento(r, 'gomma'), 500), 0), (bp(white(n_of(.05), r), 700, 3500, 1) * env_ad(n_of(.05), .003, .035) * .25, .004)])),
    # interni, mani, materiali
    'cabina_scrocco': ('effetti', 3, -20, 1, lambda r: M(.5, [(colpo(r, FERRO, .05), 0), (colpo(r, LEGNO, .07), .07)])),
    'cabina_maniglia': ('effetti', 3, -24, 1, lambda r: M(1.1, [(attrito(r, .35, 420, 700, 12, 9, corpo=FERRO) * .6, 0), (colpo(r, FERRO, .04), .38), (attrito(r, .3, 640, 400, 12, 9, corpo=FERRO) * .5, .6), (colpo(r, FERRO, .04) * .7, .92)])),
    'stoffa_flop': ('effetti', 4, -24, 1, lambda r: M(.45, [(lp(brown(n_of(.2), r), 260) * env_ad(n_of(.2), .008, .12) * .8, .03), (fruscio(r, .4, 500, 3600, 1, 24), 0)])),
    'molla_letto': ('effetti', 3, -22, 1, lambda r: M(.9, [(varispeed(colpo(r, [280, 610, 1130, 1840], [.4, .3, .2, .12], dur=.7), 1 + .12 * np.sin(np.linspace(0, 60, n_of(.6)))), 0), (attrito(r, .3, 700, 900, 14, 12) * .15, .02)])),
    'tenda_asta': ('effetti', 3, -22, 1, lambda r: M(.9, [(fruscio(r, .8, 600, 5000, 2, 40), 0)] + [(colpo(r, LATTA, .03, scatto=.001) * .3, .05 + i * r.uniform(.05, .07)) for i in range(11)])),
    'volantino_stride': ('effetti', 3, -20, 1, lambda r: attrito(r, 1.1, 340, 560, 11, 5, corpo=FERRO)),
    'carta_strappa': ('effetti', 3, -20, 1, lambda r: M(1.0, [(crepitio(r, .85, 90, 220, [2200, 4300, 6900], .003), 0), (fruscio(r, .9, 1200, 8000, 1, 120) * .5, 0)])),
    'nastro_strappa': ('effetti', 3, -26, 0, lambda r: crepitio(r, 2.6, 55, 85, [1900, 3600, 5800], .004)),
    'nastro_sala_strappa': ('effetti', 1, -20, 1, lambda r: M(.6, [(varispeed(carillon_note(r, [88, 86], .2)[:n_of(.4)], np.linspace(1, .2, n_of(.35))), 0), (crepitio(r, .2, 90, 200, [2000, 4000], .004), .22)])),
    'cerotto_strappa': ('effetti', 2, -20, 1, lambda r: crepitio(r, .32, 160, 420, [1700, 3900, 6200], .0025)),
    'paperella': ('effetti', 2, -20, 1, lambda r: M(.6, [(hp(tv_biquad(np.sign(np.sin(2 * np.pi * np.cumsum(np.r_[np.linspace(760, 980, n_of(.12)), np.linspace(980, 700, n_of(.2))]) / SR)) * 1.0, 'bandpass', 1500, 2), 300), 0), (R.fiato(r, True, .25, 0) * .5, .33)])),
    'fischietto_risponde': ('effetti', 1, -34, 0, lambda r: lp(mono(reverb(M(.7, [(np.sin(2 * np.pi * np.cumsum(2350 + 70 * np.sin(2 * np.pi * 38 * t_axis(n_of(.5)))) / SR) * env_points([(0, 0), (.04, 1), (.42, .8), (.5, 0)], n_of(.5)), 0)]), ir_sala(), wet=1.0, dry=.1)), 2600, 2)),
    'serranda_cade': ('effetti', 1, -13, 1, lambda r: M(2.0, [(crepitio(r, .3, 40, 70, FERRO[:4], .02) * .5, 0), (colpo(r, [72, 148, 290, 520, 940, 1700], [.7, .6, .45, .3, .2, .1], rumore=.5) * 1.2, .32), (colpo(r, FERRO, .12) * .35, .45), (colpo(r, FERRO, .1) * .2, .55)])),
    'palmo_metallo': ('giocatore', 4, -27, 1, lambda r: M(.3, [(lp(R.corpo_pavimento(r, 'gomma'), 700), 0), (colpo(r, FERRO, .1) * .3, .003)])),
    'palmo_vetro': ('giocatore', 4, -28, 1, lambda r: M(.3, [(lp(R.corpo_pavimento(r, 'gomma'), 900), 0), (colpo(r, VETRO, .05) * .12, .003)])),
    'palmo_piastrella': ('giocatore', 4, -28, 1, lambda r: M(.25, [(lp(R.corpo_pavimento(r, 'gomma'), 1000), 0), (colpo(r, [1870, 3140], .03) * .15, .002)])),
    'palmo_bagnato': ('giocatore', 4, -26, 1, lambda r: lp(R.mano_bagnata(r, .7), 3000)),
    'stoffa': ('giocatore', 6, -33, 1, lambda r: fruscio(r, r.uniform(.25, .45), 700, 4200, 1, 45)),
    'cerata': ('giocatore', 5, -32, 1, lambda r: M(.4, [(fruscio(r, .35, 1200, 7000, 2, 25), 0), (crepitio(r, .3, 25, 40, [2600, 5100], .003) * .3, 0)])),
    'fibbia': ('giocatore', 4, -28, 1, lambda r: M(.2, [(colpo(r, LATTA, .025, scatto=.001), 0), (colpo(r, LATTA, .02, scatto=.001) * .5, .05)])),
    'grilletto_vuoto': ('giocatore', 3, -27, 1, lambda r: M(.2, [(colpo(r, PLASTICA, .02), 0), (colpo(r, FERRO, .02) * .6, .045)])),
    'piolo': ('giocatore', 6, -24, 1, lambda r: M(.4, [(colpo(r, [205, 520, 1130, 1900], [.2, .15, .1, .05]), 0), (lp(R.corpo_pavimento(r, 'gomma'), 900) * .6, 0)])),
    'dita_grigliato': ('giocatore', 2, -28, 1, lambda r: M(1.2, [(colpo(r, FERRO, .05, scatto=.001) * (1 - i / 16), .05 + i * .075) for i in range(13)])),
    'mattonella_scricchiola': ('effetti', 4, -26, 1, lambda r: crepitio(r, .35, 30, 90, [1870, 3140, 4780], .008)),
    'fili_tendono': ('effetti', 3, -28, 1, lambda r: attrito(r, .7, 900, 1500, 30, 12, (1, 2), None, .5)),
    'cera_sbriciola': ('effetti', 3, -32, 1, lambda r: crepitio(r, .5, 80, 30, [2500, 5200], .003, False)),
    # acqua, atmosfera, meccaniche
    'lenzuolo_acqua': ('lei', 2, -18, 1, lambda r: M(1.6, [(attrito(r, .5, 160, 420, 4, 8, ruvido=1.0), 0), (scroscio(r, 1.3, 250, 4200, .03), .2), (bolle(r, 1.0, 26, 280, 1300) * .3, .3)])),
    'acqua_lama': ('ambiente', 2, -26, 0, lambda r: M(4.6, [(scroscio(r, 2.4, 250, 2600, 1.4, .8), 0), (varispeed(scroscio(r, 2.6, 180, 1700, .3, .5), .9), 1.9)])),
    'corda_acqua': ('ambiente', 4, -26, 1, lambda r: M(.6, [(scroscio(r, .45, 700, 6500, .01, .3), 0), (bolle(r, .4, 9, 900, 2600) * .3, .05)])),
    'gocce_addosso': ('ambiente', 4, -32, 1, lambda r: M(.3, [(bp(white(n_of(.012), r), 1800, 8000, 1) * env_ad(n_of(.012), .0006, .009) * r.uniform(.3, 1), t) for t in np.sort(r.uniform(0, .22, 5))])),
    'grata_espira': ('ambiente', 3, -30, 0, lambda r: lp(R.fiato(r, False, 3.4, 0), 1200, 2) + 0),
    'acqua_copre': ('giocatore', 2, -22, 1, lambda r: M(1.4, [(tv_biquad(white(n_of(.7), r), 'lowpass', np.geomspace(6000, 280, n_of(.7)), 1.2) * env_ad(n_of(.7), .02, .6), 0), (bolle(r, 1.1, 22, 160, 620), .1)])),
    'getto_colpo': ('giocatore', 4, -20, 1, lambda r: M(.3, [(hp(lp(brown(n_of(.12), r), 300) * env_ad(n_of(.12), .003, .08), 45), 0), (scroscio(r, .25, 700, 7000, .004, .3), 0)])),
    'getto_tosse': ('giocatore', 3, -22, 1, lambda r: M(.8, [(scroscio(r, .12, 500, 5000, .01) * r.uniform(.5, 1), t) for t in (0, .19, .31, .52)])),
    'manometro_tic': ('giocatore', 3, -34, 1, lambda r: colpo(r, [2400, 4100], .008, scatto=.0008)),
    'impatto_vetro': ('effetti', 3, -24, 1, lambda r: M(.5, [(scroscio(r, .4, 1500, 9000, .004, .4), 0), (colpo(r, VETRO, .1) * .3, 0)])),
    'impatto_lamiera': ('effetti', 3, -20, 1, lambda r: M(.7, [(scroscio(r, .4, 700, 6000, .004, .4) * .7, 0), (colpo(r, [130, 320, 610, 1080], [.4, .3, .2, .1]), 0)])),
    'impatto_stoffa': ('effetti', 3, -26, 1, lambda r: lp(scroscio(r, .35, 200, 2600, .006, .4), 1900)),
    'impatto_gomma': ('effetti', 3, -24, 1, lambda r: M(.4, [(scroscio(r, .3, 400, 4200, .005, .4) * .6, 0), (colpo(r, [98, 190, 330], .08), 0)])),
    'impatto_legno': ('effetti', 3, -23, 1, lambda r: M(.4, [(scroscio(r, .3, 500, 5000, .005, .4) * .5, 0), (colpo(r, LEGNO, .08), 0)])),
    'impatto_plastica': ('effetti', 3, -23, 1, lambda r: M(.4, [(scroscio(r, .3, 600, 5500, .005, .4) * .5, 0), (colpo(r, PLASTICA, .09), 0)])),
    'esca_lamiera': ('effetti', 1, -16, 0, lambda r: colpo(r, [88, 176, 305, 520, 870], [2.4, 2.0, 1.5, 1.0, .5])),
    'esca_boa': ('effetti', 1, -18, 0, lambda r: colpo(r, [260, 510, 770], [2.2, 1.6, 1.0])),
    'esca_gomma': ('effetti', 2, -20, 1, lambda r: COSE['paperella'][4](r)),
    'vetro_battito': ('giocatore', 2, -30, 1, lambda r: M(.5, [(lp(R.corpo_pavimento(r, 'gomma'), 160), 0), (lp(R.corpo_pavimento(r, 'gomma'), 130) * .6, .17)])),
    'lei_imita_pompa': ('lei', 2, -28, 1, lambda r: M(1.0, [(lp(R.mm(r, -4), 900) * .7, 0), (R.fiato(r, True, .25, 0) * 1.2, .34), (lp(R.mm(r, -2), 900) * .7, .5)])),
    'bocciolo': ('ambiente', 5, -28, 1, lambda r: R.goccia_intonata(r, r.uniform(70, 82))),
    # lei
    'lei_manata_acqua': ('lei', 3, -15, 1, lambda r: M(1.0, [(R.mano_bagnata(r), 0), (scroscio(r, .8, 300, 5500, .01, .3), .01)])),
    'lei_sospiro': ('lei', 3, -31, 1, lambda r: R.fiato(r, False, 1.6, 0)),
    'lei_pelle_strappa': ('lei', 2, -15, 1, lambda r: M(1.4, [(R.strappo_vinile(r, 1.0), 0), (attrito(r, .9, 300, 1300, 6, 10, ruvido=.6) * .4, .05)])),
    'lei_vinile': ('lei', 5, -27, 1, lambda r: attrito(r, r.uniform(.25, .6), 380, 620, 9, 7, corpo=[210, 470, 880])),
    'lei_palpebra': ('lei', 2, -30, 1, lambda r: colpo(r, PLASTICA, .015, scatto=.001)),
    'lei_unghie': ('lei', 2, -24, 1, lambda r: attrito(r, 1.1, 1700, 2500, 22, 14, (1, 2), LATTA, .4)),
    'lei_stride_aria': ('lei', 1, -20, 1, lambda r: M(1.8, [(attrito(r, 1.2, 900, 420, 14, 6, corpo=PLASTICA), 0), (hp(R.fiato(r, False, 1.6, 0), 900), .2)])),
    'lei_nocca': ('lei', 3, -21, 1, lambda r: colpo(r, [235, 540, 1240], [.08, .05, .03], rumore=.25)),
    'lei_striscia': ('lei', 4, -26, 0, lambda r: M(2.2, [(lp(fruscio(r, 2.0, 160, 1500, 3, 12), 1300), 0), (attrito(r, 1.6, 180, 260, 5, 5, ruvido=.5) * .3, .2)])),
    'lei_tasta_metallo': ('lei', 3, -24, 1, lambda r: M(1.2, [(R.mano_bagnata(r, .4) * f, t) for f, t in ((.7, 0), (.5, .22), (.8, .5))])),
    'lei_gomma_stride': ('lei', 2, -19, 1, lambda r: attrito(r, 1.0, 420, 1250, 16, 5, (1, 2, 3), [180, 390], .1)),
    'lei_gomma_scoppia': ('lei', 1, -12, 1, lambda r: M(.7, [(bp(white(n_of(.05), r), 200, 7000, 1) * env_ad(n_of(.05), .0006, .04) * 1.4, 0), (R.fiato(r, False, .5, 0) * .5, .03), (R.corpo_pavimento(r, 'vetroresina') * .8, 0)])),
    'lei_risata_due': ('lei', 2, -29, 1, lambda r: R.umore(r, [62, 59])),
    'lei_tre_note': ('lei', 2, -27, 0, lambda r: R.umore(r, [55, 59, 62])),
    'lei_nota_cala': ('lei', 2, -27, 0, lambda r: R.umore(r, [59])),
    'lei_manata': ('lei', 3, -15, 1, lambda r: COSE['lei_manata_acqua'][4](r)),
    'gorgoglio_tubo': ('lei', 4, -23, 1, lambda r: M(1.9, [(resonator_bank(bolle(r, 1.5, 30, 130, 520), [212, 424, 640], [.12, .08, .05], [.7, .4, .3]), 0), (lp(scroscio(r, 1.7, 90, 700, .4, .6), 600) * .3, 0)])),
    'gomma_tocca': ('effetti', 4, -25, 1, lambda r: M(.4, [(R.corpo_pavimento(r, 'gomma'), 0), (attrito(r, .12, 300, 240, 8, 9) * .2, .03)])),
    'gomma_striscia': ('effetti', 3, -26, 1, lambda r: attrito(r, r.uniform(.8, 1.2), 230, 310, 8, 6, corpo=[120, 260, 470])),
    'gomma_cade': ('effetti', 2, -19, 1, lambda r: M(1.0, [(R.corpo_pavimento(r, 'gomma') * g, t) for g, t in ((1, 0), (.5, .27), (.25, .43), (.12, .53))])),
    # il finale: la barca, i letti, la foto, la nota che mancava
    'finale_lanterna': ('finale', 2, -24, 1, lambda r: M(.6, [(colpo(r, [1300, 2700], [.03, .02]), 0), (colpo(r, VETRO, .06) * .2, .05), (R.fiato(r, False, .4, 0) * .15, .06)])),
    'finale_piedini': ('finale', 4, -27, 1, lambda r: M(.9, [(COSE['passo_scalzo'][4](r) * r.uniform(.6, 1), t) for t in np.cumsum(r.uniform(.11, .19, 5))])),
    'finale_colpo_nave': ('finale', 1, -13, 1, lambda r: M(3.6, [(R.mare_colpo(r, 1.0), 0), (colpo(r, [58, 116, 201, 377], [1.6, 1.2, .8, .4]) * .8, .02), (R.catena(r) * .2, .5)])),
    'finale_giu': ('finale', 2, -25, 1, lambda r: M(.8, [(lp(R.corpo_pavimento(r, 'moquette'), 600), .25), (fruscio(r, .5, 300, 2400, 1, 20), 0)])),
    'appendi_pompa': ('finale', 1, -22, 1, lambda r: M(1.2, [(colpo(r, FERRO, .1), 0), (fruscio(r, .4, 500, 3500, 1, 30) * .5, .1), (attrito(r, .4, 300, 380, 9, 8, corpo=FERRO) * .3, .35)])),
    'finale_tela': ('finale', 2, -24, 1, lambda r: M(1.3, [(fruscio(r, 1.1, 180, 1900, 2, 16), 0), (attrito(r, .7, 140, 190, 6, 5) * .3, .2)])),
    # (le campanelle del «giusto»: sol si re, che resta appeso; e questa volta sotto c'è un mi)
    'finale_giusto': ('finale', 1, -20, 1, lambda r: M(2.6, [(carillon(r, R.hz(m), .8), t) for m, t in ((79, 0), (83, .12), (86, .24), (88, .55))])),
    'batte_materasso': ('finale', 2, -24, 1, lambda r: M(.8, [(lp(R.corpo_pavimento(r, 'moquette'), 500), 0), (lp(R.corpo_pavimento(r, 'moquette'), 500) * .8, .24)])),
    'finale_quiete': ('finale', 1, -26, 0, lambda r: M(6.5, [(varispeed(lp(attrito(r, 2.6, 95, 62, 6, 2, corpo=[71, 113, 187]), 700), np.linspace(1, .7, n_of(3.2))), 0), (R.sciabordio(r, 2.6) * .5, 3.4)])),
    'tre_colpi': ('finale', 2, -21, 1, lambda r: M(1.4, [(colpo(r, [410, 980, 2150], [.06, .04, .02], rumore=.3) * f, i * .38 + r.uniform(-.01, .01)) for i, f in enumerate((.8, .85, 1))])),
    'finale_flash': ('finale', 1, -20, 1, lambda r: M(1.0, [(colpo(r, [1500, 3400], .02, scatto=.0008), 0), (bp(white(n_of(.12), r), 900, 8000, 1) * env_ad(n_of(.12), .001, .08) * .5, .004)])),
    'finale_motorino': ('finale', 1, -26, 0, lambda r: M(2.2, [(motore_loop(r, 84, 1.6, 9, .3) * env_points([(0, 0), (.05, 1), (1.5, 1), (1.6, 0)], n_of(1.6)), 0), (colpo(r, PLASTICA, .04), 1.62)])),
    'finale_volantino': ('finale', 1, -19, 0, lambda r: M(4.2, [(attrito(r, 1.1, 340, 560, 11, 5, corpo=FERRO), t) for t in (0, 1.4, 2.8)])),
    'finale_commiato': ('finale', 1, -26, 0, lambda r: M(6.2, [(lp(R.firma(np.random.default_rng(5250), -24, .8), 1500), 0)])),
    'finale_fiati': ('finale', 6, -33, 1, lambda r: hp(R.fiato(r, r.random() < .5, r.uniform(.45, .7), 0), 600)),
    'finale_acqua': ('finale', 1, -26, 0, lambda r: M(7.6, [(bolle(r, 7.2, 120, 400, 1700) * .5, 0), (scroscio(r, 7.4, 400, 3800, .8, .8) * .4, 0)])),
    'finale_mare_smette': ('finale', 1, -22, 0, lambda r: M(4.2, [(scroscio(r, .45, 200, 5000, .02, .8), 0), (lp(attrito(r, 2.6, 95, 62, 6, 2, corpo=[71, 113, 187]), 700), .3)])),
    'finale_lana': ('finale', 1, -28, 1, lambda r: COSE['lana_strizzata'][4](r)),
    'finale_toc': ('finale', 1, -22, 1, lambda r: COSE['vetro_toc'][4](r)),
    'finale_settima': ('finale', 1, -27, 0, lambda r: R.in_testa(np.random.default_rng(5300), [(0, 2.8, R.hz(60), 'u')], 1.0)),
    # torre e scarichi, tunnel
    'giunto_veloce': ('torre', 4, -22, 1, lambda r: M(.16, [(colpo(r, [236, 510, 980], [.05, .035, .02]), 0), (bp(white(n_of(.03), r), 900, 5200, 1) * env_ad(n_of(.03), .002, .02) * .4, 0)])),
    'tubo_vento_loop': ('torre', 1, -20, 0, lambda r: make_loop(f32(sum(tv_biquad(pink(n_of(6.8), r), 'bandpass', f * (1 + .06 * smooth_noise(n_of(6.8), .7, r)), q) * a for f, q, a in ((230, 2, 1), (610, 4, .6), (1500, 3, .35)))), 6.0, .8)),
    'pioggia_vetro_loop': ('torre', 1, -26, 0, lambda r: make_loop(f32(bp(white(n_of(8.6), r), 900, 6500, 1) * .05 + M(8.6, [(colpo(r, np.array(VETRO) * r.uniform(.6, 1.2), .02, scatto=.0008, dur=.05) * r.uniform(.05, .6) ** 1.5, t) for t in r.uniform(0, 8.5, 900)])), 8.0, .6)),
    'vetro_cede': ('torre', 2, -14, 1, lambda r: M(2.6, [(crepitio(r, 1.1, 8, 70, [2900, 5200, 7600], .005) * .5, 0), (colpo(r, VETRO, [.5, .35, .2, .1], scatto=.0007, rumore=.7) * 1.2, 1.1), (M(1.2, [(colpo(r, np.array(VETRO) * r.uniform(.8, 1.6), .1, scatto=.0007) * r.uniform(.1, .5), t) for t in r.beta(1.2, 3, 26) * 1.1]), 1.15)])),
    'nastri_vetro': ('tunnel', 4, -26, 1, lambda r: M(2.0, [(lp(fruscio(r, 1.7, 180, 1400, 2, 9), 1300), 0), (attrito(r, 1.3, 240, 380, 10, 4, corpo=[410, 980]) * .4, .2), (R.tentacolo(r) * .25, .05)])),
    'mare_ovattato_loop': ('tunnel', 1, -28, 0, lambda r: make_loop(f32(lp(pink(n_of(11.8), r), 300, 2) * (.6 + .4 * np.sin(2 * np.pi * t_axis(n_of(11.8)) / 10.7)) + bolle(r, 11.6, 16, 90, 240)[:n_of(11.8)] * .15), 10.7, 1.0)),
    # la settima: la stessa voce che al risveglio canticchiava nella tua testa
    'finale_nota': ('finale', 1, -27, 0, lambda r: R.in_testa(np.random.default_rng(5300), [(0, 2.8, R.hz(60), 'u')], 1.0)),
    # bambini, bagnino, agnellino
    'cubo_acqua': ('bambini', 4, -30, 1, lambda r: M(.9, [(resonator_bank(bolle(r, .7, 6, 380, 900), [686, 1372], [.08, .05], [.8, .3]), 0)])),
    'cubo_bolle': ('bambini', 3, -32, 1, lambda r: resonator_bank(bolle(r, 1.0, 14, 500, 1500), [686, 1372], [.07, .05], [.8, .3])),
    'lana_strizzata': ('bambini', 3, -29, 1, lambda r: M(.9, [(lp(fruscio(r, .8, 250, 2200, 2, 16), 1900), 0), (bolle(r, .6, 8, 500, 1500) * .3, .1)])),
    'punti_saltano': ('bambini', 3, -28, 1, lambda r: crepitio(r, .5, 9, 16, [1500, 3300], .006)),
    'zampe_battono': ('bambini', 4, -26, 1, lambda r: M(.6, [(R.corpo_pavimento(r, 'legno') * g, t) for t, g in ((0, .8), (.13, 1), (.31, .7), (.42, .9))])),
    'zoccoli_legno': ('bambini', 4, -24, 1, lambda r: M(.3, [(colpo(r, LEGNO, .04), 0), (colpo(r, LEGNO, .03) * .7, .09)])),
    'mano_petto': ('bambini', 3, -28, 1, lambda r: lp(R.corpo_pavimento(r, 'moquette'), 420)),
    'manina': ('bambini', 2, -30, 1, lambda r: M(.6, [(fruscio(r, .3, 400, 2200, 1, 30), 0), (lp(R.corpo_pavimento(r, 'gomma'), 400) * .6, .22)])),
    'sonaglio': ('bambini', 4, -28, 1, lambda r: M(.6, [(colpo(r, [3100, 4700, 6600], .05, scatto=.0007) * r.uniform(.3, 1), t) for t in np.sort(r.uniform(0, .45, 7))])),
    'bagnino_branchie': ('squalo', 3, -28, 1, lambda r: M(1.4, [(lp(R.fiato(r, False, 1.2, 0), 1500), 0), (bolle(r, 1.0, 8, 200, 600) * .3, .1)])),
    'bagnino_soffio': ('squalo', 3, -25, 1, lambda r: lp(R.fiato(r, False, 1.1, .2), 1800)),
    'bagnino_gomma': ('squalo', 4, -26, 1, lambda r: attrito(r, .6, 210, 340, 8, 7, corpo=[120, 260, 470])),
    'bagnino_vetroresina': ('squalo', 3, -25, 1, lambda r: M(.7, [(R.corpo_pavimento(r, 'vetroresina'), 0), (attrito(r, .5, 260, 330, 9, 8) * .25, .05)])),
    # infermeria, pozze
    'cuore_agnello': ('bambini', 2, -27, 0, lambda r: M(2.0, [(lp(R.corpo_pavimento(r, 'gomma'), 200) * g, t) for t, g in ((0, 1), (.16, .6), (.55, 1), (.71, .6), (1.1, 1), (1.26, .6), (1.65, 1), (1.81, .6))])),
    'stanza_svuota': ('effetti', 1, -20, 0, lambda r: M(4.0, [(tv_biquad(pink(n_of(3.8), r), 'bandpass', np.geomspace(260, 1100, n_of(3.8)), 1.4) * env_points([(0, 0), (.6, 1), (3.2, .6), (3.8, 0)], n_of(3.8)), 0), (bolle(r, 3.0, 40, 140, 520) * .5, .3)])),
    'mare_fonendo': ('ambiente', 1, -26, 0, lambda r: lp(M(5.0, [(scroscio(r, 2.4, 60, 500, 1.1), 0), (scroscio(r, 2.4, 60, 500, 1.1), 2.3)]), 350, 2)),
    # risalita, fiume, tecnici, torre, show
    'lampadina_tic': ('effetti', 4, -30, 1, lambda r: colpo(r, [2900, 4600, 7100], .02, scatto=.0006)),
    'lampadine_banco': ('effetti', 3, -18, 1, lambda r: M(.6, [(colpo(r, [190, 420, 880], [.12, .08, .05], rumore=.4), 0), (colpo(r, FERRO, .08) * .4, .01)])),
    'carillon_scarica': ('musica', 1, -26, 0, lambda r: varispeed(carillon_note(r, CODA[:5] + [0, 0], .42, .6), np.linspace(.95, .45, n_of(6.0)))),
    'carillon_manovella': ('musica', 1, -24, 0, lambda r: carillon_note(r, CODA, .4)),
    'carillon_nota': ('musica', 1, -22, 1, lambda r: carillon(r, R.hz(84))),
    'applauso_anni90': ('effetti', 1, -24, 0, lambda r: lp(bp(sum(R.applauso(r, 9, 4.0) for _ in range(3)), 350, 4200, 1), 4500)),
    'chiusa_cade': ('effetti', 1, -14, 1, lambda r: M(2.2, [(attrito(r, .35, 220, 330, 8, 14, corpo=FERRO), 0), (colpo(r, [64, 128, 250, 470, 900], [.9, .7, .5, .3, .15], rumore=.4), .4), (scroscio(r, 1.5, 200, 3600, .02), .42)])),
    'foglio_scolla': ('effetti', 2, -28, 1, lambda r: M(.8, [(crepitio(r, .4, 30, 60, [1400, 2900], .004) * .7, 0), (fruscio(r, .45, 900, 6000, 1, 40), .3)])),
    'acqua_griglia_loop': ('ambiente', 1, -30, 0, lambda r: make_loop(bolle(r, 6.8, 210, 260, 1100)[:n_of(6.6)] + bp(pink(n_of(6.6), r), 200, 1400, 1) * .05, 6.0, .6)),
    'mattonelle_raschiano': ('effetti', 3, -22, 0, lambda r: attrito(r, 1.7, 260, 340, 5, 16, corpo=[1870, 3140], ruvido=1.4)),
    'plastica_flette': ('lei', 3, -25, 1, lambda r: M(.9, [(attrito(r, .7, 170, 250, 7, 6, corpo=PLASTICA), 0), (colpo(r, PLASTICA, .06) * .5, .62)])),
    'tonfo_tre_metri': ('lei', 1, -14, 1, lambda r: M(1.6, [(R.tentacolo(r), 0), (R.corpo_pavimento(r, 'vetroresina') * 1.2, 0), (attrito(r, .8, 200, 150, 6, 8) * .2, .3)])),
    'colpi_tubo': ('ambiente', 3, -22, 1, lambda r: M(1.6, [(colpo(r, [140, 283, 460, 905], [.5, .4, .3, .15]) * g, t) for t, g in ((0, .8), (.41, 1), (.79, .7))])),
    'vetro_strofinato': ('effetti', 1, -32, 0, lambda r: attrito(r, 4.0, R.hz(88), R.hz(88), 60, 1.2, (1, 2), None, .1, .006) + 0),
    'dinamo_loop': ('effetti', 1, -26, 0, lambda r: motore_loop(r, 62, 2.4, 11, .25)),
    'stoffa_bagnata': ('effetti', 3, -27, 1, lambda r: M(.7, [(lp(fruscio(r, .6, 250, 2600, 2, 18), 2300), 0), (bolle(r, .4, 5, 700, 1800) * .2, .1)])),
    'nodo_cede': ('effetti', 2, -22, 1, lambda r: M(.6, [(attrito(r, .35, 300, 520, 6, 18, ruvido=1), 0), (R.corpo_pavimento(r, 'moquette'), .34)])),
    'grucce': ('effetti', 3, -26, 1, lambda r: M(.9, [(colpo(r, LATTA, .06, scatto=.001) * r.uniform(.3, 1), t) for t in np.sort(r.uniform(0, .7, 6))])),
    'film_scricchiola': ('effetti', 4, -28, 1, lambda r: M(.7, [(crepitio(r, .6, 40, 70, [2100, 4400, 7300], .003), 0), (fruscio(r, .6, 1500, 8000, 2, 35) * .5, 0)])),
    'peluche_piovono': ('effetti', 1, -24, 0, lambda r: M(3.4, [(lp(R.corpo_pavimento(r, 'moquette'), 500) * r.uniform(.3, 1), t) for t in np.sort(r.beta(1.4, 2.4, 60) * 3)])),
    'rulliera': ('effetti', 1, -15, 0, lambda r: M(3.0, [(colpo(r, FERRO, .05, scatto=.002) * r.uniform(.4, 1), .03 * i ** 1.02) for i in range(78)])),
    'montacarichi_loop': ('effetti', 1, -22, 0, lambda r: motore_loop(r, 47, 3, 13, .3)),
    'cuore_pompa': ('tecnici', 1, -16, 1, lambda r: M(.5, [(colpo(r, [54, 108, 170], [.25, .18, .1], scatto=.012), 0), (lp(scroscio(r, .3, 100, 900, .04), 700) * .3, .05)])),
    'anello_pompa': ('tecnici', 1, -17, 0, lambda r: colpo(r, [R.hz(60), R.hz(60) * 2, R.hz(60) * 2.76, R.hz(60) * 5.4], [2.6, 1.6, .7, .2], [1, .5, .25, .1], fermo=True)),
    'giunto_tubo': ('torre', 4, -20, 1, lambda r: M(.3, [(colpo(r, [118, 236, 470], [.12, .08, .05]), 0), (bp(white(n_of(.06), r), 400, 2600, 1) * env_ad(n_of(.06), .004, .04) * .3, 0)])),
    'risucchio': ('torre', 1, -14, 0, lambda r: M(3.2, [(tv_biquad(white(n_of(3), r), 'bandpass', np.geomspace(300, 3800, n_of(3)), 2.2) * np.linspace(0, 1, n_of(3)) ** 2.2, 0), (colpo(r, FERRO, .1) * .6, 2.98)])),
    'tenda_gomma': ('torre', 3, -20, 1, lambda r: M(.7, [(R.corpo_pavimento(r, 'gomma') * 1.2, .05), (attrito(r, .5, 160, 260, 6, 9, ruvido=.8) * .5, 0)])),
    'flash_condensatore': ('torre', 1, -26, 1, lambda r: M(1.6, [(colpo(r, [1500, 3400], .02, scatto=.0008), 0), (np.sin(2 * np.pi * np.cumsum(np.geomspace(2600, 9800, n_of(1.4))) / SR) * env_points([(0, 0), (.1, .25), (1.3, .12), (1.4, 0)], n_of(1.4)), .05)])),
    'stampa_foto': ('torre', 1, -26, 0, lambda r: M(2.2, [(motore_loop(r, 84, 1.6, 9, .3) * env_points([(0, 0), (.05, 1), (1.5, 1), (1.6, 0)], n_of(1.6)), 0), (colpo(r, PLASTICA, .04), 1.62)])),
    'cavo_canta': ('torre', 1, -30, 0, lambda r: f32(fade(sum(tv_biquad(white(n_of(7), r), 'bandpass', np.full(n_of(7), R.hz(67)) * k * (1 + .002 * smooth_noise(n_of(7), .4, r)), 140) * a for k, a in ((1, 1), (2.003, .7), (3.011, .4))) * np.clip(.5 + .5 * smooth_noise(n_of(7), .25, r, 2), 0, 1) ** 1.6, 1.2, 2))),
    'gonfiabile_riempie': ('effetti', 1, -26, 0, lambda r: M(3.4, [(lp(scroscio(r, 3.2, 500, 5200, .3, .9), 4000), 0), (attrito(r, 2.6, 160, 300, 7, 4) * .25, .5)])),
}
NOTE = {'gomma_vetro': 84, 'carillon_nota': 84, 'anello_pompa': 60, 'cavo_canta': 67}


def ninna_che_arriva():
    """«Ti sei addormentato» (regista): quattro volte la ninna nanna, prima dietro un muro, alla fine accanto all'orecchio destro.
    Mai forte: chi è nell'altra stanza deve credere di averla immaginata."""
    from lib_audio import db, pan
    y = np.zeros((n_of(28.0), 2))
    linee = ([64, 62, 59, 62], [59, 62, 64, 62], [64, 62, 59, 57], [59, 62, 64, 62])
    for k, linea in enumerate(linee):
        r = np.random.default_rng(980 + k)
        tempi = [0, 1.338, 2.007, 3.345, 4.68]
        x = R.in_testa(r, [(tempi[i], tempi[i + 1] - tempi[i], R.hz(m), 'u') for i, m in enumerate(linea)], .7)
        tubi, stanza, ore = [q / (np.sqrt((q ** 2).mean()) + 1e-9) for q in R.tre_piani(r, x, tempi[:4])]
        muro = lp(lp(tubi, 260, 2), 420, 2)
        pesi = [(1, 0, 0), (.35, .5, 0), (0, .8, .25), (0, .3, 1)][k]
        z = (muro * pesi[0] + stanza * pesi[1] + ore * pesi[2]) * db((-13, -9, -8, -2)[k])
        mix_into(y, pan(f32(z), (-.5, -.1, .35, .8)[k]), n_of(.4 + k * 6.69))
    salva('regia', 'ninna_nanna_lontana', fade(f32(y), .3, 1.5), loudness=-27, picco=-6, qualita=6, nota='la ninna nanna che arriva: dietro un muro, nella stanza, accanto all\'orecchio')


def show_tre_voci():
    from genera_musica import sigla_tre_voci
    for nome, x, l in zip(('carillon', 'organetto', 'banda'), sigla_tre_voci(), (-20, -21, -20)):
        salva('show', f'sigla_voce_{nome}', x, loudness=l, picco=-2, qualita=6, nota='la sigla dello show, una voce per cassa, senza l\'ultimo do')


def conta_di_lei():
    """Le dieci note contate: una «mm» per numero, lenta, cortese; l'ultima resta su."""
    r = np.random.default_rng(777)
    note = [59, 59, 62, 59, 55, 59, 62, 64, 62, 61]
    for k, m in enumerate(note):
        salva('lei', f'lei_conta_{k + 1:02d}', R.in_testa(r, [(0, .5 if k < 9 else 1.4, R.hz(m), 'u')], .35), loudness=-24, corto=True, qualita=6,
              nota='nascondino: le dieci note con cui conta')


def ninna():
    from genera_canto_sigla import vicina
    for k, linea in enumerate(([64, 62, 59, 62, 64, 62], [59, 62, 64, 62, 59, 57], [64, 64, 62, 59, 57, 59])):
        r = np.random.default_rng(900 + k)
        # la nave è una culla: 89,7 battiti (quattro battute = un rollio), lunga e breve
        tempi = [0, 1.338, 2.007, 3.345, 4.014, 5.352, 6.69]
        note = [(tempi[i], tempi[i + 1] - tempi[i], R.hz(m), 'u') for i, m in enumerate(linea)]
        x = R.in_testa(r, note, .8)
        for nome, y, l in zip(('lontana', 'vicina', 'orecchio'), R.tre_piani(r, x, tempi[:6]), (-34, -27, -32)):
            salva('lei', f'lei_ninna_{nome}_{k + 1:02d}', y, loudness=l, picco=-4, qualita=6, nota='la ninna nanna, a bocca chiusa')
    salva('interfaccia', 'canto_chiuso', mono(reverb(R.in_testa(np.random.default_rng(951), [(i * .95, .95, R.hz(m), 'u') for i, m in enumerate([64, 62, 59, 62, 64, 62, 59, 57, 59, 62])], 1.2), ir_piccola(), wet=.2, dry=1)), loudness=-34, picco=-6, qualita=5)


def visita():
    """La «Visita» (infermeria_pozze, presa delle pozze): 6,3 s in una traccia sola, coi tempi della scena."""
    r = np.random.default_rng(960)
    f = R.firma(r, -24, .34)
    e = np.zeros(n_of(6.3))
    for x, t, g in ((R.mano_bagnata(r), 0, 1.0), (COSE['acqua_copre'][4](r), .15, .9), (R.fiato(r, False, 1.6, 0), 2.0, .12), (R.in_testa(r, [(0, .5, R.hz(59), 'u'), (.5, .9, R.hz(62), 'u')], .3), 2.7, .16),
                    (COSE['stoffa_flop'][4](r), 3.9, .15), (COSE['cerotto_strappa'][4](r), 4.6, .2), (lp(R.corpo_pavimento(r, 'moquette'), 400), 5.4, .4)):
        mix_into(e, x / (np.abs(x).max() + 1e-9), n_of(t), g)
    salva('lei', 'lei_visita', e, loudness=-17, picco=-1.5, qualita=6, nota='ti rimette a posto: la presa, l\'acqua, il cerotto')


def rapide():
    """Le rapide dei gonfiabili (docs/visione/reparti/rapide.md, 7, 8 e 10): il nastro degli uccelli, il sole, il cratere, l'onda."""
    # il nastro: pappagalli fatti come voci (corde vocali e due gole), perché a 0,62 di velocità diventino uomini che si lamentano
    r = np.random.default_rng(1210)
    L, X = 12.0, .8
    y = np.zeros(n_of(L + X))
    for t, d, f0, su, g in ((.7, .55, 520, .8, .8), (1.45, .4, 600, 1.2, .6), (3.6, .9, 470, .62, 1), (5.9, .35, 640, 1.3, .5), (6.35, .35, 610, 1.25, .55),
                            (6.8, .7, 560, .7, .8), (9.1, 1.0, 430, .7, .9), (10.6, .45, 540, 1.15, .5)):
        n = n_of(d)
        u = np.linspace(0, 1, n)
        f = f0 * su ** u * (1 + .05 * np.sin(np.pi * u)) * (1 + .03 * smooth_noise(n, 28, r))
        ph = 2 * np.pi * np.cumsum(f) / SR
        gola = sum(np.sin(k * ph) / k for k in range(1, 12)) * (1 + .35 * np.sin(ph * .5)) + white(n, r) * .25
        v = sum(tv_biquad(f32(gola), 'bandpass', c * (1 + .25 * np.sin(np.pi * u)), q) * a for c, q, a in ((980, 4, 1), (1900, 6, .7), (3600, 6, .3)))
        mix_into(y, f32(v * np.sin(np.pi * u ** .7) ** .8), n_of(t), g * .5)
    for t in (2.3, 2.55, 2.8, 4.9, 5.05, 8.0, 8.22, 8.44, 8.66, 11.2):      # (gli uccellini: due fischi e un trillo)
        n = n_of(.13)
        u = np.linspace(0, 1, n)
        mix_into(y, f32(np.sin(2 * np.pi * np.cumsum(2700 + 900 * np.sin(np.pi * u) + r.normal(0, 60)) / SR) * np.sin(np.pi * u) ** 2), n_of(t), .09)
    y = y + bp(pink(len(y), r), 700, 6000, 1) * .02
    y = bp(np.tanh(y * 1.6), 260, 4200, 2)                               # la cassetta, l'altoparlante
    salva('fiume', 'nastro_uccelli_loop', make_loop(varispeed(np.concatenate([y, y[:n_of(.3)]]), 1 + .006 * np.sin(2 * np.pi * 9 / L * t_axis(len(y))))[:len(y)], L, X),
          loudness=-26, picco=-4, qualita=5, nota='rapide: la cassetta degli uccelli, che rallenta col sole')
    for k in range(3):       # uno scatto del sole: un dente di catena, e il ferro che lo tiene
        r = np.random.default_rng(1220 + k)
        salva('fiume', f'sole_scatto_{k + 1:02d}', fade(M(1.1, [(colpo(r, FERRO, [.09, .06, .04, .03, .02], rumore=.4), 0), (colpo(r, [96, 171, 402], [.4, .3, .15]) * .9, .012),
              (colpo(r, FERRO, .03) * .3, .16 + r.uniform(0, .03))]), 0, .1), loudness=-20, corto=True, picco=-2, qualita=5, nota='rapide: il sole scende di uno scatto')
    # il sole cade: mezzo secondo di catena che corre, poi il telaio di ferro e le quaranta lampadine. A 1,4 s è finito: tocca al nero
    r = np.random.default_rng(1230)
    corsa, t = [], 0.0
    while t < .5:
        corsa.append((colpo(r, [f * r.uniform(.95, 1.05) for f in FERRO], .035, rumore=.5) * (.35 + t), t))
        t += .055 - .075 * t
    pezzi = corsa + [(colpo(r, [61, 118, 233, 512], [.5, .4, .2, .1], rumore=.3) * 2.2, .5), (colpo(r, FERRO, [.35, .3, .2, .12, .08], rumore=.5) * 1.1, .505),
                     (colpo(r, [88, 260, 690], [.3, .2, .1]) * .9, .74)]
    pezzi += [(colpo(r, [f * r.uniform(.8, 1.3) for f in VETRO], [.05, .03, .02, .02], scatto=.0006) * r.uniform(.06, .3), .52 + r.exponential(.16)) for _ in range(40)]
    x = M(1.6, pezzi)[:n_of(1.4)]
    salva('fiume', 'sole_cade', fade(x, 0, .25), loudness=-15, picco=-1.5, qualita=6, nota='rapide: la catena corre, il sole cade nella bocca (1,4 s)')
    # il cratere: la seta che si gonfia, il soffio del fuoco finto, la roccia di cartapesta che trema
    r = np.random.default_rng(1240)
    n = n_of(5.0)
    e = env_points([(0, 0), (.25, 1), (1.4, .6), (3.2, .22), (5.0, 0)], n)
    soffio = tv_biquad(brown(n, r), 'lowpass', 180 + 700 * e, .8) * e
    seta = bp(pink(n, r), 500, 2600, 1) * e * (.4 + .6 * np.clip(smooth_noise(n, 11, r), 0, 1)) * .22
    trema = M(5.0, [(colpo(r, LEGNO, [.05, .04, .03, .02]) * r.uniform(.05, .25) * (1 - t / 4.5), t) for t in np.sort(r.uniform(.1, 4, 26))])
    salva('fiume', 'cratere_apre', fade(f32(soffio / np.abs(soffio).max() + seta / np.abs(seta).max() * .3 + trema * .5), .005, .5), loudness=-19, picco=-2, qualita=5, nota='rapide: il cratere si accende')
    # l'onda nella gola: 4,2 s che crescono (il giocatore ne ha 1,4 di strada), il fronte che arriva, l'acqua che riempie. Dentro, due note di lei
    r = np.random.default_rng(1250)
    n = n_of(9.0)
    e = env_points([(0, .02), (1.5, .10), (3.2, .38), (4.2, 1), (4.7, .75), (6.5, .3), (9, 0)], n)
    rombo = tv_biquad(brown(n, r), 'lowpass', 90 + 1500 * e ** 1.5, .7) * e
    cresta = bp(pink(n, r), 900, 7000, 1) * env_points([(0, 0), (2.6, .03), (4.2, 1), (5.4, .4), (9, 0)], n)
    lei = R.in_testa(r, [(0, 1.5, R.hz(43), 'u'), (1.5, 2.6, R.hz(47), 'u')], .8)
    x = np.zeros(n)
    mix_into(x, rombo / np.abs(rombo).max(), 0)
    mix_into(x, cresta / np.abs(cresta).max(), 0, .35)
    mix_into(x, lei / np.abs(lei).max(), n_of(.3), .16)
    for t in np.sort(r.uniform(3.9, 8, 60)):
        mix_into(x, bollicina(r, r.uniform(260, 1400), r.uniform(.01, .04)), n_of(t), .05)
    salva('fiume', 'onda_gola', fade(f32(x), .05, .8), loudness=-16, picco=-1.5, qualita=6, nota='rapide: l\'onda che riempie la gola; il fronte arriva a 4,2 s')
    # i tamburi che si accendono da soli nel nero: la stessa cassetta, otto battute
    r = np.random.default_rng(1260)
    B = 60 / 89.7
    y = np.zeros(n_of(16 * B + .5))
    for b in range(16):
        for q, f, g in ((0, 82, 1), (.5, 124, .35), (.75, 124, .5)) if b % 2 == 0 else ((0, 98, .7), (.5, 82, .55)):
            mix_into(y, colpo(r, [f, f * 1.59, f * 2.3], [.22, .12, .07], rumore=.2), n_of((b + q) * B), g * r.uniform(.85, 1))
    y[:n_of(.5)] += y[n_of(16 * B):n_of(16 * B) + n_of(.5)]
    salva('fiume', 'tamburi_nastro_loop', bp(np.tanh(y[:n_of(16 * B)] * 1.4), 120, 3200, 1), loudness=-24, picco=-3, qualita=5, nota='rapide: i tamburi della cassetta, nel nero')
    for k in range(4):       # le scaglie di cielo sotto gli stivali: tela dipinta, secca
        r = np.random.default_rng(1270 + k)
        salva('fiume', f'scaglia_tela_{k + 1:02d}', fade(M(.4, [(crepitio(r, .16, 90, 25, [1100, 2300, 3700], .004, False), 0), (fruscio(r, .22, 500, 3800, 1, 80) * .5, .02)]), 0, .03),
              loudness=-28, corto=True, picco=-4, qualita=5, nota='rapide: un pezzo di cielo che scrocchia')
    r = np.random.default_rng(1280)
    salva('bambini', 'bimbo_fiato_corto', varispeed(M(1.3, [(R.fiato(r, True, .34, .5), 0), (R.fiato(r, False, .4, .6) * .7, .42), (R.fiato(r, True, .3, .5) * .8, .9)]), 1.35),
          loudness=-30, picco=-6, qualita=5, nota='rapide: il fiato corto di un bambino, al secondo lampo')


def stazione():
    """La stazione del sottomarino: la grata scossa, il pollice che ti cancella dal vetro, la lanterna che muore 1,3 s dopo."""
    r = np.random.default_rng(1300)
    # una passata sola, bagnata: spinge, stride appena dove il dito si asciuga, si ferma. La pelle è larga: grave
    n = n_of(1.1)
    u = np.linspace(0, 1, n)
    spinta = np.sin(np.pi * u ** .8) ** .7
    pelle = attrito(r, 1.1, 300, 210, 9, 5, corpo=[190, 430, 820])
    acqua = tv_biquad(pink(n, r), 'bandpass', 900 + 1500 * spinta, 1.1) * spinta
    stride = attrito(r, 1.1, 640, 520, 20, 9, corpo=[620, 1240, 2300]) * np.clip(np.sin(np.pi * np.clip((u - .55) / .35, 0, 1)), 0, 1)
    q = lambda x: x[:n] / (np.abs(x[:n]).max() + 1e-9)
    salva('lei', 'lei_pollice_vetro', fade(f32((q(pelle) * .8 + q(stride) * .35) * spinta + q(acqua) * .4), .02, .06), loudness=-24, picco=-4, qualita=6,
          nota='stazione: il pollice che ti cancella dal vetro (1,1 s)')
    # il gas che manca: la fiamma sbatte tre volte, un soffio, il vetro che si raffredda
    r = np.random.default_rng(1310)
    n = n_of(1.0)
    fiamma = lp(brown(n, r), 420, 2) * env_points([(0, .5), (.1, 1), (.17, .3), (.27, .9), (.36, .2), (.44, .7), (.6, 0), (1, 0)], n)
    salva('effetti', 'lanterna_muore', fade(M(1.3, [(f32(fiamma / np.abs(fiamma).max() * .8), 0), (lp(R.fiato(r, False, .5, 0), 1500) * .5, .42),
          (colpo(r, VETRO, .05) * .12, .78), (colpo(r, VETRO, .04) * .07, 1.02)]), .005, .08), loudness=-27, picco=-5, qualita=5, nota='stazione: la lanterna si spegne')
    for k in range(2):       # la grata scossa da due mani: mezzo secondo di ferro nei cardini
        r = np.random.default_rng(1320 + k)
        t, pezzi = 0.0, []
        for i in range(5):
            pezzi += [(colpo(r, [142, 318, 705, 1490], [.09, .07, .04, .02], rumore=.35) * (1 if i % 2 else .7), t), (colpo(r, FERRO, .025) * .35, t + .018)]
            t += r.uniform(.085, .115)
        salva('effetti', f'grata_scossa_{k + 1:02d}', fade(M(.75, pezzi), .001, .12), loudness=-17, corto=True, picco=-1.5, qualita=5, nota='stazione: lei scuote la grata')


def ricordo():
    """«L'acqua ricorda» (piscina, una volta sola): la festa di allora sentita da sotto il pelo, e una risata che non c'è più sotto."""
    from genera_lei import gola, tratto
    from genera_musica import basso, cassa, maracas, organo
    r = np.random.default_rng(1400)
    B = 60 / 96
    L = 16 * B                                      # quattro battute: dieci secondi
    n = n_of(L + 1.5)
    musica, gente = np.zeros(n), np.zeros(n)
    # l'organetto gira attorno al quinto grado e non torna mai a casa: niente do in fondo
    for t, d, m in ((0, 1, 67), (1, .5, 71), (1.5, .5, 74), (2, 1.5, 76), (4, 1, 74), (5, .5, 71), (5.5, .5, 69), (6, 1.5, 71),
                    (8, 1, 69), (9, .5, 71), (9.5, .5, 74), (10, 1.5, 77), (12, 1, 76), (13, .5, 74), (13.5, .5, 71), (14, 1.6, 74)):
        mix_into(musica, organo(r, R.hz(m), d * B * .92, .5), n_of(t * B))
    for b in range(16):
        mix_into(musica, basso(r, R.hz((43, 50)[b % 2] + (0, 0, 2, 0)[b // 4]), B * .8, .9), n_of(b * B))
        if b % 2 == 0:
            mix_into(musica, cassa(r, .8), n_of(b * B))
        mix_into(musica, maracas(r, .3), n_of((b + .5) * B))

    def grido(f0, forma, d, h):
        """Un bambino che chiama da lontano: vocali e basta, nessuna parola."""
        k = n_of(d)
        g = gola(r, d, env_points([(0, f0 * .9), (d * .3, f0 * 1.12), (d, f0 * forma)], k), jitter=.015, shimmer=.06, sotto=0, aspira=.12)[:k]
        v = tratto(r, g, [(820 * h, 4, 1), (1500 * h, 5, .7), (3400, 6, .2)], moto=.08, velocita=4)[:k]
        return f32(v / (np.abs(v).max() + 1e-9) * np.sin(np.pi * np.linspace(0, 1, k) ** .6))
    for t in np.sort(r.uniform(0, L, 30)):
        mix_into(gente, grido(r.uniform(330, 560), r.uniform(.7, 1.15), r.uniform(.14, .55), r.uniform(.8, 1.25)), n_of(t), r.uniform(.12, .5))
    for t in (.9, 4.2, 6.9):                        # (tre che ridono insieme)
        for _ in range(3):
            q, f0 = r.uniform(.12, .16), r.uniform(380, 520)
            for i in range(r.integers(4, 7)):
                mix_into(gente, grido(f0 * (1.15 - .05 * i), .85, .1, 1), n_of(t + i * q + r.uniform(0, .03)), .35)
    tuffi = np.zeros(n)
    for t, g in ((2.6, 1), (5.6, .7), (8.3, .9)):   # da sotto un tuffo è un tonfo e poi le bolle che salgono
        mix_into(tuffi, colpo(r, [58, 92, 147], [.22, .15, .1], rumore=.3), n_of(t), g)
        mix_into(tuffi, bolle(r, 1.1, 40, 240, 900), n_of(t + .05), g * .5)
    un = lambda x: x / (np.sqrt((x ** 2).mean()) + 1e-9)
    # l'acqua si mangia gli acuti, e di più quando il pelo si muove
    sopra = un(musica) * .8 + un(gente)
    moto = smooth_noise(n, 1.3, r)
    sotto = tv_biquad(tv_biquad(f32(sopra), 'lowpass', 620 * 2 ** (.45 * moto), 1.0), 'lowpass', 900 * 2 ** (.3 * moto), .7)
    x = un(sotto) + un(lp(sopra, 1900, 1)) * .10 + un(tuffi) * .55
    giro = f32(x[:n_of(L)].copy())
    giro[:n - n_of(L)] += x[n_of(L):]               # (le code rientrano dall'inizio: la musica resta a tempo)
    salva('bambini', 'ricordo_festa_loop', giro, loudness=-23, picco=-4, qualita=5, nota='piscina, «l\'acqua ricorda»: la festa da sotto il pelo (10 s)')
    # la risata: una sola gola, asciutta, senza acqua né stanza
    r = np.random.default_rng(1410)
    y, t = np.zeros(n_of(1.7)), .02
    for i in range(5):
        d = .10 if i < 4 else .19
        k = n_of(d + .05)
        f = 415 * (1.04, 1.17, 1.10, 1.0, .88)[i]
        g = gola(r, d + .05, env_points([(0, f * 1.1), (d * .35, f), (d + .05, f * .84)], k), jitter=.025, shimmer=.1, sotto=0, aspira=.35)[:k]
        v = tratto(r, g, [(700, 4, 1), (1650, 5, .6), (3500, 6, .25)], moto=.05, velocita=3)[:k]
        mix_into(y, bp(white(n_of(.05), r), 1100, 5200, 1) * env_ad(n_of(.05), .012, .04), n_of(t), .16)
        mix_into(y, f32(v / np.abs(v).max() * env_points([(0, 0), (.014, 1), (d * .5, .75), (d + .05, 0)], k)), n_of(t + .02), (.75, 1, .9, .7, .55)[i])
        t += .152 + .012 * i
    mix_into(y, R.fiato(r, True, .4, 0), n_of(t + .1), .12)
    salva('bambini', 'ricordo_risata', y, loudness=-24, corto=True, picco=-4, qualita=6, nota='piscina, «l\'acqua ricorda»: una risata alle spalle, fuori dall\'acqua')


def ombra_rubata():
    """Il teatro d'ombre: il telo bagnato che si tende da dietro, la mano che porta via l'ombra, l'ombra che ricade."""
    un = lambda x: x / (np.abs(x).max() + 1e-9)
    r = np.random.default_rng(1500)
    n = n_of(2.2)
    u = np.linspace(0, 1, n)
    tira = u ** 1.6 * np.clip((1 - u) / .12, 0, 1)                    # (cresce, e si ferma: resta teso)
    fibre = attrito(r, 2.2, 75, 165, 7, 3.0, corpo=[110, 260, 540])[:n]
    peso = tv_biquad(brown(n, r), 'bandpass', 90 + 170 * u, 1.4)
    acqua = tv_biquad(pink(n, r), 'bandpass', 500 + 900 * u, 1.0) * (.5 + .5 * np.clip(smooth_noise(n, 5, r), 0, 1))
    x = f32(un(fibre) * .8 * tira + un(peso) * .6 * np.sin(np.pi * u) ** .6 + un(acqua) * .28 * tira)
    y = np.zeros(n_of(2.5))
    mix_into(y, x, 0)
    for t in (1.35, 1.8, 1.96, 2.2):                                  # (strizzata, gocciola)
        mix_into(y, bollicina(r, r.uniform(500, 1100), .02), n_of(t), .10)
    salva('lei', 'lei_tela_tende', fade(y, .15, .1), loudness=-28, picco=-5, qualita=6, nota='teatro d\'ombre: il telo bagnato che si tende (2,2 s)')
    r = np.random.default_rng(1510)
    n = n_of(1.25)
    corre = env_points([(0, 0), (.16, .12), (.24, 1), (.7, .75), (1.05, .5), (1.25, 0)], n)
    vento = tv_biquad(pink(n, r), 'bandpass', env_points([(0, 300), (.24, 1700), (1.25, 260)], n), 1.2) * corre
    trascina = attrito(r, 1.25, 260, 95, 8, 8, corpo=[130, 310, 640])[:n] * corre
    x = M(1.3, [(f32(un(vento) * .8 + un(trascina) * .7), 0), (un(R.mano_bagnata(r)) * .8, .02),
                (colpo(r, [54, 101, 163], [.3, .2, .1], rumore=.2) * 1.3, .2), (un(COSE['stoffa_flop'][4](r)) * .7, .85)])
    salva('lei', 'lei_ombra_strappa', fade(x[:n_of(1.28)], .002, .12), loudness=-15, picco=-1.5, qualita=6, nota='teatro d\'ombre: la mano si chiude e porta via l\'ombra (1,3 s)')
    r = np.random.default_rng(1520)
    n = n_of(.5)
    aria = lp(pink(n, r), 700, 2) * np.linspace(0, 1, n) ** 2
    x = M(1.3, [(un(aria) * .25, 0), (lp(brown(n_of(.35), r), 210, 2) * env_ad(n_of(.35), .02, .22) * 1.0, .48), (un(fruscio(r, .5, 300, 1800, 1, 20)) * .22, .5),
                (colpo(r, [73, 121], [.10, .07], rumore=0, scatto=.012) * .35, .49)])
    salva('effetti', 'ombra_ricade', fade(x, .02, .15), loudness=-27, picco=-5, qualita=6, nota='teatro d\'ombre: l\'ombra che ti ricade addosso, senza peso (il tocco a 0,5 s)')


def menu_gocce():
    """Il titolo: premere una voce (una goccia grossa che entra, subito) e fermarsi su Esci (una goccia giù per lo scarico)."""
    r = np.random.default_rng(1600)
    x = M(.75, [(bollicina(r, 330, .055, rise=.9), 0), (bp(white(n_of(.03), r), 700, 4200, 1) * env_ad(n_of(.03), .001, .02) * .5, 0),
                (colpo(r, [98, 196], [.09, .05], rumore=.1) * .5, .001), (bollicina(r, 720, .022), .11) , (bollicina(r, 980, .014) * .5, .19)])
    salva('interfaccia', 'ui_goccia_premi', fade(mono(reverb(x, ir_piccola(), wet=.12)), .0005, .15), loudness=-24, corto=True, picco=-3, qualita=6, nota='titolo: premere una voce')
    r = np.random.default_rng(1610)
    x = M(1.2, [(bollicina(r, 250, .07, rise=-.5), 0), (bp(white(n_of(.02), r), 400, 2000, 1) * env_ad(n_of(.02), .001, .015) * .3, 0),
                (bollicina(r, 190, .05, rise=-.4) * .4, .23), (bollicina(r, 160, .05, rise=-.3) * .18, .42)])
    salva('interfaccia', 'ui_goccia_esci', fade(lp(mono(reverb(x, ir_piccola(), wet=.35)), 1600, 1), .0005, .2), loudness=-28, corto=True, picco=-5, qualita=6, nota='titolo: fermarsi su Esci')


def affondo():
    """Il nero in cui entra la sala (AffondoNero, squadra menu): il gioco è fermo, quindi un file solo già montato. L'acqua si chiude
    sopra la testa, le bolle salgono, il cuore rallenta. Deve sentirsi anche da un portatile: il cuore ha una seconda voce sopra i 150 Hz."""
    from comune import AUDIO
    from lib_audio import read_audio
    un = lambda x: x / (np.abs(x).max() + 1e-9)
    leggi = lambda f: mono(read_audio(f'{AUDIO}/giocatore/{f}.ogg', 1)).astype(float)
    r = np.random.default_rng(1700)
    n = n_of(20.0)
    t = t_axis(n)
    y = np.zeros(n)
    # il tuffo: subito e chiaro, poi gli acuti se ne vanno in mezzo secondo
    tuffo = np.pad(un(trim_silence(f32(leggi('tuffo')), -40, 0)), (0, n_of(1.0)))
    k = np.clip(np.arange(len(tuffo)) / n_of(.5), 0, 1)
    mix_into(y, tuffo * (1 - k) + un(lp(f32(tuffo), 420, 2)) * k * .8, 0, .95)
    mix_into(y, colpo(r, [52, 97, 160], [.5, .35, .2], rumore=.2), n_of(.05), .6)
    # le bolle: fitte appena sotto, poi sempre più rade e più alte sopra la testa
    a = .3
    while a < 11:
        mix_into(y, bollicina(r, r.uniform(230, 520) * (1 + a / 14), r.uniform(.018, .05), rise=.7), n_of(a), .30 * np.exp(-a / 5) * r.uniform(.4, 1))
        a += r.exponential(.045 + a * .045)
    # la massa d'acqua addosso
    massa = tv_biquad(brown(n, r), 'lowpass', 150 + 130 * np.exp(-t / 2.5), .8)
    y += un(massa) * .20 * np.clip(t / 1.2, 0, 1) * (.85 + .15 * np.sin(2 * np.pi * t / 10.7))
    # il cuore, che rallenta e si allontana
    a, passo, i = 1.25, .95, 0
    while a < 18.5:
        b = un(leggi(f'cuore_battito_{i % 5 + 1:02d}'))
        sopra = un(bp(np.tanh(b * 5), 170, 520, 1))
        mix_into(y, b * .55 + sopra * .28, n_of(a), max(.5, 1 - i * .04))
        a += passo
        passo = min(passo * 1.04, 1.6)
        i += 1
    salva('interfaccia', 'affondo_nero', fade(f32(y), .001, 2.5), loudness=-22, picco=-3, qualita=5, nota='il nero in cui entra la sala: l\'acqua che si chiude, le bolle, il cuore che rallenta (20 s, già montato)')


def rapide_acqua():
    """Rapide, seconda parte: l'acqua che corre in venti metri di bambù (da mandare in giro con Audio.viaggia) e il gommone sullo scoglio."""
    canna = lambda r, k=1.0: [f * k * r.uniform(.97, 1.03) for f in (196, 588, 985, 1370)]      # (canna chiusa da un lato: armonici dispari)
    for k in range(2):
        r = np.random.default_rng(1800 + k)
        n = n_of(4.6)
        e = env_points([(0, 0), (.25, .7), (1.2, 1), (3.4, .8), (4.6, 0)], n)
        acqua = resonator_bank(f32(bp(pink(n, r), 150, 3000, 1) * (.35 + .65 * np.clip(smooth_noise(n, 7, r), 0, 1))), canna(r), [.03, .02, .014, .01], [1, .7, .4, .25])
        x = np.zeros(n_of(5.0))
        mix_into(x, acqua / np.abs(acqua).max() * e, 0, .5)
        t = .1
        while t < 4.3:                               # i glu glu: l'aria che risale contro l'acqua, a gruppi
            for i in range(r.integers(2, 6)):
                b = resonator_bank(bollicina(r, r.uniform(210, 420), .035, rise=1.1), canna(r), [.025, .015, .01, .006], [1, .5, .25, .1])
                mix_into(x, b / (np.abs(b).max() + 1e-9), n_of(t + i * r.uniform(.07, .11)), r.uniform(.25, .6) * np.interp(t, [0, 1, 3.4, 4.4], [.4, 1, .8, .2]))
            t += r.uniform(.35, .75)
        for t in (.75, 1.9, 2.8, 3.7):               # i nodi della canna che ticchettano quando passa
            mix_into(x, colpo(r, [870, 1640, 2500], [.02, .014, .008], rumore=.1), n_of(t + r.uniform(-.15, .15)), .16)
        salva('fiume', f'gorgoglio_bambu_{k + 1:02d}', fade(f32(x), .02, .4), loudness=-24, picco=-3, qualita=5, nota='rapide: l\'acqua che corre in una canna di bambù')
    for k in range(3):
        r = np.random.default_rng(1810 + k)
        f = r.uniform(.94, 1.06)
        x = M(1.2, [(colpo(r, [74 * f, 133 * f, 221 * f], [.16, .10, .06], rumore=.1, scatto=.008), 0), (attrito(r, .38, 330 * f, 240 * f, 12, 9, corpo=[240, 520, 900]) * .35, .05),
                    (bp(white(n_of(.3), r), 900, 4200, 1) * env_ad(n_of(.3), .02, .2) * .10, .04), (bolle(r, .7, 14, 350, 1100) * .22, .12)])
        salva('fiume', f'gommone_roccia_{k + 1:02d}', fade(x, .001, .12), loudness=-21, corto=True, picco=-2, qualita=5, nota='rapide: la gomma tesa che tocca lo scoglio')


def torre():
    """La torre: il colpo sullo scafo con cui lei conta fino a dieci, e lei che sale nello scarico a spinte (una ogni 0,78 s)."""
    for k in range(3):
        r = np.random.default_rng(1900 + k)
        f = r.uniform(.97, 1.03)
        x = M(2.6, [(colpo(r, [46 * f, 71 * f, 113 * f, 187 * f], [.7, .5, .32, .2], rumore=.15, scatto=.003) * 1.0, 0),
                    (colpo(r, [312 * f, 505 * f, 890 * f, 1460 * f], [.5, .34, .2, .1], rumore=.3) * .32, .001),
                    (colpo(r, [98 * f, 204 * f], [.5, .3], rumore=0, scatto=.01) * .25, .19)])      # (il giro lungo della lamiera)
        salva('torre', f'conta_scafo_{k + 1:02d}', fade(x, .0008, .5), loudness=-16, corto=True, picco=-1.5, qualita=5, nota='la conta della torre: un colpo sullo scafo')
    for k in range(4):
        r = np.random.default_rng(1910 + k)
        f = r.uniform(.95, 1.05)
        spinta = f32(tv_biquad(pink(n_of(.5), r), 'bandpass', env_points([(0, 260), (.12, 620), (.5, 210)], n_of(.5)), 1.3) * env_points([(0, 0), (.09, 1), (.5, 0)], n_of(.5)))
        x = M(.74, [(spinta / np.abs(spinta).max() * .5, 0), (colpo(r, [88 * f, 171 * f, 259 * f], [.13, .09, .05], rumore=.1, scatto=.01), .08), (bolle(r, .4, 9, 260, 800) * .25, .2)])
        salva('lei', f'lei_sale_scarico_{k + 1:02d}', fade(x, .003, .12), loudness=-21, corto=True, picco=-2, qualita=5, nota='torre: lei che sale nello scarico, una spinta')


def conta_giusta():
    """Nel deposito, dopo lo show: l'ultima nota della conta è quella che le hai insegnato tu, intera."""
    r = np.random.default_rng(778)
    salva('lei', 'lei_conta_ultima', R.in_testa(r, [(0, 1.5, R.hz(60), 'u')], .5), loudness=-23, corto=True, qualita=6, nota='deposito: la decima nota, giusta: «arrivo»')


# fatti anche da un'altra squadra: nel gioco c'è il suo (i miei in scartati/doppioni)
DOPPIONI = set('''finale_giu finale_lanterna finale_piedini finale_tela gomma_cade gomma_striscia gomma_tocca gorgoglio_tubo lei_manata lei_nocca lei_nota_cala lei_sospiro lei_tre_note lei_visita manina pastello_rotola tre_colpi'''.split())

if __name__ == '__main__':
    solo = sys.argv[1:]
    for nome, (cartella, quanti, l, corto, f) in COSE.items():
        if nome in DOPPIONI or (solo and not any(nome.startswith(s) for s in solo)):
            continue
        for k in range(quanti):
            r = np.random.default_rng([zlib.crc32(nome.encode()), k])
            y = mono(np.asarray(f(r)))
            if not nome.endswith('_loop'):
                y = fade(trim_silence(f32(y), -58, .03), .001, .03)
            n = nome if quanti == 1 else f'{nome}_{k + 1:02d}'
            salva(cartella, n, y, loudness=l, corto=bool(corto), picco=-1.5, qualita=5)
    for f in (ninna_che_arriva, show_tre_voci, conta_di_lei, conta_giusta, rapide, stazione, ricordo, ombra_rubata, menu_gocce, affondo, rapide_acqua, torre, ninna, visita):
        if (not solo or f.__name__ in solo) and f is not visita:
            f()
    p = QUI + '/altezze.json'
    v = json.load(open(p, encoding='utf-8'))
    for nome, m in NOTE.items():
        v[f'{COSE[nome][0]}/{nome}'] = [[.02, None, m]]
    json.dump(dict(sorted(v.items())), open(p, 'w', encoding='utf-8'), indent=1)
