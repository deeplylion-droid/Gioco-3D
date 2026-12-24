import numpy as np, os, glob
from scipy.io import wavfile
d=os.path.expanduser('~/.local/share/godot/app_userdata/banco/')
for f in sorted(glob.glob(d+'v_*.wav')):
    sr,x=wavfile.read(f); m=x[:,0].astype(float)/32768; a=np.abs(np.diff(m,2)); b=np.percentile(a[int(1.4*sr):int(2.2*sr)],99)
    s=a[int(2.4*sr):int(3.6*sr)]; print('%-14s scatto max/base %.1f  (quanti sopra 3x: %d)'%(os.path.basename(f)[2:-4],s.max()/b,(s>3*b).sum()))
