import sys, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src'); sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_banco')
from lib_audio import *
from lib_audio import _ms_blocks
from lra import lra
from comune import make_ir
R='/home/user/Gioco-3D/godot/audio/'
rd=lambda p,c=1: read_audio(R+p,c)
rng=np.random.default_rng(5)
def scena(nuovo):
    """60 s nella stanza delle pozze: 14 s fermo, 14 s cammina, lei che arriva (canto lontano, vicino, si spegne), silenzio, la mano, poi niente"""
    n=n_of(62); out=np.zeros((n,2))
    def fondo(p,g,lpf=None):
        x=rd(p,2); x=np.tile(x,(int(np.ceil(n/len(x))),1))[:n]; x=lp(x,lpf) if lpf else x; return x*db(g)
    if not nuovo: bed=fondo('ambiente/pioggia_cupola_loop.ogg',0)+fondo('ambiente/vento_loop.ogg',-2)+fondo('ambiente/nave_loop.ogg',0)
    else:
        nave=fondo('ambiente/nave_loop.ogg',-11,900); t=t_axis(n); resp=0.55+0.45*np.sin(2*np.pi*t/10-np.pi/2); bed=nave*(10**((resp-1)*10/20))[:,None]+fondo('ambiente/pioggia_cupola_loop.ogg',-38,300)
    sil0,sil1=n_of(47.0),n_of(47.9)
    if nuovo:
        g=np.ones(n); k=n_of(.12); a0=n_of(43.5); g[a0:sil0]=np.linspace(1,db(-14),sil0-a0); g[sil0:sil0+k]=np.linspace(db(-14),db(-60),k); g[sil0+k:sil1]=db(-60); r=n_of(5); g[sil1:sil1+r]=np.linspace(db(-30),1,r); bed=bed*g[:,None]
    out+=bed
    ir=make_ir(rt60=1.1 if nuovo else 3.2,predelay=.012 if nuovo else .045,seed=4)
    # passi
    for i in range(36):
        s=rd('giocatore/passo_bagnato_%02d.ogg'%(1+i%6)); s=s*db((-5 if nuovo else -3.4)+rng.uniform(-1.5,0)); y=reverb(s,ir,wet=.18 if nuovo else .26,dry=1.0,tail=True); mix_into(out,y,n_of(14+i/2.6))
    # il canto: lontano poi vicino, poi si spegne in 1 s
    L=rd('lei/lei_canto_prima_lontano_02.ogg'); V=rd('lei/lei_canto_prima_vicino_04.ogg')
    mix_into(out,stereo(L[:n_of(9)]*(db(1) if nuovo else 1)),n_of(29)); m=n_of(8.0); e=np.ones(m); k=n_of(1.0); e[-k:]=(1-np.linspace(0,1,k))**2
    mix_into(out,stereo(fade(V[:m],.5)*e*(db(1) if nuovo else 1)),n_of(39))
    if nuovo:
        c=rd('giocatore/cuore_battito_01.ogg'); mix_into(out,stereo(c*db(-28)),n_of(47.05)); mix_into(out,stereo(c*db(-27)),n_of(47.62)-n_of(.2))
    # la mano che sbatte
    sl=rd('lei/lei_insegue_grata_01.ogg'); sl=normalize_lufs(sl,-8.5 if nuovo else -13,short=True); mix_into(out,reverb(sl,ir,wet=.15,dry=1,tail=True),sil1)
    v=rd('lei/lei_insegue_sale_01.ogg'); mix_into(out,stereo(v*db(-1 if nuovo else 0)),n_of(48.15))
    return limiter(f32(out),-1.0)
for nuovo in (False,True):
    x=scena(nuovo); ms=-0.691+10*np.log10(_ms_blocks(x,.4,.1)+1e-15); f=lambda a,b: ms[int(a*10):int(b*10)]
    print('NUOVO' if nuovo else 'OGGI ','integrata %.1f LUFS, LRA %.1f LU | fermo %.1f | passi max %.1f | canto lontano sul fondo %.1f | silenzio %.1f | mano %.1f | salto silenzio->mano %.0f LU'%(lufs(x),lra(x),np.median(f(3,13)),np.percentile(f(15,27),90),np.median(f(31,36)),f(47.2,47.45).min(),f(47.6,48.6).max(),f(47.6,48.6).max()-f(47.2,47.45).min()))
    write_wav('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/uscita/misto_%s.wav'%('nuovo' if nuovo else 'oggi'),x)
