"""Dai GLB di Meshy (meshy/) ai modelli delle quinte per Godot (godot/assets/show_quinte/): misure vere, origine in basso
al centro (il tutù: al gancio), texture a 1024 in JPG. Uso: blender-venv/bin/python assets_src/show_quinte/riduci.py [nomi]"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'show_quinte')
# nome: misura (m), asse, origine, giro Z, lato delle texture
SPEC = {
    'scarpine': (0.17, 'x', 'basso', 0, 512),
    'tutu': (1.35, 'z', 'alto', 0, 1024),
    'macchina_del_sole': (1.48, 'z', 'basso', 0, 1024),
    'grancassa': (0.86, 'x', 'centro', 0, 1024),
    'lavagna_luminosa': (1.62, 'z', 'basso', 0, 1024),
    'pupazzo_polpo': (0.62, 'x', 'basso', 0, 1024),
}
for nome in (sys.argv[1:] or SPEC):
    misura, asse, origine, rz, lato = SPEC[nome]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(QUI, 'meshy', nome + '.glb'))
    for img in bpy.data.images:
        if img.size[0] > lato:
            img.scale(lato, lato)
    ms = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in ms:
        o.select_set(True)
    bpy.context.view_layer.objects.active = ms[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    pts = [Matrix.Rotation(math.radians(rz), 4, 'Z') @ v.co for o in ms for v in o.data.vertices]
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    d = mx - mn
    s = misura / {'x': d.x, 'z': d.z}[asse]
    c = (mn + mx) / 2
    c.z = {'basso': mn.z, 'alto': mx.z, 'centro': c.z}[origine]
    m = Matrix.Diagonal((s, s, s, 1)) @ Matrix.Translation(-c) @ Matrix.Rotation(math.radians(rz), 4, 'Z')
    for o in ms:
        o.data.transform(m)
        o.data.update()
        o.name = nome
    f = os.path.join(OUT, nome + '.glb')
    bpy.ops.export_scene.gltf(filepath=f, use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85)
    print('MODELLO', nome, [round(v * s, 2) for v in d], sum(len(o.data.polygons) for o in ms), os.path.getsize(f) // 1024, 'KB')
