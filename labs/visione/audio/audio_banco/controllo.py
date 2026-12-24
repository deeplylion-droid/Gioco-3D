import sys, glob, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from scipy import signal
R='/home/user/Gioco-3D/godot/audio/'
def picco_vero(x): return to_db(np.abs(signal.resample_poly(x,4,1,axis=0)).max())
def giunta(x):
    """il ciclo ripetuto due volte: novita spettrale alla giunta contro quella tipica dentro il ciclo"""
    m=mono(x); y=np.concatenate([m,m]); h=256; f,t,S=signal.stft(y,SR,nperseg=1024,noverlap=1024-h); L=np.log10(np.abs(S)+1e-5); d=np.maximum(L[:,1:]-L[:,:-1],0).sum(axis=0); k=int(len(m)/h)
    a=d[max(0,k-3):k+3].max(); interno=np.r_[d[4:k-6],d[k+6:-4]]; return a/np.percentile(interno,95)
def coda(x):
    m=np.abs(mono(x)); return to_db(m[-n_of(.004):].max()/(m.max()+1e-9))
bad={'picco':[], 'giunta':[], 'coda':[], 'cc':[]}; n=0
for f in sorted(glob.glob(R+'*/*.ogg')):
    c=f.split('/')[-2]; nome=c+'/'+os.path.basename(f)[:-4]
    if c=='anteprima': continue
    x=read_audio(f,2); n+=1
    p=picco_vero(x)
    if p>-1.0: bad['picco'].append((nome,round(p,2)))
    if abs(mono(x).mean())>.002: bad['cc'].append((nome,round(float(mono(x).mean()),4)))
    if nome.endswith('_loop'):
        g=giunta(x)
        if g>1.25: bad['giunta'].append((nome,round(g,2)))
    elif coda(x)>-46: bad['coda'].append((nome,round(coda(x),1)))
print(n,'file')
for k,v in bad.items(): print(k,len(v),sorted(v,key=lambda q:-q[1])[:12])
