"""Scrive il GLB del mostro-squalo A con lo scheletro nuovo: godot/assets/models/mascotte/mostro_squalo_A2.glb (senza animazioni, per ora) e
mostro_squalo_A2_labbra.json (i bordi della bocca, per la bava). Le texture sono quelle approvate, byte per byte, più quella degli occhi.
Si lancia dopo pesi.py:  python esporta.py            il modello del gioco
                         python esporta.py --pose     anche lavoro/mostro_squalo_A2_pose.glb, con le pose di prova come animazione (una al secondo)
Fino a 8 ossa per vertice (JOINTS_1/WEIGHTS_1: Godot le legge). Unità metri, y in alto, come vuole il glTF."""
import json, struct, sys
import numpy as np
import base as B, ossa as O, bocca as BO, posa as PO, carne as CA, ombra as OM

NOME = 'mostro_squalo_A2'; PZ = BO.PEZZI
C4 = np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.]])           # dagli assi di Blender a quelli del glTF
MATERIALI = {
    'bocca_interno': dict(doubleSided=True, pbrMetallicRoughness=dict(metallicFactor=0)),
    BO.CARNE: dict(doubleSided=True, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.36)),
    'denti': dict(doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=[.55, .48, .38, 1], metallicFactor=0, roughnessFactor=.38)),
    'occhio': dict(pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.10)),
}


class Scrittore:
    """accumula i dati binari e gli accessori"""
    def __init__(s): s.b = bytearray(); s.viste = []; s.acc = []

    def vista(s, dati, target=None):
        while len(s.b) % 4: s.b.append(0)
        v = dict(buffer=0, byteOffset=len(s.b), byteLength=len(dati)); s.b += dati
        if target: v['target'] = target
        s.viste.append(v); return len(s.viste) - 1

    def dati(s, a, tipo, comp, target=None, norm=False, limiti=False):
        a = np.ascontiguousarray(a); x = dict(bufferView=s.vista(a.tobytes(), target), componentType=comp, count=len(a), type=tipo)
        if norm: x['normalized'] = True
        if limiti: x['min'], x['max'] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
        s.acc.append(x); return len(s.acc) - 1


def normali_finali(z, J, W):
    """normali per angolo: quelle scolpite nel modello; per i pezzi nuovi calcolate (la gengiva che a riposo è piegata, con la bocca protesa)"""
    P, F, mat, pz = z['P'], z['F'], z['mat'], z['x_pezzo']; N = z['normali'].copy(); nuove = np.linalg.norm(N, axis=2) < .5; out = N
    Fn = F[mat != 0]; n = B.normali(P, Fn)
    # la gengiva distesa: normali nella posa del morso, riportate al riposo con la rotazione di ogni vertice
    D = PO.risolvi(PO.Posa(protende=1.)); q = B.deforma(P, W, J, D); st = np.zeros(len(P), bool); st[np.unique(F[(pz[F] == PZ['striscia']).any(1)])] = True; nq = B.normali(q, F[(pz[F] == PZ['striscia']).any(1)]); i = np.where(st)[0]; R = np.einsum('nk,nkij->nij', W[i], D[J[i], :3, :3]); n[i] = np.einsum('nji,nj->ni', R, nq[i])
    for s in 'LR': k = pz == PZ[f'occhio.{s}']; n[k] = P[k] - O.OCCHIO[s][0]
    # il bordo del taglio in certi punti si ripiega su se stesso (la carne scolpita fa una grinza): lì la cavità prende la normale del suo primo anello, liscia
    from scipy.spatial import cKDTree
    for lato, c in (('l_su', 'cavita_su'), ('l_giu', 'cavita_giu')): a = np.where((pz == PZ[c]) & (z['x_prof'] == z['x_prof'][pz == PZ[c]].min()))[0]; v = z[lato]; n[v] = n[a[cKDTree(P[a]).query(P[v], k=3)[1]]].mean(1)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); out[nuove] = n[F][nuove]; l = np.linalg.norm(out, axis=2, keepdims=True); return out / np.maximum(l, 1e-9)


def quota(W):
    """pesi a 16 bit con somma esatta"""
    w = np.floor(W * 65535 + .5).astype(np.int64); w[np.arange(len(w)), W.argmax(1)] += 65535 - w.sum(1); return w.astype(np.uint16)


def locali(M):
    """(traslazione, quaternione, scala) di matrici locali con scala uniforme"""
    s = np.cbrt(np.linalg.det(M[:3, :3])); return M[:3, 3], B.quat(M[:3, :3] / s), s


def scrivi(f, anim=None):
    z = np.load(B.LAVORO + '/mesh.npz'); w = np.load(B.LAVORO + '/pesi.npz', allow_pickle=True); P, F, UV, mat = z['P'], z['F'], z['UV'], z['mat']; nomi = [str(x) for x in z['nomi']]; J, W = w['J'], w['W']; NO = normali_finali(z, J, W); S = Scrittore(); ossa = PO.OSSA; n_o = len(ossa)
    assert [str(x) for x in w['ossa']] == PO.NOMI
    # --- la mesh: una sola, una superficie per materiale; i vertici si dividono dove cambiano UV o normale
    prim = []; mats = []; conta = 0; mappa = []; coperta = OM.da_dietro(P, F, J, W)
    for i, n in enumerate(nomi):
        k = np.where(mat == i)[0]
        if not len(k): continue
        f_ = F[k]; chi = np.c_[f_.reshape(-1, 1), np.round(UV[k].reshape(-1, 2) * 65536), np.round(NO[k].reshape(-1, 3) * 2048)].astype(np.int64); _, primo, inv = np.unique(chi, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
        # in ordine di apparizione: i triangoli vicini restano vicini in memoria
        o = np.argsort(primo); rango = np.empty(len(o), int); rango[o] = np.arange(len(o)); idx = rango[inv]; primo = primo[o]; v = f_.reshape(-1)[primo]; conta += len(v); mappa.append(v); p = B.in_gltf(P[v]).astype(np.float32); q = quota(W[v]); jj = np.where(q > 0, J[v], 0).astype(np.uint8)
        a = dict(POSITION=S.dati(p, 'VEC3', 5126, 34962, limiti=True), NORMAL=S.dati(B.in_gltf(NO[k].reshape(-1, 3)[primo]).astype(np.float32), 'VEC3', 5126, 34962), TEXCOORD_0=S.dati(UV[k].reshape(-1, 2)[primo].astype(np.float32), 'VEC2', 5126, 34962),
                 JOINTS_0=S.dati(jj[:, :4], 'VEC4', 5121, 34962), WEIGHTS_0=S.dati(q[:, :4], 'VEC4', 5123, 34962, norm=True), JOINTS_1=S.dati(jj[:, 4:], 'VEC4', 5121, 34962), WEIGHTS_1=S.dati(q[:, 4:], 'VEC4', 5123, 34962, norm=True))
        # UV2: nei denti dov'è il dente a riposo (lo sporco dello shader resta attaccato quando la testa si muove), nella pelle quanto è coperta dalla luce di dietro
        if n == 'denti': a['TEXCOORD_1'] = S.dati(P[v][:, :2].astype(np.float32), 'VEC2', 5126, 34962)
        if n == 'mostro_squalo_A': a['TEXCOORD_1'] = S.dati(np.c_[np.round(coperta[v] * 65535), np.zeros(len(v))].astype(np.uint16), 'VEC2', 5123, 34962, norm=True)
        x = S.dati(idx.astype(np.uint16 if len(v) < 65535 else np.uint32), 'SCALAR', 5123 if len(v) < 65535 else 5125, 34963); prim.append(dict(attributes=a, indices=x, material=len(mats), mode=4)); mats.append(n)
    # --- immagini e materiali
    g = B.Glb(B.SORGENTE); im = []
    for i, x in enumerate(g.j['images']): b, mime = g.immagine(i); im.append(dict(bufferView=S.vista(b), mimeType=mime, name=x['name']))
    import cv2
    b = cv2.imencode('.jpg', BO.texture_occhio()[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])[1].tobytes(); im.append(dict(bufferView=S.vista(b), mimeType='image/jpeg', name='mostro_squalo_A_occhio'))
    a, b = CA.bordi_del_modello(P, F, UV, mat, z['x_lato_b'], z['l_lab'], z['l_den'])
    for x, n in zip(CA.texture(a, b, z['l_bozzo']) + CA.cavo(), ('carne', 'carne_normali', 'bocca', 'bocca_normali', 'bocca_rugosita')):
        if n == 'bocca_rugosita': x = cv2.resize(x, (256, 256), interpolation=cv2.INTER_AREA)
        im.append(dict(bufferView=S.vista(cv2.imencode('.jpg', x[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])[1].tobytes()), mimeType='image/jpeg', name=f'mostro_squalo_A_{n}'))
    dove = {x['name'].split('mostro_squalo_A_')[1]: i for i, x in enumerate(im)}; tex = [dict(sampler=0, source=i) for i in range(len(im))]; mm = []
    for n in mats:
        if n == 'mostro_squalo_A': m = json.loads(json.dumps(g.j['materials'][0])); assert [t['source'] for t in g.j['textures']] == [0, 1, 2]
        else: m = dict(name=n, **json.loads(json.dumps(MATERIALI[n])))
        if n == 'occhio': m['pbrMetallicRoughness']['baseColorTexture'] = dict(index=dove['occhio'])
        if n == BO.CARNE: m['pbrMetallicRoughness']['baseColorTexture'] = dict(index=dove['carne']); m['normalTexture'] = dict(index=dove['carne_normali'])
        if n == 'bocca_interno': m['pbrMetallicRoughness'].update(baseColorTexture=dict(index=dove['bocca']), metallicRoughnessTexture=dict(index=dove['bocca_rugosita'])); m['normalTexture'] = dict(index=dove['bocca_normali'])
        mm.append(m)
    # --- lo scheletro: nodo 0 l'armatura, 1..n le ossa, ultimo la pelle
    G = PO.RIPOSO; nodi = [dict(name='MostroSqualo')]
    for i, x in enumerate(ossa):
        M = C4 @ G[i] if PO.PADRE[i] < 0 else B.inv(G[PO.PADRE[i]]) @ G[i]; t, q, s = locali(M); nodi.append(dict(name=x[0], translation=[round(float(v), 7) for v in t], rotation=[round(float(v), 7) for v in q]))
    for i in range(n_o):
        if PO.PADRE[i] >= 0: nodi[PO.PADRE[i] + 1].setdefault('children', []).append(i + 1)
    nodi.append(dict(name='MostroSqualo_corpo', mesh=0, skin=0)); nodi[0]['children'] = [1, len(nodi) - 1]
    ibm = np.array([B.inv(C4 @ G[i]).T for i in range(n_o)], np.float32); skin = dict(name='MostroSqualo', skeleton=0, joints=list(range(1, n_o + 1)), inverseBindMatrices=S.dati(ibm.reshape(-1, 16), 'MAT4', 5126)); del skin['skeleton']
    j = dict(asset=dict(version='2.0', generator='assets_src/mascotte/squalo2/esporta.py'), scene=0, scenes=[dict(name='Scene', nodes=[0])], nodes=nodi, meshes=[dict(name='MostroSqualo_corpo', primitives=prim)], skins=[skin], materials=mm, textures=tex, images=im, samplers=[dict(magFilter=9729, minFilter=9987)])
    # --- le animazioni: {nome: (tempi, [Posa])}
    if anim: j['animations'] = [animazione(S, n, t, D) for n, (t, D) in anim.items()]
    j['accessors'] = S.acc; j['bufferViews'] = S.viste
    while len(S.b) % 4: S.b.append(0)
    j['buffers'] = [dict(byteLength=len(S.b))]; b = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode(); b += b' ' * (-len(b) % 4)
    with open(f, 'wb') as h: h.write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(b) + 8 + len(S.b)) + struct.pack('<I4s', len(b), b'JSON') + b + struct.pack('<I4s', len(S.b), b'BIN\0') + bytes(S.b))
    print('SCRITTO', f, round(__import__('os').path.getsize(f) / 1e6, 2), 'MB; vertici', conta, 'triangoli', len(F), 'ossa', n_o, 'superfici', mats); np.savez_compressed(B.LAVORO + '/mappa.npz', v=np.concatenate(mappa)); return z


def essenziali(t, x, tol):
    """gli indici delle chiavi che bastano: fra una e l'altra la linea retta non sbaglia più di tol"""
    k = [0]; n = len(x); i = 0
    while i < n - 1:
        j = i + 1; passo = 1
        def va(j): a = ((t[i + 1:j] - t[i]) / (t[j] - t[i]))[:, None]; return j - i < 2 or np.abs(x[i] * (1 - a) + x[j] * a - x[i + 1:j]).max() <= tol
        while j < n - 1 and va(min(j + passo, n - 1)): j = min(j + passo, n - 1); passo *= 2
        while passo >= 1:
            if j + passo < n and va(j + passo): j += passo
            else: passo //= 2
        k.append(j); i = j
    return np.array(k)


def animazione(S, nome, tempi, D, interp='LINEAR', tol=(4e-5, 1.5e-4, 1e-4)):
    """tempi (s) e matrici D (fotogrammi, ossa, 4, 4) -> canali glTF; le ossa che non si muovono non hanno canali, e di ogni canale restano solo le chiavi che
    servono (tol: metri, quaternione, scala)"""
    tempi = np.asarray(tempi, float); quando = {}; ch, sa = [], []; LO = np.array([PO.matrici(d)[1] for d in D]); n = LO.shape[1]
    def t_di(k):
        c = k.tobytes()
        if c not in quando: quando[c] = S.dati(tempi[k].astype(np.float32), 'SCALAR', 5126, limiti=True)
        return quando[c]
    for i in range(n):
        L = LO[:, i] if PO.PADRE[i] >= 0 else C4 @ LO[:, i]; s = np.cbrt(np.linalg.det(L[:, :3, :3])); q = np.array([B.quat(m[:3, :3] / k) for m, k in zip(L, s)])
        for k in range(1, len(q)):
            if q[k] @ q[k - 1] < 0: q[k] = -q[k]
        p = L[:, :3, 3]
        for via, x, tipo in (('translation', p, 'VEC3'), ('rotation', q, 'VEC4'), ('scale', np.repeat(s[:, None], 3, 1), 'VEC3')):
            r = np.array(nodo_a_riposo(i, via)); d = x - r if via != 'rotation' else np.minimum(np.abs(x - r).max(1), np.abs(x + r).max(1))[:, None]
            if np.abs(d).max() < 1e-6: continue
            k = essenziali(tempi, x, dict(translation=tol[0], rotation=tol[1], scale=tol[2])[via]); sa.append(dict(input=t_di(k), output=S.dati(x[k].astype(np.float32), tipo, 5126), interpolation=interp)); ch.append(dict(sampler=len(sa) - 1, target=dict(node=i + 1, path=via)))
    return dict(name=nome, channels=ch, samplers=sa)


def nodo_a_riposo(i, via):
    G = PO.RIPOSO; M = C4 @ G[i] if PO.PADRE[i] < 0 else B.inv(G[PO.PADRE[i]]) @ G[i]; t, q, s = locali(M); return {'translation': t, 'rotation': q, 'scale': np.ones(3)}[via]


def scrivi_labbra(z, f):
    """i bordi della bocca a riposo (spazio di Blender), per la bava: 'su' e 'giu' come nel file vecchio; in più, per ogni punto, le ossa che lo muovono
    ('su_ossa', 'giu_ossa': {osso: peso}), così il filo resta attaccato alla carne anche quando la mascella di sopra esce"""
    w = np.load(B.LAVORO + '/pesi.npz', allow_pickle=True); out = {}; k = 60
    for n, c in (('su', z['l_su']), ('giu', z['l_giu'])):
        P = z['P'][c]; W = np.zeros((len(c), len(PO.NOMI))); np.add.at(W, (np.repeat(np.arange(len(c)), 8), w['J'][c].ravel()), w['W'][c].ravel()); t = BO.lungo(P); u = np.linspace(0, 1, k); W = np.stack([np.interp(u, t, W[:, i]) for i in range(W.shape[1])], 1); out[n] = [[round(float(x), 4) for x in v] for v in BO.ricampiona(P, k)]; out[n + '_ossa'] = []
        for v in W: i = np.argsort(-v)[:4]; i = i[v[i] > .03]; out[n + '_ossa'].append({PO.NOMI[x]: round(float(v[x] / v[i].sum()), 3) for x in i})
    json.dump(out, open(f, 'w'), separators=(',', ':')); print('SCRITTO', f)


if __name__ == '__main__':
    z = scrivi(f'{B.MODELLI}/{NOME}.glb'); scrivi_labbra(z, f'{B.MODELLI}/{NOME}_labbra.json')
    if '--pose' in sys.argv:
        import pose as PS
        D = [PO.risolvi(PO.Posa())] + [PO.risolvi(f()) for _, f in PS.TUTTE]; scrivi(f'{B.LAVORO}/{NOME}_pose.glb', {'pose': (np.arange(len(D), dtype=float), D)})
