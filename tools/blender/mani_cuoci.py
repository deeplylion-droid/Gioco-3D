# Cuoce le mappe di base delle mani (posizione a riposo, normale in coordinate della mano, cavità, occlusione) in
# <cartella>/<nome>_{pos,cav,ao}.npy: da queste mani_dipingi.py dipinge pelle, cotone e segno.
# Uso: python tools/blender/mani_cuoci.py <mani.blend> <cartella> [larghezza=2048] [pelle,guanto]
import bpy, sys, os
import numpy as np
BL, CART = sys.argv[1], sys.argv[2]; W = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; H = W
os.makedirs(CART, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=BL); sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.render.bake.margin = 12; sc.render.bake.use_clear = True


def mat(tipo):
    m = bpy.data.materials.new(tipo); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links
    out = n['Material Output']; em = n.new('ShaderNodeEmission')
    if tipo == 'pos':
        a = n.new('ShaderNodeAttribute'); a.attribute_name = 'riposo'; l.new(a.outputs['Vector'], em.inputs['Color'])
    elif tipo == 'nor':
        g = n.new('ShaderNodeNewGeometry'); l.new(g.outputs['Normal'], em.inputs['Color'])
    elif tipo == 'cav':
        g = n.new('ShaderNodeNewGeometry'); l.new(g.outputs['Pointiness'], em.inputs['Color'])
    elif tipo == 'unghie':
        a = n.new('ShaderNodeAttribute'); a.attribute_name = 'ung'; l.new(a.outputs['Fac'], em.inputs['Color'])
    elif tipo == 'ao':
        a = n.new('ShaderNodeAmbientOcclusion'); a.inputs['Distance'].default_value = 0.02; a.samples = 16; l.new(a.outputs['AO'], em.inputs['Color'])
    l.new(em.outputs[0], out.inputs['Surface'])
    im = n.new('ShaderNodeTexImage'); im.image = bpy.data.images.new(tipo, W, H, float_buffer=True, alpha=True); im.image.colorspace_settings.name = 'Non-Color'
    n.active = im; return m, im.image


for nome, fuori in (('ManoSinistraAlta', 'pelle'), ('GuantoDestro', 'guanto')):
    if len(sys.argv) > 4 and fuori not in sys.argv[4]: continue
    o = bpy.data.objects[nome]; o.hide_render = False
    for q in sc.objects:
        q.select_set(False)
        if q.type == 'MESH': q.hide_render = q is not o
    o.select_set(True); bpy.context.view_layer.objects.active = o
    n = len(o.data.vertices); P = np.zeros(n * 3, np.float32); o.data.vertices.foreach_get('co', P)
    a = o.data.attributes.new('riposo', 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set('vector', P)
    if fuori == 'pelle':                       # le unghie, dagli insiemi di facce
        ins = np.zeros(len(o.data.polygons), np.int32); o.data.attributes['insieme'].data.foreach_get('value', ins)
        u = o.data.attributes.new('ung', 'FLOAT', 'FACE'); u.data.foreach_set('value', np.isin(ins, (67, 71, 75, 79, 83)).astype(np.float32))
    for tipo in ('pos', 'nor', 'cav', 'ao') + (('unghie',) if fuori == 'pelle' else ()):
        m, im = mat(tipo); o.data.materials.clear(); o.data.materials.append(m)
        sc.cycles.samples = 12 if tipo == 'ao' else (4 if tipo == 'unghie' else 1)
        bpy.ops.object.bake(type='EMIT')
        A = np.zeros(W * H * 4, np.float32); im.pixels.foreach_get(A); A = A.reshape(H, W, 4)[::-1]
        np.save(os.path.join(CART, fuori + '_' + tipo + '.npy'), A if tipo in ('pos', 'nor') else A[..., 0])
        if tipo == 'pos': np.save(os.path.join(CART, fuori + '_dentro.npy'), A[..., 3] > 0.5)
print('cotte')
