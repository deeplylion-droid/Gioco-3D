import sys, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
R='/home/user/Gioco-3D/godot/audio/'
z=np.load('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/fondi.npz')
def guarda(nome,x):
    m=mono(x); y=np.concatenate([m,m]); k=len(m); h=hp(y,1500,4); s=np.abs(h[k-300:k+300]).max(); r=np.sqrt((h[k-SR:k-2000]**2).mean()); p=np.percentile(np.abs(h[k//2:k-2000]),99.9)
    print('%-28s salto fra ultimo e primo campione %.5f (tipico 99pct %.5f)  picco sopra 1,5 kHz alla giunta %.5f, 99,9pct altrove %.5f -> x%.1f'%(nome,abs(m[0]-m[-1]),np.percentile(np.abs(np.diff(m)),99),s,p,s/p))
guarda('nave (numpy, prima di ogg)',z['n']); guarda('vento (numpy)',z['v']); guarda('pioggia (numpy)',z['p'])
for n in ('ambiente/nave_loop','ambiente/vento_loop','ambiente/pioggia_cupola_loop','tecnici/pompe_ruggito_loop','lei/lei_tunnel_fiato_loop','piscina/pulsante_botola_lampeggiante_loop','effetti/scarico_loop'):
    guarda(n,read_audio(R+n+'.ogg',2))
