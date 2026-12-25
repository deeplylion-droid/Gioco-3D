"""La lanterna da campeggio del bambino col cubo (visione «bambini e squalo», interventi 2 e 5): plastica gialla scolorita dal
sole, cappello di latta con la ruggine, vetro zigrinato, manico di fil di ferro. 27 cm, origine sotto la base. I materiali si
cuociono (Cycles) su una texture sola da 1024; il vetro e il bulbo restano a parte ('vetro', 'bulbo'), li accende il gioco.
Uso: blender-venv/bin/python tools/blender/bambini_lanterna.py <uscita.glb> [prova.png]"""
import math, os, sys
import bpy

usc = sys.argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'


def tornio(nome, prof, n=40, mat=None):
    """superficie di rotazione da un profilo [(r, z)]"""
    v, f = [], []
    for r, z in prof:
        for i in range(n):
            a = 2 * math.pi * i / n; v.append((r * math.cos(a), r * math.sin(a), z))
    for j in range(len(prof) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n; f.append((a, b, b + n, a + n))
    f.append(tuple(range(n))[::-1]); k = (len(prof) - 1) * n; f.append(tuple(range(k, k + n)))
    m = bpy.data.meshes.new(nome); m.from_pydata(v, [], f); m.validate()
    o = bpy.data.objects.new(nome, m); sc.collection.objects.link(o)
    for p in m.polygons: p.use_smooth = len(p.vertices) == 4
    if mat: m.materials.append(mat)
    return o


def tubo(nome, punti, r, mat, ciclico=False):
    c = bpy.data.curves.new(nome, 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 2
    s = c.splines.new('POLY'); s.points.add(len(punti) - 1); s.use_cyclic_u = ciclico
    for p, q in zip(s.points, punti): p.co = (*q, 1)
    o = bpy.data.objects.new(nome, c); sc.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.convert(target='MESH'); o.select_set(False)
    o = bpy.context.view_layer.objects.active; o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth = True
    return o


def sporco(nome, base, sotto, met_sotto, quanto, rug):
    """un materiale consumato: [base] che si sfoglia sui bordi e in basso, sotto c'è [sotto]"""
    m = bpy.data.materials.new(nome); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links
    b = N['Principled BSDF']
    geo = N.new('ShaderNodeNewGeometry'); tc = N.new('ShaderNodeTexCoord')
    n1 = N.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value = 26; n1.inputs['Detail'].default_value = 9; n1.inputs['Roughness'].default_value = .68
    n2 = N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 7; n2.inputs['Detail'].default_value = 4
    ao = N.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = .02; ao.samples = 12
    for n in (n1, n2): L.new(tc.outputs['Object'], n.inputs['Vector'])
    pun = N.new('ShaderNodeValToRGB'); pun.color_ramp.elements[0].position = .555; pun.color_ramp.elements[1].position = .62
    L.new(geo.outputs['Pointiness'], pun.inputs['Fac'])
    som = N.new('ShaderNodeMath'); som.operation = 'MULTIPLY_ADD'; som.inputs[1].default_value = .55
    L.new(pun.outputs['Color'], som.inputs[0]); L.new(n1.outputs['Fac'], som.inputs[2])
    sog = N.new('ShaderNodeValToRGB'); sog.color_ramp.elements[0].position = 1 - quanto; sog.color_ramp.elements[1].position = 1 - quanto + .035
    L.new(som.outputs[0], sog.inputs['Fac'])
    var = N.new('ShaderNodeMix'); var.data_type = 'RGBA'; var.inputs['A'].default_value = (*base, 1)
    var.inputs['B'].default_value = (*[min(1, c * .55 + .08) for c in base], 1); L.new(n2.outputs['Fac'], var.inputs['Factor'])
    mix = N.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs['B'].default_value = (*sotto, 1)
    L.new(sog.outputs['Color'], mix.inputs['Factor']); L.new(var.outputs['Result'], mix.inputs['A'])
    sc_ = N.new('ShaderNodeMix'); sc_.data_type = 'RGBA'; sc_.blend_type = 'MULTIPLY'; sc_.inputs['Factor'].default_value = .9
    rp = N.new('ShaderNodeValToRGB'); rp.color_ramp.elements[0].color = (.12, .10, .06, 1); rp.color_ramp.elements[1].position = .75
    L.new(ao.outputs['AO'], rp.inputs['Fac']); L.new(mix.outputs['Result'], sc_.inputs['A']); L.new(rp.outputs['Color'], sc_.inputs['B'])
    L.new(sc_.outputs['Result'], b.inputs['Base Color'])
    ru = N.new('ShaderNodeMix'); ru.data_type = 'FLOAT'; ru.inputs['A'].default_value = rug; ru.inputs['B'].default_value = .85
    L.new(sog.outputs['Color'], ru.inputs['Factor']); L.new(ru.outputs['Result'], b.inputs['Roughness'])
    return m


giallo = sporco('giallo', (.80, .47, .035), (.62, .55, .40), 0, .40, .42)
latta = sporco('latta', (.36, .37, .36), (.20, .075, .028), 0, .52, .38)
gomma = sporco('gomma', (.03, .03, .032), (.10, .09, .07), 0, .15, .7)
P = []
P.append(tornio('base', [(.050, 0), (.068, .003), (.072, .010), (.072, .044), (.068, .050), (.064, .053), (.064, .058), (.058, .064), (.050, .067)], mat=giallo))
P.append(tornio('piede', [(.060, -.000), (.074, .000), (.0755, .005), (.074, .011), (.0725, .012)], mat=gomma))
P.append(tornio('collare', [(.050, .066), (.056, .066), (.057, .070), (.056, .075), (.050, .075)], mat=latta))
P.append(tornio('collare_su', [(.048, .177), (.056, .177), (.058, .181), (.056, .186), (.048, .186)], mat=latta))
P.append(tornio('cappello', [(.050, .185), (.075, .187), (.077, .190), (.070, .199), (.052, .212), (.044, .216), (.043, .224), (.036, .232), (.020, .237), (.006, .239)], mat=giallo))
P.append(tornio('camino', [(.044, .2155), (.0465, .2165), (.0465, .2185), (.044, .2195)], mat=latta))
P.append(tornio('manopola', [(.013, 0), (.015, .002), (.015, .012), (.012, .015), (.004, .016)], n=14, mat=gomma))
P[-1].rotation_euler = (math.pi / 2, 0, 0); P[-1].location = (0, -.070, .028)
for k in range(4):
    a = math.pi / 4 + k * math.pi / 2; x, y = .0555 * math.cos(a), .0555 * math.sin(a)
    P.append(tubo('asta', [(x, y, .070), (x * 1.05, y * 1.05, .09), (x * 1.05, y * 1.05, .165), (x, y, .182)], .0022, latta))
for z in (.108, .145):
    P.append(tubo('anello', [(.0590 * math.cos(t * math.pi / 16), .0590 * math.sin(t * math.pi / 16), z) for t in range(32)], .0016, latta, True))
# il manico: caduto di lato (la lanterna è per terra)
arco = []
for i in range(25):
    t = math.pi * i / 24; x = .074 * math.cos(t); h = .105 * math.sin(t) ** .8
    arco.append((x, h * math.sin(math.radians(68)), .190 + h * math.cos(math.radians(68)) if False else .190 + h * .37))
P.append(tubo('manico', arco, .0021, latta))
for s in (-1, 1):
    P.append(tornio('perno', [(.005, 0), (.006, .001), (.006, .006), (.003, .008)], n=10, mat=latta))
    P[-1].rotation_euler = (0, s * math.pi / 2, 0); P[-1].location = (s * .070, 0, .190)
bpy.ops.object.select_all(action='DESELECT')
for o in P: o.select_set(True)
bpy.context.view_layer.objects.active = P[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.join()
corpo = P[0]; corpo.name = corpo.data.name = 'lanterna'
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent()
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
# i bordi arrotondati quanto basta li fa la normale; si cuoce colore e ruvidità
imgs = {}
for nome, tipo in (('colore', 'DIFFUSE'), ('rugosita', 'ROUGHNESS')):
    im = bpy.data.images.new('lanterna_' + nome, 1024, 1024); imgs[nome] = im
    if nome == 'rugosita': im.colorspace_settings.name = 'Non-Color'
    for m in corpo.data.materials:
        t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im; m.node_tree.nodes.active = t
    sc.render.bake.use_pass_direct = sc.render.bake.use_pass_indirect = False; sc.render.bake.use_pass_color = True; sc.render.bake.margin = 6
    bpy.ops.object.select_all(action='DESELECT'); corpo.select_set(True); bpy.context.view_layer.objects.active = corpo
    bpy.ops.object.bake(type=tipo)
fin = bpy.data.materials.new('lanterna'); fin.use_nodes = True; N, L = fin.node_tree.nodes, fin.node_tree.links
b = N['Principled BSDF']
for nome, porta in (('colore', 'Base Color'), ('rugosita', 'Roughness')):
    t = N.new('ShaderNodeTexImage'); t.image = imgs[nome]; imgs[nome].pack(); L.new(t.outputs['Color'], b.inputs[porta])
corpo.data.materials.clear(); corpo.data.materials.append(fin)
for p in corpo.data.polygons: p.material_index = 0
vm = bpy.data.materials.new('vetro'); vm.use_nodes = True; vm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.95, .85, .6, 1)
# il vetro zigrinato: 28 costole
n = 56; v, f = [], []
for z, k in ((.074, .9), (.082, 1), (.170, 1), (.178, .9)):
    for i in range(n): a = 2 * math.pi * i / n; r = (.0515 + (.0012 if i % 2 else 0)) * k; v.append((r * math.cos(a), r * math.sin(a), z))
for j in range(3):
    for i in range(n): a, c = j * n + i, j * n + (i + 1) % n; f.append((a, c, c + n, a + n))
m = bpy.data.meshes.new('vetro'); m.from_pydata(v, [], f); m.materials.append(vm); ve = bpy.data.objects.new('vetro', m); sc.collection.objects.link(ve)
bm = bpy.data.materials.new('bulbo'); bm.use_nodes = True
bu = tornio('bulbo', [(.004, .078), (.007, .080), (.008, .095), (.014, .110), (.017, .124), (.014, .138), (.006, .147), (.001, .149)], n=18, mat=bm)
if len(sys.argv) > 2:
    e = bm.node_tree.nodes['Principled BSDF']; e.inputs['Emission Color'].default_value = (1, .7, .3, 1); e.inputs['Emission Strength'].default_value = 6
    vb = vm.node_tree.nodes['Principled BSDF']; vb.inputs['Transmission Weight'].default_value = 1; vb.inputs['Roughness'].default_value = .25
    cd = bpy.data.cameras.new('c'); cd.lens = 70; c = bpy.data.objects.new('c', cd); sc.collection.objects.link(c); c.location = (.42, -.62, .38); c.rotation_euler = (math.radians(70), 0, math.radians(34)); sc.camera = c
    for loc, en in (((1, -1, 1.5), 22), ((-1.2, -.3, .8), 9)):
        ld = bpy.data.lights.new('l', 'AREA'); ld.energy = en; ld.size = .8; l = bpy.data.objects.new('l', ld); l.location = loc; sc.collection.objects.link(l)
        l.rotation_euler = (-l.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.ops.mesh.primitive_plane_add(size=4); sc.render.resolution_x = 700; sc.render.resolution_y = 700; sc.cycles.samples = 48
    sc.render.filepath = os.path.abspath(sys.argv[2]); bpy.ops.render.render(write_still=True)
bpy.ops.object.select_all(action='DESELECT')
for o in (corpo, ve, bu): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(usc), use_selection=True, export_yup=True, export_image_format='JPEG', export_jpeg_quality=88)
print('triangoli', sum(len(p.vertices) - 2 for o in (corpo, ve, bu) for p in o.data.polygons), os.path.getsize(usc))
