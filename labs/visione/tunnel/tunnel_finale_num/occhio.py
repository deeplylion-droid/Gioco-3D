from mare import *
import mare
mare.NAVE=None
# galleria bassa: chi guarda e' accovacciato (occhi a 0,95), la fessura va da 0,55 a 1,12 m, a 0,72 m di lato
def scena(apre,nome,lei=True,rosa=1.0,mira=V(1.0,-.02,.42),fov=78,t=1.0,pup=.30,largo=46.0,alto=23.0,dist=26.0,dl=13.5):
    pos=V(0,.95,0); d=cam(pos,pos+mira/np.linalg.norm(mira),fov); dx,dy,dz=d[...,0],d[...,1],d[...,2]; ox,oy,oz=pos
    c=np.zeros((H,W,3)); c=mare_fondo(d,ox,oz,t,0.0)*1.0; 
    # l'occhio: piano a x=dist, incurvato
    with np.errstate(all='ignore'):
        tt=dist/dx; ok=(dx>1e-3); z=oz+dz*tt-9.5; y=oy+dy*tt-1.5
    qx=np.where(ok,z/(largo/2),9); qy=np.where(ok,y/(alto/2),9); dd=np.where(ok,tt,1)
    ap=apre*.86; arco=ap*(1-np.abs(np.clip(qx,-1,1))**2.2); ins=ss(arco+.015,arco-.03,np.abs(qy+.04*qx))*(np.abs(qx)<1)
    pie=vn(qx*5.2,(np.abs(qy)-arco)*26+vn(qx*3.5,qy*2)*3); pelle=V(.0050,.0042,.0075)*(.30+1.0*pie)[...,None]
    pelle=pelle+V(.55,.10,.24)*(apre*np.exp(-np.maximum(np.abs(qy)-arco,0)*13)*.16)[...,None]
    pelle=pelle*np.exp(-np.maximum(np.hypot(qx*.8,qy*.8)-1,0)*2.2)[...,None]
    ex,ey=qx*(largo/alto)-.10,qy+.02; r=np.hypot(ex,ey); a=np.arctan2(ey,ex)
    fil=vn(a*22+40,r*3)*.6+vn(a*61+90,r*7)*.4; ir=mix(V(.95,.17,.38),V(.24,.03,.15),ss(pup,1.25,r))*(.35+1.2*fil)[...,None]
    ir=ir+V(1.0,.46,.60)*(np.exp(-np.abs(r-pup-.05)*20)*.55)[...,None]; ir=ir*(1-ss(1.15,1.45,r)*.9)[...,None]
    ir=mix(ir,V(.002,.001,.003),ss(pup+.02,pup-.02,r+.02*vn(a*7+20,a*0+1)))
    ir=ir*(.55+.45*ss(1.0,.2,np.abs(qy)/np.maximum(arco,.02)))[...,None]
    oc=mix(pelle,ir*.62,ins); ass=np.exp(-dd[...,None]*V(.030,.045,.040)); c=np.where(ok[...,None],oc*ass+c*.55,c)
    if lei:
        with np.errstate(all='ignore'): tl=dl/dx
        zz=oz+dz*tl-6.1; yy=oy+dy*tl+2.35
        cp,lc=lei_sagoma(np.where(ok,zz,99),np.where(ok,yy,99),True,t); col=V(1.0,.30,.55)*(.10*lc)[...,None]+V(.010,.007,.016)
        # il bordo acceso dal grande occhio dietro di lei
        c2,_=lei_sagoma(np.where(ok,zz*.965,99),np.where(ok,(yy-2.2)*.975+2.2,99),True,t); bordo=np.clip(cp-np.clip(c2,0,1),0,1); col=col+V(1.0,.32,.50)*(bordo*.30*apre)[...,None]
        c=mix(c,col,cp*ok)
    r2=h21(np.floor(np.arctan2(dx,dz)*70),np.floor(dy*70)); st=(r2>.985)*.012; c=c+st[...,None]*V(.7,.6,.7)*(1+4*apre)
    # la fessura: muro (piano x=0,72) da y 0 a 1,25 con la finestra 0,55-1,12; montanti ogni 3 m; soffitto e pavimento
    with np.errstate(all='ignore'):
        tw=.72/dx; yw=oy+dy*tw; zw=oz+dz*tw; tf=(0-oy)/dy; ts=(1.25-oy)/dy
    win=(dx>1e-3)&(yw>.55)&(yw<1.12)&(np.abs(frac((zw-.4)/3)-.5)*3>.075)
    par=np.zeros((H,W,3)); 
    muro=(dx>1e-3)&(yw>0)&(yw<1.25)&~win; g=.09; g1,g2=zw/g,yw/g; rr=h21(np.floor(g1),np.floor(g2)); fu=ss(.40,.47,np.maximum(np.abs(frac(g1)-.5),np.abs(frac(g2)-.5)))
    alb=mix(V(.010,.075,.095)*(.55+.7*rr)[...,None],V(.03,.028,.024),fu); bordo=ss(.10,0,np.minimum(np.abs(yw-.55),np.abs(yw-1.12)))
    par=np.where(muro[...,None],alb*(V(.10,.5,.62)*.010+V(1.0,.25,.45)*rosa*apre*.9*bordo[...,None]),par)
    pav=(dy<0)&((dx<=1e-3)|(yw<=0)); xf=ox+dx*tf; zf=oz+dz*tf; rg=vn(xf*9,zf*9)*.6+vn(xf*31,zf*31)*.4; lum=ss(-1.4,.72,xf)
    cost=ss(.045,.06,np.abs(frac((zf-.4)/3)-.5)); par=np.where(pav[...,None],V(.16,.145,.125)*(.45+.8*rg)[...,None]*(V(.10,.5,.62)*.010+V(1.0,.25,.45)*(rosa*apre*.32*lum*cost)[...,None]),par)
    sof=(dy>0)&((dx<=1e-3)|(yw>=1.25)); xs=ox+dx*ts; zs=oz+dz*ts; g1,g2=xs/g,zs/g; rr=h21(np.floor(g1),np.floor(g2)); fu=ss(.40,.47,np.maximum(np.abs(frac(g1)-.5),np.abs(frac(g2)-.5)))
    par=np.where(sof[...,None],mix(V(.010,.075,.095)*(.55+.7*rr)[...,None],V(.03,.028,.024),fu)*(V(.10,.5,.62)*.008+V(1.0,.25,.45)*(rosa*apre*.7*ss(-1.2,.72,xs))[...,None]),par)
    c=np.where(win[...,None],c,par); return salva(c,nome,~win)
scena(0.0,'occhio_0_chiuso.jpg',lei=False); scena(.22,'occhio_1_spiraglio.jpg',lei=False); scena(1.0,'occhio_2_lei_in_mezzo.jpg')
