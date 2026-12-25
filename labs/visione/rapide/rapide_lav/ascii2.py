import json, math
d=json.load(open('/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/pianta.json'))
C=d['C']; X0,X1,Z0,Z1=-1,47,-11,33
W=X1-X0+1; H=(Z1-Z0)//2+1
g=[[' ']*W for _ in range(H)]
def put(x,z,c,forte=True):
    i=int(round((z-Z0)/2)); j=int(round(x-X0))
    if 0<=i<H and 0<=j<W and (forte or g[i][j]==' '): g[i][j]=c
def line(pts,c):
    for a,b in zip(pts,pts[1:]):
        L=math.hypot(a[0]-b[0],a[1]-b[1]); n=max(2,int(L*3))
        for k in range(n+1):
            t=k/n; put(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,c,False)
# vulcano
for i in range(H):
    for j in range(W):
        x=X0+j; z=Z0+i*2; r=math.hypot(x-C[0],z-C[1])
        if r<6.2: g[i][j]='~'
        elif r<8.9: g[i][j]='^'
# cielo
for a in range(-58,206,1):
    put(C[0]+21.5*math.cos(math.radians(a)),C[1]+21.5*math.sin(math.radians(a)),'#')
for n,(c,r,p) in d['FONDE'].items():
    for i in range(H):
        for j in range(W):
            x=X0+j; z=Z0+i*2
            if ((x-c[0])/r[0])**2+((z-c[1])/r[1])**2<=1.05: g[i][j]='='
    put(c[0],c[1],n[-1] if n[0]=='D' else n)
for k in ('CUBO','ALTA','BASSA','GOLA'):
    line([q[1:3] for q in d[k]],'t' if k=='ALTA' else 'r' if k=='BASSA' else '.')
line([q[1:3] for q in d['RAFT']],'-')
line([(28,-8.8),(5.9,-8.8)],'<')
for n,c in d['PICC'].items(): put(c[0],c[1],'o')
put(*d['SOLE'],'O'); put(*d['agnellino'],'@')
for q,c in ((d['ALTA'][0],'F'),(d['GOLA'][0],'+'),(d['GOLA'][-1],'G')): put(q[1],q[2],c)
for x in range(7,12):
    for z in (-1,1,3): put(x,z,'P')
put(0,0,'E'); put(0,-7,'U'); put(1,-7,'b',True)
for x in range(1,6):
    for z in (-9,-7): put(x,z,'b')
for i in range(H):
    for j in range(W):
        if g[i][j]=='D': g[i][j]=' '
for i in range(H): print('%4d '%(Z0+i*2)+''.join(g[i]).rstrip())
print('     '+''.join(('%-10d'%x) for x in range(-1,47,10)))
