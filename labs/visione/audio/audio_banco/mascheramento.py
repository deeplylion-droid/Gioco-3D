import sys, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
import genera_canto_sigla as cs
from scipy import signal
z=np.load('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/fondi.npz')
L=min(len(z['p']),len(z['v']),len(z['n']))
bed=mono(z['p'][:L]*db(0)+z['v'][:L]*db(-2)+z['n'][:L])
bed_int=mono(z['p'][:L]*0.22+z['v'][:L]*db(-2)*0.3+z['n'][:L])
nave=mono(z['n'][:L])
rng=np.random.default_rng(1511)
righe=[]
def terzi(x):
    f,P=signal.welch(x,SR,nperseg=8192)
    out=[]
    for fc in [100,125,160,200,250,315,400,500,630,800,1000,1250,1600,2000,2500]:
        lo,hi=fc*2**(-1/6),fc*2**(1/6); m=(f>=lo)&(f<hi); out.append(10*np.log10(P[m].sum()*(f[1]-f[0])+1e-20))
    return np.array(out)
fc=[100,125,160,200,250,315,400,500,630,800,1000,1250,1600,2000,2500]
tb=terzi(bed); ti=terzi(bed_int); tn=terzi(nave)
print('terzi      '+' '.join('%6d'%f for f in fc))
print('fondo oggi '+' '.join('%6.1f'%v for v in tb))
print('fondo nave '+' '.join('%6.1f'%v for v in tn))
for k in range(3):
    x=cs.frase(rng); lon=mono(cs.nei_tubi(x,rng)); vic=mono(cs.vicina(x))
    lon=normalize_lufs(lon,-34); vic=normalize_lufs(vic,-27)
    # il pezzo piu forte (picchi: percentile 90 dei livelli a finestre di 0,2 s) per banda
    def picchi(y):
        w=n_of(0.2); seg=[terzi(y[i:i+w*2]) for i in range(0,len(y)-w*2,w)]
        return np.percentile(np.array(seg),90,axis=0)
    a=picchi(lon); b=picchi(vic)
    print('lontano %d  '%k+' '.join('%6.1f'%v for v in a-tb),' max margine sul fondo %.1f dB; senza pioggia (solo nave) %.1f'%((a-tb).max(),(a-tn).max()))
    print('vicino  %d  '%k+' '.join('%6.1f'%v for v in b-tb),' max margine sul fondo %.1f dB'%((b-tb).max()))
print('LUFS lontano -34 contro fondo %.1f: %.1f LU sotto'%(lufs(bed),-34-lufs(bed)))
