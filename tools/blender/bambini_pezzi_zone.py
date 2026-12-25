"""Pezzi per le zone della 0.8.0, dai modelli già animati (bambini_zone.py):
  peluche: godot/assets/models/bambini/zone/peluche_vicino.glb (14.000 triangoli) e peluche_lontano.glb (3.000), l'agnellino seduto, senza
           scheletro. COLOR.r = quanto il vertice segue la testa (0-1), COLOR.g = 1 sugli occhi (i due bottoni). Il gioco gira la testa nello shader
           (shaders/creature/peluche.gdshader) attorno a COLLO, scritto in peluche.json. Nessuna texture: usa quella di bambino_agnello_calmo.
  sagome:  godot/assets/models/bambini/zone/sagome_catena.png (512 x 512): il cubo vero visto dal lato mentre tira la catena (rosso) e in
           piedi con la catena rotta (verde); sagome_catena.json: metri per lato, dove stanno i piedi e le mani.
Uso: blender-venv/bin/python tools/blender/bambini_pezzi_zone.py [peluche] [sagome]"""
import json, math, os, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree
QUI = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(os.path.join(QUI, '..', '..')); B = R + '/godot/assets/models/bambini'
OUT = B + '/zone'; os.makedirs(OUT, exist_ok=True)


CODA = .135      # quanto è alta la coda sotto il sedere, nella posa 'seduto' (m)


def apri(f, nome, clip, frame=0):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=f)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); me = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(nome))
    arm.animation_data_create(); arm.animation_data.action = next(a for a in bpy.data.actions if a.name.split('_Scheletro')[0] == clip or a.name == clip)
    bpy.context.scene.frame_set(frame); bpy.context.view_layer.update()
    return arm, me


def cotta(me):
    dg = bpy.context.evaluated_depsgraph_get(); m = bpy.data.meshes.new_from_object(me.evaluated_get(dg)); m.transform(me.matrix_world); return m


def peluche():
    arm, me = apri(B + '/bambino_agnello_calmo.glb', 'agnello', 'seduto')
    g = me.vertex_groups['Head'].index; peso = np.zeros(len(me.data.vertices))
    for v in me.data.vertices:
        for q in v.groups:
            if q.group == g: peso[v.index] = q.weight
    collo = arm.matrix_world @ arm.pose.bones['Head'].head; m = cotta(me)
    img = next(n.image for mt in me.data.materials for n in mt.node_tree.nodes if n.type == 'TEX_IMAGE' and 'colore' in n.image.name.lower()); W, H = img.size; px = np.array(img.pixels[:]).reshape(H, W, 4)
    # gli occhi: davanti, sulla testa, dove la texture è marrone scura e lucida fra le corna e il muso
    co = np.array([v.co for v in m.vertices]); testa = co[peso > .8]; z0, z1 = testa[:, 2].min(), testa[:, 2].max(); davanti = testa[:, 1].min()
    kd = KDTree(len(co)); [kd.insert(c, i) for i, c in enumerate(co)]; kd.balance()
    # ci si siede sopra la coda: il corpo scende di CODA e la coda resta schiacciata sul ripiano, come in un peluche vero
    for v in m.vertices: v.co.z = max(v.co.z - CODA, 0.0)
    collo.z -= CODA; co = np.array([v.co for v in m.vertices]); testa = co[peso > .8]; z0, z1 = testa[:, 2].min(), testa[:, 2].max(); kd = KDTree(len(co)); [kd.insert(c, i) for i, c in enumerate(co)]; kd.balance()
    base = bpy.data.objects.new('peluche', m); bpy.context.scene.collection.objects.link(base); m.name = 'peluche'
    print('peluche: collo', [round(c, 3) for c in collo], 'testa z', round(z0, 3), round(z1, 3), 'davanti', round(davanti, 3), 'min z', round(co[:, 2].min(), 3))
    # i due bottoni, trovati una volta: il centro si misura sul colore
    uv = m.uv_layers[0].data; col = {}
    for p in m.polygons:
        for li in p.loop_indices: col[m.loops[li].vertex_index] = uv[li].uv[:]
    # (i bottoni sono simmetrici: il centro si misura su tutti e due insieme, a specchio attorno al collo)
    c = [i for i in range(len(co)) if peso[i] > .8 and co[i][1] < davanti + .13 and .03 < abs(co[i][0] - collo.x) < .17 and z0 + .20 * (z1 - z0) < co[i][2] < z0 + .56 * (z1 - z0)]
    lum = lambda i: px[int(col[i][1] % 1 * (H - 1)), int(col[i][0] % 1 * (W - 1)), :3].max()
    sc = [i for i in c if lum(i) < .42]; Q = np.array([[abs(co[i][0] - collo.x), co[i][1], co[i][2]] for i in sc]); C = np.median(Q, axis=0)
    for _ in range(5): C = Q[np.linalg.norm(Q - C, axis=1) < .06].mean(axis=0)
    r = float(np.percentile(np.linalg.norm(Q[np.linalg.norm(Q - C, axis=1) < .065][:, [0, 2]] - C[[0, 2]], axis=1), 85)); print('occhi', len(sc), 'di', len(c), C.round(3), 'raggio', round(r, 3))
    occhi = [((collo.x + s * C[0], C[1], C[2]), r) for s in (1, -1)]
    for nome, tri in (('vicino', 14000), ('lontano', 3000)):
        o = base.copy(); o.data = m.copy(); o.name = o.data.name = 'peluche_' + nome; bpy.context.scene.collection.objects.link(o)
        # (il GLB ha i vertici doppi lungo le cuciture delle UV: senza risaldarli la mesh si strappa. Le UV stanno sugli spigoli e restano)
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0006); bm.to_mesh(o.data); bm.free()
        try: o.data.free_normals_split()
        except AttributeError: pass
        for at in [x for x in o.data.attributes if x.name == 'custom_normal']: o.data.attributes.remove(at)
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tri / sum(len(p.vertices) - 2 for p in m.polygons); d.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
        a = o.data.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        for v in o.data.vertices:
            _, i, _ = kd.find(v.co); a.data[v.index].color = (peso[i], 0, 0, 1)
        o.data.color_attributes.active_color = a
        while o.data.materials: o.data.materials.pop()
        for p in o.data.polygons: p.use_smooth = True
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/peluche_{nome}.glb', export_format='GLB', use_selection=True, export_yup=True, export_vertex_color='ACTIVE', export_materials='NONE', export_animations=False)
        print(nome, len(o.data.polygons), 'triangoli', os.path.getsize(f'{OUT}/peluche_{nome}.glb'), 'byte')
    g3 = lambda c: [round(float(c[0]), 4), round(float(c[2]), 4), round(float(-c[1]), 4)]
    json.dump({'coda': CODA, 'collo': g3(collo), 'occhi': [g3(P) for P, r in occhi], 'raggio_occhi': round(sum(r for P, r in occhi) / 2, 4), 'alto': round(float(co[:, 2].max()), 4), 'largo': round(float(np.ptp(co[:, 0])), 4), 'fondo': round(float(np.ptp(co[:, 1])), 4)}, open(OUT + '/peluche.json', 'w'), indent=1)


def sagome():
    from PIL import Image, ImageFilter
    N, LATO = 512, 1.6; can = []; info = {'lato': LATO, 'piedi_y': .10, 'nota': 'u = .5 + x / lato, v = 1 - (y + piedi_y) / lato; x cresce verso dove guarda'}
    for k, clip in enumerate(('tira_catena', 'catena_rotta')):
        arm, me = apri(B + '/bambino_cubo_calmo.glb', 'cubo', clip, 15 if k == 0 else 0); m = cotta(me); m.calc_loop_triangles(); co = np.array([v.co for v in m.vertices]); big = 4 * N
        # di lato: guarda verso +x
        u = (.5 - co[:, 1] / LATO) * big; w = (1 - (co[:, 2] + .10) / LATO) * big; im = Image.new('L', (big, big), 0)
        from PIL import ImageDraw
        dr = ImageDraw.Draw(im)
        for t in m.loop_triangles: dr.polygon([(u[i], w[i]) for i in t.vertices], fill=255)
        can.append(im.resize((N, N), Image.LANCZOS)); h = {l: arm.matrix_world @ arm.pose.bones[l + 'Hand'].head for l in ('Left', 'Right')}
        info[clip] = {l: [round(-p.y, 3), round(p.z, 3)] for l, p in h.items()}; print(clip, info[clip])
    Image.merge('RGB', (can[0], can[1], Image.new('L', (N, N), 0))).save(OUT + '/sagome_catena.png'); json.dump(info, open(OUT + '/sagome_catena.json', 'w'), indent=1)


a = sys.argv[1:] or ['peluche', 'sagome']
if 'peluche' in a: peluche()
if 'sagome' in a: sagome()
