"""Il kit «ferro, carta, stoffa» degli interni (docs/visione/reparti/interni.md, intervento 1).
Ferro: ordinate, fasciame bombato fra un'ordinata e l'altra, correnti, cavi, tubi, coibente, oblò, cassetta del naspo.
Carta: boiserie, corrimano d'ottone, carta da parati (gonfia, strappata, a strisce che pendono), cornice, conchiglie.
Lo chiama ambienti1_build.py; i materiali pelle_* li mette Godot (addons/grafica/interni/, scripts/interni/kit_interni.gd).

Colore dei vertici: R strappo della carta (0,5 = bordo) o, sul ferro, quanto il punto è in fondo a un angolo;
G muffa; B ruggine; A quanto la carta respira (o quanto la striscia dondola).
Coordinate di ambienti1_build.py: x est, y nord, z in alto, metri. Un muro è descritto da una Parete: la funzione
p(u, d, z) porta (lungo il muro, distanza dal muro verso la stanza, quota) nel mondo."""
import math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
import ambienti1_lib as L

PASSO = 1.25
MAT = {}
CAVITA = (0.0, 0.0, 0.0, 0.0)


def materiale(nome, colore):
    """Un materiale senza texture che esporta il colore dei vertici: in Godot prende lo shader dal nome."""
    if nome in MAT and MAT[nome].name in bpy.data.materials:
        return MAT[nome]
    m = bpy.data.materials.new(nome); m.use_nodes = True
    nt = m.node_tree
    a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'
    mix.inputs[0].default_value = 1.0
    mix.inputs[7].default_value = (*colore, 1)
    nt.links.new(a.outputs[0], mix.inputs[6])
    nt.links.new(mix.outputs[2], nt.nodes['Principled BSDF'].inputs['Base Color'])
    MAT[nome] = m
    return m


COLORI = {'pelle_ferro': (0.5, 0.52, 0.45), 'pelle_ferro_piatto': (0.5, 0.52, 0.45), 'pelle_carta': (0.75, 0.68, 0.55), 'pelle_legno': (0.2, 0.09, 0.04),
          'pelle_cornice': (0.6, 0.57, 0.48), 'pelle_ottone': (0.6, 0.42, 0.18), 'pelle_cavo': (0.03, 0.03, 0.03),
          'pelle_coibente': (0.5, 0.48, 0.42), 'pelle_lana': (0.5, 0.36, 0.12), 'pelle_rosso': (0.4, 0.03, 0.02),
          'pelle_tela': (0.55, 0.5, 0.4), 'oblo_mare': (0.02, 0.1, 0.15), 'pelle_vetro': (0.6, 0.65, 0.62),
          'stoffa_spugna': (0.85, 0.84, 0.8), 'stoffa_terra': (0.5, 0.48, 0.44), 'stoffa_coperta': (0.12, 0.2, 0.22), 'pelle_moquette': (0.2, 0.05, 0.05), 'pelle_soffitto': (0.6, 0.58, 0.5),
          'pelle_carta_cabine': (0.7, 0.55, 0.4), 'pelle_nero': (0.004, 0.004, 0.005), 'pelle_verde': (0.1, 0.3, 0.28), 'pelle_verde_chiaro': (0.5, 0.62, 0.55), 'pelle_crema': (0.65, 0.58, 0.42), 'pelle_ocra': (0.4, 0.24, 0.1),
          'specchio_appannato': (0.6, 0.6, 0.55), 'tenda_doccia': (0.7, 0.72, 0.68), 'plastica_rossa': (0.6, 0.05, 0.04), 'plastica_gialla': (0.75, 0.5, 0.06),
          'plastica_arancio': (0.8, 0.28, 0.04), 'tazza_turchese': (0.1, 0.6, 0.58), 'tazza_rossa': (0.6, 0.06, 0.05), 'tazza_verde': (0.15, 0.45, 0.15),
          'tazza_viola': (0.35, 0.15, 0.5), 'tazza_blu': (0.08, 0.18, 0.55), 'latta_lanterna': (0.5, 0.45, 0.35), 'lampadina_lanterna': (1.0, 0.8, 0.5),
          'vetrocemento': (0.7, 0.8, 0.8), 'paralume': (0.9, 0.7, 0.45), 'ceramica': (0.8, 0.8, 0.76), 'pelle_specchio': (0.5, 0.5, 0.5), 'conchiglia_vetro': (0.8, 0.6, 0.35), 'conchiglia_vetro_spento': (0.6, 0.55, 0.45)}


class Parete:
    """lato S: muro a y=k, la stanza verso +y; N: verso -y; W: muro a x=k, stanza verso +x; E: verso -x."""

    def __init__(self, lato, k):
        self.lato, self.k = lato, k

    def p(self, u, d, z):
        s = self.lato
        if s == 'S':
            return Vector((u, self.k + d, z))
        if s == 'N':
            return Vector((u, self.k - d, z))
        if s == 'W':
            return Vector((self.k + d, u, z))
        return Vector((self.k - d, u, z))

    def specchia(self):
        """Vero se (u, d, z) è una terna sinistra: le facce vanno girate."""
        return self.lato in 'SE'


class Mucchio:
    """Raccoglie i pezzi per materiale e alla fine ne fa un oggetto solo."""

    def __init__(self, nome):
        self.nome = nome
        self.v, self.f, self.uv, self.c, self.m, self.liscio = [], [], [], [], [], []
        self.mats = []

    def _m(self, nome):
        if nome not in self.mats:
            self.mats.append(nome)
        return self.mats.index(nome)

    def pezzo(self, mat, verts, facce, uvs=None, col=CAVITA, scala_uv=1.0, liscio=True):
        """verts: Vector nel mondo; facce: indici; uvs: per vertice (u, v) in metri, o None = scatola."""
        b = len(self.v); mi = self._m(mat)
        self.v += [tuple(p) for p in verts]
        cf = col if callable(col) else (lambda p: col)
        self.c += [cf(Vector(p)) for p in verts]
        for f in facce:
            self.f.append([b + i for i in f]); self.m.append(mi); self.liscio.append(liscio)
            if uvs is not None:
                self.uv.append([uvs[i] for i in f])
            else:
                ps = [Vector(verts[i]) for i in f]
                n = Vector((0, 0, 0))
                for i in range(1, len(ps) - 1):
                    n += (ps[i] - ps[0]).cross(ps[i + 1] - ps[0])
                ax = max(range(3), key=lambda i: abs(n[i]))
                e = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[ax]
                self.uv.append([(p[e[0]] / scala_uv, p[e[1]] / scala_uv) for p in ps])

    # --- forme nel mondo
    def scatola(self, mat, lo, hi, smusso=0.0, col=CAVITA, trasf=None):
        # (insieme: calcolati uno dopo l'altro, coi capi invertiti lo spessore veniva zero sui muri nord ed est)
        lo, hi = Vector([min(a, b) for a, b in zip(lo, hi)]), Vector([max(a, b) for a, b in zip(lo, hi)])
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        d = hi - lo; c = (lo + hi) / 2
        for v in bm.verts:
            v.co = Vector((v.co.x * d.x, v.co.y * d.y, v.co.z * d.z)) + c
        if smusso > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(smusso, min(d) * 0.45), segments=1, affect='EDGES', profile=0.5)
        self._bm(mat, bm, col, trasf)

    def _bm(self, mat, bm, col, trasf=None, liscio=True, uvs=None):
        bm.verts.ensure_lookup_table(); bm.verts.index_update()
        if trasf is not None:
            bm.transform(trasf)
            if trasf.determinant() < 0:
                bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
        self.pezzo(mat, [v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], None, col, liscio=liscio)
        bm.free()

    def parete_scatola(self, mat, par, u0, u1, d0, d1, z0, z1, smusso=0.0, col=CAVITA):
        self.scatola(mat, par.p(u0, d0, z0), par.p(u1, d1, z1), smusso, col)

    def cilindro(self, mat, a, b, r, seg=16, col=CAVITA, r2=None, tappi=True):
        a, b = Vector(a), Vector(b); d = b - a
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=tappi, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
        self._bm(mat, bm, col, Matrix.Translation((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4())

    def tubo(self, mat, punti, r, seg=10, col=CAVITA, curva=0, tappi=True):
        """Tubo lungo una spezzata; curva > 0: Catmull-Rom con quel numero di passi per tratto."""
        P = [Vector(p) for p in punti]
        if curva and len(P) > 2:
            Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
            out = []
            for i in range(1, len(Q) - 2):
                for k in range(curva):
                    t = k / curva
                    a, b, c, d = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]
                    out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
            P = out + [P[-1]]
        n = len(P); vs, fs, uv = [], [], []
        t0 = (P[1] - P[0]).normalized()
        u = t0.orthogonal().normalized(); lung = 0.0
        for i in range(n):
            t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
            u = (u - t * u.dot(t)).normalized(); w = t.cross(u)
            if i:
                lung += (P[i] - P[i - 1]).length
            for k in range(seg + 1):
                a = 2 * math.pi * k / seg
                vs.append(P[i] + (u * math.cos(a) + w * math.sin(a)) * r); uv.append((k / seg * 2 * math.pi * r, lung))
        for i in range(n - 1):
            for k in range(seg):
                a = i * (seg + 1) + k
                fs.append([a, a + 1, a + seg + 2, a + seg + 1])
        self.pezzo(mat, vs, fs, uv, col)
        if tappi:
            for i, verso in ((0, -1), (n - 1, 1)):
                an = [vs[i * (seg + 1) + k] for k in range(seg)]
                self.pezzo(mat, an, [list(range(seg)) if verso > 0 else list(reversed(range(seg)))], None, col, liscio=False)

    def griglia(self, mat, fn, nu, nv, fuv, col=CAVITA, gira=False, salta=None):
        """fn(s, t) -> punto, s e t da 0 a 1; fuv(s, t) -> uv."""
        vs = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
        uv = [fuv(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
        fs = []
        for j in range(nv):
            for i in range(nu):
                if salta and salta((i + 0.5) / nu, (j + 0.5) / nv):
                    continue
                a = j * (nu + 1) + i
                f = [a, a + 1, a + nu + 2, a + nu + 1]
                fs.append(f[::-1] if gira else f)
        self.pezzo(mat, vs, fs, uv, col)

    def tornito(self, mat, centro, asse, profilo, seg=48, col=CAVITA, chiuso=False):
        """Solido di rotazione: profilo [(raggio, lungo l'asse)]."""
        c, ax = Vector(centro), Vector(asse).normalized()
        u = ax.orthogonal().normalized(); w = ax.cross(u)
        vs, uv, fs = [], [], []
        m = len(profilo)
        for k in range(seg + 1):
            a = 2 * math.pi * k / seg
            for j, (r, h) in enumerate(profilo):
                vs.append(c + ax * h + (u * math.cos(a) + w * math.sin(a)) * r); uv.append((a * 0.25, j * 0.03))
        for k in range(seg):
            for j in range(m - 1 + (1 if chiuso else 0)):
                j2 = (j + 1) % m
                fs.append([k * m + j, (k + 1) * m + j, (k + 1) * m + j2, k * m + j2])
        self.pezzo(mat, vs, fs, uv, col)

    def profilo(self, mat, par, u0, u1, punti, col=CAVITA, passo=0.6, tappi=True):
        """Una modanatura: il profilo [(d, z)] tirato lungo il muro da u0 a u1."""
        n = max(1, round((u1 - u0) / passo)); m = len(punti)
        vs = [par.p(u0 + (u1 - u0) * i / n, d, z) for i in range(n + 1) for d, z in punti]
        s = [0.0]
        for i in range(1, m):
            s.append(s[-1] + math.dist(punti[i], punti[i - 1]))
        uv = [(u0 + (u1 - u0) * i / n, punti[0][1] + s[j]) for i in range(n + 1) for j in range(m)]
        fs = []
        for i in range(n):
            for j in range(m - 1):
                f = [i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1]
                fs.append(f)
        # il profilo va dal basso verso l'alto: la faccia guarda la stanza
        if par.specchia():
            fs = [f[::-1] for f in fs]
        self.pezzo(mat, vs, fs, uv, col)
        if tappi:
            for i, gira in ((0, False), (n, True)):
                t = [vs[i * m + j] for j in range(m)] + [par.p(u0 if i == 0 else u1, 0, punti[-1][1]), par.p(u0 if i == 0 else u1, 0, punti[0][1])]
                f = list(range(m + 2))
                self.pezzo(mat, t, [f[::-1] if gira else f], None, col, liscio=False)

    def rivetto(self, mat, p, n, r=0.011, col=CAVITA):
        n = Vector(n).normalized(); u = n.orthogonal().normalized(); w = n.cross(u); p = Vector(p)
        vs = [p + (u * math.cos(k * math.pi / 3) + w * math.sin(k * math.pi / 3)) * r for k in range(6)]
        vs += [p + n * r * 0.45 + (u * math.cos(k * math.pi / 3) + w * math.sin(k * math.pi / 3)) * r * 0.62 for k in range(6)]
        fs = [[k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k] for k in range(6)] + [[6, 7, 8, 9, 10, 11]]
        self.pezzo(mat, vs, fs, None, col)

    def oggetto(self, angolo=38):
        me = bpy.data.meshes.new(self.nome)
        me.from_pydata(self.v, [], self.f)
        for n in self.mats:
            me.materials.append(materiale(n, COLORI[n]))
        me.polygons.foreach_set('material_index', self.m)
        me.polygons.foreach_set('use_smooth', self.liscio)
        uv = me.uv_layers.new(name='UVMap'); piatti = [q for f in self.uv for p in f for q in p]
        uv.data.foreach_set('uv', piatti)
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        at.data.foreach_set('color', [q for c in self.c for q in c])
        me.color_attributes.active_color = at
        me.update()
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=list(bm.edges))
        bm.to_mesh(me); bm.free()
        me.set_sharp_from_angle(angle=math.radians(angolo))
        ob = bpy.data.objects.new(self.nome, me); L._link(ob)
        ob['kit'] = True
        print('kit', self.nome, 'triangoli', sum(len(p.vertices) - 2 for p in me.polygons))
        return ob


def rum(x, y, z=0.0):
    return noise.noise(Vector((x, y, z)))


# =====================================================================================
# FERRO
# =====================================================================================
def ordinata(K, par, u, z1, prof, seme, corrente=True, mezza=0.06):
    """Un'ordinata a T: anima verso il fasciame e piattabanda larga 12 cm a filo della stanza, con le squadre in alto e
    in basso e le bullonature."""
    r = random.Random(seme)
    rg = r.uniform(0.1, 0.45)
    col = lambda p: (0.0, 0.1, rg * (1.4 if p.z < 0.35 or p.z > z1 - 0.3 else 0.6), 0)
    K.parete_scatola('pelle_ferro', par, u - 0.006, u + 0.006, -prof, -0.010, 0, z1, 0.0, col)
    K.parete_scatola('pelle_ferro', par, u - mezza, u + mezza, -0.014, 0.0, 0, z1, 0.004, col)
    for sg in (-1, 1):
        # squadre (fazzoletti) contro il pavimento e il cielino
        for (za, zb) in ((0.0, 0.20), (z1, z1 - 0.24)):
            t = 0.012; w = 0.20
            vs = [par.p(u, -prof + 0.01, za), par.p(u + sg * w, -prof + 0.01, za), par.p(u, -prof + 0.01, zb)]
            vs += [par.p(u, -prof + 0.01 + t + 0.02, za), par.p(u + sg * w, -prof + 0.01 + t + 0.02, za), par.p(u, -prof + 0.03 + t, zb)]
            K.pezzo('pelle_ferro', vs, [[3, 4, 5], [5, 4, 3], [1, 2, 5, 4], [4, 5, 2, 1]], None, col, liscio=False)
    z = 0.12
    nn = par.p(0, 1, 0) - par.p(0, 0, 0)
    while z < z1 - 0.1:
        for sg in (-1, 1):
            K.rivetto('pelle_ferro', par.p(u + sg * mezza * 0.58, 0.0, z + (0.0 if sg > 0 else 0.0)), nn, 0.0095, (0, 0, min(1, rg + r.uniform(-0.1, 0.35)), 0))
        z += 0.165


def fasciame(K, par, u0, u1, z1, prof, seme, ruggine=0.25, muffa=0.15, bomba=0.022, correnti=(0.42, 0.92, 1.42, 1.98), mat='pelle_ferro'):
    """Il fasciame in fondo alla nicchia: ogni riquadro fra i correnti è bombato verso dentro (il mare lo spinge)."""
    r = random.Random(seme)
    q = [0.0] + list(correnti) + [z1]
    w = u1 - u0
    nu, nv = 12, 26

    def spinta(s, z):
        for a, b in zip(q, q[1:]):
            if a <= z <= b:
                t = (z - a) / (b - a)
                return math.sin(math.pi * s) ** 0.8 * math.sin(math.pi * t) ** 0.8
        return 0.0

    def fn(s, t):
        z = z1 * t; u = u0 + w * s
        am = 0.5 + 0.8 * abs(rum(u * 0.7, z * 0.9, seme))
        return par.p(u, -prof + bomba * am * spinta(s, z) + 0.004 * rum(u * 3, z * 3, seme + 5), z)

    def col(p):
        u = p.x if par.lato in 'NS' else p.y
        s = min(max((u - u0) / w, 0), 1); z = p.z
        ang = 1 - min(1, min(s, 1 - s) * w / 0.16, max(z, 0.0) / 0.14, max(z1 - z, 0) / 0.2)
        n = rum(u * 1.7, z * 1.1, seme + 9)
        rg = ruggine + 0.45 * max(0, n) + 0.35 * ang + (0.35 if z < 0.2 else 0)
        for c in correnti:
            rg += 0.25 * max(0, 1 - abs(z - c + 0.03) / 0.07)
        return (max(0, ang), max(0, min(1, muffa + 0.5 * rum(u * 1.1, z * 1.3, seme + 21) + (0.3 if z < 0.5 else 0))), max(0, min(1, rg)), 0)
    K.griglia(mat, fn, nu, nv, lambda s, t: (u0 + w * s, z1 * t), col, gira=par.specchia())
    for c in correnti:
        # corrente a bulbo: piatto sottile con il bordo ingrossato
        K.parete_scatola('pelle_ferro', par, u0, u1, -prof, -prof + 0.085, c - 0.005, c + 0.005, 0, (0.3, 0.2, 0.55, 0))
        K.parete_scatola('pelle_ferro', par, u0, u1, -prof + 0.072, -prof + 0.094, c - 0.014, c + 0.008, 0.005, (0.1, 0.1, 0.45, 0))


def cavi(K, par, u0, u1, passi, z, d, seme, quanti=5):
    """Un fascio di cavi che passa nelle ordinate e fa la pancia fra una e l'altra, con le fascette."""
    r = random.Random(seme)
    n = round((u1 - u0) / passi)
    for k in range(quanti):
        rag = r.choice([0.008, 0.011, 0.014, 0.017])
        dz = (k - quanti / 2) * 0.028 + r.uniform(-0.004, 0.004); dd = r.uniform(-0.02, 0.02)
        P = []
        for i in range(n + 1):
            u = u0 + (u1 - u0) * i / n
            P.append(par.p(u, d + dd, z + dz))
            if i < n:
                giu = r.uniform(0.01, 0.075)
                P.append(par.p(u + passi * 0.5, d + dd + r.uniform(-0.015, 0.015), z + dz - giu))
        K.tubo('pelle_cavo', P, rag, 8, curva=4)
    for i in range(1, n):
        u = u0 + (u1 - u0) * i / n
        K.parete_scatola('pelle_ferro', par, u - 0.075, u + 0.075, d - 0.05, d + 0.045, z - quanti * 0.017 - 0.03, z - quanti * 0.017 - 0.022, 0, (0, 0, 0.5, 0))


def oblo(K, par, u, z, prof, r=0.225, scuro=None):
    """L'oblò d'ottone: cornice bullonata, battente con tre galletti, vetro (materiale oblo_mare)."""
    n = par.p(0, 1, 0) - par.p(0, 0, 0)
    c = par.p(u, -prof, z)
    # fazzoletto di rinforzo saldato sul fasciame
    K.tornito('pelle_ferro', c, n, [(r + 0.135, 0.0), (r + 0.135, 0.028), (r + 0.125, 0.034), (r + 0.05, 0.034)], 56, (0.0, 0.2, 0.6, 0))
    K.tornito('pelle_ottone', c, n, [(r + 0.088, 0.030), (r + 0.088, 0.050), (r + 0.080, 0.058), (r + 0.050, 0.060), (r + 0.046, 0.082),
                                     (r + 0.036, 0.092), (r + 0.014, 0.092), (r + 0.002, 0.080), (r - 0.004, 0.044)], 64, (0, 0.2, 0.15, 0))
    vs = [c + n * 0.046] + [c + n * 0.046 + (par.p(math.cos(a), 0, math.sin(a)) - par.p(0, 0, 0)) * (r + 0.004) for a in [2 * math.pi * k / 48 for k in range(48)]]
    uv = [(0.5, 0.5)] + [(0.5 + 0.5 * math.cos(2 * math.pi * k / 48), 0.5 + 0.5 * math.sin(2 * math.pi * k / 48)) for k in range(48)]
    fs = [[0, 1 + k, 1 + (k + 1) % 48] for k in range(48)]
    if par.specchia():
        fs = [f[::-1] for f in fs]
    K.pezzo('oblo_mare', vs, fs, uv)
    for k in range(12):
        a = 2 * math.pi * (k + 0.5) / 12
        K.rivetto('pelle_ottone', par.p(u + math.cos(a) * (r + 0.068), -prof + 0.059, z + math.sin(a) * (r + 0.068)), n, 0.012, (0, 0.3, 0.2, 0))
    for a in (math.radians(-35), math.radians(145), math.radians(250)):
        # galletto: perno a cerniera e dado a farfalla
        q = lambda rr, dd, la=0.0: par.p(u + math.cos(a) * rr - math.sin(a) * la, -prof + dd, z + math.sin(a) * rr + math.cos(a) * la)
        K.cilindro('pelle_ottone', q(r + 0.062, 0.05), q(r + 0.062, 0.128), 0.010, 12)
        K.cilindro('pelle_ottone', q(r + 0.062, 0.098), q(r + 0.062, 0.118), 0.021, 14)
        for sg in (-1, 1):
            K.cilindro('pelle_ottone', q(r + 0.062, 0.108, sg * 0.012), q(r + 0.062, 0.122, sg * 0.046), 0.009, 10, r2=0.006)
    if scuro:
        # controportello di ferro girato di lato, sulla sua cerniera
        a = math.radians(scuro)
        cc = par.p(u + math.cos(a) * (2 * r + 0.10), -prof + 0.055, z + math.sin(a) * (2 * r + 0.10))
        K.tornito('pelle_ferro', cc, n, [(0.0, 0.034), (r * 0.55, 0.030), (r - 0.01, 0.014), (r + 0.02, 0.014), (r + 0.028, 0.004), (r + 0.02, -0.004), (0.0, -0.004)], 44, (0.0, 0.15, 0.6, 0))
        K.cilindro('pelle_ottone', par.p(u + math.cos(a) * (r + 0.05) - math.sin(a) * 0.05, -prof + 0.06, z + math.sin(a) * (r + 0.05) + math.cos(a) * 0.05),
                   par.p(u + math.cos(a) * (r + 0.05) + math.sin(a) * 0.05, -prof + 0.06, z + math.sin(a) * (r + 0.05) - math.cos(a) * 0.05), 0.014, 12)


def coibente(K, par, u0, u1, z0, z1, prof, seme, strappo=0.55):
    """Materassino coibente trapuntato sul fasciame, squarciato: un lembo pende e si vede la lana."""
    sq = u0 + (u1 - u0) * strappo
    def fn(s, t):
        u = u0 + (u1 - u0) * s; z = z0 + (z1 - z0) * t
        a = abs(math.sin(math.pi * (u - u0) / 0.29)) * abs(math.sin(math.pi * (z - z0) / 0.27))
        b = min(1, min(s, 1 - s) * 14, min(t, 1 - t) * 14)
        return par.p(u, -prof + 0.022 + b * (0.022 + 0.048 * a ** 0.55 + 0.008 * rum(u * 9, z * 9, seme)), z)

    def buco(s, t):
        u = u0 + (u1 - u0) * s; z = z0 + (z1 - z0) * t
        k = (z1 - z) / (z1 - z0)
        return abs(u - sq + 0.05 * rum(z * 5, seme)) < 0.17 * math.sin(math.pi * min(1, max(0, k * 1.25 - 0.1))) + 0.02 * rum(z * 14, seme + 3) and 0.08 < k < 0.86
    K.griglia('pelle_coibente', fn, 44, 52, lambda s, t: (u0 + (u1 - u0) * s, z0 + (z1 - z0) * t), lambda p: (0, max(0, 0.5 - p.z * 0.2), 0.2, 0), gira=par.specchia(), salta=buco)
    # la lana sotto lo squarcio
    def lana(s, t):
        u = sq + (s - 0.5) * 0.42; z = z0 + (z1 - z0) * (0.12 + 0.82 * t)
        return par.p(u, -prof + 0.026 + 0.030 * abs(rum(u * 15, z * 11, seme + 2)) + 0.02 * abs(rum(u * 40, z * 34, seme)), z)
    K.griglia('pelle_lana', lana, 26, 56, lambda s, t: (s * 0.42, t), gira=par.specchia())
    # il lembo che pende, arrotolato
    def lembo(s, t):
        w = 0.24 * (1 - 0.35 * t)
        u = sq - 0.15 + (s - 0.5) * w - 0.03 * t
        z = z0 + (z1 - z0) * 0.42 - 0.34 * t
        d = -prof + 0.10 + 0.075 * math.sin(math.pi * min(1, t * 1.15)) + 0.02 * math.sin(6 * s + 3 * t) * t
        return par.p(u, d, z)
    K.griglia('pelle_coibente', lembo, 8, 12, lambda s, t: (s * 0.24, t * 0.34), (0, 0.4, 0.2, 0), gira=not par.specchia())
    K.griglia('pelle_lana', lambda s, t: lembo(s, t) - (par.p(0, 1, 0) - par.p(0, 0, 0)) * 0.006, 8, 12, lambda s, t: (s * 0.24, t * 0.34), gira=par.specchia())


def impianti(K, par, u0, u1, z1, prof, seme, rosso=True):
    """Tubi verticali che scendono dal cielino e finiscono nel fondo della nicchia, con flange e staffe."""
    r = random.Random(seme)
    m = (u0 + u1) / 2
    for k, (du, rag, mat) in enumerate([(-0.30, 0.045, 'pelle_ferro'), (-0.14, 0.028, 'pelle_ferro'), (0.27, 0.034, 'pelle_rosso' if rosso else 'pelle_ferro')]):
        u = m + du; d = -prof + 0.145
        K.tubo(mat, [par.p(u, d, 0.0), par.p(u, d, z1)], rag, 18, lambda p: (0, 0.2, 0.4 + 0.3 * (p.z < 0.3), 0))
        for z in (0.02, 0.62 + 0.13 * k, 1.66 + 0.1 * k, z1 - 0.02):
            K.cilindro(mat, par.p(u, d, z - 0.012), par.p(u, d, z + 0.012), rag * 1.75, 18, (0, 0.1, 0.6, 0))
            for j in range(6):
                a = j * math.pi / 3
                K.cilindro('pelle_ferro', par.p(u + math.cos(a) * rag * 1.4, d + math.sin(a) * rag * 1.4, z - 0.022), par.p(u + math.cos(a) * rag * 1.4, d + math.sin(a) * rag * 1.4, z + 0.022), 0.006, 6, (0, 0, 0.9, 0))
        for z in (1.12, 2.12):
            K.parete_scatola('pelle_ferro', par, u - rag - 0.03, u + rag + 0.03, -prof, d + rag + 0.006, z - 0.015, z + 0.015, 0.003, (0, 0, 0.6, 0))


def volantino(K, c, n, R, mat='pelle_rosso', razze=5):
    c, n = Vector(c), Vector(n).normalized(); u = n.orthogonal().normalized(); w = n.cross(u)
    P = [c + (u * math.cos(2 * math.pi * k / 32) + w * math.sin(2 * math.pi * k / 32)) * R for k in range(33)]
    K.tubo(mat, P, R * 0.085, 10, (0, 0, 0.5, 0), tappi=False)
    for k in range(razze):
        a = 2 * math.pi * k / razze
        K.cilindro(mat, c - n * R * 0.12, c + (u * math.cos(a) + w * math.sin(a)) * R, R * 0.055, 8, (0, 0, 0.4, 0))
    K.cilindro(mat, c - n * R * 0.25, c + n * R * 0.12, R * 0.17, 14, (0, 0, 0.4, 0))


def valvola(K, par, u, z, prof):
    """Una valvola in linea su un tubo orizzontale che entra nelle due ordinate."""
    d = -prof + 0.13
    n = par.p(0, 1, 0) - par.p(0, 0, 0)
    K.cilindro('pelle_ferro', par.p(u, d, z), par.p(u, d + 0.10, z), 0.045, 18, (0, 0, 0.5, 0), r2=0.03)
    for sg in (-1, 1):
        K.cilindro('pelle_ferro', par.p(u + sg * 0.085, d, z), par.p(u + sg * 0.115, d, z), 0.085, 22, (0, 0, 0.6, 0))
        K.cilindro('pelle_ferro', par.p(u, d, z), par.p(u + sg * 0.09, d, z), 0.062, 20, (0, 0, 0.5, 0), r2=0.048)
    K.cilindro('pelle_ottone', par.p(u, d + 0.08, z), par.p(u, -0.03, z), 0.012, 12)
    volantino(K, par.p(u, -0.035, z), n, 0.115)


def naspo(K, par, u, z0, z1, prof):
    """La cassetta del naspo incassata nella nicchia: ferro rosso, vetro, la manichetta arrotolata e la lancia d'ottone."""
    w = 0.31; d1 = -0.012; d0 = -prof + 0.05
    n = par.p(0, 1, 0) - par.p(0, 0, 0)
    col = (0, 0.1, 0.35, 0)
    K.parete_scatola('pelle_rosso', par, u - w, u + w, d0, d0 + 0.006, z0, z1, 0, col)
    for a, b, za, zb in ((u - w, u - w + 0.012, z0, z1), (u + w - 0.012, u + w, z0, z1), (u - w, u + w, z0, z0 + 0.012), (u - w, u + w, z1 - 0.012, z1)):
        K.parete_scatola('pelle_rosso', par, a, b, d0, d1 - 0.012, za, zb, 0, col)
    for a, b, za, zb in ((u - w, u - w + 0.05, z0, z1), (u + w - 0.05, u + w, z0, z1), (u - w, u + w, z0, z0 + 0.05), (u - w, u + w, z1 - 0.05, z1)):
        K.parete_scatola('pelle_rosso', par, a, b, d1 - 0.018, d1, za, zb, 0.004, col)
    K.parete_scatola('pelle_vetro', par, u - w + 0.045, u + w - 0.045, d1 - 0.010, d1 - 0.007, z0 + 0.045, z1 - 0.045)
    # le mensole che la tengono al fasciame
    for z in (z0 + 0.06, z1 - 0.06):
        K.parete_scatola('pelle_ferro', par, u - w - 0.02, u + w + 0.02, -prof, d0, z - 0.02, z + 0.02, 0.003, (0, 0, 0.6, 0))
    zc = (z0 + z1) / 2 + 0.03
    R = 0.055
    while R < 0.215:
        P = [par.p(u + math.cos(2 * math.pi * k / 36) * R, d0 + 0.055, zc + math.sin(2 * math.pi * k / 36) * R) for k in range(37)]
        K.tubo('pelle_tela', P, 0.0125, 8, (0, 0.3, 0, 0), tappi=False)
        R += 0.0235
    K.tornito('pelle_rosso', par.p(u, d0 + 0.006, zc), n, [(0.0, 0.078), (0.045, 0.078), (0.045, 0.03), (0.225, 0.028), (0.225, 0.022), (0.03, 0.02), (0.03, 0.0)], 36, col)
    K.cilindro('pelle_ottone', par.p(u + 0.17, d0 + 0.09, z0 + 0.10), par.p(u - 0.10, d0 + 0.09, z0 + 0.07), 0.012, 14, r2=0.022)
    for du in (0.11, -0.04):      # le due mollette che reggono la lancia
        K.parete_scatola('pelle_ferro', par, u + du - 0.006, u + du + 0.006, d0, d0 + 0.10, z0 + 0.074, z0 + 0.090, 0, col)
    K.cilindro('pelle_ottone', par.p(u + w - 0.03, d1, zc - 0.02), par.p(u + w - 0.03, d1 + 0.012, zc - 0.02), 0.014, 14)


def baglio(K, x, y0, y1, h, seme):
    """Il baglio sotto il ponte, in linea con l'ordinata: anima e piattabanda, con le squadre verso i muri."""
    r = random.Random(seme); rg = r.uniform(0.2, 0.5)
    col = lambda p: (0, 0.2, rg + 0.3 * max(0, rum(p.x, p.y * 2, seme)), 0)
    K.scatola('pelle_ferro', (x - 0.006, y0, h - 0.17), (x + 0.006, y1, h), 0, col)
    K.scatola('pelle_ferro', (x - 0.05, y0, h - 0.182), (x + 0.05, y1, h - 0.168), 0.004, col)


def scafo_sud(K, par, u_fine, h, prof, moduli, seme=0):
    """La fila delle nicchie: moduli = [(u0, u1, tipo, argomento)]."""
    for i, (u0, u1, tipo, arg) in enumerate(moduli):
        s = seme + i * 7 + 1
        corr = (0.42, 0.92, 1.42, 1.98)
        if tipo == 'oblo':
            corr = (0.42, 0.92, 1.98)
        fasciame(K, par, u0, u1, h, prof, s, ruggine={'ruggine': 0.5, 'cieco': 0.3}.get(tipo, 0.22), muffa=0.2, correnti=corr)
        if tipo == 'oblo':
            oblo(K, par, arg[0], 1.52, prof, scuro=arg[1])
        elif tipo == 'coibente':
            coibente(K, par, u0 + 0.05, u1 - 0.05, 0.97, 1.93, prof, s)
        elif tipo == 'impianti':
            impianti(K, par, u0, u1, h, prof, s)
        elif tipo == 'valvole':
            z = 1.18
            K.tubo('pelle_ferro', [par.p(u0, -prof + 0.13, z), par.p(u1, -prof + 0.13, z)], 0.048, 20, (0, 0.1, 0.45, 0))
            valvola(K, par, arg, z, prof)
            K.tubo('pelle_ferro', [par.p(u0, -prof + 0.12, 0.66), par.p(u1, -prof + 0.12, 0.66)], 0.03, 16, (0, 0.1, 0.55, 0))
        elif tipo == 'naspo':
            naspo(K, par, arg, 0.90, 1.50, prof)
            K.tubo('pelle_rosso', [par.p(arg + 0.42, -prof + 0.10, h), par.p(arg + 0.42, -prof + 0.10, 1.02), par.p(arg + 0.30, -prof + 0.10, 1.02)], 0.026, 16, (0, 0, 0.35, 0))
        # il fondo della nicchia: la gattaiola col labbro (il trincarino), dove ristagna l'acqua
        K.parete_scatola('pelle_ferro', par, u0, u1, -prof, 0.0, -0.05, 0.004, 0, (0.3, 0.5, 0.8, 0))
        K.parete_scatola('pelle_ferro', par, u0, u1, -0.012, 0.0, 0.0, 0.055, 0.003, (0.0, 0.3, 0.75, 0))


# =====================================================================================
# CARTA
# =====================================================================================
def boiserie(K, par, u0, u1, seme, passo=0.625, alto=0.95, mancanti=(), storti=()):
    """Zoccolo di legno lucido a specchiature: plinto, traverse, montanti ogni 62,5 cm, pannelli a cuscino, cimasa."""
    r = random.Random(seme)
    col = lambda p: (0, 0.25 + 0.4 * max(0, rum(p.x * 1.3, p.y * 1.3 + p.z, seme)), 0, 0)
    n = max(1, round((u1 - u0) / passo)); w = (u1 - u0) / n
    K.profilo('pelle_legno', par, u0, u1, [(0.034, 0.0), (0.034, 0.115), (0.030, 0.128), (0.024, 0.134), (0.020, 0.150)], col)
    K.parete_scatola('pelle_legno', par, u0, u1, 0.0, 0.024, 0.14, 0.235, 0.004, col)
    K.parete_scatola('pelle_legno', par, u0, u1, 0.0, 0.024, 0.795, 0.900, 0.004, col)
    K.profilo('pelle_legno', par, u0, u1, [(0.018, 0.893), (0.030, 0.897), (0.036, 0.908), (0.036, 0.920), (0.050, 0.930), (0.054, 0.940), (0.050, 0.950), (0.0, 0.952)], col)
    for i in range(n + 1):
        c = u0 + w * i
        a, b = max(u0, c - 0.042), min(u1, c + 0.042)
        K.parete_scatola('pelle_legno', par, a, b, 0.0, 0.0245, 0.225, 0.805, 0.004, col)
    for i in range(n):
        if i in mancanti:
            continue
        a, b = u0 + w * i + 0.042, u0 + w * (i + 1) - 0.042
        za, zb = 0.235, 0.795
        # cuscino: bordo sottile, smusso largo, piano centrale
        an = [(-0.006, 0.006), (0.012, 0.004), (0.055, 0.019), (0.060, 0.021)]
        gonf = r.uniform(0.0, 0.010)
        storto = i in storti
        def q(u, d, z):
            if storto:
                k = (z - za) / (zb - za)
                return par.p(u, d + 0.050 * k, z - 0.010)
            return par.p(u, d, z)
        vs, fs = [], []
        for m, d in an:
            vs += [q(a + m, d, za + m), q(b - m, d, za + m), q(b - m, d, zb - m), q(a + m, d, zb - m)]
        for k in range(len(an) - 1):
            for j in range(4):
                fs.append([k * 4 + j, k * 4 + (j + 1) % 4, (k + 1) * 4 + (j + 1) % 4, (k + 1) * 4 + j])
        vs.append(q((a + b) / 2, an[-1][1] + gonf, (za + zb) / 2 - 0.05)); c = len(vs) - 1; k = (len(an) - 1) * 4
        fs += [[k + j, k + (j + 1) % 4, c] for j in range(4)]
        if par.specchia():
            fs = [f[::-1] for f in fs]
        K.pezzo('pelle_legno', vs, fs, None, col)


def corrimano(K, par, u0, u1, z=1.05, d=0.078, passo=1.25, cadente=None):
    """Corrimano d'ottone con le borchie; cadente = (ua, ub): quel tratto ha perso un attacco e pende."""
    tratti = [(u0, u1)]
    if cadente:
        tratti = [(u0, cadente[0]), (cadente[1], u1)]
        a, b = cadente
        K.tubo('pelle_ottone', [par.p(a, d, z), par.p(a + 0.03, d, z - 0.002), par.p((a + b) / 2, d - 0.006, z - 0.13), par.p(b - 0.05, d - 0.012, z - 0.26)], 0.019, 16, (0, 0.2, 0.2, 0), curva=6)
    for a, b in tratti:
        K.tubo('pelle_ottone', [par.p(a, d, z), par.p(b, d, z)], 0.019, 16, (0, 0.2, 0.1, 0))
        n = max(1, round((b - a) / passo)); w = (b - a) / n
        for i in range(n + 1):
            u = min(max(a + w * i, a + 0.06), b - 0.06)
            K.tubo('pelle_ottone', [par.p(u, 0.0, z - 0.055), par.p(u, d * 0.6, z - 0.052), par.p(u, d, z - 0.012)], 0.0085, 10, (0, 0.2, 0.2, 0), curva=5)
            nn = par.p(0, 1, 0) - par.p(0, 0, 0)
            K.tornito('pelle_ottone', par.p(u, 0.0, z - 0.055), nn, [(0.032, 0.0), (0.032, 0.004), (0.026, 0.009), (0.0, 0.012)], 24, (0, 0.2, 0.2, 0))
        for u, s in ((a, -1), (b, 1)):
            K.tornito('pelle_ottone', par.p(u, d, z), par.p(s, 0, 0) - par.p(0, 0, 0), [(0.019, -0.004), (0.026, 0.0), (0.028, 0.010), (0.018, 0.022), (0.0, 0.026)], 20)


def carta(K, par, u0, u1, z0, z1, strappo, muffa, gonfio, d0=0.008, cella=0.05, seme=0, mat='pelle_carta'):
    """La carta da parati: una pelle a 8 mm dal ferro. strappo(u, z) oltre 0,5 = non c'è più; gonfio(u, z) in metri."""
    nu, nv = max(1, round((u1 - u0) / cella)), max(1, round((z1 - z0) / cella))
    def fn(s, t):
        u, z = u0 + (u1 - u0) * s, z0 + (z1 - z0) * t
        b = min(1, min(t, 1 - t) * (z1 - z0) / 0.12)
        k = strappo(u, z)
        alza = max(0, 1 - abs(k - 0.45) / 0.22) * 0.020     # vicino allo strappo la carta si alza
        return par.p(u, d0 + (gonfio(u, z) + alza) * b, z)
    def col(p):
        u = p.x if par.lato in 'NS' else p.y
        d = abs((p.y if par.lato in 'NS' else p.x) - par.k)
        return (max(0, min(1, strappo(u, p.z))), max(0, min(1, muffa(u, p.z))), 0, max(0, min(1, (d - d0) / 0.035)))
    K.griglia(mat, fn, nu, nv, lambda s, t: ((u0 + (u1 - u0) * s), (z0 + (z1 - z0) * t)), col, gira=par.specchia(),
              salta=lambda s, t: min(strappo(u0 + (u1 - u0) * s + a, z0 + (z1 - z0) * t + b) for a in (-cella, 0, cella) for b in (-cella, 0, cella)) > 0.80)


def striscia(K, par, u, largo, z_att, lung, seme, fuori=0.07, dall_alto=False):
    """Una striscia staccata. Di solito ha ceduto dall'alto: è ancora attaccata in basso (z_att, il fondo dello strappo), si
    piega in fuori e pende davanti alla carta sana, col rovescio in vista. dall_alto: attaccata in cima, pende dritta
    col disegno in vista e il ricciolo in fondo. A = quanto dondola."""
    r = random.Random(seme)
    nv = max(14, int(lung / 0.022)); nu = 8
    passo = lung / nv
    P = []
    if dall_alto:
        d, z, a = 0.012, z_att, math.radians(-88)
        for k in range(nv + 1):
            P.append((d, z)); s = k * passo
            if s < lung - 0.17:
                a += (math.radians(-84 + 5 * math.sin(s * 9 + seme)) - a) * 0.3
            else:
                a += passo / 0.030
            d = max(0.012, min(d + math.cos(a) * passo, fuori + 0.02)); z += math.sin(a) * passo
    else:
        # l'orlo: sale appena, gira su un raggio di 2,5 cm e ricade
        d, z, a = 0.010, z_att - 0.02, math.radians(88)
        for k in range(nv + 1):
            P.append((d, z)); s = k * passo
            if s < 0.03:
                a = math.radians(80)
            elif a > math.radians(-86) and s < lung - 0.15:
                a -= passo / 0.027
            elif s >= lung - 0.13:
                a -= passo / 0.030          # la punta si arrotola verso il muro
            else:
                a += (math.radians(-93 + 6 * math.sin(s * 8 + seme)) - a) * 0.25
            d = max(0.014, min(d + math.cos(a) * passo, fuori + 0.02)); z += math.sin(a) * passo
    tw = r.uniform(-0.3, 0.3)
    def fn(s, t):
        j = min(nv, round(t * nv)); dd, zz = P[j]
        punta = 0.62 if dall_alto else 0.45
        w = largo * (1 - punta * t ** 1.6) * (1 + 0.16 * rum(t * 7, seme))
        uu = u + (s - 0.5) * w + tw * t * t * lung * 0.22 + 0.018 * rum(t * 5, seme + 4)
        zz += (s - 0.5) * tw * 0.10 * math.sin(math.pi * min(1, t * 3))      # la piega non è mai dritta
        pancia = 0.016 * math.cos((s - 0.5) * math.pi) * math.sin(math.pi * t) + (s - 0.5) * tw * 0.07 * t
        return par.p(uu, max(0.011, dd + pancia), zz)
    base = len(K.v)
    # le uv restano quelle del punto della carta da cui la striscia viene
    fuv = (lambda s, t: (u + (s - 0.5) * largo, z_att - t * lung)) if dall_alto else (lambda s, t: (u + (s - 0.5) * largo, z_att + t * lung))
    K.griglia('pelle_carta', fn, nu, nv, fuv, (0, 0, 0, 0), gira=par.specchia() != dall_alto)
    for j in range(nv + 1):
        for i in range(nu + 1):
            t = j / nv
            bordo = 0.52 if (i in (0, nu) or j == nv) else (0.30 if i in (1, nu - 1) else 0.0)
            K.c[base + j * (nu + 1) + i] = (bordo if t > 0.04 else 0.0, 0.25 + 0.3 * abs(rum(t * 4, i, seme)), 0.75 if dall_alto else 1.0, min(1, 0.03 + t * 1.2))


def cornice(K, par, u0, u1, z=2.26):
    K.profilo('pelle_cornice', par, u0, u1, [(0.0, z - 0.03), (0.012, z - 0.03), (0.016, z - 0.015), (0.022, z), (0.040, z + 0.022), (0.062, z + 0.034), (0.072, z + 0.050),
                                             (0.072, z + 0.066), (0.078, z + 0.070), (0.078, z + 0.082), (0.0, z + 0.084)], (0, 0.3, 0, 0))


def rivestimento_porta(K, par, a, b, za, larg=0.085, sp=0.030):
    """Il telaio di legno di un'apertura nella parete di carta."""
    c = (0, 0.3, 0, 0)
    for u0, u1 in ((a - larg, a), (b, b + larg)):
        K.parete_scatola('pelle_legno', par, u0, u1, 0.0, sp, 0.0, za + larg, 0.007, c)
        K.parete_scatola('pelle_legno', par, u0 + larg * 0.32, u1 - larg * 0.32, 0.0, sp + 0.008, 0.16, za - 0.02, 0.004, c)
        K.parete_scatola('pelle_legno', par, u0 - 0.004, u1 + 0.004, 0.0, sp + 0.008, 0.0, 0.16, 0.006, c)
    K.parete_scatola('pelle_legno', par, a, b, 0.0, sp, za, za + larg, 0.007, c)


def applique(K, par, u, z, accesa):
    """La lampada a conchiglia: piastra e braccio d'ottone, il ventaglio di vetro coi solchi. Sporge 13 cm."""
    n = par.p(0, 1, 0) - par.p(0, 0, 0)
    K.tornito('pelle_ottone', par.p(u, 0.0, z - 0.02), n, [(0.050, 0.0), (0.050, 0.006), (0.040, 0.014), (0.022, 0.018), (0.0, 0.020)], 28, (0, 0.2, 0.1, 0))
    K.tubo('pelle_ottone', [par.p(u, 0.01, z - 0.02), par.p(u, 0.055, z - 0.035), par.p(u, 0.070, z - 0.005)], 0.008, 10, (0, 0.2, 0.1, 0), curva=5)
    mat = 'conchiglia_vetro' if accesa else 'conchiglia_vetro_spento'
    coste = 9
    def fn(s, t):
        a = math.radians(-74 + 148 * s)
        rr = 0.012 + 0.148 * t * (1 + 0.035 * abs(math.sin(math.pi * coste * s)))
        sol = 0.0075 * abs(math.sin(math.pi * coste * s)) * t
        d = 0.066 + 0.050 * math.sin(math.pi * 0.62 * t) * math.cos(a) ** 0.5 + sol
        return par.p(u + math.sin(a) * rr, d, z + math.cos(a) * rr * 1.05)
    K.griglia(mat, fn, 72, 12, lambda s, t: (s, t), gira=par.specchia())
    K.tornito('pelle_ottone', par.p(u, 0.066, z - 0.012), Vector((0, 0, 1)), [(0.0, -0.014), (0.020, -0.012), (0.026, 0.0), (0.022, 0.016), (0.012, 0.022)], 20, (0, 0.2, 0.1, 0))


# =====================================================================================
# COMUNI
# =====================================================================================
def paratia(K, par, u0, u1, h, aperture=(), passo=0.65, seme=0):
    """Una paratia di testa: lamiera con montanti a squadra e una fila di bulloni."""
    ap = sorted(aperture)
    r = random.Random(seme)
    def col(p):
        u = p.x if par.lato in 'NS' else p.y
        return (0, max(0, 0.2 + 0.4 * rum(u, p.z, seme)), max(0, min(1, 0.25 + 0.5 * rum(u * 1.6, p.z * 1.2, seme + 4) + (0.4 if p.z < 0.25 else 0))), 0)
    def tratto(a, b, za, zb):
        if b - a < 0.01 or zb - za < 0.01:
            return
        K.griglia('pelle_ferro', lambda s, t: par.p(a + (b - a) * s, 0.0, za + (zb - za) * t), max(1, round((b - a) / 0.12)), max(1, round((zb - za) / 0.12)),
                  lambda s, t: (a + (b - a) * s, za + (zb - za) * t), col, gira=par.specchia())
    u = u0
    for a, b, za, zb in ap:
        tratto(u, a, 0, h); tratto(a, b, zb, h); tratto(a, b, 0, za); u = b
    tratto(u, u1, 0, h)
    nn = par.p(0, 1, 0) - par.p(0, 0, 0)
    x = u0 + 0.10
    while x < u1:
        if all(not (a - 0.17 < x < b + 0.17) for a, b, _, _ in ap):
            K.parete_scatola('pelle_ferro', par, x - 0.004, x + 0.004, 0, 0.07, 0, h, 0, col)
            K.parete_scatola('pelle_ferro', par, x - 0.004, x + 0.045, 0.064, 0.072, 0, h, 0.002, col)
        x += passo


def porta_stagna(nome, cardine, par, u_card, verso, w, z0, z1, rag=0.16):
    """La porta stagna: battente ad angoli tondi con la nervatura, otto maniglie, il volantino (oggetto a parte) e un
    oblò piccolo. Oggetto con l'origine sul cardine. verso: +1 = si allarga verso +u."""
    K = Mucchio(nome)
    n = par.p(0, 1, 0) - par.p(0, 0, 0)
    ua, ub = sorted((u_card, u_card + verso * w))
    def contorno(m, d, q=8):
        P = []
        rr = max(0.02, rag - m)
        for (cu, cz, a0) in ((ub - rag, z1 - rag, 0), (ua + rag, z1 - rag, 90), (ua + rag, z0 + rag, 180), (ub - rag, z0 + rag, 270)):
            for k in range(q + 1):
                a = math.radians(a0 + 90 * k / q)
                P.append(par.p(cu + math.cos(a) * rr, d, cz + math.sin(a) * rr))
        return P
    col = lambda p: (0, 0.15, max(0, min(1, 0.3 + 0.5 * rum(p.y * 1.4 + p.x, p.z * 1.2, 77) + (0.3 if p.z < 0.45 else 0))), 0)
    anelli = [contorno(0.0, 0.0), contorno(0.0, 0.042), contorno(0.012, 0.050), contorno(0.075, 0.050), contorno(0.085, 0.030), contorno(0.30, 0.044)]
    m = len(anelli[0]); vs = [p for a in anelli for p in a]; fs = []
    for k in range(len(anelli) - 1):
        for j in range(m):
            fs.append([k * m + j, k * m + (j + 1) % m, (k + 1) * m + (j + 1) % m, (k + 1) * m + j])
    fs.append([(len(anelli) - 1) * m + j for j in range(m)])
    fs.append([j for j in range(m)][::-1])
    if par.specchia():
        fs = [f[::-1] for f in fs]
    K.pezzo('pelle_ferro_piatto', vs, fs, None, col)
    uc, zc = (ua + ub) / 2, (z0 + z1) / 2
    # nervature e bielle verso le maniglie
    for z in (z0 + 0.42, z1 - 0.42):
        K.parete_scatola('pelle_ferro_piatto', par, ua + 0.07, ub - 0.07, 0.030, 0.058, z - 0.03, z + 0.03, 0.006, col)
    man = [(ua, z) for z in (z0 + 0.26, zc - 0.22, zc + 0.30, z1 - 0.26)] + [(ub, z) for z in (z0 + 0.26, zc - 0.22, zc + 0.30, z1 - 0.26)]
    for (u, z) in man:
        s = 1 if u == ua else -1
        K.cilindro('pelle_ottone', par.p(u + s * 0.055, 0.045, z), par.p(u + s * 0.055, 0.092, z), 0.017, 14, (0, 0.1, 0.3, 0))
        K.tubo('pelle_ferro_piatto', [par.p(u - s * 0.045, 0.075, z), par.p(u + s * 0.055, 0.085, z), par.p(u + s * 0.17, 0.088, z - 0.045)], 0.0125, 10, (0, 0.1, 0.45, 0), curva=4)
        K.tubo('pelle_ferro_piatto', [par.p(uc, 0.066, zc), par.p(u + s * 0.055, 0.066, z)], 0.007, 8, (0, 0.1, 0.6, 0))
    K.tornito('pelle_ferro_piatto', par.p(uc, 0.03, zc), n, [(0.085, 0.0), (0.085, 0.040), (0.070, 0.048), (0.0, 0.052)], 32, col)
    # oblò piccolo in alto: si guarda di là
    zo = z1 - 0.30 + 0.02
    K.tornito('pelle_ottone', par.p(uc, 0.030, zo), n, [(0.135, 0.0), (0.135, 0.020), (0.125, 0.028), (0.100, 0.028), (0.094, 0.012), (0.094, 0.002)], 40, (0, 0.2, 0.1, 0))
    vs = [par.p(uc, 0.040, zo)] + [par.p(uc + math.cos(a) * 0.098, 0.040, zo + math.sin(a) * 0.098) for a in [2 * math.pi * k / 36 for k in range(36)]]
    fs = [[0, 1 + k, 1 + (k + 1) % 36] for k in range(36)]
    K.pezzo('pelle_vetro', vs, [f[::-1] for f in fs] if par.specchia() else fs)
    for z in (z0 + 0.35, z1 - 0.35):
        K.cilindro('pelle_ferro_piatto', par.p(u_card - verso * 0.02, 0.025, z - 0.07), par.p(u_card - verso * 0.02, 0.025, z + 0.07), 0.020, 14, col)
    ob = K.oggetto()
    L.origine(ob, cardine)
    V = Mucchio(nome + '_volantino')
    volantino(V, par.p(uc, 0.135, zc), n, 0.17, 'pelle_rosso', 6)
    V.cilindro('pelle_ferro_piatto', par.p(uc, 0.07, zc), par.p(uc, 0.14, zc), 0.020, 14, col)
    vo = V.oggetto()
    L.origine(vo, par.p(uc, 0.135, zc))
    L.figlio(vo, ob)
    return ob, vo


def telaio_stagno(K, par, ua, ub, z0, z1, rag=0.16):
    """Il battente fisso della porta stagna: piatto sul bordo del vano, ad angoli tondi, e la mastra (il gradino)."""
    m = 0.05
    def anello(mm, d, q=8):
        P = []
        rr = rag + mm
        for (cu, cz, a0) in ((ub - rag, z1 - rag, 0), (ua + rag, z1 - rag, 90), (ua + rag, z0 + rag, 180), (ub - rag, z0 + rag, 270)):
            for k in range(q + 1):
                a = math.radians(a0 + 90 * k / q)
                P.append(par.p(cu + math.cos(a) * rr, d, cz + math.sin(a) * rr))
        return P
    col = lambda p: (0, 0.15, max(0, min(1, 0.4 + 0.5 * rum(p.y * 2 + p.x, p.z * 2, 31))), 0)
    A = [anello(-0.012, -0.20), anello(-0.012, 0.035), anello(-0.004, 0.040), anello(0.004, 0.035), anello(0.004, 0.012), anello(0.075, 0.012), anello(0.080, 0.0)]
    mm = len(A[0]); vs = [p for a in A for p in a]; fs = []
    for k in range(len(A) - 1):
        for j in range(mm):
            fs.append([k * mm + j, (k + 1) * mm + j, (k + 1) * mm + (j + 1) % mm, k * mm + (j + 1) % mm])
    if par.specchia():
        fs = [f[::-1] for f in fs]
    fs2 = [f[::-1] for f in fs]
    K.pezzo('pelle_ferro_piatto', vs, fs2, None, col)
    # gli angoli fra il vano tondo e il foro squadrato della paratia
    for (cu, cz, su, sz) in ((ub, z1, -1, -1), (ua, z1, 1, -1), (ua, z0, 1, 1), (ub, z0, -1, 1)):
        pts = [par.p(cu, 0.0012, cz)]
        for k in range(9):
            a = math.radians(90 * k / 8)
            pts.append(par.p(cu + su * rag * (1 - math.cos(a)), 0.0012, cz + sz * rag * (1 - math.sin(a))))
        f = [[0, k, k + 1] for k in range(1, 9)]
        K.pezzo('pelle_ferro_piatto', pts, f, None, col, liscio=False); K.pezzo('pelle_ferro_piatto', pts, [q[::-1] for q in f], None, col, liscio=False)


# =====================================================================================
# STANZE DI CARTA, PORTE DI CABINA, STOFFA
# =====================================================================================
def parete_carta(C, par, u0, u1, h, aperture, strappo, muffa, gonfio, seme, zc=None, mat='pelle_carta_cabine', legno=True, mano=True, spess=0.2):
    """Una parete intera della vacanza: boiserie, carta, cornice, coi telai delle porte. aperture = [(a, b, za)]."""
    zc = zc or h - 0.115
    t = 0.075
    ap = sorted(aperture)
    segm, u = [], u0
    for a, b, za in ap:
        segm.append((u, a - t)); u = b + t
    segm.append((u, u1))
    for i, (a, b) in enumerate(segm):
        if b - a < 0.04:
            continue
        if legno:
            boiserie(C, par, a, b, seme + i)
        carta(C, par, a, b, 0.94 if legno else 0.02, zc + 0.01, strappo, muffa, gonfio, seme=seme, mat=mat)
    for a, b, za in ap:
        rivestimento_porta(C, par, a, b, za, larg=t, sp=0.026)
        # la mazzetta: il legno dentro lo spessore del muro
        for uu, s in ((a, 1), (b, -1)):
            C.parete_scatola('pelle_legno', par, uu, uu + s * 0.012, -spess, 0.0, 0.0, za, 0.0, (0, 0.3, 0, 0))
        C.parete_scatola('pelle_legno', par, a, b, -spess, 0.0, za - 0.012, za, 0.0, (0, 0.3, 0, 0))
        if zc - (za + t) > 0.03:
            carta(C, par, a - t, b + t, za + t - 0.005, zc + 0.01, strappo, muffa, gonfio, seme=seme, mat=mat)
    # il ferro dietro la carta: si vede dagli strappi
    u = u0
    for a, b, za in ap + [(u1, u1, 0)]:
        C.griglia('pelle_ferro', lambda s, t, u=u, a=a: par.p(u + (a - u) * s, 0.001, 0.9 + (zc - 0.9) * t), max(1, round((a - u) / 0.3)), 4, lambda s, t, u=u, a=a: (u + (a - u) * s, 0.9 + (zc - 0.9) * t), (0.0, 0.3, 0.4, 0), gira=par.specchia())
        u = b
    cornice(C, par, u0, u1, z=zc)
    C.griglia('pelle_ferro', lambda s, t: par.p(u0 + (u1 - u0) * s, 0.002, zc + (h - zc) * t), max(2, int(u1 - u0)), 1, lambda s, t: (u0 + (u1 - u0) * s, zc + (h - zc) * t), (0.4, 0.5, 0.4, 0), gira=par.specchia())


def muro_dietro(par, u0, u1, h, aperture, spess=0.16, d=-0.0005, mat=None):
    """Il pieno dietro una parete del kit (chiude la luce) e la sua collisione, col vano delle porte."""
    ap = sorted(aperture)
    pezzi, u = [], u0
    for a, b, za in ap:
        pezzi.append((u, a, 0.0, h)); pezzi.append((a, b, za, h)); u = b
    pezzi.append((u, u1, 0.0, h))
    out = []
    for a, b, za, zb in pezzi:
        if b - a < 0.005:
            continue
        p, q = par.p(a, -spess, za), par.p(b, d, zb)
        out.append(L.scatola('muro_dietro', [min(i, j) for i, j in zip(p, q)], [max(i, j) for i, j in zip(p, q)], mat, uv=True))
        q = par.p(b, 0.0, zb)
        L.col_scatola([min(i, j) for i, j in zip(p, q)], [max(i, j) for i, j in zip(p, q)])
    return out


def sagoma(nome):
    """Il profilo di un animale di mare, disegnato e poi ricalcato: lista di anelli [(x, y)] in unità di altezza 1."""
    import numpy as np, cv2
    N = 800
    im = np.zeros((N, N), np.uint8)
    P = lambda x, y: (int(N * x), int(N * (1 - y)))
    def ell(x, y, a, b, rot=0, col=255):
        cv2.ellipse(im, P(x, y), (int(N * a), int(N * b)), -rot, 0, 360, col, -1, cv2.LINE_AA)
    def pol(pts, col=255):
        cv2.fillPoly(im, [np.array([P(*q) for q in pts], np.int32)], col, cv2.LINE_AA)
    def lin(pts, w, col=255):
        cv2.polylines(im, [np.array([P(*q) for q in pts], np.int32)], False, col, int(N * w), cv2.LINE_AA)
    if nome == 'granchio':
        ell(.5, .42, .24, .165)
        for s in (-1, 1):
            for k in range(3):
                x = .5 + s * (.17 + .02 * k); y = .36 - .05 * k
                lin([(x, y), (x + s * .17, y + .04 - .03 * k), (x + s * .22, y - .10 - .02 * k)], .032)
            lin([(.5 + s * .19, .50), (.5 + s * .32, .60), (.5 + s * .28, .74)], .045)
            ell(.5 + s * .25, .80, .10, .075, 60 * s); pol([(.5 + s * .24, .82), (.5 + s * .20, .97), (.5 + s * .30, .93)], 0)
            lin([(.5 + s * .07, .55), (.5 + s * .08, .66)], .02); ell(.5 + s * .08, .67, .024, .024)
    elif nome == 'stella':
        pts = []
        for k in range(10):
            a = math.pi / 2 + k * math.pi / 5; r = .46 if k % 2 == 0 else .20
            pts.append((.5 + math.cos(a) * r, .48 + math.sin(a) * r))
        pol(pts)
        im[:] = cv2.GaussianBlur(im, (0, 0), 22); im[:] = np.where(im > 118, 255, 0)
    elif nome == 'pesce':
        ell(.45, .5, .30, .17); pol([(.70, .5), (.95, .74), (.88, .5), (.95, .26)]); pol([(.34, .63), (.50, .84), (.62, .62)]); pol([(.42, .36), (.52, .20), (.58, .38)])
        ell(.27, .54, .026, .026, 0, 0); lin([(.38, .62), (.35, .5), (.38, .38)], .016, 0)
    elif nome == 'cavalluccio':
        lin([(.44, .84), (.58, .78), (.60, .62), (.50, .52), (.46, .40), (.54, .28), (.52, .15), (.40, .10), (.33, .17), (.38, .24)], .075)
        ell(.50, .84, .105, .082); lin([(.44, .82), (.26, .76)], .048); ell(.545, .54, .105, .15, 18); pol([(.62, .60), (.76, .55), (.63, .44)])
        for k in range(4):
            pol([(.50 + .035 * k, .905 - .012 * k), (.525 + .04 * k, .975 - .03 * k), (.55 + .035 * k, .89 - .02 * k)])
        ell(.47, .855, .016, .016, 0, 0)
    elif nome == 'tartaruga':
        ell(.5, .48, .21, .27); ell(.5, .82, .085, .10)
        for s in (-1, 1):
            ell(.5 + s * .27, .64, .17, .065, -s * 35 + (0 if s > 0 else 0)); ell(.5 + s * .20, .24, .10, .05, s * 40)
        pol([(.46, .24), (.5, .12), (.54, .24)])
        for k in range(3):
            cv2.ellipse(im, P(.5, .30 + .17 * k), (int(N * .085), int(N * .075)), 0, 0, 360, 0, int(N * .012), cv2.LINE_AA)
    else:   # medusa, no: gabbiano
        lin([(.06, .62), (.22, .74), (.38, .66), (.5, .52), (.62, .66), (.78, .74), (.94, .62)], .07)
        ell(.5, .48, .085, .18); ell(.5, .69, .06, .065); pol([(.47, .73), (.5, .86), (.53, .73)]); pol([(.42, .32), (.5, .14), (.58, .32)])
    im[:] = np.where(im > 127, 255, 0)
    cs, _ = cv2.findContours(im, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    out = []
    for c in cs:
        if cv2.contourArea(c) < 300:
            continue
        c = cv2.approxPolyDP(c, 2.6, True)[:, 0, :]
        out.append([(float(x) / N - .5, .5 - float(y) / N) for x, y in c])
    return out


def targa(K, par, u, z, nome, alto=0.21, sp=0.009, d=0.0):
    """L'animale d'ottone al posto del numero della cabina."""
    from mathutils.geometry import tessellate_polygon
    for an in sagoma(nome):
        n = len(an)
        ar = sum(an[i][0] * an[(i + 1) % n][1] - an[(i + 1) % n][0] * an[i][1] for i in range(n))
        if ar < 0:
            an = an[::-1]
        cx, cy = sum(q[0] for q in an) / n, sum(q[1] for q in an) / n
        s = 1 if par.lato in 'NW' else -1      # non specchiato per chi guarda
        q0 = [par.p(u + s * x * alto, d, z + y * alto) for x, y in an]
        q1 = [par.p(u + s * x * alto, d + sp * 0.6, z + y * alto) for x, y in an]
        q2 = [par.p(u + s * (x + (cx - x) * 0.07) * alto, d + sp, z + (y + (cy - y) * 0.07) * alto) for x, y in an]
        fs = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)]
        tr = tessellate_polygon([[Vector((x, y, 0)) for x, y in an]])
        nn = par.p(0, 1, 0) - par.p(0, 0, 0)
        tt = []
        for t in tr:
            a, b, c = (q2[i] for i in t)
            tt.append([2 * n + i for i in (t if (b - a).cross(c - a).dot(nn) > 0 else t[::-1])])
        K.pezzo('pelle_ottone', q0 + q1 + q2, fs + tt, None, (0, 0.2, 0.15, 0))


def porta_cabina(nome, par, a, b, za, animale, cardine_b=False, sp=0.038, rientro=0.075, maniglia_viva=None):
    """L'anta di una cabina: mogano a due specchiature, l'animale d'ottone, la maniglia a leva, lo zoccolo d'ottone.
    Origine sul cardine, in fondo alla mazzetta: si apre verso la cabina."""
    K = Mucchio(nome)
    par2 = Parete(par.lato, par.k)
    d1 = -rientro; d0 = d1 - sp
    ua, ub = a + 0.014, b - 0.014; zb = za - 0.016
    c = (0, 0.15, 0, 0)
    K.parete_scatola('pelle_legno', par2, ua, ub, d0, d1, 0.008, zb, 0.003, c)
    for z0, z1 in ((0.24, 0.86), (1.02, zb - 0.13)):
        for dd, s in ((d1, 1), (d0, -1)):
            for (u0, u1, za_, zb_) in ((ua + 0.10, ub - 0.10, z0, z0 + 0.022), (ua + 0.10, ub - 0.10, z1 - 0.022, z1), (ua + 0.10, ua + 0.122, z0, z1), (ub - 0.122, ub - 0.10, z0, z1)):
                K.parete_scatola('pelle_legno', par2, u0, u1, dd, dd + s * 0.010, za_, zb_, 0.004, c)
            K.parete_scatola('pelle_legno', par2, ua + 0.155, ub - 0.155, dd, dd + s * 0.007, z0 + 0.055, z1 - 0.055, 0.005, c)
    K.parete_scatola('pelle_ottone', par2, ua + 0.03, ub - 0.03, d1, d1 + 0.002, 0.03, 0.19, 0.0008, (0, 0.4, 0.4, 0))
    targa(K, par2, (ua + ub) / 2, 1.56, animale, d=d1 + 0.0065)
    um = (ua + 0.055) if cardine_b else (ub - 0.055); s = 1 if cardine_b else -1
    for dd, q in ((d1, 1), (d0, -1)):
        K.parete_scatola('pelle_ottone', par2, um - 0.018, um + 0.018, dd, dd + q * 0.004, 0.93, 1.10, 0.002, (0, 0.2, 0.1, 0))
        viva = maniglia_viva and q > 0
        H = Mucchio(maniglia_viva) if viva else K
        H.cilindro('pelle_ottone', par2.p(um, dd, 1.05), par2.p(um, dd + q * 0.045, 1.05), 0.0085, 12)
        H.tubo('pelle_ottone', [par2.p(um, dd + q * 0.045, 1.05), par2.p(um + s * 0.03, dd + q * 0.050, 1.052), par2.p(um + s * 0.105, dd + q * 0.047, 1.044)], 0.0082, 10, curva=4)
        if viva:
            mano = H.oggetto(); L.origine(mano, par2.p(um, dd, 1.05))
    ob = K.oggetto()
    L.origine(ob, par2.p(ub if cardine_b else ua, d0 + sp / 2, 0))
    if maniglia_viva:
        L.figlio(mano, ob)
    return ob


def asciugamano_piegato(K, c, w, p, h, ang=0.0, seme=0, mat='stoffa_spugna'):
    """Un asciugamano piegato in tre: davanti si vedono le tre pieghe tonde; la riga azzurra sta sempre alla stessa altezza.
    c = centro della base; w largo, p profondo, h alto. Il davanti guarda -y. R del colore = la riga."""
    r = random.Random(seme)
    # profilo di taglio (y, z): tre labbri tondi davanti, dietro dritto
    n = 3; q = []
    hh = h / n
    for i in range(n):
        for k in range(7):
            a = -math.pi / 2 + math.pi * k / 6
            q.append((-p / 2 - math.cos(a) * hh * 0.55 + hh * 0.55 + r.uniform(-0.001, 0.001), hh * (i + 0.5) + math.sin(a) * hh * 0.5))
    q += [(p / 2, h - 0.004), (p / 2, 0.004)]
    m = len(q)
    M = Matrix.Translation(c) @ Matrix.Rotation(ang, 4, 'Z')
    xs = [-w / 2, -w / 2 + 0.010, -w * 0.335, -w * 0.33, -w * 0.285, -w * 0.28, 0.0, w * 0.28, w * 0.285, w * 0.33, w * 0.335, w / 2 - 0.010, w / 2]
    vs, uv, co = [], [], []
    gonf = r.uniform(0.002, 0.007)
    s = [0.0]
    for i in range(1, m):
        s.append(s[-1] + math.dist(q[i], q[i - 1]))
    for i, x in enumerate(xs):
        bordo = i in (0, len(xs) - 1)
        for j, (y, z) in enumerate(q):
            f = 0.93 if bordo else 1.0
            zz = h / 2 + (z - h / 2) * f + (gonf * math.cos(math.pi * x / w) if z > h * 0.7 else 0)
            vs.append(M @ Vector((x, y * (0.985 if bordo else 1.0), zz))); uv.append((x + seme * 0.37, s[j]))
            solco = 1.0 if j < 21 and j % 7 in (0, 6) else (0.25 if j < 21 and j % 7 in (1, 5) else 0.0)
            co.append((1.0 if i in (3, 4, 8, 9) else 0.0, 0, solco, 0))
    fs = []
    for i in range(len(xs) - 1):
        for j in range(m):
            fs.append([i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j])
    base = len(K.v)
    K.pezzo(mat, vs, [f[::-1] for f in fs], uv, (0, 0, 0, 0))
    for i, k in enumerate(co):
        K.c[base + i] = k
    for i, gira in ((0, False), (len(xs) - 1, True)):
        K.pezzo(mat, [vs[i * m + j] for j in range(m)], [list(range(m))[::(-1 if gira else 1)]], [(q_[0], q_[1]) for q_ in q], (0, 0, 0, 0))


def asciugamano_morbido(K, c, w, p, h, ang=0.0, seme=0, mat='stoffa_spugna', giu=0.0):
    """Come asciugamano_piegato, ma sfatto: per quelli che si guardano da vicino e in luce. Le tre pieghe davanti restano; il dorso
    è tondo, i capi si chiudono a cuscino, il sopra fa conca e gli angoli cedono. giu = quanto cedono gli angoli (m)."""
    r = random.Random(seme); n = 3; q = []
    hh = h / n
    for i in range(n):                                   # le tre labbra davanti, ognuna sporge a modo suo
        fuori = r.uniform(-0.010, 0.008)
        for k in range(8):
            a = -math.pi / 2 + math.pi * k / 7
            q.append((-p / 2 - math.cos(a) * hh * 0.62 + fuori, hh * (i + 0.5) + math.sin(a) * hh * 0.5, 1.0 if k in (0, 7) else 0.2 if k in (1, 6) else 0.0))
    for k in range(1, 8):
        q.append((-p / 2 + p * k / 8, h, 0.0))
    for k in range(9):                                   # il dorso, una piega sola
        a = math.pi / 2 - math.pi * k / 8
        q.append((p / 2 - h * 0.35 + math.cos(a) * h * 0.42, h / 2 + math.sin(a) * h * 0.5, 0.0))
    for k in range(7, 0, -1):
        q.append((-p / 2 + p * k / 8, 0.0, 0.0))
    m = len(q); M = Matrix.Translation(c) @ Matrix.Rotation(ang, 4, 'Z')
    righe = 30; vs, uv, co = [], [], []
    s = [0.0]
    for i in range(1, m):
        s.append(s[-1] + math.dist(q[i][:2], q[i - 1][:2]))
    for i in range(righe + 1):
        t = -1 + 2 * i / righe
        t = math.copysign(abs(t) ** 0.8, t)
        capo = max(0.0, (abs(t) - 0.86) / 0.14)
        k = math.sqrt(max(0.0, 1 - capo * capo)) * 0.62 + 0.38 * (1 - capo ** 6)
        for y, z, solco in q:
            u = z / h
            zz = h / 2 + (z - h / 2) * k
            conca = -0.010 * u * math.exp(-((t / 0.55) ** 2 + (y / (p * 0.35)) ** 2)) + 0.006 * u * abs(t)
            cede = -giu * u * (abs(t) ** 3) * (0.6 + 0.4 * (1 if (t > 0) == (seme % 2 == 0) else 0))
            x = t * w / 2 + 0.010 * rum(y * 9, z * 14, seme + 0.3)
            on = 0.009 * rum(t * 2.6 + seme, y * 7, u * 2) * (0.35 + 0.65 * u) + 0.0035 * rum(t * 9, y * 22 + seme, u * 5)
            vs.append(M @ Vector((x, y * (1 - 0.06 * capo) + 0.012 * rum(t * 2.1, u * 3, seme + 5.5), max(0.001, zz + conca + cede + on))))
            uv.append((t * w / 2 + seme * 0.37, s[len(co) % m]))
            co.append((1.0 if 0.56 < abs(t) < 0.665 else 0.0, 0.10 + 0.25 * max(0, 0.5 - u), solco, 0))
    fs = [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(righe) for j in range(m)]
    base = len(K.v)
    K.pezzo(mat, vs, [f[::-1] for f in fs], uv, (0, 0, 0, 0))
    for i, k in enumerate(co):
        K.c[base + i] = k
    for i, gira in ((0, False), (righe, True)):
        K.pezzo(mat, [vs[i * m + j] for j in range(m)], [list(range(m))[::(-1 if gira else 1)]], [(a, b) for a, b, _ in q], (0, 0.1, 0.35, 0))


def pila(K, c, w, p, n, h=0.074, seme=0, storta=0.0):
    r = random.Random(seme); z = -0.004      # il primo si schiaccia sul ripiano
    for i in range(n):
        hh = h * r.uniform(0.94, 1.06)
        asciugamano_piegato(K, Vector(c) + Vector((r.uniform(-1, 1) * storta, r.uniform(-1, 1) * storta * 0.5, z)), w, p, hh, r.uniform(-1, 1) * storta * 2, seme * 31 + i)
        z += hh * 0.97
    return z
