"""I pazienti e le sedie della «sala d'attesa» per Godot: dai GLB di Meshy (meshy/) a godot/assets/infermeria/sala_attesa/.
Misure vere, origine in basso al centro, texture a 1024 (512 per gli oggetti piccoli). Ai peluche si aggiungono due
cerotti stesi sulla stoffa dove stavano gli occhi (oggetto Cerotti) e la goccia di gelatina in mezzo al muso (oggetto
Occhio, una semisfera di raggio 1 scalata: lo shader occhio_gelatina la vuole così).
Uso: blender-venv/bin/python prepara_sala_attesa.py [nomi...] [--prova cartella]"""
import bpy, bmesh, os, sys, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'infermeria', 'sala_attesa')
# nome: aspetto, misura, asse, origine, lato texture
SPEC = {
    'pel_coniglio': ('N', 0.42, 'z', 'basso', 1024), 'pel_papera': ('N', 0.36, 'z', 'basso', 1024),
    'pel_polpo': ('N', 0.33, 'z', 'basso', 1024), 'pel_elefante': ('N', 0.40, 'z', 'basso', 1024),
    'pel_foca': ('N', 0.38, 'z', 'basso', 1024), 'bambola_souvenir': ('N', 0.40, 'z', 'basso', 1024),
    'seggiolina': ('B', 0.56, 'z', 'basso', 512),
    'giostrina': ('N', 0.55, 'z', 'alto', 512), 'sandaletti': ('N', 0.17, 'x', 'basso', 512),
    'vassoio': ('N', 0.28, 'x', 'basso', 512),
}
# il muso, in frazioni dell'altezza: occhio (x, z, raggio), cerotti [(x, z, lungo, largo, gradi)]
MUSO = {
    'pel_coniglio': ((0.0, 0.855, 0.070), [(-0.115, 0.862, 0.17, 0.058, 24), (0.115, 0.855, 0.17, 0.058, -16)]),
    'pel_papera': ((0.0, 0.835, 0.070), [(-0.125, 0.785, 0.18, 0.075, 8), (0.125, 0.785, 0.18, 0.075, -22)]),
    'pel_polpo': ((0.0, 0.775, 0.098), [(-0.18, 0.725, 0.30, 0.165, 16), (0.18, 0.725, 0.30, 0.165, -10)]),
    'pel_elefante': ((0.0, 0.835, 0.070), [(-0.13, 0.785, 0.17, 0.058, 35), (0.13, 0.78, 0.17, 0.058, -25)]),
    'pel_foca': ((0.0, 0.84, 0.068), [(-0.125, 0.85, 0.16, 0.058, 20), (0.125, 0.85, 0.16, 0.058, -30)]),
}


def leggi(img):
    a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)


def cancella_scritta(o):
    """La seggiolina ha una scritta inventata sul bordo del sedile: i pixel scuri di quella zona tornano del colore della plastica."""
    me = o.data
    img = next(n.image for n in me.materials[0].node_tree.nodes if n.type == 'BSDF_PRINCIPLED' for n in
               [n.inputs['Base Color'].links[0].from_node])
    a = leggi(img)
    h, w = a.shape[:2]
    uv = me.uv_layers.active.data
    zs = [v.co.z for v in me.vertices]
    z0, z1 = min(zs), max(zs)
    maschera = np.zeros((h, w), bool)
    for p in me.polygons:
        z = (p.center.z - z0) / (z1 - z0)
        if 0.40 < z < 1.0:
            c = np.array([uv[i].uv for i in p.loop_indices]) * (w, h)
            x0, y0 = np.floor(c.min(0) - 1).astype(int)
            x1, y1 = np.ceil(c.max(0) + 1).astype(int)
            maschera[max(y0, 0):y1, max(x0, 0):x1] = True
    lum = a[..., :3].max(-1)
    chiaro = np.median(a[maschera & (lum > 0.6)][:, :3], axis=0) if (maschera & (lum > 0.6)).any() else np.array([.8, .8, .8])
    scuri = maschera & (lum < 0.72)
    from scipy.ndimage import binary_dilation
    scuri = binary_dilation(scuri, iterations=4) & maschera
    a[scuri, :3] = chiaro * 0.9
    img.pixels.foreach_set(a.ravel())
    img.update()
    img.pack()


def materiale(nome, colore, ruvido):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*colore, 1)
    b.inputs['Roughness'].default_value = ruvido
    return m


def colpo(bvh, x, z, y0):
    p, n, _, _ = bvh.ray_cast(Vector((x, y0, z)), Vector((0, 1, 0)))
    return (p, n) if p else (None, None)


def cerotto(bvh, bm, x, z, lungo, largo, gradi, alt, strati):
    """Un cerotto steso sulla stoffa: una griglia proiettata da davanti, spesso 1 mm, col tampone al centro."""
    nu, nv = 10, 4
    ca, sa = math.cos(math.radians(gradi)), math.sin(math.radians(gradi))
    griglia = {}
    for i in range(nu + 1):
        for j in range(nv + 1):
            u, v = i / nu * 2 - 1, j / nv * 2 - 1
            # le punte tonde
            e = max(abs(u) - (1 - largo / lungo), 0) / (largo / lungo)
            vv = v * math.sqrt(max(1 - e * e, 0.0)) * largo / 2
            uu = u * lungo / 2
            p, n = colpo(bvh, x + uu * ca - vv * sa, z + uu * sa + vv * ca, -5)
            if p is None:
                continue
            if n.y > 0:
                n = -n
            s = 0.0016 + (0.0012 if abs(u) < 0.36 and abs(v) < 0.72 else 0.0)
            griglia[i, j] = (bm.verts.new(p + n * s), abs(u) < 0.33 and abs(v) < 0.75)
    for i in range(nu):
        for j in range(nv):
            k = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if all(q in griglia for q in k):
                vs = [griglia[q][0] for q in k]
                if (vs[0].co - vs[2].co).length < 1e-5:
                    continue
                try:
                    f = bm.faces.new(vs)
                    f.smooth = True
                    f.material_index = 1 if all(griglia[q][1] for q in k) else 0
                except ValueError:
                    pass


def fai(nome):
    asp, misura, asse, origine, lato = SPEC[nome]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(QUI, 'meshy', '%s_%s.glb' % (nome, asp)))
    bersaglio = {'bambola_souvenir': 3200, 'giostrina': 2600, 'seggiolina': 1400, 'sandaletti': 1600, 'vassoio': 300}.get(nome, 2300)
    for img in bpy.data.images:
        if img.size[0] > lato:
            img.scale(lato, lato)
    ms = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in ms:
        o.select_set(True)
    bpy.context.view_layer.objects.active = ms[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    n = sum(len(o.data.polygons) for o in ms)
    if n > bersaglio:
        for o in ms:
            # (i vertici doppi delle cuciture UV vanno uniti prima, se no la decimazione apre crepe)
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
            bm.to_mesh(o.data)
            for f in o.data.polygons:
                f.use_smooth = True
            md = o.modifiers.new('d', 'DECIMATE')
            md.ratio = bersaglio / n
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier='d')
    pts = np.array([v.co for o in ms for v in o.data.vertices])
    mn, mx = pts.min(0), pts.max(0)
    d = mx - mn
    s = misura / {'x': d[0], 'z': d[2]}[asse]
    oz = mn[2] if origine == 'basso' else mx[2]
    m = Matrix.Diagonal((s, s, s, 1)) @ Matrix.Translation((-(mn[0] + mx[0]) / 2, -(mn[1] + mx[1]) / 2, -oz))
    for o in ms:
        o.data.transform(m)
        o.data.update()
        o.name = 'Corpo'
    if nome == 'seggiolina':
        cancella_scritta(ms[0])
    if nome.startswith('pel_') or nome == 'bambola_souvenir':
        # stoffa vecchia: meno colore, più scura
        img = ms[0].data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].links[0].from_node.image
        a = leggi(img)
        lum = a[..., :3] @ np.array([.2126, .7152, .0722], dtype=np.float32)
        a[..., :3] = (lum[..., None] + (a[..., :3] - lum[..., None]) * 0.62) * np.array([.80, .77, .72], dtype=np.float32)
        img.pixels.foreach_set(a.ravel())
        img.update()
        img.pack()
    if nome in MUSO:
        o = ms[0]
        bvh = BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())
        occhio, cerotti = MUSO[nome]
        # l'asse del muso: il centro della testa (i vertici alla quota dell'occhio)
        v = np.array([w.co for w in o.data.vertices])
        zc = occhio[1] * misura
        fascia = v[(abs(v[:, 2] - zc) < 0.03 * misura) & (abs(v[:, 0]) < 0.16 * misura)]
        cx = (fascia[:, 0].min() + fascia[:, 0].max()) / 2 if len(fascia) else 0.0
        bm = bmesh.new()
        for (x, z, lu, la, g) in cerotti:
            cerotto(bvh, bm, cx + x * misura, z * misura, lu * misura, la * misura, g, misura, 0)
        bm.normal_update()
        for f in bm.faces:
            if f.normal.y > 0:
                f.normal_flip()
        me = bpy.data.meshes.new('Cerotti')
        bm.to_mesh(me)
        me.materials.append(materiale('cerotto', (0.55, 0.24, 0.13), 0.75))
        me.materials.append(materiale('cerotto_tampone', (0.40, 0.17, 0.10), 0.85))
        c = bpy.data.objects.new('Cerotti', me)
        bpy.context.collection.objects.link(c)
        # quello in più, sulla pancia: compare se lo butti giù (sala_attesa.gd)
        bm = bmesh.new()
        cerotto(bvh, bm, cx - 0.05 * misura, 0.42 * misura, 0.18 * misura, 0.06 * misura, -38, misura, 0)
        cerotto(bvh, bm, cx + 0.05 * misura, 0.34 * misura, 0.18 * misura, 0.06 * misura, 24, misura, 0)
        bm.normal_update()
        for f in bm.faces:
            if f.normal.y > 0:
                f.normal_flip()
        m2 = bpy.data.meshes.new('CerottoPiu')
        bm.to_mesh(m2)
        for k in me.materials:
            m2.materials.append(k)
        bpy.context.collection.objects.link(bpy.data.objects.new('CerottoPiu', m2))
        # la goccia di gelatina: una semisfera schiacciata sulla normale media del muso
        r = occhio[2] * misura
        ps, ns = [], []
        for dx, dz in ((0, 0), (.7, 0), (-.7, 0), (0, .7), (0, -.7)):
            p, n = colpo(bvh, cx + (occhio[0] * misura) + dx * r, zc + dz * r, -5)
            if p is not None:
                ps.append(p)
                ns.append(n if n.y < 0 else -n)
        n = sum(ns, Vector()).normalized()
        n = (n + Vector((0, -1.0, 0))).normalized()
        base = max((p - ps[0]).dot(n) for p in ps)
        fondo = min((p - ps[0]).dot(n) for p in ps)
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1.0)
        bmesh.ops.delete(bm, geom=[w for w in bm.verts if w.co.z < -0.45], context='VERTS')
        for f in bm.faces:
            f.smooth = True
        me = bpy.data.meshes.new('Occhio')
        # (in Blender l'asse della goccia è -Y, che in Godot è +Z)
        me_m = Matrix.Rotation(math.radians(90), 4, 'X')
        bm.transform(me_m)
        bm.to_mesh(me)
        me.materials.append(materiale('gelatina', (0.8, 0.2, 0.45), 0.1))
        e = bpy.data.objects.new('Occhio', me)
        bpy.context.collection.objects.link(e)
        y = -n                      # -Y locale verso n
        z = (Vector((0, 0, 1)) - Vector((0, 0, 1)).dot(y) * y).normalized()
        x = y.cross(z)
        rot = Matrix((x, y, z)).transposed().to_4x4()
        e.matrix_world = Matrix.Translation(ps[0] + n * (base * 0.5 + fondo * 0.5)) @ rot @ Matrix.Diagonal((r, r * 0.72, r, 1))
        print(nome, 'muso cx %.3f' % cx, 'normale', [round(q, 2) for q in n])
    if nome == 'sandaletti':
        # due oggetti, ognuno col suo centro: nelle pozze lei li gira uno per volta
        o = ms[0]
        for lato, nm in ((-1, 'Sinistro'), (1, 'Destro')):
            k = o.copy(); k.data = o.data.copy(); k.name = nm
            bpy.context.collection.objects.link(k)
            bm = bmesh.new(); bm.from_mesh(k.data)
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().x * lato < 0], context='FACES')
            xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]
            c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, 0))
            bmesh.ops.translate(bm, verts=bm.verts, vec=-c)
            bm.to_mesh(k.data); bm.free()
            k.location = c
        bpy.data.objects.remove(o)
    for o in bpy.data.objects:
        o.select_set(o.type == 'MESH')
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nome + '.glb'), use_selection=True, export_format='GLB',
                              export_image_format='JPEG', export_jpeg_quality=88)
    print(nome, 'dimensioni', [round(float(q * s), 3) for q in d], os.path.getsize(os.path.join(OUT, nome + '.glb')) // 1024, 'KB')


def prova(nome, cartella):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 12
    sc.cycles.use_denoising = True
    sc.render.resolution_x = sc.render.resolution_y = 400
    pts = np.array([o.matrix_world @ v.co for o in bpy.data.objects if o.type == 'MESH' for v in o.data.vertices])
    c = (pts.min(0) + pts.max(0)) / 2
    r = (pts.max(0) - pts.min(0)).max()
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    bpy.context.collection.objects.link(cam)
    cam.location = Vector(c) + Vector((0.25, -1.9, 0.35)) * r
    cam.rotation_euler = (Vector(c) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN'))
    l.data.energy = 3
    l.rotation_euler = (0.9, 0.3, 0.4)
    bpy.context.collection.objects.link(l)
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.3, .3, .3, 1)
    sc.render.filepath = os.path.join(cartella, nome + '.png')
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    a = sys.argv[1:]
    cart = None
    if '--prova' in a:
        i = a.index('--prova')
        cart = a[i + 1]
        a = a[:i] + a[i + 2:]
    for n in a or list(SPEC):
        fai(n)
        if cart:
            prova(n, cart)
