"""Il cuore della nave (build di stupore, tecnici 2): le tre insegne di lamiera a lampadine attorno alle turbine (sole che
sorge, cuore, goccia), il cavedio con la sua griglia sopra la vasca, lo stivaletto, la griglia. Coordinate: quelle del
glTF della sala pompe (x, y in alto, z), convertite qui per Blender.
Uso: /home/user/tools/blender-venv/bin/python tools/blender/tecnici_cuore.py
Uscite: godot/assets/tecnici/cuore/cuore_pompe.glb (materiali solo coi nomi: li mette scripts/tecnici/cuore_pompe.gd,
sono quelli della sala) e cuore_pompe.json (dove stanno le lampadine)."""
import bpy, json, math, os
import numpy as np
from mathutils import Vector, Matrix
from shapely.geometry import LineString, Polygon, Point
from shapely.geometry import Point, box as box2
from shapely.ops import unary_union
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
OUT = os.path.join(R, 'godot/assets/tecnici/cuore')
bpy.ops.wm.read_factory_settings(use_empty=True)
MAT = {}
def mat(n):
    if n not in MAT:
        MAT[n] = bpy.data.materials.new(n)
    return MAT[n]
def B(p):                       # godot -> blender
    return Vector((p[0], -p[2], p[1]))
def nuovo(nome, dati):
    o = bpy.data.objects.new(nome, dati); bpy.context.scene.collection.objects.link(o); return o
def scatola(lo, hi, m, giro=None, perno=None):
    c = [(x, y, z) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
    if giro:                     # (asse, gradi) attorno al perno
        q = Matrix.Rotation(math.radians(giro[1]), 3, giro[0]); pr = Vector(perno)
        c = [tuple(q @ (Vector(p) - pr) + pr) for p in c]
    me = bpy.data.meshes.new('b')
    me.from_pydata([B(p) for p in c], [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    o = nuovo('b', me); me.materials.append(mat(m))
    bpy.context.view_layer.objects.active = o
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return o
def cil(a, b, r, m, seg=14):
    a, b = B(a), B(b); d = b - a
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, vertices=seg, location=(a + b) / 2)
    o = bpy.context.object; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for p in o.data.polygons: p.use_smooth = len(p.vertices) == 4
    o.data.materials.append(mat(m)); return o
def anelli(poly):
    ps = list(poly.geoms) if hasattr(poly, 'geoms') else [poly]
    for p in ps:
        yield np.array(p.exterior.coords)[:-1]
        for i in p.interiors: yield np.array(i.coords)[:-1]
def lastra(poly, z0, z1, m, smusso=0.006):
    """Un poligono (x, y) coi buchi, estruso fra z0 e z1."""
    cu = bpy.data.curves.new('c', 'CURVE'); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'
    cu.extrude = (z1 - z0) / 2 - smusso; cu.bevel_depth = smusso; cu.bevel_resolution = 1
    for a in anelli(poly):
        s = cu.splines.new('POLY'); s.points.add(len(a) - 1); s.use_cyclic_u = True
        for k, (x, y) in enumerate(a): s.points[k].co = (x, y, 0, 1)
    return da_curva(cu, (z0 + z1) / 2, m)
def orlo(poly, z, r, m):
    cu = bpy.data.curves.new('c', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 2
    for a in anelli(poly):
        s = cu.splines.new('POLY'); s.points.add(len(a) - 1); s.use_cyclic_u = True
        for k, (x, y) in enumerate(a): s.points[k].co = (x, y, 0, 1)
    return da_curva(cu, z, m)
def da_curva(cu, z, m):
    o = nuovo('c', cu); o.data.materials.append(mat(m))
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o); o = nuovo('c', me)
    # la curva sta nel piano (x, y) di Godot: in Blender x, z
    me.transform(Matrix(((1, 0, 0, 0), (0, 0, -1, -z), (0, 1, 0, 0), (0, 0, 0, 1))))
    if not me.materials: me.materials.append(mat(m))
    for p in me.polygons: p.use_smooth = False
    return o
def unisci(nome, obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join()
    o = bpy.context.object; o.name = nome; o.data.name = nome
    # UV a scatola in metri (2 m per ripetizione), come i modelli della sala
    uv = o.data.uv_layers.active or o.data.uv_layers.new(name='UVMap')
    for p in o.data.polygons:
        n = p.normal; ax = max(range(3), key=lambda k: abs(n[k]))
        for li in p.loop_indices:
            v = o.data.vertices[o.data.loops[li].vertex_index].co
            uv.data[li].uv = ((v.y, v.z) if ax == 0 else (v.x, v.z) if ax == 1 else (v.x, v.y)); uv.data[li].uv = [k / 1.2 for k in uv.data[li].uv]
    return o
def equi(curva, n, da=0.0):
    L = LineString(curva)
    return [list(L.interpolate((k + da) / n, normalized=True).coords[0]) for k in range(n)]

# ------------------------------------------------------------- insegne
Z0, Z1 = -1.10, -1.00            # davanti al basamento, dietro resta tutto libero (cavi e volantini a z < -1,22)
lamp = {}
def insegna(nome, fascia, curva, vernice, piedi, extra=(), da=0.0, n=30, bulbi=None, z=(Z0, Z1)):
    Z0, Z1 = z
    obs = [lastra(fascia, Z0, Z1, vernice), orlo(fascia, Z1 + .004, .014, 'ferro_arrugginito'), orlo(fascia, Z0, .010, 'ferro_arrugginito')]
    # una fascia di lamiera nuda sotto le lampadine
    pista = LineString(curva).buffer(.055).intersection(fascia.buffer(-.02))
    obs.append(lastra(pista, Z1 - .004, Z1 + .010, 'ferro_arrugginito', .002))
    for x, y in piedi:           # piedini a terra, imbullonati al basamento
        obs.append(scatola((x - .03, .012, Z0 + .005), (x + .03, y, Z0 + .045), 'ferro_arrugginito'))
        obs.append(scatola((x - .09, 0, Z0 - .0), (x + .09, .012, Z0 + .14), 'ferro_arrugginito'))
        obs.append(cil((x, .2, Z0 - .005), (x, .2, Z0 + .065), .016, 'ferro_arrugginito', 6))
    obs += list(extra)
    pos = bulbi if bulbi is not None else equi(curva, n, da)
    for x, y in pos:
        obs.append(cil((x, y, Z1 + .002), (x, y, Z1 + .034), .019, 'ferro_arrugginito', 10))
    lamp[nome] = [[round(x, 4), round(y, 4), Z1 + .034] for x, y in pos]
    return unisci('INSEGNA_' + nome, obs)

# il cuore, attorno alla turbina rossa (x -1,0; centro turbina y 1,2, raggio 0,75)
t = np.linspace(0, 2 * np.pi, 220)
hx = 16 * np.sin(t) ** 3; hy = 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)
cx = hx / 16 * 1.42; cy = (hy - hy.min()) / (hy.max() - hy.min()) * 2.62 + .60
cuore = [(x - 1.0, y) for x, y in zip(cx, cy)]
# (il cuore passa davanti alla flangia della turbina, che arriva a z -0,906: tutto il cuore sta 6 mm più avanti)
insegna('cuore', LineString(cuore).buffer(.18, join_style=2, mitre_limit=2.2), cuore, 'vernice_rosso', [(-1.72, 1.32), (-.28, 1.32)], z=(-.90, -.80))
# la goccia, attorno alla blu (x 3,5)
r, yc, yt = 1.02, 1.42, 3.42
a0 = math.acos(r / (yt - yc))    # le due tangenti dalla punta
arco = [(3.5 + r * math.sin(a), yc + r * math.cos(a)) for a in np.linspace(a0, 2 * math.pi - a0, 90)]
goccia = [(3.5, yt)] + arco + [(3.5, yt)]
insegna('goccia', LineString(goccia).buffer(.15, join_style=2, mitre_limit=2.6), goccia, 'vernice_blu', [(2.72, .72), (4.28, .72)])
# il sole che sorge, attorno alla gialla (x -5,5): un anello e i raggi, solo sopra il basamento
an = [(-5.5 + .95 * math.sin(a), 1.2 + .95 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 120)]
raggi, punte = [], []
for k in range(12):
    a = math.radians(-112 + k * 224 / 11); s, c = math.sin(a), math.cos(a); L = 1.86 if k % 2 else 1.62
    if -5.5 + L * s < -7.0: L = 1.45           # a sinistra c'è il filtro
    w = .15
    raggi.append(Polygon([(-5.5 + 1.0 * s - w * c, 1.2 + 1.0 * c + w * s), (-5.5 + L * s, 1.2 + L * c), (-5.5 + 1.0 * s + w * c, 1.2 + 1.0 * c - w * s)]))
    punte.append((-5.5 + (1.0 + (L - 1.0) * .52) * s, 1.2 + (1.0 + (L - 1.0) * .52) * c))
fs = unary_union([LineString(an).buffer(.115)] + raggi)
# (in basso l'anello è tagliato attorno al montante dell'arredo, x -5,39..-5,19 e alto 0,51)
montante = box2(-5.43, 0, -5.15, .55)
fs = fs.difference(montante); print('fascia sole', fs.geom_type)
insegna('sole', fs, an, 'vernice_giallo', [(-6.28, .72), (-4.72, .72)],
        bulbi=[p for p in equi(an, 18, .5) if Point(p).distance(montante) > .05] + punte)

# ------------------------------------------------------------- cavedio (centro x -1,5, z 3,1; fra le travi a x -3 e 0)
CX, CZ, M, Y0, Y1 = -1.5, 3.1, 1.2, 5.5, 8.4
S = .08
ob = []
# le due pareti corte hanno una bocca alta 2,1 (un cunicolo di servizio, buio): di lì passa chi cammina sulla griglia
BZ, BH, PF = .55, 2.1, .85
for lato in (-1, 1):
    a, b = sorted((CX + lato * M, CX + lato * (M + S)))
    ob.append(scatola((a, Y0, CZ - M - S), (b, Y1, CZ - BZ), 'cemento'))
    ob.append(scatola((a, Y0, CZ + BZ), (b, Y1, CZ + M + S), 'cemento'))
    ob.append(scatola((a, Y0 + BH, CZ - BZ), (b, Y1, CZ + BZ), 'cemento'))
    c, d = sorted((CX + lato * (M + S), CX + lato * (M + S + PF)))
    ob.append(scatola((c, Y0 + .302, CZ - BZ - .05), (d, Y0 + .34, CZ + BZ + .05), 'cemento'))      # sopra il solaio
    ob.append(scatola((c, Y0 + BH, CZ - BZ - .05), (d, Y0 + BH + .05, CZ + BZ + .05), 'cemento'))
    for z in (-1, 1):
        e, f = sorted((CZ + z * BZ, CZ + z * (BZ + .05))); ob.append(scatola((c, Y0, e), (d, Y0 + BH, f), 'cemento'))
    e, f = sorted((d if lato > 0 else c, (d if lato > 0 else c) + lato * .05)); ob.append(scatola((e, Y0, CZ - BZ - .05), (f, Y0 + BH, CZ + BZ + .05), 'cemento'))
ob.append(scatola((CX - M, Y0, CZ - M - S), (CX + M, Y1, CZ - M), 'cemento'))
ob.append(scatola((CX - M, Y0, CZ + M), (CX + M, Y1, CZ + M + S), 'cemento'))
ob.append(scatola((CX - M - S, Y1, CZ - M - S), (CX + M + S, Y1 + .1, CZ + M + S), 'cemento'))
unisci('CAVEDIO', ob)
ob = []
for k in range(8):                              # la scaletta sul lato est
    y = 5.9 + k * .3
    ob.append(cil((CX + M - .12, y, CZ - 1.06), (CX + M - .12, y, CZ - .66), .013, 'ferro_arrugginito', 8))
    for z in (-1.06, -.66): ob.append(cil((CX + M - .13, y, CZ + z), (CX + M + .01, y, CZ + z), .013, 'ferro_arrugginito', 8))
for z in (-1.06, -.66):                         # i montanti della scaletta, fino al telaio in cima
    ob.append(cil((CX + M - .12, Y0 + .04, CZ + z), (CX + M - .12, Y1, CZ + z), .017, 'ferro_arrugginito', 8))
# il telaio di ferro sotto il coperchio, a H, infilato nei muri: regge faro, tubi e scaletta
F0, F1 = Y1 - .055, Y1 - .004
ob.append(scatola((CX - M - .01, F0, CZ - M - .01), (CX - M + .13, F1, CZ + M + .01), 'ferro_arrugginito'))
ob.append(scatola((CX + M - .15, F0, CZ - M - .01), (CX + M + .01, F1, CZ + M + .01), 'ferro_arrugginito'))
ob.append(scatola((CX - M + .1, F0 + .006, CZ - .035), (CX + M - .1, F1 - .001, CZ + .035), 'ferro_arrugginito'))
for x in (-1.0, .95):                            # le staffe dei tubi, nel muro
    for y in (6.4, 7.5): ob.append(scatola((CX - M - .01, y, CZ + x - .02), (CX - M + .11, y + .04, CZ + x + .02), 'ferro_arrugginito'))
for x in (-1.0, .95):                            # due tubi che salgono negli angoli
    ob.append(cil((CX - M + .11, Y0 + .06, CZ + x), (CX - M + .11, Y1, CZ + x), .055, 'tubo_ruggine'))
ob.append(cil((CX, Y1 - .30, CZ), (CX, Y1 - .06, CZ), .30, 'ferro_arrugginito', 28))     # il faro
ob.append(cil((CX, Y1 - .36, CZ), (CX, Y1 - .30, CZ), .34, 'ferro_arrugginito', 28))
ob.append(cil((CX, Y1 - .06, CZ), (CX, Y1, CZ), .08, 'ferro_arrugginito'))
unisci('CAVEDIO_ferri', ob)
o = cil((CX, Y1 - .375, CZ), (CX, Y1 - .361, CZ), .29, 'faro_vetro', 28); o.name = o.data.name = 'CAVEDIO_faro'
ob = []
for (lo, hi) in (((-M - .1, -M - .1), (M + .1, -M)), ((-M - .1, M), (M + .1, M + .1)), ((-M - .1, -M), (-M, M)), ((M, -M), (M + .1, M))):
    ob.append(scatola((CX + lo[0], Y0 - .07, CZ + lo[1]), (CX + hi[0], Y0, CZ + hi[1]), 'ferro_arrugginito'))
n = 12
for k in range(1, n):
    x = -M + 2 * M * k / n
    ob.append(scatola((CX + x - .007, Y0 - .06, CZ - M), (CX + x + .007, Y0 - .005, CZ + M), 'ferro_arrugginito'))
for k in range(1, 6):
    z = -M + 2 * M * k / 6
    ob.append(cil((CX - M, Y0 - .02, CZ + z), (CX + M, Y0 - .02, CZ + z), .009, 'ferro_arrugginito', 6))
unisci('CAVEDIO_griglia', ob)

# ------------------------------------------------------------- la lampadina (origine sull'attacco, verso +Z di Godot)
bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=.030)
o = bpy.context.object; o.name = o.data.name = 'LAMPADINA'
for v in o.data.vertices:
    z = v.co.z; k = .62 if z < -.012 else 1.0
    v.co = Vector((v.co.x * (k if z < 0 else 1), v.co.y * (k if z < 0 else 1), z * 1.15 + .026))
o.data.transform(Matrix.Rotation(math.radians(90), 4, 'X'))
for p in o.data.polygons: p.use_smooth = True
o.data.materials.append(mat('lampadina'))
for o in bpy.data.objects:
    o.select_set(True)
    if o.type == 'MESH':
        import bmesh
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
json.dump(lamp, open(os.path.join(OUT, 'cuore_pompe.json'), 'w'))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'cuore_pompe.glb'), export_format='GLB', export_yup=True, export_tangents=True, export_animations=False)
for o in bpy.data.objects:
    if o.type == 'MESH':
        o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles), [m.name for m in o.data.materials], [round(k, 2) for k in o.dimensions])
