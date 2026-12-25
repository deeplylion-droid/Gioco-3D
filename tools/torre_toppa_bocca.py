"""La toppa del muro est attorno alla bocca del tubo dell'inseguimento (collaudo del 25 dicembre): lo scivolo viola aveva
intagliato uno spicchio di muro fuori dalla flangia, e fra il tubo e la flangia restava una fessura. Aggiunge a torre_toppe.json
(superficie del muro) un piano 8 mm dietro il muro, col foro tondo del tubo. Si può rilanciare: prima toglie la sua.
Va rilanciato dopo tests/aggiorna_toppe_torre.gd, che riscrive il file. Uso: python3 tools/torre_toppa_bocca.py"""
import json, math
F = 'godot/assets/ambiente/torre/torre_toppe.json'
X, CY, CZ, R = 40.008, -18.5, -17.4, 0.84
Z0, Z1, Y0, Y1 = -18.6, -16.25, -19.6, -16.6
N = 48
d = json.load(open(F))
s = next(q for q in d['superfici'] if q['materiale'] == 'M_amb_stanza_muro')
KN = {'v': 3, 'n': 3, 't': 4, 'uv': 2, 'uv2': 2, 'c': 4}
n = len(s['v']) // 3
tri = [i for i in range(0, n, 3) if not all(abs(s['v'][3 * (i + j)] - X) < 1e-4 for j in range(3))]
for k, m in KN.items():
    if k in s:
        s[k] = [x for i in tri for x in s[k][m * i:m * (i + 3)]]
# le UV del muro est: affini in (z, y), prese da un triangolo che c'è già sullo stesso muro
def affine():
    for i in range(0, len(s['v']) // 3, 3):
        p = [s['v'][3 * (i + j):3 * (i + j) + 3] for j in range(3)]
        if all(abs(q[0] - 40.0) < .01 for q in p):
            a, b = (p[1][2] - p[0][2], p[1][1] - p[0][1]), (p[2][2] - p[0][2], p[2][1] - p[0][1])
            det = a[0] * b[1] - a[1] * b[0]
            if abs(det) < .05:
                continue
            u = [s['uv'][2 * (i + j):2 * (i + j) + 2] for j in range(3)]
            def f(z, y):
                dz, dy = z - p[0][2], y - p[0][1]
                l, m = (dz * b[1] - dy * b[0]) / det, (a[0] * dy - a[1] * dz) / det
                return [u[0][k] + l * (u[1][k] - u[0][k]) + m * (u[2][k] - u[0][k]) for k in (0, 1)]
            return i, f, p
i0, uv, p0 = affine()
def bordo(t):
    c, q = math.cos(t), math.sin(t)
    k = min(((Z1 if c > 0 else Z0) - CZ) / c if abs(c) > 1e-6 else 9e9, ((Y1 if q > 0 else Y0) - CY) / q if abs(q) > 1e-6 else 9e9)
    return CZ + c * k, CY + q * k
ang = sorted(set([2 * math.pi * i / N for i in range(N)] + [math.atan2(y - CY, z - CZ) % (2 * math.pi) for z in (Z0, Z1) for y in (Y0, Y1)]))
def verso(t):   # il segno del giro dei triangoli del muro
    return (t[1][2] - t[0][2]) * (t[2][1] - t[0][1]) - (t[1][1] - t[0][1]) * (t[2][2] - t[0][2]) > 0
agg = 0
for i, t in enumerate(ang):
    t2 = ang[(i + 1) % len(ang)]
    a, b = (CZ + R * math.cos(t), CY + R * math.sin(t)), (CZ + R * math.cos(t2), CY + R * math.sin(t2))
    c, e = bordo(t), bordo(t2)
    for q in ((a, c, e), (a, e, b)):
        P = [[X, y, z] for z, y in q]
        if verso(P) != verso(p0):
            P.reverse()
        for v in P:
            s['v'] += v
            for k, m in KN.items():
                if k == 'uv': s['uv'] += uv(v[2], v[1])
                elif k != 'v' and k in s: s[k] += s[k][m * i0:m * (i0 + 1)]
        agg += 1
json.dump(d, open(F, 'w'), ensure_ascii=False, sort_keys=True)
print('triangoli aggiunti', agg, 'normale', s['n'][3 * i0:3 * i0 + 3] if 'n' in s else None, 'colore', s['c'][4 * i0:4 * i0 + 4] if 'c' in s else None)
