"""Pianta finale: A e B a ovest, C a destra, galleria con le finestre a est, portata 3 m come ovunque."""
import math
R=1.47; VX,VZ=9.0,13.0; ISOLA=2.0
G={'G1':(-1.0,9.83),'G2':(0.9,5.09),'G3':(0.9,-5.09),'G4':(3.3,-9.83)}
d=lambda a,b: math.hypot(a[0]-b[0],a[1]-b[1])
S=[('bordo->G1',VZ-G['G1'][1]-R),('G1->G2',d(G['G1'],G['G2'])-2*R),('G2->isola',d(G['G2'],(0,0))-R-ISOLA),
   ('isola->G3',d(G['G3'],(0,0))-R-ISOLA),('G3->G4',d(G['G3'],G['G4'])-2*R),('G4->palco',VZ+G['G4'][1]-R)]
print('  '.join(f'{n} {g:.2f}' for n,g in S))
print('senza G1 %.2f  senza G2 %.2f  senza G3 %.2f  senza G4 %.2f'%(VZ-G['G2'][1]-R,d(G['G1'],(0,0))-R-ISOLA,d(G['G4'],(0,0))-R-ISOLA,VZ+G['G3'][1]-R))
# canotto tenuto in braccio
for n,h,da in (('G1 in braccio',(-5.2,4.6),'bordo'),('G3 in braccio',(-5.6,-7.6),'isola')):
    s=VZ-h[1]-R if da=='bordo' else d(h,(0,0))-R-ISOLA
    print(n,h,'salto dal',da,'%.2f'%s)
def getto(o,b,v=15,tmax=1.1):
    dx=math.hypot(b[0]-o[0],b[2]-o[2]); dy=b[1]-o[1]; best=None
    for i in range(-300,700):
        th=math.radians(i/10); t=dx/(v*math.cos(th))
        if t>tmax: continue
        e=abs(v*math.sin(th)*t-4.9*t*t-dy)
        if best is None or e<best[0]: best=(e,i/10,t)
    return dx,best
B={'A':(-15.8,2.4,9.6),'B':(-10.4,2.4,-2.6),'C':(5.8,2.6,-12.4),'disco':(-8.9,2.3,-9.3)}
ISO=(0,1.93,0)
for n,c,o in [('A dal grigliato','A',(-6.5,1.6,14.7)),('A dal salto','A',(-1,1.6,13.4)),('B da isola','B',ISO),('B dal bordo','B',(-6,1.6,13.4)),('C da isola','C',ISO),
              ('disco da isola','disco',ISO),('disco da G3','disco',(.9,1.7,-5.1)),('disco da G4','disco',(3.3,1.7,-9.8)),('disco dal bordo','disco',(-8,1.6,13.4)),('disco dal palco','disco',(3.6,1.9,-14))]:
    dx,b=getto(o,B[c]); print(f'{n:18s} {dx:5.1f} m '+(('ok' if b[0]<.3 else 'manca di %.1f'%b[0])+f' alzo {b[1]:.0f}' if b else 'fuori gittata'))
X={'X1':(-3.75,9.8),'X2':(3.65,5.1),'X3':(-1.85,-5.1),'X4':(0.55,-9.8)}
for n,p in X.items():
    v=min(G.items(),key=lambda k:d(k[1],p)); print(f'{n}: {v[0]} a {d(v[1],p):.2f}, gomma a {d(v[1],p)-R:.2f}, parete {min(VX-abs(p[0]),VZ-abs(p[1])):.2f}, approdo {d(p,(3.6,-13.6)):.2f}, isola {d(p,(0,0)):.2f}')
print('pozzo: marker (1.3,-14.9) -> approdo %.2f; centro (-0.3,-15.5) -> leggio delle campane (-0.3,-19.4) %.2f; -> botola (5.2,-19.5) %.2f'%(d((1.3,-14.9),(3.6,-13.6)),3.9,d((-0.3,-15.5),(5.2,-19.5))))
