"""Controllo dei pezzi staccati dentro i modelli generati, per la CI: Python puro (numpy e scipy) sui .gltf/.glb,
senza Blender. Fa lo stesso lavoro di tools/blender/controllo_isole.py (che resta per gli elenchi completi e per
tools/ci/isole_nel_gioco.py) e cade se compare un pezzo staccato che non è ammesso.

Un pezzo (gruppo di isole che si toccano entro 2 mm) va bene se è il corpo dell'oggetto (il gruppo più grande),
se tocca il pavimento dell'oggetto (il piano più basso), l'acqua o un modello di Meshy, o se è nell'elenco degli
ammessi:
  tools/ci/isole_ammesse.txt          classi decise dal coordinatore (decalcomanie, giunti, mollette...), col motivo;
  tools/ci/isole_appoggiate.txt       pezzi staccati nel modello ma appoggiati nel gioco montato (il sostegno sta fuori
                                      dal modello), generati da tools/ci/isole_nel_gioco.py col vicino come motivo.
Le briciole (1-2 triangoli) non contano.

Uso: python3 tools/ci/controllo_isole.py [--elenco] [--json uscita.json] [file ...]
RISULTATO con 0 falliti se non ci sono casi aperti.
"""

import argparse
import glob
import json
import math
import os
import re
import struct
import sys

import numpy as np
from scipy.spatial import cKDTree

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.path.join(RADICE, "godot")
TOLLERANZA = 0.002
MINIMO = 0.004
## Sopra questo raggio (m) un triangolo è «grande» e si prova con la sua scatola invece che col baricentro.
GRANDE = 0.25
AMMESSE = os.path.join(RADICE, "tools", "ci", "isole_ammesse.txt")
APPOGGIATE = os.path.join(RADICE, "tools", "ci", "isole_appoggiate.txt")

# (gli stessi elenchi del controllo con Blender)
GRUPPI = {
    "sala": [("assets/ambiente/sala/sala_", (0, 0, 0))],
    "torre": [("assets/ambiente/torre/torre_", (0, 0, 0))],
    "inseguimento": [("assets/ambiente/inseguimento/", (0, 0, 0))],
    "tecnici": [("assets/ambienti_tecnici/camera_onde.gltf", (0, 0, 0)),
                ("assets/ambienti_tecnici/raccordo.gltf", (0, 0, 0)),
                ("assets/ambienti_tecnici/arredo_risalita/arredo_risalita.gltf", (0, 0, 0)),
                ("assets/ambienti_tecnici/sala_pompe.gltf", (37.3, 0, -2.2))],
}
AMBIENTI = [
    "assets/ambienti_tecnici/raccordo.gltf", "assets/ambienti_tecnici/camera_onde.gltf",
    "assets/ambienti_tecnici/sala_pompe.gltf", "assets/ambienti_tecnici/stanza_pozze/stanza_pozze.gltf",
    "assets/ambienti_tecnici/corridoio_fiume/corridoio_fiume.gltf",
    "assets/ambienti_tecnici/arredo_risalita/arredo_risalita.gltf",
    "assets/interni/cabine.gltf", "assets/ambienti_interni/corridoio.gltf", "assets/ambienti_interni/spogliatoi.gltf",
    "assets/ambienti_interni/stanzino.gltf",
]
ESCLUSI = re.compile(r"(/proposte|/scartati/|/\.godot/|/models/medusa/|/models/bambini/|/models/mascotte/(?!jilly)"
                     r"|/fiume_lento/|/tessera/|/enigma_giocattoli/|/geyser/|/proposte_angoli/|/proposte_tappa7/"
                     # (i modelli dello spot, monumento compreso: solo nel video registrato dello spot, assets/spot/spot.ogv, non
                     # sono nel gioco; decisione del coordinatore del 18 dicembre)
                     r"|/spot/|/sala_monumento\.glb$)")
COLLISIONE = re.compile(r"(-col|-colonly|-convcolonly|_col-|-convcol)", re.I)
ACQUA = re.compile(r"(^acqua_|_acqua$)", re.I)  # (anche i segnaposto dell'acqua della sala, sala_..._acqua)
MESHY = re.compile(r"^(Mesh_\d|geometry_\d)")


# --- lettura dei glTF ----------------------------------------------------------------------------------------

def leggi(p):
    if p.endswith(".glb"):
        d = open(p, "rb").read()
        n = struct.unpack("<I", d[12:16])[0]
        j = json.loads(d[20:20 + n])
        o = 20 + n
        binario = d[o + 8:o + 8 + struct.unpack("<I", d[o:o + 4])[0]] if len(d) > o + 8 else b""
        bufs = [binario]
    else:
        j = json.load(open(p, encoding="utf-8"))
        bufs = [open(os.path.join(os.path.dirname(p), b["uri"]), "rb").read() for b in j.get("buffers", [])]
    return j, bufs


TIPI = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N_COMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def accessore(j, bufs, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    t = np.dtype(TIPI[a["componentType"]])
    n = N_COMP[a["type"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = bv.get("byteStride", 0) or t.itemsize * n
    raw = np.frombuffer(bufs[bv["buffer"]], dtype=np.uint8, count=passo * (a["count"] - 1) + t.itemsize * n, offset=off)
    out = np.lib.stride_tricks.as_strided(raw, shape=(a["count"], t.itemsize * n), strides=(passo, 1)).copy()
    return out.view(t).reshape(a["count"], n).astype(np.float64 if t == np.float32 else np.int64)


def matrice(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
    m = np.eye(4)
    s = n.get("scale", [1, 1, 1])
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = r * np.array(s)
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def oggetti(p, spost=(0, 0, 0)):
    """Per ogni nodo radice: [(nome del nodo, vertici di mondo, triangoli, appoggio)] delle sue mesh."""
    j, bufs = leggi(p)
    nodi = j["nodes"]
    scena = j["scenes"][j.get("scene", 0)]["nodes"]
    out = []
    for r in scena:
        if COLLISIONE.search(nodi[r].get("name", "")):
            continue
        mesh = []
        pila = [(r, np.eye(4))]
        while pila:
            k, m0 = pila.pop()
            n = nodi[k]
            m = m0 @ matrice(n)
            nome = n.get("name", "")
            if "mesh" in n and "skin" not in n and not COLLISIONE.search(nome):
                me = j["meshes"][n["mesh"]]
                mats = [j["materials"][pr["material"]].get("name", "") for pr in me["primitives"] if "material" in pr]
                if not (mats and all(x.startswith("Material_0") for x in mats)):
                    vv, tt = [], []
                    base = 0
                    for pr in me["primitives"]:
                        if pr.get("mode", 4) != 4:
                            continue
                        v = accessore(j, bufs, pr["attributes"]["POSITION"])
                        t = accessore(j, bufs, pr["indices"]).reshape(-1, 3) if "indices" in pr else np.arange(len(v)).reshape(-1, 3)
                        vv.append(v)
                        tt.append(t + base)
                        base += len(v)
                    if vv:
                        v = np.vstack(vv)
                        v = (np.c_[v, np.ones(len(v))] @ m.T)[:, :3] + np.array(spost)
                        mesh.append((nome, v, np.vstack(tt), ("meshy" if MESHY.match(me.get("name", "")) else ("acqua" if ACQUA.search(nodi[r].get("name", "")) else ""))))
            for c in n.get("children", []):
                pila.append((c, m))
        out.append((nodi[r].get("name", ""), mesh))
    return out


# --- isole e distanze -----------------------------------------------------------------------------------------

class Isola:
    def __init__(self, v, t, nome, appoggio):
        self.v, self.t, self.nome, self.appoggio = v, t, nome, appoggio
        self.lo, self.hi = v.min(axis=0), v.max(axis=0)
        self.tri = v[t]
        self._kd = None

    @property
    def kd(self):
        # i triangoli piccoli (raggio sotto GRANDE) si cercano coi baricentri; quelli grandi (muri, pavimenti) sono pochi
        # e si provano tutti
        if self._kd is None:
            c = self.tri.mean(axis=1)
            r = np.sqrt(((self.tri - c[:, None, :]) ** 2).sum(-1)).max(axis=1) if len(c) else np.zeros(0)
            self.piccoli = np.flatnonzero(r < GRANDE)
            self.grandi = np.flatnonzero(r >= GRANDE)
            self._r = float(r[self.piccoli].max()) if len(self.piccoli) else 0.0
            self._kd = cKDTree(c[self.piccoli]) if len(self.piccoli) else None
        return self._kd

    def vicini(self, punti, raggio):
        """Coppie (indice del punto, indice del triangolo) da provare per i punti entro raggio."""
        self.kd
        ii, jj = [np.zeros(0, dtype=np.int64)], [np.zeros(0, dtype=np.int64)]
        if self._kd is not None:
            for k, l in enumerate(self._kd.query_ball_point(punti, self._r + raggio)):
                if l:
                    ii.append(np.full(len(l), k, dtype=np.int64))
                    jj.append(self.piccoli[np.array(l, dtype=np.int64)])
        if len(self.grandi):
            tlo = self.tri[self.grandi].min(axis=1) - raggio
            thi = self.tri[self.grandi].max(axis=1) + raggio
            for a in range(0, len(punti), 2048):
                p = punti[a:a + 2048]
                m = np.all((p[:, None, :] >= tlo[None]) & (p[:, None, :] <= thi[None]), axis=2)
                pi, ti = np.nonzero(m)
                ii.append(pi + a)
                jj.append(self.grandi[ti])
        return np.concatenate(ii), np.concatenate(jj)


def isole_mesh(nome, v, t, appoggio):
    """Le parti connesse della mesh, dopo aver unito i vertici doppi dell'esportazione (1e-5)."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    if not len(t):
        return []
    q = np.round(v / 1e-5).astype(np.int64)
    u, inv = np.unique(q, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    t2 = inv[t]
    n = len(u)
    a = np.concatenate([t2[:, 0], t2[:, 1]])
    b = np.concatenate([t2[:, 1], t2[:, 2]])
    _n, lab = connected_components(coo_matrix((np.ones(len(a)), (a, b)), shape=(n, n)), directed=False)
    vu = np.zeros((n, 3))
    vu[inv] = v
    gruppo = lab[t2[:, 0]]
    ordine = np.argsort(gruppo, kind="stable")
    g_ord = gruppo[ordine]
    tagli = np.flatnonzero(np.diff(g_ord)) + 1
    out = []
    for blocco in np.split(ordine, tagli):
        tt = t2[blocco]
        idx = np.unique(tt)
        out.append(Isola(vu[idx], np.searchsorted(idx, tt), nome, appoggio))
    return out


def punti_triangoli(p, tri):
    """Distanza di ogni punto p[i] dal triangolo tri[i] (vettoriale)."""
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    ab, ac, ap = b - a, c - a, p - a
    d1, d2 = (ab * ap).sum(1), (ac * ap).sum(1)
    bp = p - b
    d3, d4 = (ab * bp).sum(1), (ac * bp).sum(1)
    cp = p - c
    d5, d6 = (ab * cp).sum(1), (ac * cp).sum(1)
    va = d3 * d6 - d5 * d4
    vb = d5 * d2 - d1 * d6
    vc = d1 * d4 - d3 * d2
    den = va + vb + vc
    den = np.where(np.abs(den) < 1e-30, 1e-30, den)
    v_ = vb / den
    w_ = vc / den
    q = a + ab * v_[:, None] + ac * w_[:, None]
    # le regioni di Voronoi dei vertici e degli spigoli
    m = (d1 <= 0) & (d2 <= 0); q[m] = a[m]
    m = (d3 >= 0) & (d4 <= d3); q[m] = b[m]
    m = (d6 >= 0) & (d5 <= d6); q[m] = c[m]
    m = (vc <= 0) & (d1 >= 0) & (d3 <= 0)
    t_ = d1 / np.where(d1 - d3 == 0, 1e-30, d1 - d3); q[m] = (a + ab * t_[:, None])[m]
    m = (vb <= 0) & (d2 >= 0) & (d6 <= 0)
    t_ = d2 / np.where(d2 - d6 == 0, 1e-30, d2 - d6); q[m] = (a + ac * t_[:, None])[m]
    m = (va <= 0) & ((d4 - d3) >= 0) & ((d5 - d6) >= 0)
    t_ = (d4 - d3) / np.where((d4 - d3) + (d5 - d6) == 0, 1e-30, (d4 - d3) + (d5 - d6)); q[m] = (b + (c - b) * t_[:, None])[m]
    return np.sqrt(((p - q) ** 2).sum(1))


def _verso(a, b, limite):
    """La distanza più piccola dai vertici di a alla superficie di b (fino a limite)."""
    m = np.all((a.v >= b.lo - limite) & (a.v <= b.hi + limite), axis=1)
    pv = a.v[m]
    if not len(pv):
        return math.inf
    best = math.inf
    for k in range(0, len(pv), 4096):
        ii, jj = b.vicini(pv[k:k + 4096], limite)
        if len(ii):
            best = min(best, float(punti_triangoli(pv[k:k + 4096][ii], b.tri[jj]).min()))
    return best


def _si_tagliano(a, b):
    """Vero se uno spigolo di a passa attraverso un triangolo di b (Möller-Trumbore)."""
    e = np.concatenate([a.tri[:, [0, 1]], a.tri[:, [1, 2]], a.tri[:, [2, 0]]])
    lo = np.maximum(a.lo, b.lo)
    hi = np.minimum(a.hi, b.hi)
    if np.any(lo > hi):
        return False
    m = np.all((np.minimum(e[:, 0], e[:, 1]) <= hi) & (np.maximum(e[:, 0], e[:, 1]) >= lo), axis=1)
    e = e[m]
    if not len(e):
        return False
    mezzi = (e[:, 0] + e[:, 1]) / 2
    lung = np.sqrt(((e[:, 1] - e[:, 0]) ** 2).sum(1)) / 2
    trovato = False
    for k0 in range(0, len(e), 4096):
        ii, jj = b.vicini(mezzi[k0:k0 + 4096], float(lung[k0:k0 + 4096].max()))
        if len(ii) and _taglio(e[k0:k0 + 4096][ii], b.tri[jj]):
            trovato = True
            break
    return trovato


def _taglio(e_, t):
    o, d = e_[:, 0], e_[:, 1] - e_[:, 0]
    e1, e2 = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    h = np.cross(d, e2)
    aa = (e1 * h).sum(1)
    ok = np.abs(aa) > 1e-12
    f = np.where(ok, 1.0 / np.where(ok, aa, 1), 0)
    s = o - t[:, 0]
    u = f * (s * h).sum(1)
    qv = np.cross(s, e1)
    v = f * (d * qv).sum(1)
    tt = f * (e2 * qv).sum(1)
    return bool(np.any(ok & (u >= 0) & (u <= 1) & (v >= 0) & (u + v <= 1) & (tt >= 0) & (tt <= 1)))


def distanza(a, b, limite):
    if not all(a.lo[k] - limite <= b.hi[k] and b.lo[k] - limite <= a.hi[k] for k in range(3)):
        return math.inf
    d = min(_verso(a, b, limite), _verso(b, a, limite))
    if d > limite and (_si_tagliano(a, b) or _si_tagliano(b, a)):
        return 0.0
    return d


def staccati(isole, modello):
    if len(isole) < 2:
        return []
    n = len(isole)
    padre = list(range(n))

    def trova(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    lo = np.array([i.lo for i in isole])
    hi = np.array([i.hi for i in isole])
    for i in range(n - 1):
        # (le coppie con le scatole vicine entro la tolleranza)
        m = np.all((lo[i + 1:] - TOLLERANZA <= hi[i]) & (lo[i] - TOLLERANZA <= hi[i + 1:]), axis=1)
        for j in np.flatnonzero(m) + i + 1:
            if trova(i) == trova(j):
                continue
            if distanza(isole[i], isole[j], TOLLERANZA) <= TOLLERANZA:
                padre[trova(i)] = trova(j)
    gruppi = {}
    for i in range(n):
        gruppi.setdefault(trova(i), []).append(i)
    gruppi = list(gruppi.values())
    if len(gruppi) < 2:
        return []
    pavimento = lo[:, 1].min()

    def misura(g):
        l, h = lo[g].min(axis=0), hi[g].max(axis=0)
        return float(np.sqrt(((h - l) ** 2).sum())), l, h
    corpo = max(gruppi, key=lambda g: misura(g)[0])

    def retto(g):
        # un pezzo Meshy regge sempre; l'acqua regge solo chi galleggia: il fondo del resto del gruppo è al pelo
        # dell'acqua o sotto (non una cosa appesa che la sfiora da sopra a più di 2 mm, né il gruppo dell'acqua da sola)
        if any(isole[i].appoggio == "meshy" for i in g):
            return True
        acqua = [i for i in g if isole[i].appoggio == "acqua"]
        resto = [i for i in g if isole[i].appoggio != "acqua"]
        return bool(acqua) and (not resto or lo[resto][:, 1].min() <= hi[acqua][:, 1].max() + TOLLERANZA)
    casi = []
    for g in gruppi:
        if g is corpo or lo[g][:, 1].min() - pavimento <= TOLLERANZA or retto(g):
            continue
        d, l, h = misura(g)
        if d < MINIMO:
            continue
        ins = set(g)
        dist, vicino = math.inf, ""
        # (prima da vicino, poi più largo: cercare subito entro mezzo metro in una stanza piena di triangoli piccoli erano
        # miliardi di coppie, e il 24 dicembre gli interni nuovi finivano la memoria della macchina)
        for largo in (0.01, 0.05, 0.15, 0.5):
            for i in g:
                vic = np.flatnonzero(np.all((lo - largo <= hi[i]) & (lo[i] - largo <= hi), axis=1))
                for k in vic:
                    if k in ins:
                        continue
                    dd = distanza(isole[i], isole[k], min(largo, dist))
                    if dd < dist:
                        dist, vicino = dd, isole[k].nome
            if dist <= largo:
                break
        nome0 = isole[g[0]].nome
        casi.append({"modello": nome0.split("|")[0] if "|" in nome0 else modello,
                     "pezzo": sorted({isole[i].nome.split("|")[-1] for i in g})[:4],
                     "punto": [round(float(x), 3) for x in (l + h) / 2],
                     "misure_m": [round(float(x), 3) for x in h - l], "dimensione_m": round(d, 3),
                     "distacco_mm": round(dist * 1000, 1) if dist < 0.5 else None, "vicino": vicino,
                     "triangoli": int(sum(len(isole[i].t) for i in g))})
    return casi


# --- unità, ammessi -------------------------------------------------------------------------------------------

def modelli():
    out = []
    for p in sorted(glob.glob(os.path.join(GODOT, "assets", "**", "*.gl*"), recursive=True)):
        if not p.endswith((".glb", ".gltf")):
            continue
        rel = os.path.relpath(p, GODOT)
        if ESCLUSI.search("/" + rel):
            continue
        try:
            j, _b = leggi(p) if p.endswith(".gltf") else (json.loads(open(p, "rb").read()[20:20 + struct.unpack("<I", open(p, "rb").read()[12:16])[0]]), None)
        except Exception:
            continue
        mats = [m.get("name", "") for m in j.get("materials", [])]
        if "Blender" not in j.get("asset", {}).get("generator", "") or (mats and all(m.startswith("Material_0") for m in mats)):
            continue
        out.append(rel)
    return out


def unita(files):
    out, presi = [], set()
    for nome, voci in GRUPPI.items():
        g = [(f, sp) for pref, sp in voci for f in files if f.startswith(pref)]
        if g:
            out.append((nome, g, True))
            presi.update(f for f, _ in g)
    for f in files:
        if f not in presi:
            out.append((f, [(f, (0, 0, 0))], f in AMBIENTI))
    return out


def controlla(nome, fs, ambiente):
    casi = []
    if ambiente:
        isole = []
        for f, sp in fs:
            for r, mesh in oggetti(os.path.join(GODOT, f), sp):
                for (mn, v, t, app) in mesh:
                    isole += isole_mesh("%s|%s/%s" % (f, r, mn), v, t, app)
        casi += staccati(isole, nome)
    else:
        f = fs[0][0]
        for r, mesh in oggetti(os.path.join(GODOT, f)):
            isole = []
            for (mn, v, t, app) in mesh:
                isole += isole_mesh("%s/%s" % (r, mn), v, t, app)
            casi += staccati(isole, f)
    return casi


def leggi_righe(p, campi):
    out = []
    if not os.path.exists(p):
        return out
    for r in open(p, encoding="utf-8"):
        r = r.strip()
        if r and not r.startswith("#"):
            x = [s.strip() for s in r.split("|")]
            if len(x) >= campi:
                out.append(x)
    return out


def ammesso(c, ammesse, appoggiate):
    for a in ammesse:
        m, o, mm, perche = a[0], a[1], float(a[2]), a[-1]
        vicini = tuple(x.strip() for x in a[3].split(",")) if len(a) >= 5 else ()
        v = c["vicino"].split("|")[-1]
        if c["modello"].startswith(m) and c["pezzo"][0].startswith(o) and c["distacco_mm"] is not None and c["distacco_mm"] <= mm \
                and (not vicini or v.startswith(vicini)):
            return perche
    for m, o, punto, perche in ((a[0], a[1], a[2], a[3]) for a in appoggiate):
        p = [float(x) for x in punto.split()]
        if c["modello"] == m and c["pezzo"][0].split("/")[0] == o and max(abs(a - b) for a, b in zip(p, c["punto"])) <= 0.03:
            return perche
    return ""


def scatola(c, d):
    """Vertici e triangoli di una scatola di centro c e misure d (per la prova)."""
    c, d = np.array(c, float), np.array(d, float) / 2
    v = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * d + c
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return v, np.array([t for q in f for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))])


def prova():
    """Il controllo deve vedere un pezzo staccato: un muro col pavimento, una staffa a filo (va bene), un lucchetto a
    5 mm (staccato), un tubo che passa nel muro (compenetra: va bene) e un cartello a 1,5 mm (tocca)."""
    pezzi = [("muro", (0, 1.5, 0), (4, 3, 0.2)), ("staffa", (1, 1.5, 0.15), (0.1, 0.1, 0.1)),
             ("lucchetto", (-1, 1.5, 0.155), (0.1, 0.1, 0.1)), ("tubo", (0, 2.5, 0), (0.05, 0.05, 1.0)),
             ("cartello", (0, 1.0, 0.1015), (0.4, 0.3, 0.001))]
    isole = []
    for nome, c, d in pezzi:
        v, t = scatola(c, d)
        isole += isole_mesh("prova|" + nome, v, t, False)
    casi = staccati(isole, "prova")
    trovati = sorted(c["pezzo"][0] for c in casi)
    ok = trovati == ["lucchetto"] and abs(casi[0]["distacco_mm"] - 5.0) < 0.2
    print("prova: staccati %s (atteso solo il lucchetto a 5 mm: %s)" % (trovati, casi[0]["distacco_mm"] if casi else "-"))
    print("RISULTATO: %d controlli ok, %d falliti" % (1 if ok else 0, 0 if ok else 1))
    sys.exit(0 if ok else 1)


IMPRONTE = os.path.join(RADICE, "tools", "ci", "isole_impronte.json")


def impronta(nome, fs):
    """L'impronta di un'unità: i byte dei suoi file (anche i .bin dei .gltf), gli spostamenti e il codice di questo
    controllo. Se non cambia, i suoi pezzi staccati sono quelli della tabella (isole_impronte.json)."""
    import hashlib
    h = hashlib.sha256(open(os.path.abspath(__file__), "rb").read())
    for f, sp in fs:
        p = os.path.join(GODOT, f)
        h.update(f.encode() + repr(sp).encode())
        h.update(open(p, "rb").read())
        if p.endswith(".gltf"):
            for b in json.load(open(p, encoding="utf-8")).get("buffers", []):
                h.update(open(os.path.join(os.path.dirname(p), b["uri"]), "rb").read())
    return h.hexdigest()


def _controlla_unita(u):
    nome, fs, amb = u
    return nome, controlla(nome, fs, amb)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--prova", action="store_true", help="prova che il controllo vede un pezzo staccato")
    a.add_argument("file", nargs="*")
    a.add_argument("--json", default="")
    a.add_argument("--elenco", action="store_true")
    a.add_argument("--processi", type=int, default=0, help="quanti processi (0: uno per processore)")
    a.add_argument("--da_capo", action="store_true", help="non usa la tabella delle impronte")
    a.add_argument("--aggiorna_impronte", action="store_true", help="riscrive tools/ci/isole_impronte.json")
    args = a.parse_args()
    if args.prova:
        prova()
    files = [os.path.relpath(os.path.abspath(f), GODOT) for f in args.file] or modelli()
    if args.elenco:
        print("\n".join(files))
        return
    ammesse = leggi_righe(AMMESSE, 4)
    appoggiate = leggi_righe(APPOGGIATE, 4)
    # le unità con l'impronta nella tabella non si rifanno; le altre in parallelo (una per processore)
    tabella = json.load(open(IMPRONTE, encoding="utf-8")) if os.path.exists(IMPRONTE) and not args.da_capo else {}
    un = unita(files)
    impronte = {nome: impronta(nome, fs) for nome, fs, _a in un}
    da_fare = [u for u in un if tabella.get(u[0], {}).get("impronta") != impronte[u[0]]]
    risultati = {u[0]: tabella[u[0]]["casi"] for u in un if u not in da_fare}
    print("unità: %d, dalla tabella delle impronte %d, da controllare %d" % (len(un), len(un) - len(da_fare), len(da_fare)), flush=True)
    if da_fare:
        import multiprocessing as mp
        from concurrent.futures import ProcessPoolExecutor, as_completed
        # (le più grandi prima: la sala da sola dura quanto le altre insieme)
        da_fare.sort(key=lambda u: -sum(os.path.getsize(os.path.join(GODOT, f)) for f, _ in u[1]))
        # (non mp.Pool: se il sistema uccide un processo per la memoria, quello resta in attesa per sempre; questo dà errore)
        with ProcessPoolExecutor(args.processi or os.cpu_count(), mp_context=mp.get_context("fork")) as pool:
            for f in as_completed([pool.submit(_controlla_unita, u) for u in da_fare]):
                nome, c = f.result()
                print("%s: %d pezzi staccati" % (nome, len(c)), flush=True)
                risultati[nome] = c
    tutti = []
    for nome, _fs, _a in un:
        tutti += [dict(c) for c in risultati[nome]]
    if args.aggiorna_impronte:
        json.dump({nome: {"impronta": impronte[nome], "casi": risultati[nome]} for nome, _f, _a in un},
                  open(IMPRONTE, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
        print("tabella delle impronte aggiornata: %s" % os.path.relpath(IMPRONTE, RADICE))
    briciole = [c for c in tutti if c["triangoli"] <= 2]
    tutti = [c for c in tutti if c["triangoli"] > 2]
    for c in tutti:
        c["ammesso"] = ammesso(c, ammesse, appoggiate)
    aperti = [c for c in tutti if not c["ammesso"]]
    print("")
    for c in sorted(aperti, key=lambda c: -c["dimensione_m"]):
        print("  APERTO  %s  %s  pezzo %.3f m %s  distacco %s mm  dal vicino %s  (%d triangoli)  punto %s" % (
            c["modello"], c["pezzo"][0], c["dimensione_m"], c["misure_m"],
            c["distacco_mm"] if c["distacco_mm"] is not None else ">500", c["vicino"].split("|")[-1], c["triangoli"], c["punto"]))
    if args.json:
        json.dump({"casi": tutti, "briciole": briciole}, open(args.json, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("\nisole: %d pezzi staccati, %d ammessi (classi e appoggiati nel gioco), %d briciole" % (len(tutti), len(tutti) - len(aperti), len(briciole)))
    ok = 0 if aperti else 1
    print("RISULTATO: %d controlli ok, %d falliti" % (ok, 1 - ok))
    sys.exit(1 if aperti else 0)


if __name__ == "__main__":
    main()
