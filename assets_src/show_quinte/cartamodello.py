"""Il cartamodello della tua sagoma (tavolo della sartoria, nella tana): carta velina ritagliata attorno al corpo vero del
giocatore, a grandezza naturale, con la linea di taglio tratteggiata, le tacche e la mezzeria. Nessuna scritta.
Stampa anche dove vanno gli spilli (metri, dal centro del foglio). Uso: blender-venv/bin/python assets_src/show_quinte/cartamodello.py"""
import math
import os

import bpy
import cv2
import numpy as np
from PIL import Image
from mathutils import Euler

QUI = os.path.dirname(os.path.abspath(__file__))
GLB = os.path.join(QUI, '..', '..', 'godot', 'assets', 'models', 'corpo', 'corpo_giocatore.glb')
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'show_quinte', 'texture', 'cartamodello.png')
LUNGO, LARGO = 1.90, 0.86      # metri del foglio
K = 1024 / LUNGO
W, H = 1024, int(round(LARGO * K / 4) * 4)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
for nome, segno in (('braccio_S', 1), ('braccio_D', -1)):
    b = arm.pose.bones[nome]
    # le braccia chiuse lungo i fianchi: si gira attorno all'asse avanti-dietro del mondo
    r = Euler((0, math.radians(5) * segno, 0)).to_matrix()
    m = b.bone.matrix_local.to_3x3()
    b.rotation_mode = 'QUATERNION'
    b.rotation_quaternion = (m.inverted() @ r @ m).to_quaternion()
bpy.context.view_layer.update()
dep = bpy.context.evaluated_depsgraph_get()
im = np.zeros((H, W), np.uint8)
pts = []
for o in bpy.data.objects:
    if o.type != 'MESH' or o.find_armature() is None:
        continue
    e = o.evaluated_get(dep)
    me = e.to_mesh()
    v = np.array([(o.matrix_world @ x.co)[:] for x in me.vertices])
    pts.append(v)
    me.calc_loop_triangles()
    print('larghezza %.2f, alto %.2f-%.2f' % (np.ptp(v[:, 0]), v[:, 2].min(), v[:, 2].max()))
    # la testa a sinistra del foglio
    px = np.stack([(LUNGO * 0.5 - (v[:, 2] - 0.90)) * K, (v[:, 0] + LARGO * 0.5) * K], 1)
    for t in me.loop_triangles:
        cv2.fillConvexPoly(im, np.round(px[list(t.vertices)]).astype(np.int32), 255)
im = cv2.morphologyEx(im, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
im = cv2.morphologyEx(im, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8))


def largo(m, mm):
    r = int(mm / 1000 * K)
    return cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1)))


foglio = largo(im, 26)
rng = np.random.default_rng(7)
grana = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), 1.2)
pieghe = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), 26)
pieghe = (pieghe - pieghe.mean()) / pieghe.std()
base = np.ones((H, W, 3), np.float32) * np.array([0.80, 0.70, 0.52]) * (0.96 + 0.05 * pieghe + 0.5 * (grana - 0.5))[..., None]
for x in (W // 4, W // 2, 3 * W // 4):          # le pieghe del foglio ripiegato
    base[:, x - 1:x + 1] *= 0.80
    base[:, x + 1:x + 2] *= 1.10
segni = np.zeros((H, W), np.float32)


def contorno(m, tratto, vuoto, sp):
    out = np.zeros((H, W), np.uint8)
    for c in cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]:
        c = c[:, 0]
        if len(c) < 200:
            continue
        for i in range(0, len(c), tratto + vuoto):
            cv2.polylines(out, [c[i:i + tratto].reshape(-1, 1, 2)], False, 255, sp, cv2.LINE_AA)
    return out.astype(np.float32) / 255


segni += contorno(largo(im, 14), 100000, 0, 2) * 0.55
segni += contorno(im, 13, 8, 2)
y0 = H // 2
for x in range(int(W * 0.16), int(W * 0.60), 34):       # la mezzeria: tratto e punto
    cv2.line(segni, (x, y0), (x + 20, y0), 0.8, 2, cv2.LINE_AA)
    cv2.circle(segni, (x + 27, y0), 1, 0.8, -1)
segni *= 0.75 + 0.5 * grana
a = np.clip(segni, 0, 1)[..., None]
rgb = base * (1 - a) + np.array([0.16, 0.13, 0.30]) * a
bordo = cv2.erode(foglio, np.ones((3, 3), np.uint8))
rgb[(foglio > 0) & (bordo == 0)] *= 0.7
Image.fromarray(np.dstack([np.clip(rgb * 255, 0, 255), foglio]).astype(np.uint8), 'RGBA').save(OUT)
# gli spilli: lungo la linea di taglio, e fitti attorno alla mano sinistra
c = max(cv2.findContours(largo(im, 8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]
passo = int(0.17 * K)
v = [c[i] for i in range(0, len(c) - passo // 2, passo)]
print('SPILLI', ', '.join('Vector2(%.3f, %.3f)' % ((x - W / 2) / K, (y - H / 2) / K) for x, y in v))
print('foglio', W, H)
