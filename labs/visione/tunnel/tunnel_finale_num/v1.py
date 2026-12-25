from mare import *
import mare
import sys
# tubo dritto lungo z=s; u=x a destra. ramo 1, s 38; a destra (ovest) la nave, a sinistra il mare aperto
P=6.3; IM=4.18; CH=7.58
mare.NAVE=(31.0,25.0,16.0)
def scena(pos,mira,fov,lampo,nome,lei=True,solo_mosaico=False,t=2.0):
    d=cam(pos,mira,fov); ox,oy,oz=pos; dx,dy,dz=d[...,0],d[...,1],d[...,2]
    INF=1e9; T=np.full((H,W),INF); K=np.zeros((H,W),int); # 1 banchina 2 acqua 3 parete canale 4 muro/volta
    def metti(t_,ok,k):
        nonlocal T,K; m=ok&(t_>1e-3)&(t_<T); T=np.where(m,t_,T); K=np.where(m,k,K)
    with np.errstate(all='ignore'):
        t1=(0-oy)/dy; x=ox+dx*t1; metti(t1,(np.abs(x)>3.7)&(np.abs(x)<P),1)
        t2=(-.42-oy)/dy; x=ox+dx*t2; metti(t2,np.abs(x)<=3.7,2)
        for l in(-1,1):
            t3=(3.7*l-ox)/dx; y=oy+dy*t3; metti(t3,(y<0)&(y>-.42),3)
            t4=(P*l-ox)/dx; y=oy+dy*t4; metti(t4,(y>=0)&(y<=IM),4)
        a=(dx/P)**2+(dy/(CH-IM))**2; b=2*(ox*dx/P**2+(oy-IM)*dy/(CH-IM)**2); c=(ox/P)**2+((oy-IM)/(CH-IM))**2-1
        D=b*b-4*a*c; tv=(-b+np.sqrt(np.maximum(D,0)))/(2*a); y=oy+dy*tv; metti(tv,(D>0)&(y>IM),4)
    X=ox+dx*T; Y=oy+dy*T; Z=oz+dz*T; Z=np.where(T>1e8,0,Z)
    # normali verso l'interno
    N=np.zeros((H,W,3)); N[K==1]=V(0,1,0); N[K==2]=V(0,1,0); N[K==3]=0; N[...,0]=np.where(K==3,-np.sign(X),N[...,0])
    nx=np.where(Y>IM,-X/P**2,-np.sign(X)); ny=np.where(Y>IM,-(Y-IM)/(CH-IM)**2,0); nn=np.hypot(nx,ny)+1e-9
    N[...,0]=np.where(K==4,nx/nn,N[...,0]); N[...,1]=np.where(K==4,ny/nn,N[...,1])
    # fuori: scafo (superellisse), un ramo parallelo, lei, neve
    def fuori(o,dd):
        r=mare_fondo(dd,o[0],o[2],t,lampo); az=np.arctan2(dd[...,0],dd[...,2]); dorso=-.16+.10*np.cos(az*1.3+.7)+.02*vn(az*9,az*0+3)
        r=r*(1-.88*ss(dorso+.02,dorso-.05,dd[...,1]))[...,None]
        # scafo: centro u=31 (a destra), mezza larghezza 25, fondo a y=16 sopra il piano (-14), fianco fino a y 40
        best=np.full((H,W),INF); 
        ts=np.linspace(4,95,150); prima=None
        for tt in ts:
            xx=(o[0]+dd[...,0]*tt-31)/25; yy=(40-(o[1]+dd[...,1]*tt))/24
            f=np.abs(xx)**2.8+np.abs(np.clip(yy,0,9))**2.8; dentro=(f<1)&(yy>0)
            best=np.where(dentro&(best>1e8),tt,best)
        m=best<1e8; bx=o[0]+dd[...,0]*best; by=o[1]+dd[...,1]*best; bz=o[2]+dd[...,2]*best
        bx,by,bz=[np.where(m,q,0) for q in(bx,by,bz)]
        xx=(bx-31)/25; yy=(40-by)/24; gx=np.sign(xx)*np.abs(xx)**1.8/25; gy=-np.abs(yy)**1.8/24; g=np.hypot(gx,gy)+1e-9; gx/=g; gy/=g
        alto=.5+.5*gy; lu=V(.0010,.0030,.0038)[None,None]*(1+5*lampo)+V(.0045,.026,.034)*(np.clip(-gx,0,1)**1.5)[...,None]*(1+9*lampo)
        mac=vn(bz*.35+by*.3,bx*.35)*.6+vn(bz*1.7,bx*1.7+by)*.4; q1=np.abs(frac(bz*.22)-.5); q2=np.abs(frac(bx*.42+by*.42)-.5); gi=ss(.485,.498,np.maximum(q1,q2))
        alb=V(.42,.40,.38)*(.45+.9*mac)[...,None]*(1-.75*gi)[...,None]; cc=alb*lu*3
        qx,qy=bz/4,(by-17.0)/3.2; ix,iy=np.floor(qx),np.floor(qy); fx,fy=(frac(qx)-.5)*4,(frac(qy)-.5)*3.2
        ve=ss(.42,.36,np.hypot(fx,fy))*(h21(ix+7,iy+7)>.62)*(np.abs(gy)<.80); cc=cc+(ve[...,None]*V(1.6,.95,.42)*.9)
        cc=vela(cc,np.where(m,best,1),dd,o[0],o[2],t,lampo,.45); r=np.where(m[...,None],cc,r)
        if lei:
            # lei nuota di profilo a 11 m dall'asse, a destra; piano verticale u=10,6
            tl=(8.8-o[0])/dd[...,0]; ok=(dd[...,0]>1e-3)&(tl>0)&(tl<best); zz=o[2]+dd[...,2]*tl; yy2=o[1]+dd[...,1]*tl
            ang=.50; lx=(zz-6.6); ly=(yy2-1.9); rx=lx*np.cos(ang)-ly*np.sin(ang)*1.0; ry=lx*np.sin(ang)+ly*np.cos(ang)
            cp,lc=lei_sagoma(np.where(ok,rx,99),np.where(ok,ry+2.0,99),False,t); cp=cp*ok; 
            col=V(1.0,.30,.55)*(.33*lc)[...,None]+V(.42,.36,.75)*.022; col=vela(col,np.where(ok,tl,1),dd,o[0],o[2],t,lampo,.6); r=mix(r,col,cp)
            gl=np.exp(-((lx-.6)**2+(ly-1.2)**2)/9.0)*ok; r=r+V(1.0,.28,.5)[None,None]*(gl*.011)[...,None]
        for j,(dist,den,br) in enumerate([(3.0,5.0,.10),(6.5,8.0,.07),(12.0,14.0,.05)]):
            u=np.arctan2(dd[...,0],dd[...,2])*den*3; v=dd[...,1]*den*3; iu,iv=np.floor(u),np.floor(v); hh=h21(iu+j*17,iv+3); st=(hh>.90)*ss(.10,.02,np.hypot(frac(u)-.3-.4*h21(iu,iv),frac(v)-.3-.4*h21(iv,iu)))
            r=r+(st*br*.22)[...,None]*V(.35,.6,.65)
        return r
    # luci di dentro: le lampade di oggi, al 20% e al 40%
    lamps=[(5.8,3.0,1.0),(-5.8,3.0,10.0),(5.8,3.0,19.0),(-5.8,3.0,28.0),(5.8,3.0,37.0)]
    alb=np.zeros((H,W,3)); luc=np.zeros((H,W))
    def mosa(a,b):
        g1,g2=a/.09,b/.09; r=h21(np.floor(g1),np.floor(g2)); fu=ss(.40,.47,np.maximum(np.abs(frac(g1)-.5),np.abs(frac(g2)-.5))); return mix((V(.010,.075,.095)*(.55+.7*r)[...,None]),V(.03,.028,.024),fu),.55*(1-fu)+.08*fu
    amo,lmo=mosa(Z,Y); g1,g2=X/.6,Z/.6; fu=ss(.485,.495,np.maximum(np.abs(frac(g1)-.5),np.abs(frac(g2)-.5))); r=vn(X*9,Z*9)*.6+vn(X*31,Z*31)*.4
    agr=V(.16,.145,.125)*((.45+.8*r)*(1-.7*fu))[...,None]; lgr=.55*ss(.35,.7,vn(X*1.1,Z*1.1))
    alb=np.where((K==1)[...,None],agr,amo); luc=np.where(K==1,lgr,lmo)
    s1=np.cos(X*1.4+t)*.03+np.cos((X+Z)*4.1+t*2)*.02+np.cos(X*9+Z*3)*.012; s2=np.cos(Z*1.7-t)*.03+np.cos((X+Z)*4.1+t*2)*.02+np.cos(Z*8-X*2)*.012
    Nw=np.stack([-s1,np.ones_like(s1),-s2],-1); Nw/=np.linalg.norm(Nw,axis=-1,keepdims=True); N=np.where((K==2)[...,None],Nw,N); alb=np.where((K==2)[...,None],V(.002,.014,.017),alb); luc=np.where(K==2,1.0,luc)
    v=-d; blu=0.0 if solo_mosaico else 1.0
    c=np.zeros((H,W,3))
    for(lx,ly,lz) in lamps:
        l=np.stack([lx-X,ly-Y,lz-Z],-1); dd=np.linalg.norm(l,axis=-1); l=l/np.maximum(dd,1e-3)[...,None]; at=np.clip(1-dd/12,0,1)**1.3/(1+.35*dd*dd)
        df=np.maximum((N*l).sum(-1),0); h=l+v; h/=np.linalg.norm(h,axis=-1,keepdims=True); sp=np.maximum((N*h).sum(-1),0)**90*luc*3
        c+=V(1,.76,.5)*.32*at[...,None]*(alb*(df*9)[...,None]+(sp*.9)[...,None])
    c+=alb*V(.10,.50,.62)*.016*blu*(.35+.65*np.maximum(N[...,1],0))[...,None]
    ndv=np.clip((N*v).sum(-1),0,1); R=2*ndv[...,None]*N-v; fr=.03+.97*(1-ndv)**5; cost=ss(.42,.46,np.abs(frac((Z+X*.35)/3)-.5))
    c+=mare_fondo(R,X,Z,t,lampo)*(fr*luc*2.2*blu*(1-.8*cost))[...,None]
    om=1-.85*ss(.40,.45,np.abs(frac((Z+(Y+8)*.30+X*.25)/3)-.5)); sole=V(.45,.85,-.25); sole/=np.linalg.norm(sole)
    c+=alb*V(.45,.80,.95)*(lampo*.38*blu*np.maximum((N*sole).sum(-1),0)*om)[...,None]
    dentro=np.ones((H,W),bool)
    if not solo_mosaico:
        vetro=(K==4)&(Y>.8); q=np.abs(frac(Z/3+.5)-.5)*3; larg=.09+.13*np.abs(dz)/np.maximum(np.abs((d*N).sum(-1)),.12)*.5
        costola=vetro&(q<np.minimum(larg,.55)); th=np.arctan2(Y-IM,np.abs(X)); corr=vetro&((np.abs(Y-.83)<.05)|(np.abs(Y-IM)<.05)|((Y>IM)&(np.minimum(np.abs(th-.85),np.abs(th-1.57))*5<.06)))
        fe=costola|corr
        of=fuori(pos,d); f=(1-ndv)**3; al=ss(1.4,0,(Y-.8)+(vn(Z*1.4,X*1.4)-.5)*1.6); vl=vn(Z*.9+X*.9,Y*.18)*.5+vn(Z*3.1+X*3.1,Y*.5)*.5; spo=.05+.10*ss(.45,.8,vl)
        ga=mix(V(.0010,.0030,.0036),V(.0016,.0034,.0015),al)+V(.012,.030,.036)*lampo*(f*.8+.10)[...,None]; aa=np.clip(spo+al*.75+f*.35,0,.93); g=mix(of,ga,aa)
        fc=V(.045,.05,.052)*(.6+.8*vn(Y*5,Z*5))[...,None]*(V(.10,.50,.62)*.008+V(.45,.8,.95)*lampo*.06)
        for(lx,ly,lz) in lamps:
            dd=np.sqrt((lx-X)**2+(ly-Y)**2+(lz-Z)**2); fc=fc+(V(1,.76,.5)*.32*V(.045,.05,.052)*9)*(np.clip(1-dd/12,0,1)**1.3/(1+.35*dd*dd))[...,None]
        c=np.where((vetro&~fe)[...,None],g,c); c=np.where((vetro&fe)[...,None],fc,c); dentro=~(vetro&~fe)
    return salva(c,nome,dentro)
pos=V(-4.7,1.62,0.0)
scena(pos,V(6.0,4.0,15.0),78,0.0,'oggi_mosaico.jpg',lei=False,solo_mosaico=True)
scena(pos,V(6.0,4.0,15.0),78,0.0,'v1_calma.jpg')
scena(pos,V(6.0,4.0,15.0),78,1.0,'v1_lampo.jpg')
