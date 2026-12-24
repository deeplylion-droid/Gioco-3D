"""Pianta finale: pozzo del palco al centro, campane sul bordo, botola a destra in fondo."""
import math
R=1.47; VX,VZ=9.0,13.0; ISOLA=2.0
G={'G1':(-1.0,9.83),'G2':(0.9,5.09),'G3':(0.9,-5.09),'G4':(3.3,-9.83)}
d=lambda a,b: math.hypot(a[0]-b[0],a[1]-b[1])
S=[('bordo->G1',VZ-G['G1'][1]-R),('G1->G2',d(G['G1'],G['G2'])-2*R),('G2->isola',d(G['G2'],(0,0))-R-ISOLA),
   ('isola->G3',d(G['G3'],(0,0))-R-ISOLA),('G3->G4',d(G['G3'],G['G4'])-2*R),('G4->palco',VZ+G['G4'][1]-R)]
for n,g in S: print(f'{n:11s} {g:.2f}  ({g-.3:.2f}-{g+.3:.2f})')
print('senza G1 %.2f  senza G2 %.2f  senza G3 %.2f  senza G4 %.2f'%(VZ-G['G2'][1]-R,d(G['G1'],(0,0))-R-ISOLA,d(G['G4'],(0,0))-R-ISOLA,VZ+G['G3'][1]-R))
def getto(o,b):
    dx=math.hypot(b[0]-o[0],b[2]-o[2]); dy=b[1]-o[1]; best=None
    for i in range(-300,700):
        th=math.radians(i/10); t=dx/(15*math.cos(th))
        if t>1.1: continue
        e=abs(15*math.sin(th)*t-4.9*t*t-dy)
        if best is None or e<best[0]: best=(e,i/10,t)
    return dx,best
B={'A':(-15.8,3.3,9.6),'B':(10.4,3.2,-2.6),'C':(-5.6,3.5,-12.4),'disco':(8.9,2.3,-9.3)}
ISO=(0,1.93,0)
for n,c,o in [('A dal grigliato','A',(-6.5,1.6,14.7)),('A dal salto','A',(-1,1.6,13.4)),('B da isola','B',ISO),('B dal bordo sud','B',(6,1.6,13.4)),('C da isola','C',ISO),('C dal bordo','C',(-3,1.6,13.4)),
              ('disco da isola','disco',ISO),('disco da G3','disco',(.9,1.7,-5.1)),('disco da G4','disco',(3.3,1.7,-9.8)),('disco dal palco','disco',(3.6,1.9,-14))]:
    dx,b=getto(o,B[c]); print(f'{n:18s} {dx:5.1f} m '+(f'errore {b[0]:.2f} alzo {b[1]:.0f} volo {b[2]:.2f}' if b else 'fuori gittata'))
X={'X1':(-4.35,9.8),'X2':(4.25,5.1),'X3':(4.25,-5.1),'X4':(-0.05,-9.8)}
for n,p in X.items():
    v=min(G.items(),key=lambda k:d(k[1],p)); print(f'{n}: {v[0]} a {d(v[1],p):.2f} (libero {d(v[1],p)-R:.2f}) parete {min(VX-abs(p[0]),VZ-abs(p[1])):.2f} approdo {d(p,(3.6,-13.6)):.2f} isola {d(p,(0,0)):.2f}')
appr=(3.6,-13.6); poz=[(1.0-1.4,-15.4),(-0.6,-15.5)]
print('pozzo: marker est (0.4,-15.3) -> approdo %.2f; centro -> dove suoni (-0.6,-19.4) %.2f; centro -> botola (5.2,-19.5) %.2f'%(d((0.4,-15.3),appr),d((-0.6,-15.5),(-0.6,-19.4)),d((-0.6,-15.5),(5.2,-19.5))))
# campane: 5 sul bordo del palco
for i,x in enumerate([-4.2,-2.4,-0.6,1.2,3.0]):
    dx,b=getto((-0.6,1.9,-19.4),(x,3.2,-13.6)); print(f'campana {i+1} x {x}: {dx:.1f} m alzo {b[1]:.0f} volo {b[2]:.2f}')
