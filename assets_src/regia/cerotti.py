"""I cerotti che lei ti mette a ogni presa («Ti rimette a posto», reparto regista): l'atlante coi disegni a pastello e le
nove strisce curve, posate sul dorso del guanto destro (una mesh per cerotto, si accendono una alla volta).

Uso: /home/user/tools/blender-venv/bin/python assets_src/regia/cerotti.py [atlante|mesh|mano]
Scrive in godot/assets/regia/: cerotti.png (2 colonne x 5 righe: pesce, stella, barchetta, cubo, agnellino, sole, cuore,
occhio aperto, occhio chiuso, bianco) e cerotti_guanto.glb (nodi cerotto_1..8, cerotto_8_chiuso, manica).
Con «mano»: cerotti_mano.glb per la mano vera della squadra mani (mano_destra.glb, posa di riposo dello scheletro) e
cerotti_mano.json, l'osso a cui sta attaccata ogni striscia. Se la mano cambia si rilancia; se serve si ritocca DOVE_MANO.
"""
import math
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(os.path.dirname(QUI))
USCITA = os.path.join(RADICE, 'godot', 'assets', 'regia')
W, H = 512, 204                       # un cerotto dell'atlante
COL, RIGHE = 2, 5
LUNGO, LARGO = 0.052, 0.0207          # m
# la mano vera: (verso le dita, verso il pollice) in m dal polso, e angolo dalle dita verso il pollice
DOVE_MANO = [(0.066, 0.006, 100), (0.034, 0.012, 38), (0.124, 0.046, 16), (0.010, -0.014, 82),
             (0.084, -0.024, 124), (0.060, 0.074, 52), (0.136, 0.020, 4), (0.041, -0.021, 96)]
MISURE_MANO = (0.046, 0.0183)
# (y, z) sul guanto visto da destra, in m dal centro del guanto, e angolo in gradi
DOVE = [(0.004, 0.012, 104), (-0.022, 0.044, -50), (0.082, 0.045, 2), (-0.050, -0.016, 60),
        (0.030, -0.030, 84), (0.012, 0.079, 6), (0.076, 0.016, -4), (0.000, 0.022, 8)]


def disegno(k, seme):
    """Il disegnino a pastello, trasparente, W x H."""
    sys.path.insert(0, os.path.join(RADICE, 'assets_src', 'scarabocchi'))
    from pastello import Pastello
    s = 2
    p = Pastello(W * s, H * s, seme, mm=1.0)
    cx, cy = W * s / 2, H * s / 2
    g = 21.0

    def L(a, b, c, larg=g, curva=0.0):
        p.linea((cx + a[0], cy + a[1]), (cx + b[0], cy + b[1]), c, larg, curva)

    def O(x, y, rx, ry, c, larg=g, giri=1.1):
        p.ovale(cx + x, cy + y, rx, ry, c, larg, giri)
    if k == 0:      # pesce
        O(-18, 0, 92, 56, 'azzurro')
        L((70, 0), (138, -56), 'azzurro'); L((138, -56), (136, 56), 'azzurro'); L((136, 56), (70, 4), 'azzurro')
        O(-62, -14, 7, 7, 'nero', 15); L((-86, 20), (-52, 24), 'nero', 11, 0.3)
        for x in (-8, 24):
            L((x, -28), (x, 30), 'azzurro', 12, -0.25)
    elif k == 1:    # stella di mare che sorride
        punte = [(math.sin(2 * math.pi * i / 10) * (92 if i % 2 == 0 else 40), -math.cos(2 * math.pi * i / 10) * (92 if i % 2 == 0 else 40)) for i in range(11)]
        for a, b in zip(punte, punte[1:]):
            L(a, b, 'arancio')
        O(-15, -8, 5, 5, 'nero', 11); O(17, -8, 5, 5, 'nero', 11); L((-18, 18), (20, 18), 'nero', 10, 0.35)
    elif k == 2:    # barchetta
        L((-96, 26), (96, 26), 'rosso'); L((-96, 26), (-58, 74), 'rosso'); L((96, 26), (58, 74), 'rosso'); L((-58, 74), (58, 74), 'rosso')
        L((0, 22), (0, -86), 'marrone', 14); L((6, -82), (70, 8), 'giallo'); L((70, 8), (6, 8), 'giallo')
        L((-150, 84), (150, 84), 'azzurro', 14, 0.05)
    elif k == 3:    # il bambino col cubo
        for a, b in [((-72, -74), (72, -70)), ((72, -70), (68, 74)), ((68, 74), (-74, 70)), ((-74, 70), (-72, -74))]:
            L(a, b, 'verde_acqua', 20)
        O(-28, -14, 7, 7, 'nero', 14); O(28, -12, 7, 7, 'nero', 14); L((-30, 26), (32, 26), 'nero', 13, 0.35)
        O(-46, 18, 8, 6, 'rosa', 12); O(48, 18, 8, 6, 'rosa', 12)
    elif k == 4:    # l'agnellino
        for a in np.linspace(0, 2 * math.pi, 9)[:-1]:
            O(math.cos(a) * 62, math.sin(a) * 42, 26, 24, 'rosa', 13)
        O(0, 4, 34, 30, 'nero', 26); O(0, 4, 14, 12, 'bianco', 22); O(1, 5, 5, 5, 'nero', 10)
        L((-64, -34), (-108, -8), 'nero', 20, 0.2); L((64, -34), (108, -8), 'nero', 20, -0.2)
    elif k == 5:    # il sole
        O(0, 0, 44, 42, 'giallo', 24); O(0, 0, 22, 20, 'giallo', 26)
        for a in np.linspace(0, 2 * math.pi, 10)[:-1]:
            L((math.cos(a) * 62, math.sin(a) * 58), (math.cos(a) * 98, math.sin(a) * 86), 'giallo')
    elif k == 6:    # il cuore
        pts = []
        for t in np.linspace(0, 2 * math.pi, 40):
            pts.append((cx + 5.6 * 16 * math.sin(t) ** 3, cy - 5.2 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) - 8))
        p.riempi(pts, 'rosso', 16, 17); p.tratto(pts, 'rosso', 18)
    elif k in (7, 8):  # il suo occhio, uno solo; e chiuso
        if k == 7:
            O(0, 0, 118, 66, 'rosa_forte', 18); O(0, 0, 44, 44, 'viola', 20); O(0, 0, 18, 18, 'nero', 26)
        else:
            L((-118, -6), (118, -6), 'rosa_forte', 20, 0.28)
        for i, x in enumerate((-92, -48, 0, 48, 92)):
            y0 = (-34 - 34 * (1 - (x / 100) ** 2)) if k == 7 else (18 + 34 * (1 - (x / 118) ** 2))
            v = -1 if k == 7 else 1
            L((x, y0), (x * 1.22, y0 + v * 30), 'rosa_forte', 13)
    im = p.finisci()
    # (un po' più grande della garza: lo ha disegnato un bambino)
    im = im.crop((int(W * s * 0.14), int(H * s * 0.14), int(W * s * 0.86), int(H * s * 0.86)))
    from PIL import Image
    if not isinstance(im, Image.Image):
        im = Image.fromarray(np.asarray(im).astype(np.uint8))
    return im.resize((W, H), Image.LANCZOS)


def atlante():
    from PIL import Image, ImageDraw, ImageFilter
    sys.path.insert(0, os.path.join(RADICE, 'assets_src', 'scarabocchi'))
    import pastello
    pastello.COLORI.update({'verde_acqua': (24, 168, 160), 'rosa_forte': (226, 60, 138)})
    foglio = Image.new('RGBA', (COL * W, RIGHE * H), (0, 0, 0, 0))
    rng = np.random.default_rng(24)
    # cerotti veri, da bambini: ognuno il suo colore chiaro, consumato
    fondi = [(250, 206, 84), (170, 220, 228), (243, 224, 190), (243, 224, 190), (196, 224, 184), (190, 214, 236), (246, 232, 214),
             (246, 214, 222), (246, 214, 222), (243, 224, 190)]
    for k in range(COL * RIGHE):
        n = 4
        m = Image.new('L', (W * n, H * n), 0)
        ImageDraw.Draw(m).rounded_rectangle([5 * n, 5 * n, (W - 5) * n, (H - 5) * n], radius=(H // 2 - 14) * n, fill=255)
        m = m.resize((W, H), Image.LANCZOS)
        base = np.ones((H, W, 3), np.float32) * np.array(fondi[k], np.float32)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        # la trama della plastichina, i forellini ai lati, la garza al centro che spinge
        trama = 4.0 * np.sin(xx * 0.75) * np.sin(yy * 0.75)
        base += trama[..., None]
        for cx in list(range(34, 142, 21)) + list(range(W - 34 - 105, W - 25, 21)):
            for cy in range(28, H - 20, 21):
                d = np.hypot(xx - cx, yy - cy)
                base *= (1 - 0.30 * np.clip(3.9 - d, 0, 1))[..., None]
        bordo = np.maximum(np.abs(xx - W / 2) - 112, np.abs(yy - H / 2) - 80)
        base *= (1 - 0.16 * np.exp(-(bordo / 3.5) ** 2))[..., None]
        base *= (1 + 0.05 * (bordo < 0))[..., None]
        # sporco ai bordi: è stato in tasca, e nell'acqua
        sporco = pastello.rumore((H, W), 40 + k, 40) * 0.6 + pastello.rumore((H, W), 80 + k, 9) * 0.4
        lontano = np.asarray(m.filter(ImageFilter.GaussianBlur(16)), np.float32) / 255
        base *= (1 - 0.42 * np.clip(1 - lontano, 0, 1) * (0.4 + sporco))[..., None]
        base *= (0.93 + 0.10 * sporco)[..., None]
        base += rng.normal(0, 1.6, base.shape)
        im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert('RGBA')
        if k < 9:
            d = disegno(k, 300 + k)
            im.alpha_composite(d)
        im.putalpha(m)
        foglio.paste(im, ((k % COL) * W, (k // COL) * H))
    os.makedirs(USCITA, exist_ok=True)
    # sotto il trasparente il colore del cerotto, non nero (i bordi nelle mipmap)
    a = np.asarray(foglio).copy()
    vuoto = a[..., 3] == 0
    a[vuoto, :3] = (238, 222, 200)
    Image.fromarray(a).save(os.path.join(USCITA, 'cerotti.png'), optimize=True)
    print('cerotti.png', foglio.size)


def impronte_luce():
    """Le impronte di storia_disegni come luce (la bava sotto i piedi): il decal non guarda la trasparenza."""
    from PIL import Image
    for n in ('sx', 'dx'):
        a = np.asarray(Image.open(os.path.join(RADICE, 'godot/assets/storia_disegni/impronta_%s.png' % n)).convert('RGBA'), np.float32) / 255
        v = (a[..., 3] ** 1.3) * 255
        Image.fromarray(np.dstack([v, v, v]).astype(np.uint8)).save(os.path.join(USCITA, 'impronta_%s_luce.png' % n))


def mesh(guanto, uscita, vera=False):
    import bpy
    from mathutils import Matrix, Vector
    from mathutils.bvhtree import BVHTree
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=guanto)
    mano = [o for o in bpy.data.objects if o.type == 'MESH' and (not vera or o.name.startswith('Guanto'))]
    posti, (LU, LA) = (DOVE_MANO, MISURE_MANO) if vera else (DOVE, (LUNGO, LARGO))
    vs, fs = [], []
    for o in mano:
        b = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        fs += [[b + i for i in p.vertices] for p in o.data.polygons]
    albero = BVHTree.FromPolygons(vs, fs)
    lo = Vector([min(v[i] for v in vs) for i in range(3)])
    hi = Vector([max(v[i] for v in vs) for i in range(3)])
    c = Vector() if vera else (lo + hi) / 2
    # dorso, dita, e il terzo asse (verso il pollice nella mano vera)
    DO, DI = (Vector((0, 0, 1)), Vector((0, 1, 0))) if vera else (Vector((1, 0, 0)), Vector((0, 1, 0)))
    TE = DO.cross(DI)

    def lancia(y, z):
        return albero.ray_cast(c + DI * y + TE * z + DO * 0.3, -DO)
    ossa = {}
    mat = bpy.data.materials.new('cerotto')
    fatti = []

    def cerotto(nome, k, y, z, gradi, strato):
        p, n, tri, _d = lancia(y, z)
        assert p is not None, nome
        # la normale media attorno, non quella di una piega
        media = Vector()
        for dy in (-0.01, 0, 0.01):
            for dz in (-0.006, 0, 0.006):
                q = lancia(y + dy, z + dz)
                if q[0] is not None:
                    media += q[1]
        n = media.normalized()
        a = math.radians(gradi)
        u = DI * math.cos(a) + TE * math.sin(a)
        if vera:
            o0 = mano[0]
            pesi = {}
            for vi in fs[tri]:
                for g in o0.data.vertices[vi].groups:
                    ng = o0.vertex_groups[g.group].name
                    pesi[ng] = pesi.get(ng, 0) + g.weight
            ossa[nome] = max(pesi, key=pesi.get)
        u = (u - n * u.dot(n)).normalized()
        v = n.cross(u)
        NU, NV = 22, 8
        punti, uv = [], []
        for j in range(NV + 1):
            for i in range(NU + 1):
                s, t = i / NU - 0.5, j / NV - 0.5
                su = p + u * s * LU + v * t * LA
                q = albero.ray_cast(su + n * 0.03, -n)
                if q[0] is None or (q[0] - su).length > 0.022:
                    q = albero.find_nearest(su - n * 0.008)
                    pos, nn = q[0], q[1].lerp(n, 0.3).normalized()
                else:
                    pos, nn = q[0], q[1].lerp(n, 0.5).normalized()
                garza = 0.0008 * max(0.0, 1 - (abs(s) / 0.22) ** 4) * max(0.0, 1 - (abs(t) / 0.42) ** 4)
                alza = 0.0009 * max(0.0, abs(s) - 0.42) / 0.08        # gli angoli si staccano appena
                punti.append(pos + nn * (0.0005 + 0.0004 * strato + garza + alza))
                cu, cv = k % COL, k // COL
                uv.append(((cu + (i / NU)) / COL, 1 - (cv + (1 - j / NV)) / RIGHE))
        # (liscia due volte: la striscia non segue ogni piega della stoffa)
        P = np.array([tuple(q) for q in punti]).reshape(NV + 1, NU + 1, 3)
        for _ in range(1):
            Q = P.copy()
            Q[1:-1, 1:-1] = 0.5 * P[1:-1, 1:-1] + 0.125 * (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:])
            P = 0.5 * P + 0.5 * Q
        facce = []
        for j in range(NV):
            for i in range(NU):
                q = j * (NU + 1) + i
                facce.append((q, q + 1, q + NU + 2, q + NU + 1))
        me = bpy.data.meshes.new(nome)
        me.from_pydata([tuple(x) for x in P.reshape(-1, 3)], [], facce)
        lay = me.uv_layers.new(name='UV')
        for li, l in enumerate(me.loops):
            lay.data[li].uv = uv[l.vertex_index]
        me.materials.append(mat)
        me.shade_smooth()
        me.update()
        if sum((f.normal.dot(n) for f in me.polygons)) < 0:
            me.flip_normals()
        o = bpy.data.objects.new(nome, me)
        bpy.context.collection.objects.link(o)
        fatti.append(o)

    for i, (y, z, g) in enumerate(posti):
        cerotto('cerotto_%d' % (i + 1), i, y, z, g, i)
    cerotto('cerotto_8_chiuso', 8, *posti[7], 7)
    if vera:
        esporta(fatti, uscita)
        import json
        with open(uscita.replace('.glb', '.json'), 'w') as f:
            json.dump(ossa, f, indent=1)
        print(ossa)
        return

    # la manica: cerata arancione, che esce dal polsino (oggi il guanto è mozzo)
    asse = Vector((0.10, -0.78, -0.63)).normalized()
    polso = Vector((c.x + 0.032, c.y - 0.088, c.z - 0.048))
    lat = asse.cross(Vector((1, 0, 0))).normalized()
    altro = asse.cross(lat)
    rng = np.random.default_rng(5)
    fasi = rng.uniform(0, 6.28, 6)
    NA, NL = 40, 46
    punti = []
    for j in range(NL + 1):
        l = j / NL
        for i in range(NA):
            a = 2 * math.pi * i / NA
            r = 0.030 + 0.030 * l ** 0.8
            pieghe = sum(math.sin(l * f * 9 + a * k + fasi[k]) * 0.0016 / (1 + 0.2 * k) for k, f in enumerate((3.1, 4.3, 5.9, 7.7, 9.1, 11.0)))
            r += pieghe * min(1.0, l * 6)
            if l < 0.05:
                r += 0.004                                   # l'orlo cucito
            punti.append(polso + asse * (l * 0.30) + lat * math.cos(a) * r + altro * math.sin(a) * r * 0.92)
    facce = [(j * NA + i, j * NA + (i + 1) % NA, (j + 1) * NA + (i + 1) % NA, (j + 1) * NA + i) for j in range(NL) for i in range(NA)]
    me = bpy.data.meshes.new('manica')
    me.from_pydata([tuple(q) for q in punti], [], facce)
    mm = bpy.data.materials.new('manica')
    mm.use_nodes = True
    b = mm.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (0.66, 0.16, 0.025, 1)
    b.inputs['Roughness'].default_value = 0.42
    me.materials.append(mm)
    me.shade_smooth()
    me.update()
    centro = polso + asse * 0.15
    if sum(f.normal.dot(f.center - centro - asse * (f.center - centro).dot(asse)) for f in me.polygons) < 0:
        me.flip_normals()
    o = bpy.data.objects.new('manica', me)
    bpy.context.collection.objects.link(o)
    fatti.append(o)
    esporta(fatti, uscita)


def esporta(fatti, uscita):
    import bpy
    bpy.ops.object.select_all(action='DESELECT')
    for o in fatti:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=uscita, use_selection=True, export_format='GLB', export_materials='EXPORT', export_image_format='NONE')
    print(os.path.basename(uscita), os.path.getsize(uscita) // 1024, 'KB')


if __name__ == '__main__':
    arg = sys.argv[1:]
    cosa = arg[0] if arg and not arg[0].startswith('--') else 'tutto'
    g = arg[arg.index('--guanto') + 1] if '--guanto' in arg else os.path.join(RADICE, 'godot/assets/models/zaino/guanto/guanto_destro.glb')
    u = arg[arg.index('--uscita') + 1] if '--uscita' in arg else os.path.join(USCITA, 'cerotti_guanto.glb')
    if cosa in ('tutto', 'atlante'):
        atlante()
        impronte_luce()
    if cosa in ('tutto', 'mesh'):
        mesh(g, u)
    if cosa in ('tutto', 'mano'):
        mesh(os.path.join(RADICE, 'godot/assets/models/corpo/mano_destra.glb'), os.path.join(USCITA, 'cerotti_mano.glb'), True)
