"""Pianta definitiva della vasca dello spettacolo (locale: origine sull'isola, Y 0 = bordo vasca, +Z tribuna, -Z palco)."""
import math
R=1.47; PELO=-0.40; VX,VZ=9.0,13.0; ISOLA=2.0
G={'G1':(-1.0,9.83),'G2':(0.9,5.09),'G3':(-0.9,-5.09),'G4':(1.0,-9.83)}
def d(a,b): return math.hypot(a[0]-b[0],a[1]-b[1])
S=[('bordo->G1',VZ-G['G1'][1]-R),('G1->G2',d(G['G1'],G['G2'])-2*R),('G2->isola',d(G['G2'],(0,0))-R-ISOLA),
   ('isola->G3',d(G['G3'],(0,0))-R-ISOLA),('G3->G4',d(G['G3'],G['G4'])-2*R),('G4->palco',VZ+G['G4'][1]-R)]
for n,g in S: print(f'{n:11s} {g:.2f} m ({g-.3:.2f}-{g+.3:.2f} col rollio)')
print('senza G1: bordo->G2 %.2f   senza G2: G1->isola %.2f'%(VZ-G['G2'][1]-R, d(G['G1'],(0,0))-R-ISOLA))
print('senza G3: isola->G4 %.2f   senza G4: G3->palco %.2f  (salto di corsa: 5,3)'%(d(G['G4'],(0,0))-R-ISOLA, VZ+G['G3'][1]-R))
def getto(o,b):
    dx=math.hypot(b[0]-o[0],b[2]-o[2]); dy=b[1]-o[1]; best=None
    for i in range(-300,700):
        th=math.radians(i/10); t=dx/(15*math.cos(th))
        if t>1.1: continue
        e=abs(15*math.sin(th)*t-4.9*t*t-dy)
        if best is None or e<best[0]: best=(e,i/10,t)
    return dx,best
B={'A':(-15.8,3.3,9.6),'B':(10.4,3.2,-2.6),'C':(-5.2,3.5,-12.4),'disco':(8.9,2.3,-9.3)}
for n,c,o in [('A dal grigliato','A',(-6.5,1.6,14.7)),('A dal bordo in mezzo','A',(0,1.6,13.6)),('B da isola','B',(0,2.15,0)),('B dal bordo sud','B',(6,1.6,13.4)),
              ('C da isola','C',(0,2.15,0)),('disco da isola','disco',(0,2.15,0)),('disco da G3','disco',(-.9,1.7,-5.1)),('disco da G4','disco',(1,1.7,-9.8)),('disco dal palco','disco',(1,1.9,-14))]:
    dx,b=getto(o,B[c]); print(f'{n:22s} {dx:5.1f} m '+(f'errore {b[0]:.2f} alzo {b[1]:.0f}' if b else 'fuori gittata'))
X={'X0 bordo':(4.6,10.4),'X1':(-4.35,9.8),'X2':(4.25,5.1),'X3':(-4.25,-5.1),'X4':(4.35,-9.8)}
for n,p in X.items():
    v=min(G.items(),key=lambda k:d(k[1],p)); print(f'{n}: {v[0]} a {d(v[1],p):.2f} (libero {d(v[1],p)-R:.2f}) parete {min(VX-abs(p[0]),VZ-abs(p[1])):.2f} approdo palco {d(p,(1,-13.7)):.2f} isola {d(p,(0,0)):.2f}')
Sp=(-2.0,-15.4); print('pozzo del palco -> approdo %.2f, -> botola %.2f; bordo palco -> botola %.2f'%(d(Sp,(1,-13.7)),d(Sp,(4.8,-18.4)),18.4-13))
