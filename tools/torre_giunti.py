"""I giunti fra le travi e le colonne dei tralicci della torre (godot/assets/ambiente/torre/torre_giunti.json).
Vuole /tmp/isole.json: [[mesh, superficie, [[x, y, z]...]]...], i vertici della struttura per isola, dal modello nel gioco.
"""
import json,numpy as np
L=json.load(open('/tmp/isole.json'))
V={}
for n,s,p in L:
    if n=='torre_A' : V.setdefault(s,[]).append(np.array(p))
tutti=np.concatenate([p for v in V.values() for p in v])
R=8.0*np.sqrt(.5); C={'NO':(31-R,15+R),'NE':(31+R,15+R),'SO':(31-R,15-R),'SE':(31+R,15-R)}
LIV=[12.,9.,6.,3.,0.,-3.,-6.,-9.,-12.,-15.,-18.]
out=[]
from collections import Counter
cnt=Counter()
for t,(cx,cy) in C.items():
    col=[(cx+a*1.1,cy+b*1.1) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]
    for z in LIV:
        for dz,r in ((.3,.12),(1.5,.08)):
            for i in range(4):
                a,b=col[i],col[(i+1)%4]
                for p,q in ((a,b),(b,a)):
                    d=np.array([q[0]-p[0],q[1]-p[1]])/2.2
                    c=np.array([p[0],z-dz,-p[1]]); dd=np.array([d[0],0,-d[1]])
                    # l'anello di vertici al capo: distanza r dall'asse, nel piano del capo
                    m=tutti-c; al=m@dd; ra=np.linalg.norm(m-np.outer(al,dd),axis=1)
                    k=((abs(al)<.004)&(abs(ra-r)<.004)).sum()
                    # e la trave continua fino almeno a meta'
                    ok=k>=6
                    cnt[(dz,ok)]+=1
                    if ok: out.append([round(float(x),4) for x in (c+dd*.215)]+[round(float(dd[0])),round(float(dd[2])),r])
print(cnt,len(out)); json.dump(out,open('/tmp/giunti.json','w'))
