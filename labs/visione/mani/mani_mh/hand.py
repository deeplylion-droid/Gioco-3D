import numpy as np
V=[];VT=[];groups={};cur=None
for l in open('base.obj'):
    if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '): VT.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '): cur=l.split()[1]; groups.setdefault(cur,[])
    elif l.startswith('f '): groups[cur].append([tuple(int(x) if x else 0 for x in p.split('/')) for p in l.split()[1:]])
V=np.array(V)
def joint(n):
    idx=sorted({p[0]-1 for f in groups[n] for p in f}); return V[idx].mean(0)
J={n:joint(n) for n in groups if n.startswith('joint-')}
print('altezza corpo dm', V[[p[0]-1 for f in groups['body'] for p in f]][:,1].ptp() if hasattr(np.ndarray,'ptp') else np.ptp(V[[p[0]-1 for f in groups['body'] for p in f]][:,1]))
for n in ['joint-l-elbow','joint-l-hand','joint-l-hand-2','joint-l-hand-3']+['joint-l-finger-%d-%d'%(i,j) for i in range(1,6) for j in range(1,5)]:
    print(n, J[n].round(3))
# mano sinistra: facce oltre il polso
w=J['joint-l-hand']; e=J['joint-l-elbow']; ax=(w-e)/np.linalg.norm(w-e)
body=groups['body']
sel=[f for f in body if np.mean([ (V[p[0]-1]-w)@ax for p in f])>-0.05 and np.mean([V[p[0]-1][0] for p in f])>0 and np.mean([V[p[0]-1][1] for p in f])>-3]
vs={p[0]-1 for f in sel for p in f}
print('facce mano',len(sel),'vertici',len(vs))
arm=[f for f in body if np.mean([ (V[p[0]-1]-e)@ax for p in f])>0 and np.mean([V[p[0]-1][0] for p in f])>0 and np.linalg.norm(np.mean([V[p[0]-1] for p in f],0)-w)<4]
print('facce avambraccio+mano',len(arm))
print('lunghezza mano (polso - punta medio) dm', np.linalg.norm(J['joint-l-finger-3-4']-w), 'avambraccio', np.linalg.norm(w-e))
print('gruppi non joint/helper:',[g for g in groups if not g.startswith('joint')])
