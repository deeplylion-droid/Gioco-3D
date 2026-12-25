# Quanto cade in piu' il nastro a 60 Hz rispetto alla parabola esatta, con lo stesso schema di water_stream.gd, e con quello corretto.
import math
G=9.8; DT=1/60
def mira(p,b,v,g):
    d=[b[i]-p[i] for i in range(3)]; x=math.hypot(d[0],d[2])
    disc=v**4-g*(g*x*x+2*d[1]*v*v)
    if x<0.05 or disc<0:
        n=math.sqrt(sum(c*c for c in d)); return [c/n for c in d]
    t=(v*v-math.sqrt(disc))/(g*x); q=[d[0]/x,t,d[2]/x]; n=math.sqrt(sum(c*c for c in q)); return [c/n for c in q]
def seg(b,q,q2):
    ab=[q2[i]-q[i] for i in range(3)]; ap=[b[i]-q[i] for i in range(3)]
    l=sum(c*c for c in ab); t=max(0,min(1,sum(ab[i]*ap[i] for i in range(3))/l)) if l>0 else 0
    return math.dist(b,[q[i]+ab[i]*t for i in range(3)])
def volo(p,v0,b,esatto,max_age):
    q=[p[0]+v0[0]*DT,p[1]+v0[1]*DT-0.5*G*DT*DT,p[2]+v0[2]*DT]
    v=[v0[0],v0[1]-G*DT,v0[2]]; eta=DT; best=seg(b,p,q)
    while eta<max_age:
        if esatto:
            q2=[q[0]+v[0]*DT,q[1]+v[1]*DT-0.5*G*DT*DT,q[2]+v[2]*DT]; v[1]-=G*DT
        else:
            v[1]-=G*DT; q2=[q[k]+v[k]*DT for k in range(3)]
        best=min(best,seg(b,q,q2)); q=q2; eta+=DT
    return best
for v in (20,27,34):
    print("velocita",v)
    for z in (3,5,8,10,13.5,15,18,20):
        r=[]
        for es in (False,True):
            m=0
            for b in (-20,0,20):
                a=math.radians(b); c,s=math.cos(a),math.sin(a)
                rot=lambda u:[u[0],u[1]*c-u[2]*s,u[1]*s+u[2]*c]
                f=rot([0,0,-1]); bers=[0,1.6+f[1]*z,f[2]*z]; k=rot([0.24,-0.3,-1.15]); p=[k[0],1.6+k[1],k[2]]
                d=mira(p,bers,v,G); m=max(m,volo(p,[e*v for e in d],bers,es,1.5))
            r.append(m)
        print("  %.1f m: passo di oggi %.1f cm, passo esatto %.2f cm"%(z,r[0]*100,r[1]*100))
