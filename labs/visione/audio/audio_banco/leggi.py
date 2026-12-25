import sys, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from lib_audio import _ms_blocks
from scipy.io import wavfile
import os
f=os.path.expanduser('~/.local/share/godot/app_userdata/banco_gioco/'+sys.argv[1])
sr,x=wavfile.read(f); x=x.astype(np.float64)/32768.0
def st(y,nome):
    ms=-0.691+10*np.log10(_ms_blocks(y,3.0,0.5)+1e-15); m4=-0.691+10*np.log10(_ms_blocks(y,0.4,0.1)+1e-15)
    print('%-12s integrata %.1f LUFS | 3 s: min %.1f max %.1f | 0,4 s: min %.1f max %.1f | picco %.1f dBFS'%(nome,lufs(y),ms.min(),ms.max(),m4.min(),m4.max(),20*np.log10(np.abs(y).max()+1e-12)))
n=n_of(25)
st(x[:n],'fermo'); st(x[n:],'cammina'); st(x,'tutto')
