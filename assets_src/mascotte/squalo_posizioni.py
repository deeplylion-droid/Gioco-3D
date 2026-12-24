"""Per ogni texel della texture del mostro-squalo, dove sta sul corpo (posa di riposo, metri) e la sua normale: serve a dipingere
sulla texture ragionando nello spazio (squalo_vernice.py). Uso: blender-venv/bin/python squalo_posizioni.py <uscita.npz> [lato]"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mostro_bocca as BOCCA
N = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
ob = BOCCA.carica(); me = ob.data; me.calc_loop_triangles()
uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
no = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
n = len(me.loop_triangles); tl = np.empty(n * 3, np.int32); me.loop_triangles.foreach_get('loops', tl); tl = tl.reshape(-1, 3)
tv = np.empty(n * 3, np.int32); me.loop_triangles.foreach_get('vertices', tv); tv = tv.reshape(-1, 3)
pos = np.full((N, N, 3), np.nan, np.float32); nor = np.zeros((N, N, 3), np.float32)
P = uv[tl] * N; P[..., 1] = N - P[..., 1]
for k in range(n):
    p = P[k]; x0, y0 = np.floor(p.min(0) - .5).astype(int); x1, y1 = np.ceil(p.max(0) + .5).astype(int)
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, N), min(y1, N)
    if x1 <= x0 or y1 <= y0: continue
    gx, gy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
    a, b, c = p; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
    if abs(d) < 1e-9: continue
    w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / d; w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / d
    w0 = 1 - w1 - w2; m = (w0 > -.35) & (w1 > -.35) & (w2 > -.35)
    W = np.stack([w0, w1, w2], -1)[m]; yy, xx = gy[m].astype(int), gx[m].astype(int)
    pos[yy, xx] = W @ co[tv[k]]; nor[yy, xx] = W @ no[tv[k]]
np.savez_compressed(sys.argv[1], pos=pos, nor=nor)
print('coperti', float(np.isfinite(pos[..., 0]).mean()))
