import sys, numpy as np
exec(open('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/ricette.py').read().split("rng=np.random.default_rng(24)")[0])
z=np.load('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/fondi.npz'); pioggia=z['p']
rng=np.random.default_rng(1988)
# il canto nascosto fatto con la coda vera (mi re re si sol si, poi il do diesis solo a volte), a bocca chiusa, lento
COD=[64,62,62,59,55,59]
canto=np.zeros(len(pioggia)); t=1.5; k=0
while t<len(pioggia)/SR-9:
    note=[];u=0
    for m,d in zip(COD+([61] if k%3==2 else []),[.7,.7,.7,.7,.7,1.5]+[2.2]): note.append((u,d,hz(m,rng.normal(0,7)),'u')); u+=d
    x=_norm(voce(rng,note,u+.5,scivola=.2)); x=lp(lp(x,900,2),1300,2); x=mono(reverb(x,ir_sala(),wet=.25,dry=1,tail=True)); mix_into(canto,x,n_of(t)); t+=u+2.6; k+=1
canto=f32(canto[:len(pioggia)]); canto=normalize_lufs(canto,-30)
bark=[20,100,200,300,400,510,630,770,920,1080,1270,1480,1720,2000,2320,2700,3150,3700,4400,5300,6400,7700,9500,12000,15500]
def bande(x,nf=4096,h=1024):
    f,tt,S=signal.stft(mono(x),SR,nperseg=nf,noverlap=nf-h,window='hann'); P=np.abs(S)**2; return np.array([P[(f>=a)&(f<b)].sum(axis=0) for a,b in zip(bark[:-1],bark[1:])])
from scipy.ndimage import uniform_filter1d
R=uniform_filter1d(bande(pioggia),9,axis=1); H=bande(canto)
m=10*np.log10(H+1e-18)-(10*np.log10(R+1e-18)-6.0); att=H.sum(axis=0)>H.sum(axis=0).max()*1e-3; p=m.max(axis=0)[att]; g=-3.0-np.percentile(p,99)
b=canto*db(g); print('frasi %d; pioggia %.1f LUFS; canto nascosto %.1f LUFS (%.1f LU sotto); massimo %.1f dB sulla soglia'%(k,lufs(pioggia),lufs(b),lufs(pioggia)-lufs(b),p.max()+g))
for giu in (0,-3,-6,-12,-18):
    q=p+g-giu; terzi=(m[:,att]+g-giu>0).sum(axis=0)
    print('pioggia %+3d dB: 99 perc. %+5.1f, mediana delle note %+5.1f; tempo udibile (oltre soglia) %3.0f%%, oltre +6 dB %3.0f%%; bande udibili mediane %.0f'%(giu,np.percentile(q,99),np.percentile(q,50),100*(q>0).mean(),100*(q>6).mean(),np.median(terzi)))
