import json, re, sys
a, b = (json.load(open(f)) for f in sys.argv[1:3])
norma = lambda d: {re.sub(r'@(\w+)@\d+', r'@\1', k) + ('' if '@' not in k else ' %.2f %.2f %.2f' % tuple(v[:3])): v for k, v in d.items()}
a, b = norma(a), norma(b)
print(len(a), len(b), 'nodi (a pezzi, intera)')
solo = lambda x, y: sorted(k for k in x if k not in y)
for nome, s in (('SOLO A PEZZI', solo(a, b)), ('SOLO INTERA', solo(b, a))):
    print(nome, len(s))
    for k in s[:40]: print('   ', k, a.get(k, b.get(k))[7:])
via = []
for k in a.keys() & b.keys():
    p, q = a[k], b[k]
    d = sum((p[i] - q[i]) ** 2 for i in range(3)) ** .5
    r = max(min(abs(p[i] - q[i]), 6.2832 - abs(p[i] - q[i])) for i in (3, 4, 5))
    if d > .01 or r > .03 or abs(p[6] - q[6]) > .01 or p[7] != q[7]: via.append((d, r, k, p[7], q[7], [round(x, 2) for x in p[:3]], [round(x, 2) for x in q[:3]]))
print('DIVERSI', len(via))
for v in sorted(via, reverse=True)[:120]: print('   %.2f m, %.2f rad  %s  %s/%s  %s <- %s' % v)
