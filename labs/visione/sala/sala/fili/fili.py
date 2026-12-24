import math
from PIL import Image, ImageDraw
W,H=640,360
Rs=(169+30.25)/11; YC=18-Rs
def sub(a,b): return [a[i]-b[i] for i in range(3)]
def dot(a,b): return sum(a[i]*b[i] for i in range(3))
def cross(a,b): return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
def nrm(a):
    l=math.sqrt(dot(a,a)); return [x/l for x in a]
class Cam:
    def __init__(s,eye,mira,fov=62):
        s.e=eye; s.f=nrm(sub(mira,eye)); s.r=nrm(cross(s.f,[0,1,0])); s.u=cross(s.r,s.f); s.k=H/2/math.tan(math.radians(fov/2))
    def p(s,q):
        d=sub(q,s.e); z=dot(d,s.f)
        if z<0.15: return None
        return (W/2+dot(d,s.r)/z*s.k, H/2-dot(d,s.u)/z*s.k, z)
def bez(pp,n=24):
    out=[]
    for i in range(len(pp)-1):
        p0,p3=pp[i],pp[i+1]; a,b=pp[max(i-1,0)],pp[i+1]; c,d=pp[i],pp[min(i+2,len(pp)-1)]
        p1=[p0[k]+(b[k]-a[k])/6 for k in range(3)]; p2=[p3[k]-(d[k]-c[k])/6 for k in range(3)]
        for j in range(n):
            t=j/n; out.append([(1-t)**3*p0[k]+3*(1-t)**2*t*p1[k]+3*(1-t)*t*t*p2[k]+t**3*p3[k] for k in range(3)])
    out.append(list(pp[-1])); return out
A=bez([(20.0,8.6,-8.0),(15.0,8.5,-8.4),(10.0,8.2,-6.4),(5.6,7.7,-1.8),(1.6,7.1,1.9),(-3.4,6.4,3.3),(-7.8,5.5,2.7),(-10.9,4.5,1.0),(-12.6,3.5,-0.4)])
B=bez([(-20.0,8.9,10.8),(-18.2,8.6,9.6),(-17.2,7.9,6.5),(-17.0,7.1,2.5),(-17.0,6.2,-1.2),(-16.6,5.4,-4.0),(-15.7,4.6,-5.6),(-14.7,3.9,-6.6)])
SCIA=[(-0.62,0,12.33),(-1.8,0,13),(-3.6,0,12.7),(-6,0,12.5),(-9,0,12.5),(-12,0,12.5),(-15,0,12.4),(-17.4,0,11.7),(-18.3,0,9.25),(-18.3,0,6),(-18.3,0,2.9),(-18.3,0,-0.5),(-18.3,0,-4.1),(-16.3,0,-5.5),(-14.7,0,-6.1)]
def seg(d,c,a,b,col,w=1):
    n=12; pr=None
    for i in range(n+1):
        t=i/n; q=c.p([a[k]+(b[k]-a[k])*t for k in range(3)])
        if q and pr: d.line([pr[0],pr[1],q[0],q[1]],fill=col,width=w)
        pr=q
def poli(d,c,pts,col,w=1,chiuso=False):
    if chiuso: pts=pts+[pts[0]]
    for a,b in zip(pts,pts[1:]): seg(d,c,a,b,col,w)
def box(d,c,lo,hi,col,w=1):
    P=[[x,y,z] for x in (lo[0],hi[0]) for y in (lo[1],hi[1]) for z in (lo[2],hi[2])]
    for i in range(8):
        for j in range(i+1,8):
            if sum(P[i][k]!=P[j][k] for k in range(3))==1: seg(d,c,P[i],P[j],col,w)
def tubo(d,c,pts,r,col):
    for i in range(0,len(pts),3):
        a=pts[max(i-1,0)]; b=pts[min(i+1,len(pts)-1)]; t=nrm(sub(b,a)); up=nrm([0-t[0]*t[1],1-t[1]*t[1],0-t[2]*t[1]]); rr=cross(t,up)
        ring=[[pts[i][k]+r*(up[k]*math.cos(x)+rr[k]*math.sin(x)) for k in range(3)] for x in [2*math.pi*j/16 for j in range(17)]]
        q=[c.p(v) for v in ring]
        if all(q): d.polygon([(v[0],v[1]) for v in q],outline=col,fill=(26,16,24))
def scena(nome,eye,mira,buio):
    c=Cam(eye,mira); im=Image.new('RGB',(W,H),(10,12,16)); d=ImageDraw.Draw(im)
    # muri
    box(d,c,(-20,0,-24),(20,11.5,20),(60,64,60)); 
    for y in (2.2,): poli(d,c,[(-20,y,-24),(20,y,-24),(20,y,20),(-20,y,20)],(40,44,42),1,True)
    # cupola
    phi0=math.asin(13/Rs); po=math.asin(1.3/Rs); col=(220,90,160) if buio else (90,110,140)
    P=lambda ph,th:(Rs*math.sin(ph)*math.cos(th),YC+Rs*math.cos(ph),-5+Rs*math.sin(ph)*math.sin(th))
    for k in range(32): poli(d,c,[P(phi0-(phi0-po)*i/10,2*math.pi*k/32) for i in range(11)],col)
    for j in range(0,7): poli(d,c,[P(phi0*(1-j/7),2*math.pi*i/64) for i in range(64)],col,1,True)
    poli(d,c,[(13*math.cos(2*math.pi*i/64),11.5,-5+13*math.sin(2*math.pi*i/64)) for i in range(64)],(120,130,130),2,True)
    # vasche
    for lo,hi in (((-7,-.1,-13),(7,-.1,5)),((-16,-.2,-3),(-9,-.2,7))): poli(d,c,[(lo[0],lo[1],lo[2]),(hi[0],lo[1],lo[2]),(hi[0],lo[1],hi[2]),(lo[0],lo[1],hi[2])],(70,150,170),2,True)
    if not buio: box(d,c,(-7,-2.25,-4.3),(7,-0.1,5),(40,80,95))
    poli(d,c,[(-14.8,.45,-8),(-14.8,.45,-7),(-13.8,.45,-6),(-12.3,.45,-6),(-12.3,.45,-8)],(170,170,170),2,True)
    box(d,c,(-3,0,7.75),(3,1,12.25),(190,190,180))
    box(d,c,(-18.6,0,-22.6),(-13.2,7.4,-17.2),(70,80,160)); box(d,c,(-15.4,6.3,-22.2),(-13.4,7.9,-20.2),(200,60,50))
    for x in (-5.3,5.3): box(d,c,(x-1.2,4.6,9.55),(x+1.2,8,9.65),(70,90,60))
    tubo(d,c,B,.62,(80,120,220)); tubo(d,c,A,.86,(220,70,60))
    for x,co in ((16.9,(240,180,40)),(5.7,(60,90,255))): box(d,c,(x-1.1,2.1,-23.4),(x+1.1,5.7,-21.2),co,2)
    box(d,c,(19.7,0,-18.15),(19.95,5,-11.85),(230,170,60),2)
    # colonne di pioggia
    if True:
        for x,z,y in ((1.0,5.6,14.5),(-6.8,3.2,14.5),(1.0,-15.6,14.5)):
            for o in (-.8,0,.8): seg(d,c,(x+o,0,z),(x+o,y,z),(120,150,190))
    if not buio:
        q=c.p((0,2.3,12.0)); 
        if q: r=0.6/q[2]*c.k; d.ellipse([q[0]-r,q[1]-r,q[0]+r,q[1]+r],outline=(255,150,190),width=3)
        seg(d,c,(2.8,0,13.2),(2.8,4.7,13.2),(200,160,90),2); seg(d,c,(2.8,4.7,13.2),(1.6,4.5,13.2),(200,160,90),2)
    else:
        poli(d,c,SCIA,(255,90,190),2)
        # la fila
        L=[0]
        for a,b in zip(SCIA,SCIA[1:]): L.append(L[-1]+math.dist(a,b))
        for i in range(14):
            s=6+i*2.35
            for j in range(len(L)-1):
                if L[j]<=s<L[j+1]:
                    t=(s-L[j])/(L[j+1]-L[j]); p=[SCIA[j][k]+(SCIA[j+1][k]-SCIA[j][k])*t for k in range(3)]; box(d,c,(p[0]-.35,0,p[2]-.35),(p[0]+.35,.7,p[2]+.35),(250,220,120))
        q=c.p((-13.0,1.6,-7.8))
        if q: r=0.7/q[2]*c.k; d.ellipse([q[0]-r,q[1]-r,q[0]+r,q[1]+r],outline=(255,150,190),width=3)
    d.text((8,6),nome,fill=(255,255,0)); return im
V=[('C1 soglia',(0,1.6,19.0),(0,3.0,0),False),('C2 dal fondo',(0.6,-0.65,-2.0),(-1.5,3.2,10),False),('C3 serranda',(-15,1.6,18.2),(-5.5,3.6,0),True),('C4 ti passa sopra',(-18.2,1.6,9.5),(-14.5,3.2,-6),True),('C5 fossa',(-17.8,1.6,-0.6),(-13.4,2.6,-8.5),True),('C6 vetrate',(3.0,1.6,-13.8),(14.5,2.8,-19.5),True)]
o=Image.new('RGB',(W*2,H*3))
for i,v in enumerate(V): o.paste(scena(*v),((i%2)*W,(i//2)*H))
o.save('/tmp/claude-0/s/039842774802/scratchpad/sala/fili/cartoline.png')
