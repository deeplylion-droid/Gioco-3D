"""La scialuppa-culla del finale: una scialuppina a fasciame, 3,1 x 1,56 m, bordo a 0,88 m da terra, appesa a due corde.
Dentro: materasso, cuscino, lenzuolo e la coperta rovesciata (simulati in Blender). I materiali li dà il gioco (Superfici),
qui ci sono solo i nomi: scafo, bordo, dentro, corda, ferro, materasso, cuscino, coperta.
Uso: /home/user/tools/blender-venv/bin/python assets_src/finale/scialuppa_culla.py  ->  godot/assets/racconto/finale/scialuppa_culla.glb
Assi: prua verso +Y (nel gioco -Z), origine a terra sotto il centro. La testa di chi dorme sta a poppa (nel gioco +Z).
"""
import math
import os
import sys

import bpy  # noqa: I001 (prima bpy: è lui che porta bmesh e mathutils)
import bmesh
from mathutils import Vector, noise

QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.join(QUI, '..', '..', 'godot', 'assets', 'racconto', 'finale')
LUNGA, LARGA, BORDO, FONDO = 3.1, 1.56, 0.88, 0.40
LETTO = 0.63          # la faccia di sopra del materasso
CORDE_Y, SOFFITTO = 1.35, 2.75

bpy.ops.wm.read_factory_settings(use_empty=True)
scena = bpy.context.scene


def mat(nome):
    return bpy.data.materials.get(nome) or bpy.data.materials.new(nome)


def oggetto(nome, verts, facce, materiale, liscio=True):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in verts], [], facce)
    me.materials.append(mat(materiale))
    ob = bpy.data.objects.new(nome, me)
    scena.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = liscio
    return ob


def largo(t):
    return LARGA * 0.5 * max(0.0, 1 - abs(t) ** 2.7) ** 0.62


def insella(t):
    return BORDO + 0.17 * abs(t) ** 2.4


def chiglia(t):
    return FONDO + 0.20 * abs(t) ** 3.2


def punto(t, s, dentro=0.0):
    """Sul guscio: t da poppa (-1) a prua (1), s da chiglia (0) a bordo (1)."""
    b, z0, z1 = largo(t), chiglia(t), insella(t)
    a = s * math.pi / 2
    x = b * math.sin(a) ** 0.78
    z = z0 + (z1 - z0) * (1 - math.cos(a)) ** 0.92
    return Vector((max(0.0, x - dentro * (0.35 + 0.65 * s)), LUNGA * 0.5 * t * (1 - 0.02 * (1 - s)), z + dentro * (1 - s)))


# ------------------------------------------------------------------ il guscio, a tavole sovrapposte
NT, TAVOLE, PER = 44, 6, 3
ts = [math.sin(math.pi / 2 * (-1 + 2 * i / NT)) * 0.999 for i in range(NT + 1)]


def guscio():
    v, f = [], []
    righe = []
    for k in range(TAVOLE):
        for j in range(PER + 1):
            s = (k + j / PER) / TAVOLE
            # ogni tavola sporge in basso e rientra in alto: il gradino del fasciame
            sporge = 0.013 * (1 - j / PER)
            righe.append((max(0.0001, s), sporge))
    for lato in (1, -1):
        base = len(v)
        for s, sp in righe:
            for t in ts:
                p = punto(t, s)
                n = Vector((p.x, 0, -0.6 * (1 - s))).normalized() if p.x > 0.001 else Vector((0, 0, -1))
                p = p + n * sp
                v.append((p.x * lato, p.y, p.z))
        w = NT + 1
        for r in range(len(righe) - 1):
            for c in range(NT):
                q = [base + r * w + c, base + r * w + c + 1, base + (r + 1) * w + c + 1, base + (r + 1) * w + c]
                f.append(q if lato > 0 else q[::-1])
    return oggetto('Scafo', v, f, 'scafo')


def interno():
    v, f = [], []
    NS = 9
    for lato in (1, -1):
        base = len(v)
        for r in range(NS + 1):
            for t in ts:
                p = punto(t, max(0.0001, r / NS), 0.028)
                v.append((p.x * lato, p.y * 0.978, p.z))
        w = NT + 1
        for r in range(NS):
            for c in range(NT):
                q = [base + r * w + c, base + (r + 1) * w + c, base + (r + 1) * w + c + 1, base + r * w + c + 1]
                f.append(q if lato > 0 else q[::-1])
    return oggetto('Dentro', v, f, 'dentro')


def tubo(nome, pts, r, materiale, lati=8, trecce=0, chiuso=False):
    """Un tubo lungo i punti; con [trecce] il profilo gira e fa i trefoli della corda."""
    v, f = [], []
    pts = [Vector(p) for p in pts]
    lungo = 0.0
    for i, p in enumerate(pts):
        d = (pts[(i + 1) % len(pts)] - pts[i - 1]) if (chiuso or 0 < i < len(pts) - 1) else (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
        d.normalize()
        su = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((0, 1, 0))
        a = d.cross(su).normalized()
        b = d.cross(a)
        if i:
            lungo += (p - pts[i - 1]).length
        for k in range(lati):
            g = 2 * math.pi * k / lati
            rr = r * (1 + (0.20 * math.cos(3 * (g - lungo * trecce)) if trecce else 0))
            v.append(p + (a * math.cos(g) + b * math.sin(g)) * rr)
    n = len(pts)
    for i in range(n if chiuso else n - 1):
        for k in range(lati):
            j = (i + 1) % n
            f.append([i * lati + k, i * lati + (k + 1) % lati, j * lati + (k + 1) % lati, j * lati + k])
    if not chiuso:
        f.append(list(range(lati))[::-1])
        f.append([(n - 1) * lati + k for k in range(lati)])
    return oggetto(nome, v, f, materiale)


guscio()
interno()
giro = []
for lato, serie in ((1, ts), (-1, ts[::-1])):
    for t in serie[1:-1]:
        p = punto(t, 1.0)
        giro.append((p.x * lato, p.y, p.z + 0.012))
bordo = tubo('Bordo', giro, 0.034, 'bordo', 8, chiuso=True)
# la chiglia e i dritti di prua e di poppa
tubo('Chiglia', [punto(t, 0.0001) + Vector((0, 0, -0.012)) for t in ts], 0.026, 'bordo', 6)
# i dritti: chiudono le due punte, dentro e fuori
for s in (1, -1):
    tubo('Dritto', [Vector((0, punto(s * 0.992, max(0.0001, i / 8)).y - 0.012 * s, punto(s * 0.992, max(0.0001, i / 8)).z + 0.02 * i / 8)) for i in range(9)], 0.042, 'bordo', 8)
# sette coste dentro
for t in (-0.72, -0.48, -0.24, 0.0, 0.24, 0.48, 0.72):
    ln = [punto(t, 1 - i / 7, 0.036) for i in range(8)]
    tubo('Costa', [Vector((-p.x, p.y, p.z)) for p in ln] + ln[::-1][1:], 0.017, 'dentro', 5)
# la cima intorno, a festoni, che si tiene con le mani
for lato in (1, -1):
    ln = []
    for i in range(0, 49):
        t = -0.80 + 1.6 * i / 48
        p = punto(t, 0.90)
        giu = 0.065 * abs(math.sin(math.pi * 6 * i / 48))
        ln.append((lato * (p.x + 0.030), p.y, p.z - giu + 0.01))
    tubo('Cima', ln, 0.0105, 'corda', 6)
    for i in range(7):
        t = -0.80 + 1.6 * i / 6
        p = punto(t, 0.90)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.017, minor_radius=0.005, major_segments=10, minor_segments=5,
                                         location=(lato * (p.x + 0.024), p.y, p.z + 0.012), rotation=(math.pi / 2, 0, 0))
        bpy.context.object.data.materials.append(mat('ferro'))

# ------------------------------------------------------------------ il letto
bpy.ops.object.select_all(action='DESELECT')


def dentro_a(y, z):
    """Mezza larghezza libera dentro il guscio alla quota z."""
    t = max(-0.985, min(0.985, y / (LUNGA * 0.5)))
    r = 0.0
    for i in range(41):
        p = punto(t, max(0.0001, i / 40), 0.045)
        if p.z <= z:
            r = p.x
    return r


v, f = [], []
NY, NX = 40, 14
for j in range(NY + 1):
    y = -1.16 + 2.32 * j / NY
    m = max(0.02, min(dentro_a(y, LETTO), 0.60) - 0.01)
    for i in range(NX + 1):
        u = -1 + 2 * i / NX
        q = 0.030 * (1 - abs(u) ** 6) * (1 - abs(j / NY * 2 - 1) ** 10)
        # il segno di chi ci ha dormito, appena
        conca = 0.022 * math.exp(-((u * m) / 0.20) ** 2 - ((y + 0.05) / 0.62) ** 2)
        grinza = 0.0035 * noise.noise(Vector((u * m * 9, y * 3.4, 1.7)))
        v.append((u * m, y, LETTO - 0.030 + q - conca + grinza))
for j in range(NY):
    for i in range(NX):
        a = j * (NX + 1) + i
        f.append([a, a + 1, a + NX + 2, a + NX + 1])
n0 = len(v)
orlo = [i for i in range(NX + 1)] + [j * (NX + 1) + NX for j in range(1, NY + 1)] + [NY * (NX + 1) + i for i in range(NX - 1, -1, -1)] + [j * (NX + 1) for j in range(NY - 1, 0, -1)]
for i in orlo:
    p = Vector(v[i])
    v.append((p.x * 0.90, p.y * 0.965, p.z - 0.055))
for k in range(len(orlo)):
    a, b = orlo[k], orlo[(k + 1) % len(orlo)]
    f.append([a, n0 + k, n0 + (k + 1) % len(orlo), b])
letto = oggetto('Materasso', v, f, 'materasso')


def griglia(nome, w, l, nx, ny, x, y, z, materiale):
    vv = [(x + w * (i / nx - 0.5), y + l * (j / ny - 0.5), z) for j in range(ny + 1) for i in range(nx + 1)]
    ff = [[j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i] for j in range(ny) for i in range(nx)]
    o = oggetto(nome, vv, ff, materiale)
    uv = o.data.uv_layers.new(name='UVMap')
    for p in o.data.polygons:
        for li in p.loop_indices:
            q = o.data.vertices[o.data.loops[li].vertex_index].co
            uv.data[li].uv = ((q.x - x) / w + 0.5, (q.y - y) / l + 0.5)
    return o


def urta(o, spesso=0.006):
    o.modifiers.new('Collision', 'COLLISION')
    o.collision.thickness_outer = spesso
    o.collision.cloth_friction = 12


for o in (letto, bpy.data.objects['Dentro'], bordo):
    urta(o)


def simula(o, fotogrammi):
    scena.frame_start, scena.frame_end = 1, fotogrammi
    c = o.modifiers['Cloth']
    c.point_cache.frame_start, c.point_cache.frame_end = 1, fotogrammi
    for fr in range(1, fotogrammi + 1):
        scena.frame_set(fr)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me


# il cuscino: due teli cuciti e gonfiati, con la conca della testa
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -0.92, LETTO + 0.10))
cu = bpy.context.object
cu.name = 'Cuscino'
cu.scale = (0.56, 0.36, 0.030)
bpy.ops.object.transform_apply(scale=True)
bm = bmesh.new()
bm.from_mesh(cu.data)
bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).z) < 0.01], cuts=21, use_grid_fill=True)
bm.to_mesh(cu.data)
cu.data.materials.append(mat('cuscino'))
m = cu.modifiers.new('Cloth', 'CLOTH')
m.settings.use_pressure = True
m.settings.uniform_pressure_force = 9.0
m.settings.mass = 0.25
m.settings.shrink_min = -0.10
m.settings.bending_stiffness = 0.4
m.collision_settings.distance_min = 0.006
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.115, location=(0.01, -0.93, LETTO + 0.36))
testa = bpy.context.object
urta(testa)
testa.keyframe_insert('location', frame=16)
testa.location.z = LETTO + 0.165
testa.keyframe_insert('location', frame=34)
simula(cu, 40)
bpy.data.objects.remove(testa)
urta(cu)

# la coperta, scostata: cade di traverso sui piedi del letto, rimboccata da una parte e rovesciata dall'altra
co = griglia('Coperta', 1.12, 1.30, 50, 56, 0.03, 0.56, LETTO + 0.30, 'coperta')
for vv in co.data.vertices:
    # la metà verso il cuscino è ripiegata sopra l'altra: da lì si è alzato chi dormiva
    x, y = vv.co.x, vv.co.y
    piega = 0.18 + 0.55 * (x + 0.1)
    if y < piega:
        vv.co.y = piega + (piega - y) * 0.92
        vv.co.z += 0.10 + 0.02 * math.sin(x * 9)
    vv.co.z += 0.03 * noise.noise(Vector((x * 3, y * 3, 0.4)))
m = co.modifiers.new('Cloth', 'CLOTH')
m.settings.quality = 7
m.settings.mass = 0.45
m.settings.tension_stiffness = 12
m.settings.compression_stiffness = 12
m.settings.bending_stiffness = 3.0
m.settings.air_damping = 2
m.collision_settings.collision_quality = 4
m.collision_settings.distance_min = 0.007
m.collision_settings.use_self_collision = True
m.collision_settings.self_distance_min = 0.008
simula(co, 60)
li = co.modifiers.new('L', 'SMOOTH')
li.factor, li.iterations = 0.5, 4
co.modifiers.new('D', 'DECIMATE').ratio = 0.62
co.modifiers.new('S', 'SOLIDIFY').thickness = 0.010

# ------------------------------------------------------------------ le corde e il gancio
for s in (1, -1):
    y = s * CORDE_Y
    t = s * 0.70
    p = punto(t, 1.0)
    cima = Vector((0, y, SOFFITTO - 0.17))
    for lato in (1, -1):
        a = Vector((lato * (p.x + 0.01), p.y, p.z - 0.05))
        n = 40
        tubo('Corda', [a + (cima - a) * (i / n) for i in range(n + 1)], 0.013, 'corda', 9, trecce=95)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.030, minor_radius=0.008, major_segments=14, minor_segments=6, location=(lato * (p.x + 0.012), p.y, p.z - 0.055), rotation=(math.pi / 2, 0, 0))
        bpy.context.object.data.materials.append(mat('ferro'))
    # il nodo, il bozzello e il golfare avvitato al soffitto
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.030, location=cima)
    bpy.context.object.scale.z = 1.35
    bpy.context.object.data.materials.append(mat('corda'))
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.045, depth=0.05, location=(0, y, SOFFITTO - 0.095), rotation=(0, math.pi / 2, 0))
    bpy.context.object.data.materials.append(mat('ferro'))
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.013, depth=0.09, location=(0, y, SOFFITTO - 0.045))
    bpy.context.object.data.materials.append(mat('ferro'))
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.062, depth=0.012, location=(0, y, SOFFITTO - 0.006))
    bpy.context.object.data.materials.append(mat('ferro'))
# il paletto col gancio, a destra del cuscino (di chi è sdraiato con la testa a poppa: +X)
p = punto(-0.60, 1.0)
bpy.ops.mesh.primitive_cube_add(size=1, location=(p.x + 0.012, p.y, 1.10))
o = bpy.context.object
o.scale = (0.030, 0.075, 0.74)
bpy.ops.object.transform_apply(scale=True)
o.data.materials.append(mat('bordo'))
tubo('Gancio', [(p.x - 0.004, p.y, 1.375), (p.x - 0.045, p.y, 1.375), (p.x - 0.075, p.y, 1.350), (p.x - 0.082, p.y, 1.322), (p.x - 0.100, p.y, 1.312), (p.x - 0.116, p.y, 1.330)], 0.0075, 'ferro', 8)
print('gancio (gioco): x %.3f y 1.318 z %.3f' % (p.x - 0.092, -p.y))

# ------------------------------------------------------------------ unisci per materiale ed esporta
bpy.ops.object.select_all(action='DESELECT')
dg = bpy.context.evaluated_depsgraph_get()
gruppi = {}
for o in [o for o in scena.objects if o.type == 'MESH']:
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    me.transform(o.matrix_world)
    parte = 'Corde' if o.name.startswith('Corda') or (o.location.z > 2.4) else o.data.materials[0].name.capitalize()
    gruppi.setdefault((parte, o.data.materials[0].name), []).append(me)
for o in list(scena.objects):
    bpy.data.objects.remove(o)
tot = 0
for (parte, nome), ms in gruppi.items():
    bm = bmesh.new()
    for me in ms:
        bm.from_mesh(me)
    me = bpy.data.meshes.new(parte)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    me.materials.clear()
    me.materials.append(mat(nome))
    for q in me.polygons:
        q.material_index = 0
        q.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(38))
    ob = bpy.data.objects.new(parte + '_' + nome, me)
    scena.collection.objects.link(ob)
    tot += len(me.polygons)
    print(ob.name, len(me.polygons))
print('triangoli', tot)
os.makedirs(FUORI, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(FUORI, 'scialuppa_culla.glb'), export_format='GLB', export_apply=True, export_yup=True)
if len(sys.argv) > 1:
    for nome, c in (('scafo', (.75, .25, .05)), ('bordo', (.8, .74, .6)), ('dentro', (.5, .36, .22)), ('corda', (.55, .45, .3)), ('ferro', (.3, .3, .32)), ('materasso', (.8, .78, .7)), ('cuscino', (.85, .83, .78)), ('coperta', (.08, .16, .3))):
        mm = mat(nome)
        mm.use_nodes = True
        mm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*c, 1)
    bpy.ops.object.light_add(type='AREA', location=(1.5, -2, 3.5), rotation=(0.6, 0.4, 0))
    bpy.context.object.data.energy, bpy.context.object.data.size = 160, 1.5
    scena.world = bpy.data.worlds.new('w')
    scena.render.engine = 'CYCLES'
    scena.cycles.samples = 8
    scena.cycles.use_denoising = True
    scena.render.resolution_x, scena.render.resolution_y = 800, 560
    for i, (a, b) in enumerate((((2.6, -3.0, 2.0), (0, 0, 1.1)), ((0, -2.0, 1.75), (0, 0.3, 0.7)))):
        bpy.ops.object.camera_add(location=a)
        cam = bpy.context.object
        cam.rotation_euler = (Vector(b) - Vector(a)).to_track_quat('-Z', 'Y').to_euler()
        cam.data.lens = 26
        scena.camera = cam
        scena.render.filepath = os.path.join(sys.argv[1], 'barca_%d.png' % i)
        bpy.ops.render.render(write_still=True)
