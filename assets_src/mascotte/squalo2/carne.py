"""La carne nuova della bocca, disegnata qui: la gengiva che si stende quando la mascella di sopra esce e la lingua (una texture sola: metà di sopra la
gengiva, metà di sotto la lingua), e la cavità (palato, guance, pavimento, gola: lo stesso buio verso la gola dello shader bocca_squalo del gioco). I bordi della gengiva prendono i colori che il modello ha lì accanto (labbro e gengiva scolpita), così
non si vede dove finisce il modello e dove comincia il pezzo nuovo. Niente di generato: solo rumori, pieghe e vene fatti coi conti."""
import io
import numpy as np
import base as B

N = 1024; META = N // 2
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)
lineare = lambda c: np.where(np.asarray(c) <= .04045, np.asarray(c) / 12.92, ((np.asarray(c, float) + .055) / 1.055) ** 2.4)
rgb = lambda *c: lineare(np.array(c, float) / 255)


def rumore(h, w, ky, kx, seme, ottave=4, giro=False):
    """rumore liscio (0-1) con ky x kx celle nella prima ottava; giro: si chiude da un lato all'altro"""
    import cv2
    r = np.random.default_rng(seme); out = np.zeros((h, w), np.float32); a = 1.; t = 0.
    for o in range(ottave):
        gy, gx = max(int(ky * 2 ** o), 1), max(int(kx * 2 ** o), 1); g = r.random((gy + 3, gx + (0 if giro else 3))).astype(np.float32)
        if giro: g = np.concatenate([g, g[:, :3]], 1)
        yy, xx = np.meshgrid(np.linspace(0, gy, h, endpoint=False) + .5, np.linspace(0, gx, w, endpoint=False) + .5, indexing='ij'); out += a * cv2.remap(g, xx.astype(np.float32), yy.astype(np.float32), cv2.INTER_CUBIC); t += a; a *= .5
    return np.clip(out / t, 0, 1)


def vene(h, w, quante, seme, verticali=True, spessore=1.6):
    """filamenti che si dividono: 0-1"""
    import cv2
    r = np.random.default_rng(seme); im = np.zeros((h, w), np.float32); coda = [(r.uniform(0, w), r.uniform(-.1, .3) * h if verticali else r.uniform(0, h), r.normal(np.pi / 2, .35) if verticali else r.uniform(0, 2 * np.pi), r.uniform(.6, 1.) * spessore, r.uniform(.4, 1.)) for _ in range(quante)]
    while coda:
        x, y, a, s, f = coda.pop(); n = int(r.uniform(18, 60)); v = 0.
        for _ in range(n):
            v = .8 * v + r.normal(0, .07); a += v; x1, y1 = x + np.cos(a) * 7, y + np.sin(a) * 7; cv2.line(im, (int(x * 16), int(y * 16)), (int(x1 * 16), int(y1 * 16)), float(f * min(s, 1)), max(int(round(s)), 1), cv2.LINE_AA, 4); x, y = x1, y1; s *= .975
            if s < .35: break
            if r.random() < .05 and len(coda) < quante * 4: coda.append((x, y, a + r.choice([-1, 1]) * r.uniform(.3, .8), s * .7, f * .85))
    return np.clip(cv2.GaussianBlur(im, (0, 0), 1.3) * .6 + cv2.GaussianBlur(im, (0, 0), .6) * .5, 0, 1)


def normale(alt, largo, lungo):
    """mappa delle normali (convenzione glTF: y in su) da un rilievo in metri, su un pezzo di [largo] x [lungo] metri (v cresce in giù nell'immagine)"""
    h, w = alt.shape; gx = np.gradient(alt, axis=1) / (largo / w); gy = np.gradient(alt, axis=0) / (lungo / h); n = np.stack([-gx, gy, np.ones_like(alt)], 2); return n / np.linalg.norm(n, axis=2, keepdims=True)


def gengiva(sopra, sotto, bozzo):
    """[sopra], [sotto]: colori lineari (k, 3) lungo il labbro e lungo i denti, da destra a sinistra; [bozzo]: quanto è gonfia sulla radice dei denti (k)"""
    import cv2
    h, w = META, N; t = ((np.arange(h) + .5) / h)[:, None]; riga = lambda c: cv2.resize(cv2.GaussianBlur(np.asarray(c, np.float32)[None], (0, 0), 1.2), (w, 1), interpolation=cv2.INTER_LINEAR)[0]; a, b = riga(sopra), riga(sotto); bo = cv2.resize(np.asarray(bozzo, np.float32)[None], (w, 1), interpolation=cv2.INTER_CUBIC)[0][None]
    fibre = rumore(h, w, 2, 74, 1, 2); macchie = rumore(h, w, 4, 14, 2, 4); fine = rumore(h, w, 60, 240, 3, 3); storto = rumore(h, w, 3, 9, 4, 4); rotte = B.liscio(rumore(h, w, 5, 13, 6, 3), .36, .62); fase = t * 8.5 + storto * 5.5 + rumore(h, w, 2, 26, 7, 2) * 1.1
    onda = .5 + .5 * np.sin(fase * 2 * np.pi); pieghe = onda ** 3 * (1 - B.liscio(t, .22, .60)) * rotte * (.5 + .9 * macchie)
    gonfio = np.clip(bo, 0, 1) * B.liscio(t, .22, .55); nero, fondo, vivo, chiaro = rgb(58, 22, 28), rgb(100, 38, 38), rgb(150, 72, 64), rgb(188, 122, 106)
    k = np.clip(.26 + .60 * macchie + .25 * (fibre - .5) - .30 * pieghe, 0, 1)[..., None]; c = fondo * (1 - k) + vivo * k; k = (np.clip(gonfio * (.25 + .6 * macchie), 0, .72))[..., None]; c = c * (1 - k) + chiaro * k; k = (.42 * B.liscio(rumore(h, w, 3, 13, 9, 4), .48, .74))[..., None]; c = c * (1 - k) + nero * k; c *= (.86 + .28 * fine)[..., None]
    v = vene(h, w, 80, 5)[..., None] * (.62 - .25 * B.liscio(t, .7, 1.))[..., None]; c = c * (1 - v) + rgb(80, 12, 20) * v
    # la piega sotto il labbro è in ombra; i bordi arrivano ai colori del modello
    c *= (.52 + .48 * B.liscio(t, .02, .26))[..., None]; e = (1 - B.liscio(t, .0, .10))[..., None]; c = c * (1 - e) + a[None] * .85 * (.8 + .4 * fine[..., None]) * e; e = B.liscio(t, .84, 1.)[..., None]; c = c * (1 - e) + b[None] * (.8 + .4 * fine[..., None]) * e
    alt = .0010 * fibre - .0011 * pieghe + .00010 * fine + .0010 * macchie + .00025 * v[..., 0]; return c, normale(alt, .46, .062)


def lingua():
    """u: intorno (0,25 il dorso, 0,75 sotto); v: dalla punta (0) alla radice (1)"""
    h, w = META, N; v = ((np.arange(h) + .5) / h)[:, None]; u = ((np.arange(w) + .5) / w)[None]; dorso = .5 + .5 * np.sin(2 * np.pi * u); mezzo = np.exp(-((u - .25) / .030) ** 2)
    grana = rumore(h, w, 46, 60, 11, 2, giro=True); macchie = rumore(h, w, 5, 7, 12, 4, giro=True); storto = rumore(h, w, 5, 6, 13, 3, giro=True); solchi = (.5 + .5 * np.sin((v * 13 + storto * 3.2) * 2 * np.pi)) ** 6 * B.liscio(dorso, .55, .9) * (.3 + macchie); papille = np.clip((grana - .50) * 3.2, 0, 1) * B.liscio(dorso, .35, .75)
    scuro, vivo, chiaro = rgb(96, 38, 38), rgb(150, 76, 70), rgb(178, 122, 108); k = np.clip(.25 + .75 * macchie, 0, 1)[..., None]; c = scuro * (1 - k) + vivo * k; k = (papille * .40 * (.4 + .6 * macchie) + .22 * B.liscio(dorso, .6, 1.))[..., None]; c = c * (1 - k) + chiaro * k; q = np.clip(.55 * solchi + .45 * mezzo * (1 - B.liscio(v, .75, 1)), 0, .85)[..., None]; c = c * (1 - q) + rgb(66, 18, 20) * q
    x = vene(h, w, 46, 14, False)[..., None] * (1 - B.liscio(dorso, .3, .6))[..., None] * .6; c = c * (1 - x) + rgb(70, 10, 22) * x; c *= (1 - .90 * B.liscio(v, .30, 1.02))[..., None]          # verso la gola si perde nel buio
    alt = .00075 * papille - .0016 * solchi - .0012 * mezzo + .0010 * macchie + .0002 * grana; return c, normale(alt, .26, .25)


def cavo(n=1024):
    """la cavità: u intorno (0-0,5 il palato da destra a sinistra, 0,5-1 il pavimento da sinistra a destra), v da davanti (0) alla gola (1). Colore, normali e
    rugosità (nel verde, come vuole il glTF)"""
    v = ((np.arange(n) + .5) / n)[:, None]; u = ((np.arange(n) + .5) / n)[None]; palato = np.sin(2 * np.pi * np.clip(u, 0, .5)) ** .5 * np.ones_like(v); suolo = np.sin(2 * np.pi * np.clip(u - .5, 0, .5)) ** .5 * np.ones_like(v); lungo = np.interp(v, [0, .3, .52, .7, .84, 1], [0, .20, .285, .355, .425, .505])
    macchie = rumore(n, n, 7, 9, 21, 4, giro=True); fine = rumore(n, n, 90, 130, 22, 3, giro=True); storto = rumore(n, n, 6, 8, 23, 3, giro=True); rotte = B.liscio(rumore(n, n, 9, 14, 24, 3, giro=True), .30, .60); strie = rumore(n, n, 3, 46, 25, 3, giro=True)
    # le pieghe di traverso del palato (una ogni centimetro e mezzo, storte e rotte), quelle per lungo del pavimento e delle guance
    onda = .5 + .5 * np.sin((lungo / .015 + 3.6 * storto - 2.2 * np.sin(2 * np.pi * u) ** 2) * 2 * np.pi); creste = onda ** 1.6 * palato * (.25 + .75 * rotte); solchi = B.liscio(strie, .42, .86) * (.35 + .65 * suolo) * (1 - .8 * palato)
    fondo, vivo, chiaro = rgb(84, 28, 30), rgb(146, 64, 58), rgb(180, 106, 94); k = np.clip(.22 + .62 * macchie + .30 * creste - .16 * solchi, 0, 1)[..., None]; c = fondo * (1 - k) + vivo * k; k = np.clip(.55 * creste * (.4 + .8 * macchie), 0, .7)[..., None]; c = c * (1 - k) + chiaro * k; c *= (.88 + .24 * fine)[..., None]
    x = vene(n, n, 120, 26, False)[..., None] * .55; c = c * (1 - x) + rgb(70, 10, 18) * x; buio = B.liscio(v, .05, .85); c = c * (1 - buio)[..., None] + np.array([.0012, 0, 0]) * buio[..., None]
    alt = .0014 * creste - .0009 * solchi + .0012 * macchie + .00012 * fine; ru = np.clip((.30 + .22 * macchie) * (1 - buio) + buio, 0, 1); r = np.zeros((n, n, 3)); r[..., 1] = ru; r[..., 0] = 1.
    return (np.clip(srgb(np.clip(c, 0, 1)), 0, 1) * 255 + .5).astype(np.uint8), ((normale(alt * (1 - .6 * buio), .80, .55) * .5 + .5) * 255 + .5).clip(0, 255).astype(np.uint8), (r * 255 + .5).astype(np.uint8)


def texture(sopra, sotto, bozzo):
    """(colore sRGB, normali) in interi a 8 bit"""
    c1, n1 = gengiva(sopra, sotto, bozzo); c2, n2 = lingua(); c, n = np.r_[c1, c2], np.r_[n1, n2]; return (np.clip(srgb(np.clip(c, 0, 1)), 0, 1) * 255 + .5).astype(np.uint8), ((n * .5 + .5) * 255 + .5).clip(0, 255).astype(np.uint8)


UV_GENGIVA = lambda u, t: np.stack([.006 + .988 * np.asarray(u, float), (.008 + .984 * np.asarray(t, float)) * .5], -1)
UV_LINGUA = lambda u, v: np.stack([np.asarray(u, float), .5 + (.008 + .984 * np.asarray(v, float)) * .5], -1)


def bordi_del_modello(P, F, UV, mat, lato_b, linea_lab, linea_den, k=64):
    """i colori (lineari) che la pelle del modello ha accanto ai due bordi del taglio della gengiva, da destra a sinistra"""
    from PIL import Image
    from scipy.spatial import cKDTree
    import bocca as BO
    g = B.Glb(B.SORGENTE); i = next(i for i, x in enumerate(g.j['images']) if x['name'].endswith('colore')); t = np.asarray(Image.open(io.BytesIO(g.immagine(i)[0])).convert('RGB')); H = t.shape[0]; f = mat == 0; cen, u, l = P[F[f]].mean(1), UV[f].mean(1), lato_b[F[f]].mean(1); out = []
    for linea, k_ in ((linea_lab, l < 0), (linea_den, l > 0)): p = BO.ricampiona(P[linea], k); _, j = cKDTree(cen[k_]).query(p, k=6); x = u[k_][j.ravel()]; out.append(lineare(t[(x[:, 1] * H).astype(int).clip(0, H - 1), (x[:, 0] * H).astype(int).clip(0, H - 1)] / 255.).reshape(k, 6, 3).mean(1))
    return out


if __name__ == '__main__':
    from PIL import Image
    z = np.load(B.LAVORO + '/mesh.npz'); a, b = bordi_del_modello(z['P'], z['F'], z['UV'], z['mat'], z['x_lato_b'], z['l_lab'], z['l_den']); c, n = texture(a, b, z['l_bozzo']); d, e, _ = cavo(); Image.fromarray(np.vstack([np.hstack([c, n]), np.hstack([d, e])])).save(B.LAVORO + '/carne.png'); print('scritta', B.LAVORO + '/carne.png')
