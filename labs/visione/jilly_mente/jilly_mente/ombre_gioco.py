import sys,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/jilly_mente')
from ombre_sala import *
base=np.concatenate(T); S=(-15,18.4); A=(-18.0,-1.0)
# (nome, centro x,z, misure x,y,z, rotazione): modelli che la sala ha gia', in scala
piani={
 'A 7 pezzi':[('paperella',(-14.4,15.7),(1.35,1.5,1.35),20),('lettino di fianco',(-16.6,13.0),(1.95,0.95,0.75),-25),('pallone',(-13.3,12.2),(1.3,1.3,1.3),0),
   ('orsacchiotto',(-17.6,10.2),(1.1,1.25,1.0),-30),('lettino di fianco',(-18.2,7.2),(1.95,0.95,0.75),-60),('pallone',(-18.2,4.0),(1.3,1.3,1.3),0),('paperella',(-18.3,0.9),(1.35,1.5,1.35),80)],
}
piani['B 9 pezzi']=piani['A 7 pezzi']+[('ciambelle impilate',(-15.2,10.0),(1.2,1.1,1.2),0),('lettino di fianco',(-18.6,-1.6),(1.95,0.95,0.75),80)]
for nome,pz in piani.items():
    tri=np.concatenate([base]+[box((c[0],0,c[1]),s,r) for _,c,s,r in pz])
    bl=blocchi+[(n,np.array([c[0]-max(s[0],s[2])/2,0,c[1]-max(s[0],s[2])/2]),np.array([c[0]+max(s[0],s[2])/2,s[1],c[1]+max(s[0],s[2])/2])) for n,c,s,r in pz]
    for h in (0.6,1.0,1.5,2.2,3.0):
        eye=(-12.5,h,2.0); X,Z,R=mappa(tri,eye,(0.95,0.55,0.15)); W=cammina(X,Z,bl); om=R[1]&(R[0]|R[2])
        X,Z,R2=mappa(tri,eye,(1.6,1.0,0.15)); om2=R2[1]&(R2[0]|R2[2])
        print(nome,'occhio a',h,'m | accovacciato: ombra %.1f%%, corsa scoperta %.1f m | in piedi: ombra %.1f%%, corsa %.1f m'%(100*om[W].mean(),strada(X,Z,W,om,S,A),100*om2[W].mean(),strada(X,Z,W,om2,S,A)))
        if h==1.5 and nome[0]=='B':
            for r in range(len(Z)-1,-1,-2): print('%6.1f '%Z[r]+''.join('#' if not W[r,c] else ('.' if not om[r,c] else ('O' if om2[r,c] else 'o')) for c in range(len(X)) if X[c]<-6))
