# Dipinge le mani del giocatore, texel per texel, dalle mappe di mani_cuoci.py: pelle livida e bagnata (nocche e
# polpastrelli arrossati, vene, grinze del cloro), il segno (tre giri di puntini a scaletta), il guanto di cotone sporco con
# le tre cuciture nere. Poi cuoce le normali. Niente immagini generate: solo misure sul modello.
# Uso: python tools/blender/mani_dipingi.py <mani.blend> <cartella mappe> <cartella uscita>
import bpy, sys, os, json
import numpy as np, cv2
BL, C, OUT = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BL); sc = bpy.context.scene
J = {k: np.array(v) for k, v in json.loads(sc['giunti']).items()}
load = lambda n: np.load(os.path.join(C, n + '.npy'))


def rumore(P, scala, seme=0):
    """Rumore a gradiente 3D, circa -1..1."""
    p = P * scala + np.array([17.3, 5.1, 9.7]) * (seme + 1); i = np.floor(p).astype(np.int64); f = p - i; u = f * f * f * (f * (f * 6 - 15) + 10)
    def g(d):
        q = i + d; h = (q[:, 0] * 374761393 + q[:, 1] * 668265263 + q[:, 2] * 2147483647 + seme * 1274126177) & 0xffffffff
        h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff; h ^= h >> 16
        a = (h & 1023) * (2 * np.pi / 1024); z = ((h >> 10) & 1023) / 511.5 - 1; r = np.sqrt(np.maximum(0, 1 - z * z)); v = f - d
        return (v[:, 0] * np.cos(a) + v[:, 1] * np.sin(a)) * r + v[:, 2] * z
    c = lambda x, y, z: g(np.array([x, y, z]))
    l = lambda a, b, t: a + (b - a) * t
    return 1.6 * l(l(l(c(0,0,0), c(1,0,0), u[:, 0]), l(c(0,1,0), c(1,1,0), u[:, 0]), u[:, 1]), l(l(c(0,0,1), c(1,0,1), u[:, 0]), l(c(0,1,1), c(1,1,1), u[:, 0]), u[:, 1]), u[:, 2])


def fbm(P, scala, ott=4, seme=0):
    return sum(rumore(P, scala * 2 ** k, seme + k) * 0.5 ** k for k in range(ott))


def celle(P, scala, seme=0):
    """Distanza fra il primo e il secondo centro di Voronoi: 0 sui solchi."""
    p = P * scala; i = np.floor(p).astype(np.int64); d1 = np.full(len(P), 9.0); d2 = d1.copy()
    for a in range(-1, 2):
        for b in range(-1, 2):
            for c in range(-1, 2):
                q = i + np.array([a, b, c]); h = (q[:, 0] * 73856093 ^ q[:, 1] * 19349663 ^ q[:, 2] * 83492791 ^ seme) & 0x7fffffff
                h = (h * 1103515245 + 12345) & 0x7fffffff; o = np.stack([(h & 1023), (h >> 10) & 1023, (h >> 20) & 1023], 1) / 1023.0
                d = np.linalg.norm(q + o - p, axis=1); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); d1 = np.where(m, d, d1)
    return d2 - d1


sm = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
gau = lambda d, r: np.exp(-(d / r) ** 2)
mix = lambda a, b, t: a + (np.asarray(b) - a) * np.clip(t, 0, 1)[:, None]


def segm(P, a, b):
    ab = b - a; t = np.clip((P - a) @ ab / (ab @ ab), 0, 1); return np.linalg.norm(P - a - t[:, None] * ab, axis=1), t


def spezzata(P, pts):
    d = np.full(len(P), 9.0); s = np.zeros(len(P)); L = 0; tot = sum(np.linalg.norm(np.subtract(pts[i + 1], pts[i])) for i in range(len(pts) - 1))
    for i in range(len(pts) - 1):
        a, b = np.array(pts[i], float), np.array(pts[i + 1], float); l = np.linalg.norm(b - a); q, t = segm(P, a, b); m = q < d
        d = np.where(m, q, d); s = np.where(m, (L + t * l) / tot, s); L += l
    return d, s


def immagine(M, vals, canali):
    A = np.zeros(M.shape + (canali,), np.float32); A[M] = vals if canali > 1 else vals[:, None]
    # riempie fuori dalle isole col vicino più prossimo, per le mipmap
    _, lab = cv2.distanceTransformWithLabels((~M).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    tab = np.zeros((lab.max() + 1, canali), np.float32); tab[lab[M]] = A[M]; return tab[lab]


def salva(nome, A, srgb=False):
    if srgb: A = np.where(A <= 0.0031308, A * 12.92, 1.055 * np.maximum(A, 0) ** (1 / 2.4) - 0.055)
    A = np.round(np.clip(A, 0, 1) * 255).astype(np.uint8)
    A = A[..., [2, 1, 0, 3]] if A.shape[-1] == 4 else A[..., ::-1]
    f = os.path.join(OUT, nome); cv2.imwrite(f, A, [cv2.IMWRITE_JPEG_QUALITY, 93] if f.endswith('jpg') else [cv2.IMWRITE_PNG_COMPRESSION, 9])


def dito_di(P):
    """Per ogni punto: dito più vicino, falange, quota nella falange, distanza dall'osso."""
    best = np.full(len(P), 9.0); fal = np.zeros(len(P), int); q = np.zeros(len(P)); chi = np.zeros(len(P), int)
    for c, k in enumerate(J):
        for i in range(3):
            d, t = segm(P, J[k][i], J[k][i + 1]); m = d < best; best = np.where(m, d, best); fal = np.where(m, i, fal); q = np.where(m, t, q); chi = np.where(m, c, chi)
    return chi, fal, q, best


def normali(ogg_alto, ogg, alto, nome, forza=1.0):
    """Cuoce la normale tangente del modello di gioco dal modello alto più l'altezza dipinta (in metri)."""
    im = bpy.data.images.new('h', alto.shape[1], alto.shape[0], float_buffer=True); im.colorspace_settings.name = 'Non-Color'
    A = np.ones(alto.shape + (4,), np.float32); A[..., :3] = (alto * 1000.0)[..., None]; im.pixels.foreach_set(A[::-1].ravel())
    m = bpy.data.materials.new('n'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']
    t = n.new('ShaderNodeTexImage'); t.image = im; t.interpolation = 'Cubic'
    bu = n.new('ShaderNodeBump'); bu.inputs['Distance'].default_value = 0.001; bu.inputs['Strength'].default_value = 1.0
    if 'Filter Width' in bu.inputs: bu.inputs['Filter Width'].default_value = 1.0
    l.new(t.outputs['Color'], bu.inputs['Height']); l.new(bu.outputs['Normal'], b.inputs['Normal'])
    m2 = bpy.data.materials.new('dest') if ogg_alto is not ogg else m
    m2.use_nodes = True; d = m2.node_tree.nodes.new('ShaderNodeTexImage'); d.image = bpy.data.images.new('nor', alto.shape[1], alto.shape[0], float_buffer=True); d.image.colorspace_settings.name = 'Non-Color'
    m2.node_tree.nodes.active = d
    ogg_alto.data.materials.clear(); ogg_alto.data.materials.append(m)
    if ogg_alto is not ogg: ogg.data.materials.clear(); ogg.data.materials.append(m2)
    for q in sc.objects:
        q.select_set(False)
        if q.type == 'MESH': q.hide_render = q not in (ogg, ogg_alto)
    for mo in ogg.modifiers: mo.show_render = mo.show_viewport = False
    ogg_alto.select_set(True); ogg.select_set(True); bpy.context.view_layer.objects.active = ogg
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 4; bk = sc.render.bake; bk.margin = 16
    bk.use_selected_to_active = ogg_alto is not ogg; bk.cage_extrusion = 0.0012; bk.max_ray_distance = 0.003
    bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT')
    N = np.zeros(alto.size * 4, np.float32); d.image.pixels.foreach_get(N); N = N.reshape(alto.shape + (4,))[::-1][..., :3]
    salva(nome, N)


def pelle():
    M = load('pelle_dentro'); P = load('pelle_pos')[M][:, :3].astype(np.float64); N = load('pelle_nor')[M][:, :3]; cav = load('pelle_cav')[M]; ao = load('pelle_ao')[M]
    chi, fal, q, dist = dito_di(P); dors = sm(-0.25, 0.45, N[:, 2]); palmo = 1 - dors
    nomi = list(J)
    # il dorso del pollice guarda di lato
    pol = chi == nomi.index('pollice'); dors = np.where(pol & (fal > 0), sm(-0.2, 0.5, N @ np.array([0.45, -0.55, 0.7])), dors); palmo = 1 - dors
    H = np.zeros(len(P))
    # --- colore: livida, fredda, di chi è rimasto in acqua troppo a lungo
    col = np.tile(np.array([0.470, 0.300, 0.228]), (len(P), 1))
    col = mix(col, [0.52, 0.315, 0.245], palmo * 0.7)
    col *= (1 + 0.10 * fbm(P, 38, 4, 1) + 0.05 * fbm(P, 190, 3, 5))[:, None]
    chiazze = sm(-0.15, 0.55, fbm(P, 55, 3, 11)); col = mix(col, [0.40, 0.200, 0.185], chiazze * 0.28)
    freddo = sm(-0.05, 0.6, fbm(P, 30, 3, 21)); col = mix(col, [0.36, 0.270, 0.255], freddo * 0.40)
    # arrossate: nocche, punte, bordi del palmo
    for k in J:
        for i, (r, f) in enumerate(((0.012, 0.42), (0.0085, 0.48), (0.0065, 0.30))):
            su = J[k][i] + np.array([0, 0, 0.007]) * (k != 'pollice')
            col = mix(col, [0.46, 0.165, 0.130], gau(np.linalg.norm(P - su, axis=1), r) * f * dors * (0.75 + 0.5 * rumore(P, 260, 31)))
        d, t = segm(P, J[k][2], J[k][3]); punta = sm(0.35, 1.0, t) * (d < 0.012)
        col = mix(col, [0.52, 0.205, 0.175], punta * 0.45)
    mc = [J[k][0] for k in ('indice', 'medio', 'anulare', 'mignolo')]
    for p in mc: col = mix(col, [0.50, 0.215, 0.175], gau(np.linalg.norm(P - p - [0, 0.004, -0.012], axis=1), 0.013) * palmo * 0.35)
    # vene del dorso e del polso, appena bluastre e in rilievo
    z = lambda x, y: (x, y, 0.02)
    vene = [[z(0.012, -0.09), z(0.010, -0.05), z(0.004, -0.018), z(0.002, 0.012), z(-0.004, 0.036), z(-0.003, 0.058)],
            [z(0.002, 0.012), z(0.012, 0.034), z(0.014, 0.060)], [z(-0.004, 0.036), z(-0.016, 0.050), z(-0.020, 0.068)],
            [z(-0.018, -0.07), z(-0.016, -0.03), z(-0.019, 0.006), z(-0.026, 0.030), z(-0.032, 0.052)], [z(-0.019, 0.006), z(-0.012, 0.022), z(-0.004, 0.036)],
            [z(0.030, 0.030), z(0.020, 0.012), z(0.010, -0.010), z(0.006, -0.030)]]
    Pw = P.copy(); Pw[:, 2] = 0.02; Pw[:, 0] += 0.0022 * rumore(P, 75, 41); Pw[:, 1] += 0.0022 * rumore(P, 75, 43)
    dv = np.min([spezzata(Pw, v)[0] for v in vene], 0); v = gau(dv, 0.0021) * sm(0.35, 0.85, N[:, 2]) * (0.55 + 0.45 * sm(-0.3, 0.4, rumore(P, 40, 47)))
    H += 0.00042 * v; col = mix(col, [0.270, 0.232, 0.245], gau(dv, 0.0026) * sm(0.35, 0.85, N[:, 2]) * 0.30)
    vp = [[(0.004, -0.13, 0), (0.002, -0.07, 0), (-0.003, -0.02, 0), (-0.001, 0.004, 0)], [(-0.012, -0.12, 0), (-0.009, -0.05, 0), (-0.012, -0.012, 0)], [(0.016, -0.11, 0), (0.013, -0.045, 0), (0.017, -0.008, 0)]]
    Pw[:, 2] = 0; dv = np.min([spezzata(Pw, v)[0] for v in vp], 0); col = mix(col, [0.285, 0.240, 0.275], gau(dv, 0.0022) * sm(0.3, 0.8, -N[:, 2]) * sm(0.012, -0.012, P[:, 1]) * 0.42)
    # pieghe e solchi veri del modello: più scuri e più rossi; le creste più chiare
    solco = np.clip((0.503 - cav) / 0.03, 0, 1); cresta = np.clip((cav - 0.506) / 0.02, 0, 1)
    col = mix(col, [0.27, 0.105, 0.085], solco * 0.62); col *= (1 + 0.10 * cresta)[:, None]
    # unghie: dagli insiemi di facce (la sagoma è già nel modello), qui solo il colore
    Uv = load('pelle_unghie')[M]; lun = np.zeros(len(P))
    for k in J:
        d, t = segm(P, J[k][2], J[k][3] + (J[k][3] - J[k][2]) * 0.2); lun = np.where(chi == nomi.index(k), t, lun)
    ung = Uv; col = mix(col, [0.50, 0.275, 0.245], ung * 0.85)
    for k in J:
        qui = (chi == nomi.index(k)) & (Uv > 0.5)
        if qui.sum():
            a, b = np.percentile(lun[qui], [3, 97]); u = (lun - a) / (b - a); w = Uv * (chi == nomi.index(k))
            col = mix(col, [0.60, 0.50, 0.42], sm(0.82, 0.90, u) * w * 0.85); col = mix(col, [0.58, 0.40, 0.36], sm(0.24, 0.10, u) * w * 0.6)
            sporco = sm(0.86, 1.0, u) * w * sm(-0.2, 0.4, rumore(P, 700, 51)); col = mix(col, [0.12, 0.085, 0.06], sporco * 0.6)
    # grana della pelle: losanghe sul dorso, più fini sul palmo
    c1 = celle(P + 0.0004 * np.stack([rumore(P, 500, s) for s in (61, 62, 63)], 1), 780, 3); c2 = celle(P, 1500, 8)
    grana = (sm(0.0, 0.32, c1) - 0.8) * 0.000050 * dors + (sm(0, 0.35, c2) - 0.8) * 0.000028
    H += grana * (1 - ung); col *= (1 - 0.10 * (1 - sm(0.0, 0.25, c1)) * dors * (1 - ung))[:, None]
    # grinze dell'acqua sui polpastrelli: creste lunghe quanto la falange, storte
    G = np.zeros(len(P))
    for k in J:
        a, b = J[k][2], J[k][3]; ax = (b - a) / np.linalg.norm(b - a); lat = np.cross(ax, [0, 0, 1.0] if k != 'pollice' else [0.45, -0.55, 0.7]); lat /= np.linalg.norm(lat)
        d, t = segm(P, a, b); s = (P - a) @ lat; l = (P - a) @ ax
        w = s + 0.0016 * rumore(np.stack([l * 1.0, s, s * 0 + 0.01 * nomi.index(k)], 1), 210, 71) + 0.0007 * rumore(P, 520, 73)
        on = np.abs(np.mod(w / 0.00235 + 0.35 * rumore(P, 130, 75), 1.0) - 0.5) * 2
        zona = sm(0.05, 0.45, t) * (d < 0.0125) * palmo * sm(-0.55, 0.05, rumore(P, 150, 77) + 0.35)
        G = np.maximum(G, zona * (1 - sm(0.0, 0.55, on)))
    H -= 0.00036 * G; col = mix(col, [0.35, 0.155, 0.13], G * 0.42)
    molle = np.zeros(len(P))
    for k in J:
        d, t = segm(P, J[k][2], J[k][3]); molle = np.maximum(molle, sm(0.1, 0.6, t) * (d < 0.0125) * palmo)
    col = mix(col, [0.60, 0.425, 0.355], molle * (1 - G) * 0.45)       # la pelle macerata sbianca
    # peli e lentiggini: pochissimi punti
    len_ = sm(0.62, 0.74, rumore(P, 420, 81)) * dors * (P[:, 1] < 0.09); col = mix(col, [0.30, 0.155, 0.10], len_ * 0.5)
    # --- il segno: una frustata che sale a elica, stringe al polso e finisce sul dorso
    yb = np.linspace(P[:, 1].min() + 0.006, 0.06, 43); cx = np.array([[P[abs(P[:, 1] - y) < 0.004][:, a].min() + P[abs(P[:, 1] - y) < 0.004][:, a].max() for a in (0, 2)] for y in yb]) / 2
    X, Z = np.interp(P[:, 1], yb, cx[:, 0]), np.interp(P[:, 1], yb, cx[:, 1]); phi = np.arctan2(P[:, 2] - Z, P[:, 0] - X) / (2 * np.pi)
    giri = 3.32; lung = np.zeros(len(P)); lat = np.full(len(P), 9.0); g_ = np.zeros(len(P))
    for k in range(-1, 5):
        g = k + phi; yc = -0.094 + 0.0285 * g + 0.012 * sm(2.55, 3.4, g) + 0.0016 * np.sin(g * 9.1) + 0.001 * np.sin(g * 23)
        ok = (g > 0) & (g < giri); d = np.where(ok, P[:, 1] - yc, 9.0); m = np.abs(d) < np.abs(lat); lat = np.where(m, d, lat); g_ = np.where(m, g, g_)
    s = g_ * 0.172; largo = 0.0058 * (0.45 + 0.55 * np.sin(np.clip(g_ / giri, 0, 1) * np.pi) ** 0.5); ll = lat / largo
    passo = 0.0058; punti = np.zeros(len(P)); bordo = np.zeros(len(P))
    for fila, sf in ((-0.62, 0.0), (0.0, 0.5), (0.62, 0.0)):
        u = s / passo + sf; c = np.floor(u); rr = 0.00105 + 0.00040 * np.sin(c * 12.9898 + fila * 7) ; jx = 0.10 * np.sin(c * 78.2 + fila * 3)
        r = np.hypot((u - c - 0.5 - jx) * passo, (ll - fila - 0.08 * np.sin(c * 37.7)) * largo); ok = np.abs(ll) < 1.8; c_ok = np.sin(c * 91.7 + fila * 11) > -0.93
        punti = np.maximum(punti, sm(rr + 0.00022, rr - 0.00022, r) * ok * c_ok * (0.75 if fila == 0 else 1.0)); bordo = np.maximum(bordo, gau(np.maximum(r - rr, 0), 0.0011) * ok * c_ok)
    fine = sm(0, 0.12, g_) * sm(giri, giri - 0.18, g_); punti *= fine; bordo *= fine; alone = gau(ll, 1.15) * fine
    col = mix(col, [0.47, 0.150, 0.150], alone * 0.42 * (0.7 + 0.5 * rumore(P, 300, 91))); col = mix(col, [0.42, 0.075, 0.110], bordo * 0.55); col = mix(col, [0.60, 0.250, 0.290], punti * 0.7)
    H += 0.00030 * alone + 0.00022 * bordo - 0.00012 * punti
    # --- maschere: puntini, corsa della luce (dal braccio alle dita), carne sottile, ossa
    corsa = np.clip((P[:, 1] + 0.10) / 0.28, 0, 1)
    sott = np.zeros(len(P)); ossa = np.zeros(len(P))
    for k in J:
        for i in range(3):
            d, t = segm(P, J[k][i], J[k][i + 1]); larg = 0.0032 + 0.0020 * (2 * np.abs(t - 0.5)) ** 3
            # distanza vista di piatto: la mano è sul vetro e la luce le passa attraverso
            a, b = J[k][i][:2], J[k][i + 1][:2]; ab = b - a; t2 = np.clip((P[:, :2] - a) @ ab / (ab @ ab), 0.03, 0.97); d2 = np.linalg.norm(P[:, :2] - a - t2[:, None] * ab, axis=1)
            vic = d < 0.022; ossa = np.maximum(ossa, sm(larg + 0.0014, larg - 0.0010, d2) * vic * (0.92 if i else 0.75)); sott = np.maximum(sott, (d < 0.0135) * (0.62 + 0.38 * (i + t) / 3))
        if k != 'pollice':
            base = np.array([J[k][0][0] * 0.32, 0.018, 0]); mt = J[k][0]; ab = (mt - base)[:2]; t2 = np.clip((P[:, :2] - base[:2]) @ ab / (ab @ ab), 0, 0.96); d2 = np.linalg.norm(P[:, :2] - base[:2] - t2[:, None] * ab, axis=1)
            ossa = np.maximum(ossa, sm(0.0050, 0.0026, d2 - 0.0012 * (2 * np.abs(t2 - 0.5)) ** 3) * 0.6)
    ret = 0.45 * sm(0.04, 0.075, P[:, 1]); sott = np.maximum(sott, ret); sott = np.maximum(sott, 0.16)
    A = immagine(M, np.stack([punti, corsa, sott, ossa], 1), 4); A[..., 2] = cv2.GaussianBlur(A[..., 2], (0, 0), 14); A[..., 3] = cv2.GaussianBlur(A[..., 3], (0, 0), 4); salva('pelle_segno.png', A)
    salva('pelle_colore.jpg', immagine(M, np.clip(col, 0.02, 0.8), 3), True)
    ruv = 0.46 + 0.05 * fbm(P, 90, 3, 95) + 0.05 * dors - 0.17 * ung - 0.05 * molle + 0.05 * punti + 0.04 * (1 - sm(0.0, 0.25, c1))
    salva('pelle_orm.jpg', immagine(M, np.stack([0.35 + 0.65 * ao, ruv, np.clip(solco + G * 0.6, 0, 1)], 1), 3))
    Hh = immagine(M, H, 1)[..., 0]; normali(bpy.data.objects['ManoSinistraAlta'], bpy.data.objects['ManoSinistra'], Hh, 'pelle_normali.png')


def guanto():
    M = load('guanto_dentro'); P = load('guanto_pos')[M][:, :3].astype(np.float64) * [-1, 1, 1]; N = load('guanto_nor')[M][:, :3] * [-1, 1, 1]; ao = load('guanto_ao')[M]; cav = load('guanto_cav')[M]
    chi, fal, q, dist = dito_di(P); dors = sm(-0.2, 0.4, N[:, 2])
    H = np.zeros(len(P)); col = np.tile(np.array([0.66, 0.635, 0.575]), (len(P), 1))
    col *= (1 + 0.06 * fbm(P, 40, 4, 3))[:, None]
    # grinze della stoffa: ad anello alle giunture, lunghe sul dorso e al polso
    for k in J:
        for i in range(3):
            ax = (J[k][i + 1] - J[k][i]); ax /= np.linalg.norm(ax); l = (P - J[k][i]) @ ax; d = np.linalg.norm(P - J[k][i], axis=1)
            # due o tre pieghe vere per giuntura, storte e di forza diversa, più marcate sul palmo
            for c, (off, f) in enumerate(((0.0, 1.0), (0.0052, 0.62), (-0.0048, 0.7))):
                w = l - off + 0.0016 * rumore(P, 110, 5 + i * 3 + c) + 0.0012 * rumore(P, 45, 6 + c)
                H -= 0.00075 * f * gau(w, 0.00085) * gau(d, 0.0165) * (1 if i else 0.5) * (0.35 + 0.65 * (1 - dors)) * sm(-0.7, 0.2, rumore(P, 90, 60 + c))
                H += 0.00035 * f * gau(np.abs(w) - 0.0023, 0.0016) * gau(d, 0.0165) * (1 if i else 0.5)
    # pieghe lunghe e morbide, tirate dalle nocche al polso
    H += 0.00125 * rumore(P * [1.0, 0.33, 0.6] + 0.004 * np.stack([rumore(P, 28, s) for s in (71, 72, 73)], 1), 62, 15) + 0.00042 * rumore(P * [1, 0.5, 1], 120, 17)
    pol = sm(0.004, -0.018, P[:, 1]); an = np.arctan2(P[:, 2], P[:, 0]); H += pol * 0.00055 * np.sin(an * 26 + 1.8 * rumore(P, 60, 19))      # l'arricciatura del polso
    # cuciture: i tre baffi neri sul dorso, e quella chiara lungo i fianchi delle dita
    nocche = [J[k][0] for k in ('indice', 'medio', 'anulare', 'mignolo')]; baffo = np.zeros(len(P)); corda = np.zeros(len(P))
    for i in range(3):
        fine = (nocche[i] + nocche[i + 1]) / 2 + [0, -0.006, 0]; ini = np.array([fine[0] * 0.62 + 0.001, 0.026 + 0.003 * (i == 1), 0]); m_ = (fine + ini) / 2 + [0.0015 * (1 - i), 0, 0]
        Pp = P.copy(); Pp[:, 2] = 0; d, s = spezzata(Pp, [np.array([*((1 - w) ** 2 * ini + 2 * w * (1 - w) * (m_ * 2 - (ini + fine) / 2) + w * w * fine)[:2], 0]) for w in np.linspace(0, 1, 9)]); largo = 0.00165 * (0.35 + 0.65 * np.sin(np.clip(s, 0.02, 0.98) * np.pi) ** 0.5)
        su = sm(0.3, 0.7, N[:, 2]); baffo = np.maximum(baffo, sm(largo + 0.0003, largo - 0.0003, d) * su); corda = np.maximum(corda, gau(d, largo * 1.5) * su)
        punto = np.abs(np.mod(s * 11 + 0.0, 1) - 0.5) * 2; H -= 0.00035 * gau(punto, 0.22) * gau(d, largo * 1.6) * su
    H += 0.00105 * corda
    for k in J:
        for i in range(3):
            ax = J[k][i + 1] - J[k][i]; ax /= np.linalg.norm(ax); nn = np.array([0, 0, 1.0]) if k != 'pollice' else np.array([0.45, -0.55, 0.7]); nn = nn - ax * (nn @ ax); nn /= np.linalg.norm(nn)
            r = P - J[k][i]; h = r @ nn; d, t = segm(P, J[k][i], J[k][i + 1]); vic = (d < 0.021) & (chi == list(J).index(k)) & (fal == i) & ((i > 0) | (t > 0.45))
            c = gau(np.abs(h + 0.0005), 0.0008) * vic; H += -0.0005 * c + 0.00030 * gau(np.abs(np.abs(h + 0.0005) - 0.0021), 0.0011) * vic; col = mix(col, [0.36, 0.33, 0.27], c * 0.5)
    # trama
    tr = np.sin(P[:, 0] * 2 * np.pi / 0.00085 + 1.2 * rumore(P, 300, 23)) * np.sin(P[:, 1] * 2 * np.pi / 0.00085) ; H += 0.000060 * tr + 0.00003 * rumore(P, 1800, 25)
    # lo sporco: palmo e punte, macchie d'acqua con l'orlo, ruggine dell'impugnatura
    punta = np.zeros(len(P))
    for k in J:
        d, t = segm(P, J[k][2], J[k][3]); punta = np.maximum(punta, sm(0.1, 0.95, t) * (d < 0.017))
    sp = sm(0.05, 0.75, 0.42 * (1 - dors) + 0.50 * punta + 0.42 * fbm(P, 45, 4, 27)); col = mix(col, [0.30, 0.265, 0.205], sp * 0.72)
    ac = fbm(P, 22, 3, 33); orlo = gau(ac - 0.18, 0.035) + 0.7 * gau(ac + 0.22, 0.03); col = mix(col, [0.37, 0.31, 0.22], orlo * 0.20)
    ru = sm(0.35, 0.7, fbm(P, 70, 4, 37) + 0.25 * (1 - dors)); col = mix(col, [0.33, 0.150, 0.070], ru * 0.22)
    gr = sm(0.42, 0.6, fbm(P, 160, 3, 39)); col = mix(col, [0.17, 0.155, 0.135], gr * 0.28)
    solco = np.clip(-H / 0.0011, 0, 1); col = mix(col, col * 0.55, solco * 0.75)
    col = mix(col, [0.018, 0.017, 0.018], baffo * 0.95)
    # l'orlo arrotolato
    ruv = 0.88 - 0.10 * sp - 0.12 * baffo + 0.03 * tr
    aoo = (0.3 + 0.7 * ao) * (1 - 0.35 * solco)
    salva('guanto_colore.jpg', immagine(M, np.clip(col, 0.01, 0.72), 3), True); salva('guanto_orm.jpg', immagine(M, np.stack([aoo, ruv, solco], 1), 3))
    Hh = immagine(M, H, 1)[..., 0]; g = bpy.data.objects['GuantoDestro']; normali(g, g, Hh, 'guanto_normali.png')


for q in (sys.argv[4].split(',') if len(sys.argv) > 4 else ('pelle', 'guanto')): globals()[q]()
print('dipinte')
