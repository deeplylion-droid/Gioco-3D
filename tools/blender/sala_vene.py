"""I due scivoli nel cielo della sala (docs/visione/reparti/sala.md, intervento 2): il rosso attraversa tutta la stanza e
finisce spezzato sopra la vasca d'arrivo; il turchese scende dal muro ovest sulla fossa. Due tubi soli, in alto.
Coordinate di Godot in metri (x est, y alto, z sud); si girano in Blender solo scrivendo i vertici.
UV: u = giro (0 in basso, 0,5 in cima), v = metri lungo il tubo: li legge vena.gdshader (la luce di lei che ci passa dentro).
Colore dei vertici: r = giunto e flange (opachi), g = bordo spezzato, b = interno.
Uso: python tools/blender/sala_vene.py [cartella]"""
import math
import random
import sys

import bpy
from mathutils import Vector

FUORI = sys.argv[1] if len(sys.argv) > 1 else 'godot/assets/ambiente/sala'
# punti (Godot), raggio esterno, quanto manca in fondo (il morso dell'ultimo modulo)
ROSSO = dict(nome='vena_rossa', r=0.86, morso=1.25, seme=5, punti=[
    (20.05, 8.62, -8.0), (15, 8.5, -8.4), (10, 8.2, -6.4), (5.6, 7.7, -1.8), (1.6, 7.1, 1.9), (-3.4, 6.4, 3.3),
    (-7.8, 5.5, 2.7), (-10.9, 4.5, 1.0), (-12.6, 3.5, -0.4)])
TURCHESE = dict(nome='vena_turchese', r=0.62, morso=0.55, seme=9, punti=[
    (-20.05, 8.92, 10.8), (-18.2, 8.6, 9.6), (-17.2, 7.9, 6.5), (-17, 7.1, 2.5), (-17, 6.2, -1.2), (-16.6, 5.4, -4),
    (-15.7, 4.6, -5.6), (-14.7, 3.9, -6.6)])
SPESSO = 0.045
MODULO = 2.1        # un giunto ogni tanti metri
GIRO = 28
TRAVI_Y = 10.94     # sotto le travi del soffitto
CENTRO = Vector((0, 0, -5))
CUPOLA_R = 12.9     # dentro questo raggio non ci sono travi: i tiranti vanno all'anello
SU = Vector((0, 1, 0))


def campiona(pts, passo=0.05):
    P = [Vector(p) for p in pts]
    E = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(E) - 2):
        a, b, c, d = E[i - 1:i + 3]
        n = max(2, int((c - b).length / passo))
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3))
    return out + [P[-1]]


class Curva:
    def __init__(self, pts):
        self.p = campiona(pts)
        self.s = [0.0]
        for a, b in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + (b - a).length)
        self.lunga = self.s[-1]

    def a(self, s):
        s = min(max(s, 0.0), self.lunga - 1e-4)
        lo, hi = 0, len(self.s) - 1
        while hi - lo > 1:
            m = (lo + hi) // 2
            lo, hi = (m, hi) if self.s[m] <= s else (lo, m)
        k = (s - self.s[lo]) / max(self.s[hi] - self.s[lo], 1e-6)
        return self.p[lo].lerp(self.p[hi], k)

    def terna(self, s):
        """(punto, avanti, lato, alto): alto è il più verticale possibile, così u=0 è sempre il fondo del tubo."""
        t = (self.a(s + 0.08) - self.a(s - 0.08)).normalized()
        lato = t.cross(SU).normalized()
        return self.a(s), t, lato, lato.cross(t).normalized()


class Forma:
    def __init__(self):
        self.v, self.f, self.uv, self.col, self.mat = [], [], [], [], []

    def vert(self, p):
        self.v.append((p.x, -p.z, p.y))
        return len(self.v) - 1

    def faccia(self, ids, uvs, col, mat, verso=None):
        if verso is not None:
            a, b, c = (Vector(self.v[i]) for i in ids[:3])
            n = Vector((verso.x, -verso.z, verso.y))
            if (b - a).cross(c - a).dot(n) < 0:
                ids, uvs = ids[::-1], uvs[::-1]
        self.f.append(ids)
        self.uv.append(uvs)
        self.col.append(col)
        self.mat.append(mat)

    def oggetto(self, nome, mats):
        me = bpy.data.meshes.new(nome)
        me.from_pydata(self.v, [], self.f)
        for m in mats:
            me.materials.append(m)
        uv = me.uv_layers.new(name='UVMap')
        col = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='CORNER')
        k = 0
        for i, p in enumerate(me.polygons):
            p.material_index = self.mat[i]
            p.use_smooth = True
            for j in range(p.loop_total):
                uv.data[k].uv = self.uv[i][j]
                c = self.col[i]
                col.data[k].color = (*(c[j] if isinstance(c[0], tuple) else c), 1.0)
                k += 1
        me.validate()
        ob = bpy.data.objects.new(nome, me)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        ob.select_set(False)
        return ob


def tubo(f, c, r, morso, rnd):
    fine = c.lunga
    # il profilo dello strappo: più lungo sotto (il fondo ha retto), a denti
    denti = [0.0] * GIRO
    for i in range(GIRO):
        u = i / GIRO
        alto = 0.5 - 0.5 * math.cos(u * math.tau)
        denti[i] = morso * (0.10 + 0.62 * alto + 0.42 * rnd.random() ** 1.5)
    for i in range(0, GIRO, 5):
        denti[i] *= 0.45
    taglio = fine - morso * 1.2
    n = int(taglio / 0.42)
    righe = [taglio * i / n for i in range(n + 1)]

    def punto(s, i, rr):
        p, _t, lato, alto = c.terna(s)
        a = i / GIRO * math.tau
        # vetroresina vecchia: ogni modulo è un poco ovale e imbarcato
        m = int(s / MODULO)
        storto = 1.0 + 0.012 * math.sin(2 * a + m * 2.4) - (0.03 if morso and s > fine - morso * 1.6 and 0.3 < i / GIRO < 0.7 else 0.0)
        return p + (lato * math.sin(a) - alto * math.cos(a)) * rr * storto, (lato * math.sin(a) - alto * math.cos(a))

    for rr, dentro in ((r, False), (r - SPESSO, True)):
        if dentro:
            inizio = max(0, len(righe) - 16)      # dentro si vede solo dalla bocca
        else:
            inizio = 0
        anelli = []
        for s in righe[inizio:]:
            anelli.append([(f.vert(punto(s, i, rr)[0]), s) for i in range(GIRO)])
        for g in (0.5, 1.0):
            anelli.append([(f.vert(punto(taglio + (fine - denti[i] - taglio) * g, i, rr)[0]), taglio + (fine - denti[i] - taglio) * g)
                           for i in range(GIRO)])
        for k in range(len(anelli) - 1):
            for i in range(GIRO):
                j = (i + 1) % GIRO
                q = [anelli[k][i], anelli[k][j], anelli[k + 1][j], anelli[k + 1][i]]
                us = [i / GIRO, (i + 1) / GIRO, (i + 1) / GIRO, i / GIRO]
                b = 1.0 if dentro else 0.0
                cc = [(0.0, 1.0 if k == len(anelli) - 2 and w >= 2 else 0.0, b) for w in range(4)]
                n_ = punto(q[0][1], i + 0.5, rr)[1] * (-1 if dentro else 1)
                f.faccia([x[0] for x in q], [(us[w], q[w][1]) for w in range(4)], cc, 0, n_)
        if dentro:
            bordo_in = anelli[-1]
        else:
            bordo_fuori = anelli[-1]
    for i in range(GIRO):
        j = (i + 1) % GIRO
        q = [bordo_fuori[i], bordo_fuori[j], bordo_in[j], bordo_in[i]]
        f.faccia([x[0] for x in q], [(i / GIRO, x[1]) for x in q], (0, 1, 0), 0, c.terna(fine)[1])
    return taglio


def flangia(f, c, s, r, largo=0.11, alto=0.075, bulloni=10):
    """Due collari accostati coi bulloni, un modulo e l'altro."""
    prof = [(-largo / 2, 0), (-largo / 2, alto), (-0.008, alto), (-0.008, alto - 0.02), (0.008, alto - 0.02), (0.008, alto),
            (largo / 2, alto), (largo / 2, 0)]
    anelli = []
    for ds, h in prof:
        p, t, lato, su = c.terna(s)
        anelli.append([f.vert(p + t * ds + (lato * math.sin(a) - su * math.cos(a)) * (r + h))
                       for a in (k / GIRO * math.tau for k in range(GIRO))])
    for k in range(len(anelli) - 1):
        for i in range(GIRO):
            j = (i + 1) % GIRO
            p, t, lato, su = c.terna(s)
            a = (i + 0.5) / GIRO * math.tau
            n = (lato * math.sin(a) - su * math.cos(a))
            a_, b_ = prof[k], prof[k + 1]
            if a_[1] != b_[1]:
                n = t * (-1 if (b_[1] > a_[1]) else 1)
            f.faccia([anelli[k][i], anelli[k][j], anelli[k + 1][j], anelli[k + 1][i]],
                     [(i / GIRO, s), (j / GIRO, s), (j / GIRO, s), (i / GIRO, s)], (1, 0, 0), 0, n)
    p, t, lato, su = c.terna(s)
    for b in range(bulloni):
        a = (b + 0.5) / bulloni * math.tau
        fuori = lato * math.sin(a) - su * math.cos(a)
        asta(f, p + fuori * (r + alto * 0.55) - t * (largo / 2 + 0.022), p + fuori * (r + alto * 0.55) + t * (largo / 2 + 0.022), 0.017, 6)


def asta(f, a, b, r, seg=8, tappi=True, mat=1):
    t = (b - a).normalized()
    rif = SU if abs(t.y) < 0.9 else Vector((1, 0, 0))
    u = t.cross(rif).normalized()
    v = t.cross(u)
    giri = [[f.vert(q + (u * math.cos(k / seg * math.tau) + v * math.sin(k / seg * math.tau)) * r) for k in range(seg)] for q in (a, b)]
    lung = (b - a).length
    for k in range(seg):
        j = (k + 1) % seg
        am = (k + 0.5) / seg * math.tau
        f.faccia([giri[0][k], giri[0][j], giri[1][j], giri[1][k]], [(k / seg, 0), ((k + 1) / seg, 0), ((k + 1) / seg, lung), (k / seg, lung)],
                 (1, 0, 0), mat, u * math.cos(am) + v * math.sin(am))
    if tappi:
        for g, n in ((giri[0], -t), (giri[1], t)):
            f.faccia(list(g), [(0, 0)] * seg, (1, 0, 0), mat, n)


def fascia(f, c, s, r, largo=0.16):
    """La culla di ferro attorno al tubo, dove si attaccano i tiranti."""
    p, t, lato, su = c.terna(s)
    seg = 24
    for (r0, r1, d0, d1) in ((r + 0.012, r + 0.012, -1, 1),):
        anelli = [[f.vert(p + t * d * largo / 2 + (lato * math.sin(k / seg * math.tau) - su * math.cos(k / seg * math.tau)) * rr)
                   for k in range(seg)] for d, rr in ((-1, r), (-1, r + 0.02), (1, r + 0.02), (1, r))]
        for a in range(3):
            for k in range(seg):
                j = (k + 1) % seg
                m = (k + 0.5) / seg * math.tau
                n = [-t, lato * math.sin(m) - su * math.cos(m), t][a]
                f.faccia([anelli[a][k], anelli[a][j], anelli[a + 1][j], anelli[a + 1][k]], [(k / seg, s)] * 4, (1, 0, 0), 1, n)


def tiranti(f, c, s, r):
    fascia(f, c, s, r)
    p, t, lato, su = c.terna(s)
    for segno in (-1, 1):
        orecchio = p + lato * segno * (r + 0.05) + su * 0.02
        # l'orecchio dove si aggancia: un occhiello saldato alla fascia
        asta(f, p + lato * segno * (r + 0.01), orecchio + lato * segno * 0.03, 0.035, 8)
        q = Vector((orecchio.x, 0, orecchio.z)) - CENTRO
        if q.length < CUPOLA_R:
            d = q.normalized() if q.length > 0.1 else Vector((1, 0, 0))
            # all'anello della cupola, dalla parte più vicina
            su_p = Vector((CENTRO.x + d.x * CUPOLA_R, 11.62, CENTRO.z + d.z * CUPOLA_R))
        else:
            su_p = Vector((orecchio.x + lato.x * segno * 0.12, TRAVI_Y + 0.03, orecchio.z + lato.z * segno * 0.12))
        asta(f, orecchio, su_p, 0.013, 6)
        # il tenditore a un terzo, e la piastra in cima
        m = orecchio.lerp(su_p, 0.22)
        dd = (su_p - orecchio).normalized()
        asta(f, m - dd * 0.11, m + dd * 0.11, 0.030, 6)
        asta(f, su_p - SU * 0.02, su_p + SU * 0.03, 0.09, 8)


def ferri(f, c, taglio, r, rnd):
    """I ferri della culla che reggeva il pezzo che non c'è più: storti, partono dall'ultima flangia."""
    p, t, lato, su = c.terna(taglio - 0.12)
    for a, lung, cade in ((0.62, 1.55, 0.9), (0.40, 1.05, 0.35), (0.86, 1.9, 1.5), (0.18, 0.7, 0.2)):
        an = a * math.tau
        fuori = lato * math.sin(an) - su * math.cos(an)
        q = p + fuori * (r + 0.035)
        d = (t + fuori * 0.1).normalized()
        for k in range(6):
            d = (d + Vector((rnd.uniform(-.14, .14), -0.13 * cade * k * 0.5, rnd.uniform(-.14, .14))) + fuori * 0.05).normalized()
            q2 = q + d * lung / 6
            asta(f, q, q2, 0.019, 6)
            q = q2


def flangia_muro(f, c, r):
    """Dove il tubo entra nel muro: un anello largo contro l'intonaco, coi bulloni."""
    p, t, lato, su = c.terna(0.0)
    n = Vector((-1 if p.x > 0 else 1, 0, 0))
    x = 20.0 if p.x > 0 else -20.0
    u, v = Vector((0, 0, 1)), SU
    seg = 32
    cen = Vector((x, p.y, p.z))
    anelli = [[f.vert(cen + (u * math.sin(k / seg * math.tau) + v * math.cos(k / seg * math.tau)) * rr + n * h) for k in range(seg)]
              for rr, h in ((r + 0.30, 0.0), (r + 0.30, 0.035), (r - 0.02, 0.035))]
    for a in range(2):
        for k in range(seg):
            j = (k + 1) % seg
            m = (k + 0.5) / seg * math.tau
            f.faccia([anelli[a][k], anelli[a][j], anelli[a + 1][j], anelli[a + 1][k]], [(k / seg, 0)] * 4, (1, 0, 0), 1,
                     n if a else u * math.sin(m) + v * math.cos(m))
    for b in range(12):
        m = b / 12 * math.tau
        q = cen + (u * math.sin(m) + v * math.cos(m)) * (r + 0.2)
        asta(f, q + n * 0.03, q + n * 0.065, 0.024, 6)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ferro = bpy.data.materials.new('M_vena_ferro')
    ferro.use_nodes = True
    b = ferro.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (0.055, 0.045, 0.04, 1)
    b.inputs['Roughness'].default_value = 0.72
    b.inputs['Metallic'].default_value = 0.35
    fine_tutto = []
    for d in (ROSSO, TURCHESE):
        rnd = random.Random(d['seme'])
        c = Curva(d['punti'])
        pelle = bpy.data.materials.new('M_' + d['nome'])
        f = Forma()
        taglio = tubo(f, c, d['r'], d['morso'], rnd)
        s = MODULO
        while s < taglio - 0.3:
            flangia(f, c, s, d['r'])
            s += MODULO
        flangia(f, c, taglio - 0.1, d['r'])
        flangia_muro(f, c, d['r'])
        ferri(f, c, taglio, d['r'], rnd)
        s = MODULO * 1.5
        while s < taglio - 0.4:
            tiranti(f, c, s, d['r'])
            s += MODULO * (3 if d is ROSSO else 2)
        ob = f.oggetto('sala_' + d['nome'], [pelle, ferro])
        ob.data.calc_loop_triangles()
        bassa = min(q.y for q in c.p) - d['r']
        print(f"{d['nome']}: {c.lunga:.1f} m, {len(ob.data.loop_triangles)} triangoli, il punto più basso a {bassa:.2f} m")
        ultimo = 99.0
        for q in c.p:
            assert q.y <= ultimo + 0.005, 'lo scivolo risale'
            ultimo = q.y
        fine_tutto.append(ob)
    bpy.ops.export_scene.gltf(filepath=f'{FUORI}/sala_vene.glb', export_format='GLB', export_yup=True, export_tangents=False,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True)


main()
