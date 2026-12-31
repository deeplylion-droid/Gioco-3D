# Chi gioca, nella foto ricordo della torre: seduto in corsa nello scivolo, sotto un impermeabile lungo di cerata arancione col cappuccio
# calato. Braccia e mani stanno sotto, e il viso non c'è: dentro il cappuccio è buio (l'autore, 31 dicembre: «Rifalla senza mani»).
# La cerata è stoffa simulata: tagliata attorno al corpo in piedi (cappuccio con la visiera rigida, spalle, campana), parte tesa sopra il
# corpo già seduto e gli cade addosso. Il corpo (CC0, Blender Studio) serve solo da sostegno: nel modello non resta. 45 secondi.
# Nel GLB: Impermeabile (M_cerata, shaders/serpentone/cerata_foto.gdshader), Lacci, Buio e Velo (neri, dentro il cappuccio), le ossa petto e
# testa, e i posti Tempia, Spalla, Schiena per foto_ricordo.gd.
# Uso: /home/user/tools/blender-venv/bin/python tools/blender/corpo_foto.py assets_src/corpo/corpo_cc0.blend godot/assets/models/corpo/corpo_foto.glb [prova.png]
import bpy, sys, math, time, numpy as np
from mathutils import Vector as V, Matrix as M
SRC, OUT = sys.argv[1:3]; PROVA = sys.argv[3] if len(sys.argv) > 3 else ''
T0_ = time.time()
bpy.ops.wm.open_mainfile(filepath=SRC); sc = bpy.context.scene
o = bpy.data.objects['GEO-body_male_realistic']; o.location = (0, 0, 0)
for x in list(bpy.data.objects):
    if x != o: bpy.data.objects.remove(x)
bpy.context.view_layer.objects.active = o; o.select_set(True)
md = o.modifiers[0]; md.levels = 0; bpy.ops.object.modifier_remove(modifier=md.name)
# --- lo scheletro
J = dict(pelvis=(0, 0, .90), vita=(0, 0, 1.03), petto=(0, 0, 1.18), collo=(0, -.02, 1.39), testa=(0, -.035, 1.47), cima=(0, -.05, 1.68),
         clav=(.04, -.02, 1.36), spalla=(.175, .005, 1.345), gomito=(.292, .005, 1.07), polso=(.372, -.075, .865), dita=(.425, -.115, .72),
         anca=(.09, 0, .87), ginocchio=(.145, .0, .47), caviglia=(.172, .055, .09), punta=(.21, -.09, .02))
ar = bpy.data.objects.new('Scheletro', bpy.data.armatures.new('Scheletro')); sc.collection.objects.link(ar)
bpy.context.view_layer.objects.active = ar; bpy.ops.object.mode_set(mode='EDIT')
def osso(n, a, b, p=None, s=1):
    e = ar.data.edit_bones.new(n); f = lambda q: V((q[0] * s, q[1], q[2])); e.head, e.tail = f(J[a]), f(J[b])
    if p: e.parent = ar.data.edit_bones[p]
osso('bacino', 'pelvis', 'vita'); osso('schiena', 'vita', 'petto', 'bacino'); osso('petto', 'petto', 'collo', 'schiena'); osso('collo', 'collo', 'testa', 'petto'); osso('testa', 'testa', 'cima', 'collo')
for s, k in ((1, 'S'), (-1, 'D')):
    osso('clav' + k, 'clav', 'spalla', 'petto', s); osso('braccio' + k, 'spalla', 'gomito', 'clav' + k, s); osso('avambraccio' + k, 'gomito', 'polso', 'braccio' + k, s); osso('mano' + k, 'polso', 'dita', 'avambraccio' + k, s)
    osso('coscia' + k, 'anca', 'ginocchio', 'bacino', s); osso('gamba' + k, 'ginocchio', 'caviglia', 'coscia' + k, s); osso('piede' + k, 'caviglia', 'punta', 'gamba' + k, s)
bpy.ops.object.mode_set(mode='OBJECT')
rest = {b.name: b.matrix_local.copy() for b in ar.data.bones}; lung = {b.name: b.length for b in ar.data.bones}
# --- i pesi: distanza dall'osso, sfumata
co = np.array([v.co[:] for v in o.data.vertices]); nomi = list(rest); D = []
for n in nomi:
    b = ar.data.bones[n]; a, c = np.array(b.head_local), np.array(b.tail_local); ac = c - a
    t = np.clip(((co - a) @ ac) / (ac @ ac), 0, 1); d = np.linalg.norm(co - a - t[:, None] * ac, axis=1)
    if n[:-1] in ('coscia', 'gamba', 'piede', 'clav', 'braccio', 'avambraccio', 'mano'): d = d + np.where(co[:, 0] * (1 if n[-1] == 'S' else -1) < -0.004, 1.0, 0.0)
    if n[:-1] in ('braccio', 'avambraccio', 'mano'): d = d + np.clip((0.19 - abs(co[:, 0])) * 4, 0, 1) * 0.6
    if n in ('bacino', 'schiena', 'petto'): d = np.maximum(d - {'bacino': .05, 'schiena': .06, 'petto': .08}[n], 0.002)
    if n == 'testa': d = np.maximum(d - .05, .002)
    D.append(d)
D = np.array(D); W = 1.0 / (D ** 4 + 1e-7); W[D > D.min(0) * 2.2 + .012] = 0; W /= W.sum(0); dom = W.argmax(0)
for k, n in enumerate(nomi):
    g = o.vertex_groups.new(name=n)
    for i in np.nonzero(W[k] > .01)[0]: g.add([int(i)], float(W[k][i]), 'REPLACE')
bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_smooth(group_select_mode='ALL', factor=.5, repeat=5); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
# (le mani e i piedi al sostegno non servono: le dita impiglierebbero la stoffa)
import bmesh
via = np.isin(dom, [nomi.index(x) for x in ('manoS', 'manoD', 'piedeS', 'piedeD')])
bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if via[v.index]], context='VERTS')
bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0); bm.to_mesh(o.data); bm.free()
# --- la posa d'arrivo (-y davanti, z in alto; il fondo dello scivolo è z = 0)
P = {}
def mira(n, testa, dir):
    r = rest[n].to_3x3(); d0 = (r @ V((0, 1, 0))).normalized(); d1 = V(dir).normalized(); R = d0.rotation_difference(d1).to_matrix()
    P[n] = M.Translation(V(testa)) @ (R @ r).to_4x4(); return V(testa) + d1 * lung[n]
def segue(n, padre): P[n] = P[padre] @ rest[padre].inverted() @ rest[n]; return P[n].to_translation()
def due(s, a, l1, l2, polo):
    v = V(s) - V(a); d = min(v.length, (l1 + l2) * .995); dv = v.normalized(); c = max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))); p = V(polo); p = (p - dv * p.dot(dv)).normalized()
    return V(a) + dv * l1 * c + p * l1 * math.sqrt(1 - c * c), V(a) + dv * d
e = mira('bacino', (0, 0.02, .125), (0, .66, .75)); e = mira('schiena', e, (.01, .46, .89)); e = mira('petto', e, (.02, .22, .97)); e = mira('collo', e, (-.01, -.34, .94)); mira('testa', e, (-.09, -.52, .85))
for s, k in ((1, 'S'), (-1, 'D')):
    segue('clav' + k, 'petto'); sp = P['clav' + k] @ V((0, lung['clav' + k], 0))
    polso = V((.085, -.17, .315)) if k == 'S' else V((-.07, -.14, .335))      # le mani in grembo, sotto la cerata
    g, polso = due(polso, sp, lung['braccio' + k], lung['avambraccio' + k], (.9 * s, .25, -.45)); mira('braccio' + k, sp, g - sp); mira('avambraccio' + k, g, polso - g); segue('mano' + k, 'avambraccio' + k)
    an = P['bacino'] @ rest['bacino'].inverted() @ V((J['anca'][0] * s, J['anca'][1], J['anca'][2]))
    kn = mira('coscia' + k, an, (.16 * s, -.93, .36 if k == 'S' else .22)); an2 = mira('gamba' + k, kn, (.02 * s, -.93, -.40 if k == 'S' else -.24)); mira('piede' + k, an2, (.10 * s, -.45, .89))
FINE, SOFFIA = 62, 34
for pb in ar.pose.bones: pb.matrix = P[pb.name]; bpy.context.view_layer.update()
am = o.modifiers.new('ar', 'ARMATURE'); am.object = ar
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='ar')
# --- la cerata: anelli dalla cima del cappuccio all'orlo. Ogni riga: quota, centro (y), mezza larghezza, davanti, dietro
R_ = np.array([(1.737, -.035, .010, .010, .010), (1.730, -.036, .050, .055, .048), (1.704, -.040, .088, .100, .086), (1.655, -.042, .113, .128, .106), (1.585, -.042, .122, .142, .115), (1.515, -.038, .117, .133, .110), (1.455, -.030, .104, .110, .100),
               (1.418, -.012, .104, .098, .100), (1.398, .0, .142, .108, .112), (1.378, .0, .192, .122, .122), (1.335, .0, .236, .144, .137), (1.245, .0, .305, .180, .158), (1.10, .0, .372, .222, .182), (.90, .0, .448, .275, .21), (.72, .0, .505, .320, .24), (.60, .0, .535, .345, .25), (.40, .0, .57, .38, .27)])
from scipy.interpolate import PchipInterpolator
lun = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(R_[:, [0, 2]], axis=0), axis=1))]); PASSO = .0115
ss = np.linspace(0, lun[-1], int(lun[-1] / PASSO) + 1); an = PchipInterpolator(lun, R_)(ss)
SPALLE = PchipInterpolator(R_[::-1, 0], lun[::-1])(1.378)      # dove finisce il cappuccio
quante = [36 if q[2] < .075 else 72 if q[2] < .20 else 144 for q in an]
APRE, ZC, HZ = math.radians(52), 1.560, .108                     # l'apertura per il viso: un ovale davanti
v_, idx, inf = [], [], []
for i, (q, n) in enumerate(zip(an, quante)):
    r = []
    for j in range(n):
        a = 2 * math.pi * j / n; a = a if a <= math.pi else a - 2 * math.pi
        z, cy, rx, rf, rb = q
        E = math.sqrt((a / APRE) ** 2 + ((z - ZC) / HZ) ** 2) if z > 1.42 else 9
        x, y = rx * math.sin(a), cy - (rf if math.cos(a) > 0 else rb) * math.cos(a)
        giu = max(0.0, (ss[i] - SPALLE) / (lun[-1] - SPALLE)); on = 1 + .05 * giu * math.sin(9 * a + 1.3) + .035 * giu * math.sin(5 * a - .6) + .02 * giu * math.sin(17 * a + 2.1)
        r.append(len(v_)); v_.append([x * on, y * on, z]); inf.append((a, ss[i], E, z))
    idx.append(r)
v_ = np.array(v_); inf = np.array(inf)
f_ = [tuple(idx[0])]
for r, q in zip(idx, idx[1:]):
    n, m = len(r), len(q)
    for j in range(n):
        if m == n: f_.append((r[j], q[j], q[(j + 1) % m], r[(j + 1) % n]))
        else: b = 2 * j; f_ += [(r[j], q[b], q[b + 1]), (r[j], q[b + 1], r[(j + 1) % n]), (r[(j + 1) % n], q[b + 1], q[(b + 2) % m])]
E = inf[:, 2]; tieni = []
for t in f_:
    if np.mean(E[list(t)]) < 1: continue
    if abs(np.mean(np.abs(inf[list(t), 0]))) > math.radians(128) and np.mean(inf[list(t), 1]) > SPALLE + .22 : continue      # (dietro è corta: ci starebbe seduto sopra, e non si vede)
    tieni.append(t)
lati = {}
for t in tieni:
    for a, b in zip(t, t[1:] + t[:1]): lati.setdefault((min(a, b), max(a, b)), []).append(1)
bordo = {x for k, q in lati.items() if len(q) == 1 for x in k}; viso = [i for i in bordo if E[i] < 1.6]
for i in viso:      # il bordo dell'apertura sta sull'ovale; poi la visiera, che esce in avanti e cade sugli occhi
    a, s_, e_, z = inf[i]; a2, z2 = a / e_, ZC + (z - ZC) / e_; q = PchipInterpolator(R_[::-1, 0], R_[::-1])(z2); v_[i] = [q[2] * math.sin(a2), q[1] - q[3] * math.cos(a2), z2]; inf[i, 0], inf[i, 3], inf[i, 2] = a2, z2, 1
dist = (inf[:, 2] - 1) * .10; sopra = np.clip((inf[:, 3] - ZC) / HZ + .25, 0, 1.2) / 1.2; av = np.where((inf[:, 2] >= 1) & (inf[:, 2] < 4), np.exp(-(np.maximum(dist, 0) / .035) ** 1.5) * (.012 + .058 * sopra), 0)
v_[:, 1] -= av; v_[:, 2] -= av * .25
usati = sorted({i for t in tieni for i in t}); nuovo = {v: k for k, v in enumerate(usati)}; v_ = v_[usati]; inf = inf[usati]
# la stoffa com'è tagliata (v_) e com'è quando comincia a cadere: cappuccio e spalle seguono le ossa, il davanti sta teso sopra le ginocchia
sm = lambda a, b, x: (lambda q: q * q * (3 - 2 * q))(np.clip((x - a) / (b - a), 0, 1))
zz = inf[:, 3]; w_t = sm(1.44, 1.52, zz); w_p = 1 - sm(1.385, 1.45, zz); w_c = 1 - w_t - w_p; om = np.c_[v_, np.ones(len(v_))]
osso_ = {k: np.array(P[k] @ rest[k].inverted()) for k in ('testa', 'collo', 'petto')}
con = lambda q, w: sum((w_[:, None] * (np.c_[q, np.ones(len(q))] @ osso_[k].T)[:, :3]) for k, w_ in zip(('testa', 'collo', 'petto'), w))
via = con(v_, (w_t, w_c, w_p))
S0 = PchipInterpolator(R_[::-1, 0], lun[::-1])(1.335); q0 = PchipInterpolator(lun, R_)(S0); an_ = inf[:, 0]
b0 = np.c_[q0[2] * np.sin(an_), -q0[3] * np.cos(an_), np.full(len(v_), q0[0])]; b0 = (np.c_[b0, np.ones(len(b0))] @ osso_['petto'].T)[:, :3]
tt = np.maximum(inf[:, 1] - S0, 0); dav = sm(.15, .85, np.cos(an_)); piano = np.minimum(tt, .60); oltre = tt - piano
ten = b0 + np.c_[np.sin(an_) * piano * .75, -np.cos(an_) * piano * .985, -piano * .17 - oltre]
via = np.where((tt > 0)[:, None], via + (ten - via) * dav[:, None], via)
me = bpy.data.meshes.new('Impermeabile'); me.from_pydata(v_.tolist(), [], [tuple(nuovo[i] for i in t) for t in tieni]); c = bpy.data.objects.new('Impermeabile', me); sc.collection.objects.link(c)
c.shape_key_add(name='Taglio'); k = c.shape_key_add(name='Via'); k.data.foreach_set('co', via.astype(np.float32).ravel()); k.value = 1
print('stoffa: %d vertici, %d facce' % (len(v_), len(tieni)))
g = c.vertex_groups.new(name='fermi'); gr = c.vertex_groups.new(name='rigida')
for i in np.nonzero(inf[:, 3] > 1.715)[0]: g.add([int(i)], 1.0, 'REPLACE')
rig = np.where((inf[:, 2] >= 1) & (inf[:, 2] < 4), np.exp(-(np.maximum(inf[:, 2] - 1, 0) * .10 / .030) ** 2), 0)
for i in np.nonzero(rig > .02)[0]: gr.add([int(i)], float(rig[i]), 'REPLACE')
# --- i sostegni: il corpo e il fondo del tubo
o.modifiers.new('c', 'COLLISION'); o.collision.thickness_outer = .010; o.collision.thickness_inner = .03; o.collision.cloth_friction = 14
# (scende veloce: l'aria gli viene incontro)
bpy.ops.object.effector_add(type='WIND', location=(0, -1.5, .6), rotation=(-math.pi / 2, 0, 0)); ve = bpy.context.object; ve.field.noise = 1.5; ve.field.seed = 7; ve.field.flow = 0
for f, k in ((1, 0), (SOFFIA, 0), (SOFFIA + 10, .5), (FINE, .5)): ve.field.strength = k; ve.field.keyframe_insert('strength', frame=f)
m = c.modifiers.new('stoffa', 'CLOTH'); s = m.settings; s.quality = 6; s.mass = .28; s.tension_stiffness = 60; s.compression_stiffness = 60; s.shear_stiffness = 25; s.bending_stiffness = 1.6; s.tension_damping = 12; s.compression_damping = 12; s.shear_damping = 12; s.bending_damping = 1.0; s.air_damping = 1.5
s.vertex_group_mass = 'fermi'; s.pin_stiffness = 1.0; s.rest_shape_key = me.shape_keys.key_blocks['Taglio']; s.vertex_group_bending = 'rigida'; s.bending_stiffness_max = 90; q = m.collision_settings; q.use_collision = True; q.distance_min = .004; q.collision_quality = 2; q.use_self_collision = True; q.self_distance_min = .004; q.self_friction = 5
sc.frame_start = 1; sc.frame_end = FINE; m.point_cache.frame_start = 1; m.point_cache.frame_end = FINE
for f in range(1, FINE + 1):
    sc.frame_set(f)
    if f % 10 == 0: print('fotogramma %d, %.0f s' % (f, time.time() - T0_), flush=True)
dg = bpy.context.evaluated_depsgraph_get(); X = np.zeros(len(v_) * 3); c.evaluated_get(dg).data.vertices.foreach_get('co', X); X = X.reshape(-1, 3)
print('ingombro', X.min(0).round(3), X.max(0).round(3))
# --- il modello: la stoffa com'è caduta, più fitta e liscia, con gli orli spessi. UV: la stoffa stesa (m); UV2: quanto manca all'orlo e al bordo
# del cappuccio (m), per le cuciture. Due ossa: il petto e la testa (che gira dove guardavi)
from scipy.spatial import cKDTree
orlo = np.array(sorted({nuovo[x] for k, q in lati.items() if len(q) == 1 for x in k if x in nuovo})); suo_viso = np.isin(orlo, [nuovo[i] for i in viso if i in nuovo])
qv = PchipInterpolator(lun, R_)(inf[:, 1]); steso = np.c_[inf[:, 0] * qv[:, 2], inf[:, 1]]      # (il giro alla larghezza di quell'anello)
cima = inf[:, 1] < .055; steso[cima] = np.c_[inf[cima, 1] * np.sin(inf[cima, 0]), .055 - inf[cima, 1] * np.cos(inf[cima, 0])]      # (in cima, un disco: il giro si stringe in un punto)
d_viso = cKDTree(v_[orlo[suo_viso]]).query(v_)[0]; d_orlo = cKDTree(v_[orlo[~suo_viso]]).query(v_)[0]
bpy.data.objects.remove(o)
facce = [tuple(nuovo[i] for i in t) for t in tieni]
me2 = bpy.data.meshes.new('Impermeabile'); me2.from_pydata(X.tolist(), [], facce); im = bpy.data.objects.new('ImpermeabileFoto', me2); sc.collection.objects.link(im)
me2.update(); av_ = min(me2.polygons, key=lambda p: p.center.y)
if av_.normal.y > 0: me2.flip_normals()      # (il dritto fuori: il rovescio, nel gioco, è buio)
u1, u2 = me2.uv_layers.new(name='UVMap'), me2.uv_layers.new(name='Orli')
for p in me2.polygons:
    vs = list(p.vertices); us = steso[vs, 0].copy(); an2 = inf[vs, 0]
    if an2.max() - an2.min() > 3 and not cima[vs].any(): us = np.where(an2 < 0, us + 2 * math.pi * qv[vs, 2], us)      # (dietro, dove il giro si chiude)
    for l, i, x in zip(p.loop_indices, vs, us): u1.data[l].uv = (x, steso[i, 1]); u2.data[l].uv = (d_orlo[i], d_viso[i])
gt, gp = im.vertex_groups.new(name='testa'), im.vertex_groups.new(name='petto'); w_g = sm(1.40, 1.50, inf[:, 3])
for i in range(len(X)): gt.add([i], float(w_g[i]), 'REPLACE'); gp.add([i], float(1 - w_g[i]), 'REPLACE')
bpy.ops.object.select_all(action='DESELECT'); im.select_set(True); bpy.context.view_layer.objects.active = im
def mod(tipo, **k):
    m_ = im.modifiers.new(tipo, tipo)
    for a_, b_ in k.items(): setattr(m_, a_, b_)
    bpy.ops.object.modifier_apply(modifier=m_.name)
mod('SMOOTH', factor=.35, iterations=1); mod('SUBSURF', levels=1, render_levels=1); mod('DECIMATE', ratio=.40); mod('SOLIDIFY', thickness=.0032, offset=-1, use_rim=True, use_rim_only=True)
for p in me2.polygons: p.use_smooth = True
def materiale(q, nome, c_, r):
    if nome in bpy.data.materials: q.data.materials.clear(); q.data.materials.append(bpy.data.materials[nome]); return
    m_ = bpy.data.materials.new(nome); m_.use_nodes = True; b_ = m_.node_tree.nodes['Principled BSDF']; b_.inputs['Base Color'].default_value = (*c_, 1); b_.inputs['Roughness'].default_value = r; m_.use_backface_culling = False; q.data.materials.clear(); q.data.materials.append(m_)
materiale(im, 'M_cerata', (.72, .19, .03), .35)
# il buio dentro il cappuccio: una testa nera, senza viso, che copre quello che c'è dietro
pezzi = []
for c_, r_ in (((0, -.032, 1.560), (.108, .108, .142)), ((0, -.018, 1.455), (.098, .085, .080))):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16); q_ = bpy.context.object; q_.matrix_world = P['testa'] @ rest['testa'].inverted() @ M.Translation(V(c_)) @ M.Diagonal(V((*r_, 1))); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bv = np.array([v.co[:] for v in q_.data.vertices]); d_, i_ = cKDTree(X).query(bv, 8); w_ = 1 / (d_ + .004); w_ /= w_.sum(1, keepdims=True); s_ = (X[i_] * w_[..., None]).sum(1); dc = bv.mean(0)
    k_ = np.where(d_[:, 0] < .03, np.minimum(1, (np.linalg.norm(s_ - dc, axis=1) - .007) / np.linalg.norm(bv - dc, axis=1)), 1); q_.data.vertices.foreach_set('co', (dc + (bv - dc) * k_[:, None]).astype(np.float32).ravel()); pezzi.append(q_)      # (mai fuori dalla stoffa)
# un velo nero appena dentro il bordo del cappuccio: i capelli di lei, che ci si appoggia contro, non si affacciano all'apertura
giro = sorted((nuovo[i] for i in viso if i in nuovo), key=lambda i: math.atan2((inf[i, 3] - ZC) / HZ, inf[i, 0] / APRE)); mezzo = X[giro].mean(0); ct = np.array(P['testa'] @ rest['testa'].inverted() @ V((0, -.045, 1.560))); d_ = (ct - mezzo) / np.linalg.norm(ct - mezzo)
vv = [tuple(X[i] + d_ * .010 + (mezzo - X[i]) / np.linalg.norm(mezzo - X[i]) * .001) for i in giro] + [tuple(mezzo + d_ * .022)]; ml_ = bpy.data.meshes.new('Velo'); ml_.from_pydata(vv, [], [(k_, (k_ + 1) % len(giro), len(giro)) for k_ in range(len(giro))]); ve_ = bpy.data.objects.new('Velo', ml_); sc.collection.objects.link(ve_)
gt_, gp_ = ve_.vertex_groups.new(name='testa'), ve_.vertex_groups.new(name='petto')
for k_, i in enumerate(giro): gt_.add([k_], float(w_g[i]), 'REPLACE'); gp_.add([k_], float(1 - w_g[i]), 'REPLACE')
gt_.add([len(giro)], 1.0, 'REPLACE')
bpy.ops.object.select_all(action='DESELECT')
for q_ in pezzi: q_.select_set(True)
bpy.context.view_layer.objects.active = pezzi[0]; bpy.ops.object.join(); bu = bpy.context.object; bu.name = 'Buio'
materiale(bu, 'M_buio', (0, 0, 0), 1); bu.vertex_groups.new(name='testa').add(list(range(len(bu.data.vertices))), 1.0, 'REPLACE'); materiale(ve_, 'M_buio', (0, 0, 0), 1)
# i due lacci del cappuccio, che scendono sul petto, col fermo e il nodo
su = cKDTree(X); c2 = bpy.data.meshes.new('x'); c2.from_pydata(X.tolist(), [], facce); c2.update(); no = np.zeros(len(X) * 3); c2.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
if (no[np.argmin(X[:, 1])] @ np.array([0, -1, 0])) < 0: no = -no
VL, FL, ML = [], [], []
def tubo_(cam, r, lati_, chi):
    cam = np.array(cam); b0_ = len(VL); prec = np.array([1., 0, 0])
    for i, q_ in enumerate(cam):
        d_ = cam[min(i + 1, len(cam) - 1)] - cam[max(i - 1, 0)]; d_ /= np.linalg.norm(d_) + 1e-9; x_ = prec - d_ * (prec @ d_); x_ /= np.linalg.norm(x_); y_ = np.cross(d_, x_); prec = x_
        rr = r[i] if hasattr(r, '__len__') else r
        for k_ in range(lati_): th = 2 * math.pi * k_ / lati_; VL.append(q_ + rr * (x_ * math.cos(th) + y_ * math.sin(th)))
    for i in range(len(cam) - 1):
        for k_ in range(lati_): k2 = (k_ + 1) % lati_; FL.append((b0_ + i * lati_ + k_, b0_ + i * lati_ + k2, b0_ + (i + 1) * lati_ + k2, b0_ + (i + 1) * lati_ + k_)); ML.append(chi)
    FL.append(tuple(b0_ + k_ for k_ in range(lati_))[::-1]); FL.append(tuple(b0_ + (len(cam) - 1) * lati_ + k_ for k_ in range(lati_))); ML.extend([chi, chi])
def davanti(x_, z_):      # (la stoffa più avanti, vista da chi guarda la foto)
    q_ = X[(np.hypot(X[:, 0] - x_, X[:, 2] - z_) < .014)]; return q_[:, 1].min() if len(q_) else None
for s_, L_ in ((1, .20), (-1, .165)):
    k0 = min((i for i in orlo[suo_viso]), key=lambda i: abs(inf[i, 0] - s_ * math.radians(27)) + 9 * max(0, inf[i, 3] - 1.50)); x0, y0, z0 = X[k0] + no[k0] * .003; cam = [(x0, y0, z0)]
    for k_ in range(1, int(L_ / .008)):
        x_, z_ = x0 + s_ * .012 * math.sin(k_ * .22) * k_ / 20, z0 - .0078 * k_; y_ = davanti(x_, z_); cam.append((x_, (y_ if y_ is not None else cam[-1][1]) - .0045, z_))
    cam = np.array(cam); 
    for _ in range(3): cam[1:-1, 1] = np.minimum(cam[1:-1, 1], (cam[:-2, 1] + 2 * cam[1:-1, 1] + cam[2:, 1]) / 4)
    tubo_(cam, .0021, 7, 0)
    f_ = cam[5:8]; tubo_([f_[0], f_[0] * .85 + f_[2] * .15, f_[0] * .15 + f_[2] * .85, f_[2]], [.0042, .0062, .0062, .0042], 10, 1); g_ = cam[-3:]; tubo_([g_[0], g_[1], g_[2]], [.0028, .0048, .0030], 8, 0)
ml = bpy.data.meshes.new('Lacci'); ml.from_pydata([tuple(q_) for q_ in VL], [], FL); la_ = bpy.data.objects.new('Lacci', ml); sc.collection.objects.link(la_); materiale(la_, 'M_laccio', (.55, .50, .42), .8)
m_ = bpy.data.materials.new('M_fermo'); la_.data.materials.append(m_)
for p, k_ in zip(ml.polygons, ML): p.material_index = k_; p.use_smooth = True
g_ = la_.vertex_groups.new(name='petto'); g_.add(list(range(len(VL))), 1.0, 'REPLACE')
print('triangoli', sum(len(p.vertices) - 2 for q_ in (im, la_, bu, ve_) for p in q_.data.polygons))
# le ossa e i posti
bpy.data.objects.remove(ar); ar = bpy.data.objects.new('Scheletro', bpy.data.armatures.new('Scheletro')); sc.collection.objects.link(ar); bpy.context.view_layer.objects.active = ar; ar.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for n_, pa in (('petto', None), ('testa', 'petto')):
    e_ = ar.data.edit_bones.new(n_); e_.head = P[n_].to_translation(); e_.tail = P[n_] @ V((0, lung[n_], 0)); e_.matrix = P[n_]; e_.length = lung[n_]
    if pa: e_.parent = ar.data.edit_bones[pa]
bpy.ops.object.mode_set(mode='OBJECT')
for q_ in (im, la_, bu, ve_): q_.parent = ar; q_.modifiers.new('ar', 'ARMATURE').object = ar
def posto(nome, m_): e_ = bpy.data.objects.new(nome, None); sc.collection.objects.link(e_); e_.parent = ar; e_.matrix_world = m_
ct = np.array(P['testa'] @ rest['testa'].inverted() @ V((0, -.045, 1.575))); cap = X[(abs(X[:, 2] - ct[2]) < .025) & (inf[:, 3] > 1.5)]
posto('Tempia', M.Translation(V(cap[cap[:, 0].argmin()]))); sp_ = P['petto'] @ rest['petto'].inverted() @ V((.175, .0, 1.40)); al = X[(abs(X[:, 0] - sp_.x) < .02) & (abs(X[:, 1] - sp_.y) < .02)]; posto('Spalla', M.Translation(V((sp_.x, sp_.y, al[:, 2].max()))))
posto('Schiena', P['petto'] @ rest['petto'].inverted() @ M.Translation(V((0, .10, 1.0))))
print('tempia', cap[cap[:, 0].argmin()].round(3), 'spalla', (sp_.x, sp_.y, al[:, 2].max()), 'testa', ct.round(3))
bpy.data.objects.remove(c)
bpy.data.objects.remove(ve)
if PROVA:
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.render.resolution_x = sc.render.resolution_y = 640
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.05, .06, .08, 1); sc.world = w
    ca = bpy.data.objects.new('ca', bpy.data.cameras.new('ca')); sc.collection.objects.link(ca); sc.camera = ca; ca.data.sensor_fit = 'VERTICAL'
    la = bpy.data.objects.new('la', bpy.data.lights.new('la', 'AREA')); sc.collection.objects.link(la); la.data.energy = 60; la.data.size = .12
    for k, (da, a, fov) in enumerate((((.10, -1.65, 1.28), (0, 0, .62), 34), ((-.9, -1.2, .9), (0, -.05, .62), 34))):
        ca.location = da; ca.rotation_euler = (V(a) - V(da)).to_track_quat('-Z', 'Y').to_euler(); ca.data.angle = math.radians(fov); la.location = V(da) + V((.16, 0, .10)); la.rotation_euler = ca.rotation_euler
        sc.render.filepath = PROVA.replace('.png', '_%d.png' % k); bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(ca); bpy.data.objects.remove(la)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_skins=True, export_apply=False)
print('fatto in %.0f s' % (time.time() - T0_))
