exec(open('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/ricette2.py').read().split("if __name__=='__main__':")[0])
rng=np.random.default_rng(77)
CAD=[(88,'a'),(86,'o'),(86,'o'),(83,'a'),(79,'u'),(83,'o')]     # mi re re si sol si; la settima: 84 (do) giusta, 85 (do diesis) la sua
def firma(rng,avviso=3.5,trasporto=-24,settima=None):
    """le sei note dentro l'avviso: cinque nei primi avviso-1,5 s, la sesta nel secondo in cui il canto si spegne"""
    d=(avviso-1.5)/5; note=[(k*d,d,hz(m+trasporto),v) for k,(m,v) in enumerate(CAD[:5])]; note.append((5*d,1.0,hz(CAD[5][0]+trasporto),CAD[5][1])); fine=5*d+1.0
    if settima: note.append((fine+.5,1.8,hz(settima+trasporto),'u')); fine+=2.3
    x=_norm(voce(rng,note,fine+.4,scivola=.11)); n=len(x); e=np.ones(n)
    if not settima:                                  # la sesta muore: volume quadratico, tono che cala di 2 semitoni (come spegni_voce)
        a=n_of(5*d); k=n_of(1.0); e[a:a+k]=(1-np.linspace(0,1,k))**2; e[a+k:]=0
    else: a,b=n_of(5*d+.55),n_of(5*d+1.0); e[a:b]*=np.linspace(1,0,b-a)**2; e[b:n_of(5*d+1.5)]=0
    return f32(fade(hp(lp(x*e,4200,2),90,2),.04,.05)),d
def classe(f,m): c=1200*np.log2(f/hz(m)); return (c+600)%1200-600
for av in (2.6,3.5,4.2):
    x,d=firma(np.random.default_rng(5),av); s=[]
    for k,(m,v) in enumerate(CAD): s.append(classe(altezza(x,k*d+(d*.62 if k<5 else .35),win=min(.16,d*.7)),m-24))
    print('avviso %.1f s: nota da %.2f s; scarto delle sei note (cent):'%(av,d),['%+.0f'%q for q in s])
x,d=firma(np.random.default_rng(5),3.5,settima=85); print('la settima di lei: %+.0f cent dal do diesis, cioe %+.0f dal do'%(classe(altezza(x,5*d+2.2),61),classe(altezza(x,5*d+2.2),60)))
write_wav(U+'firma_sei_note.wav',normalize_lufs(firma(np.random.default_rng(5),3.5)[0],-26)); write_wav(U+'firma_con_la_settima_sbagliata.wav',normalize_lufs(x,-26))
# l'accordo della nave: sol si re che risolve su sol do mi quando si suona il do
P=[normalize_lufs(pompa_nota(rng,m,6.0),-34) for m in (43,47,50)]; T=n_of(24); out=np.zeros(T)
for p,rap in zip(P,(1.0,2**(1/12),2**(2/12))):
    q=np.tile(p,8); sp=np.interp(np.arange(T*1)/SR,[0,9,15,24],[1,1,rap,rap]); y=varispeed(q,sp)[:T]; out[:len(y)]+=y
out=f32(out); write_wav(U+'nave_risolve.wav',normalize_lufs(out,-34))
from scipy.signal import welch
for a,b,nome in ((1,8,'prima'),(17,23,'dopo')):
    f,S=welch(out[n_of(a):n_of(b)],SR,nperseg=65536); r=[]
    for m in (43,47,48,50,52): k=np.abs(f-hz(m)).argmin(); r.append('%s %.0f'%({43:'sol',47:'si',48:'do',50:'re',52:'mi'}[m],10*np.log10(S[k-2:k+3].max())))
    print('nave',nome,r)
# il coro: un bambino per nota
coro=np.zeros((n_of(6.5),2)); posti=[-.8,-.5,-.15,.25,.55,.8]
for k,(m,v) in enumerate(CAD):
    r2=np.random.default_rng(300+k); f0=hz(m-12+ (0 if k%2 else 0),r2.normal(0,18)); n=n_of(.55 if k<5 else 1.1); ff=f0*(1+.008*np.sin(2*np.pi*(5.2+.3*k)*t_axis(n)))*(1+.012*np.exp(-t_axis(n)/.05))
    g=gola(r2,n/SR,ff,jitter=.009,shimmer=.06,sotto=0,aspira=.08)[:n]; y=biquad(g,'bandpass',300+25*k,3)+biquad(g,'bandpass',1000+90*k,5)*.12; y=lp(y,1700,2); y=fade(y,.05,.18); mix_into(coro,pan(_norm(y),posti[k]),n_of(.3+k*.52))
coro=normalize_lufs(f32(coro),-34); write_wav(U+'coro_sei_bambini.wav',coro); print('coro: picco %.1f dBTP, %.1f LUFS'%(to_db(np.abs(signal.resample_poly(coro,4,1,axis=0)).max()),lufs(coro)))
