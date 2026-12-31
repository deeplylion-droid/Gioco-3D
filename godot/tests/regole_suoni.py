"""regole_suoni.py <cartella dei wav> <cartella delle righe>: quanto suona ogni tappa della partita.
Forza K (BS.1770) del Master a finestre di 0,4 s; per ogni tappa la mediana, il 95 per cento e il massimo, il picco, e la forza dei bus. In più chi suonava.
Scrive livelli.json (per confrontare due versioni) e lo stampa."""
import collections, json, os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import lfilter

W, R = sys.argv[1:3]


def k(fs):
    # i due filtri della BS.1770 rifatti per la frequenza data
    from math import pi, tan, sqrt
    f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    K = tan(pi * f0 / fs); Vh = 10 ** (G / 20); Vb = Vh ** 0.4996667741545416; a0 = 1 + K / Q + K * K
    b1 = [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0]; a1 = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
    f0, Q = 38.13547087602444, 0.5003270373238773
    K = tan(pi * f0 / fs); a0 = 1 + K / Q + K * K
    return (b1, a1), ([1, -2, 1], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0])


righe = [r.split("\t") for r in open(os.path.join(R, "righe.tsv"), encoding="utf-8").read().split("\n") if r]
vol = {r[1]: float(r[2]) for r in righe if r[0] == "BUS"}
via = next((i for i, r in enumerate(righe) if len(r) > 1 and r[1] == "REGISTRA"), 0)
tappe = []
prima = next((r[1] for r in righe[:via + 1][::-1] if len(r) > 2 and r[2] == "INIZIA"), "caricamento")
tappe.append([0.0, prima])
for r in righe[via + 1:]:
    if len(r) > 2 and r[2] == "INIZIA":
        tappe.append([float(r[0]), r[1]])
# il tempo delle righe portato su quello delle registrazioni (orologio muto; senza, si tirano allo stesso passo)
oro = [(float(r[0]), float(r[2])) for r in righe[via + 1:] if len(r) > 2 and r[1] == "OROLOGIO"]
if oro:
    gx, ax = zip(*oro)
    def su(t):
        return float(np.interp(t, gx, ax)) if t <= gx[-1] else ax[-1] + t - gx[-1]
else:
    fine = max(float(r[0]) for r in righe[via + 1:] if r[0].replace(".", "", 1).isdigit())
    lungo = max(wavfile.read(os.path.join(W, "master.wav"), mmap=True)[1].shape[0] / wavfile.read(os.path.join(W, "master.wav"), mmap=True)[0], 1.0)
    def su(t):
        return t * lungo / fine
vere = [q[0] for q in tappe]
tappe = [[su(t), n] for t, n in tappe]
chi = collections.defaultdict(lambda: collections.defaultdict(lambda: [0, -99.0, 1e9]))
for r in righe[via + 1:]:
    if "SUONA" in r:
        for q in r[-1].split(";"):
            if q:
                f, b, db, d = q.rsplit("|", 3)
                x = chi[r[1]][f]; x[0] += 1; x[1] = max(x[1], float(db)); x[2] = min(x[2], float(d))
out = {"tappe": {}, "bus": sorted(vol)}
forza = {}
for b in vol:
    p = os.path.join(W, b.lower() + ".wav")
    if not os.path.exists(p):
        continue
    fs, x = wavfile.read(p)
    x = x.astype(np.float64) / 32768.0
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    if b == "Master":
        picco = np.max(np.abs(x), axis=1)
        out["secondi"] = round(len(x) / fs, 1)
        q = x * 10 ** (vol[b] / 20)
        n = fs // 2
        out["ogni_mezzo_secondo"] = []
    y = x.copy()
    for bb, aa in k(fs):
        y = lfilter(bb, aa, y, axis=0)
    n, h = int(fs * 0.4), int(fs * 0.1)
    e = np.sum(y * y, axis=1); c = np.concatenate([[0], np.cumsum(e)])
    i = np.arange(0, len(e) - n, h)
    forza[b] = (i / fs + 0.2, -0.691 + 10 * np.log10((c[i + n] - c[i]) / n + 1e-12) + vol[b])
    if b == "Master":
        out["ogni_mezzo_secondo"] = [round(float(v), 1) for v in forza[b][1][::5]]
        fsm, pk = fs, picco * 10 ** (vol[b] / 20)
for j, (t, nome) in enumerate(tappe):
    t1 = tappe[j + 1][0] if j + 1 < len(tappe) else 1e9
    if t1 - t < 0.5:
        continue
    v = {}
    for b, (tt, l) in forza.items():
        m = l[(tt >= t) & (tt < t1)]
        if len(m):
            v[b] = {"mediana": round(float(np.median(m)), 1), "p95": round(float(np.percentile(m, 95)), 1), "max": round(float(np.max(m)), 1)}
    seg = pk[int(t * fsm):int(min(t1, len(pk) / fsm) * fsm)] if "Master" in forza else []
    chiave = nome if nome not in out["tappe"] else nome + " (2)"
    out["tappe"][chiave] = {"da": round(t, 1), "dura": round(min(t1, out.get("secondi", t1)) - t, 1), "bus": v,
                          "picco": round(20 * float(np.log10(np.max(seg) + 1e-9)), 1) if len(seg) else None,
                          "suoni": {f: [x[0], round(x[1], 1), round(x[2], 1)] for f, x in sorted(chi[nome].items())}}
json.dump(out, open(os.path.join(R, "livelli.json"), "w"), ensure_ascii=False)
print("%-28s %6s %8s %8s %8s %7s" % ("tappa", "dura", "mediana", "95%", "massimo", "picco"))
for nome, d in out["tappe"].items():
    m = d["bus"].get("Master", {})
    print("%-28s %5.1fs %8s %8s %8s %7s   %s" % (nome, d["dura"], m.get("mediana"), m.get("p95"), m.get("max"), d["picco"],
          " ".join("%s %s" % (b, x["mediana"]) for b, x in d["bus"].items() if b != "Master")))
