import sys, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from lib_audio import _ms_blocks
from scipy.io import wavfile
def lra(x):
    s=-0.691+10*np.log10(_ms_blocks(x,3.0,0.1)+1e-15); s=s[s>-70]; g=-0.691+10*np.log10(np.mean(10**((s+0.691)/10)))-20; s=s[s>g]
    return np.percentile(s,95)-np.percentile(s,10)
if __name__=='__main__':
    sr,x=wavfile.read(os.path.expanduser('~/.local/share/godot/app_userdata/banco_gioco/oggi.wav')); print('LRA di oggi: %.1f LU'%lra(x.astype(float)/32768))
