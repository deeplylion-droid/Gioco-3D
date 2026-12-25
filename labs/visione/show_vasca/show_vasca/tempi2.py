"""Tempi della vasca dello spettacolo con la regola definitiva (lei riordina il canotto prima di andare)."""
import math
d=lambda a,b: math.hypot(a[0]-b[0],a[1]-b[1])
V,VC,VR,VRC=4.5,3.6,7.0,5.5       # andata (vasca, canali), ritorno (vasca, canali) m/s
SENTE,RIORDINA=0.8,3.0
MUSICA=2.5+15.0                   # intro 4 battiti + 6 battute a 96 BPM
BIS=0.5; GELO=1.2; AVV=3.5; PRESA=3.2; REGGE=12.0
G={'G1':(-1.0,9.83),'G2':(0.9,5.09),'G3':(0.9,-5.09),'G4':(3.3,-9.83)}
W=[(-6.2,11.8),(-6.2,14.7),(-13.6,14.7),(-13.6,10.0)]; E=[(-8.0,-6.0),(-10.6,-6.0),(-13.2,-5.6)]
def lung(p): return sum(d(a,b) for a,b in zip(p,p[1:]))
T={'esperto':(5.0,.35,.10),'prima':(3.4,.45,1.6)}
def salti(chi,p):
    v,s,e=T[chi]; t=0; out=[]
    for a,b in zip(p,p[1:]): t+=d(a,b)/v+s+e; out.append(t)
    return out
print('--- 1: cassa A dal grigliato')
passa=SENTE+RIORDINA+d((-1,9.83),W[0])/V+d(W[0],W[1])/VC
arriva=passa+2.0+(d(W[1],W[2])+d(W[2],W[3]))/VC
torna=MUSICA+BIS+(d(W[0],W[1])+d(W[1],W[2])+d(W[2],W[3]))/VRC+d(W[0],(3.65,5.1))/VR
print(f'il canotto e\' al suo posto a {SENTE+RIORDINA:.1f}, ti passa sotto i piedi a {passa:.1f}, e\' alla cassa a {arriva:.1f}; musica fino a {MUSICA:.1f}; sotto G2 a {torna:.1f}; presa a {torna+AVV+PRESA:.1f}')
for chi in T:
    v,_,_=T[chi]; via=passa+2.0+0.5+d((-6.5,14.7),(-1,13.2))/v
    t=salti(chi,[(-1,13.2),G['G1'],G['G2'],(0,1.0)]); print(f'  {chi}: parte {via:.1f}, isola a {via+t[-1]:.1f}, margine {torna+AVV+PRESA-via-t[-1]:.1f}')
print('--- 2: cassa B dall isola, spina quando atterri su G4')
dentro=SENTE+RIORDINA+(d(G['G3'],E[0]))/V+d(E[0],E[1])/VC; alla=dentro+d(E[1],E[2])/VC
print(f'passa la grata a {dentro:.1f}, alla cassa a {alla:.1f}')
for chi in T:
    for chiusa in (False,True):
        via=(dentro+1.2+(0 if chi=="esperto" else 1.0)) if chiusa else dentro
        t=salti(chi,[(0,-1.0),G['G3'],G['G4'],(3.6,-13.8)]); g4=via+t[1]; terra=via+t[2]
        lib=g4+GELO+(REGGE if chiusa else 0); q=lib+d(E[1],E[2])/VRC+d(E[0],E[1])/VRC+d(E[0],(0.55,-9.8))/VR
        print(f'  {chi:8s} grata {"chiusa" if chiusa else "aperta"}: parte {via:.1f}, G4 e spina a {g4:.1f}, lei sotto il canotto a {q:.1f}, presa a {q+AVV+PRESA:.1f}, a terra a {terra:.1f} -> puo\' restare impietrito {q+AVV+PRESA-terra:.1f} s')
