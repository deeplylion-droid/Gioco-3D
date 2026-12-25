"""Chi dorme nella foto (interfaccia, sezione 4: una luna per ogni notte). Tu, per terra su un fianco, raggomitolato, col
cappuccio della giacca arancione tirato su: mai il viso. E l'asciugamano a righe che i bambini ti hanno messo sopra, simulato
come stoffa; lo stesso, caduto per terra, è quello che trovi quando ti alzi.
Escono in godot/assets/models/dorme/: dorme.glb (il corpo), coperta.glb (l'asciugamano su di te), asciugamano.glb (per terra).
Origine sotto il fianco, sul pavimento; la testa verso +X, il petto verso +Z (Godot).
Uso: /home/user/tools/blender-venv/bin/python assets_src/dorme/genera_dorme.py [anteprima.png]
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.normpath(os.path.join(QUI, "..", "..", "godot", "assets", "models", "dorme"))
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene


def materiale(nome, colore, ruvido=0.8):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colore, 1)
    b.inputs["Roughness"].default_value = ruvido
    return m


def attiva(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def applica(o):
    attiva(o)
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def grinze(o, dove, forza, passo, giro):
    """Le pieghe della stoffa dove si piega: creste lungo una direzione, forti vicino a [dove] e spente a 20 cm."""
    me = o.data
    n = len(me.vertices)
    v = np.empty(n * 3, np.float32)
    nor = np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", v)
    me.vertices.foreach_get("normal", nor)
    v, nor = v.reshape(-1, 3), nor.reshape(-1, 3)
    rng = np.random.default_rng(int(abs(dove[0]) * 1000) + 3)
    d = v - np.array(dove, np.float32)
    r = np.linalg.norm(d, axis=1)
    a = np.array([math.cos(giro), math.sin(giro), 0.35], np.float32)
    a /= np.linalg.norm(a)
    fase = (d @ a) / passo * 2 * math.pi + 1.7 * np.sin(v[:, 2] * 24 + rng.random() * 6) + 1.1 * np.sin(v[:, 0] * 19 + v[:, 1] * 15)
    cresta = 1 - np.abs(np.sin(fase * 0.5))            # creste strette, valli larghe: è tela, non gomma
    k = np.exp(-(r / 0.13) ** 2) * forza * (cresta ** 1.6 - 0.35)
    v += nor * k[:, None]
    me.vertices.foreach_set("co", v.ravel())
    me.update()


def anello(nome, centro, asse, rx, ry, spesso, mat):
    """Un orlo elastico: polsini, vita, bordo del cappuccio."""
    bpy.ops.mesh.primitive_torus_add(major_radius=1, minor_radius=spesso / max(rx, ry), major_segments=40, minor_segments=8, location=centro)
    o = bpy.context.object
    o.name = nome
    o.rotation_euler = Vector(asse).to_track_quat("Z", "Y").to_euler()
    o.scale = (rx, ry, max(rx, ry))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def fascia(o, mat, dentro):
    """Le strisce che riflettono, cucite sulla giacca: i triangoli dentro la fascia prendono l'altro materiale."""
    o.data.materials.append(mat)
    i = len(o.data.materials) - 1
    for p in o.data.polygons:
        if dentro(p.center):
            p.material_index = i


def salsiccia(nome, punti, mat, livelli=2, pieghe=0.012, scala=0.09):
    """Un arto dallo scheletro: punti (x, y, z, raggio). Skin, suddivisione, e le pieghe della stoffa."""
    me = bpy.data.meshes.new(nome)
    me.from_pydata([p[:3] for p in punti], [(i, i + 1) for i in range(len(punti) - 1)], [])
    o = bpy.data.objects.new(nome, me)
    S.collection.objects.link(o)
    sk = o.modifiers.new("skin", "SKIN")
    sk.use_smooth_shade = True
    for i, p in enumerate(punti):
        o.data.skin_vertices[0].data[i].radius = (p[3], p[3] * (p[4] if len(p) > 4 else 1.0))
    sub = o.modifiers.new("sub", "SUBSURF")
    sub.levels = sub.render_levels = livelli
    if pieghe:
        for k, (s, f) in enumerate(((scala, pieghe), (scala * 0.4, pieghe * 0.45))):
            t = bpy.data.textures.new(f"{nome}{k}", "CLOUDS")
            t.noise_scale = s
            d = o.modifiers.new(f"pieghe{k}", "DISPLACE")
            d.texture = t
            d.strength = f * 2
            d.texture_coords = "GLOBAL"
    applica(o)
    o.data.materials.append(mat)
    return o


# (Blender: Z in alto. Testa verso +X, petto verso -Y, che in Godot diventa +Z.)
arancio = materiale("giacca", (0.60, 0.150, 0.022), 0.62)
buio = materiale("buio", (0.006, 0.005, 0.005), 1.0)
riflette = materiale("riflette", (0.78, 0.80, 0.74), 0.32)
orlo = materiale("orlo", (0.34, 0.080, 0.014), 0.85)
blu = materiale("pantaloni", (0.030, 0.042, 0.075), 0.9)
nero = materiale("scarponi", (0.012, 0.012, 0.014), 0.55)
guanto = materiale("guanto", (0.62, 0.60, 0.55), 0.8)
corpo = [
    # il busto, curvo in avanti
    salsiccia("busto", [(-0.02, 0.05, 0.165, 0.165, 0.9), (0.16, 0.085, 0.17, 0.165, 0.9), (0.34, 0.07, 0.18, 0.175, 1.0), (0.47, 0.02, 0.185, 0.15, 1.05), (0.55, -0.02, 0.17, 0.09)], arancio, 4, 0.016, 0.10),
    # il cappuccio, sulla testa che si appoggia al braccio
    salsiccia("cappuccio", [(0.50, -0.01, 0.17, 0.125), (0.60, -0.075, 0.175, 0.142, 1.0), (0.70, -0.135, 0.155, 0.128, 0.95), (0.765, -0.155, 0.150, 0.085), (0.80, -0.150, 0.150, 0.030)], arancio, 4, 0.012, 0.06),
    # il braccio di sotto fa da cuscino, quello di sopra è raccolto davanti
    salsiccia("braccio_sotto", [(0.44, -0.06, 0.10, 0.075), (0.52, -0.28, 0.065, 0.062), (0.70, -0.30, 0.055, 0.052), (0.82, -0.20, 0.05, 0.046)], arancio, 3, 0.010, 0.06),
    salsiccia("braccio_sopra", [(0.44, 0.0, 0.30, 0.078), (0.30, -0.20, 0.27, 0.068), (0.24, -0.27, 0.22, 0.062), (0.42, -0.40, 0.10, 0.052), (0.47, -0.42, 0.075, 0.045)], arancio, 3, 0.012, 0.06),
    salsiccia("mano_sopra", [(0.47, -0.42, 0.07, 0.040), (0.53, -0.44, 0.05, 0.042, 0.6), (0.59, -0.43, 0.035, 0.026, 0.6)], guanto, 2, 0.0),
    salsiccia("mano_sotto", [(0.81, -0.20, 0.05, 0.038), (0.87, -0.16, 0.04, 0.040, 0.6), (0.92, -0.13, 0.03, 0.025, 0.6)], guanto, 2, 0.0),
    # le gambe piegate
    salsiccia("gamba_sotto", [(-0.05, 0.05, 0.12, 0.105), (-0.20, -0.22, 0.095, 0.088), (-0.27, -0.40, 0.08, 0.075), (-0.44, -0.28, 0.07, 0.062), (-0.62, -0.13, 0.065, 0.056)], blu, 3, 0.012, 0.08),
    salsiccia("gamba_sopra", [(-0.05, 0.04, 0.24, 0.112), (-0.12, -0.22, 0.24, 0.092), (-0.17, -0.38, 0.215, 0.078), (-0.35, -0.24, 0.17, 0.065), (-0.54, -0.07, 0.135, 0.057)], blu, 3, 0.012, 0.08),
    salsiccia("piede_sotto", [(-0.61, -0.14, 0.06, 0.055), (-0.70, -0.09, 0.055, 0.054), (-0.76, -0.19, 0.05, 0.048, 0.8), (-0.80, -0.27, 0.045, 0.038, 0.8)], nero, 2, 0.0),
    salsiccia("piede_sopra", [(-0.53, -0.08, 0.135, 0.056), (-0.62, -0.03, 0.13, 0.055), (-0.69, -0.12, 0.12, 0.048, 0.8), (-0.735, -0.20, 0.11, 0.038, 0.8)], nero, 2, 0.0),
]
per_nome = {o.name: o for o in corpo}
# la bocca del cappuccio: buia, girata verso l'avambraccio; dentro non si vede niente, mai
bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=16, location=(0.675, -0.225, 0.128))
bocca = bpy.context.object
bocca.name = "bocca"
bocca.scale = (0.088, 0.045, 0.078)
bocca.rotation_euler = (0.25, 0.12, 0.28)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bocca.data.materials.append(buio)
corpo.append(bocca)
corpo.append(anello("bordo_cappuccio", (0.677, -0.232, 0.128), (0.25, -1, -0.22), 0.093, 0.083, 0.011, orlo))
corpo.append(anello("vita", (-0.055, 0.045, 0.165), (-1, -0.12, 0), 0.158, 0.150, 0.020, orlo))
corpo.append(anello("polso_sotto", (0.80, -0.212, 0.052), (0.77, 0.6, 0), 0.047, 0.047, 0.010, orlo))
corpo.append(anello("polso_sopra", (0.455, -0.415, 0.082), (0.8, -0.35, -0.45), 0.047, 0.047, 0.010, orlo))
corpo.append(anello("caviglia_sopra", (-0.525, -0.085, 0.137), (-0.8, 0.6, -0.1), 0.062, 0.062, 0.010, blu))
corpo.append(anello("caviglia_sotto", (-0.605, -0.145, 0.066), (-0.8, 0.6, 0), 0.060, 0.056, 0.010, blu))
for n, d, f, p, g in (("busto", (0.02, -0.08, 0.22), 0.020, 0.040, 1.2), ("busto", (0.28, -0.08, 0.20), 0.016, 0.048, 0.4), ("busto", (0.42, 0.06, 0.32), 0.016, 0.050, 0.9),
                      ("braccio_sopra", (0.30, -0.20, 0.27), 0.018, 0.030, 0.6), ("braccio_sopra", (0.27, -0.29, 0.20), 0.016, 0.026, 1.4),
                      ("braccio_sotto", (0.54, -0.28, 0.07), 0.014, 0.028, 0.2), ("cappuccio", (0.54, -0.05, 0.22), 0.014, 0.040, 0.3), ("cappuccio", (0.62, -0.02, 0.26), 0.010, 0.050, 1.1),
                      ("gamba_sopra", (-0.10, -0.12, 0.27), 0.020, 0.040, 1.3), ("gamba_sopra", (-0.19, -0.36, 0.22), 0.016, 0.030, 0.4), ("gamba_sopra", (-0.46, -0.14, 0.16), 0.014, 0.030, 0.8),
                      ("gamba_sotto", (-0.27, -0.38, 0.10), 0.014, 0.030, 0.4), ("gamba_sotto", (-0.55, -0.18, 0.08), 0.012, 0.028, 0.8)):
    grinze(per_nome[n], d, f, p, g)
fascia(per_nome["busto"], riflette, lambda c: 0.115 < c.x < 0.165)
fascia(per_nome["braccio_sopra"], riflette, lambda c: 0.355 < c.x + (c.y + 0.35) * 0.55 < 0.395 and c.z < 0.2)

for o in corpo:
    me = o.data
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3)
    # (schiacciato sul pavimento, dove pesa)
    v[:, 2] = np.where(v[:, 2] < 0.02, 0.004 + (v[:, 2] - 0.02) * 0.05 + 0.016, v[:, 2])
    me.vertices.foreach_set("co", v.ravel())
    me.update()
    for p in me.polygons:
        p.use_smooth = True


# --- l'asciugamano: 90 x 170 cm, righe turchesi e bianche, spugna ---

def righe(percorso):
    from PIL import Image
    w, h = 512, 1024
    rng = np.random.default_rng(5)
    y = np.arange(h) / h
    im = np.zeros((h, w, 3), np.float32)
    im[:] = (226, 219, 200)
    n = 11
    for i in range(n):
        if i % 2 == 0:
            a, b = i / n, (i + 1) / n
            im[(y >= a) & (y < b)] = (44, 142, 150)
    for a in (0.035, 0.955):
        im[(y > a) & (y < a + 0.010)] = (206, 92, 40)
    # stinto dal sole e dal sale, la spugna, le macchie
    big = np.array(Image.fromarray((rng.random((24, 12)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255
    fine = rng.random((h, w)).astype(np.float32)
    im = im * (0.80 + 0.22 * big[..., None]) * (0.90 + 0.14 * fine[..., None])
    grigio = im.mean(2, keepdims=True)
    im = grigio + (im - grigio) * 0.86
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(percorso, quality=90)


tex = os.path.join(FUORI, "asciugamano_righe.jpg")
righe(tex)


def stoffa(nome, dove, giro, z, ostacoli, fotogrammi, increspa=0.0):
    nx, ny = 46, 86
    lx, ly = 0.90, 1.70
    vs, fs, uv = [], [], []
    rng = np.random.default_rng(len(nome))
    for j in range(ny):
        for i in range(nx):
            u, v = i / (nx - 1), j / (ny - 1)
            alto = z + increspa * (math.sin(u * 9 + v * 4) + math.sin(v * 13 + 1.0)) + 0.004 * rng.random()
            vs.append(((u - 0.5) * lx * (1 - increspa * 2.5), (v - 0.5) * ly * (1 - increspa * 3.5), alto))
            uv.append((u, v))
    for j in range(ny - 1):
        for i in range(nx - 1):
            a = j * nx + i
            fs.append((a, a + 1, a + nx + 1, a + nx))
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    l = me.uv_layers.new(name="UVMap")
    for lp in me.loops:
        l.data[lp.index].uv = uv[lp.vertex_index]
    o = bpy.data.objects.new(nome, me)
    S.collection.objects.link(o)
    o.location = dove
    o.rotation_euler = (0, 0, giro)
    c = o.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality = 8
    s.mass = 0.45
    s.tension_stiffness = s.compression_stiffness = 14
    s.shear_stiffness = 5
    s.bending_stiffness = 0.35
    s.air_damping = 1.6
    c.collision_settings.distance_min = 0.006
    c.collision_settings.collision_quality = 4
    c.collision_settings.use_self_collision = True
    c.collision_settings.self_distance_min = 0.006
    c.point_cache.frame_start = 1
    c.point_cache.frame_end = fotogrammi
    for q in ostacoli:
        if "Collision" not in q.modifiers:
            q.modifiers.new("Collision", "COLLISION")
            q.collision.thickness_outer = 0.008
            q.collision.cloth_friction = 25
    S.frame_end = fotogrammi
    for f in range(1, fotogrammi + 1):
        S.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    nuovo = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = nuovo
    # (leggero: il pacchetto dell'interfaccia è di 1 MB. Una pelle sola, a due facce, e la metà dei triangoli piatti)
    d = o.modifiers.new("meno", "DECIMATE")
    d.ratio = 0.62
    applica(o)
    m = bpy.data.materials.get("spugna")
    if m is None:
        m = materiale("spugna", (1, 1, 1), 0.95)
        m.use_backface_culling = False
        n = m.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(tex)
        m.node_tree.links.new(n.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


bpy.ops.mesh.primitive_plane_add(size=6)
terra = bpy.context.object
terra.name = "terra"
coperta = stoffa("coperta", (-0.10, -0.12, 0.0), math.pi / 2 + 0.16, 0.50, corpo + [terra], 90)
for o in corpo:
    o.modifiers.clear()
caduto = stoffa("asciugamano", (3.0, 0, 0), 0.4, 0.16, [terra], 70, 0.055)
caduto.location.x -= 3.0


def esporta(oggetti, nome, unisci):
    # (senza immagini dentro: la spugna la mette il gioco, la stessa per tutti e due; vedi Spugna in LuneSulMuro)
    bpy.ops.object.select_all(action="DESELECT")
    cp = []
    for o in oggetti:
        c = o.copy()
        c.data = o.data.copy()
        S.collection.objects.link(c)
        cp.append(c)
        c.select_set(True)
    bpy.context.view_layer.objects.active = cp[0]
    if unisci:
        bpy.ops.object.join()
        d = bpy.context.view_layer.objects.active.modifiers.new("meno", "DECIMATE")
        d.ratio = 0.24
        bpy.ops.object.modifier_apply(modifier="meno")
    o = bpy.context.view_layer.objects.active
    o.name = nome
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(FUORI, nome + ".glb"), use_selection=True, export_apply=True, export_yup=True,
                              export_image_format="NONE")
    print(nome, sum(len(p.vertices) - 2 for p in o.data.polygons), "triangoli")
    bpy.data.objects.remove(o, do_unlink=True)


esporta(corpo, "dorme", True)
esporta([coperta], "coperta", False)
esporta([caduto], "asciugamano", False)

if len(sys.argv) > 1:
    caduto.location = (1.7, 0.2, 0)
    terra.data.materials.append(materiale("terra", (0.12, 0.11, 0.10), 0.6))
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    S.collection.objects.link(cam)
    cam.location = (0.4, -2.4, 1.25)
    cam.rotation_euler = (Vector((0.35, 0, 0.1)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 30
    S.camera = cam
    for p, e, s in (((-1.5, -2, 2.2), 90, 0.5), ((2, 1.5, 1.5), 30, 1)):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA"))
        l.data.energy, l.data.size = e, s
        l.location = p
        l.rotation_euler = (Vector((0, 0, 0)) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
        S.collection.objects.link(l)
    S.render.engine = "CYCLES"
    S.cycles.samples = 24
    S.cycles.use_denoising = True
    S.render.resolution_x, S.render.resolution_y = 800, 450
    S.view_settings.view_transform = "AgX"
    for i, (v, f) in enumerate(((True, "a"), (False, "b"))):
        coperta.hide_render = not v
        S.render.filepath = sys.argv[1].replace(".png", f"_{f}.png")
        bpy.ops.render.render(write_still=True)
