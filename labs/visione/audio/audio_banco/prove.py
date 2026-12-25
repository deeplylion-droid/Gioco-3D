import numpy as np, os
from scipy.io import wavfile
d=os.path.expanduser('~/.local/share/godot/app_userdata/banco/')
def carica(n):
    sr,x=wavfile.read(d+n); x=x.astype(float)/32768; return sr,(x if x.ndim==2 else x[:,None])
def scatti(x):
    # derivata seconda: uno scatto e un picco molto sopra il normale
    m=x[:,0]; a=np.abs(np.diff(m,2)); return a.max()/(np.percentile(a,99.0)+1e-9)
def liv(x,sr,a,b):
    s=x[int(a*sr):int(b*sr)]; return 20*np.log10(np.sqrt((s**2).mean())+1e-12)
sr,x=carica('p1_bus.wav'); print('1 cambio di bus: scatto max/99pct %.2f | libero %.1f dB, muro %.1f dB, libero %.1f dB'%(scatti(x[2000:-2000]),liv(x,sr,.5,1.3),liv(x,sr,1.9,2.8),liv(x,sr,3.4,4.3)))
sr,x=carica('p2_riv.wav'); print('2 stanza che cambia in 0,8 s: scatto prima %.2f, durante %.2f, al cambio di predelay %.2f'%(scatti(x[int(1.0*sr):int(1.9*sr)]),scatti(x[int(2.0*sr):int(3.6*sr)]),scatti(x[int(3.7*sr):int(4.8*sr)])))
sr,x=carica('p3_duck.wav'); print('3 sidechain: prima %.1f dB, mentre canta %.1f, 1,5 s dopo %.1f, 2,8 s dopo %.1f'%(liv(x,sr,.6,1.3),liv(x,sr,2.0,2.8),liv(x,sr,4.3,4.6),liv(x,sr,5.4,5.8)))
for n in ('p4_secco.wav','p4_riv.wav'):
    sr,x=carica(n); print('4',n,'fuori area %.1f dB, dentro area %.1f dB'%(liv(x,sr,0.05,0.35),liv(x,sr,2.05,2.4)))
