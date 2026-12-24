import sys, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from scipy.io import wavfile
d=os.path.expanduser('~/.local/share/godot/app_userdata/banco/')
for c in ('ciclo_oggi','ciclo_battute'):
    sr,x=wavfile.read(d+c+'.wav'); m=x.mean(axis=1)/32768.; h=hp(m,1500,4); i0=np.argmax(np.abs(m)>1e-4); p=np.percentile(np.abs(h[i0+SR//2:]),99.9)
    o=[]
    for k in (4,8,12):
        a=i0+n_of(k); s=np.abs(h[a-900:a+900]).max(); o.append('%.1f'%(s/p))
    print(c,'picco sopra 1,5 kHz alle giunte (volte il 99,9pct):',o)
