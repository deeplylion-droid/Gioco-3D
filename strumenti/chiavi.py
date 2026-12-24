"""Unione a tre vie, voce per voce, dei file comuni che tutte le squadre toccano.
project.godot ed export_presets.cfg: sezione per sezione, chiave per chiave (valori anche su più righe).
testi.csv: riga per riga, con la prima colonna come chiave. build.yml e simili: le aggiunte di tutti e due, prima le nostre.
Ogni funzione restituisce (testo unito, elenco dei veri disaccordi)."""
import re, subprocess, tempfile, os


def _leggi_ini(t):
    """[(sezione, [(chiave, testo completo della voce, righe di commento prima)])] mantenendo l'ordine."""
    sez, cur, pre = [("", [])], [], []
    righe = t.split("\n")
    i = 0
    while i < len(righe):
        r = righe[i]
        m = re.match(r"^\[(.+)\]\s*$", r)
        if m:
            sez.append((m.group(1), [])); pre = []; i += 1; continue
        m = re.match(r'^("?[A-Za-z0-9_./\-]+"?)=(.*)$', r)
        if m:
            voce = [r]
            def aperto(txt):
                s = re.sub(r'"(?:\\.|[^"\\])*"', '""', txt, flags=re.S)
                if s.count('"') % 2: return True
                return s.count("{") + s.count("[") + s.count("(") > s.count("}") + s.count("]") + s.count(")")
            while aperto("\n".join(voce)) and i + 1 < len(righe):
                i += 1; voce.append(righe[i])
            sez[-1][1].append((m.group(1), "\n".join(voce), list(pre))); pre = []; i += 1; continue
        if r.strip() and r.lstrip().startswith(";"):
            pre.append(r)
        i += 1
    return sez


def ini(base, noi, loro):
    def mappa(t):
        d = {}
        for s, voci in _leggi_ini(t):
            for k, v, c in voci: d[(s, k)] = v
        return d
    B, N, L = mappa(base), mappa(noi), mappa(loro)
    dis = []
    nuovo = dict(N)
    for k in list(L):
        if k not in B:
            if k in N and N[k] != L[k]: dis.append(k); continue
            nuovo[k] = L[k]
        elif L[k] != B[k]:
            if k in N and N[k] != B[k] and N[k] != L[k]: dis.append(k); continue
            nuovo[k] = L[k]
    for k in B:
        if k not in L and k in N:
            if N[k] == B[k]: nuovo.pop(k, None)
            else: dis.append(k)
    # riscrive il nostro testo cambiando solo le voci che servono, così l'ordine e i commenti restano
    ordine = _leggi_ini(noi)
    testa = noi.split("\n[", 1)[0].rstrip("\n") if not noi.startswith("[") else ""
    out = []
    if testa: out += [testa, ""]
    fatte = set()
    sezioni = [s for s, _ in ordine if s]
    for s, _ in _leggi_ini(loro):
        if s and s not in sezioni and any(q == s for q, _k in nuovo): sezioni.append(s)
    dn = dict((s, v) for s, v in ordine)
    dl = dict((s, v) for s, v in _leggi_ini(loro))
    for s in sezioni:
        out += ["[" + s + "]", ""]
        chiavi = [(k, c) for k, _v, c in dn.get(s, [])]
        # le voci nuove degli altri vanno dopo la chiave che le precede da loro
        viste = [k for k, _ in chiavi]
        prec = None
        for k, _v, c in dl.get(s, []):
            if k not in viste and (s, k) in nuovo:
                pos = viste.index(prec) + 1 if prec in viste else len(viste)
                viste.insert(pos, k); chiavi.insert(pos, (k, c))
            prec = k
        for k, c in chiavi:
            if (s, k) in nuovo and (s, k) not in fatte:
                out += c + [nuovo[(s, k)]]; fatte.add((s, k))
        out.append("")
    return "\n".join(out).rstrip("\n") + "\n", ["[%s] %s" % k for k in dis]


def csv(base, noi, loro):
    def mappa(t):
        d, o = {}, []
        # le righe con virgolette possono andare a capo
        buf = ""
        for r in t.split("\n"):
            buf = r if not buf else buf + "\n" + r
            if buf.count('"') % 2: continue
            if buf.strip():
                k = buf.split(",", 1)[0]; d[k] = buf; o.append(k)
            buf = ""
        return d, o
    (B, _), (N, on), (L, ol) = mappa(base), mappa(noi), mappa(loro)
    dis = []; nuovo = dict(N); ordine = list(on)
    prec = None
    for k in ol:
        if k not in N and k not in B:
            nuovo[k] = L[k]; ordine.insert(ordine.index(prec) + 1 if prec in ordine else len(ordine), k)
        elif k in N and L[k] != B.get(k) and L[k] != N[k]:
            if N[k] == B.get(k): nuovo[k] = L[k]
            else: dis.append(k)
        prec = k
    for k in B:
        if k not in L and k in N and N[k] == B[k]: ordine.remove(k)
    return "\n".join(nuovo[k] for k in ordine) + ("\n" if noi.endswith("\n") else ""), dis


def aggiunte(base, noi, loro):
    with tempfile.TemporaryDirectory() as d:
        for n, t in (("b", base), ("n", noi), ("l", loro)):
            open(os.path.join(d, n), "w", encoding="utf-8").write(t)
        r = subprocess.run(["git", "merge-file", "-p", "--union", d + "/n", d + "/b", d + "/l"], capture_output=True, text=True)
    return r.stdout, []


def unisci(percorso, base, noi, loro):
    """None se il file non è di quelli che so unire."""
    n = os.path.basename(percorso)
    if n in ("project.godot", "export_presets.cfg"): return ini(base, noi, loro)
    if n.endswith(".csv"): return csv(base, noi, loro)
    if n in ("build.yml", "prova_vulkan.yml", "LEGGIMI.md", "LICENZE.md", "catalogo.gd"): return aggiunte(base, noi, loro)
    if n.endswith(".uid") or n.endswith(".import"): return noi, []
    return None
