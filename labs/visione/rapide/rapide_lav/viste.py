import math, json
d=json.load(open('/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/pianta.json'))
SOLE=d['SOLE']; C=d['C']; F=d['FONDE']
def cono(y): return 8.7-(y+1.0)*(8.7-1.8)/9.0
def coperto(a,b):
    for i in range(1,400):
        t=i/400; x=a[0]+(b[0]-a[0])*t; z=a[1]+(b[1]-a[1])*t; y=a[2]+(b[2]-a[2])*t
        if -1<y<8 and math.hypot(x-C[0],z-C[1])<cono(y): return True
    return False
def frazione(a,h):
    n=0;v=0
    for i in range(-10,11):
        for j in range(-10,11):
            if i*i+j*j<=100:
                n+=1
                # disco parallelo alla tela (raggio 2,5), tangente al cilindro
                rx,rz=SOLE[0]-C[0],SOLE[1]-C[1]; r=math.hypot(rx,rz); tx,tz=-rz/r,rx/r
                q=(SOLE[0]+tx*i*.25,SOLE[1]+tz*i*.25,h+j*.25)
                v+= not coperto(a,q)
    return v/n
print('balcone in cima al nastro, sole a 4,2:',round(frazione((4.5,-6.0,5.2),4.2),2),' a 1,3:',round(frazione((4.5,-6.0,5.2),1.3),2))
prev=None
for k in range(0,42):
    x=7.0+k*0.12; z=3.2-(x-7.0)*(1.6/4.3); f=frazione((x,z,2.2),4.2)
    if prev is None or abs(f-prev)>0.24 or (f>0.99 and prev<=0.99): print('pedana x %.1f z %.1f visibile %.2f'%(x,z,f)); prev=f
print('D2 dal balcone coperta?',coperto((4.5,-6.0,5.2),(F['D2'][0][0],F['D2'][0][1],-1.0)),' D1:',coperto((4.5,-6.0,5.2),(F['D1'][0][0],F['D1'][0][1],-1.0)),'B:',coperto((4.5,-6.0,5.2),(27.3,-2.6,-1.1)),'A:',coperto((4.5,-6.0,5.2),(16.0,-3.1,-0.95)))
for n,p in (('S1',(35.3,19.0)),('S2',(33.0,21.8))):
    print(n,'verso il sole',round(math.degrees(math.atan2(SOLE[1]-p[1],SOLE[0]-p[0])),1),'coperto',coperto((p[0],p[1],0.2),(SOLE[0],SOLE[1],0.6)))
print('asse della gola S1-S2',round(math.degrees(math.atan2(19.0-21.8,35.3-33.0)),1))
# tratti a portata della mano sulla spiaggia: marcatori sul bordo delle pozze, dalla parte della strada
def dist(a,b): return math.hypot(a[0]-b[0],a[1]-b[1])
bassa=[q[1:3] for q in d['BASSA']]; alta=[q[1:3] for q in d['ALTA']]
def entro(st,reach):
    out={}
    for n in ('D1','D2'):
        c,r,_=F[n]; s=0
        for a,b in zip(st,st[1:]):
            L=dist(a,b); k=int(L/0.02)
            for j in range(k):
                q=(a[0]+(b[0]-a[0])*j/k,a[1]+(b[1]-a[1])*j/k)
                if dist(q,c)-r[0]<reach: s+=L/k
        out[n]=round(s,1)
    return out
print('spiaggia: metri entro 1,2 dal bordo',entro(bassa,1.2),'; cengia',entro(alta,1.2))
cu=[q[1:3] for q in d['CUBO']]
for n in ('A','B'):
    c,r,_=F[n]; s=0; m=9
    for a,b in zip(cu,cu[1:]):
        L=dist(a,b); k=int(L/0.02)
        for j in range(k):
            q=(a[0]+(b[0]-a[0])*j/k,a[1]+(b[1]-a[1])*j/k)
            # distanza dal bordo dell'ellisse (campionata)
            e=min(math.hypot(q[0]-c[0]-r[0]*math.cos(t),q[1]-c[1]-r[1]*math.sin(t)) for t in [i*0.1 for i in range(63)])
            m=min(m,e); s+= (L/k) if e<1.2 else 0
    print(n,'primo tratto: minimo dal bordo',round(m,2),'metri entro 1,2:',round(s,1))
print('salti (centro a centro):',[(a[0],b[0],round(dist(a[1:3],b[1:3]),1),round(b[3]-a[3],2)) for a,b in zip(d['CUBO'][4:],d['CUBO'][5:])],[(a[0],b[0],round(dist(a[1:3],b[1:3]),1),round(b[3]-a[3],2)) for a,b in zip(d['ALTA'],d['ALTA'][1:])])
