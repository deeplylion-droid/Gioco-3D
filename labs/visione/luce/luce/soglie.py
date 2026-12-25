import json
r=json.load(open('/tmp/claude-0/s/039842774802/scratchpad/luce/misure.json'))
import collections
g=collections.defaultdict(list)
for x in r: g[x['f'].rsplit('_',1)[0]].append(x)
def L(x): return x['nero4']<=52 and x['p95']>=25 and x['p99']>=40 and x['strada_med']>=6
def B(x): return x['nero4']<=65 and x['p95']>=14 and x['p99']>=30 and x['strada_med']>=4
a=b=n=0
for z,l in g.items():
    u=sum(map(L,l)); v=sum(map(B,l)); a+=u;b+=v;n+=len(l)
    print('%-20s %d | L %d | B %d'%(z,len(l),u,v))
print('totale',n,'L',a,'B',b)
