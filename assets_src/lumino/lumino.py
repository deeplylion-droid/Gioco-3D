"""Il lumino da notte: una medusa di plastica anni '90, 12 cm, infilata in una presa. Dorme: un occhio solo chiuso e un
sorriso. Godot: Y in alto, il dietro a contatto col muro (z = 0), guarda verso +Z.
Uso: /home/user/tools/blender-venv/bin/python assets_src/lumino/lumino.py   -> godot/assets/lumino/lumino.glb"""
import bpy, math, os
from mathutils import Vector
QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.join(QUI, "../../godot/assets/lumino/lumino.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
col = bpy.context.scene.collection


def mat(nome, c, ruvido=0.4):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = ruvido
    return m


def ogg(nome, vert, facce, m, liscio=True):
    me = bpy.data.meshes.new(nome); me.from_pydata([Vector(v) for v in vert], [], facce); me.update()
    for p in me.polygons: p.use_smooth = liscio
    me.materials.append(m); o = bpy.data.objects.new(nome, me); col.objects.link(o)
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-6); bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT"); o.select_set(False)
    return o


# in Blender: x destra, z alto, -y verso chi guarda (l'esportatore gira in Y in alto: -y diventa +Z)
def griglia(f, nu, nv, chiudi=False):
    v = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
    q = [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i) for j in range(nv) for i in range(nu)]
    return v, q


def tubo(punti, raggi, n=8):
    v, q = [], []
    for k, (p, r) in enumerate(zip(punti, raggi)):
        p = Vector(p); d = (Vector(punti[min(k + 1, len(punti) - 1)]) - Vector(punti[max(k - 1, 0)])).normalized()
        a = d.cross(Vector((0, 1, 0))); a = (a if a.length > 0.1 else d.cross(Vector((1, 0, 0)))).normalized(); b = d.cross(a)
        v += [p + (a * math.cos(t) + b * math.sin(t)) * r for t in (2 * math.pi * i / n for i in range(n))]
        if k: q += [((k - 1) * n + i, (k - 1) * n + (i + 1) % n, k * n + (i + 1) % n, k * n + i) for i in range(n)]
    q += [tuple(range(n))[::-1], tuple((len(punti) - 1) * n + i for i in range(n))]
    return v, q


LAR, ALT, SPO = 0.052, 0.060, 0.042      # mezza larghezza, altezza e sporgenza della cupola
BASE = 0.018                               # la cupola parte a 1,8 cm sopra l'origine

plastica, latte, acqua, viso, presa = (mat("lumino_plastica", (.86, .80, .72), .45), mat("lumino_cupola", (.93, .88, .88), .25),
    mat("lumino_acqua", (.95, .45, .62), .1), mat("lumino_viso", (.20, .10, .13), .5), mat("lumino_presa", (.72, .69, .60), .55))


def cupola(scala, base=BASE):
    def f(u, w):
        a = math.pi * u; e = w * math.pi / 2                       # mezzo giro davanti, dal bordo alla cima
        r = math.cos(e) ** 0.8
        onda = 1 + 0.035 * math.cos(a * 10) * (1 - w) ** 3          # l'orlo ondulato
        return (math.cos(a) * LAR * scala * r * onda, -0.012 - math.sin(a) * SPO * scala * r * onda, base + ALT * scala * math.sin(e) ** 0.9)
    return f


v, q = griglia(cupola(1.0), 28, 12); ogg("Cupola", v, q, latte)
# l'acqua dentro: la stessa forma più piccola, tagliata a sei decimi
f = cupola(0.90, BASE + 0.001)
v, q = griglia(lambda u, w: f(u, w * 0.45), 20, 5)
n = len(v); cima = v[-21:]; v += [(p[0] * 0.02, -0.013, p[2]) for p in cima]
q += [(n - 21 + i, n - 20 + i, n + i + 1, n + i) for i in range(20)]
ogg("Acqua", v, q, acqua)


# il corpo di plastica: la piastra dietro la cupola e l'orlo sotto
def disco(u, w):
    a = math.pi * u
    return (math.cos(a) * LAR * 1.04 * w, -0.012 - math.sin(a) * SPO * 1.04 * w, BASE - 0.0005)
v, q = griglia(disco, 28, 2); ogg("Orlo", v, q, plastica)
def dietro(u, w):
    a = math.pi * u
    return (math.cos(a) * LAR * 1.03 * w, -0.012, BASE + math.sin(a) ** 0.9 * ALT * 1.02 * w)
v, q = griglia(dietro, 24, 2); ogg("Schiena", v, q, plastica)
# cinque tentacolini grassi, corti, arricciati in punta
for i, x in enumerate((-.036, -.018, 0, .018, .036)):
    lato = -1 if x < 0 else 1; lun = .034 + .008 * ((i * 7) % 3)
    p = [(x + lato * .006 * math.sin(t * 3.0) * t, -0.026 - .010 * math.sin(t * 2.6), BASE - lun * t) for t in (k / 8 for k in range(9))]
    v, q = tubo(p, [.0078 * (1 - .55 * t / 8) for t in range(9)]); ogg("Tentacolo%d" % i, v, q, plastica)


# il viso in rilievo: l'occhio chiuso (uno solo), tre ciglia, il sorriso
def sulla_cupola(x, z, fuori=.0012):
    e = math.asin(min(max((z - BASE) / ALT, 0), 1) ** (1 / 0.9)); r = math.cos(e) ** 0.8
    c = min(max(x / (LAR * r), -1), 1)
    return (x, -0.012 - math.sqrt(1 - c * c) * SPO * r - fuori, z)
def segno(nome, punti, r):
    v, q = tubo([sulla_cupola(*p) for p in punti], [r * (.55 if k in (0, len(punti) - 1) else 1) for k in range(len(punti))], 6); ogg(nome, v, q, viso)
segno("Occhio", [(.015 * math.cos(math.pi + math.pi * t / 8), .054 + .008 * math.sin(math.pi + math.pi * t / 8)) for t in range(9)], .0013)
for i, a in enumerate((-50, -90, -130)):
    a = math.radians(a); segno("Ciglio%d" % i, [(.015 * math.cos(a) * (1 + .3 * k), .054 + .008 * math.sin(a) * (1 + .5 * k)) for k in (0, .5, 1)], .0009)
segno("Bocca", [(.021 * math.cos(math.pi * 1.12 + math.pi * .76 * t / 10), .039 + .011 * math.sin(math.pi * 1.12 + math.pi * .76 * t / 10)) for t in range(11)], .0013)


# la presa anni '90 a muro, più larga del lumino: si riconosce anche quando il lumino non c'è
def smussata(l, a, s, y0, y1):
    v = []
    for y, k in ((0, 1), (y0, 1), (y1, .94)):
        for sx, sz, da in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
            for t in range(5):
                g = math.radians(da + 22.5 * t)
                v.append(((sx * (l - s) + s * math.cos(g)) * k, -y, (sz * (a - s) + s * math.sin(g)) * k + .012))
    q = [(r * 20 + i, r * 20 + (i + 1) % 20, (r + 1) * 20 + (i + 1) % 20, (r + 1) * 20 + i) for r in range(2) for i in range(20)] + [tuple(40 + i for i in range(20))]
    return v, q
v, q = smussata(.066, .043, .009, .007, .010); ogg("Piastra", v, q, presa, False)
v, q = smussata(.019, .022, .004, .010, .0125); ogg("Spina", v, q, plastica, False)

for nome, gruppo in (("Presa", ["Piastra"]), ("Corpo", ["Orlo", "Schiena", "Spina"] + ["Tentacolo%d" % i for i in range(5)]),
                     ("Viso", ["Occhio", "Bocca", "Ciglio0", "Ciglio1", "Ciglio2"])):
    bpy.ops.object.select_all(action="DESELECT")
    oo = [bpy.data.objects[g] for g in gruppo]
    for o in oo: o.select_set(True)
    bpy.context.view_layer.objects.active = oo[0]
    if len(oo) > 1: bpy.ops.object.join()
    oo[0].name = nome
print("triangoli", sum(len(p.vertices) - 2 for o in bpy.data.objects for p in o.data.polygons), [o.name for o in bpy.data.objects])
os.makedirs(os.path.dirname(FUORI), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=FUORI, export_format="GLB", export_yup=True, export_apply=True)
