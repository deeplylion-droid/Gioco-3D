import sys
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
from figure import *
def g(x): return np.clip(1-np.exp(-x*1.6),0,1)**(1/2.2)
def davanti(base,vec,t,zmax):   # la barca torna davanti a chi sta dietro
    pass
def scena_di(quando):
    v=np.load(O+('vec.npy' if quando=='allora' else 'ora.npy')); t=np.load(O+('t.npy' if quando=='allora' else 'to.npy'))
    v=ombre(v,1.0 if quando=='allora' else 0.85)
    if quando=='allora':
        f=[('treccia',-1.42,5.5),('fiocco',1.36,5.5),('aquilone',-1.40,4.8),('ape',1.40,4.8),('berretto',-1.34,4.1),('squalo',1.34,4.1),('cubo',-1.20,3.45),('agnellino97',1.18,3.45)]
    else:
        f=[('ombrello',-1.40,4.8),('delfino',1.40,4.8),('secchiello',-1.34,4.1),('coccodrillo',1.34,4.1),('cubo',-1.20,3.45),('agnello',1.18,3.45)]
    for n,x,z in f: metti(v,n,x,z,specchio=(x>0 and n in('cubo',)),taglia_t=t)
    if quando=='allora':
        np.save(O+'comp_senza.npy',v.copy())
        metti(v,'balena',0.0,4.75,y0=0.70,alt=0.62,taglia_t=t)
    return v
if __name__=='__main__':
    for q in ('allora','ora'):
        v=scena_di(q); np.save(O+'comp_'+q+'.npy',v); Image.fromarray((g(v)*255).astype('uint8')).save(O+'comp_'+q+'.png')
