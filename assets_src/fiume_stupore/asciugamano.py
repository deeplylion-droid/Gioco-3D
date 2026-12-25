"""L'asciugamano della Galleria della nanna: una spugna che lei ti tira su fino al mento (risalita_fiume.md, 4). Due forme: raccolto
sugli stinchi (di serie) e «su» (dal mento alle ginocchia, coi lembi che scendono sul bordo della ciambella); in mezzo
«onda», la piega che corre mentre sale. Coordinate della ciambella: davanti = +Y di Blender = -Z di Godot.
Uso: /home/user/tools/blender-venv/bin/python assets_src/fiume_stupore/asciugamano.py"""
import math, os
import bpy
import numpy as np
from PIL import Image, ImageFilter
QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'fiume_stupore')
NX, NY = 48, 64
rng = np.random.default_rng(3)


def rumore(h, w, f, seme):
    r = np.random.default_rng(seme).random((f, f)).astype(np.float32)
    return np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255


def corpo(y, x):
    """L'altezza del corpo sdraiato sotto la spugna: petto, pancia, le due cosce che salgono al ginocchio, gli stinchi."""
    prof = np.interp(y, [-0.34, -0.1, 0.1, 0.3, 0.45, 0.6, 0.7], [0.345, 0.36, 0.375, 0.39, 0.378, 0.345, 0.31])   # (misurato sulle gambe vere)
    gambe = np.exp(-((np.abs(x) - 0.14) / 0.11) ** 2)
    solco = np.interp(y, [-0.1, 0.1, 0.35, 0.7], [0, 0.02, 0.035, 0.02])
    return prof - solco * (1 - gambe)


u = np.linspace(-1, 1, NX + 1)
v = np.linspace(0, 1, NY + 1)
U, V = np.meshgrid(u, v)
pieghe = (rumore(NY + 1, NX + 1, 7, 1) - .5) * 0.035 + (rumore(NY + 1, NX + 1, 14, 2) - .5) * 0.014
# «su»
Xs = U * 0.47 * (1 + 0.04 * np.sin(V * 9))
Ys = -0.31 + V * 0.93 + 0.02 * np.sin(U * 6)
lato = np.clip((np.abs(Xs) - 0.26) / 0.22, 0, 1)
Zs = corpo(Ys, Xs) + 0.012 + pieghe * (1 - lato * 0.4)
bordo = 0.335 - 0.05 * lato ** 2
Zs = Zs * (1 - lato ** 1.5) + (bordo + pieghe) * lato ** 1.5
# il lembo vicino al mento è arrotolato
Zs += 0.022 * np.exp(-((V - 0.02) / 0.03) ** 2)
# raccolto: tutto fra le ginocchia e gli stivali, a fisarmonica
Yb = 0.33 + V * 0.24 + 0.012 * np.sin(U * 7 + V * 4)
Xb = U * 0.40 + 0.03 * np.sin(V * 11)
Zb = corpo(Yb, Xb) + 0.010 + 0.024 * np.abs(np.sin(V * 15 + U * 1.5 + pieghe * 40)) + pieghe * 0.4
lb = np.clip((np.abs(Xb) - 0.24) / 0.18, 0, 1)
Zb = Zb * (1 - lb ** 1.6) + 0.332 * lb ** 1.6 + 0.012 * np.abs(np.sin(V * 17))
# i due orli del mucchio stanno appoggiati, non per aria
or_ = np.exp(-(V / 0.07) ** 2) + np.exp(-((1 - V) / 0.07) ** 2)
Zb = Zb * (1 - or_) + (corpo(Yb, Xb) * (1 - lb) + 0.325 * lb - 0.004) * or_
# a metà strada: il lembo alto già su, il resto tirato
t = np.clip(1.25 - V * 1.1, 0, 1)
Yo = Yb * (1 - t) + (Ys * 0.55 + Yb * 0.45) * t
Xo = Xb * 0.5 + Xs * 0.5
Zo = np.maximum(corpo(Yo, Xo) + 0.012, 0.332) + 0.045 * np.exp(-((V - 0.35) / 0.16) ** 2) + 0.02 * np.abs(np.sin(V * 13 + U * 2))

bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new('asciugamano')
idx = lambda j, i: j * (NX + 1) + i
P = np.stack([Xb, Yb, Zb], -1).reshape(-1, 3)
F = [(idx(j, i), idx(j, i + 1), idx(j + 1, i + 1), idx(j + 1, i)) for j in range(NY) for i in range(NX)]
me.from_pydata(P.tolist(), [], F)
uv = me.uv_layers.new(name='UVMap')
for p in me.polygons:
    p.use_smooth = True
    for l in p.loop_indices:
        k = me.loops[l].vertex_index
        uv.data[l].uv = ((k % (NX + 1)) / NX, 1 - (k // (NX + 1)) / NY)
o = bpy.data.objects.new('Asciugamano', me)
bpy.context.scene.collection.objects.link(o)
o.shape_key_add(name='Basis')
for nome, (X, Y, Z) in {'su': (Xs, Ys, Zs), 'onda': (Xo, Yo, Zo)}.items():
    k = o.shape_key_add(name=nome)
    for i, q in enumerate(np.stack([X, Y, Z], -1).reshape(-1, 3)):
        k.data[i].co = q

# la spugna: righe larghe, scolorite dal cloro
w = h = 1024
r = rumore(h, w, 9, 5)[..., None]
g = np.random.default_rng(8).normal(0, 1, (h, w)).astype(np.float32)
g = np.asarray(Image.fromarray(((g - g.min()) / (g.max() - g.min()) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.4)), np.float32)
g = (g - g.mean()) / g.std()
yy = np.arange(h)[:, None]
riga = ((yy // 73) % 4 == 1).astype(np.float32)[..., None] * np.ones((1, w, 1))
col = np.array((214, 208, 196)) * (1 - riga) + np.array((92, 128, 158)) * riga
col = col * (0.72 + 0.35 * r) * (1 + 0.055 * g[..., None])
Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save('/tmp/spugna_col.jpg', quality=90)
gx = np.gradient(g, axis=1) * 0.35
gy = np.gradient(g, axis=0) * 0.35
n = np.stack([-gx, gy, np.ones_like(gx)], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save('/tmp/spugna_nrm.png')
m = bpy.data.materials.new('spugna')
m.use_nodes = True
nt = m.node_tree
b = nt.nodes['Principled BSDF']
b.inputs['Roughness'].default_value = 0.95
tc = nt.nodes.new('ShaderNodeTexImage'); tc.image = bpy.data.images.load('/tmp/spugna_col.jpg')
nt.links.new(tc.outputs['Color'], b.inputs['Base Color'])
tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = bpy.data.images.load('/tmp/spugna_nrm.png'); tn.image.colorspace_settings.name = 'Non-Color'
nm = nt.nodes.new('ShaderNodeNormalMap')
nt.links.new(tn.outputs['Color'], nm.inputs['Color']); nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
m.use_backface_culling = False
me.materials.append(m)
o.select_set(True)
bpy.context.view_layer.objects.active = o
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'asciugamano.glb'), export_format='GLB', use_selection=True, export_yup=True,
                          export_image_format='JPEG', export_image_quality=88, export_morph=True, export_morph_normal=True)
print('FATTO asciugamano', len(F) * 2)
