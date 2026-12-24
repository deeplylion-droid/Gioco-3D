"""La roccia finta delle rapide: un campo di distanza solo (letto, scogli, gola, vulcano cavo, canale, muro nord, galleria), rotto
a strati e a blocchi come la roccia vera, poi ridotto in triangoli. Occlusione e "camminabile" nei colori dei vertici:
  R = occlusione, G = quanto e' cavita' (sporco, sale), B = 1 dove si cammina.
Scrive godot/assets/rapide/roccia_rapide.glb (pezzi per settore) + corpo_rapide.glb (collisioni) + alture.png (per il riflesso).
Uso: /home/user/tools/blender-venv/bin/python assets_src/rapide/roccia.py [passo 0.1]"""
import sys, os, json, math, struct, time
import numpy as np
from scipy.ndimage import zoom, map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification
qui = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, qui)
import pianta as P
H = float(sys.argv[1]) if len(sys.argv) > 1 else 0.1
USC = os.path.join(qui, '../../godot/assets/rapide'); T0 = time.time()
def dico(*a): print(f'{time.time()-T0:6.1f}s', *a, flush=True)
f32 = np.float32
X0, X1, Y0, Y1, Z0, Z1 = 0.25, 45.0, -5.4, 9.0, -7.9, 33.0
xs = np.arange(X0, X1, H, f32); ys = np.arange(Y0, Y1, H, f32); zs = np.arange(Z0, Z1, H, f32)
nx, ny, nz = len(xs), len(ys), len(zs)
rng = np.random.default_rng(11)
def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
_ret = rng.random((64, 64, 64)).astype(f32)
def rumore(x, y, z, fr, seme=0):   # valore 0..1, continuo, ripete ogni 64/fr metri
    c = np.stack(np.broadcast_arrays(x*fr+seme*7.3, y*fr+seme*3.1, z*fr+seme*5.7)).astype(f32)
    c = c % 64; i = np.floor(c).astype(np.int32); t = c-i; t = t*t*(3-2*t); i &= 63; j = (i+1) & 63
    def g(a, b, d): return _ret[a, b, d]
    x00 = g(i[0], i[1], i[2])*(1-t[0])+g(j[0], i[1], i[2])*t[0]; x10 = g(i[0], j[1], i[2])*(1-t[0])+g(j[0], j[1], i[2])*t[0]
    x01 = g(i[0], i[1], j[2])*(1-t[0])+g(j[0], i[1], j[2])*t[0]; x11 = g(i[0], j[1], j[2])*(1-t[0])+g(j[0], j[1], j[2])*t[0]
    return (x00*(1-t[1])+x10*t[1])*(1-t[2])+(x01*(1-t[1])+x11*t[1])*t[2]
def smin(a, b, k): h = np.clip(0.5+0.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a, b, k): return -smin(-a, -b, k)
def seg(px, pz, pts):              # distanza in pianta da una spezzata e quota interpolata
    best = np.full(px.shape, 1e9, f32); q = np.zeros(px.shape, f32)
    for a, b in zip(pts, pts[1:]):
        dx, dz = b[0]-a[0], b[2]-a[2]; L = max(dx*dx+dz*dz, 1e-6); t = np.clip(((px-a[0])*dx+(pz-a[2])*dz)/L, 0, 1)
        d = np.hypot(px-a[0]-t*dx, pz-a[2]-t*dz); m = d < best; best = np.where(m, d, best); q = np.where(m, a[1]+(b[1]-a[1])*t, q)
    return best, q
# ---------------------------------------------------------------- pianta (mappe x,z)
XX, ZZ = np.meshgrid(xs, zs, indexing='ij'); R = np.hypot(XX-P.C[0], ZZ-P.C[1]); A = np.degrees(np.arctan2(ZZ-P.C[1], XX-P.C[0]))
ta = [-180, -155, -141, -95, -92.5, -89.5, -86, -56, -51, -40, -34, 5, 25, 40, 60, 90, 125, 152, 168, 180]
qa = [-0.2, -0.5, -1.64, -1.64, -1.75, -1.75, -3.7, -3.7, -1.75, -1.1, -0.76, -0.88, -0.98, -1.6, -2.2, -2.95, -3.2, -3.2, -0.6, -0.2]
G = np.interp(A, ta, qa).astype(f32)
n1 = rumore(XX, 0, ZZ, 0.55, 1); n2 = rumore(XX, 0, ZZ, 2.0, 2)
piano = (A > -36) & (A < 27) & (R > 11.8) & (R < 19.6)
G += (n1-0.5)*np.where(piano, 0.10, 0.26)+(n2-0.5)*np.where(piano, 0.03, 0.10)
sole = np.exp(-((A+5)/12)**2)
G += (1.7-1.35*sole)*ss(18.9, 20.7, R)*np.where((A > -150) & (A < 40), 1, 0)
G += 0.9*ss(9.5, 8.7, R)*np.where((A > -150) & (A < 60), 1, 0.0)
# la gola: due pareti alte attorno alla strada
gp = [(q['p'][0], q['y'], q['p'][1]) for q in P.GOLA]; dg, qg = seg(XX, ZZ, gp)
ing = ss(30, 36, A)*ss(118, 100, A)                        # dove comandano le pareti della gola
alta = 3.3+1.5*(rumore(XX, 0, ZZ, 0.35, 3)-0.5)*2
pareti = np.where(dg < 1.55, qg, qg+alta*ss(1.55, 2.3, dg)+0.6*ss(2.3, 4.0, dg))
largo = np.hypot(XX-17.4, ZZ-25.2); pareti = np.where(largo < 3.0, np.minimum(pareti, qg+alta*ss(2.2, 3.0, largo)), pareti)
G = np.where(A > 0, G*(1-ing)+pareti*ing, G).astype(f32)
sud = ss(100, 118, A)*ss(176, 160, A); G = G*(1-sud)+sud*np.minimum(1.6, -3.2+4.6*ss(2.6, 4.2, seg(XX, ZZ, [(q[0], 0, q[1]) for q in P.corsa[:4]])[0])+n1)
ovest = np.where((XX < 12.5) & (ZZ > 5.4) & (np.abs(A) > 150), 1.0, 0.0); G = np.where(ovest > 0, np.maximum(G, 0.2+1.8*ss(5.4, 8, ZZ)*n1), G).astype(f32)
# il walk: scogli, spiaggia, gola -> quota dove si cammina (NaN altrove)
W = np.full(XX.shape, np.nan, f32); W[piano] = G[piano]; m = (dg < 1.35) & (A > 20); W[m] = qg[m]
tutti = P.CUBO+P.ALTA+[{'n': 'agn', 'p': P.agn, 'y': 0.30, 'r': 0.75}]     # lo scoglio dell'agnellino, davanti al sole
# ---------------------------------------------------------------- blocchi e strati (3D), a fette
cel = []
for passo, seme in ((1.15, 1), (0.42, 2)):
    r2 = np.random.default_rng(seme); gx = np.arange(X0-2, X1+2, passo); gy = np.arange((Y0-1)*1.9, (Y1+1)*1.9, passo); gz = np.arange(Z0-2, Z1+2, passo)
    g = np.stack(np.meshgrid(gx, gy, gz, indexing='ij'), -1).reshape(-1, 3); g += r2.uniform(-0.48, 0.48, g.shape)*passo
    cel.append((cKDTree(g), r2.uniform(-1, 1, len(g)).astype(f32), passo))
def rotta(px, py, pz):             # quanto la superficie esce (+) o rientra (-), m
    # letti inclinati di 9 gradi, a scalini
    l = py+0.16*px-0.05*pz+0.5*(rumore(px, py, pz, 0.28, 4)-0.5); s = l/0.62; f = s-np.floor(s); gr = rumore(np.floor(s), 0, 0, 0.77, 6)
    str1 = (ss(0.0, 0.16, f)*(1-0.55*f))*0.17*(0.4+1.2*gr); s = l/0.17+3; f = s-np.floor(s); str2 = ss(0, 0.25, f)*(1-0.5*f)*0.035
    out = str1+str2-0.17
    for (al, val, passo), amp, cr in ((cel[0], 0.17, 0.10), (cel[1], 0.055, 0.035)):
        q = np.stack([px+0.35*(rumore(px, py, pz, 0.9, 8)-0.5), l*1.9, pz], -1); d, i = al.query(q, k=2, workers=4)
        out += val[i[:, 0]]*amp-cr*np.exp(-((d[:, 1]-d[:, 0])/(0.07*passo+0.02))**2)
    return out.astype(f32)
vol = np.empty((nx, ny, nz), f32)
# i gradini per risalire dall'acqua: (sotto la cima, raggio, giro)
GRADINI = {k: ((0.52, 0.50, 0.0), (1.08, 0.55, 0.9)) for k in ('R1', 'R2', 'R4', 'R5')}; GRADINI['R2'] = ((0.52, 0.50, 2.75), (1.08, 0.55, 3.5)); GRADINI['R3'] = ((0.52, 0.55, 0.0),); GRADINI['F0'] = ((0.55, 0.6, 0.0), (1.0, 0.6, 0.8))
raggio_v = lambda y: 1.75+(8.7-1.75)*np.power(np.clip((8.0-y)/9.0, 0, 1.6), 1.18)
bordo_v = 7.6+0.8*(rumore(np.cos(np.radians(A))*3, 0, np.sin(np.radians(A))*3, 1.0, 9)-0.3)
coste = 0.45*(rumore(np.cos(np.radians(A))*4, 0, np.sin(np.radians(A))*4, 1.0, 5)-0.5)*2
massi = []
r3 = np.random.default_rng(5)
for k in range(64):
    t = r3.uniform(-150, 178); rr = r3.uniform(18.9, 20.6); r = r3.uniform(0.8, 1.9)
    if -30 < t < 40: r *= 0.42; rr = r3.uniform(19.8, 20.7)
    if 25 < t < 122: continue
    massi.append((*P.pol(t, rr), float(np.interp(t, ta, qa))+0.5, r, r*r3.uniform(0.8, 1.7), r3.uniform(0, 6)))
corsa = [(q[0], q[2], q[1]) for q in P.corsa]
canale_fuori = [c for c in corsa[:5]]+[corsa[53]]+corsa[54:59]
d_can1, q_can1 = seg(XX, ZZ, corsa[:4]+[(16.4, -2.6, 12.6)]); d_can2, q_can2 = seg(XX, ZZ, [(24.6, -2.6, 8.6)]+corsa[54:59]+[(33.0, -4.6, -9.0)])
def fondo(y):                       # tutto a questa quota
    d = (y-G)*0.62
    # i fianchi pesano meno: gradiente grande dove G sale di colpo
    return d
gz_, gx_ = np.gradient(G, H)[1], np.gradient(G, H)[0]; pend = np.sqrt(1+np.minimum(gx_**2+gz_**2, 12)); pend = gaussian_filter(pend, 2)
an = {}
for q in tutti:
    a = np.arctan2(ZZ-q['p'][1], XX-q['p'][0]); r = np.hypot(XX-q['p'][0], ZZ-q['p'][1])
    k = hash(q['n']) % 1 + ord(q['n'][-1])*1.7+ord(q['n'][0]); bor = 0.34*(rumore(np.cos(a)*1.1+k, 0, np.sin(a)*1.1+k, 1, 7)-0.45)
    an[q['n']] = r-bor; m = r-bor < q['r']+0.05; W[m] = q['y']
dico('pianta', (nx, ny, nz), nx*ny*nz//10**6, 'M')
for j, y in enumerate(ys):
    y = float(y); d = (y-G)/pend
    # scogli: cima piana, fianchi che si allargano, un gradino basso per risalire
    for q in tutti:
        fr = an[q['n']]; giu = max(q['y']-y, 0.0); r = q['r']+0.03*giu+0.07*giu*giu
        c = smax(fr-r, np.full_like(fr, y-q['y']), 0.10); d = smin(d, c, 0.10)
        t = ord(q['n'][-1])*2.1
        for giu_, r_, dt in GRADINI.get(q['n'], ((0.52, 0.5, 0.0),)):
            ex, ez = q['p'][0]+math.cos(t+dt)*(q['r']+0.22+0.35*(giu_ > 0.8)), q['p'][1]+math.sin(t+dt)*(q['r']+0.22+0.35*(giu_ > 0.8)); b = q['y']-giu_
            rr = np.hypot(XX-ex, ZZ-ez); d = smin(d, smax(rr-r_-0.12*max(b-y, 0), np.full_like(rr, y-b), 0.08), 0.08)
    for mx, mz, my, r, al, k in massi:
        if y > my+al*1.2: continue
        q = np.sqrt(((XX-mx)/r)**2+((y-my)/al)**2+((ZZ-mz)/r)**2)
        d = np.where(q < 2.2, smin(d, ((q-1)*min(r, al)).astype(f32), 0.12), d)
    # vulcano
    rv = raggio_v(y)+coste*(0.4+0.6*ss(8, 0, y)); v = (R-rv)*0.8; v = smax(v, (y-bordo_v)*0.9, 0.3)
    d = smin(d, v, 0.5)
    # vuoto dentro: il gorgo
    ri = 6.2*np.sqrt(max(1-max((y+0.4)/8.6, 0)**2, 0.0)) if y < 8.2 else 1.2; ri = float(np.clip(min(ri, raggio_v(y)-1.15), 1.0, 6.2)); ri = max(ri, 0.75*raggio_v(y)) if y > 5.5 else ri
    d = smax(d, -(R-ri-0.25*coste), 0.25) if y > -4.6 else d
    # canale: bocca del vulcano, uscita, gallerie sotto H1 e il bivio
    for dc, qc, lar in ((d_can1, q_can1, 1.55), (d_can2, q_can2, 1.45)):
        su = 2.45 if lar > 1.5 else 1.85
        arco = lar*np.sqrt(np.clip(1-np.maximum((y-qc-0.7)/(su-0.7), 0)**2, 0, 1)); c = smax(dc-arco, np.maximum(qc-0.75-y, y-qc-su), 0.2)
        d = smax(d, -c*0.9, 0.22)
    # pozze profonde
    for q in P.FONDE.values():
        e = np.hypot((XX-q['c'][0])/q['r'][0], (ZZ-q['c'][1])/q['r'][1]); mr = min(q['r']); bs = 1.0-0.10*ss(0, 2.2, q['pelo']-y)
        c = np.maximum((e-bs-0.05*(n1-0.5))*mr, q['pelo']-q['fondo']-y); c = np.where(y > q['pelo']+0.9, 9, c); d = smax(d, -c, 0.10)
        # la riva scende morbida verso il pelo
        ri_ = (e-1)*mr; quota = q['pelo']+0.02+0.55*ss(0.25, 1.9, ri_); d = np.where((ri_ > -0.1) & (ri_ < 2.0) & np.isnan(np.where(W > q['pelo']+0.7, W, np.nan)) & (y < 0.2), np.maximum(d, np.minimum((y-quota)*0.8, 3)*np.where(y < quota+1.2, 1, 1)*1.0-0.0) if False else d, d)
    for q in P.PICC.values():
        c = np.maximum(np.maximum(np.abs(XX-q['c'][0]), np.abs(ZZ-q['c'][1]))-0.56, q['pelo']-0.72-y); c = np.where(y > q['pelo']+1.2, 9, c); d = np.maximum(d, -c)
    # muro nord e blocco dell'ingresso con la galleria
    cima = 5.6+1.4*(rumore(XX, 0, 0*ZZ, 0.4, 12)-0.5)*2; mn = np.maximum(np.abs(ZZ+7.75)-0.72-0.5*(rumore(XX, y, 0*ZZ, 0.45, 13)-0.4), np.maximum(y-cima, XX-34.0)); d = smin(d, mn, 0.35)
    bl = np.maximum(np.maximum(XX-6.55-0.5*(rumore(0*XX, y, ZZ, 0.6, 14)-0.5), ZZ-7.6), y-4.6-1.2*n1); d = smin(d, bl, 0.4)
    dgal, qgal = seg(XX, ZZ, [(-2, 0, 0), (2.6, 0, 0), (2.6, 0, 3.2), (4.6, 0, 3.2), (9.0, 0.6, 3.2)])
    arco = 1.05*np.sqrt(np.clip(1-max((y-1.3)/1.45, 0)**2, 0, 1)) if y < 2.75 else np.full_like(dgal, 0)
    d = smax(d, -np.maximum(dgal-arco, qgal-y), 0.12) if y < 2.8 else d
    pd = P.PEDANA; c = np.maximum(np.maximum(np.maximum(pd['x'][0]-0.1-XX, XX-pd['x'][1]), np.maximum(pd['z'][0]-ZZ, ZZ-pd['z'][1])), np.maximum(pd['y']-0.42-y, y-6)); d = smax(d, -c, 0.1)
    d = np.where((XX > 6.9) | (ZZ > 7.8), np.maximum(d, R-21.38), d)      # la tela resta davanti
    # la terrazza in cima al nastro: roccia tagliata piana, da cui si rivede tutto
    if y > 3.3: d = smax(d, -np.maximum(np.maximum(XX-6.9-0.3*n1, ZZ-1.2-0.6*n1), 3.55-y), 0.1)
    vol[:, j, :] = d
dico('forma')
W[(XX > 0) & (dgal < 1.0) & (XX < 7)] = np.nan_to_num(qgal[(XX > 0) & (dgal < 1.0) & (XX < 7)])
# ---------------------------------------------------------------- si rompe la superficie
idx = np.argwhere(np.abs(vol) < 0.42); px, py, pz = xs[idx[:, 0]], ys[idx[:, 1]], zs[idx[:, 2]]; dico('vicini', len(idx)//1000, 'k')
piede = W[idx[:, 0], idx[:, 2]]; amp = np.ones(len(idx), f32); ok = ~np.isnan(piede); amp[ok] = ss(0.03, 0.45, piede[ok]-py[ok]); amp[ok & (py > piede+0.35)] = 1.0
mm = ok & (py > piede) & (py <= piede+0.35); amp[mm] = 0.0
sott = np.empty(len(idx), f32)
for k in range(0, len(idx), 1500000): sott[k:k+1500000] = rotta(px[k:k+1500000], py[k:k+1500000], pz[k:k+1500000])
gg = np.abs(py-G[idx[:, 0], idx[:, 2]]); amp *= 0.55+0.45*ss(0.25, 0.7, gg)
vol[idx[:, 0], idx[:, 1], idx[:, 2]] -= sott*amp; dico('rotta')
vol[:, 0, :] = np.maximum(vol[:, 0, :], 0.05); vol[0] = np.maximum(vol[0], .05); vol[-1] = .05; vol[:, :, 0] = np.maximum(vol[:, :, 0], .05); vol[:, :, -1] = .05; vol[:, -1] = .05
# alture per il riflesso: quota piu' alta della roccia, 8 bit fra -5,4 e 9
sol = vol < 0; top = np.where(sol.any(1), ys[ny-1-np.argmax(sol[:, ::-1, :], 1)], Y0); np.save('/tmp/top.npy', top)
import cv2
tt = cv2.resize(top.T.astype(f32), (512, 512), interpolation=cv2.INTER_AREA); cv2.imwrite(os.path.join(USC, 'alture.png'), np.clip((tt-Y0)/(Y1-Y0)*255, 0, 255).astype(np.uint8))
v, f, n, _ = marching_cubes(vol, 0.0, spacing=(H, H, H)); v += np.array([X0, Y0, Z0]); dico('triangoli', len(f)//1000, 'k')
# via le briciole staccate
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def senza_briciole(v, f, minimo):
    nc, lab = connected_components(coo_matrix((np.ones(len(f)*2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(len(v),)*2), False)
    cnt = np.bincount(lab[f[:, 0]]); keep = cnt[lab[f[:, 0]]] > minimo; f = f[keep]; u, inv = np.unique(f, return_inverse=True); return v[u], inv.reshape(-1, 3)
v, f = senza_briciole(v, f, 4000)
def quote(p): return map_coordinates(vol, [(p[:, 0]-X0)/H, (p[:, 1]-Y0)/H, (p[:, 2]-Z0)/H], order=1, mode='nearest')
def grad(p): e = H; g = np.stack([quote(p+np.eye(3)[i]*e)-quote(p-np.eye(3)[i]*e) for i in range(3)], -1); return g/np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
def scrivi_glb(via, pezzi):
    buf = b''; bv = []; ac = []; me = []; no = []
    def agg(a, tipo, ct, tgt, mm=False):
        nonlocal buf
        while len(buf) % 4: buf += b'\0'
        bv.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, 'target': tgt}); buf += a.tobytes()
        x = {'bufferView': len(bv)-1, 'componentType': ct, 'count': len(a), 'type': tipo}
        if mm: x['min'] = a.min(0).tolist(); x['max'] = a.max(0).tolist()
        if tipo == 'VEC4': x['normalized'] = True
        ac.append(x); return len(ac)-1
    for nome, v, n, c, f in pezzi:
        at = {'POSITION': agg(v.astype(f32), 'VEC3', 5126, 34962, True)}
        if n is not None: at['NORMAL'] = agg(n.astype(f32), 'VEC3', 5126, 34962)
        if c is not None: at['COLOR_0'] = agg(np.clip(c*255, 0, 255).astype(np.uint8), 'VEC4', 5121, 34962)
        i = agg(f.reshape(-1, 1).astype(np.uint32), 'SCALAR', 5125, 34963); ac[i]['count'] = f.size
        me.append({'name': nome, 'primitives': [{'attributes': at, 'indices': i, 'material': 0}]}); no.append({'name': nome, 'mesh': len(me)-1})
    while len(buf) % 4: buf += b'\0'
    j = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(no)))}], 'nodes': no, 'meshes': me, 'accessors': ac, 'bufferViews': bv,
         'buffers': [{'byteLength': len(buf)}], 'materials': [{'name': 'roccia_finta', 'pbrMetallicRoughness': {'roughnessFactor': 0.9, 'metallicFactor': 0}}]}
    js = json.dumps(j).encode(); js += b' '*(-len(js) % 4)
    open(via, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(js)+len(buf))+struct.pack('<II', len(js), 0x4E4F534A)+js+struct.pack('<II', len(buf), 0x004E4942)+buf)
BERS = int(sys.argv[2]) if len(sys.argv) > 2 else 420000
def riduci(v, f, a): r = max(0.0, 1-a/len(f)); return fast_simplification.simplify(v.astype(f32), f.astype(np.int32), target_reduction=r, agg=4) if r > 0 else (v, f)
vr, fr = riduci(v, f, BERS); vr = vr.astype(np.float64); dico('ridotta', len(fr)//1000, 'k'); n = grad(vr)
ao = np.zeros(len(vr)); 
for s, p in ((0.12, .22), (0.3, .22), (0.7, .22), (1.4, .2), (2.6, .14)): ao += p*np.clip(quote(vr+n*s)/s*1.15, 0, 1)
cav = np.clip(0.5-(quote(vr+n*0.18)/0.18-0.72)*1.6, 0, 1)
ix = np.clip(((vr[:, 0]-X0)/H).astype(int), 0, nx-1); iz = np.clip(((vr[:, 2]-Z0)/H).astype(int), 0, nz-1); w = W[ix, iz]; cam = np.where(np.isnan(w), 0, np.clip(1-np.abs(vr[:, 1]-np.nan_to_num(w))/0.25, 0, 1))
col = np.stack([np.clip(ao, 0, 1), cav, cam, np.ones(len(vr))], 1)
cen = vr[fr].mean(1); sett = (np.floor(cen[:, 0]/11.3).astype(int)*10+np.floor((cen[:, 2]+8)/10.3).astype(int)); pezzi = []
for k in np.unique(sett):
    g = fr[sett == k]; u, inv = np.unique(g, return_inverse=True); pezzi.append((f'roccia_{k:02d}', vr[u], n[u], col[u], inv.reshape(-1, 3)))
scrivi_glb(os.path.join(USC, 'roccia_rapide.glb'), pezzi)
vc, fc = riduci(v, f, 110000); scrivi_glb(os.path.join(USC, 'corpo_rapide.glb'), [('corpo', vc, None, None, fc)]); dico('scritto', len(pezzi), 'pezzi', len(fc)//1000, 'k corpo')
