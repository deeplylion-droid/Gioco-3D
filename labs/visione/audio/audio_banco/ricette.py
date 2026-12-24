import sys, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from lib_audio import _ms_blocks
from genera_canto_sirena import voce, nastro, sdoppia, sottacqua
from genera_lei import _norm, gola
from genera_ambiente import bollicina
from comune import ir_sala, ir_piccola
from scipy import signal
U='/tmp/claude-0/s/039842774802/scratchpad/audio_banco/uscita/'
def hz(m,c=0): return 440*2**((m-69+c/100)/12)
def altezza(x,t,win=0.18,fmin=70,fmax=1600):
    """altezza (Hz) attorno a t: autocorrelazione normalizzata con interpolazione parabolica"""
    a=n_of(max(0,t-win/2)); s=x[a:a+n_of(win)].astype(float); s=s-s.mean(); s*=np.hanning(len(s))
    n=len(s); S=np.fft.rfft(s,4*n); r=np.fft.irfft(np.abs(S)**2)[:n]; w=np.hanning(n); W=np.fft.irfft(np.abs(np.fft.rfft(w,4*n))**2)[:n]; r=r/(W+1e-9)
    lo,hi=int(SR/fmax),min(int(SR/fmin),n//2); k=lo+np.argmax(r[lo:hi]); y0,y1,y2=r[k-1],r[k],r[k+1]; d=0.5*(y0-y2)/(y0-2*y1+y2+1e-12); return SR/(k+d)
def cent(f,g): return 1200*np.log2(f/g)
rng=np.random.default_rng(24)
print('--- (a) la frase con la nota sbagliata: Mi Sol Do Si La FA# (19 semitoni sotto: La2..Fa3)')
T=-19; mel=[(76,.62,'u'),(79,.62,'o'),(84,1.15,'a'),(83,.62,'a'),(81,.62,'o'),(78,2.1,'u')]
note=[];t=0
for m,d,v in mel: note.append((t,d*1.0,hz(m+T),v)); t+=d
x=_norm(voce(rng,note,t+.4,scivola=.16)); asciutta=normalize_lufs(f32(fade(hp(lp(x,5200,2),90,2),.05,.4)),-24)
t=0
for m,d,v in mel:
    f=altezza(asciutta,t+d*.62); print('   nota %d voluta %.1f Hz trovata %.1f Hz, scarto %+.0f cent'%(m+T,hz(m+T),f,cent(f,hz(m+T)))); t+=d
write_wav(U+'a_nota_sbagliata.wav',asciutta)
print('--- (c) la goccia intonata: bolla con tau 55 ms e salita 3%')
for m,nome in [(76,'Mi5'),(79,'Sol5'),(84,'Do6'),(83,'Si5'),(81,'La5'),(78,'Fa#5')]:
    g=bollicina(rng,hz(m),.055,rise=.03,dur=.42); k=n_of(.004); cl=bp(white(k,rng),2500,9000,2)*env_ad(k,.0002,.003)*.18; y=np.zeros(n_of(.6)); mix_into(y,cl,0); mix_into(y,g,n_of(.002)); y=normalize_lufs(f32(y),-24,short=True)
    f=altezza(y,.06,win=.08); print('   %-5s voluta %.1f trovata %.1f, scarto %+.0f cent'%(nome,hz(m),f,cent(f,hz(m)))); write_wav(U+'c_goccia_%s.wav'%nome.replace('#','d'),y)
print('--- (d) toc toc toc: nocca su piastrella')
def nocca(rng,forza=1.0,cubo=False):
    e=np.zeros(n_of(.35)); k=n_of(.0012); e[:k]=np.hanning(k); e+=np.pad(white(n_of(.004),rng)*.12,(0,len(e)-n_of(.004)))
    fr=np.array([1870,3140,4780,6900])*rng.uniform(.97,1.03); y=resonator_bank(e,fr,[.05,.034,.022,.014],[1,.62,.4,.2]); y+=resonator_bank(e,[235*rng.uniform(.95,1.05)],[.07],[.9])
    if cubo: y+=resonator_bank(y,[686,1372,1700],[.12,.07,.05],[.5,.25,.18])
    return f32(y*forza)
y=np.zeros(n_of(1.6))
for i,(t0,f) in enumerate([(0,.8),(.34,.9),(.68,1.0)]): mix_into(y,nocca(rng,f),n_of(t0))
y=normalize_lufs(f32(y),-22,short=True); print('   LUFS max %.1f picco %.1f dB'%(lufs_max(y),to_db(np.abs(y).max()))); write_wav(U+'d_toc.wav',y)
print('--- (e) il respiro del giocatore (solo rumore, nessuna voce)')
def respiro_tuo(rng,paura=0.0,cicli=3):
    out=np.zeros(n_of(cicli*(4.2-2.6*paura)+1)); t=.1
    for c in range(cicli):
        di=(1.55-.95*paura)*rng.uniform(.92,1.08); de=(2.1-1.35*paura)*rng.uniform(.92,1.08); p=.35*(1-paura)*rng.uniform(.8,1.2)
        for d,tipo,g in ((di,'in',.75+.25*paura),(de,'out',1.0)):
            n=n_of(d); s=pink(n,rng)
            F=[(620,2.2,.9),(1750,3.2,.75),(2900,4.0,.5),(4300,5,.3)] if tipo=='in' else [(480,2.0,1.0),(1350,3.0,.55),(2500,4.0,.28)]
            v=sum(tv_biquad(s,'bandpass',f*(1+.05*smooth_noise(n,1.5,rng))*(1+(.10 if tipo=='in' else -.08)*np.linspace(0,1,n)),q)*a for f,q,a in F)
            e=np.sin(np.pi*np.linspace(0,1,n)**(.62 if tipo=='out' else 1.25))**1.4
            if paura>0: e=e*(1-.35*paura*(.5+.5*np.sin(2*np.pi*7.2*t_axis(n)+rng.uniform(0,6))))
            mix_into(out,v*e*g,n_of(t)); t+=d+(p if tipo=='out' else .06)
    return f32(hp(out,180,2))
for p,nome in ((0,'calmo'),(1,'paura')):
    y=normalize_lufs(respiro_tuo(rng,p),-30); f,P=signal.welch(y,SR,nperseg=4096); cs=np.cumsum(P)/P.sum(); print('   %s: %.1f s, 95%% sotto %.0f Hz, LUFS %.1f'%(nome,len(y)/SR,f[np.searchsorted(cs,.95)],lufs(y))); write_wav(U+'e_respiro_%s.wav'%nome,y)
