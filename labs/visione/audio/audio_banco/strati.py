import numpy as np, os
from scipy.io import wavfile
from scipy import signal
d=os.path.expanduser('~/.local/share/godot/app_userdata/banco/')
def leggi(n): sr,x=wavfile.read(d+n); x=x.astype(float)/32768; return sr,(x[:,0]+x[:,1])/2
for dist in (15,90):
    rif=None
    for nome in ('libero','muro1','muro2','vetro'):
        sr,m=leggi('st_%s_%d.wav'%(nome,dist)); i0=np.argmax(np.abs(m)>1e-3); s=m[i0+8000:i0+45000]; f,P=signal.welch(s,sr,nperseg=4096); P=10*np.log10(P+1e-20)
        b=[P[(f>=a)&(f<c)].mean() for a,c in ((80,200),(200,400),(400,800),(800,1600),(1600,3200),(3200,6400),(6400,12800))]
        if rif is None: rif=b
        print('B a %.1f m %-7s perdita per ottava (100 300 600 1k2 2k4 4k8 9k6): '%(dist/10,nome)+' '.join('%6.1f'%(x-y) for x,y in zip(b,rif)))
sr,m=leggi('st_spazzata.wav'); i0=np.argmax(np.abs(m)>1e-3); a=np.abs(np.diff(m,2)); hp=signal.sosfiltfilt(signal.butter(4,[6000,16000],'bandpass',fs=sr,output='sos'),m)
def r(a0,a1): s=hp[i0+int(a0*sr):i0+int(a1*sr)]; return 20*np.log10(np.abs(s).max()+1e-9)
seno=20*np.log10(np.abs(m[i0+20000:i0+40000]).max()); print('C seno a %.1f dB; residuo sopra 6 kHz: fermo %.1f, chiude il muro %.1f, muro fermo %.1f, riapre %.1f'%(seno,r(.3,1.2),r(1.45,1.9),r(2.1,2.8),r(2.95,3.4)))
