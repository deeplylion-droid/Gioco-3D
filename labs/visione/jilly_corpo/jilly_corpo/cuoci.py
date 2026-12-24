# Dati cotti per vertice (CUSTOM1): x = sottile (0 spesso .. 1 trasparente alla luce), y = lungo (0 radice .. 1 punta), z = petto (niente crepe/vene/enfasi), w = occlusione
import json, struct, numpy as np, time
p='/home/user/Gioco-3D/assets_src/medusa/medusa.glb'
raw=open(p,'rb').read(); l,_=struct.unpack('<II',raw[12:20]); j=json.loads(raw[20:20+l]); o=20+l; l2,_=struct.unpack('<II',raw[o:o+8]); b=raw[o+8:o+8+l2]
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def acc(i):
    a=j['accessors'][i]
    if 'bufferView' not in a:
        out=np.zeros((a['count'],NC[a['type']]),np.float32); sp=a.get('sparse')
        if sp:
            bi=j['bufferViews'][sp['indices']['bufferView']]; bvv=j['bufferViews'][sp['values']['bufferView']]; dt=np.dtype(CT[sp['indices']['componentType']])
            ix=np.frombuffer(b,dt,sp['count'],bi.get('byteOffset',0)+sp['indices'].get('byteOffset',0)); va=np.frombuffer(b,np.float32,sp['count']*out.shape[1],bvv.get('byteOffset',0)+sp['values'].get('byteOffset',0)).reshape(-1,out.shape[1]); out[ix]=va
        return out
    bv=j['bufferViews'][a['bufferView']]; off=bv.get('byteOffset',0)+a.get('byteOffset',0); n=NC[a['type']]; dt=np.dtype(CT[a['componentType']])
    st=bv.get('byteStride',0) or n*dt.itemsize
    if st==n*dt.itemsize: return np.frombuffer(b,dt,a['count']*n,off).reshape(-1,n)
    r=np.frombuffer(b,np.uint8,(a['count']-1)*st+n*dt.itemsize,off); return np.stack([np.frombuffer(r[k*st:k*st+n*dt.itemsize].tobytes(),dt) for k in range(a['count'])])
def spessore(P,N,T,dirs=5):
    A=P[T[:,0]]; E1=P[T[:,1]]-A; E2=P[T[:,2]]-A
    out=np.zeros(len(P)); rng=np.random.default_rng(3)
    best=np.full((len(P),dirs),0.6)
    for d in range(dirs):
        D=-N+ (rng.normal(size=N.shape)*0.35 if d else 0); D/=np.linalg.norm(D,axis=1,keepdims=True)+1e-9
        O=P-N*0.002
        for s in range(0,len(P),256):
            Oc=O[s:s+256,None,:]; Dc=D[s:s+256,None,:]
            h=np.cross(Dc,E2[None]); a=(E1[None]*h).sum(-1); ok=np.abs(a)>1e-12; f=np.where(ok,1/np.where(ok,a,1),0)
            S=Oc-A[None]; u=f*(S*h).sum(-1); q=np.cross(S,E1[None]); v=f*(Dc*q).sum(-1); t=f*(E2[None]*q).sum(-1)
            hit=ok&(u>=0)&(v>=0)&(u+v<=1)&(t>0.003); t=np.where(hit,t,9.0); best[s:s+256,d]=np.minimum(0.6,t.min(1))
    return best.mean(1)
def rado(P,N,T,mx):
    k=np.arange(0,len(P),5 if mx>.2 else 9); A=P[T[:,0]]; E1=(P[T[:,1]]-A).astype(np.float32); E2=(P[T[:,2]]-A).astype(np.float32); A=A.astype(np.float32); C=A+(E1+E2)/3
    out=np.full(len(k),mx)
    for q,i in enumerate(k):
        o=(P[i]-N[i]*0.002).astype(np.float32); d=(-N[i]).astype(np.float32)
        v=(np.linalg.norm(C-o,axis=1)<mx*1.2); a0=A[v]; e1=E1[v]; e2=E2[v]
        h=np.cross(d[None],e2); a=(e1*h).sum(1); ok=np.abs(a)>1e-12; f=np.where(ok,1/np.where(ok,a,1),0); S=o-a0; u=f*(S*h).sum(1); Q=np.cross(S,e1); w=f*(Q@d); t=f*(e2*Q).sum(1)
        z=t[ok&(u>=0)&(w>=0)&(u+w<=1)&(t>0.003)]
        if len(z): out[q]=min(mx,z.min())
    r=np.zeros(len(P))
    for s in range(0,len(P),512):
        dd=((P[s:s+512,None,:]-P[k][None])**2).sum(-1); m=np.argsort(dd,1)[:,:4]; ww=1/(np.take_along_axis(dd,m,1)+1e-7); r[s:s+512]=(out[m]*ww).sum(1)/ww.sum(1)
    return r
extra={}
for n in j['nodes']:
    if 'mesh' not in n: continue
    for i,pr in enumerate(j['meshes'][n['mesh']]['primitives']):
        a=pr['attributes']; P=acc(a['POSITION']).astype(np.float64); N=acc(a['NORMAL']).astype(np.float64); T=acc(pr['indices']).reshape(-1,3).astype(np.int64)
        E=np.zeros((len(P),4)); mat=j['materials'][pr['material']]['name']; t0=time.time()
        if mat in('M_pelle','M_mani','M_orbita','M_palpebre'):
            if mat in('M_pelle','M_mani'):
                s=rado(P,N,T,0.6 if mat=='M_pelle' else 0.12); E[:,0]=np.exp(-s/0.06); print(n['name'],mat,'spessore m: min %.3f med %.3f max %.3f'%(s.min(),np.median(s),s.max()),round(time.time()-t0,1),'s')
            else: E[:,0]=0.55
            petto=np.clip((P[:,1]-2.86)/0.06,0,1)*np.clip((3.30-P[:,1])/0.06,0,1)*np.clip((P[:,2]+0.02)/0.05,0,1)*np.clip((0.30-np.abs(P[:,0]))/0.05,0,1)
            E[:,2]=petto if mat=='M_pelle' else 0
        if mat=='M_denti':
            # componenti connesse: ogni dente, altezza dalla base alla punta
            par=np.arange(len(P))
            key=np.round(P*1e5).astype(np.int64); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel()
            M=inv.max()+1; par=np.arange(M)
            def f(x):
                while par[x]!=x: par[x]=par[par[x]]; x=par[x]
                return x
            for t in inv[T]:
                r=f(t[0])
                for q in t[1:]:
                    r2=f(q)
                    if r2!=r: par[r2]=r
            comp=np.array([f(x) for x in inv]); u=np.unique(comp); print('denti',len(u))
            tgt=acc(pr['targets'][0]['POSITION']).astype(np.float64); PA=P+tgt
            H=[]
            for c in u:
                k=np.where(comp==c)[0]; Q=PA[k]; m=Q.mean(0); _,_,V=np.linalg.svd(Q-m,full_matrices=False); h=(Q-m)@V[0]
                r=np.linalg.norm((Q-m)-np.outer(h,V[0]),axis=1); hi=h>np.median(h)
                if r[hi].mean()>r[~hi].mean(): h=-h
                h=(h-h.min())/(np.ptp(h)+1e-9); E[k,1]=h; H.append(np.ptp((Q-m)@V[0]))
            print('altezza denti aperti m: min %.3f med %.3f max %.3f'%(min(H),np.median(H),max(H)))
            print('denti aperti: min',PA.min(0).round(3),'max',PA.max(0).round(3))
        if mat in('M_tentacoli','M_ciocche'):
            uv=acc(a['TEXCOORD_0']); print(n['name'],mat,'corr v-y',np.corrcoef(uv[:,1],P[:,1])[0,1].round(3),'v min',uv[:,1].min(),'max',uv[:,1].max(),'y a v<.05',P[uv[:,1]<.05,1].mean().round(2),'y a v>.95',P[uv[:,1]>.95,1].mean().round(2))
            E[:,1]=1-uv[:,1]
        extra[(n['name'],i)]=E
for nome,mat in(('Medusa',0),):
    pass
m=j['meshes'][[n for n in j['nodes'] if n['name']=='Medusa'][0]['mesh']]; pr=m['primitives'][0]; P=acc(pr['attributes']['POSITION']); D=acc(pr['targets'][1]['POSITION']); k=np.linalg.norm(D,axis=1)>1e-4
print('fauce_strappo muove',k.sum(),'vertici; riposo min',P[k].min(0).round(3),'max',P[k].max(0).round(3),'spostamento massimo',np.linalg.norm(D,axis=1).max().round(3)); 
big=np.linalg.norm(D,axis=1)>0.02; print('oltre 2 cm',big.sum(),P[big].min(0).round(3),P[big].max(0).round(3), 'aperta y', (P+D)[big].min(0).round(3),(P+D)[big].max(0).round(3))
np.save('/tmp/claude-0/s/039842774802/scratchpad/jilly_corpo/extra.npy',extra,allow_pickle=True)
