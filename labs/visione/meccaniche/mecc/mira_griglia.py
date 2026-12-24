# Rifa' in Python la griglia di lampada.gd, con un volo lungo quanto serve, per capire da dove viene l'errore di 0,455 m.
import math
G=9.8
def mira(p,b,v,g):
    dx,dy,dz=(b[i]-p[i] for i in range(3))
    x=math.hypot(dx,dz)
    disc=v**4-g*(g*x*x+2*dy*v*v)
    if x<0.05 or disc<0:
        n=math.sqrt(dx*dx+dy*dy+dz*dz); return (dx/n,dy/n,dz/n),False,disc
    t=(v*v-math.sqrt(disc))/(g*x)
    d=(dx/x,t,dz/x); n=math.sqrt(sum(c*c for c in d)); return tuple(c/n for c in d),True,disc
def seg(b,q,q2):
    ab=[q2[i]-q[i] for i in range(3)]; ap=[b[i]-q[i] for i in range(3)]
    l=sum(c*c for c in ab); t=max(0,min(1,sum(ab[i]*ap[i] for i in range(3))/l)) if l>0 else 0
    return math.dist(b,[q[i]+ab[i]*t for i in range(3)])
def errore(p,w,b,g,dt,passi):
    best=1e9; q=list(p); w=list(w); quando=0
    for i in range(passi):
        q2=[q[k]+w[k]*dt for k in range(3)]
        w[1]-=g*dt
        e=seg(b,q,q2)
        if e<best: best=e; quando=i*dt
        q=q2
    return best,quando
def rot(b,v):
    c,s=math.cos(b),math.sin(b)
    return (v[0],v[1]*c-v[2]*s,v[1]*s+v[2]*c)
righe=[]
for z in [1.5,3,5,8,10,12,13.5,15,18,20]:
    for b in [-80,-60,-30,0,30,60]:
        for v in [20,27,34]:
            r=math.radians(b)
            f=rot(r,(0,0,-1)); bers=(0,1.6+f[1]*z,f[2]*z)
            m=rot(r,(0.24,-0.3,-1.15)); p=(m[0],1.6+m[1],m[2])
            d,ok,disc=mira(p,bers,v,G)
            w=[c*v for c in d]
            corto=errore(p,w,bers,G,1/2000,2600)
            lungo=errore(p,w,bers,G,1/2000,6000)
            righe.append((corto[0],lungo[0],lungo[1],z,b,v,ok))
righe.sort(reverse=True)
print("errore con volo di 1,3 s | con volo di 3 s | quando arriva | distanza inclinazione velocita raggiungibile")
for r in righe[:8]: print("%.4f | %.4f | %.2f s | %g m %g gradi %g m/s %s"%r)
print("massimo con 3 s:", max(r[1] for r in righe))
print("massimo entro -80..+30:", max(r[1] for r in righe if r[4]<=30))
print("irraggiungibili:", [(r[3],r[4],r[5]) for r in righe if not r[6]])
