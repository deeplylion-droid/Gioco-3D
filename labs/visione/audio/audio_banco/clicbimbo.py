src=open('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/ricette2.py').read().split("if __name__=='__main__':")[0]
exec(src)
vecchio=bambino_canticchia
exec(src.replace("i=n_of(a); k=n_of(.05); e[i:i+k]*=np.linspace(.35,1,k)","i=max(0,n_of(a)-n_of(.03)); k=n_of(.09); e[i:i+k]*=1-.65*np.sin(np.pi*np.linspace(0,1,min(k,len(e)-i)))**2"))
nuovo=bambino_canticchia
def clic(x):
    """scatti: energia sopra 6 kHz in finestre di 5 ms, quanto il picco supera la mediana (dB)"""
    h=hp(mono(x),6000,4); w=n_of(.005); p=np.array([(h[i:i+w]**2).mean() for i in range(0,len(h)-w,w)])+1e-16; return 10*np.log10(p.max()/np.median(p)), int((10*np.log10(p/np.median(p))>25).sum())
for nome,f in (('gradino di 0 ms',vecchio),('conca di 90 ms',nuovo)):
    x=normalize_lufs(f(np.random.default_rng(7)),-34); print(nome,'-> picco sopra 6 kHz %.0f dB sulla mediana, finestre sospette %d'%clic(x))
R='/home/user/Gioco-3D/godot/audio/lei/'; import glob
for g in sorted(glob.glob(R+'lei_canto_prima_vicino_0[1-3].ogg')+glob.glob(R+'lei_tunnel_canto_0[1-3].ogg')): print(g.split('/')[-1],'%.0f dB, %d'%clic(read_audio(g,1)))
