"""Prova della pianta della vasca dello spettacolo: salti fra i gommoni, gittata del getto, punti d'uscita di lei.
Coordinate locali (m): origine al centro della vasca, Y 0 = bordo; +Z verso la tribuna, -Z verso il palco, +X destra."""
import math
R=1.47                      # raggio esterno del gommone (GOMMONE_R+GOMMONE_T)
PELO=-0.40
VX,VZ=9.0,11.0              # mezza vasca grande
ISOLA=2.0                   # raggio del gradino basso dell'isola
G={'G1':(-1.6,8.13),'G2':(1.5,4.53),'G3':(-2.2,-4.25),'G4':(2.6,-5.9),'G5':(-1.6,-8.1)}
def d(a,b): return math.hypot(a[0]-b[0],a[1]-b[1])
salti=[('bordo->G1',VZ-G['G1'][1]-R),('G1->G2',d(G['G1'],G['G2'])-2*R),('G2->isola',d(G['G2'],(0,0))-R-ISOLA),
       ('isola->G3',d(G['G3'],(0,0))-R-ISOLA),('G3->G4',d(G['G3'],G['G4'])-2*R),('G4->G5',d(G['G4'],G['G5'])-2*R),
       ('G5->palco',VZ+G['G5'][1]-R)]
print('SALTI (a riposo; salto vero del giocatore: 3,1 m camminando, 5,3 correndo)')
for n,g in salti: print(f'  {n:12s} {g:.2f} m   con dondolio +-0,35: {g-0.35:.2f}..{g+0.35:.2f}')
# getto: parabola 15 m/s, g 9,8, volo massimo 1,1 s
def getto(occhi,bers):
    dx=math.hypot(bers[0]-occhi[0],bers[2]-occhi[2]); dy=bers[1]-occhi[1]
    best=None
    for i in range(-300,800):
        th=math.radians(i/10)
        c=math.cos(th)
        t=dx/(15*c)
        if t>1.1: continue
        y=15*math.sin(th)*t-4.9*t*t
        e=abs(y-dy)
        if best is None or e<best[0]: best=(e,i/10,t)
    return dx,dy,best
CASSE={'A':(-15.6,3.3,7.5),'B':(10.2,3.2,-3.0),'C':(-5.6,3.5,-12.6)}
DISCO=(8.9,2.2,-8.6)
prove=[('A dal grigliato','A',(-6.0,1.6,12.6)),('A dal salto','A',(0.0,1.6,11.6)),('B dall isola','B',(0,2.15,0)),
       ('B dal bordo sud','B',(4,1.6,11.6)),('C dall isola','C',(0,2.15,0)),('C dal bordo sud','C',(-2,1.6,11.6)),
       ('disco dall isola','D',(0,2.15,0)),('disco da G3','D',(-2.2,1.7,-4.25)),('disco da G4','D',(2.6,1.7,-5.9)),('disco dal palco','D',(-1.6,1.9,-12))]
print('GETTO (errore < 0,3 m = si colpisce)')
for n,c,o in prove:
    b=DISCO if c=='D' else CASSE[c]
    dx,dy,best=getto(o,b)
    print(f'  {n:18s} dist {dx:5.1f} m, alto {dy:+.1f}  -> '+(f'errore {best[0]:.2f} m, alzo {best[1]:.0f} gradi, volo {best[2]:.2f} s' if best else 'FUORI GITTATA'))
# punti d'uscita
X={'X0':(-5.2,8.2),'X1':(-4.95,8.0),'X2':(4.85,4.8),'X3':(-5.55,-3.9),'X4':(5.95,-5.6),'X5':(-4.95,-8.0),'X6':(3.2,-8.3)}
print("PUNTI D'USCITA: distanza dal centro del gommone piu' vicino, dal bordo della vasca")
for n,p in X.items():
    v=min(G.items(),key=lambda k:d(k[1],p))
    print(f'  {n} {p}: {v[0]} a {d(v[1],p):.2f} m (libero {d(v[1],p)-R:.2f}), parete a {min(VX-abs(p[0]),VZ-abs(p[1])):.2f}, isola a {d(p,(0,0))-ISOLA:.2f}')
