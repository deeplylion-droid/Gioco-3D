import numpy as np, glob, os
from scipy.io import wavfile
from scipy import signal
d=os.path.expanduser('~/.local/share/godot/app_userdata/banco/')
def rt(x,sr,lo=None,hi=None):
    if lo: x=signal.sosfilt(signal.butter(4,[lo,hi],'band',fs=sr,output='sos'),x)
    e=np.cumsum((x**2)[::-1])[::-1]; e=10*np.log10(e/e[0]+1e-15)
    a=np.argmax(e<-5); b=np.argmax(e<-25)
    if b<=a: return float('nan')
    return 60/20*(b-a)/sr
print('room damp   largo  125-500  500-2k  2k-8k  livello coda (dB)')
for f in sorted(glob.glob(d+'r_*.wav')):
    sr,x=wavfile.read(f); x=x.astype(float)/32768
    m=x.mean(axis=1) if x.ndim==2 else x
    i=np.argmax(np.abs(m)>1e-4); m=m[i:]
    n=os.path.basename(f)[2:-4].split('_')
    print(n[0],n[1],' %5.2f   %5.2f   %5.2f   %5.2f   %6.1f'%(rt(m,sr),rt(m,sr,125,500),rt(m,sr,500,2000),rt(m,sr,2000,8000),10*np.log10((m**2).sum())))
