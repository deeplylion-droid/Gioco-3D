"""Le ricette della build di stupore (docs/visione/reparti/audio.md, 5): lei, l'acqua, i bambini, il tuo corpo, lo scafo.
Tutto di sintesi; le voci sono la gola di genera_lei.py, mai persone vere. I file li scrive genera_stupore.py."""
import numpy as np

from comune import ir_nave, ir_sala
from genera_ambiente import bollicina
from genera_canto_sirena import voce
from genera_lei import _norm, gola
from lib_audio import (SR, biquad, bp, brown, env_ad, env_points, f32, fade, hp, lp, make_loop, mix_into, mono, n_of, pink,
                       resonator_bank, reverb, smooth_noise, t_axis, tv_biquad, varispeed, white)

# mi re re si sol si, con le vocali; la settima: 84 (do) dopo lo show, 85 (do diesis) la sua
CODA = [(88, 'a'), (86, 'o'), (86, 'o'), (83, 'a'), (79, 'u'), (83, 'o')]


def hz(m, c=0.0):
    return 440 * 2 ** ((m - 69 + c / 100) / 12)


def altezza_voce(x, t, win=.16, fmin=70, fmax=1600):
    """L'altezza (Hz) di una voce attorno a t: autocorrelazione normalizzata, interpolata."""
    a = n_of(max(0, t - win / 2))
    s = np.asarray(x[a:a + n_of(win)], dtype=float)
    s = (s - s.mean()) * np.hanning(len(s))
    n = len(s)
    r = np.fft.irfft(np.abs(np.fft.rfft(s, 4 * n)) ** 2)[:n]
    w = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(n), 4 * n)) ** 2)[:n]
    r = r / (w + 1e-9)
    lo, hi = int(SR / fmax), min(int(SR / fmin), n // 2)
    k = lo + int(np.argmax(r[lo:hi]))
    y0, y1, y2 = r[k - 1], r[k], r[k + 1]
    return SR / (k + .5 * (y0 - y2) / (y0 - 2 * y1 + y2 + 1e-12))


def scarti(x, note, da=.62):
    """Di quanti centesimi ogni nota (inizio, durata, MIDI) manca la sua altezza, a meno di ottave."""
    out = []
    for a, d, m in note:
        c = 1200 * np.log2(altezza_voce(x, a + d * da, min(.16, d * .7)) / hz(m))
        out.append((c + 600) % 1200 - 600)
    return out


def metti(durata, pezzi):
    o = np.zeros(n_of(durata))
    for x, t in pezzi:
        mix_into(o, x, n_of(t))
    return f32(o)


# --- lei --------------------------------------------------------------------------------------

def firma(rng, trasporto=-24, nota=.40):
    """L'avviso: cinque note nei due secondi della luce, la sesta che cala e muore in un secondo. Poi il gioco tace."""
    note = [(k * nota, nota, hz(m + trasporto), v) for k, (m, v) in enumerate(CODA[:5])]
    note.append((5 * nota, 1.05, hz(CODA[5][0] + trasporto), CODA[5][1]))
    # (l'attacco di voce() è lento 0,45 s: si canta mezzo secondo prima e si taglia, così la prima nota c'è tutta)
    prima = [(0.0, .5, note[0][2], note[0][3])] + [(a + .5, d, f, v) for a, d, f, v in note]
    x = _norm(voce(rng, prima, .5 + 5 * nota + 2.2, scivola=.11))[n_of(.5):]
    a, k = n_of(5 * nota), n_of(1.0)
    e = np.zeros(len(x))
    e[:a] = 1
    e[a:a + k] = (1 - np.linspace(0, 1, k)) ** 2
    v = np.ones(len(x))
    v[a:a + k] = np.linspace(1, .89, k)
    v[a + k:] = .89
    return f32(fade(hp(lp(varispeed(x * e, v)[:n_of(5 * nota + 1.15)], 4200, 2), 90, 2), .04, .05))


def in_testa(rng, note, coda_s=.6):
    """A bocca chiusa, come la senti quando canti a orecchie tappate: niente stanza, niente sopra i 900 Hz."""
    x = _norm(voce(rng, [(0, .45, note[0][2], 'u')] + [(a + .45, d, f, 'u') for a, d, f, _ in note],
                   .45 + note[-1][0] + note[-1][1] + coda_s, scivola=.16))[n_of(.45):]
    return f32(fade(lp(lp(x, 700, 2), 900, 2), .12, .5))


def tre_piani(rng, x, attacchi=None):
    """La stessa esecuzione a tre distanze, della stessa lunghezza: nei tubi, nella stanza, all'orecchio."""
    from genera_canto_sigla import nei_tubi, vicina
    lon, vic = mono(nei_tubi(x, rng)), mono(vicina(x))
    n = len(lon)
    # all'orecchio non canta: è l'aria che passa nella stessa bocca, una spinta per nota, con le note appena dentro
    m = len(x)
    e = lp(np.abs(x), 14, 1)
    e = np.maximum(e / (e.max() + 1e-9), 0) ** .8
    spinta = np.ones(m) if attacchi is None else np.zeros(m)
    t = t_axis(m)
    for i, a0 in enumerate(attacchi if attacchi is not None else []):
        a1 = attacchi[i + 1] if i + 1 < len(attacchi) else m / SR
        d = max(a1 - a0, .05)
        u = np.clip((t - a0) / d, 0, 1)
        spinta += np.where((t >= a0) & (t < a1), np.sin(np.pi * u ** .45) ** .9, 0)
    spinta = lp(spinta, 22, 1)
    apre = 1500 * (1 + .22 * smooth_noise(m, 2.2, rng))         # la bocca che cambia forma: il soffio non è mai fermo
    r = pink(m, rng)
    aria = tv_biquad(r, 'bandpass', apre, 1.6) + tv_biquad(r, 'bandpass', apre * 2.1, 2.4) * .6 + bp(white(m, rng), 5000, 9000, 1) * .16
    aria = hp(aria, 480, 3)            # (niente bassi nel fiato: è una bocca, non un petto)
    ore = aria * e * (.12 + .88 * spinta) * (1 + .3 * smooth_noise(m, 9, rng)) + hp(x, 500, 2) / (np.std(x) + 1e-9) * .05
    vivi = np.nonzero(e[:-n_of(.02)] > .2)[0]
    for _ in range(int(m / SR * 1.4)):       # le labbra bagnate che si staccano, solo finché la bocca è aperta
        k = n_of(.003)
        mix_into(ore, bp(white(k * 3, rng), 2200, 7000, 2) * env_ad(k * 3, .0003, .003) * rng.uniform(.2, .7), int(rng.choice(vivi)))
    out = []
    for y in (lon, vic, ore):
        y = np.pad(y, (0, max(0, n - len(y))))[:n]
        out.append(f32(fade(y, 0, .4)))
    return out


def mm(rng, alto=0):
    """Un «mm» piccolo e contento, mentre riordina."""
    d = rng.uniform(.28, .42)
    f = hz(59 + alto) * np.linspace(1, rng.uniform(1.06, 1.14), n_of(d + .3))
    g = gola(rng, d + .3, f, jitter=.008, shimmer=.05, sotto=0, aspira=.08)[:len(f)]
    y = biquad(g, 'bandpass', 280, 3) + biquad(g, 'bandpass', 980, 5) * .15
    return f32(lp(y, 1600, 2) * env_points([(0, 0), (.07, 1), (d, .7), (d + .28, 0)], len(f)))


def umore(rng, note):
    """Tre note in su, contenta; una che cala, delusa."""
    return in_testa(rng, [(i * .24, .24 if i < len(note) - 1 else .7, hz(m), 'u') for i, m in enumerate(note)], .3) if len(note) > 1 \
        else f32(varispeed(in_testa(rng, [(0, 1.3, hz(note[0]), 'u')], .3), np.linspace(1, .84, n_of(1.7))))


def mano_bagnata(rng, forza=1.0):
    k = n_of(.05)
    s = bp(white(k, rng), 420, 3800, 2) * env_ad(k, .0012, .055)
    c = n_of(.16)
    tt = t_axis(c)
    corpo = np.sin(2 * np.pi * np.cumsum(88 + 70 * np.exp(-tt / .018)) / SR) * env_ad(c, .002, .13)
    v = n_of(.09)
    ven = np.sin(2 * np.pi * np.cumsum(np.linspace(260, 720, v)) / SR) * env_points([(0, 0), (.02, 1), (.09, 0)], v) * .22
    ferro = resonator_bank(np.r_[1.0, np.zeros(n_of(.35))], np.array([610, 1650, 2900]) * rng.uniform(.94, 1.06), [.16, .05, .03], [.2, .25, .15])
    pezzi = [(s, 0), (corpo * .9, 0), (ferro, .001), (ven, .19 + rng.uniform(0, .05))]
    for _ in range(3):
        pezzi.append((bollicina(rng, rng.uniform(900, 2200), .02, rise=.1, dur=.08) * .10, rng.uniform(.28, .6)))
    return f32(fade(metti(.75, pezzi) * forza, 0, .06))


def tentacolo(rng):
    c = n_of(.3)
    tt = t_axis(c)
    m = np.sin(2 * np.pi * np.cumsum(52 + 95 * np.exp(-tt / .022)) / SR) * env_ad(c, .002, .24)
    k = n_of(.08)
    s = bp(white(k, rng), 300, 2600, 2) * env_ad(k, .0015, .08)
    q = n_of(.6)
    a = bp(white(q, rng), 900, 4200, 2) * env_points([(0, 0), (.05, .5), (.6, 0)], q) * (.4 + .6 * np.clip(smooth_noise(q, 22, rng), 0, 1)) * .25
    return f32(fade(np.tanh(metti(.75, [(m * 1.2, 0), (s * .8, 0), (a, .05)]) * 1.5), 0, .08))


def dita_vetro(rng, dur=1.6):
    n = n_of(dur)
    f = 620 * (1 + .35 * smooth_noise(n, 2.2, rng)) * np.linspace(1.15, .8, n)
    g = np.clip(smooth_noise(n, 5, rng) + .25, 0, 1) ** 1.5
    ph = np.cumsum(f) / SR
    x = (2 * (ph % 1) - 1) * g
    y = sum(tv_biquad(x, 'bandpass', f * k, 9) * a for k, a in ((1, 1), (2, .5), (3, .3), (5, .14)))
    y += resonator_bank(y, [1240, 2730, 4100], [.09, .06, .04], [.25, .18, .1])
    return f32(fade(lp(y, 6500, 2) * env_points([(0, 0), (.12, 1), (dur * .8, .8), (dur, 0)], n), .02, .1))


def strappo_vinile(rng, dur=.35):
    """Il viso che cede: 40-70 schiocchi al secondo che accelerano, e un colpo in fondo."""
    y = np.zeros(n_of(dur + .5))
    t = 0.0
    while t < dur:
        r = 40 + 55 * (t / dur) ** 1.5
        k = n_of(.012)
        c = resonator_bank(np.r_[rng.uniform(.4, 1), np.zeros(k)], [700 * rng.uniform(.9, 1.1), 2300 * rng.uniform(.9, 1.1)], [.012, .008], [1, .8])
        mix_into(y, c + bp(white(len(c), rng), 1500, 7000, 2) * env_ad(len(c), .0004, .006) * .5, n_of(t), .35 + .65 * t / dur)
        t += rng.uniform(.6, 1.4) / r
    q = n_of(.3)
    tt = t_axis(q)
    mix_into(y, np.sin(2 * np.pi * np.cumsum(90 * (1 + .8 * np.exp(-tt / .02))) / SR) * env_ad(q, .001, .25) * 1.4, n_of(dur))
    return f32(fade(np.tanh(y * 1.6), 0, .1))


def applauso(rng, mani=1, dur=3.0):
    """Mani bagnate, poche, che battono piano fuori tempo."""
    y = np.zeros(n_of(dur + .8))
    for m in range(mani):
        t, p = rng.uniform(0, .3), rng.uniform(.34, .5)
        while t < dur:
            k = n_of(.05)
            s = bp(white(k, rng), 500, 3000, 2) * env_ad(k, .001, .04)
            c = np.sin(2 * np.pi * np.cumsum(np.linspace(210, 150, k)) / SR) * env_ad(k, .001, .04) * .6
            mix_into(y, (s + c) * rng.uniform(.5, 1), n_of(t))
            t += p * rng.uniform(.85, 1.2)
    return f32(fade(y, 0, .2))


def tubo_corre_loop(rng, dur=4.0, xf=.6):
    """Una cosa grande e morbida che striscia svelta dentro un tubo."""
    n = n_of(dur + xf)
    g = .55 + .45 * np.clip(smooth_noise(n, 5.5, rng, 2) + .3, 0, 1)
    x = bp(pink(n, rng), 140, 900, 2) * g + lp(brown(n, rng), 160, 2) * .7
    r = resonator_bank(x, [212, 424, 640, 1065], [.11, .08, .05, .03], [.6, .4, .3, .2])
    return make_loop(f32(x * .5 + r / np.std(r) * np.std(x) * .7), dur, xf)


# --- l'acqua, la nave --------------------------------------------------------------------------

def goccia_intonata(rng, m=84):
    g = bollicina(rng, hz(m), .055, rise=.03, dur=.42)
    k = n_of(.004)
    y = np.zeros(n_of(.6))
    mix_into(y, bp(white(k, rng), 2500, 9000, 2) * env_ad(k, .0002, .003) * .18, 0)
    mix_into(y, g, n_of(.002))
    return f32(fade(y, 0, .05))


def goccia_contraria(rng):
    """L'anello che si chiude: una goccia al contrario, con l'acqua che le torna sopra."""
    y = goccia_intonata(rng, rng.uniform(70, 75))
    y = np.pad(y, (0, 0))[::-1].copy()
    n = len(y)
    y += bp(white(n, rng), 400, 1800, 2) * np.linspace(0, 1, n) ** 5 * .12
    k = n_of(.01)
    y[-k:] *= np.cos(np.linspace(0, np.pi / 2, k))
    return f32(fade(np.pad(y, (0, n_of(.03))), .05, 0))


def sciabordio(rng, dur=2.6):
    n = n_of(dur)
    e = env_points([(0, 0), (dur * .35, 1), (dur * .5, .75), (dur, 0)], n) ** 1.6
    x = lp(bp(pink(n, rng), 180, 1500, 1), 1900, 2) * e * (.6 + .4 * smooth_noise(n, 7, rng))
    for _ in range(7):
        mix_into(x, bollicina(rng, rng.uniform(320, 800), rng.uniform(.02, .05), rise=.15, dur=.16) * rng.uniform(.1, .35) * np.std(x) * 6,
                 n_of(rng.uniform(dur * .3, dur * .85)))
    return f32(fade(x, .1, .3))


def mare_ricade(rng):
    """Tutta la pioggia e il mare che tornano insieme, in un colpo, e un secondo dopo lo scafo che risponde."""
    n = n_of(5.5)
    e = env_points([(0, 0), (.03, 1), (.25, .7), (1.4, .28), (5.5, 0)], n)
    x = np.stack([bp(white(n, rng), 350, 9000, 1) * e for _ in range(2)], axis=1)
    q = n_of(2.2)
    tt = t_axis(q)
    b = np.sin(2 * np.pi * np.cumsum(34 + 40 * np.exp(-tt / .09)) / SR) * env_ad(q, .006, 1.9)
    b2 = lp(brown(q, rng), 120, 2) * env_ad(q, .02, 1.6)
    for ch in range(2):
        mix_into(x[:, ch], b * 1.6 + b2 * .8, 0)
        mix_into(x[:, ch], b * .7, n_of(.9 + .02 * ch))
    return f32(fade(reverb(x, ir_sala(), wet=.35, dry=.9, tail=False), 0, .8))


def mare_colpo(rng, forza):
    """Il mare che batte sullo scafo, da dentro."""
    n = n_of(3.0)
    tt = t_axis(n)
    x = np.sin(2 * np.pi * np.cumsum(38 + 30 * forza * np.exp(-tt / .06)) / SR) * env_ad(n, .008, 1.2 + forza)
    x += lp(brown(n, rng), 170, 2) * env_ad(n, .03, 1.5) * .8
    x += resonator_bank(np.r_[1.0, np.zeros(n - 1)], [71, 113, 187, 262], [1.8, 1.2, .8, .4], [.5, .4, .3 * forza, .3 * forza])
    x += bp(white(n, rng), 200, 1100, 1) * env_points([(0, 0), (.15, .5), (1.2, .2), (3, 0)], n) * .12 * forza
    return f32(fade(mono(reverb(f32(x), ir_nave(), wet=.3, dry=.8, tail=False)), 0, .8))


def catena(rng):
    """Una catena lunga che si allenta: maglie che cadono una sull'altra."""
    y = np.zeros(n_of(1.8))
    t = 0.0
    for i in range(rng.integers(5, 9)):
        e = np.r_[1.0, np.zeros(n_of(.35))]
        f = np.array([1130, 2210, 3470, 5120]) * rng.uniform(.9, 1.12)
        mix_into(y, resonator_bank(e, f, [.14, .1, .06, .03], [1, .6, .4, .2]) * rng.uniform(.3, 1) * (1 - i * .08), n_of(t))
        t += rng.uniform(.05, .19)
    return f32(fade(lp(y, 5500, 1), 0, .3))


def rele(rng):
    """Ogni luce che nasce o muore ha il suo relè."""
    y = np.zeros(n_of(.16))
    for t, g in ((0, 1.0), (rng.uniform(.012, .022), .45)):
        mix_into(y, resonator_bank(np.r_[1.0, np.zeros(n_of(.07))], np.array([980, 2650, 4400]) * rng.uniform(.93, 1.07), [.022, .014, .008], [1, .7, .5]), n_of(t), g)
    return f32(fade(y, 0, .03))


def nota_scafo_loop(rng, m=43, dur=6.0, xf=1.0):
    """Lo scafo su una nota: fondamentale, armoniche, un corpo di rumore. In ciclo (il periodo entra intero nel giro)."""
    f = round(hz(m) * dur) / dur
    n = n_of(dur + xf)
    t = t_axis(n)
    w = 1 + .003 * np.sin(2 * np.pi * t / dur * 2)
    ph = 2 * np.pi * np.cumsum(f * w) / SR
    x = sum(a * np.sin(k * ph + rng.uniform(0, 6)) for k, a in ((1, 1), (2, .5), (3, .24), (4, .12), (7, .08), (14, .02)))
    x *= 1 + .1 * np.sin(2 * np.pi * t / dur * 3)
    return make_loop(f32(x * .5 + lp(brown(n, rng), 260, 2) * .12), dur, xf)


def nota_vetro(rng, m=84, vuota=False):
    if vuota:
        n = n_of(.7)
        tt = t_axis(n)
        return f32(fade((np.sin(2 * np.pi * np.cumsum(118 + 30 * np.exp(-tt / .02)) / SR) * env_ad(n, .003, .4) + lp(white(n, rng), 500, 2) * env_ad(n, .002, .06) * .3), 0, .1))
    f = hz(m)
    e = np.r_[1.0, np.zeros(n_of(2.6))]
    y = resonator_bank(e, [f, f * 1.0035, f * 2.76, f * 5.4], [2.2, 1.9, .7, .2], [1, .6, .22, .1])
    return f32(fade(y, 0, .4))


def campana(rng, m=72):
    """L'ottone delle campane dello show."""
    f = hz(m)
    e = np.r_[1.0, np.zeros(n_of(5.5))]
    y = resonator_bank(e, [f * .5, f, f * 1.19, f * 1.5, f * 2, f * 2.67, f * 4.1], [5, 4.6, 2.4, 2.2, 2.4, 1.2, .5], [.35, 1, .3, .25, .5, .3, .2])
    return f32(fade(y, 0, 1.2))


# --- il tuo corpo -------------------------------------------------------------------------------

def fiato(rng, dentro, dur, paura=0.0):
    """Un respiro solo, aria e basta: mai voce."""
    n = n_of(dur)
    s = pink(n, rng)
    F = [(620, 2.2, .9), (1750, 3.2, .75), (2900, 4.0, .5), (4300, 5, .3)] if dentro else [(480, 2.0, 1.0), (1350, 3.0, .55), (2500, 4.0, .28)]
    v = sum(tv_biquad(s, 'bandpass', f * (1 + .05 * smooth_noise(n, 1.5, rng)) * (1 + (.10 if dentro else -.08) * np.linspace(0, 1, n)), q) * a for f, q, a in F)
    e = np.sin(np.pi * np.linspace(0, 1, n) ** (1.25 if dentro else .62)) ** 1.4
    if paura > 0:
        e = e * (1 - .35 * paura * (.5 + .5 * np.sin(2 * np.pi * 7.2 * t_axis(n) + rng.uniform(0, 6))))
    return f32(fade(hp(v * e, 180, 2), .02, .05))


def boccata(rng):
    """La prima aria dopo il buio."""
    a = fiato(rng, True, .62, .4) * 1.6
    b = fiato(rng, False, 1.3, .5)
    return metti(2.2, [(a, 0), (b, .78)])


def corpo_pavimento(rng, che):
    """Il corpo del pavimento, da mettere sotto alla suola di gomma scelta il 30 ottobre."""
    e = np.zeros(n_of(.5))
    k = n_of(.004)
    e[:k] = np.hanning(k) * rng.uniform(.85, 1)
    r = rng.uniform(.95, 1.05)
    if che == 'metallo':
        y = resonator_bank(e, np.array([92, 178, 331, 560, 905]) * r, [.22, .16, .12, .07, .04], [1, .8, .55, .3, .14])
    elif che == 'grata':
        y = resonator_bank(e, np.array([143, 415, 780, 1320, 2150]) * r, [.12, .14, .1, .07, .04], [.7, .7, .6, .45, .25])
        mix_into(y, resonator_bank(e, np.array([1010, 1890, 3100]) * r, [.05, .04, .03], [.3, .25, .15]), n_of(rng.uniform(.02, .05)), .6)
    elif che == 'moquette':
        n = n_of(.22)
        y = hp(lp(brown(n, rng), 210, 2) * env_ad(n, .012, .12), 45, 2) + bp(white(n, rng), 300, 1300, 1) * env_ad(n, .02, .07) * .10
    elif che == 'legno':
        y = resonator_bank(e, np.array([118, 236, 402, 690]) * r, [.09, .07, .05, .03], [1, .7, .45, .25])
    elif che == 'vetroresina':
        y = resonator_bank(e, np.array([74, 161, 288, 470]) * r, [.2, .15, .09, .05], [1, .7, .5, .25])
    else:   # gomma
        y = resonator_bank(e, np.array([98, 170, 300]) * r, [.06, .05, .03], [1, .5, .25])
        n = n_of(.12)
        mix_into(y, tv_biquad(white(n, rng), 'bandpass', np.linspace(500, 900, n), 6) * env_ad(n, .03, .06) * .15, n_of(.05))
    return f32(fade(y, 0, .08))


def suola_bagnata(rng):
    """Lo strato d'acqua sotto la suola: lo schiaccio e lo strappo quando si stacca."""
    n = n_of(.09)
    a = bp(white(n, rng), 900, 5200, 1) * env_ad(n, .004, .05)
    m = n_of(.13)
    b = tv_biquad(white(m, rng), 'bandpass', np.geomspace(700, 2600, m), 3) * env_points([(0, 0), (.09, 1), (.13, 0)], m) * .7
    y = metti(.36, [(a, 0), (b, .13)])
    for _ in range(rng.integers(1, 4)):
        mix_into(y, bollicina(rng, rng.uniform(1200, 2600), .012, rise=.1, dur=.05) * .15, n_of(rng.uniform(.1, .28)))
    return f32(fade(y, 0, .04))


def fischio_orecchie(rng, dur=6.0):
    n = n_of(dur)
    t = t_axis(n)
    x = np.sin(2 * np.pi * 4180 * t) * .5 + np.sin(2 * np.pi * 4193 * t) * .4 + np.sin(2 * np.pi * 6270 * t) * .12
    return f32(x * env_points([(0, 0), (.15, 1), (2.0, .55), (dur, 0)], n) ** 1.5)


# --- i bambini ---------------------------------------------------------------------------------

def nocca(rng, forza=1.0, cubo=False):
    e = np.zeros(n_of(.35))
    k = n_of(.0012)
    e[:k] = np.hanning(k)
    e[:n_of(.004)] += white(n_of(.004), rng) * .12
    y = resonator_bank(e, np.array([1870, 3140, 4780, 6900]) * rng.uniform(.97, 1.03), [.05, .034, .022, .014], [1, .62, .4, .2])
    y += resonator_bank(e, [235 * rng.uniform(.95, 1.05)], [.07], [.9])
    if cubo:
        y += resonator_bank(y, [686, 1372, 1700], [.12, .07, .05], [.5, .25, .18])
    return f32(y * forza)


def tre_nocche(rng):
    p = rng.uniform(.31, .37)
    return f32(fade(metti(1.3, [(nocca(rng, f, True), i * p) for i, f in enumerate((.8, .9, 1.0))]), 0, .1))


def bimbo_note(rng, note, cubo=True):
    """A bocca chiusa, una gola piccola (290 e 1.050 Hz), dentro venticinque centimetri d'aria."""
    fine = note[-1][0] + note[-1][1]
    n = n_of(fine + .35)
    f = np.zeros(n)
    for a, d, h in note:
        f[n_of(a):n_of(a + d)] = h
    f[n_of(fine) - 1:] = note[-1][2]
    f[f == 0] = note[0][2]
    w = n_of(.07)
    f = np.convolve(np.pad(f, (w, w), 'edge'), np.ones(w) / w, 'same')[w:-w]
    f = f * (1 + .007 * np.sin(2 * np.pi * 5.6 * t_axis(n)))
    g = gola(rng, n / SR, f, jitter=.008, shimmer=.05, sotto=0, aspira=.05)[:n]
    v = lp(biquad(g, 'bandpass', 290, 3) + biquad(g, 'bandpass', 1050, 5) * .10, 1500, 2)
    if cubo:
        v = v * .55 + resonator_bank(v, [686, 1372], [.09, .06], [.8, .3])
    e = np.ones(n)
    for a, d, h in note[1:]:
        i = n_of(a) - n_of(.03)
        k = min(n_of(.09), n - i)
        e[i:i + k] *= 1 - .65 * np.sin(np.pi * np.linspace(0, 1, k)) ** 2
    return f32(fade(v * e, .06, .28))


def risatina(rng):
    """Sotto il secondo, a bocca chiusa: due o tre colpi di fiato che salgono."""
    k = rng.integers(2, 4)
    b = rng.uniform(67, 72)
    passo = rng.uniform(.15, .19)
    y = bimbo_note(rng, [(i * passo, .12, hz(b + i * rng.uniform(.8, 2.2))) for i in range(k)], rng.random() < .5)
    n = len(y)
    t = t_axis(n)
    colpi = sum(np.where(t >= i * passo, np.clip((t - i * passo) / .018, 0, 1) * np.exp(-np.maximum(t - i * passo - .03, 0) / .038), 0) * (1 - .12 * i) for i in range(k))
    y = f32(y * np.clip(colpi, 0, 1))
    aria = bp(white(n, rng), 1200, 4200, 1) * np.clip(lp(np.abs(y) / (np.abs(y).max() + 1e-9), 30, 1), 0, 1)
    return f32(fade(y + aria * np.abs(y).max() * .3, .004, .05))


def pastello(rng, dur=1.6):
    n = n_of(dur)
    fr = 3.5 * (1 + .22 * smooth_noise(n, 1, rng))
    v = np.abs(np.sin(np.pi * np.cumsum(fr) / SR)) ** .8
    x = bp(white(n, rng), 900, 5200, 2) * (.55 + .45 * np.clip(smooth_noise(n, 160, rng), 0, 1)) * v
    leg = resonator_bank(x, [240, 415, 780], [.05, .04, .03], [.5, .35, .2])
    return f32(fade(x * .5 + leg / np.std(leg) * np.std(x) * .6, .04, .1))
