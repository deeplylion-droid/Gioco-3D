# L'occhio cambia uscita: quanta ombra resta buona, e quanto bisogna spostarsi per tornare al buio
import sys,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/jilly_mente')
import ombre_sala as o
ALT=0.5
base=np.concatenate(o.T)
pz=[('paperella',(-14.4,15.7),(1.35,1.5,1.35),20),('lettino di fianco',(-16.6,13.0),(1.95,0.95,0.75),-25),('pallone',(-13.3,12.2),(1.3,1.3,1.3),0),
   ('orsacchiotto',(-17.6,10.2),(1.1,1.25,1.0),-30),('lettino di fianco',(-18.2,7.2),(1.95,0.95,0.75),-60),('pallone',(-18.2,4.0),(1.3,1.3,1.3),0),('paperella',(-18.3,0.9),(1.35,1.5,1.35),80)]
tri=np.concatenate([base]+[o.box((c[0],0,c[1]),s,r) for _,c,s,r in pz])
bl=o.blocchi+[(n,np.array([c[0]-max(s[0],s[2])/2,0,c[1]-max(s[0],s[2])/2]),np.array([c[0]+max(s[0],s[2])/2,s[1],c[1]+max(s[0],s[2])/2])) for n,c,s,r in pz]
usc=[(-11.4,2.0),(-13.6,2.0),(-12.5,4.6),(-12.5,-0.6)]
O=[]
for u in usc:
    X,Z,R=o.mappa(tri,(u[0],ALT,u[1]),(0.95,0.55,0.15),passo=0.3); O.append(R[1]&(R[0]|R[2]))
W=o.cammina(X,Z,bl); XX,ZZ=np.meshgrid(X,Z)
for i in range(4):
    for j in range(4):
        if i==j: continue
        a=O[i]&W; persi=a&~O[j]
        P=np.c_[XX[persi],ZZ[persi]]; Q=np.c_[XX[O[j]&W],ZZ[O[j]&W]]
        d=np.array([np.hypot(*(Q-p).T).min() for p in P]) if len(P) else np.array([0])
        print(f"da uscita {i} a {j}: ombra {100*O[i][W].mean():.0f}% -> resta al buio {100*(a&O[j]).sum()/a.sum():.0f}%; chi resta scoperto deve spostarsi in media {d.mean():.1f} m, al massimo {d.max():.1f} m")
tut=O[0]&O[1]&O[2]&O[3]; print('ombra buona da tutte e quattro: %.1f%% del pavimento'%(100*tut[W].mean()))
print('strada: corsa scoperta piu lunga per uscita', [round(o.strada(X,Z,W,O[i],(-15,18.4),(-18,-1.0),passo=0.3),1) for i in range(4)])
