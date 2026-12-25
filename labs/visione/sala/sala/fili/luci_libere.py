import math
def bez(pp,n=60):
    out=[]
    for i in range(len(pp)-1):
        p0,p3=pp[i],pp[i+1]; a,b=pp[max(i-1,0)],pp[i+1]; c,d=pp[i],pp[min(i+2,len(pp)-1)]
        p1=[p0[k]+(b[k]-a[k])/6 for k in range(3)]; p2=[p3[k]-(d[k]-c[k])/6 for k in range(3)]
        for j in range(n):
            t=j/n; out.append([(1-t)**3*p0[k]+3*(1-t)**2*t*p1[k]+3*(1-t)*t*t*p2[k]+t**3*p3[k] for k in range(3)])
    out.append(list(pp[-1])); return out
A=bez([(20.0,8.6,-8.0),(15.0,8.5,-8.4),(10.0,8.2,-6.4),(5.6,7.7,-1.8),(1.6,7.1,1.9),(-3.4,6.4,3.3),(-7.8,5.5,2.7),(-10.9,4.5,1.0),(-12.6,3.5,-0.4)])
B=bez([(-20.0,8.9,10.8),(-18.2,8.6,9.6),(-17.2,7.9,6.5),(-17.0,7.1,2.5),(-17.0,6.2,-1.2),(-16.6,5.4,-4.0),(-15.7,4.6,-5.6),(-14.7,3.9,-6.6)])
L=lambda c:sum(math.dist(c[i],c[i+1]) for i in range(len(c)-1))
def dentro(x,z): return (-7<=x<=7 and -13<=z<=5) or (-16<=x<=-9 and -3<=z<=7) or (-14.8<=x<=-10.4 and -11.2<=z<=-6)
for n,c,r in (('A',A,.86),('B',B,.62)):
    m=min((p[1]-r,p) for p in c if not dentro(p[0],p[2]))
    pend=[math.degrees(math.atan2(c[i][1]-c[i+1][1],math.hypot(c[i][0]-c[i+1][0],c[i][2]-c[i+1][2]))) for i in range(len(c)-1)]
    print(n,'lunga %.1f m, luce minima sul cammino %.2f a %s, pendenza %.0f-%.0f gradi, sempre in discesa: %s'%(L(c),m[0],[round(q,1) for q in m[1]],min(pend),max(pend),min(pend)>=-0.01))
def dbox(p,lo,hi): return math.sqrt(sum(max(lo[k]-p[k],0,p[k]-hi[k])**2 for k in range(3)))
ost={'struttura+secchio':((-18.9,0,-23),(-9.8,8.3,-14.6)),'corsa portone':((19.6,0,-18.3),(20,5.2,-5.3)),'teli':((4.0,4.6,9.4),(6.6,8.1,9.8)),'insegna Jilly':((-20,4.1,4.4),(-19.7,5.3,6.3)),'pila scatole':((-20,0,14.5),(-14.5,10,20)),'condotta ovest':((-19.2,10.1,-24),(-18.4,10.8,20)),'lampada rossa_46':((-20,8.4,5.8),(-19.7,8.8,6.2)),'neon_10':((19.4,5.8,-7.7),(20,6.2,-6.3)),'travi':((-20,10.94,-24),(20,11.5,20)),'lei alla fossa':((-14.0,0,-9),(-12,1.9,-6.6)),'manifesto':((-20,.8,13.5),(-19.9,2,14.4))}
for n,(lo,hi) in ost.items(): print(f"{n:22s} A {min(dbox(p,lo,hi) for p in A)-.86:6.2f}  B {min(dbox(p,lo,hi) for p in B)-.62:6.2f}")
print('A-B',min(math.dist(a,b) for a in A[::3] for b in B[::3])-1.48)
SCIA=[(-0.62,0,12.33),(-1,0,12.75),(-1.8,0,13),(-2.8,0,12.95),(-3.6,0,12.7),(-4.6,0,12.55),(-6,0,12.5),(-7.5,0,12.55),(-9,0,12.5),(-10.5,0,12.45),(-12,0,12.5),(-13.5,0,12.45),(-15,0,12.4),(-16.3,0,12.2),(-17.4,0,11.7),(-18.2,0,10.8),(-18.3,0,9.25),(-18.3,0,7.8),(-18.3,0,6),(-18.3,0,4.3),(-18.3,0,2.9),(-18.3,0,1.3),(-18.3,0,-0.5),(-18.3,0,-2.3),(-18.3,0,-4.1),(-17.3,0,-4.9),(-16.3,0,-5.5),(-15.3,0,-5.95),(-14.7,0,-6.1)]
print('scia lunga',round(L(SCIA),1))
print('tubo B sopra la scia: distanza in pianta', round(min(math.hypot(p[0]+18.3,0) for p in B if p[2]<8),2),'..',round(max(math.hypot(p[0]+18.3,0) for p in B if -4<p[2]<8),2))
