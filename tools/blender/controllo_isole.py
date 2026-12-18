"""Controllo dei pezzi staccati dentro i modelli generati dai nostri script (richiesta del coordinatore del 18 dicembre,
revisione dei difetti: il lucchetto sospeso della grata era sfuggito al controllo di posizionamento perché i dettagli
erano fusi in una mesh sola).

Per ogni modello (glTF/GLB uscito da Blender coi nostri script) separa le isole della mesh (parti connesse, dopo aver
unito i vertici doppi dell'esportazione) e misura le distanze fra le isole. Due isole si toccano se si compenetrano o se
stanno entro TOLLERANZA (2 mm). Un gruppo di isole che si toccano è appoggiato se:
  - è il gruppo più grande dell'oggetto (il corpo, che il controllo di posizionamento già guarda nel gioco), oppure
  - tocca il piano più basso dell'oggetto (il pavimento su cui poggia tutto l'oggetto).
Ogni altro gruppo si segnala: nome del modello e dell'oggetto, punto (coordinate del modello, come in Godot: y in su),
distacco dal resto, dimensione del pezzo, numero di triangoli.

Due livelli:
  - "oggetto": le isole dentro ogni oggetto (nodo radice del modello), per i kit e gli arredi;
  - "ambiente": per gli ambienti interi (AMBIENTI e GRUPPI, con pavimento e muri dentro) tutte le isole di tutti gli
    oggetti insieme: un dettaglio fuso in un oggetto può poggiare sul muro di un altro.

Si saltano: le superfici dell'acqua (acqua_*), gli oggetti di Meshy (solo il materiale "Material_0" di Meshy, o la mesh
Mesh_0 dei modelli di Meshy messi dagli script), le forme di collisione (-col, -colonly,
-convcolonly), le mesh con lo scheletro e i file in proposte/, scartati/, i personaggi e i mostri.

Uso (sotto il lock):
  flock /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/controllo_isole.py \
      [--json uscita.json] [file ...]
Senza file prende tutti i modelli dell'elenco di modelli(). Stampa l'elenco dei casi dal più visibile.
"""

import argparse
import glob
import json
import math
import os
import re
import struct
import sys

import bpy  # (prima di bmesh: il modulo bpy lo carica)
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.path.join(RADICE, "godot")
TOLLERANZA = 0.002
## Sotto questa dimensione (diagonale, m) un pezzo non si segnala: briciole dell'esportazione.
MINIMO = 0.004

## I modelli che sono un ambiente intero (con pavimento e muri dentro): tutte le isole di tutti gli oggetti insieme
## (i dettagli fusi in un oggetto solo, come RACCORDO_dettagli, poggiano sui muri di un altro oggetto). I gruppi di file
## sono un ambiente solo, esportato a pezzi nelle stesse coordinate.
## Ogni file col suo spostamento nella scena del gioco (x, y, z di Godot), come in scenes/tecnici/tecnici.tscn.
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
    "assets/ambienti_tecnici/raccordo.gltf",
    "assets/ambienti_tecnici/camera_onde.gltf",
    "assets/ambienti_tecnici/sala_pompe.gltf",
    "assets/ambienti_tecnici/stanza_pozze/stanza_pozze.gltf",
    "assets/ambienti_tecnici/corridoio_fiume/corridoio_fiume.gltf",
    "assets/ambienti_tecnici/arredo_risalita/arredo_risalita.gltf",
    "assets/ambienti_interni/corridoio.gltf",
    "assets/ambienti_interni/spogliatoi.gltf",
    "assets/ambienti_interni/stanzino.gltf",
]

ESCLUSI = re.compile(r"(/proposte|/scartati/|/\.godot/|/models/medusa/|/models/bambini/|/models/mascotte/(?!jilly)"
                     r"|/fiume_lento/|/tessera/|/enigma_giocattoli/|/geyser/|/proposte_angoli/|/proposte_tappa7/"
                     # (i modelli dello spot, monumento compreso: solo nel video registrato dello spot, assets/spot/spot.ogv, non
                     # sono nel gioco; decisione del coordinatore del 18 dicembre)
                     r"|/spot/|/sala_monumento\.glb$)")
COLLISIONE = re.compile(r"(-col|-colonly|-convcolonly|_col-|-convcol)", re.I)
## Le superfici dell'acqua (acqua_*): stanno sospese apposta, al livello dell'acqua; non si segnalano, ma valgono come
## appoggio (i gonfiabili che galleggiano).
ACQUA = re.compile(r"(^acqua_|_acqua$)", re.I)  # (anche i segnaposto dell'acqua della sala, sala_..._acqua)


def _json_gltf(p):
    if p.endswith(".glb"):
        with open(p, "rb") as f:
            f.read(12)
            n, _t = struct.unpack("<II", f.read(8))
            return json.loads(f.read(n))
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def _solo_meshy(j):
    mats = [m.get("name", "") for m in j.get("materials", [])]
    return bool(mats) and all(m.startswith("Material_0") for m in mats)


def modelli():
    """Tutti i glTF/GLB del gioco usciti da Blender, tranne Meshy, personaggi, proposte e scartati."""
    out = []
    for p in sorted(glob.glob(os.path.join(GODOT, "assets", "**", "*.gl*"), recursive=True)):
        if not p.endswith((".glb", ".gltf")):
            continue
        rel = os.path.relpath(p, GODOT)
        if ESCLUSI.search("/" + rel):
            continue
        try:
            j = _json_gltf(p)
        except Exception:
            continue
        if "Blender" not in j.get("asset", {}).get("generator", "") or _solo_meshy(j):
            continue
        out.append(rel)
    return out


_USI = None


def usi(rel):
    """Dove il modello è usato nel gioco: le scene e gli script che lo nominano."""
    global _USI
    if _USI is None:
        _USI = {}
        for p in glob.glob(os.path.join(GODOT, "**", "*.tscn"), recursive=True) + \
                glob.glob(os.path.join(GODOT, "**", "*.gd"), recursive=True):
            if "/.godot/" in p or "/tests/" in p or "/proposte/" in p:
                continue
            try:
                _USI[os.path.relpath(p, GODOT)] = open(p, encoding="utf-8", errors="ignore").read()
            except OSError:
                pass
    nome = os.path.basename(rel)
    return sorted(k for k, t in _USI.items() if nome in t)[:4]


def _importa(ps, spostamenti=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    radici = []
    for k, p in enumerate(ps):
        prima = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=p)
        nuove = [o for o in bpy.context.scene.objects if o.parent is None and o not in prima]
        if spostamenti and any(spostamenti[k]):
            x, y, z = spostamenti[k]
            for o in nuove:
                o.location += Vector((x, -z, y))
        bpy.context.view_layer.update()
        rel = os.path.relpath(p, GODOT)
        SPOSTAMENTO[rel] = list(spostamenti[k]) if spostamenti else [0, 0, 0]
        radici += [(o, rel) for o in nuove]
    return radici


## Lo spostamento di ogni file nel suo gruppo (x, y, z di Godot): i punti delle isole si salvano nelle coordinate del file.
SPOSTAMENTO = {}


def _gltf(v):
    """Da Blender (z in su) a glTF/Godot (y in su)."""
    return (round(v.x, 3), round(v.z, 3), round(-v.y, 3))


class Isola:
    __slots__ = ("verts", "tris", "bvh", "lo", "hi", "nome", "appoggio")

    def __init__(self, verts, tris, nome):
        self.verts = verts
        self.tris = tris
        self.nome = nome
        self.appoggio = "acqua" if ACQUA.search(nome.split("|")[-1]) else ""
        self.bvh = BVHTree.FromPolygons(verts, tris, epsilon=0.0)
        xs = [v.x for v in verts]
        ys = [v.y for v in verts]
        zs = [v.z for v in verts]
        self.lo = Vector((min(xs), min(ys), min(zs)))
        self.hi = Vector((max(xs), max(ys), max(zs)))

    @property
    def diag(self):
        return (self.hi - self.lo).length

    @property
    def centro(self):
        return (self.hi + self.lo) / 2


def _vicine(a, b, d):
    return all(a.lo[k] - d <= b.hi[k] and b.lo[k] - d <= a.hi[k] for k in range(3))


def _distanza(a, b, limite):
    """Distanza fra due isole (0 se si compenetrano), vertici contro superficie nei due sensi; si ferma appena sotto
    [param limite]."""
    if a.bvh.overlap(b.bvh):
        return 0.0
    best = math.inf
    for x, y in ((a, b), (b, a)):
        lo = y.lo - Vector((best if best < 1 else 1,) * 3)
        hi = y.hi + Vector((best if best < 1 else 1,) * 3)
        for v in x.verts:
            if not (lo.x <= v.x <= hi.x and lo.y <= v.y <= hi.y and lo.z <= v.z <= hi.z):
                continue
            r = y.bvh.find_nearest(v, best if best < math.inf else 1e9)
            if r[0] is not None and r[3] < best:
                best = r[3]
                if best <= limite:
                    return best
    return best


def _isole_oggetto(oggetti, nome):
    """Le isole di un insieme di oggetti mesh (coordinate del modello), dopo aver unito i vertici doppi."""
    isole = []
    for o in oggetti:
        if o.type != "MESH" or COLLISIONE.search(o.name) or o.find_armature() is not None:
            continue
        mats = [s.material.name for s in o.material_slots if s.material]
        if mats and all(m.startswith("Material_0") for m in mats):
            continue
        # i modelli di Meshy messi dagli script (ambienti1_hq.py: scaffali, gonfiabili, lampade...): la mesh di Meshy
        # si chiama Mesh_0 (o Mesh_0.003 se copiata): non si segnalano, ma valgono come appoggio (come l'acqua)
        meshy = bool(re.match(r"^(Mesh_\d|geometry_\d)", o.data.name))
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.transform(o.matrix_world)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.verts.ensure_lookup_table()
        bm.faces.ensure_lookup_table()
        visti = set()
        for f0 in bm.faces:
            if f0.index in visti:
                continue
            pila = [f0]
            visti.add(f0.index)
            facce = []
            while pila:
                f = pila.pop()
                facce.append(f)
                for v in f.verts:
                    for g in v.link_faces:
                        if g.index not in visti:
                            visti.add(g.index)
                            pila.append(g)
            idx = {}
            verts = []
            tris = []
            for f in facce:
                t = []
                for v in f.verts:
                    if v.index not in idx:
                        idx[v.index] = len(verts)
                        verts.append(v.co.copy())
                    t.append(idx[v.index])
                tris.append(t)
            isole.append(Isola(verts, tris, "%s/%s" % (nome, o.name)))
            if meshy:
                isole[-1].appoggio = "meshy"
        bm.free()
    return isole


def _gruppi(isole):
    """I gruppi di isole che si toccano (entro TOLLERANZA)."""
    n = len(isole)
    padre = list(range(n))

    def trova(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    for i in range(n):
        for j in range(i + 1, n):
            if trova(i) == trova(j) or not _vicine(isole[i], isole[j], TOLLERANZA):
                continue
            if _distanza(isole[i], isole[j], TOLLERANZA) <= TOLLERANZA:
                padre[trova(i)] = trova(j)
    g = {}
    for i in range(n):
        g.setdefault(trova(i), []).append(i)
    return list(g.values())


def _staccati(isole, livello, modello):
    """I gruppi non appoggiati, coi dati per l'elenco."""
    if len(isole) < 2:
        return []
    print("    %s: %d isole" % (modello, len(isole)), flush=True)
    gruppi = _gruppi(isole)
    if len(gruppi) < 2:
        return []
    pavimento = min(i.lo.z for i in isole)

    def diag(g):
        lo = Vector((min(isole[i].lo[k] for i in g) for k in range(3)))
        hi = Vector((max(isole[i].hi[k] for i in g) for k in range(3)))
        return (hi - lo).length, lo, hi

    corpo = max(gruppi, key=lambda g: diag(g)[0])
    casi = []
    for g in gruppi:
        if g is corpo:
            continue
        acqua = [i for i in g if isole[i].appoggio == "acqua"]
        resto = [i for i in g if isole[i].appoggio != "acqua"]
        # (l'acqua regge solo chi galleggia: il fondo del resto è al pelo dell'acqua o sotto; come nella versione della CI)
        galleggia = bool(acqua) and (not resto or min(isole[i].lo.z for i in resto) <= max(isole[i].hi.z for i in acqua) + TOLLERANZA)
        if min(isole[i].lo.z for i in g) - pavimento <= TOLLERANZA or any(isole[i].appoggio == "meshy" for i in g) or galleggia:
            continue
        d, lo, hi = diag(g)
        if d < MINIMO:
            continue
        # il distacco: la distanza più piccola dal resto
        resto = [k for k in range(len(isole)) if k not in g]
        dist = math.inf
        vicino = ""
        for i in g:
            for k in resto:
                if not _vicine(isole[i], isole[k], min(dist, 0.5)):
                    continue
                dd = _distanza(isole[i], isole[k], TOLLERANZA)
                if dd < dist:
                    dist = dd
                    vicino = isole[k].nome
        # il file dell'isola (nei gruppi di file: "file|oggetto/mesh")
        nome0 = isole[g[0]].nome
        casi.append({
            "modello": nome0.split("|")[0] if "|" in nome0 else modello,
            "livello": livello,
            "pezzo": sorted({isole[i].nome.split("|")[-1] for i in g})[:4],
            "punto": _gltf((lo + hi) / 2),
            "misure_m": [round(hi.x - lo.x, 3), round(hi.z - lo.z, 3), round(hi.y - lo.y, 3)],
            "dimensione_m": round(d, 3),
            "distacco_mm": round(dist * 1000, 1) if dist < math.inf else None,
            "vicino": vicino,
            "triangoli": sum(len(isole[i].tris) for i in g),
        })
        # i vertici e i triangoli del pezzo, nelle coordinate del suo file (per guardarlo nella zona del gioco:
        # tests/strumenti/geometria_zona.gd e tools/ci/isole_nel_gioco.py)
        sp = SPOSTAMENTO.get(casi[-1]["modello"], [0, 0, 0])
        vv = []
        tt = []
        for i in g:
            b = len(vv)
            vv += [[round(v.x - sp[0], 5), round(v.z - sp[1], 5), round(-v.y - sp[2], 5)] for v in isole[i].verts]
            tt += [[b + t for t in tri] for tri in isole[i].tris]
        casi[-1]["vertici"] = vv
        casi[-1]["triangoli_idx"] = tt
    return casi


def unita(files):
    """Le unità da controllare: (nome, [file], ambiente)."""
    out = []
    presi = set()
    for nome, voci in GRUPPI.items():
        g = [(f, sp) for pref, sp in voci for f in files if f.startswith(pref)]
        if g:
            out.append((nome, [f for f, _sp in g], True, [sp for _f, sp in g]))
            presi.update(f for f, _sp in g)
    for f in files:
        if f not in presi:
            out.append((f, [f], f in AMBIENTI, None))
    return out


def controlla(nome, files, ambiente, spostamenti=None):
    radici = _importa([os.path.join(GODOT, f) for f in files], spostamenti)
    casi = []
    if ambiente:
        isole = []
        for r, f in radici:
            if not COLLISIONE.search(r.name):
                isole += _isole_oggetto([r] + list(r.children_recursive), "%s|%s" % (f, r.name))
        casi += _staccati(isole, "ambiente", nome)
    else:
        for r, f in radici:
            if COLLISIONE.search(r.name):
                continue
            casi += _staccati(_isole_oggetto([r] + list(r.children_recursive), r.name), "oggetto", f)
    for c in casi:
        c["usato_in"] = usi(c["modello"])
    return casi


AMMESSE = os.path.join(RADICE, "tools", "ci", "isole_ammesse.txt")


def leggi_ammesse():
    out = []
    for k, r in enumerate(open(AMMESSE, encoding="utf-8")):
        r = r.strip()
        if not r or r.startswith("#"):
            continue
        p = [x.strip() for x in r.split("|")]
        # (con 5 campi il quarto dice con quali vicini: inizi dei nomi separati da virgole)
        vicini = tuple(x.strip() for x in p[3].split(",")) if len(p) >= 5 else ()
        out.append((p[0], p[1], float(p[2]), p[-1], k, vicini))
    return out


def ammesso(c, ammesse):
    """Il motivo, se il caso è ammesso; se no stringa vuota."""
    for m, o, mm, perche, _k, vicini in ammesse:
        v = c["vicino"].split("|")[-1]
        if c["modello"].startswith(m) and c["pezzo"][0].startswith(o) and c["distacco_mm"] is not None and c["distacco_mm"] <= mm \
                and (not vicini or v.startswith(vicini)):
            return perche
    return ""


def main():
    a = argparse.ArgumentParser()
    a.add_argument("file", nargs="*")
    a.add_argument("--json", default="")
    a.add_argument("--elenco", action="store_true", help="stampa solo i modelli controllati")
    a.add_argument("--ambiente", action="store_true", help="i file dati come ambienti interi (per provare copie vecchie)")
    a.add_argument("--severo", action="store_true", help="esce con 1 se ci sono casi aperti (non ammessi)")
    args = a.parse_args(sys.argv[1:])
    files = [os.path.relpath(os.path.abspath(f), GODOT) if os.path.exists(f) else f for f in args.file] or modelli()
    if args.elenco:
        print("\n".join(files))
        return
    tutti = []
    un = [(f, [f], True, None) for f in files] if args.ambiente else unita(files)
    for k, (nome, fs, amb, sp) in enumerate(un):
        try:
            c = controlla(nome, fs, amb, sp)
        except Exception as e:  # un modello rotto non ferma gli altri
            print("ERRORE %s: %s" % (nome, e), flush=True)
            continue
        print("[%d/%d] %s: %d casi" % (k + 1, len(un), nome, len(c)), flush=True)
        tutti += c
    # le briciole (al più 2 triangoli: pezzetti dell'esportazione o del decimatore) si contano a parte
    briciole = [c for c in tutti if c["triangoli"] <= 2]
    tutti = [c for c in tutti if c["triangoli"] > 2]
    # gli ammessi (tools/ci/isole_ammesse.txt, col motivo)
    ammesse = leggi_ammesse()
    for c in tutti:
        c["ammesso"] = ammesso(c, ammesse)
    aperti = [c for c in tutti if not c["ammesso"]]
    # dal più visibile: i pezzi più grandi e più staccati prima; i pezzi uguali (stesso oggetto, stessa misura e stesso
    # distacco, come le piastrelle di un bordo) in una riga sola col numero
    tutti.sort(key=lambda c: -(c["dimensione_m"] * (1 + min(c["distacco_mm"] or 500, 500) / 10)))
    righe = {}
    for c in tutti:
        k = (c["modello"], c["pezzo"][0].split("/")[0], round(c["dimensione_m"], 2), round(c["distacco_mm"] or 999))
        righe.setdefault(k, []).append(c)
    print("\n== %d casi in %d modelli, %d righe (più %d briciole di 1-2 triangoli, solo contate)" % (
        len(tutti), len(files), len(righe), len(briciole)))
    for titolo, sopra in (("distacco sopra 5 mm (o niente entro 50 cm)", True), ("distacco fra 2 e 5 mm", False)):
        print("\n=== " + titolo)
        for k, cs in righe.items():
            c = cs[0]
            d = c["distacco_mm"]
            if (d is None or d > 5) != sopra or c["ammesso"]:
                continue
            print("%s%-50s %s  pezzo %.3f m %s  distacco %s mm  dal vicino %s  (%d triangoli)  usato in %s" % (
                ("x%-4d " % len(cs)) if len(cs) > 1 else "      ", c["modello"], c["pezzo"][0], c["dimensione_m"],
                c["misure_m"], d if d is not None else ">500", c["vicino"].split("|")[-1], c["triangoli"],
                ", ".join(c["usato_in"]) or "-"))
            print("        punto (x, y, z come in Godot): %s%s" % (c["punto"], " e altri %d" % (len(cs) - 1) if len(cs) > 1 else ""))
    print("\n=== ammessi: %d casi (tools/ci/isole_ammesse.txt)" % (len(tutti) - len(aperti)))
    for a in ammesse:
        n = sum(1 for c in tutti if c["ammesso"] == a[3] and c["modello"].startswith(a[0]) and c["pezzo"][0].startswith(a[1]))  # noqa
        print("  %4d  %s | %s | fino a %.1f mm | %s" % (n, a[0], a[1], a[2], a[3]))
    print("\nRISULTATO isole: %d casi aperti, %d ammessi, %d briciole" % (len(aperti), len(tutti) - len(aperti), len(briciole)))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump({"casi": tutti, "briciole": briciole}, f, ensure_ascii=False, indent=1)
    if args.severo and aperti:
        sys.exit(1)


if __name__ == "__main__":
    main()
