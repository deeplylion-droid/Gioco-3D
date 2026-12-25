exec(open('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/ricette.py').read().split("rng=np.random.default_rng(24)")[0])
from genera_effetti import cigolio_gomma
def metti(n,pezzi):
    o=np.zeros(n_of(n))
    for x,t in pezzi: mix_into(o,x,n_of(t))
    return o
def pompa_nota(rng,m,dur=6.0,xf=1.0):
    """pompa intonata: fondamentale alla nota, armoniche delle pale (7), corpo di rumore; ciclo pulito"""
    n=n_of(dur+xf); t=t_axis(n); f=hz(m); fm=f*(1+.0025*smooth_noise(n,.6,rng)); ph=2*np.pi*np.cumsum(fm)/SR
    x=sum(a*np.sin(k*ph+rng.uniform(0,6)) for k,a in ((1,1),(2,.55),(3,.28),(4,.16),(7,.22),(14,.07)))
    x*=1+.12*np.sin(ph/7*1.0)            # il giro dell'albero
    r=resonator_bank(lp(brown(n,rng),900,2),[f*2.0,f*3.0,310,520],[.25,.2,.12,.1],[.8,.5,.35,.2]); x=x*.5+r/np.std(r)*.32+lp(pink(n,rng),2500,2)*.10
    return make_loop(f32(np.tanh(x*.7)),dur,xf)
def mano_bagnata(rng,forza=1.0):
    """palmo grande e bagnato sulla piastrella: schiaffo, corpo, ventosa che si stacca"""
    k=n_of(.05); s=bp(white(k,rng),420,3800,2)*env_ad(k,.0012,.055); c=n_of(.16); tt=t_axis(c); corpo=np.sin(2*np.pi*np.cumsum(88+70*np.exp(-tt/.018))/SR)*env_ad(c,.002,.13)
    v=n_of(.09); ven=np.sin(2*np.pi*np.cumsum(np.linspace(260,720,v))/SR)*env_points([(0,0),(.02,1),(.09,0)],v)*.22
    pi=resonator_bank(np.r_[1.0,np.zeros(n_of(.08))],[1650,2900],[.02,.014],[.25,.15])
    y=metti(.42,[(s,0),(corpo*.9,0),(pi,.001),(ven,.17+rng.uniform(0,.04))]); return f32(fade(y*forza,0,.03))
def dita_vetro(rng,dur=1.6):
    """polpastrelli bagnati che scendono sul vetro: attacca e scivola, 480-1100 Hz, a strappi"""
    n=n_of(dur); f=620*(1+.35*smooth_noise(n,2.2,rng))*np.linspace(1.15,.8,n); g=np.clip(smooth_noise(n,5,rng)+.25,0,1)**1.5; ph=np.cumsum(f)/SR; x=(2*(ph%1)-1)*g
    y=sum(tv_biquad(x,'bandpass',f*k,9)*a for k,a in ((1,1),(2,.5),(3,.3),(5,.14))); y+=resonator_bank(y,[1240,2730,4100],[.09,.06,.04],[.25,.18,.1]); return f32(fade(lp(y,6500,2)*env_points([(0,0),(.12,1),(dur*.8,.8),(dur,0)],n),.02,.1))
def pastello(rng,dur=2.4):
    """cera sulla carta dietro un muro: tratti avanti e indietro, 3,5 al secondo, con la mano che si ferma"""
    n=n_of(dur); fr=3.5*(1+.15*smooth_noise(n,1,rng)); v=np.abs(np.sin(np.pi*np.cumsum(fr)/SR))**.8; x=bp(white(n,rng),900,5200,2)*(.55+.45*np.clip(smooth_noise(n,160,rng),0,1))*v
    leg=resonator_bank(x,[240,415,780],[.05,.04,.03],[.5,.35,.2]); st=env_points([(0,0),(.05,1),(dur*.55,1),(dur*.57,0),(dur*.68,0),(dur*.7,1),(dur-.05,1),(dur,0)],n); return f32((x*.5+leg/np.std(leg)*np.std(x)*.6)*st)
def bambino_canticchia(rng,cubo=True):
    """a bocca chiusa, f0 di bambino (Mi4..), dentro il cubo di piastrelle: risonanze a 686 e 1372 Hz (cubo di 25 cm)"""
    note=[];t=0
    for m,d in ((64,.5),(67,.5),(72,.85),(71,.5),(69,.5),(66,1.5)): note.append((t,d,hz(m,rng.normal(0,14)))); t+=d
    n=n_of(t+.3); f=np.zeros(n)
    for a,d,h in note: f[n_of(a):n_of(a+d)]=h
    f[n_of(t):]=note[-1][2]; w=n_of(.07); f=np.convolve(np.pad(f,(w,w),'edge'),np.ones(w)/w,'same')[w:-w]; f=f*(1+.007*np.sin(2*np.pi*5.6*t_axis(n)))
    g=gola(rng,n/SR,f,jitter=.008,shimmer=.05,sotto=0,aspira=.05)[:n]; v=biquad(g,'bandpass',290,3)*1+biquad(g,'bandpass',1050,5)*.10; v=lp(v,1500,2)
    if cubo: v=v*.55+resonator_bank(v,[686,1372],[.09,.06],[.8,.3])
    e=np.ones(n)
    for a,d,h in note: i=n_of(a); k=n_of(.05); e[i:i+k]*=np.linspace(.35,1,k)
    return f32(fade(v*e,.05,.25))
def tentacolo_parete(rng):
    """un tentacolo che frusta la parete bagnata del tunnel: schiocco molle, massa, acqua che cola"""
    c=n_of(.3); tt=t_axis(c); m=np.sin(2*np.pi*np.cumsum(52+95*np.exp(-tt/.022))/SR)*env_ad(c,.002,.24); k=n_of(.08); s=bp(white(k,rng),300,2600,2)*env_ad(k,.0015,.08); q=n_of(.6); a=bp(white(q,rng),900,4200,2)*env_points([(0,0),(.05,.5),(.6,0)],q)*(.4+.6*np.clip(smooth_noise(q,22,rng),0,1))*.25
    return f32(np.tanh(metti(.75,[(m*1.2,0),(s*.8,0),(a,.05)])*1.5))
def cavo(rng,m,dur=7):
    """cavo d'acciaio della torre che canta col vento: corda strofinata, inviluppo di raffica"""
    n=n_of(dur); f=hz(m)*(1+.002*smooth_noise(n,.4,rng)); g=.5+.5*smooth_noise(n,.25,rng,2); nz=white(n,rng); return f32(fade(sum(tv_biquad(nz,'bandpass',f*k,140)*a for k,a in ((1,1),(2.003,.7),(3.011,.4),(4.03,.2)))*np.clip(g,0,1)**1.6,1.2,2))
if __name__=='__main__':
    from scipy.signal import welch
    from comune import read_audio
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    rng=np.random.default_rng(31); S={}
    for nome,m in (('pompa_Mi2',40),('pompa_Sol2',43),('pompa_Do3',48)): S[nome]=normalize_lufs(pompa_nota(rng,m),-28)
    S['mano_bagnata']=normalize_lufs(metti(3.0,[(mano_bagnata(rng,rng.uniform(.8,1)),.1+i*.52) for i in range(5)]),-18,short=True)
    S['dita_vetro']=normalize_lufs(dita_vetro(rng),-30); S['pastello']=normalize_lufs(pastello(rng),-34); S['bimbo_cubo']=normalize_lufs(bambino_canticchia(rng),-34); S['bimbo_senza_cubo']=normalize_lufs(bambino_canticchia(np.random.default_rng(7),False),-34)
    S['tentacolo']=normalize_lufs(metti(3.2,[(tentacolo_parete(rng),.1+i*.56) for i in range(5)]),-16,short=True); S['cavo_Fad4']=normalize_lufs(cavo(rng,66),-36)
    S['lei_nota_sbagliata']=read_audio(U+'a_nota_sbagliata.wav'); S['respiro_paura']=read_audio(U+'e_respiro_paura.wav')
    fig,ax=plt.subplots(3,4,figsize=(20,11)); 
    for a,(k,x) in zip(ax.flat,S.items()):
        x=mono(x); write_wav(U+k+'.wav',x); f,P=welch(x,SR,nperseg=min(4096,len(x))); cs=np.cumsum(P)/P.sum(); tp=np.abs(signal.resample_poly(x,4,1)).max()
        print('%-20s %.2f s  LUFS max %.1f  picco vero %.1f dBTP  95%% sotto %5.0f Hz  cc %.5f%s'%(k,len(x)/SR,lufs_max(x),to_db(tp),f[np.searchsorted(cs,.95)],x.mean(),'  giunta del ciclo %.2f'%loop_click_check(x) if k.startswith('pompa') else ''))
        a.specgram(x+1e-9*np.random.randn(len(x)),NFFT=2048,Fs=SR,noverlap=1536,cmap='magma',vmin=-150,vmax=-50); a.set_ylim(0,8000); a.set_title(k)
    plt.tight_layout(); plt.savefig(U+'spettri.png',dpi=60)
