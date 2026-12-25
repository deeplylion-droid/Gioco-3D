# Dove mettere le torce finte perche' ogni pozza da cui lei esce ne specchi due, viste dalla strada (richiesta di acqua, 3.1)
import math, json
d=json.load(open('/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/pianta.json'))
F=d['FONDE']; C=d['C']
def pts(seq,passo=0.4):
    out=[]
    for a,b in zip(seq,seq[1:]):
        L=math.hypot(a[1]-b[1],a[2]-b[2]); n=max(1,int(L/passo))
        for j in range(n):
            t=j/n; out.append((a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t))
    return out
def quota(strada,p,torcia):
    c,r,pelo=F[p]; n=0; ok=0
    for x,z,y in strada:
        if math.hypot(x-c[0],z-c[1])>9: continue
        e=y+1.6-pelo; s=torcia[2]-pelo; t=e/(e+s); q=(x+(torcia[0]-x)*t, z+(torcia[1]-z)*t); n+=1
        ok+= ((q[0]-c[0])/r[0])**2+((q[1]-c[1])/r[1])**2 < 0.9
    return ok/max(n,1), n
cubo=pts(d['CUBO'][4:]); alta=pts(d['ALTA']); bassa=pts(d['BASSA'])
print('A, torce a nord', [round(quota(cubo,'A',(x,-6.9,1.6))[0],2) for x in (15.5,16.5,17.5,18.5,19.5)])
print('B da R4-R5', [((x,z),round(quota(pts(d['CUBO'][8:]),'B',(x,z,1.6))[0],2)) for x,z in ((32.6,-2.4),(32.9,1.4),(31.5,-5.5))])
best={}
for nome,st in (('alta',alta),('bassa',bassa)):
    for p in ('D1','D2'):
        res=[]
        for ix in range(28,46):
            for iz in range(-4,24):
                q=(float(ix),float(iz),1.4)
                rc=math.hypot(q[0]-C[0],q[1]-C[1])
                if rc>20.8 or rc<9.5: continue
                if min(math.hypot(q[0]-x,q[1]-z) for x,z,_ in alta+bassa)<1.6: continue
                if math.hypot(q[0]-F[p][0][0],q[1]-F[p][0][1])<2.6: continue
                res.append((round(quota(st,p,q)[0],2),q[:2]))
        res.sort(reverse=True); print(nome,p,res[:4])
# una torcia sola che va bene per tutte e due le strade
for p in ('D1','D2'):
    res=[]
    for ix in range(56,92):
        for iz in range(-8,48):
            q=(ix/2,iz/2,1.4); rc=math.hypot(q[0]-C[0],q[1]-C[1])
            if rc>20.8 or rc<9.5: continue
            if min(math.hypot(q[0]-x,q[1]-z) for x,z,_ in alta+bassa)<1.6: continue
            if math.hypot(q[0]-F[p][0][0],q[1]-F[p][0][1])<2.6: continue
            a=quota(alta,p,q)[0]; b=quota(bassa,p,q)[0]; res.append((round(min(a,b),2),round(a,2),round(b,2),q[:2]))
    res.sort(reverse=True); print('insieme',p,res[:4])
