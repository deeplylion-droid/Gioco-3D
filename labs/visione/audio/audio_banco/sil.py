import sys, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from lib_audio import _ms_blocks
from scipy.io import wavfile
sr,x=wavfile.read(os.path.expanduser('~/.local/share/godot/app_userdata/banco_gioco/silenzio.wav')); x=x.astype(float)/32768
ms=-0.691+10*np.log10(_ms_blocks(x,.05,.01)+1e-15); k=np.argmin(ms[600:900])+600; g=np.where(ms[k-60:k]>-30)[0]
print('prima %.1f LUFS; minimo %.1f; tempo per scendere sotto -60: %.2f s; durata sotto -60: %.2f s; il colpo dopo: %.1f'%(np.median(ms[300:380]),ms[k],0.01*(np.argmax(ms[600:]<-60)-np.argmax(ms[600:]<ms[600:640].mean()-3)),0.01*(ms[600:900]<-60).sum(),ms[k:k+80].max()))
