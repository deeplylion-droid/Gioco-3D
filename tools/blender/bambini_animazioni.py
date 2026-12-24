"""Scheletro e animazioni dei bambini per Godot.

Parte dal personaggio con lo scheletro di Meshy (rigging automatico umanoide, 24 ossa con nomi
come Mixamo: Hips, Spine02, Spine01, Spine, neck, Head, LeftArm, ...), salvato in
assets_src/bambini/rig/<nome>.glb, e dalle sue animazioni di base con il solo scheletro
(<nome>_walking_armature.glb, <nome>_running_armature.glb). Crea queste azioni:

  fermo          curvo, respiro lento e piccolo ondeggiare (ciclo di 8 s)
  inclina_testa  la testa si piega piano da una parte, resta lì e torna (ciclo di 6 s)
  fermo_vivo, inclina_testa_viva   (con --vivo, in più) le stesse, ma il peso passa da un piede all'altro (le anche
                 di lato, il bacino che si inclina, il busto che compensa: i piedi restano a terra, con un IK a due
                 ossa fatto a mano), il respiro più ampio e piccoli movimenti della testa. Solo il bambino col cubo
                 del corridoio del fiume le usa (Bambino.fermo_vivo); nella torre restano quelle di prima
  cammina        la camminata di Meshy rallentata, curva e un po' storta (testa piegata,
                 una spalla più bassa, braccia molli)
  corsa          la corsa di Meshy, curva e con la testa bassa, per scappare
  parte          (con --vivo) il primo passo della fuga, 0,33 s: dalla posa di fermo a quella della corsa (il suo
                 fotogramma 6, la punta sinistra a terra e il piede destro alzato); il ginocchio destro si piega prima
                 della coscia, così il piede si stacca da terra prima di andare avanti (non striscia)
  si_gira        di spalle; gira prima la testa, poi tutto il corpo verso chi guarda (3,5 s,
                 una volta sola; finisce nella posa di "fermo")

Niente movimenti bruschi: fanno paura con la postura e la lentezza (GDD).
Per l'agnellino con l'occhio riattacca all'osso della testa il guscio dell'occhio
('occhio_bulbo', dal GLB gioco), così nel gioco lo sguardo si muove spostando le sue UV.
Esporta un GLB con tutte le azioni (24 fps), di norma in godot/assets/models/bambini/.

Uso:
    nice -n 10 /home/user/tools/blender-venv/bin/python tools/blender/bambini_animazioni.py \
        <nome> <uscita.glb> [--occhio assets_src/bambini/game/agnello_occhio.glb]
"""
import argparse, math, os, sys
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

QUI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(QUI, '..', '..'))
RIG = os.path.join(REPO, 'assets_src', 'bambini', 'rig')
FPS = 24

ap = argparse.ArgumentParser()
ap.add_argument('nome'); ap.add_argument('uscita')
ap.add_argument('--occhio', default='', help="GLB da cui prendere il guscio dell'occhio")
ap.add_argument('--vivo', action='store_true',
                help="anche fermo_vivo e inclina_testa_viva (il bambino col cubo, scelta A dell'utente del 1 novembre: "
                     "\"A ma animalo meglio\")")
ap.add_argument('--storia', action='store_true',
                help="con --vivo: anche le azioni della build 0.5.0 «la storia» (il bambino col cubo): disegna, alza_testa, "
                     "si_alza, porge, porge_tiene, guarda_su, il pastello nella mano destra e l'osso 'foglio' dove sta il foglio che porge")
ap.add_argument('--pastello', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets',
                                                   'storia_disegni', 'pastello.glb'),
                help="con --storia: il GLB del pastello a cera (di ambienti-1) da mettere nella mano destra")
ap.add_argument('--foglio-altezza', type=float, default=0.0,
                help="con --storia: a che altezza da terra sta il foglio su cui disegna (m)")
ap.add_argument('--controlla', action='store_true', help="con --storia: misura le pose nuove sulla pelle vera, senza esportare")
ap.add_argument('--render', default='', help="con --storia: cartella dove fare qualche render di prova (Cycles), senza esportare")
ap.add_argument('--giochi', action='store_true',
                help="con --vivo: le azioni della visione «bambini e squalo» (bambini_giochi.py): il cucù dell'agnellino, il girotondo per "
                     "mano, il cubo che si tocca la faccia, si accuccia, la mano sul vetro")
ap.add_argument('--provino', default='', help="con --giochi: un foglio (jpg) con le pose nuove, senza esportare")
ap.add_argument('--primo-passo', type=float, default=6.4,
                help="con --vivo: il fotogramma della corsa dove finisce \"parte\" (6,4 il bambino col cubo, 7,6 l'agnellino; "
                     "nel gioco Bambino.corsa_primo_passo = questo / 24)")
A = ap.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:])


def log(*a):
    print('[bambini]', *a, flush=True)


def importa(path):
    prima = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    nuovi = [o for o in bpy.context.scene.objects if o not in prima]
    for o in list(nuovi):
        if o.name.startswith('Icosphere'):          # un oggetto di servizio di Meshy
            nuovi.remove(o)
            bpy.data.objects.remove(o, do_unlink=True)
    return nuovi


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = FPS
nuovi = importa(os.path.join(RIG, A.nome + '.glb'))
arm = next(o for o in nuovi if o.type == 'ARMATURE')
arm.name = 'Scheletro'
corpo = next(o for o in nuovi if o.type == 'MESH')
corpo.name = A.nome
for act in list(bpy.data.actions):                   # la posa di riposo che Meshy esporta come clip
    bpy.data.actions.remove(act)
if arm.animation_data:
    arm.animation_data.action = None


def sorgente(suffisso):
    """Armatura importata con la sua animazione di base (camminata o corsa)."""
    objs = importa(os.path.join(RIG, f'{A.nome}_{suffisso}_armature.glb'))
    a = next(o for o in objs if o.type == 'ARMATURE')
    for o in objs:
        if o is not a:
            bpy.data.objects.remove(o, do_unlink=True)
    act = a.animation_data.action
    log(f'{suffisso}: {act.name}, frame {act.frame_range[0]:.1f}-{act.frame_range[1]:.1f}')
    return a, act


cam_src, cam_act = sorgente('walking')
cor_src, cor_act = sorgente('running')

# Testa rigida: sopra la base dell'osso Head tutto va con la testa (il cubo di piastrelle non
# si deve piegare; la testa di peluche si muove tutta insieme).
z_testa = (arm.matrix_world @ arm.data.bones['Head'].head_local).z - 0.005
gi = {g.index: g.name for g in corpo.vertex_groups}
g_testa = corpo.vertex_groups['Head']
rifatti = 0
for v in corpo.data.vertices:
    if (corpo.matrix_world @ v.co).z < z_testa:
        continue
    pesi = {gi[g.group]: g.weight for g in v.groups}
    if pesi.get('Head', 0.0) >= 0.999 and len([w for w in pesi.values() if w > 0.001]) == 1:
        continue
    for nome in pesi:
        if nome != 'Head':
            corpo.vertex_groups[nome].remove([v.index])
    g_testa.add([v.index], 1.0, 'REPLACE')
    rifatti += 1
log(f'testa rigida sopra z={z_testa:.3f}: {rifatti} vertici sistemati')

if A.giochi and 'cubo' in A.nome:
    # I guanti del cubo: il rigging automatico ne aveva legato un terzo alla coscia vicina, e alzando la mano il guanto si
    # strappava. Sulla superficie, dalla punta del guanto fino al polso senza passare dalla gamba: quei vertici vanno con la
    # mano (e l'avambraccio come prima); la gamba perde ogni peso delle braccia.
    import collections
    _co = [corpo.matrix_world @ v.co for v in corpo.data.vertices]; _nomi = {g.index: g.name for g in corpo.vertex_groups}
    # (i vertici doppi sulle cuciture delle UV valgono uno solo)
    _chi = {}; _uno = [_chi.setdefault((round(c.x, 4), round(c.y, 4), round(c.z, 4)), i) for i, c in enumerate(_co)]
    _vic = collections.defaultdict(set)
    for e in corpo.data.edges:
        a, b = _uno[e.vertices[0]], _uno[e.vertices[1]]; _vic[a].add(b); _vic[b].add(a)
    # le alghe ai fianchi (giallo-verdi nella texture, la muta è grigia): vanno con la gamba, mai con la mano che le sfiora
    import numpy as _np
    _im = next(t.image for m in corpo.data.materials for t in m.node_tree.nodes if t.type == 'TEX_IMAGE' and any(l.to_socket.name == 'Base Color' for l in t.outputs[0].links))
    _px = _np.empty(len(_im.pixels), _np.float32); _im.pixels.foreach_get(_px); _px = _px.reshape(_im.size[1], _im.size[0], -1)
    _alga = set()
    for l in corpo.data.loops:
        u = corpo.data.uv_layers.active.data[l.index].uv; c = _px[int(u[1] % 1 * (_im.size[1] - 1)), int(u[0] % 1 * (_im.size[0] - 1))]
        if c[1] > .10 and c[1] > c[2] * 1.55: _alga.add(_uno[l.vertex_index])
    _na = 0
    for i in range(len(_co)):
        if _uno[i] in _alga and .30 < _co[i].z < .74:
            w = {_nomi[g.group]: g.weight for g in corpo.data.vertices[i].groups}; mani = [k for k in w if 'Hand' in k or 'ForeArm' in k]
            if mani:
                for k in w: corpo.vertex_groups[k].remove([i])
                corpo.vertex_groups[('Left' if _co[i].x > .02 else 'Right') + 'UpLeg' if _co[i].z < .60 else 'Hips'].add([i], 1.0, 'REPLACE'); _na += 1
    log(f'alghe staccate dalle mani: {_na}')
    for lato in ('Left', 'Right'):
        polso = arm.matrix_world @ arm.data.bones[lato + 'Hand'].head_local; gom = arm.matrix_world @ arm.data.bones[lato + 'ForeArm'].head_local
        giu = (polso - gom).normalized()
        # la fascia del guanto: dal polso in giù 16 cm, lontana dall'asse della mano al più 8,5 cm
        def _in(i):
            d = _co[i] - polso; h = d.dot(giu); return -.115 < h < .17 and (d - giu * h).length < (.085 if h > -.012 else .06)
        def _w(i): return {_nomi[g.group]: g.weight for g in corpo.data.vertices[i].groups}
        semi = [i for i in set(_uno) if i not in _alga and _in(i) and _w(i).get(lato + 'Hand', 0) > .85]
        preso, coda = set(semi), list(semi)
        while coda:
            i = coda.pop()
            for j in _vic[i]:
                if j not in preso and j not in _alga and _in(j) and _w(j).get(lato + 'Hand', 0) + _w(j).get(lato + 'ForeArm', 0) > .02:
                    preso.add(j); coda.append(j)
        n = 0
        for i in range(len(_co)):
            w = _w(i); gamba = [k for k in w if 'Leg' in k or k == 'Hips']
            if _uno[i] in preso and gamba:
                braccio_ = {k: x for k, x in w.items() if k in (lato + 'Hand', lato + 'ForeArm')}; tot = sum(braccio_.values())
                for k in w: corpo.vertex_groups[k].remove([i])
                for k, x in (braccio_.items() if tot > .02 else [(lato + 'Hand', 1.0)]): corpo.vertex_groups[k].add([i], x / max(tot, .02), 'REPLACE')
                n += 1
        log(f'guanto {lato}: {len(preso)} vertici, {n} staccati dalla gamba')
if A.storia:
    # l'osso 'foglio' (senza pesi): dove sta il centro del foglio che porge (bambini_storia.py)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.data.edit_bones.new('foglio')
    eb.parent = arm.data.edit_bones['Spine']
    _mwi = arm.matrix_world.inverted()
    eb.head = _mwi @ Vector((0.035, -0.12, 0.6))
    eb.tail = _mwi @ Vector((0.035, -0.12, 0.65))
    bpy.ops.object.mode_set(mode='OBJECT')

OSSA = [pb.name for pb in arm.pose.bones]
R_REST = {pb.name: (arm.matrix_world @ pb.bone.matrix_local).to_quaternion().normalized() for pb in arm.pose.bones}


def q_mondo(asse, gradi):
    return Quaternion(Vector(asse), math.radians(gradi))


def in_locale(nome, q_world):
    """Rotazione intorno a un asse del mondo -> rotazione nello spazio di riposo dell'osso."""
    r = R_REST[nome]
    return r.inverted() @ q_world @ r


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)   # X di lato, -Y avanti (il viso), Z in alto


def onda(t, periodo, fase=0.0):
    return math.sin(2 * math.pi * (t / periodo + fase))


def liscio(t, a, b):
    """0 prima di a, 1 dopo b, smoothstep in mezzo."""
    if t <= a:
        return 0.0
    if t >= b:
        return 1.0
    u = (t - a) / (b - a)
    return u * u * (3 - 2 * u)


def posa_curva(t, respiro=4.0, ondeggio=8.0, curva=1.0):
    """Rotazioni nel mondo (gradi) per osso: schiena curva, spalle cadenti, respiro, ondeggiare."""
    r = onda(t, respiro)
    o = onda(t, ondeggio)
    o2 = onda(t, ondeggio, 0.25)
    return {
        'Hips': [(Z, 1.6 * o), (Y, 1.1 * o2)],
        'Spine02': [(X, 5 * curva)],
        'Spine01': [(X, 5 * curva + 0.6 * r)],
        'Spine': [(X, 4 * curva + 0.9 * r), (Y, -0.8 * o2)],
        'neck': [(X, 6 * curva - 0.5 * r)],
        'Head': [(X, 2 * curva), (Z, 2.5 * onda(t, ondeggio, 0.6))],
        'LeftShoulder': [(Y, 5 * curva - 0.8 * r)],
        'RightShoulder': [(Y, -5 * curva + 0.8 * r)],
        'LeftArm': [(Y, -2 * curva), (X, 0.8 * o2)],
        'RightArm': [(Y, 2 * curva), (X, -0.8 * o2)],
    }


def applica(pose_mondo, base=None):
    """Mette la posa: base locale (dict osso -> Quaternion) e poi le rotazioni nel mondo."""
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
        q = base.get(pb.name, Quaternion()) if base else Quaternion()
        for asse, gradi in pose_mondo.get(pb.name, []):
            q = in_locale(pb.name, q_mondo(asse, gradi)) @ q
        pb.rotation_quaternion = q


def chiave(frame, con_posizione=()):
    for pb in arm.pose.bones:
        pb.keyframe_insert('rotation_quaternion', frame=frame)
        if pb.name in con_posizione:
            pb.keyframe_insert('location', frame=frame)
        if A.giochi and pb.name in ('LeftForeArm', 'RightForeArm', 'LeftHand', 'RightHand'):
            pb.keyframe_insert('location', frame=frame)       # (le zampe corte dell'agnellino si allungano un poco)


def nuova_azione(nome):
    arm.animation_data_create()
    act = bpy.data.actions.new(nome)
    act.use_fake_user = True
    arm.animation_data.action = act
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = Quaternion()
        pb.scale = (1, 1, 1)
    return act


def unisci(*pose):
    out = {}
    for p in pose:
        for k, v in p.items():
            out.setdefault(k, []).extend(v)
    return out


# ---------------------------------------------------------------- il peso da un piede all'altro (--vivo)
B_HIPS = arm.data.bones['Hips']
# dallo spazio del mondo allo spazio di riposo dell'osso Hips (la location della posa è lì, scala dell'armatura compresa)
M_HIPS = (arm.matrix_world @ B_HIPS.matrix_local).to_3x3().inverted()


def peso(t, periodo):
    """Dove sta il peso, da -1 (piede destro) a 1 (sinistro): resta su un piede e passa all'altro senza fretta."""
    v = math.sin(2 * math.pi * t / periodo)
    return math.tanh(2.0 * v) / math.tanh(2.0)


def posa_viva(t, periodo, respiro):
    """Il peso e il respiro più ampio, sopra posa_curva: rotazioni nel mondo, e lo spostamento delle anche (m)."""
    w = peso(t, periodo)
    r = onda(t, respiro)
    # (le frequenze sono multipli di quella del ciclo: la clip si chiude)
    micro = onda(t, periodo / 3, 0.1)
    micro2 = onda(t, periodo / 5, 0.35)
    rot = {
        # il bacino scende dalla parte del piede libero, il busto e la testa compensano
        'Hips': [(Y, -3.0 * w)],
        'Spine02': [(Y, 1.2 * w)], 'Spine01': [(Y, 1.0 * w), (X, 0.8 * r)], 'Spine': [(Y, 0.8 * w), (X, 0.9 * r)],
        'neck': [(Y, 0.6 * w), (X, 1.2 * micro)],
        'Head': [(X, 1.5 * micro2), (Z, 2.0 * micro)],
        'LeftShoulder': [(Y, -0.9 * r)], 'RightShoulder': [(Y, 0.9 * r)],
        'LeftArm': [(X, 1.5 * w)], 'RightArm': [(X, -1.5 * w)],
    }
    spost = Vector((0.025 * w, 0.0, -0.008 * abs(w) - 0.004 * (0.5 + 0.5 * r)))
    return rot, spost


def metti_anche(spost):
    arm.pose.bones['Hips'].location = M_HIPS @ spost


# le caviglie e l'orientamento dei piedi nella posa di riposo (spazio dell'armatura): dove restano mentre il peso passa
PIEDI_RIPOSO = {lato: arm.data.bones[f'{lato}Foot'].matrix_local.copy() for lato in ('Left', 'Right')}


def _ruota(pb, q, perno):
    """Ruota l'osso (spazio dell'armatura) di q intorno a perno; i figli seguono."""
    m = Matrix.Translation(perno) @ q.to_matrix().to_4x4() @ Matrix.Translation(-perno) @ pb.matrix
    pb.matrix = m
    bpy.context.view_layer.update()


def ik_gamba(lato, T):
    """Coscia e stinco perché la caviglia (testa dell'osso del piede) arrivi in T (spazio dell'armatura)."""
    coscia = arm.pose.bones[f'{lato}UpLeg']
    stinco = arm.pose.bones[f'{lato}Leg']
    piede = arm.pose.bones[f'{lato}Foot']
    for _ in range(2):
        H, K, A_ = coscia.head.copy(), stinco.head.copy(), piede.head.copy()
        a, b, c = (K - H).length, (A_ - K).length, min((T - H).length, (K - H).length + (A_ - K).length - 1e-4)
        ora = (H - K).angle(A_ - K)
        voluto = math.acos(max(-1.0, min(1.0, (a * a + b * b - c * c) / (2 * a * b))))
        n = (K - H).cross(A_ - K)
        if n.length > 1e-8 and abs(voluto - ora) > 1e-6:
            _ruota(stinco, Quaternion(n.normalized(), -(voluto - ora)), K)
        q = (piede.head - H).rotation_difference(T - H)
        _ruota(coscia, q, H)


def punta_verso(lato, P):
    """Gira il piede intorno alla caviglia perché la punta (testa dell'osso della punta) vada verso P."""
    piede = arm.pose.bones[f'{lato}Foot']
    punta = arm.pose.bones[f'{lato}ToeBase']
    q = (punta.head - piede.head).rotation_difference(P - piede.head)
    _ruota(piede, q, piede.head.copy())


def piedi_a_terra():
    """IK a due ossa, fatto a mano (il vincolo IK di Blender con lo scheletro di Meshy, che ha le code delle ossa
    sbagliate, sposta i piedi di 10-20 cm): per ogni gamba piega il ginocchio perché la distanza anca-caviglia sia
    quella fino alla caviglia di riposo, poi gira la coscia perché la caviglia ci arrivi; il piede torna piatto com'è a
    riposo."""
    bpy.context.view_layer.update()
    for lato in ('Left', 'Right'):
        coscia = arm.pose.bones[f'{lato}UpLeg']
        stinco = arm.pose.bones[f'{lato}Leg']
        piede = arm.pose.bones[f'{lato}Foot']
        T = PIEDI_RIPOSO[lato].to_translation()
        for _ in range(2):
            H, K, A_ = coscia.head.copy(), stinco.head.copy(), piede.head.copy()
            a, b, c = (K - H).length, (A_ - K).length, min((T - H).length, (K - H).length + (A_ - K).length - 1e-4)
            # il ginocchio: l'angolo fra coscia e stinco che dà la distanza c
            ora = (H - K).angle(A_ - K)
            voluto = math.acos(max(-1.0, min(1.0, (a * a + b * b - c * c) / (2 * a * b))))
            n = (K - H).cross(A_ - K)
            if n.length > 1e-8 and abs(voluto - ora) > 1e-6:
                _ruota(stinco, Quaternion(n.normalized(), -(voluto - ora)), K)
            # la coscia: la caviglia verso il suo posto
            A2 = piede.head.copy()
            q = (A2 - H).rotation_difference(T - H)
            _ruota(coscia, q, H)
        # il piede piatto com'era a riposo, dov'è la caviglia
        piede.matrix = Matrix.Translation(piede.head) @ PIEDI_RIPOSO[lato].to_3x3().normalized().to_4x4()
        bpy.context.view_layer.update()


# ---------------------------------------------------------------- azioni fatte a mano
def fermo(vivo=False):
    nuova_azione('fermo_vivo' if vivo else 'fermo')
    n = 8 * FPS
    for f in range(n + 1):
        t = f / FPS
        if vivo:
            rot, spost = posa_viva(t, 8.0, 4.0)
            applica(unisci(posa_curva(t), rot))
            metti_anche(spost)
            piedi_a_terra()
            chiave(f, con_posizione=('Hips',))
        else:
            applica(posa_curva(t))
            chiave(f)


def inclina_testa(vivo=False):
    nuova_azione('inclina_testa_viva' if vivo else 'inclina_testa')
    n = 6 * FPS
    for f in range(n + 1):
        t = f / FPS
        k = liscio(t, 0.4, 2.4) - liscio(t, 3.9, 5.7)
        extra = 0.12 * liscio(t, 2.4, 3.9) * (1 - liscio(t, 3.9, 5.7))
        p = posa_curva(t, respiro=3.0, ondeggio=6.0)
        testa = {'Head': [(Y, 18 * k + 18 * extra), (Z, 6 * k)], 'neck': [(Y, 6 * k)]}
        if vivo:
            # (il peso va verso la parte dove si piega la testa, e torna)
            rot, spost = posa_viva(t, 6.0, 3.0)
            applica(unisci(p, rot, testa))
            metti_anche(spost)
            piedi_a_terra()
            chiave(f, con_posizione=('Hips',))
        else:
            applica(unisci(p, testa))
            chiave(f)


def si_gira():
    nuova_azione('si_gira')
    n = int(3.5 * FPS)
    for f in range(n + 1):
        t = f / FPS
        s = liscio(t, 1.1, 3.1)                     # il corpo gira
        g = liscio(t, 0.2, 1.1)                     # prima la testa, oltre la spalla
        testa = 75 * g * (1 - s)
        p = posa_curva(t, respiro=3.5, ondeggio=7.0)
        applica(unisci(p, {'Hips': [(Z, 180 + 180 * s)],
                           'neck': [(Z, 0.35 * testa)],
                           'Head': [(Z, 0.65 * testa), (Y, 10 * s)]}))
        chiave(f)


# ---------------------------------------------------------------- camminata e corsa (da Meshy)
def da_mocap(nome, src, act, lentezza, braccia, extra, ciclo_in=None):
    """Campiona l'animazione di Meshy (stessi nomi e stessa posa di riposo) più lenta di
    'lentezza', smorza le braccia e aggiunge la postura (rotazioni nel mondo)."""
    nuova_azione(nome)
    f0, f1 = act.frame_range
    durata = f1 - f0
    n = int(round(durata * lentezza))
    hips_loc = []
    for g in range(n + 1):
        fs = f0 + (g / lentezza) % durata if g < n else f0      # l'ultimo = il primo: ciclo chiuso
        sc.frame_set(int(fs), subframe=fs - int(fs))
        base = {}
        for nb in OSSA:
            sp = src.pose.bones.get(nb)
            if sp is None:
                continue
            loc, rot, _ = sp.matrix_basis.decompose()
            if nb.startswith(('LeftArm', 'RightArm', 'LeftForeArm', 'RightForeArm', 'LeftHand', 'RightHand')):
                rot = Quaternion().slerp(rot, braccia)
            base[nb] = rot
            if nb == 'Hips':
                hips_loc.append(loc.copy())
        t = g / FPS
        applica(extra(t), base)
        arm.pose.bones['Hips'].location = hips_loc[-1]
        chiave(g, con_posizione=('Hips',))
    # niente spostamento in avanti dentro l'animazione: il nodo lo muove lo script di Godot
    act_new = arm.animation_data.action
    deriva = (hips_loc[-1] - hips_loc[0]).length if hips_loc else 0.0
    log(f'{nome}: {n} frame ({n / FPS:.2f} s per ciclo), deriva delle anche {deriva:.3f}')
    return act_new


# il fotogramma della corsa da cui riparte il gioco dopo "parte" (Bambino.CORSA_PRIMO_PASSO = 6,4 / 24 s): la punta sinistra
# a terra, proprio sotto le anche come nel fermo (il corpo non va indietro), e il piede destro alzato
CORSA_PRIMO_PASSO = A.primo_passo


def posa_di(azione, frame):
    """Rotazioni (e la posizione delle anche) dell'azione al fotogramma (anche a metà fra due)."""
    arm.animation_data.action = bpy.data.actions[azione]
    sc.frame_set(int(frame), subframe=frame - int(frame))
    rot = {pb.name: pb.rotation_quaternion.copy() for pb in arm.pose.bones}
    return rot, arm.pose.bones['Hips'].location.copy()


def parte():
    # (dal fermo vivo, quando le anche sono in mezzo: i piedi sono dove li tiene lui, a riposo)
    a_rot, a_loc = posa_di('fermo_vivo', 0)
    caviglie_a = {l: arm.pose.bones[f'{l}Foot'].head.copy() for l in ('Left', 'Right')}
    punta_a = arm.pose.bones['RightToeBase'].head.copy()
    b_rot, b_loc = posa_di('corsa', CORSA_PRIMO_PASSO)
    caviglia_b = arm.pose.bones['RightFoot'].head.copy()
    punta_b = arm.pose.bones['RightToeBase'].head.copy()
    nuova_azione('parte')
    n = 8
    su = Vector((0, 0, 1))
    su = (arm.matrix_world.to_3x3().inverted() @ su).normalized()     # il su del mondo nello spazio dell'armatura
    for f in range(n + 1):
        u = f / n
        k = liscio(u, 0.0, 1.0)
        # (la gamba sinistra, che resta a terra, e le anche cambiano solo quando il piede destro si è alzato: prima
        # tutti e due i piedi toccano terra e il corpo non si deve muovere)
        k_appoggio = liscio(u, 0.35, 1.0)
        for pb in arm.pose.bones:
            kk = k_appoggio if pb.name in ('Hips', 'LeftUpLeg', 'LeftLeg', 'LeftFoot', 'LeftToeBase') else k
            pb.rotation_quaternion = a_rot[pb.name].slerp(b_rot[pb.name], kk)
        arm.pose.bones['Hips'].location = a_loc.lerp(b_loc, k_appoggio)
        bpy.context.view_layer.update()
        # la gamba destra: la caviglia prima sale, poi va avanti; la punta resta a terra finché il tallone non si è alzato
        d = caviglia_b - caviglie_a['Right']
        alto = d.dot(su)
        piano = d - su * alto
        T = caviglie_a['Right'] + su * (alto * liscio(u, 0.0, 0.7)) + piano * liscio(u, 0.3, 1.0)
        ik_gamba('Right', T)
        dp = punta_b - punta_a
        dp_alto = dp.dot(su)
        P = punta_a + su * (dp_alto * liscio(u, 0.2, 0.8)) + (dp - su * dp_alto) * liscio(u, 0.3, 1.0)
        punta_verso('Right', P)
        chiave(f, con_posizione=('Hips',))
    log(f'parte: {n} frame ({n / FPS:.2f} s), dal fermo al fotogramma {CORSA_PRIMO_PASSO} della corsa')


def extra_cammina(t):
    return {
        'Spine02': [(X, 5)], 'Spine01': [(X, 5)], 'Spine': [(X, 4)],
        'neck': [(X, 5)], 'Head': [(Y, 12 + 2 * onda(t, 1.9)), (X, 1)],
        'LeftShoulder': [(Y, 9)], 'RightShoulder': [(Y, -3)],
    }


def extra_corsa(t):
    return {
        'Spine02': [(X, 6)], 'Spine01': [(X, 6)], 'Spine': [(X, 5)],
        'neck': [(X, 6)], 'Head': [(X, 8), (Y, 6)],
    }


fermo()
inclina_testa()
if A.vivo:
    fermo(vivo=True)
    inclina_testa(vivo=True)
si_gira()
cam_src.animation_data.action = cam_act
da_mocap('cammina', cam_src, cam_act, lentezza=1.8, braccia=0.5, extra=extra_cammina)
cor_src.animation_data.action = cor_act
da_mocap('corsa', cor_src, cor_act, lentezza=1.15, braccia=0.8, extra=extra_corsa)
if A.vivo:
    parte()
if A.storia:
    exec(open(os.path.join(QUI, 'bambini_storia.py')).read())
    if A.controlla:
        sys.exit(1 if controlla() else 0)
    if A.render:
        render(A.render)
        sys.exit(0)
if A.giochi:
    exec(open(os.path.join(QUI, 'bambini_giochi.py')).read())
    if A.provino:
        provino(A.provino)
        sys.exit(0)
for o in (cam_src, cor_src):
    bpy.data.objects.remove(o, do_unlink=True)
for act in (cam_act, cor_act):
    bpy.data.actions.remove(act)
arm.animation_data.action = bpy.data.actions['fermo']
for pb in arm.pose.bones:
    pb.location = (0, 0, 0)

# ---------------------------------------------------------------- occhio dell'agnellino
if A.occhio:
    occhio = [o for o in importa(A.occhio) if o.name.startswith('occhio_bulbo')]
    for o in [o for o in bpy.context.scene.objects if o.type == 'MESH' and o not in (corpo, *occhio)]:
        bpy.data.objects.remove(o, do_unlink=True)
    for o in occhio:
        mw = o.matrix_world.copy()
        o.parent = arm
        o.parent_type = 'BONE'
        o.parent_bone = 'Head'
        o.matrix_world = mw
        o.name = 'occhio_bulbo'
        log('occhio attaccato all\'osso Head')

# ---------------------------------------------------------------- export
azioni = [a.name for a in bpy.data.actions]
log('azioni', azioni)
os.makedirs(os.path.dirname(os.path.abspath(A.uscita)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=A.uscita, export_format='GLB', export_yup=True,
                          export_image_format='JPEG', export_jpeg_quality=90,
                          export_animations=True, export_animation_mode='ACTIONS',
                          export_force_sampling=True, export_frame_step=1,
                          export_skins=True, export_morph=False, export_apply=False)
if A.storia:
    with open(os.path.splitext(A.uscita)[0] + '_storia.json', 'w') as fj:
        json.dump(misure(), fj, indent=1)
log('scritto', A.uscita, f'{os.path.getsize(A.uscita) / 1e6:.1f} MB')
