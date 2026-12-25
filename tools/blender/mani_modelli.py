# Le due mani del giocatore, da un corpo CC0 di Blender Studio («Human Base Meshes» 1.4.1, GEO-body_male_realistic:
# tre livelli di scultura, con unghie, nocche, tendini e pieghe vere). La sinistra è nuda; la destra è la stessa mano,
# specchiata, lisciata e gonfiata: un guanto di cotone. Le maniche sono di tela cerata arancione.
# Uscita: la geometria con scheletro e pesi (assets_src/corpo/mani.blend); le texture le fa mani_texture.py.
# Uso: python tools/blender/mani_modelli.py <human_base_meshes_bundle.blend> <uscita.blend>
# Coordinate delle mani a riposo (Blender): polso nell'origine, +Y verso le dita, +Z il dorso. La sinistra ha il pollice a +X.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Matrix

SRC, OUT = sys.argv[-2], sys.argv[-1]
DITA = dict(pollice=(80, 81, 82, 83), indice=(76, 77, 78, 79), medio=(72, 73, 74, 75), anulare=(68, 69, 70, 71), mignolo=(64, 65, 66, 67))
POLSO = np.array([0.3785, -0.0665, 0.8715])
GOMITO = np.array([0.298, -0.003, 1.083])
BRACCIO, AVAMBRACCIO = 0.28, 0.255
TAGLIO_PELLE = -0.128      # fin dove arriva la pelle sull'avambraccio: più su c'è solo la manica
norm = lambda v: v / np.linalg.norm(v)

bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(SRC, link=False) as (src, dst):
    dst.objects = ['GEO-body_male_realistic']
sc = bpy.context.scene
corpo = dst.objects[0]; sc.collection.objects.link(corpo); corpo.matrix_world = Matrix.Identity(4)
me = corpo.data
V = np.array([v.co[:] for v in me.vertices]); S = [d.value for d in me.attributes['.sculpt_face_set'].data]
vs = lambda s: {v for p, t in zip(me.polygons, S) if t == s for v in p.vertices}
oth = lambda ids: {v for p, t in zip(me.polygons, S) if t not in ids for v in p.vertices}
r = lambda q: V[list(q)].mean(0)

# --- le articolazioni, dagli insiemi di facce -----------------------------------------------------------------------
J, U = {}, {}
for k, (a, b, c, n) in DITA.items():
    A, B, C, N = map(vs, (a, b, c, n))
    base, j1, j2 = r(A & oth(DITA[k])), r(A & B), r(B & C)
    d = norm(j2 - j1); t = V[list(C | N)]
    J[k] = [base, j1, j2, j2 + d * ((t - j2) @ d).max()]
    U[k] = r(N) - (j2 + d * ((r(N) - j2) @ d))     # dal centro del dito all'unghia: il dorso del dito
# le nocche stanno 17 mm sotto l'attaccatura delle dita (la falange vera comincia dentro il palmo), verso il dorso
dorso = norm(np.mean([norm(U[k]) for k in U if k != 'pollice'], 0))
for k in J:
    if k == 'pollice':
        continue
    back = norm(POLSO - J[k][0]) * 0.6 + norm(J[k][0] - J[k][1]) * 0.4
    J[k][0] = J[k][0] + norm(back) * 0.017 + dorso * 0.0025
# pollice: il primo osso va dalla base (vicino al polso) alla nocca, poi due falangi
nocca = J['pollice'][1]
cmc = POLSO + (nocca - POLSO) * 0.32 + norm(np.cross(dorso, norm(J['medio'][0] - POLSO))) * 0.0
J['pollice'] = [cmc, nocca, J['pollice'][2], J['pollice'][3]]

# --- in coordinate della mano -----------------------------------------------------------------------------------------
y = norm(POLSO - GOMITO)
z = norm(dorso - y * (dorso @ y)); x = np.cross(y, z)
R = np.stack([x, y, z])                    # righe: dal corpo alla mano
print('det', np.linalg.det(R), 'pollice x', (R @ (J['pollice'][3] - POLSO)).round(3))
porta = lambda P: (np.asarray(P) - POLSO) @ R.T
for k in J:
    J[k] = [porta(q) for q in J[k]]; U[k] = R @ U[k]
dorso_m = R @ dorso


def braccio_a_livello(liv):
    m = corpo.modifiers['Multires'] if 'Multires' in corpo.modifiers else [q for q in corpo.modifiers if q.type == 'MULTIRES'][0]
    m.levels = m.render_levels = liv
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    n = bpy.data.meshes.new_from_object(corpo.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    fset = n.attributes.new('insieme', 'INT', 'FACE')
    volte = [4 ** (liv - 1) * len(p.vertices) for p in me.polygons]       # ogni faccia di base diventa n·4^(liv-1) facce, in ordine
    fset.data.foreach_set('value', np.repeat(np.array(S, np.int32), volte))
    P = np.zeros(len(n.vertices) * 3); n.vertices.foreach_get('co', P); P = porta(P.reshape(-1, 3))
    n.vertices.foreach_set('co', P.ravel()); n.update()
    bm = bmesh.new(); bm.from_mesh(n)
    # solo questo braccio: vicino all'asse, dal taglio in giù
    via = [v for v in bm.verts if v.co.y < TAGLIO_PELLE - 0.012 or v.co.y > 0.3 or abs(v.co.x) > 0.2 or abs(v.co.z) > 0.13]
    bmesh.ops.delete(bm, geom=via, context='VERTS')
    # il pezzo che contiene le dita (via gamba e fianco, se restano)
    bm.verts.ensure_lookup_table(); visti = set(); isole = []
    for v in bm.verts:
        if v in visti: continue
        pila, isola = [v], []
        visti.add(v)
        while pila:
            q = pila.pop(); isola.append(q)
            for e in q.link_edges:
                w = e.other_vert(q)
                if w not in visti: visti.add(w); pila.append(w)
        isole.append(isola)
    punta = Vector(J['medio'][3])
    buona = min(isole, key=lambda i: min((v.co - punta).length for v in i))
    bmesh.ops.delete(bm, geom=[v for i in isole if i is not buona for v in i], context='VERTS')
    bm.to_mesh(n); bm.free(); n.update()
    for p in n.polygons: p.use_smooth = True
    n.materials.clear()
    print('livello', liv, 'vertici', len(n.vertices), 'facce', len(n.polygons))
    return n


def scheletro(nome, spec):
    """spec = 1 la sinistra, -1 la destra (specchiata in x)."""
    arm = bpy.data.armatures.new(nome); ao = bpy.data.objects.new(nome, arm); sc.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.edit_bones
    s = lambda p: Vector((p[0] * spec, p[1], p[2]))
    def osso(n, a, b, padre, su, legato=False):
        e = eb.new(n); e.head = s(a); e.tail = s(b); e.parent = eb[padre] if padre else None; e.use_connect = legato
        e.align_roll(s(su)); return e
    zz = np.array([0, 0, 1.0])
    osso('braccio', (0, -AVAMBRACCIO - BRACCIO, 0), (0, -AVAMBRACCIO, 0), None, zz)
    osso('avambraccio', (0, -AVAMBRACCIO, 0), (0, 0, 0), 'braccio', zz, True)
    osso('torsione', (0, -AVAMBRACCIO * 0.5, 0), (0, 0, 0), 'avambraccio', zz)
    osso('mano', (0, 0, 0), J['medio'][0], 'avambraccio', dorso_m)
    for k in J:
        padre = 'mano'
        for i in range(3):
            n = '%s_%d' % (k, i + 1)
            # il piano in cui il dito si piega: alla nocca quasi quello della mano, poi via via quello dell'unghia
            su = U[k] if k == 'pollice' else norm(norm(U[k]) * (0.15, 0.3, 0.4)[i] + dorso_m * (0.85, 0.7, 0.6)[i])
            osso(n, J[k][i], J[k][i + 1], padre, su, i > 0)
            padre = n
    bpy.ops.object.mode_set(mode='OBJECT')
    return ao


def pesi(o, ao, tipo):
    """Pesi per distanza lungo le ossa: ogni vertice segue il suo dito, con un passaggio morbido alle giunture."""
    P = np.array([v.co[:] for v in o.data.vertices]); spec = -1.0 if tipo == 'destra' else 1.0
    P = P * [spec, 1, 1]
    n = len(P); W = {b.name: np.zeros(n) for b in ao.data.bones}
    liscio = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
    # quanto un vertice è di un dito: distanza dalla catena, in raggi del dito
    raggio = dict(pollice=0.0125, indice=0.0105, medio=0.0108, anulare=0.0100, mignolo=0.0088)
    D = {}
    for k in J:
        dm = np.full(n, 9.0)
        for i in range(3):
            a, b = np.array(J[k][i]), np.array(J[k][i + 1]); ab = b - a
            t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
            dm = np.minimum(dm, np.linalg.norm(P - a - t[:, None] * ab, axis=1))
        D[k] = dm / raggio[k]
    nomi = list(J); M = np.stack([D[k] for k in nomi], 1)
    di = np.exp(-(M ** 2) * 1.6); di = di / np.maximum(di.sum(1, keepdims=True), 1e-9)
    # dentro un dito (insiemi di facce) comanda solo quel dito: niente mano «palmata»
    ins = np.zeros(len(o.data.polygons), np.int32); o.data.attributes['insieme'].data.foreach_get('value', ins)
    voti = np.zeros((n, len(nomi)))
    for p, t in zip(o.data.polygons, ins):
        for q, k in enumerate(nomi):
            if t in DITA[k]: voti[list(p.vertices), q] += 1
    suo = voti.max(1) > 0; di[suo] = 0; di[suo, voti[suo].argmax(1)] = 1
    mano = np.ones(n)
    for q, k in enumerate(nomi):
        g = [np.array(p) for p in J[k]]
        assi = [norm(g[i + 1] - g[i]) for i in range(3)]
        # quota lungo il dito, con la giuntura piegata a metà fra le due direzioni
        entra = []
        for i in range(3):
            dirz = assi[0] if i == 0 else norm(assi[i - 1] + assi[i])
            entra.append((P - g[i]) @ dirz)
        a0 = (-0.010, 0.013) if k != 'pollice' else (-0.012, 0.022)
        largo = 0.0062
        w0 = liscio(a0[0], a0[1], entra[0]) * di[:, q]
        if k == 'pollice':
            # la base del pollice muove anche il monte del palmo, piano
            lat = np.clip(1.0 - M[:, q] / 2.6, 0, 1); w0 = np.maximum(w0, liscio(0.0, 1.0, lat) * liscio(-0.004, 0.030, entra[0]) * (di[:, q] > 0.45))
        w1 = liscio(-largo, largo, entra[1]) * (M[:, q] < 2.6); w2 = liscio(-largo, largo, entra[2]) * (M[:, q] < 2.6)
        w1 = np.minimum(w1, 1) * w0; w2 = w2 * w1
        W[k + '_1'] += w0 - w1; W[k + '_2'] += w1 - w2; W[k + '_3'] += w2
        mano -= w0
    mano = np.clip(mano, 0, 1)
    pol = liscio(-0.022, 0.016, P[:, 1])              # il polso
    W['mano'] = mano * pol
    av = mano * (1 - pol)
    tor = liscio(-AVAMBRACCIO * 0.85, -0.035, P[:, 1])
    W['torsione'] = av * tor; W['avambraccio'] = av * (1 - tor)
    # si lisciano due giri lungo la superficie, poi le quattro più forti
    E = np.array([e.vertices[:] for e in o.data.edges]); T = np.stack([W[b.name] for b in ao.data.bones], 1)
    grado = np.bincount(E.ravel(), minlength=n)[:, None].clip(1)
    for _ in range(3):
        A = np.zeros_like(T); np.add.at(A, E[:, 0], T[E[:, 1]]); np.add.at(A, E[:, 1], T[E[:, 0]]); T = 0.5 * T + 0.5 * A / grado
    ordine = np.argsort(-T, 1); 
    for c in range(4, T.shape[1]): T[np.arange(n), ordine[:, c]] = 0
    T /= T.sum(1, keepdims=True)
    o.vertex_groups.clear()
    for c, b in enumerate(ao.data.bones):
        g = o.vertex_groups.new(name=b.name)
        for v in np.nonzero(T[:, c] > 0.004)[0]: g.add([int(v)], float(T[v, c]), 'REPLACE')
    m = o.modifiers.new('ossa', 'ARMATURE'); m.object = ao; o.parent = ao


def impacca(meshes):
    """Le isole UV della mano riempiono la texture: stessa disposizione su tutti i livelli."""
    a = meshes[0]; 
    uv = lambda m: np.array([d.uv[:] for d in m.uv_layers[0].data])
    U0 = uv(a); print('uv', U0.min(0).round(3), U0.max(0).round(3))
    lo, hi = U0.min(0), U0.max(0); k = 0.985 / (hi - lo)       # prima 2:1, poi quadrata
    for m in meshes:
        q = (uv(m) - lo) * k
        lontana = q[:, 0] > 0.65                       # l'isola in alto dell'avambraccio si avvicina alle altre
        q[lontana] += [-0.42, 0.785]
        q[:, 0] /= 0.575; q = q * 0.985 + 0.0075        # e la texture diventa quadrata
        m.uv_layers[0].data.foreach_set('uv', q.ravel()); m.uv_layers[0].name = 'UVMap'
        for l in list(m.uv_layers)[1:]: m.uv_layers.remove(l)


def mesh_np(m):
    P = np.zeros(len(m.vertices) * 3); m.vertices.foreach_get('co', P); return P.reshape(-1, 3)


# --- la sinistra, nuda ------------------------------------------------------------------------------------------------
m2, m3 = braccio_a_livello(2), braccio_a_livello(3)
impacca([m2, m3])
sin = bpy.data.objects.new('ManoSinistra', m2); sc.collection.objects.link(sin)
alta = bpy.data.objects.new('ManoSinistraAlta', m3); sc.collection.objects.link(alta); alta.hide_render = True
aS = scheletro('ScheletroSinistro', 1.0)
pesi(sin, aS, 'sinistra')

# --- la destra: il guanto ---------------------------------------------------------------------------------------------
g1 = braccio_a_livello(1); impacca([g1])
P = mesh_np(g1); E = np.array([e.vertices[:] for e in g1.edges]); n = len(P)
grado = np.bincount(E.ravel(), minlength=n)[:, None]
bordo = np.zeros(n, bool)
conta = {}
for p in g1.polygons:
    for e in p.edge_keys: conta[e] = conta.get(e, 0) + 1
for e, c in conta.items():
    if c == 1: bordo[list(e)] = True
for giro in range(14):                      # Taubin: via unghie, tendini e nocche, senza rimpicciolire
    for f in (0.55, -0.57):
        A = np.zeros_like(P); np.add.at(A, E[:, 0], P[E[:, 1]]); np.add.at(A, E[:, 1], P[E[:, 0]])
        P = np.where(bordo[:, None], P, P + f * (A / grado - P))
g1.vertices.foreach_set('co', P.ravel()); g1.update()
N = np.array([v.normal[:] for v in g1.vertices])
for _ in range(3):
    A = np.zeros_like(N); np.add.at(A, E[:, 0], N[E[:, 1]]); np.add.at(A, E[:, 1], N[E[:, 0]]); N = N + A; N /= np.linalg.norm(N, axis=1, keepdims=True)
# di quanto si gonfia: 3,8 mm le dita (di più in punta), 2,4 il palmo, e si allarga al polso
sp = np.full(n, 0.0026)
for k in J:
    g = [np.array(q) for q in J[k]]
    for i in range(3):
        a, b = g[i], g[i + 1]; ab = b - a; t = np.clip((P - a) @ ab / (ab @ ab), 0, 1); d = np.linalg.norm(P - a - t[:, None] * ab, axis=1)
        q = np.clip(1.6 - d / 0.012, 0, 1); cresce = 0.0045 + 0.0011 * (i == 2) * t
        sp = np.maximum(sp, 0.0026 + (cresce - 0.0026) * q * (1 if i else t))
sp += 0.0030 * np.clip((-P[:, 1] - 0.012) / 0.05, 0, 1) ** 1.5
P = P + N * sp[:, None]
g1.vertices.foreach_set('co', P.ravel())
bm = bmesh.new(); bm.from_mesh(g1)
bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, -0.058, 0), plane_no=(0, -1, 0.10), clear_outer=True, dist=1e-5)
# il bordo arrotolato
uvl = bm.loops.layers.uv.active
orlo = [e for e in bm.edges if len(e.link_faces) == 1]
lato = orlo
prec = (0.0, 0.0)
for passo in range(1, 10):
    th = math.radians(180 + passo * 35); r1, r2 = 0.0046, 0.0060
    ora = (r1 + r1 * math.cos(th), r2 * math.sin(th))
    nuovo = bmesh.ops.extrude_edge_only(bm, edges=lato)['geom']
    vv = [q for q in nuovo if isinstance(q, bmesh.types.BMVert)]; ee = [q for q in nuovo if isinstance(q, bmesh.types.BMEdge) and len(q.link_faces) == 1]
    c = sum((v.co for v in vv), Vector()) / len(vv)
    for v in vv:
        q = v.co - c; q.y = 0; q.normalize(); v.co += q * (ora[0] - prec[0]) + Vector((0, ora[1] - prec[1], 0))
    prec = ora; lato = ee
# UV dell'orlo: una striscia nell'angolo libero (si colora uguale alla stoffa)
for f in bm.faces:
    if all(abs(l[uvl].uv.x) < 1e-6 and abs(l[uvl].uv.y) < 1e-6 for l in f.loops):
        pass
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bm.to_mesh(g1); bm.free()
gua = bpy.data.objects.new('GuantoDestro', g1); sc.collection.objects.link(gua)
bpy.context.view_layer.objects.active = gua
s = gua.modifiers.new('s', 'SUBSURF'); s.levels = 1; bpy.ops.object.modifier_apply(modifier='s')
for p in gua.data.polygons: p.use_smooth = True
# specchio cotto nei vertici
P = mesh_np(gua.data) * [-1, 1, 1]; gua.data.vertices.foreach_set('co', P.ravel()); gua.data.flip_normals(); gua.data.update()
aD = scheletro('ScheletroDestro', -1.0)
pesi(gua, aD, 'destra')
print('guanto', len(gua.data.vertices), 'triangoli', sum(len(p.vertices) - 2 for p in gua.data.polygons), 'sinistra tri', sum(len(p.vertices) - 2 for p in sin.data.polygons))
bpy.data.objects.remove(corpo)
import json
sc['giunti'] = json.dumps({k: [list(map(float, q)) for q in J[k]] for k in J}); sc['unghie'] = json.dumps({k: list(map(float, U[k])) for k in U})
bpy.ops.wm.save_as_mainfile(filepath=OUT)
