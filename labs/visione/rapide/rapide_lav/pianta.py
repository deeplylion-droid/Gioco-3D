# Pianta delle rapide: coordinate locali R (x est, z sud, y su; origine = soglia della porta nel muro est del
# pianerottolo L1; mondo = (9.4 + x, -5.425 + y, 52.96 + z)). Controlla distanze, salti, tempi; disegna la pianta.
import math, json, sys
from PIL import Image, ImageDraw, ImageFont
C = (22.0, 11.0)
def pol(t, r):
    a = math.radians(t); return (C[0]+r*math.cos(a), C[1]+r*math.sin(a))
def dist(a, b): return math.hypot(a[0]-b[0], a[1]-b[1])
R_CIELO = 21.5
SOLE = (43.4, 9.1)
# pozze fonde (lei intera): centro, semiassi, pelo
FONDE = {'A':(pol(-113,15.3),(2.4,2.1),-0.95), 'B':(pol(-68.5,14.6),(4.4,3.1),-1.15),
         'D1':(pol(-20,13.6),(2.1,2.1),-1.45), 'D2':(pol(1,16.9),(2.1,2.1),-1.55)}
# pozze piccole della gola (la mano): centro
PICC = {'S1':(35.3,19.0),'S2':(33.0,21.8),'S3':(28.7,25.5),'S4':(25.3,26.7)}
# strada: (nome, x, z, y, tipo)  tipo: s = scoglio/terra; > = salto fino al prossimo
CUBO = [('porta',0,0,0),('curva1',2.6,0,0),('curva2',2.6,3.2,0.0),('pedana',7.2,3.2,0.6),('bordo',11.3,1.6,0.6),
        ('R1',*pol(-132,14.6),0.1),('R2',*pol(-124,13.0),0.05),('R3',*pol(-113,12.45),0.0),('R4',*pol(-102,13.0),-0.1),('R5',*pol(-91.5,14.6),-0.2)]
RAFT = [('g0',*pol(-84.0,14.6),-0.75),('g1',*pol(-58.5,14.6),-0.75)]
F0 = ('F0',*pol(-49.5,14.6),-0.5)
ALTA = [F0,('H1',*pol(-38,11.6),0.3),('H2',*pol(-24,10.3),0.9),('H3',*pol(-9,10.2),1.0),('H4',*pol(6,10.9),0.5),('H5',*pol(18,12.7),-0.2),('F1',*pol(25,15.2),-0.9)]
BASSA = [F0,('b1',*pol(-33,16.3),-0.7),('b2',*pol(-20,17.4),-0.8),('b3',*pol(-9.5,14.9),-0.85),('b4',*pol(1,13.6),-0.9),('b5',*pol(14,14.6),-0.9),('F1',*pol(25,15.2),-0.9)]
GOLA = [('F1',*pol(25,15.2),-0.9),('S1',35.3,19.0,-1.2),('S2',33.0,21.8,-1.5),('gomito',31.0,24.2,-1.8),('S3',28.7,25.5,-2.1),('S4',25.3,26.7,-2.4),('U',21.6,27.0,-2.7),('G',17.4,25.2,-2.9)]
def lung(p): return sum(dist(p[i][1:3],p[i+1][1:3]) for i in range(len(p)-1))
print('pedana e primo tratto', round(lung(CUBO),1), 'traghetto', round(dist(RAFT[0][1:3],RAFT[1][1:3]),1),
      'alta', round(lung(ALTA),1), 'bassa', round(lung(BASSA),1), 'gola', round(lung(GOLA),1))
tot = lung(CUBO)+dist(RAFT[0][1:3],RAFT[1][1:3])+4.0+lung(ALTA)+lung(GOLA)
print('totale a piedi', round(tot,1))
for n,(c,r,p) in FONDE.items():
    ds=[]
    for nome,strada in (('cubo',CUBO),('alta',ALTA),('bassa',BASSA)):
        m=1e9; dentro=0
        for i in range(len(strada)-1):
            a,b=strada[i][1:3],strada[i+1][1:3]
            L=dist(a,b); k=max(2,int(L/0.05))
            for j in range(k):
                q=(a[0]+(b[0]-a[0])*j/k,a[1]+(b[1]-a[1])*j/k); d=dist(q,c)
                m=min(m,d); dentro+= (L/k) if d<3.0 else 0
        ds.append((nome,round(m,2),round(dentro,2)))
    print(n,(round(c[0],2),round(c[1],2)),ds)
for seq in (CUBO,ALTA,BASSA,GOLA):
    print([ (a[0],round(a[1],1),round(a[2],1),round(dist(a[1:3],b[1:3]),1)) for a,b in zip(seq,seq[1:])], seq[-1][0], round(seq[-1][1],1), round(seq[-1][2],1))
# corsa del gommone
giro=[(17.4,25.2),(14.2,21.6),(13.4,18.2),(14.6,14.2)]
ang=[180+i*10 for i in range(0,51)]
giro+= [pol(a,4.2) for a in ang]
giro+= [(26.4,8.0),(29.4,4.6),(31.4,0.2),(31.2,-5.0),(29.6,-7.8),(28.0,-8.8)]
print('corsa', round(sum(dist(giro[i],giro[i+1]) for i in range(len(giro)-1)),1))
SAL=((28.0,-8.8),(5.9,-8.8)); print('nastro', round(dist(*SAL),1), 'pendenza', round(math.degrees(math.atan((3.6+5.8)/dist(*SAL))),1), 'lungo', round(math.hypot(9.4,dist(*SAL)),1))
# vulcano (cono) e vista del sole dalla pedana
def cono(y): return 8.7-(y+1.0)*(8.7-1.8)/9.0
occhio=(9.5,2.2,1.5)
for h in (4.2,3.2,1.8):
    for dy in (-2.5,0,2.5):
        q=(SOLE[0],h+dy,SOLE[1]); cop=False
        for i in range(1,200):
            t=i/200; x=occhio[0]+(q[0]-occhio[0])*t; y=occhio[1]+(q[1]-occhio[1])*t; z=occhio[2]+(q[2]-occhio[2])*t
            if -1<y<8 and math.hypot(x-C[0],z-C[1])<cono(y): cop=True
        print('sole h',h,'punto',dy,'coperto' if cop else 'visto', end='; ')
print()
# l'agnellino davanti al sole, l'ombra fino ai piedi di chi arriva a F0
f=F0[1:3]; d=dist(SOLE,f); u=((f[0]-SOLE[0])/d,(f[1]-SOLE[1])/d); ag=(SOLE[0]+u[0]*2.5,SOLE[1]+u[1]*2.5)
print('sole-F0',round(d,2),'agnellino',round(ag[0],2),round(ag[1],2))
for h in (1.8,1.3): 
    testa=0.3+1.1; pend=(h-testa)/2.5; print('sole a',h,'ombra lunga fino a', round((h+0.5)/pend,1) if pend>0 else 'oltre', 'm dal sole')
json.dump({'C':C,'SOLE':SOLE,'FONDE':{k:[v[0],v[1],v[2]] for k,v in FONDE.items()},'PICC':PICC,'CUBO':CUBO,'RAFT':RAFT,'ALTA':ALTA,'BASSA':BASSA,'GOLA':GOLA,'giro':giro,'agnellino':ag,'R_CIELO':R_CIELO}, open('/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/pianta.json','w'))
# disegno
K=26; X0,X1,Z0,Z1=-2,46,-13,34
W=int((X1-X0)*K); H=int((Z1-Z0)*K)
im=Image.new('RGB',(W,H),(28,26,30)); D=ImageDraw.Draw(im,'RGBA')
P=lambda q:((q[0]-X0)*K,(q[1]-Z0)*K)
def ell(c,r,**k): a=P((c[0]-r[0],c[1]-r[1])); b=P((c[0]+r[0],c[1]+r[1])); D.ellipse([*a,*b],**k)
def linea(pts,col,w): D.line([P(p) for p in pts],fill=col,width=w,joint='curve')
arco=[pol(a,R_CIELO) for a in range(-58,206,2)]
linea(arco,(240,150,60,255),8); linea([(0.3,-7.1),arco[0]],(130,110,90,255),6)
ell(C,(17.4,17.4),fill=(74,60,46,255)); ell(C,(11.2,11.2),fill=(52,44,40,255)); ell(C,(8.7,8.7),fill=(24,20,20,255)); ell(C,(6.2,6.2),outline=(200,60,30,255),width=3)
D.rectangle([*P((0.3,-10.5)),*P((29.8,-7.1))],fill=(60,60,66,255)); D.rectangle([*P((0.3,-10.5)),*P((5.6,-5.4))],fill=(96,84,60,255))
D.rectangle([*P((6.8,-2.6)),*P((11.6,4.8))],fill=(120,92,58,255)); D.rectangle([*P((0,-1.1)),*P((3.7,1.1))],fill=(80,72,60,255)); D.rectangle([*P((1.5,-1.1)),*P((3.7,4.3))],fill=(80,72,60,255)); D.rectangle([*P((1.5,2.1)),*P((7,4.3))],fill=(80,72,60,255))
for n,(c,r,p) in FONDE.items():
    ell(c,(3,3),fill=(150,60,110,70)); ell(c,r,fill=(20,60,80,255),outline=(230,90,160,255),width=2); D.text(P((c[0]-0.3,c[1]-0.3)),n,fill=(255,255,255))
for n,c in PICC.items():
    ell(c,(1.2,1.2),fill=(150,60,110,70)); a=P((c[0]-0.5,c[1]-0.5)); b=P((c[0]+0.5,c[1]+0.5)); D.rectangle([*a,*b],fill=(20,60,80,255),outline=(230,90,160,255)); D.text(P((c[0]+0.6,c[1]-0.3)),n,fill=(255,255,255))
ell(SOLE,(0.6,2.5),fill=(255,190,80,255)); ell(ag,(0.3,0.3),fill=(255,110,200,255))
linea([q[1:3] for q in CUBO],(80,230,220,255),4); linea([q[1:3] for q in RAFT],(255,220,60,255),4); linea([q[1:3] for q in ALTA],(80,230,220,255),4); linea([q[1:3] for q in BASSA],(255,110,200,255),4); linea([q[1:3] for q in GOLA],(80,230,220,255),4)
linea(giro,(255,80,50,255),3); linea(SAL,(255,220,60,255),5)
for q in CUBO+ALTA+GOLA: D.text(P((q[1]+0.2,q[2]+0.1)),q[0],fill=(220,220,220))
for x in range(0,46,5): D.line([P((x,Z0)),P((x,Z1))],fill=(255,255,255,24)); D.text(P((x,Z0+0.2)),str(x),fill=(160,160,160))
for z in range(-10,34,5): D.line([P((X0,z)),P((X1,z))],fill=(255,255,255,24)); D.text(P((X0+0.1,z)),str(z),fill=(160,160,160))
im.save('/tmp/claude-0/s/039842774802/scratchpad/rapide_pianta.png')
