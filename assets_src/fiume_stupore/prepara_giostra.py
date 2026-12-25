"""Dai GLB grezzi di Meshy (meshy/) ai modelli della giostra per Godot (godot/assets/fiume_stupore/): misure vere, origine
in basso al centro, triangoli contati, texture a 1024. Le gambe: via lo sgabello su cui Meshy le ha sedute, gli stinchi
girati in avanti (da ciambella, non da sedia), l'orlo della giacca arancione che chiude la vita.
Uso: /home/user/tools/blender-venv/bin/python assets_src/fiume_stupore/prepara_giostra.py [nomi...]"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Matrix, Vector

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'fiume_stupore')
# nome: (misura in m, asse, triangoli, lato texture)
SPEC = {
    'gambe': (1.0, 'x', 16000, 1024),
    'pupazzo': (1.15, 'z', 7000, 1024),
    'pupazzo_grande': (1.75, 'z', 9000, 1024),
    'letto_ciambella': (1.25, 'y', 8000, 1024),
    'lampada_wood': (0.9, 'x', 5000, 512),
    'barattolo_luce': (0.26, 'x', 2500, 512),
    'jilly_ombrelli': (2.1, 'z', 12000, 1024),
    'piscinetta': (1.5, 'x', 5000, 1024),
    'tavola_colazione': (2.6, 'x', 9000, 1024),
    'sole_cartone': (1.5, 'x', 2000, 1024),
}


def carica(nome):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(QUI, 'meshy', nome + '.glb'))
    o = [o for o in bpy.data.objects if o.type == 'MESH' and len(o.data.polygons) > 100][0]
    o.data.transform(o.matrix_world)
    for x in list(bpy.data.objects):
        if x != o:
            bpy.data.objects.remove(x)
    o.parent = None
    o.matrix_world = Matrix()
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    return o


def gambe(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    via = [f for f in bm.faces if f.calc_center_median().y > 0.085 and f.calc_center_median().z < 0.215]
    bmesh.ops.delete(bm, geom=via, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    ginocchio = Vector((0, -0.12, 0.22))
    giu = Vector((0, -0.28, -0.96)).normalized()
    for v in bm.verts:
        d = v.co - ginocchio
        t = d.dot(giu)
        if v.co.y > 0.09:
            continue
        w = min(max((t + 0.12) / 0.42, 0.0), 1.0)
        w = w * w * (3 - 2 * w)
        if w > 0:
            # la gamba sinistra un po' più distesa della destra: ferme non sono mai uguali
            ang = math.radians(-(50 if v.co.x > 0 else 40)) * w
            v.co = ginocchio + Matrix.Rotation(ang, 3, 'X') @ d
    bm.to_mesh(o.data)
    bm.free()
    k = 0.56
    # le cosce salgono sul bordo; davanti = +Y di Blender = -Z di Godot; l'anca 12 cm dietro il centro, a 17 cm dal fondo
    m = (Matrix.Translation(Vector((0, -0.12, 0.17))) @ Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Rotation(math.radians(-11), 4, 'X')
         @ Matrix.Scale(k, 4) @ Matrix.Translation(Vector((0, -0.7, -0.3))))
    o.data.transform(m)


def orlo_giacca():
    """La pancia della giacca arancione, vista da sopra: un mezzo ellissoide con qualche piega."""
    bm = bmesh.new()
    n, h = 40, 14
    righe = []
    for j in range(h + 1):
        b = math.pi / 2 * j / h
        r = []
        for i in range(n):
            a = 2 * math.pi * i / n
            p = 1 + 0.035 * math.sin(a * 5 + j * 0.7) * math.cos(b) + 0.02 * math.sin(a * 11 - j)
            r.append(bm.verts.new((0.215 * math.cos(b) ** 0.6 * math.cos(a) * p, -0.17 + 0.165 * math.cos(b) ** 0.6 * math.sin(a) * p,
                                   0.20 + 0.32 * math.sin(b))))
        righe.append(r)
    for j in range(h):
        for i in range(n):
            bm.faces.new((righe[j][i], righe[j][(i + 1) % n], righe[j + 1][(i + 1) % n], righe[j + 1][i]))
    me = bpy.data.meshes.new('giacca')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new('giacca', me)
    bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.new('giacca_arancione')
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (0.55, 0.12, 0.02, 1)
    b.inputs['Roughness'].default_value = 0.6
    me.materials.append(m)
    return o


def fai(nome):
    misura, asse, tri, lato = SPEC[nome]
    o = carica(nome)
    altri = []
    if nome == 'gambe':
        gambe(o)
        altri = [orlo_giacca()]
    else:
        P = np.array([v.co for v in o.data.vertices])
        lo, hi = P.min(0), P.max(0)
        k = misura / (hi - lo)['xyz'.index(asse)]
        c = (lo + hi) / 2
        o.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-c[0], -c[1], -lo[2]))))
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > tri:
        mod = o.modifiers.new('d', 'DECIMATE')
        mod.ratio = tri / n
        bpy.ops.object.modifier_apply(modifier='d')
    for im in bpy.data.images:
        if im.size[0] > lato:
            im.scale(lato, lato)
    for x in bpy.data.objects:
        x.select_set(True)
        x.name = nome if x == o else x.name
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nome + '.glb'), export_format='GLB', use_selection=True, export_yup=True,
                              export_image_format='JPEG', export_image_quality=88)
    P = np.array([v.co for v in o.data.vertices])
    print('FATTO', nome, P.min(0).round(2), P.max(0).round(2), len(o.data.polygons))


for q in sys.argv[1:] or list(SPEC):
    fai(q)
