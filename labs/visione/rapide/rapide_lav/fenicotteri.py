# Dove cade il riflesso del sole nelle pozze, visto dai punti della strada; e tempi di onda, giro, nastro. Coordinate R.
import math, json
d=json.load(open('/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/pianta.json'))
SOLE=d['SOLE']; F=d['FONDE']; C=d['C']
strada={q[0]:q[1:] for k in ('CUBO','ALTA','BASSA','GOLA') for q in d[k]}
def dist(a,b): return math.hypot(a[0]-b[0],a[1]-b[1])
def riflesso(occhio,h,pelo):
    e=occhio[2]-pelo; s=h-pelo; D=dist(occhio,SOLE); t=e/(e+s)
    return (occhio[0]+(SOLE[0]-occhio[0])*t, occhio[1]+(SOLE[1]-occhio[1])*t)
def cono(y): return 8.7-(y+1.0)*(8.7-1.8)/9.0
def coperto(a,b):
    for i in range(1,200):
        t=i/200; x=a[0]+(b[0]-a[0])*t; z=a[1]+(b[1]-a[1])*t; y=a[2]+(b[2]-a[2])*t
        if -1<y<8 and math.hypot(x-C[0],z-C[1])<cono(y): return True
    return False
for n in ('F0','H1','H2','H3','H4','H5','b2','b3','b4','b5'):
    x,z,y=strada[n]; occ=(x,z,y+1.6)
    for p in ('D1','D2'):
        c,r,pelo=F[p]; out=[]
        for h in (1.8,1.3):
            q=riflesso(occ,h,pelo); out.append('sole %.1f: riflesso a %.2f m dal centro (raggio %.1f)%s'%(h,dist(q,c),r[0],' DENTRO' if dist(q,c)<r[0] else ''))
        print(n,p,'distanza %.1f'%dist(occ,c),'; '.join(out))
# quanto a lungo il riflesso resta in D2 lungo la cengia
seq=[strada[n] for n in ('H1','H2','H3','H4','H5')]
L=0; dentro=0; c,r,pelo=F['D2']; primo=None; ultimo=None
for a,b in zip(seq,seq[1:]):
    l=dist(a,b); k=int(l/0.05)
    for j in range(k):
        t=j/k; occ=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t+1.6)
        if dist(riflesso(occ,1.3,pelo),c)<r[0]:
            dentro+=l/k
            if primo is None: primo=(round(occ[0],1),round(occ[1],1))
            ultimo=(round(occ[0],1),round(occ[1],1))
    L+=l
print('cengia',round(L,1),'m; riflesso del sole in D2 per',round(dentro,1),'m, da',primo,'a',ultimo)
# onda e gommone
G=[q[1:3] for q in d['GOLA']]
lg=sum(dist(G[i],G[i+1]) for i in range(len(G)-1)); print('gola',round(lg,1),'onda a 5,5 m/s arriva al gommone in',round(lg/5.5,1),'s; da S4 al gommone',round(dist(G[5],G[6])+dist(G[6],G[7]),1),'m, di corsa',round((dist(G[5],G[6])+dist(G[6],G[7]))/5.8,1),'s, a passo',round((dist(G[5],G[6])+dist(G[6],G[7]))/3.4,1),'s')
g=d['giro']; tot=sum(dist(g[i],g[i+1]) for i in range(len(g)-1)); giri=math.radians(500)*4.2
print('corsa',round(tot,1),'di cui gorgo',round(giri,1))
# agnellino e sole visti da F0
f0=strada['F0']; occ=(f0[0],f0[1],f0[2]+1.6); print('F0-sole',round(dist(occ,SOLE),1),'raggio apparente',round(math.degrees(math.atan(2.5/dist(occ,SOLE))),1),'gradi; coperto dal vulcano?',coperto(occ,(SOLE[0],SOLE[1],1.8)))
for n in ('pedana','bordo','R3','R5'):
    x,z,y=strada[n]; print(n,'vede il sole a 4,2 / 3,2:',not coperto((x,z,y+1.6),(SOLE[0],SOLE[1],4.2)),not coperto((x,z,y+1.6),(SOLE[0],SOLE[1],3.2)),'distanza %.1f raggio %.1f gradi'%(dist((x,z),SOLE),math.degrees(math.atan(2.5/dist((x,z),SOLE)))))
print('pedana-A',round(dist((9.5,1.5),F['A'][0]),1),'pedana-gommone G',)
