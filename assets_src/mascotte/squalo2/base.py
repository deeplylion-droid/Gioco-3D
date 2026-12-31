"""Cose comuni: leggere il GLB del modello, saldare i vertici doppi, normali, matrici, scrivere il GLB finale. Solo numpy e scipy."""
import io, json, os, struct
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

QUI = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.abspath(os.path.join(QUI, '..', '..', '..'))
SORGENTE = os.path.join(QUI, '..', 'gioco', 'mostro_squalo_A.glb')
MODELLI = os.path.join(REPO, 'godot', 'assets', 'models', 'mascotte')
LAVORO = os.environ.get('SQUALO2_LAVORO', '/tmp/squalo2')           # roba intermedia (pesi, mesh), fuori dal repository
os.makedirs(LAVORO, exist_ok=True)

TIPI = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Glb:
    """un GLB aperto: json, dati, accessori, immagini"""
    def __init__(s, f):
        b = open(f, 'rb').read(); l = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20 + l]); s.bin = b[28 + l:]

    def acc(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); n = QUANTI[a['type']]; dt = np.dtype(TIPI[a['componentType']])
        st = v.get('byteStride') or n * dt.itemsize; r = np.frombuffer(s.bin, np.uint8, (a['count'] - 1) * st + n * dt.itemsize, o)
        x = np.lib.stride_tricks.as_strided(r, (a['count'], n * dt.itemsize), (st, 1)).copy().view(dt).reshape(a['count'], n)
        return x.astype(np.float32) / np.iinfo(dt).max if a.get('normalized') else x

    def immagine(s, i):
        """(byte, mime) dell'immagine i"""
        im = s.j['images'][i]; v = s.j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0); return s.bin[o:o + v['byteLength']], im['mimeType']


def in_blender(P): return np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1)       # glTF (y in su) -> Blender (z in su)


def in_gltf(P): return np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1)


def _gruppi(P, r):
    q = cKDTree(P).query_pairs(r, output_type='ndarray'); n = len(P); return connected_components(coo_matrix((np.ones(len(q)), (q[:, 0], q[:, 1])), shape=(n, n)), directed=False)[1]


def buone(F): return (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])


def lati(F):
    """(lati senza verso, quante facce li usano)"""
    e = np.sort(np.r_[F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]], 1); return np.unique(e, axis=0, return_counts=True)


def salda(P, F, r=8e-4, r_bordo=4e-3):
    """Unisce i vertici doppi del glTF (cuciture delle UV; arrivano a 0,5 mm), poi i vertici dei bordi rimasti aperti (1-4 mm), che
    sotto la deformazione si aprirebbero in crepe. Restituisce (indice saldato di ogni vertice, posizioni, facce saldate, facce buone)."""
    l = _gruppi(P, r); k = l.max() + 1; Q = np.stack([np.bincount(l, P[:, i], k) for i in range(3)], 1) / np.bincount(l, minlength=k)[:, None]
    e, n = lati(l[F][buone(l[F])]); v = np.unique(e[n == 1])
    if len(v):
        m = _gruppi(Q[v], r_bordo); mappa = np.arange(k); primo = {}
        for i, g in zip(v, m): mappa[i] = primo.setdefault(g, i)
        l = np.unique(mappa[l], return_inverse=True)[1]; k = l.max() + 1; Q = np.stack([np.bincount(l, P[:, i], k) for i in range(3)], 1) / np.bincount(l, minlength=k)[:, None]
    return l, Q, l[F], buone(l[F])


def normali(P, F):
    """normali dei vertici, pesate con l'angolo; i triangoli sottili come un filo (le fessure chiuse) non contano: la loro normale è a caso"""
    N = np.zeros_like(P); a = P[F]; n = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]); d = np.linalg.norm(n, axis=1); lungo = np.sqrt(((a - np.roll(a, 1, 1)) ** 2).sum(2).max(1)); alto = d / np.maximum(lungo, 1e-12); conta = liscio(alto, 2e-4, 9e-4) + 1e-6; n /= np.maximum(d, 1e-20)[:, None]
    for k in range(3):
        u = a[:, (k + 1) % 3] - a[:, k]; v = a[:, (k + 2) % 3] - a[:, k]; c = (u * v).sum(1) / np.maximum(np.linalg.norm(u, axis=1) * np.linalg.norm(v, axis=1), 1e-20)
        w = np.arccos(np.clip(c, -1, 1)) * conta
        for j in range(3): N[:, j] += np.bincount(F[:, k], n[:, j] * w, len(P))
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)


def vicini(F, n):
    """matrice di media con i vicini (ogni riga somma a 1) e matrice di adiacenza"""
    e, _ = lati(F); A = coo_matrix((np.ones(2 * len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr(); A.data[:] = 1
    g = np.asarray(A.sum(1)).ravel(); return diags(1 / np.maximum(g, 1)) @ A, A


def fonde(F, P, quanto):
    """Prepara una sfumatura vera sulla pelle (diffusione): [quanto] è il raggio in metri, per vertice o uno solo. Non dipende da come è fatta la
    rete dei triangoli. Restituisce una funzione che sfuma una matrice (vertici, k)."""
    from scipy.sparse.linalg import splu
    n = len(P); q = np.broadcast_to(np.asarray(quanto, float), (n,)); a = P[F]; ar = np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=1) / 2; M = np.zeros(n); I, J, C = [], [], []
    for k in range(3):
        i, j, o = F[:, (k + 1) % 3], F[:, (k + 2) % 3], F[:, k]; u, v = P[i] - P[o], P[j] - P[o]; c = np.clip((u * v).sum(1) / np.maximum(np.linalg.norm(np.cross(u, v), axis=1), 1e-12), .02, 6.) / 2; t = (q[i] ** 2 + q[j] ** 2) / 4; I += [i, j]; J += [j, i]; C += [c * t, c * t]; M += np.bincount(F[:, k], ar / 3, n)
    A = coo_matrix((np.concatenate(C), (np.concatenate(I), np.concatenate(J))), shape=(n, n)).tocsr(); M = np.maximum(M, 1e-9); lu = splu((diags(np.asarray(A.sum(1)).ravel() + M) - A).tocsc()); return lambda W: lu.solve(M[:, None] * W)


def liscio(x, a, b):
    """0 sotto a, 1 sopra b, dolce in mezzo"""
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def dist_segmento(P, a, b):
    """(distanza dal segmento, posizione 0-1 lungo il segmento)"""
    a, b = np.asarray(a, float), np.asarray(b, float); ab = b - a; t = np.clip((P - a) @ ab / max(ab @ ab, 1e-12), 0, 1); return np.linalg.norm(P - a - t[:, None] * ab, axis=1), t


def rot(asse, gradi):
    """matrice di rotazione attorno a un asse (gradi)"""
    a = np.asarray(asse, float); a = a / np.linalg.norm(a); t = np.radians(gradi); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K


def quat(R):
    """matrice -> quaternione (x, y, z, w)"""
    m = np.asarray(R, float); t = np.trace(m)
    if t > 0: s = np.sqrt(t + 1) * 2; q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, .25 * s]
    else:
        i = int(np.argmax(np.diag(m))); j, k = (i + 1) % 3, (i + 2) % 3; s = np.sqrt(max(1 + m[i, i] - m[j, j] - m[k, k], 1e-12)) * 2; q = [0, 0, 0, (m[k, j] - m[j, k]) / s]; q[i] = .25 * s; q[j] = (m[j, i] + m[i, j]) / s; q[k] = (m[k, i] + m[i, k]) / s
    q = np.array(q); return q / np.linalg.norm(q)


def da_quat(q):
    x, y, z, w = np.asarray(q, float) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def frazione(R, f):
    """la frazione f (0-1) di una rotazione, per la strada più corta"""
    q = quat(R); q = -q if q[3] < 0 else q; a = 2 * np.arccos(np.clip(q[3], -1, 1)); s = np.linalg.norm(q[:3]); return np.eye(3) if s < 1e-9 else rot(q[:3] / s, np.degrees(a * f))


def allinea(a, b):
    """la rotazione più piccola che porta la direzione a su b"""
    a = np.asarray(a, float) / np.linalg.norm(a); b = np.asarray(b, float) / np.linalg.norm(b); v = np.cross(a, b); c = float(a @ b); s = np.linalg.norm(v)
    if s < 1e-9: return np.eye(3) if c > 0 else rot(np.cross(a, [1, 0, 0]) if abs(a[0]) < .9 else np.cross(a, [0, 1, 0]), 180)
    return rot(v / s, np.degrees(np.arctan2(s, c)))


def giro_torce(R, asse):
    """divide R in (oscillazione, torsione attorno ad asse): R = osc @ tor"""
    q = quat(R); a = np.asarray(asse, float); p = a * (q[:3] @ a); t = np.r_[p, q[3]]; n = np.linalg.norm(t); T = np.eye(3) if n < 1e-9 else da_quat(t / n); return R @ T.T, T


def trs(R, t):
    M = np.eye(4); M[:3, :3] = R; M[:3, 3] = t; return M


def inv(M):
    """inversa di una matrice affine (anche con la scala)"""
    A = np.linalg.inv(M[:3, :3]); o = np.eye(4); o[:3, :3] = A; o[:3, 3] = -A @ M[:3, 3]; return o


def deforma(P, W, J, M):
    """la pelle: posizioni P, pesi W (n,k), ossa J (n,k), matrici M (ossa, 4, 4) = posa @ inversa del riposo"""
    out = np.zeros_like(P); H = np.c_[P, np.ones(len(P))]
    for k in range(W.shape[1]):
        w = W[:, k]; s = w > 0
        if s.any(): out[s] += w[s, None] * np.einsum('nij,nj->ni', M[J[s, k], :3], H[s])
    return out
