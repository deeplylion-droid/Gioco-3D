"""Legge i tratti registrati da _dbg_strada_audio.gd: livello breve (LUFS su 0,4 s), picchi, tagli, schiocchi, silenzi, tratti piatti, e i suoni partiti."""
import json, sys, wave, os
from collections import Counter
import numpy as np
from scipy.signal import lfilter

D = sys.argv[1]
solo = [int(a) for a in sys.argv[2:]] or [1, 2, 3, 4, 5]

def k_pesato(x, sr):
    # BS.1770: scaffale alto + passa alto, coefficienti ricalcolati per sr
    f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    K = np.tan(np.pi * f0 / sr); Vh = 10 ** (G / 20); Vb = Vh ** 0.4996667741545416
    a0 = 1 + K / Q + K * K
    b = [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0]
    a = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
    x = lfilter(b, a, x, axis=0)
    f0, Q = 38.13547087602444, 0.5003270373238773
    K = np.tan(np.pi * f0 / sr); a0 = 1 + K / Q + K * K
    return lfilter([1, -2, 1], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x, axis=0)

def blocchi(x, sr, w=0.4, passo=0.1):
    e = (x ** 2).sum(axis=1)
    c = np.concatenate([[0], np.cumsum(e)])
    n, h = int(w * sr), int(passo * sr)
    i = np.arange(0, len(e) - n, h)
    return i / sr, -0.691 + 10 * np.log10((c[i + n] - c[i]) / n + 1e-12)

def mmss(t):
    return "%d:%04.1f" % (int(t) // 60, t % 60)

for n in solo:
    p = os.path.join(D, "tratto_%d.wav" % n)
    if not os.path.exists(p):
        continue
    w = wave.open(p)
    sr, ch, nf = w.getframerate(), w.getnchannels(), w.getnframes()
    x = np.frombuffer(w.readframes(nf), dtype=np.int16).reshape(-1, ch).astype(np.float32) / 32768.0
    J = json.load(open(os.path.join(D, "tratto_%d.json" % n)))
    dia = J["diario"]
    print("\n===== TRATTO %d: %.0f s, %d Hz, %d canali, generale %.1f dB" % (n, nf / sr, sr, ch, J["master_db"]))
    k = k_pesato(x.astype(np.float64), sr)
    t, L = blocchi(k, sr)
    # integrato con i due cancelli
    g = L[L > -70]
    if len(g):
        m1 = 10 * np.log10(np.mean(10 ** (g / 10))) - 10
        g2 = g[g > m1]
        print("integrato %.1f LUFS; breve: p5 %.0f, mediana %.0f, p95 %.0f, massimo %.1f a %s" % (
            10 * np.log10(np.mean(10 ** (g2 / 10))), np.percentile(L, 5), np.median(L), np.percentile(L, 95), L.max(), mmss(t[L.argmax()])))
    picco = np.abs(x).max(axis=1)
    tagli = picco >= 0.9995
    print("picco %.2f dBFS; campioni al massimo: %d" % (20 * np.log10(picco.max() + 1e-9), int(tagli.sum())))
    if tagli.sum():
        i = np.flatnonzero(tagli)
        gruppi = np.split(i, np.flatnonzero(np.diff(i) > sr // 2) + 1)
        print("  tagli: " + ", ".join("%s (%d)" % (mmss(q[0] / sr), len(q)) for q in gruppi[:20]))
    # schiocchi: salto fra due campioni molto più grande di quello che c'è intorno
    m = x.mean(axis=1); d = np.abs(np.diff(m))
    fin = int(0.01 * sr)
    loc = np.sqrt(np.convolve(d ** 2, np.ones(fin) / fin, mode="same")) + 1e-5
    j = np.flatnonzero((d > 0.12) & (d > 9 * loc))
    if len(j):
        gr = np.split(j, np.flatnonzero(np.diff(j) > sr // 20) + 1)
        print("  schiocchi possibili: %d -> %s" % (len(gr), ", ".join("%s (%.2f)" % (mmss(q[0] / sr), d[q].max()) for q in gr[:25])))
    # silenzi veri
    zitto = L < -58
    if zitto.any():
        i = np.flatnonzero(zitto); gr = np.split(i, np.flatnonzero(np.diff(i) > 3) + 1)
        gr = [(t[q[0]], t[q[-1]] + 0.4) for q in gr if t[q[-1]] - t[q[0]] > 1.5]
        print("  silenzi (< -58): " + ", ".join("%s-%s (%.0f s)" % (mmss(a), mmss(b), b - a) for a, b in gr[:30]))
    # tratti piatti: 30 s che si muovono meno di 5 LU
    f = 300; pia = []
    for s in range(0, len(L) - f, 50):
        q = L[s:s + f]
        if np.percentile(q, 95) - np.percentile(q, 5) < 5 and np.median(q) > -55:
            pia.append(s)
    if pia:
        gr = np.split(np.array(pia), np.flatnonzero(np.diff(pia) > 50) + 1)
        print("  piatti (30 s sotto i 5 LU): " + ", ".join("%s-%s (%.0f LUFS)" % (mmss(q[0] / 10), mmss(q[-1] / 10 + 30), np.median(L[q[0]:q[-1] + f])) for q in gr))
    # sbilanciamento fra i canali
    e = np.sqrt((x ** 2).mean(axis=0) + 1e-12)
    print("  sinistra/destra: %+.1f dB" % (20 * np.log10(e[0] / e[-1])))
    # livello ogni 10 s
    riga = []
    for s in range(0, len(L), 100):
        q = L[s:s + 100]
        riga.append("%s %.0f/%.0f" % (mmss(s / 10)[:-2], np.median(q), q.max()))
    print("  ogni 10 s, mediana/massimo: " + " | ".join(riga))
    ev = [d for d in dia if d[1] in ("regista", "checkpoint", "zona", "morto", "stato")]
    print("  diario: " + " | ".join("%s %s %s" % (mmss(d[0]), d[1][:5], d[2]) for d in ev))
    c = Counter(d[2].split("@")[0] for d in dia if d[1] == "suono")
    print("  suoni: %d di %d tipi; i più frequenti: %s" % (sum(c.values()), len(c), ", ".join("%s %d" % q for q in c.most_common(25))))
