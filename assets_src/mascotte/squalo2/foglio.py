"""Il foglio delle pose estreme, con Cycles: dieci pose, tre inquadrature l'una. Legge il GLB scritto da esporta.py --pose, così prova anche il file.
  python foglio.py scatta 0,1,2 [lato] [campioni]     gli scatti di quelle pose (a pezzi: ogni giro sotto i 4 minuti), in lavoro/foglio/
  python foglio.py monta uscita.jpg [lato]            il foglio intero
  python foglio.py bocca uscita.jpg [lato]            la bocca da vicino (scatti 40 e 50)
Blender passa sempre dal lucchetto: flock /home/user/tools/render.lock python foglio.py scatta ..."""
import os, sys
import numpy as np
import base as B, posa as PO, pose as PS, ossa as O

CARTELLA = B.LAVORO + '/foglio'; os.makedirs(CARTELLA, exist_ok=True)


def inquadrature(k):
    """[(centro, direzione da cui si guarda, larghezza in metri)] della posa k; k = 40, 50: la bocca spalancata e il morso visti dal giocatore, a mezzo metro"""
    if k in (40, 50):
        D = PO.risolvi(PS.TUTTE[k // 10][1]()); T = D[PO.IDX['testa']]; R = T[:3, :3]; return [(PO.punto(T, np.array((.147, -1.00, z))), R @ np.array(d, float), l) for z, d, l in ((1.56, (.05, -1, -.12), .55), (1.50, (.1, -1, .45), .42), (1.56, (.55, -1, -.25), .50))]
    z = np.load(B.LAVORO + '/mesh.npz'); w = np.load(B.LAVORO + '/pesi.npz', allow_pickle=True); D = PO.risolvi(PS.TUTTE[k][1]()); q = B.deforma(z['P'], w['W'], w['J'], D); c = (q.min(0) + q.max(0)) / 2; T = D[PO.IDX['testa']]; R = T[:3, :3]
    if k in (4, 5): c = PO.punto(T, np.array((.147, -.90, 1.555))); return [(c, R @ np.array(d, float), l) for d, l in (((.06, -1, -.06), .86), ((.95, -.62, .02), .94), ((-.42, -.85, -.42), .86))]
    if k in (6, 7):
        m = {s: (PO.punto(D[PO.IDX[f'mano.{s}']], O.G[f'polso.{s}']) + PO.punto(D[PO.IDX[f'mano.{s}']], np.array(O.DITA[f'medio.{s}'][2]))) / 2 for s in 'LR'}; return [(c + np.array((0, -.2, .15)), np.array((.12, -1, .08)), 2.3), (m['R'], np.array((-.35, -1, .15)), .66), (m['L'], np.array((.35, -1, .15)), .62)]
    l = float((q.max(0) - q.min(0)).max()) * 1.16; return [(c, np.array(d, float), max(l, 2.7)) for d in ((.55, -1, .12), (-1, -.55, .16), (.75, .9, .22))]


def materiali(bpy):
    """i denti in più con i colori dello shader del gioco (denti_squalo)"""
    def rampa(nt, da, a, fuori): n = nt.nodes.new('ShaderNodeMapRange'); n.interpolation_type = 'SMOOTHSTEP'; n.inputs['From Min'].default_value, n.inputs['From Max'].default_value = da, a; n.inputs['To Min'].default_value, n.inputs['To Max'].default_value = fuori; return n
    def misto(nt, f, a, b):
        n = nt.nodes.new('ShaderNodeMix'); n.data_type = 'RGBA'; nt.links.new(f, n.inputs['Factor'])
        for i, x in ((6, a), (7, b)):
            if isinstance(x, tuple): n.inputs[i].default_value = (*x, 1)
            else: nt.links.new(x, n.inputs[i])
        return n.outputs[2]
    lin = lambda c: tuple(((x + .055) / 1.055) ** 2.4 if x > .04045 else x / 12.92 for x in c)
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        nt = m.node_tree; b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if b is None or not m.name.startswith('denti'): continue
        uv = nt.nodes.new('ShaderNodeUVMap'); s = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(uv.outputs[0], s.inputs[0]); inv = nt.nodes.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1; nt.links.new(s.outputs[1], inv.inputs[1]); v = inv.outputs[0]         # (Blender gira la v del glTF)
        r1, r2, r3 = rampa(nt, 0, .38, (0, 1)), rampa(nt, .45, 1, (0, 1)), nt.nodes.new('ShaderNodeMapRange'); [nt.links.new(v, r.inputs[0]) for r in (r1, r2)]; nt.links.new(s.outputs[0], r3.inputs[0]); r3.inputs['To Max'].default_value = .58; c = misto(nt, r1.outputs[0], lin((.30, .10, .09)), lin((.44, .37, .29))); c = misto(nt, r2.outputs[0], c, lin((.62, .56, .46))); c = misto(nt, r3.outputs[0], c, (0., 0., 0.))
        for l in list(b.inputs['Base Color'].links): nt.links.remove(l)
        nt.links.new(c, b.inputs['Base Color'])


def scatta(quali, lato=460, campioni=28):
    import bpy, time
    from mathutils import Matrix, Vector
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 24; bpy.ops.import_scene.gltf(filepath=B.LAVORO + '/mostro_squalo_A2_pose.glb'); materiali(bpy)
    for o in list(bpy.data.objects):
        if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
    # Blender ricalcola le normali scritte nel file rispetto a quelle del riposo, e la gengiva che a riposo è piegata verrebbe nera: lì si fanno calcolare a lui
    pelle = next(o for o in bpy.data.objects if o.type == 'MESH' and o.vertex_groups); bpy.context.view_layer.objects.active = pelle; pelle.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
    for o in [o for o in bpy.data.objects if o.type == 'MESH' and o.data.materials and o.data.materials[0]]:
        if o.data.materials[0].name.startswith('carne'): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
    for o in [o for o in bpy.data.objects if o.type == 'MESH' and o.data.materials and o.data.materials[0]]:
        n = o.data.materials[0].name; x = [v.co.x for v in o.data.vertices]
        if n.startswith('carne') and max(x) - min(x) > .25: bpy.context.view_layer.objects.active = o; bpy.ops.mesh.customdata_custom_splitnormals_clear()
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); print('OSSA in Blender:', len(arm.data.bones), 'azioni', [a.name for a in bpy.data.actions])
    # pavimento scuro, mondo grigio, una luce grande di lato, un riempimento e il controluce viola del gioco
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0)); p = bpy.context.object; m = bpy.data.materials.new('pavimento'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.020, .021, .024, 1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .55; p.data.materials.append(m)
    w = bpy.data.worlds.new('mondo'); sc.world = w; w.use_nodes = True; nt = w.node_tree; b = nt.nodes['Background']; b.inputs[0].default_value = (.20, .21, .24, 1); lp = nt.nodes.new('ShaderNodeLightPath'); mr = nt.nodes.new('ShaderNodeMapRange'); nt.links.new(lp.outputs['Is Camera Ray'], mr.inputs[0]); mr.inputs['To Min'].default_value, mr.inputs['To Max'].default_value = .5, .05; nt.links.new(mr.outputs[0], b.inputs[1]); luci = []         # (chi guarda vede quasi nero)
    for n, e, d, col in (('chiave', 420, 1.6, (1, .95, .88)), ('riempimento', 90, 3., (.75, .85, 1)), ('controluce', 300, 1.4, (.72, .5, 1))): l = bpy.data.lights.new(n, 'AREA'); l.energy = e; l.size = d; l.color = col; o = bpy.data.objects.new(n, l); sc.collection.objects.link(o); luci.append(o)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.sensor_width = 36; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = campioni; sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.cycles.max_bounces = 4; sc.render.resolution_x = sc.render.resolution_y = lato; sc.render.threads_mode = 'FIXED'; sc.render.threads = 4; sc.view_settings.view_transform = 'AgX'; sc.view_settings.exposure = .35; sc.render.use_persistent_data = True
    guarda = lambda o, da, a: setattr(o, 'matrix_world', Matrix.LocRotScale(Vector(da), (Vector(a) - Vector(da)).to_track_quat('-Z', 'Y'), None))
    for k in quali:
        sc.frame_set((k // (10 if k >= 40 else 1) + 1) * 24)
        for i, (c, d, l) in enumerate(inquadrature(k)):
            t = time.time(); d = d / np.linalg.norm(d); f = 70 if l > 1.5 else 45 if k < 40 else 28; cam.data.lens = f; dist = l * f / 36; cc = c + d * dist
            if cc[2] < .06: cc[2] = .06
            guarda(cam, cc, c); la = np.cross(d, (0, 0, 1)); la /= np.linalg.norm(la); s = max(l, 1.) / 2.4
            for o, v, q in zip(luci, (d * .9 - la * 1.3 + np.array((0, 0, 1.5)), d * 1. + la * 1.5 + np.array((0, 0, .2)), -d * 1.5 + la * .9 + np.array((0, 0, 1.3))), (1, 1, 1)): guarda(o, c + v * 2.2 * s, c); o.data.size = {'chiave': 1.6, 'riempimento': 3., 'controluce': 1.4}[o.name] * s
            for o, e in zip(luci, (330, 70, 330)): o.data.energy = e * s * s
            sc.render.filepath = f'{CARTELLA}/{k}_{i}.png'; bpy.ops.render.render(write_still=True); print('SCATTO', k, i, round(time.time() - t, 1), 's', flush=True)


def monta(uscita, lato=460, colonne=6, qualita=84, quali=None):
    """il foglio: tre inquadrature per posa, il nome sopra; sotto 1,45 MB"""
    from PIL import Image, ImageDraw, ImageFont
    quali = quali or [(k, t) for k, (t, _) in enumerate(PS.TUTTE)]; righe = -(-len(quali) * 3 // colonne); A = Image.new('RGB', (lato * colonne, (lato + 26) * righe), (14, 15, 18)); dr = ImageDraw.Draw(A)
    try: fo = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 17)
    except OSError: fo = ImageFont.load_default()
    for j, (k, t) in enumerate(quali):
        for i in range(3):
            q = j * 3 + i; x, y = q % colonne * lato, q // colonne * (lato + 26); f = f'{CARTELLA}/{k}_{i}.png'
            if os.path.exists(f): A.paste(Image.open(f).convert('RGB').resize((lato, lato), Image.LANCZOS), (x, y + 26))
            if i == 0: dr.text((x + 8, y + 3), t, (225, 225, 230), fo)
    os.makedirs(os.path.dirname(os.path.abspath(uscita)), exist_ok=True)
    while True:
        A.save(uscita, quality=qualita, optimize=True, progressive=True)
        if os.path.getsize(uscita) < 1.45e6 or qualita < 50: break
        qualita -= 4
    print('FOGLIO', uscita, A.size, round(os.path.getsize(uscita) / 1e6, 2), 'MB, qualità', qualita)


if __name__ == '__main__':
    n = [int(x) for x in sys.argv[3:]]
    if sys.argv[1] == 'scatta': scatta([int(x) for x in sys.argv[2].split(',')], *n)
    elif sys.argv[1] == 'bocca': monta(sys.argv[2], *(n or [560]), colonne=3, quali=[(40, 'bocca spalancata, vista da mezzo metro'), (50, 'morso con la mascella protesa, visto da mezzo metro')])
    else: monta(sys.argv[2], *n)
