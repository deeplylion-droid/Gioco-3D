"""Unione a tre vie, voce per voce, dei file comuni che tutte le squadre toccano.
project.godot ed export_presets.cfg: sezione per sezione, chiave per chiave (valori anche su più righe).
testi.csv: riga per riga, con la prima colonna come chiave. build.yml e simili: le aggiunte di tutti e due, prima le nostre.
Ogni funzione restituisce (testo unito, elenco dei veri disaccordi)."""
import csv as _csv, io as _io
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
                # (la chiave intera: ce ne sono con la virgola dentro, «ninna nanna, lontano»; tagliate lì, tre voci diventavano una)
                k = next(_csv.reader(_io.StringIO(buf, newline="")))[0]
                if k not in d: o.append(k)
                d[k] = buf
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


def senza_doppi(n, t):
    """Dopo un'unione «tutte le aggiunte» una stessa voce può comparire due volte: resta la prima."""
    if n == "catalogo.gd":
        viste, out = set(), []
        for r in t.split("\n"):
            m = re.match(r'^\t&"([^"]+)"\s*:', r)
            if m:
                if r in viste: continue
                viste.add(r)
            out.append(r)
        return "\n".join(out)
    if n in ("build.yml", "prova_vulkan.yml"):
        pezzi = re.split(r"(?m)^(?=      - (?:name|uses):)", t)
        viste, out = {}, []
        for q in pezzi:
            m = re.match(r"      - name: (.*)", q)
            if m:
                if m.group(1) in viste:       # lo stesso passo in due versioni: resta quella coi comandi in più
                    i = viste[m.group(1)]
                    if len(q) > len(out[i]): out[i] = q
                    continue
                viste[m.group(1)] = len(out)
            out.append(q)
        return "".join(out)
    return t


def passi(base, noi, loro):
    """La CI, passo per passo (il nome del passo è la chiave)."""
    def leggi(t):
        q = re.split(r"(?m)^(?=      - (?:name|uses):)", t)
        out, visti = [], {}
        for b in q[1:]:
            k = b.split("\n", 1)[0].strip()
            if k in visti: k += " #%d" % (visti[k.split(" #")[0]] + 1)
            visti[k.split(" #")[0]] = visti.get(k.split(" #")[0], 0) + 1
            out.append((k, b.rstrip("\n")))
        return q[0], out
    (tb, B), (tn, N), (tl, L) = leggi(base), leggi(noi), leggi(loro)
    dB, dN, dL = dict(B), dict(N), dict(L)
    dis, ordine, val = [], [k for k, _ in N], dict(N)
    prec = None
    for k, b in L:
        if k not in dN and k not in dB:
            ordine.insert(ordine.index(prec) + 1 if prec in ordine else len(ordine), k); val[k] = b
        elif k in dN and b != dN[k] and b != dB.get(k):
            if dN[k] == dB.get(k): val[k] = b
            else:
                nuove = [r for r in b.split("\n") if r.strip() and r not in dN[k].split("\n") and r not in dB.get(k, "").split("\n")]
                if all(r.startswith("          ") for r in nuove) and "run: |" in dN[k]: val[k] = dN[k] + "\n" + "\n".join(nuove)
                else: dis.append(k[:90])
        prec = k
    for k in dB:
        if k not in dL and k in dN and dN[k] == dB[k]: ordine.remove(k)
    testa = tl if tn == tb else tn
    if tn != tb and tl != tb and tl != tn: dis.append("testa del file")
    return testa + "\n".join(val[k] for k in ordine) + "\n", dis


def registro(base, noi, loro):
    """assets_src/audio/registro.json: un oggetto per suono. Cambiato da tutti e due: vince loro."""
    import json
    B, N, L = [json.loads(x or "{}") for x in (base, noi, loro)]
    fuori = {}
    for k in sorted(set(N) | set(L)):
        if k not in L:
            if not (k in B and B[k] == N[k]): fuori[k] = N[k]
        elif k not in N:
            if not (k in B and B[k] == L[k]): fuori[k] = L[k]
        else: fuori[k] = N[k] if (N[k] == L[k] or B.get(k) == L[k]) else L[k]
    return json.dumps(fuori, ensure_ascii=False, indent=1) + "\n", []


def elenco_righe(base, noi, loro):
    """Elenchi a righe (attese_ammesse.txt e simili): tutte le righe delle due parti, meno quelle che una parte ha tolto dalla base."""
    b, n, l = base.split("\n"), noi.split("\n"), loro.split("\n")
    via = {x for x in b if x.strip() and (x not in n or x not in l)}
    out = [x for x in n if x not in via]
    out += [x for x in l if x.strip() and x not in via and x not in out]
    while out and not out[-1].strip(): out.pop()
    # le righe vuote in mezzo restano dov'erano nella nostra
    return "\n".join(out) + "\n", []


def unisci(percorso, base, noi, loro):
    """None se il file non è di quelli che so unire."""
    n = os.path.basename(percorso)
    if n in ("attese_ammesse.txt", "texture_lossless_volute.txt"): return elenco_righe(base, noi, loro)
    if n in ("materiali_campione.tres", "risorse_stanze.json"): return noi, []       # (generati: li rifà materiali alla fine, tests/aggiorna_risorse_risalita.gd)
    if n == "registro.json": return registro(base, noi, loro)
    if n in ("project.godot", "export_presets.cfg"): return ini(base, noi, loro)
    if n.endswith(".csv"): return csv(base, noi, loro)
    if n in ("build.yml", "prova_vulkan.yml"): return loro if os.environ.get("CI_LORO") else noi, []       # (dal 24 dicembre la CI la scrive solo tecnica: CI_LORO=1)
    if n in ("LEGGIMI.md", "LICENZE.md", "catalogo.gd"):
        t, d = aggiunte(base, noi, loro)
        return senza_doppi(n, t), d
    if n.endswith(".uid") or n.endswith(".import"): return noi, []
    return None
