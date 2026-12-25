"""I suoni del Regista: «Ti rimette a posto» (reparto regista, build di stupore).
- ninna_nanna_01..03: nel nero, dopo che ti ha preso. La stessa gola del canto (voce() di genera_canto_sirena.py), a un
  palmo dall'orecchio: bocca quasi chiusa, asciutta, senza sala; ti culla, piano da un orecchio all'altro. È la fine della
  sigla di Jilly, giusta, lenta: ma l'ultima nota, il do che tutti aspettano, arriva mezzo tono sopra (motivo fisso 2 di
  DECISIONI.md).
- ninna_nanna_giusta_01: la stessa 01 con l'ultima nota giusta: si usa solo dopo lo show, quando gliel'hai insegnata tu.
- cerotto_strappo: la carta che si apre, la colla che lascia il guanto, due ditate piccole che lo premono.
- caduta_vuoto: chi cade nella torre: l'aria che sale per 1,1 s, poi l'acqua addosso e tutto sotto.
- passo_eco_grata: il passo in più della scala di servizio (colpo 6), sul grigliato, da sopra.
- bagnato_a_terra: qualcosa di bagnato che si appoggia piano (le orme dentro le tue).
Uso: /home/user/tools/blender-venv/bin/python assets_src/audio/genera_regia.py   poi catalogo.py e licenze.py
Uscita: godot/audio/regia/
"""
import numpy as np

from comune import salva
from genera_canto_sigla import TRASPORTO, hz
from genera_canto_sirena import nastro, sdoppia, voce
from genera_lei import _norm, bolla_grossa
from genera_musica import A5, B5, C6, D5, D6, E5, E6, F5, F6, G5
from lib_audio import (bp, env_ad, env_points, eq, f32, fade, hp, limiter, lp, mix_into, n_of, normalize_lufs, pan, pitch,
                       resonator_bank, smooth_noise, t_axis, trim_silence, white)

CART = 'regia'
FRASI = [
    # le due ultime battute: Fa Mi Re, Re Si Sol Si, Do
    [(D6, .5), (B5, .5), (G5, .5), (B5, .5), (C6, 2.6)],
    [(E5, 1.0), (G5, .5), (E6, .75), (D6, .5), (C6, 2.6)],
    [(F6, .75), (E6, .5), (D6, .5), (B5, .75), (C6, 2.6)],
]


def ninna(rng, frase, giusta=False, battito=1.05):
    note, t = [], 0.35
    for k, (m, d) in enumerate(frase):
        ultima = k == len(frase) - 1
        cents = float(rng.normal(-6, 7)) + (100.0 if ultima and not giusta else 0.0)
        note.append((t, d * battito, hz(m + TRASPORTO, cents), 'u' if ultima or k % 2 == 0 else 'o'))
        t += d * battito
    dur = t + 0.5
    x = _norm(voce(rng, note, dur, scivola=0.16))
    x = nastro(rng, x, quanto=0.0035, velocita=0.3)
    x = sdoppia(x, cent=7.0, quanto=0.22)
    # la bocca quasi chiusa: il petto e il naso, pochi acuti; e il fiato sulla guancia
    x = lp(x, 1500.0, 2)
    x = eq(x, [('peak', 230, 0.9, 4.0), ('peak', 950, 1.2, -3.0)])
    n = len(x)
    fiato = bp(white(n, rng), 700, 3800, 2) * (0.35 + 0.65 * np.clip(smooth_noise(n, 1.6, rng), 0, 1))
    inv = np.abs(lp(np.abs(x), 6.0))
    fiato = fiato * inv / (inv.max() + 1e-9) * 0.05
    # prima di cantare prende fiato
    k = n_of(0.34)
    presa = bp(white(k, rng), 900, 4200, 2) * env_points([(0, 0), (0.22, 1), (0.34, 0)], k) * 0.05
    x = np.array(x, dtype=np.float64) + fiato
    mix_into(x, presa, 0)
    # ti culla: da un orecchio all'altro e ritorno, in 4,2 s
    tt = t_axis(n)
    p = 0.55 * np.sin(2 * np.pi * tt / 4.2 + 0.6)
    g = (p + 1) * np.pi / 4
    st = np.stack([x * np.cos(g), x * np.sin(g)], axis=1) * 1.25
    return f32(fade(hp(st[:, 0], 70), 0.02, 0.35)), f32(fade(hp(st[:, 1], 70), 0.02, 0.35))


def strappo_cerotto(rng):
    out = np.zeros(n_of(1.35))
    # la cartina: due pieghe secche
    for t0, g in ((0.0, 0.5), (0.11, 0.8)):
        k = n_of(0.09)
        c = bp(white(k, rng), 2600, 9500, 2) * env_ad(k, 0.002, 0.05) * (0.4 + 0.6 * np.abs(smooth_noise(k, 420, rng)))
        mix_into(out, c * g * 0.45, n_of(t0))
    # la colla che si stacca: scatti sempre più fitti che salgono di tono
    dur = 0.34
    k = n_of(dur)
    scatti = np.zeros(k)
    t = 0.0
    while t < dur - 0.004:
        a = n_of(0.004)
        j = n_of(t)
        scatti[j:j + a] += white(a, rng)[:len(scatti[j:j + a])] * np.exp(-np.arange(a)[:len(scatti[j:j + a])] / (a * 0.22)) * rng.uniform(0.5, 1.0)
        t += 1.0 / (70 + 420 * (t / dur) ** 1.4) * rng.uniform(0.6, 1.5)
    su = np.linspace(0, 1, k)
    colla = bp(scatti, 700, 3200, 2) * (1 - su) + bp(scatti, 1500, 7800, 2) * su
    colla *= env_points([(0, 0.25), (dur * 0.8, 1.0), (dur, 0)], k)
    mix_into(out, colla * 1.1, n_of(0.24))
    # due ditate piccole, morbide, sulla stoffa del guanto
    for t0, g in ((0.86, 0.9), (1.06, 0.6)):
        k = n_of(0.12)
        tt = t_axis(k)
        d = lp(white(k, rng), 420, 2) * env_points([(0, 0), (0.012, 1), (0.12, 0)], k)
        d += np.sin(2 * np.pi * 118 * tt) * env_ad(k, 0.006, 0.07) * 0.5
        mix_into(out, d * g * 0.8, n_of(t0))
    return fade(out, 0, 0.05)


def caduta(rng):
    dur = 3.2
    n = n_of(dur)
    out = np.zeros(n)
    a = n_of(1.12)
    tt = np.linspace(0, 1, a)
    aria = bp(white(a, rng), 180, 900, 2) * (1 - tt) + bp(white(a, rng), 420, 2600, 2) * tt
    aria *= (tt ** 1.6) * (0.8 + 0.2 * smooth_noise(a, 13, rng))
    mix_into(out, aria * 0.9, 0)
    # l'acqua: lo schiaffo, il vuoto che si richiude, le bolle che salgono
    k = n_of(0.5)
    colpo = lp(white(k, rng), 1800, 2) * env_ad(k, 0.001, 0.16) * 1.3
    colpo += np.sin(2 * np.pi * np.cumsum(np.linspace(95, 38, k)) / 48000) * env_ad(k, 0.002, 0.4) * 1.1
    mix_into(out, colpo, n_of(1.10))
    k = n_of(2.0)
    sotto = lp(white(k, rng), 300, 4) * env_points([(0, 0), (0.08, 1), (0.7, 0.45), (2.0, 0)], k) * 1.4
    mix_into(out, sotto, n_of(1.16))
    t = 1.45
    while t < 2.7:
        mix_into(out, lp(bolla_grossa(rng, rng.uniform(150, 420)), 1100) * rng.uniform(0.15, 0.4), n_of(t))
        t += rng.uniform(0.06, 0.2)
    return fade(out, 0.02, 0.4)


def passo_grata(rng):
    n = n_of(0.9)
    e = np.zeros(n)
    k = n_of(0.02)
    e[:k] = white(k, rng) * env_ad(k, 0.0008, 0.012)
    f = np.array([173, 266, 391, 548, 760, 1130, 1712]) * rng.uniform(0.97, 1.03, 7)
    x = resonator_bank(e, f, np.array([0.5, 0.42, 0.33, 0.26, 0.18, 0.12, 0.08]), np.array([1, .8, .6, .45, .3, .2, .1]))
    piede = lp(white(n_of(0.06), rng), 480, 2) * env_ad(n_of(0.06), 0.002, 0.04)
    x = _norm(x) * 0.6
    mix_into(x, piede * 0.9, 0)
    return fade(lp(x, 2600), 0, 0.2)


def bagnato(rng):
    from genera_giocatore import strato_bagnato
    out = np.zeros(n_of(0.5))
    k = n_of(0.08)
    mix_into(out, lp(white(k, rng), 340, 2) * env_points([(0, 0), (0.014, 1), (0.08, 0)], k), 0)
    mix_into(out, lp(strato_bagnato(rng, forza=0.5, goccioline=False), 2200), n_of(0.012))
    return fade(trim_silence(out), 0, 0.05)


def radio_tre_note(rng):
    """La radio dello stanzino: un clic, il fruscio che cerca, tre note della sigla dentro un altoparlante da due soldi, clic."""
    dur = 3.6
    n = n_of(dur)
    tt = t_axis(n)
    fruscio = bp(white(n, rng), 500, 4200, 2) * (0.25 + 0.75 * np.clip(smooth_noise(n, 3.0, rng), 0, 1))
    mus = np.zeros(n)
    for t0, m, d in ((1.05, E5, 0.62), (1.70, G5, 0.62), (2.36, C6 + 0.55, 0.85)):
        k = n_of(d)
        t = t_axis(k)
        f = hz(m) * (1 + 0.006 * np.sin(2 * np.pi * 5.1 * t))
        x = np.sin(2 * np.pi * np.cumsum(f) / 48000)
        x = np.sign(x) * np.abs(x) ** 0.6 * env_points([(0, 0), (0.02, 1), (d * 0.7, 0.7), (d, 0)], k)
        mix_into(mus, x * 0.5, n_of(t0))
    x = fruscio * env_points([(0, 0.0), (0.06, 1.0), (0.9, 0.7), (1.1, 0.28), (3.2, 0.3), (3.35, 0), (dur, 0)], n) * 0.45 + mus
    x = bp(np.tanh(x * 2.2), 420, 3100, 2)
    for t0, g in ((0.0, 0.8), (3.34, 1.0)):
        k = n_of(0.03)
        mix_into(x, bp(white(k, rng), 900, 6000, 2) * env_ad(k, 0.0005, 0.010) * g, n_of(t0))
    return fade(x, 0, 0.05)


def anta(rng):
    """Un'anta di lamiera che si chiude piano e scatta."""
    out = np.zeros(n_of(1.5))
    k = n_of(0.75)
    t = t_axis(k)
    f = 310 + 90 * np.sin(2 * np.pi * 0.7 * t) + 40 * smooth_noise(k, 9, rng)
    cig = np.sin(2 * np.pi * np.cumsum(f) / 48000) * np.clip(smooth_noise(k, 26, rng), 0, 1) * env_points([(0, 0), (0.2, 0.6), (0.75, 0)], k)
    mix_into(out, bp(cig, 250, 2400, 2) * 0.22, 0)
    e = np.zeros(n_of(0.7))
    j = n_of(0.012)
    e[:j] = white(j, rng) * env_ad(j, 0.0004, 0.006)
    x = resonator_bank(e, np.array([188, 322, 515, 890, 1480, 2300]), np.array([.28, .22, .16, .1, .07, .04]), np.array([1, .8, .6, .5, .35, .2]))
    mix_into(out, _norm(x) * 0.8, n_of(0.74))
    return fade(out, 0, 0.1)


def pallone(rng):
    """Un pallone gonfiabile che rotola sulle piastrelle bagnate: la plastica che si appiccica e si stacca, l'aria dentro."""
    dur = 4.4
    n = n_of(dur)
    out = np.zeros(n)
    t = 0.0
    while t < 3.9:
        v = 1 - t / 4.3
        k = n_of(0.05)
        c = bp(white(k, rng), 500, 2600, 2) * env_ad(k, 0.002, 0.018) * rng.uniform(0.15, 0.4)
        c += np.sin(2 * np.pi * rng.uniform(120, 165) * t_axis(k)) * env_ad(k, 0.004, 0.035) * rng.uniform(0.2, 0.5)
        mix_into(out, c * (0.35 + 0.65 * v), n_of(t))
        t += rng.uniform(0.05, 0.10) / max(v, 0.12)
    aria = bp(white(n, rng), 130, 420, 2) * env_points([(0, 0), (0.4, 0.5), (3.9, 0.0), (dur, 0)], n)
    return fade(lp(out + aria * 0.4, 3000), 0, 0.2)


def altoparlante_respira(rng):
    """L'altoparlante del fiume: clic, quattro secondi di fiato di lei dentro un cono di carta, clic."""
    from genera_lei import respiro
    r = np.asarray(respiro(rng, 4.2, [(0.05, 1.5, 'insp', 0.7), (1.9, 2.1, 'esp', 1.0)], umido=0.6, rauco=0.2), dtype=np.float64)
    r = r / (np.abs(r).max() + 1e-9)
    n = n_of(5.2)
    x = np.zeros(n)
    mix_into(x, r[:n_of(4.2)], n_of(0.35))
    x += bp(white(n, rng), 700, 3600, 2) * 0.05 * env_points([(0, 0), (0.05, 1), (4.75, 1), (4.85, 0), (5.2, 0)], n)
    x = bp(np.tanh(x * 1.8), 380, 3300, 2)
    for t0, g in ((0.02, 0.7), (4.8, 0.9)):
        k = n_of(0.03)
        mix_into(x, bp(white(k, rng), 800, 5000, 2) * env_ad(k, 0.0005, 0.012) * g, n_of(t0))
    return fade(x, 0, 0.1)


def pappagallo(rng):
    """Il pappagallo di vetroresina: due note della sigla con una voce di plastica, gracchiate."""
    out = np.zeros(n_of(1.9))
    for t0, m, d in ((0.05, G5 - 12, 0.42), (0.62, E5 - 12, 0.75)):
        k = n_of(d)
        t = t_axis(k)
        f = hz(m) * (1 + 0.05 * np.exp(-t * 12) + 0.012 * smooth_noise(k, 30, rng))
        p = np.cumsum(f) / 48000.0
        x = (2 * (p % 1.0) - 1) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 47 * t)))
        mix_into(out, x * env_points([(0, 0), (0.015, 1), (d * 0.8, 0.7), (d, 0)], k), n_of(t0))
    return fade(bp(np.tanh(out * 1.6), 500, 3400, 2), 0, 0.05)


def carillon(rng):
    """La giostrina sopra il lettino: cinque note a molla, e si ferma prima dell'ultima."""
    out = np.zeros(n_of(5.2))
    t0 = 0.1
    for i, m in enumerate((D6, B5, G5, B5)):
        k = n_of(2.0)
        t = t_axis(k)
        f = hz(m + 0.12 * rng.normal())
        x = sum(np.sin(2 * np.pi * f * q * t) * np.exp(-t * z) * g for q, z, g in ((1, 2.6, 1), (2.76, 5, .35), (5.4, 11, .16)))
        mix_into(out, x * 0.4, n_of(t0))
        t0 += 0.46 + 0.10 * i
    k = n_of(0.05)
    mix_into(out, bp(white(k, rng), 1500, 7000, 2) * env_ad(k, 0.0005, 0.014) * 0.3, n_of(t0 + 0.1))
    return fade(out, 0, 0.3)


def bussata(rng, lunga):
    """Una nocca sul vetro spesso, dall'altra parte c'è acqua. Lunga: la mano resta appoggiata e scivola."""
    n = n_of(1.5 if lunga else 0.6)
    e = np.zeros(n)
    k = n_of(0.006)
    e[:k] = white(k, rng) * env_ad(k, 0.0005, 0.003)
    x = _norm(resonator_bank(e, np.array([96, 151, 232, 410, 705]) * rng.uniform(0.97, 1.03), np.array([.34, .26, .16, .07, .04]), np.array([1, .8, .5, .25, .12])))
    if lunga:
        k = n_of(1.1)
        t = t_axis(k)
        f = 210 + 60 * t + 18 * smooth_noise(k, 8, rng)
        str_ = np.sin(2 * np.pi * np.cumsum(f) / 48000) * np.clip(smooth_noise(k, 34, rng), 0, 1) * env_points([(0, 0), (0.2, .6), (0.9, .35), (1.1, 0)], k)
        mix_into(x, lp(str_, 900) * 0.30, n_of(0.12))
    return fade(lp(x, 1700), 0, 0.15)


def nastro_adesivo(rng):
    """Qualcuno, due file più in là, tira piano un nastro adesivo da pacchi. Si ferma, e lo strappa."""
    n = n_of(4.6)
    out = np.zeros(n)
    t = 0.0
    while t < 3.9:
        if 1.5 < t < 2.0:
            t = 2.0
        k = n_of(0.02)
        mix_into(out, bp(white(k, rng), 900, 4200, 2) * env_ad(k, 0.0008, 0.008) * rng.uniform(0.4, 1.0), n_of(t))
        t += rng.uniform(0.010, 0.022)
    k = n_of(0.12)
    mix_into(out, bp(white(k, rng), 1500, 8000, 2) * env_ad(k, 0.002, 0.05) * 1.6, n_of(4.15))
    return fade(out, 0.05, 0.1)


def scrivi_stereo(nome, sd, **kw):
    x = np.stack(sd, axis=1)
    salva(CART, nome, x, **kw)


def main():
    for i, f in enumerate(FRASI):
        rng = np.random.default_rng(7100 + i)
        scrivi_stereo('ninna_nanna_%02d' % (i + 1), ninna(rng, f), loudness=-25, qualita=5, fonte='sintesi',
                      nota='nel nero dopo la presa, a un palmo dall\'orecchio, l\'ultima nota mezzo tono sopra')
    scrivi_stereo('ninna_nanna_giusta_01', ninna(np.random.default_rng(7100), FRASI[0], True), loudness=-25, qualita=5,
                  fonte='sintesi', nota='dopo lo show: l\'ultima nota giusta')
    salva(CART, 'cerotto_strappo', strappo_cerotto(np.random.default_rng(7110)), loudness=-24, corto=True, qualita=5, fonte='sintesi', nota='il cerotto sul guanto')
    salva(CART, 'caduta_vuoto', caduta(np.random.default_rng(7120)), loudness=-20, qualita=5, fonte='sintesi', nota='chi cade nella torre')
    salva(CART, 'radio_tre_note', radio_tre_note(np.random.default_rng(7150)), loudness=-24, corto=True, qualita=4, fonte='sintesi', nota='la radio dello stanzino si accende da sola')
    for i, (nome, x, l, nota) in enumerate([
            ('altoparlante_respira', altoparlante_respira, -23, 'l\'altoparlante del fiume si apre e respira'),
            ('pappagallo_due_note', pappagallo, -23, 'il pappagallo di vetroresina'),
            ('carillon_quattro_note', carillon, -25, 'la giostrina dell\'infermeria: manca l\'ultima nota'),
            ('nastro_adesivo', nastro_adesivo, -26, 'due file più in là nel magazzino')]):
        salva(CART, nome, x(np.random.default_rng(7160 + i)), loudness=l, corto=True, qualita=4, fonte='sintesi', nota=nota)
    for i in range(3):
        salva(CART, 'bussata_corta_%02d' % (i + 1), bussata(np.random.default_rng(7170 + i), False), loudness=-20, corto=True, picco=-2, qualita=4, fonte='sintesi', nota='lei bussa sul vetro')
        salva(CART, 'bussata_lunga_%02d' % (i + 1), bussata(np.random.default_rng(7180 + i), True), loudness=-20, corto=True, qualita=4, fonte='sintesi', nota='lei bussa sul vetro e la mano scivola')
    salva(CART, 'anta_chiude', anta(np.random.default_rng(7151)), loudness=-22, corto=True, qualita=4, fonte='sintesi', nota='una grata o un\'anta che si chiude')
    salva(CART, 'pallone_rotola', pallone(np.random.default_rng(7152)), loudness=-25, corto=True, qualita=4, fonte='sintesi', nota='il pallone col rollio')
    for i in range(3):
        salva(CART, 'passo_eco_grata_%02d' % (i + 1), passo_grata(np.random.default_rng(7130 + i)), loudness=-24, corto=True, qualita=4, fonte='sintesi', nota='il passo in più sul grigliato')
        salva(CART, 'bagnato_a_terra_%02d' % (i + 1), bagnato(np.random.default_rng(7140 + i)), loudness=-27, corto=True, qualita=4, fonte='sintesi', nota='un piede bagnato che si posa')


if __name__ == '__main__':
    main()
