"""La statua del bagnino col pollice in giù (visione «bambini e squalo», intervento 7): il polso spezzato e la mano girata di 180
gradi, con la vetroresina bianca nella frattura. Stessa mesh e stesse UV della statua approvata, senza texture nel GLB (il gioco
le prende dall'altra). Uso: blender-venv/bin/python statua_pollice.py [prova.png]"""
import math, os, sys
import bpy, bmesh, numpy as np
from mathutils import Vector, Matrix
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')); D = os.path.join(R, 'godot/assets/models/mascotte')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=D + '/statua_squalo_A.glb')
o = [x for x in bpy.data.objects if x.type == 'MESH'][0]; bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-4)
P, A = Vector((-.465, -.285, 1.455)), Vector((-.10, -.93, .22)).normalized()      # il polso e la direzione dell'avambraccio
def zona(c): return c.x < -.24 and c.y < -.10 and c.z > 1.22 and (c - P).length < .20
g = [f for f in bm.faces if zona(f.calc_center_median())]; geo = g + list({e for f in g for e in f.edges}) + list({v for f in g for v in f.verts})
bmesh.ops.bisect_plane(bm, geom=geo, dist=1e-5, plane_co=P, plane_no=A)
# la mano: dalla punta del pollice lungo la superficie, senza passare il piano del polso (così non prende il muso lì accanto)
bm.faces.ensure_lookup_table(); T = Vector((-.43, -.36, 1.79)); seme = min(bm.faces, key=lambda f: (f.calc_center_median() - T).length); presi, coda = {seme}, [seme]
while coda:
    f = coda.pop()
    for e in f.edges:
        for h in e.link_faces:
            if h not in presi and (h.calc_center_median() - P).dot(A) > 0: presi.add(h); coda.append(h)
mano = list(presi)
bordo = [e for e in {e for f in mano for e in f.edges} if sum(f in presi for f in e.link_faces) == 1]
print('mano', len(mano), 'facce; bordo', len(bordo)); s = bmesh.ops.split(bm, geom=mano); vm = [v for v in s['geom'] if isinstance(v, bmesh.types.BMVert)]
o.data.materials.append(bpy.data.materials.new('vetroresina')); bianco = len(o.data.materials) - 1
m = o.data.materials[bianco]; m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.62, .60, .54, 1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .92
def tappo(verts):
    e = [x for x in {x for v in verts for x in v.link_edges} if x.is_boundary and all(abs((v.co - P).dot(A)) < .004 and (v.co - P).length < .2 for v in x.verts)]
    vs = list({v for x in e for v in x.verts}); c = sum((v.co for v in vs), Vector()) / len(vs); return e, c
r = np.random.default_rng(4); giu = Matrix.Rotation(math.pi, 4, A) @ Matrix.Rotation(math.radians(7), 4, A.orthogonal())
for lato, verts in (('braccio', None), ('mano', vm)):
    verts = verts if verts else [v for v in bm.verts if v not in set(vm) and zona(v.co)]
    e, c = tappo(verts); seg = 1 if lato == 'braccio' else -1; cv = bm.verts.new(c + A * seg * .012); print(lato, len(e), 'spigoli, centro', tuple(round(x, 3) for x in c))
    for x in e:
        f = bm.faces.new((x.verts[0], x.verts[1], cv)); f.material_index = bianco
    # il bordo rotto: denti irregolari
    for v in {v for x in e for v in x.verts}: v.co += A * float(r.uniform(-.011, .011))
c = tappo(vm)[1] if False else P
q = [v.co for v in vm if abs((v.co - P).dot(A)) < .012]; ce = sum(q, Vector()) / len(q)
M = Matrix.Translation(ce + A * .010) @ giu @ Matrix.Translation(-ce)
tutti = set(vm)
for v in list(vm):
    for f in v.link_faces:
        for w in f.verts: tutti.add(w)
for v in tutti: v.co = M @ v.co
bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f.material_index == bianco]); bm.to_mesh(o.data); bm.free()
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
o.data.shade_smooth(); print('pollice: punto più basso della mano', round(min((v.co.z for v in o.data.vertices if v.co.y < -.32 and v.co.x < -.3), default=0), 3))
if len(sys.argv) > 1:
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.render.resolution_x = 700; sc.render.resolution_y = 800; sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True
    sc.world.node_tree.nodes['Background'].inputs[1].default_value = 1.4; cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60; cam.location = (-1.5, -3.6, 1.7)
    cam.rotation_euler = (Vector((-.1, -.1, 1.45)) - cam.location).to_track_quat('-Z', 'Y').to_euler(); l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 2; l.rotation_euler = (.9, 0, -.5); sc.collection.objects.link(l)
    sc.render.filepath = os.path.abspath(sys.argv[1]); bpy.ops.render.render(write_still=True)
for mm in o.data.materials:
    N = mm.node_tree.nodes
    for t in [x for x in N if x.type == 'TEX_IMAGE']: N.remove(t)
o.name = 'statua_giu'; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=D + '/statua_squalo_A_giu.glb', use_selection=True, export_yup=True); print('scritto', os.path.getsize(D + '/statua_squalo_A_giu.glb'))
