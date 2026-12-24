import sys, numpy as np
exec(open('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/ricette.py').read().split("rng=np.random.default_rng(24)")[0])
z=np.load('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/fondi.npz'); pioggia=z['p']; print('pioggia %.1f s, %.1f LUFS'%(len(pioggia)/SR,lufs(pioggia)))
rng=np.random.default_rng(1988)
# 40 s di canto a bocca chiusa: quattro frasi della sigla (con la nota sbagliata), pause vere, dentro lo stesso giro della pioggia
FR=[[(76,.6),(79,.6),(84,1.1),(83,.6),(81,.6),(78,2.0)],[(81,.6),(79,.6),(76,.6),(72,.6),(74,1.1),(75,1.6)],[(77,.6),(81,.6),(84,1.1),(81,.6),(79,.6),(76,1.8)],[(76,.9),(79,.9),(72,1.1),(78,2.6)]]
canto=np.zeros(len(pioggia)); t=2.0
for fr in FR:
    note=[];u=0
    for m,d in fr: note.append((u,d,hz(m-19,rng.normal(0,7)),'u')); u+=d
    x=_norm(voce(rng,note,u+.5,scivola=.2)); x=lp(lp(x,900,2),1300,2); x=mono(reverb(x,ir_sala(),wet=.25,dry=1,tail=True)); mix_into(canto,x,n_of(t)); t+=u+3.2
canto=f32(canto[:len(pioggia)]); canto=normalize_lufs(canto,-30)
bark=[20,100,200,300,400,510,630,770,920,1080,1270,1480,1720,2000,2320,2700,3150,3700,4400,5300,6400,7700,9500,12000,15500]
def bande(x,nf=4096,h=1024):
    f,tt,S=signal.stft(mono(x),SR,nperseg=nf,noverlap=nf-h,window='hann'); P=np.abs(S)**2; return np.array([P[(f>=a)&(f<b)].sum(axis=0) for a,b in zip(bark[:-1],bark[1:])])
R=bande(pioggia); H=bande(canto)
# la pioggia fluttua: si prende il suo livello lento (200 ms) banda per banda
from scipy.ndimage import uniform_filter1d
R=uniform_filter1d(R,9,axis=1); m=10*np.log10(H+1e-18)-(10*np.log10(R+1e-18)-6.0)
attivi=H.sum(axis=0)>H.sum(axis=0).max()*1e-3
peggiore=m.max(axis=0)[attivi]; g=-3.0-np.percentile(peggiore,99)
b=canto*db(g); print('guadagno del canto nascosto %.1f dB -> %.1f LUFS, cioe %.1f LU sotto la pioggia; margine: 99 perc. -3 dB, massimo %.1f dB sulla soglia (rumore che copre un tono: -6 dB)'%(g,lufs(b),lufs(pioggia)-lufs(b),peggiore.max()+g))
k=np.argmax(m.max(axis=0)*attivi); print('banda piu esposta: %d-%d Hz'%(bark[np.argmax(m[:,k])],bark[np.argmax(m[:,k])+1]))
insieme=pioggia+stereo(b); print('differenza di loudness pioggia/pioggia+canto: %.3f LU'%(lufs(insieme)-lufs(pioggia)))
# la rivelazione: la pioggia si ferma in 0,4 s e resta lei, che poi sale di 12 dB in 4 s
T=n_of(16); i0=n_of(3.0); gp=np.ones(T); k=n_of(.4); gp[i0:i0+k]=np.cos(np.linspace(0,np.pi/2,k))**2; gp[i0+k:]=0
gc=np.ones(T); a,bb=n_of(5.0),n_of(9.0); gc[a:bb]=db(1)**0*10**(np.linspace(0,12,bb-a)/20); gc[bb:]=db(12)
da=n_of(1.0); y=pioggia[da:da+T]*gp[:,None]+stereo(b[da:da+T]*gc); write_wav(U+'b_rivelazione.wav',y); write_wav(U+'b_pioggia_con_lei.wav',insieme[:n_of(20)])
ms=-0.691+10*np.log10(_ms_blocks(y,.4,.1)+1e-15); print('rivelazione: con la pioggia %.1f LUFS, subito dopo %.1f, a +12 dB %.1f'%(ms[5:20].mean(),np.median(ms[36:46]),np.max(ms[90:130])))
