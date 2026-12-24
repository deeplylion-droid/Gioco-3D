import sys,numpy as np,heapq
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from glb_leggi import triangoli
B='/home/user/Gioco-3D/godot/assets/ambiente/'
T=[];blocchi=[]
def agg(p,f=lambda n:n.endswith('convcolonly'),off=(0,0,0)):
    _,o=triangoli(B+p)
    for n,m,t in o:
        if f(n):
            t=t+np.array(off); T.append(t); a=t.reshape(-1,3); blocchi.append((n,a.min(0),a.max(0)))
agg('sala/sala_oggetti.glb'); agg('sala/sala_area_bimbi.glb'); agg('angoli_sala/angolo_scatoloni.gltf',off=(-19.85,0,19.85))
agg('sala/sala_vasca_centrale.glb',lambda n:n.endswith('convcolonly') and 'cordone' not in n)
def box(c,s,rot=0):
    x,y,z=[v/2 for v in s]; P=np.array([[i,j,k] for i in(-x,x) for j in(-y,y) for k in(-z,z)])
    a=np.radians(rot); R=np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); P=P@R.T+np.array(c)+np.array([0,y,0])
    F=[(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]
    return P[np.array(F)]
def coperto(eye,P,tri):
    # P (n,3) -> vero se il segmento occhio-P e' tagliato
    o=np.array(eye); D=P-o; out=np.zeros(len(P),bool)
    v0=tri[:,0];e1=tri[:,1]-v0;e2=tri[:,2]-v0; s=o-v0; q=np.cross(s,e1)
    for i in range(0,len(P),2000):
        d=D[i:i+2000][:,None,:]; h=np.cross(d,e2[None]); a=(e1[None]*h).sum(-1); a=np.where(abs(a)<1e-9,1e-9,a)
        u=(s[None]*h).sum(-1)/a; v=(d*q[None]).sum(-1)/a; t=(e2*q).sum(-1)[None]/a
        out[i:i+2000]=((u>=0)&(v>=0)&(u+v<=1)&(t>1e-3)&(t<0.995)).any(1)
    return out
def mappa(tri,eye,alt,passo=0.25,x=(-19.6,-4),z=(-5,19.4)):
    X=np.arange(x[0],x[1],passo);Z=np.arange(z[0],z[1],passo); G=np.array([[a,b] for b in Z for a in X])
    r=[coperto(eye,np.c_[G[:,0],np.full(len(G),y),G[:,1]],tri) for y in alt]
    return X,Z,np.array(r).reshape(len(alt),len(Z),len(X))
def cammina(X,Z,bl):
    W=np.ones((len(Z),len(X)),bool)
    for n,a,b in bl:
        if a[1]<0.9 and b[1]>0.25:
            W&=~((X[None]>a[0]-0.3)&(X[None]<b[0]+0.3)&(Z[:,None]>a[2]-0.3)&(Z[:,None]<b[2]+0.3))
    W&=~((X[None]>-16.6)&(X[None]<-8.4)&(Z[:,None]>-3.6)&(Z[:,None]<7.6))  # la vasca d'arrivo
    return W
def strada(X,Z,W,om,S,A,passo=0.25):
    # strada che riduce al minimo la corsa scoperta piu' lunga (poi la lunghezza): bisezione sul limite
    iS=(np.argmin(abs(Z-S[1])),np.argmin(abs(X-S[0]))); iA=(np.argmin(abs(Z-A[1])),np.argmin(abs(X-A[0])))
    nb=[(1,0,1),(-1,0,1),(0,1,1),(0,-1,1),(1,1,1.414),(1,-1,1.414),(-1,1,1.414),(-1,-1,1.414)]
    def prova(L):
        # stato: cella; valore: scoperto accumulato dall'ultima ombra (minimo), poi lunghezza
        best={iS:0.0}; h=[(0.0,0.0,iS)]; pre={}
        fatto={}
        while h:
            c,lung,i=heapq.heappop(h)
            if i in fatto and fatto[i]<=c: continue
            fatto[i]=c
            if i==iA: return c,lung
            for a,b,k in nb:
                j=(i[0]+a,i[1]+b)
                if not(0<=j[0]<len(Z) and 0<=j[1]<len(X)) or not W[j]: continue
                nc=0.0 if om[j] else c+k*passo
                if nc>L: continue
                if j not in fatto or nc<fatto[j]-1e-9: heapq.heappush(h,(nc,lung+k*passo,j))
        return None
    lo,hi=0.25,40
    for _ in range(12):
        m=(lo+hi)/2
        if prova(m): hi=m
        else: lo=m
    return hi
if __name__=='__main__':
    base=np.concatenate(T)
    print('triangoli di collisione',len(base),'blocchi',len(blocchi))
    S=(-15,18.4); A=(-18.0,-1.0)
    for h in (0.6,1.0,1.5,2.2,3.0):
        eye=(-12.5,h,2.0)
        X,Z,R=mappa(base,eye,(0.95,0.55,0.15)); W=cammina(X,Z,blocchi)
        om=(R[1]&(R[0]|R[2])); 
        print('occhio a',h,'m: ombra accovacciato %.1f%% del pavimento, corsa scoperta piu lunga %.1f m'%(100*om[W].mean(),strada(X,Z,W,om,S,A)))
