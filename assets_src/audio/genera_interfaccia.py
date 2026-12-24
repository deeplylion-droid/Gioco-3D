"""Suoni dell'interfaccia (menu, cursori, pausa) dai pacchetti CC0 di Kenney (Interface Sounds),
appena ripuliti e normalizzati. Uscita: godot/audio/interfaccia/.
"""
import numpy as np

from comune import kenney, salva
from lib_audio import fade, lp, mix_into, n_of, pitch, trim_silence

CART = 'interfaccia'
FONTE = 'Kenney Interface Sounds (CC0)'


def pulito(nome, semitoni=0.0, taglio=12000):
    x = kenney(nome)
    if semitoni:
        x = pitch(x, semitoni)
    x = lp(x, taglio, 2)
    return fade(trim_silence(x, -55, 0.02), 0.0, 0.01)


def main():
    print('Interfaccia')
    salva(CART, 'ui_clic', pulito('click_001.ogg', -2), loudness=-22, corto=True, qualita=3, fonte=FONTE,
          nota='click_001')
    salva(CART, 'ui_scatto', pulito('toggle_002.ogg', -3, 9000), loudness=-23, corto=True, qualita=3, fonte=FONTE,
          nota='toggle_002')
    salva(CART, 'ui_cursore', pulito('tick_002.ogg', -4, 9000), loudness=-28, corto=True, qualita=3, fonte=FONTE,
          nota='tick_002')
    salva(CART, 'ui_apri', pulito('open_002.ogg', -5, 8000), loudness=-24, corto=True, qualita=3, fonte=FONTE,
          nota='open_002')
    salva(CART, 'ui_chiudi', pulito('close_002.ogg', -5, 8000), loudness=-24, corto=True, qualita=3, fonte=FONTE,
          nota='close_002')
    # pausa: lo scatto dell'interfaccia con un tonfo morbido sotto
    x = np.zeros(n_of(0.4))
    mix_into(x, pulito('switch_002.ogg', -6, 6000), 0)
    salva(CART, 'ui_pausa', fade(x, 0, 0.05), loudness=-24, corto=True, qualita=3, fonte=FONTE, nota='switch_002')
    rele()
    cera()
    pausa()
    pastello()


def rele():
    """La nave: la scelta che si sposta. Un relè dietro una lastra smaltata: la lamella (due rimbalzi) e lo smalto che
    risponde, corto e chiuso. Cinque, perché con le frecce si ripete spesso."""
    from lib_audio import bp, resonator_bank, white
    for k in range(5):
        rng = np.random.default_rng(810 + k)
        n = n_of(0.16)
        x = np.zeros(n)
        for t, g in ((0.0, 1.0), (0.011 + 0.003 * rng.random(), 0.38), (0.021 + 0.004 * rng.random(), 0.13)):
            i = n_of(t)
            m = n_of(0.0016)
            x[i:i + m] += white(m, rng) * np.hanning(m) * g
        f0 = 1180 * (1 + 0.05 * rng.uniform(-1, 1))
        corpo = resonator_bank(x, [f0, f0 * 1.71, f0 * 2.63, 410], [0.045, 0.028, 0.016, 0.03], [0.5, 0.35, 0.2, 0.8])
        y = lp(bp(x, 900, 5200, 1) * 0.5 + corpo, 5200, 2)
        salva(CART, f'ui_fuoco_{k + 1:02d}', fade(y, 0.0, 0.05), loudness=-31, corto=True, qualita=3, nota='relè e smalto')


def cera():
    """I bambini: il pastello a cera sulla carta. Fruscio granuloso con la forma di due o tre tratti."""
    from lib_audio import bp, env_points, smooth_noise, white
    for k in range(6):
        rng = np.random.default_rng(840 + k)
        dur = 0.34 + 0.12 * rng.random()
        n = n_of(dur)
        tratti = 2 + k % 2
        env = np.zeros(n)
        for j in range(tratti):
            a = dur * j / tratti + 0.012 * rng.random()
            b = min(dur - 0.01, a + dur / tratti * rng.uniform(0.62, 0.86))
            env += env_points([(0, 0), (a, 0), (a + 0.018, 1), (b - 0.03, rng.uniform(0.45, 0.8)), (b, 0), (dur, 0)], n)
        grana = np.clip(smooth_noise(n, 190, rng) * 1.6, 0, 1) ** 2 + 0.18     # i denti della carta
        x = white(n, rng) * grana * env
        y = bp(x, 700, 3400, 2) + 0.35 * bp(x, 260, 620, 2)
        salva(CART, f'cera_{k + 1:02d}', fade(y, 0.004, 0.02), loudness=-30, corto=True, qualita=3, nota='pastello a cera')


def pastello():
    """Un pastello di cera che cade e rotola sul ferro: due rimbalzi, poi le facce della cera che ticchettano sempre più
    piano, e si ferma dondolando."""
    from lib_audio import lp, resonator_bank, white
    rng = np.random.default_rng(902)
    n = n_of(2.6)
    x = np.zeros(n)
    colpi = [(0.0, 1.0), (0.16, 0.45), (0.25, 0.22)]
    t, passo = 0.34, 0.062
    while passo < 0.26:
        colpi.append((t, 0.20 * (0.062 / passo) ** 0.5 * rng.uniform(0.75, 1.1)))
        t += passo
        passo *= 1.10
    for k in range(4):
        colpi.append((t, 0.06 / (k + 1)))
        t += 0.10 - 0.018 * k
    for tt, g in colpi:
        i, m = n_of(tt), n_of(0.0022)
        if i + m < n:
            x[i:i + m] += white(m, rng) * np.hanning(m) * g
    legno = resonator_bank(x, [1650, 2480, 3900], [0.018, 0.012, 0.008], [0.6, 0.45, 0.25])
    ferro = resonator_bank(x, [312, 517, 861, 1290], [0.22, 0.16, 0.10, 0.06], [0.30, 0.24, 0.16, 0.10])
    salva('bambini', 'pastello_rotola', fade(lp(legno + ferro, 7000, 2), 0.0, 0.2), loudness=-27, corto=True, qualita=3, nota='pastello sul ferro')


def bocca_chiusa(nome, semitoni=0.0):
    """Il suo canto a bocca chiusa: la gola vera di lei (genera_canto_sigla.py), senza vocali: resta il naso (250 Hz)."""
    import os
    from comune import AUDIO
    from lib_audio import eq, hp, read_audio
    x = read_audio(os.path.join(AUDIO, 'lei', nome + '.ogg'))
    if semitoni:
        x = pitch(x, semitoni)
    x = lp(hp(x, 110, 2), 620, 4)
    return eq(x, [('peak', 255, 1.6, 7.0), ('peak', 480, 2.0, -5.0)])


def cammina_pan(x, da, a):
    """Il suono che si sposta: panorama a potenza costante da [da] ad [a] (-1 sinistra, 1 destra)."""
    p = np.linspace(da, a, len(x))
    ang = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(ang), x * np.sin(ang)], 1)


def pausa():
    """La pausa: l'acqua che ti copre gli occhi, l'acqua che cala, e lei che canticchia dietro le voci."""
    from lib_audio import env_points, tv_biquad, white
    # sale: un'onda di rumore che si chiude (da 3 kHz a 250 Hz) e bolle
    n = n_of(0.75)
    rng = np.random.default_rng(870)
    x = white(n, rng) * env_points([(0, 0), (0.05, 0.5), (0.22, 1), (0.38, 0.5), (0.75, 0)], n)
    x = tv_biquad(x, 'lowpass', np.geomspace(3200, 210, n), np.full(n, 0.8)) * 1.0
    y = np.zeros(n)
    for _ in range(16):
        t = rng.uniform(0.12, 0.62)
        d = n_of(rng.uniform(0.03, 0.07))
        i = n_of(t)
        d = min(d, n - i)
        f = rng.uniform(260, 620)
        tt = np.arange(d) / 48000
        y[i:i + d] += np.sin(2 * np.pi * (f * tt + 1700 * tt ** 2)) * np.hanning(d) * rng.uniform(0.05, 0.16)
    salva(CART, 'pausa_acqua_sale', fade(x + y, 0.02, 0.2), loudness=-25, corto=True, qualita=3, nota='acqua che copre')
    # cala: il contrario, e tre gocce
    n = n_of(0.9)
    x = white(n, rng) * env_points([(0, 0), (0.03, 0.8), (0.2, 0.9), (0.34, 0.2), (0.9, 0)], n)
    x = tv_biquad(x, 'lowpass', np.concatenate([np.geomspace(260, 4200, n_of(0.3)), np.full(n - n_of(0.3), 4200)]), np.full(n, 0.7))
    for t in (0.42, 0.55, 0.74):
        d = n_of(0.05)
        i = n_of(t)
        tt = np.arange(d) / 48000
        x[i:i + d] += np.sin(2 * np.pi * (900 * tt + 5200 * tt ** 2)) * np.hanning(d) * 0.12
    salva(CART, 'pausa_acqua_cala', fade(x, 0.01, 0.2), loudness=-25, corto=True, qualita=3, nota='acqua che cala')
    # il canto: prima passa da sinistra a destra dietro le voci, poi resta a destra, contro il vetro
    # (tre secondi per entrare e due per morire: niente di suo arriva all'improvviso)
    for i, (nome, da, a) in enumerate((('lei_canto_prima_vicino_01', -0.85, 0.55), ('lei_canto_prima_vicino_05', 0.5, 0.62))):
        salva(CART, f'pausa_canto_{"ab"[i]}', fade(cammina_pan(bocca_chiusa(nome), da, a), 3.0, 2.0), loudness=-30, qualita=3,
              nota='canto a bocca chiusa')


if __name__ == '__main__':
    main()
