import numpy as np, os
from scipy.io import wavfile
d=os.path.expanduser('~/.local/share/godot/app_userdata/banco/')
for n,eventi in [('p1_bus.wav',[1.5,3.0]),('p2_riv.wav',[2.0,4.0])]:
    sr,x=wavfile.read(d+n); x=x.astype(float)/32768; m=x[:,0]
    i0=np.argmax(np.abs(m)>1e-3); print(n,'parte a %.3f s'%(i0/sr))
    a=np.abs(np.diff(m,2)); base=np.percentile(a[i0+20000:i0+60000],99)
    k=np.argsort(a)[::-1][:400]; t=np.unique(np.round(k/sr,2)); print('  derivata seconda: base %.5f; istanti dei massimi (s):'%base,t[:12],'valore max',a.max())
    for e in eventi:
        s=m[int((e-.05)*sr):int((e+.25)*sr)]; aa=np.abs(np.diff(s,2)); print('  intorno a %.1f s: max/base %.1f'%(e,aa.max()/base), 'salto massimo fra campioni %.4f (tipico %.4f)'%(np.abs(np.diff(s)).max(),np.percentile(np.abs(np.diff(m[i0:])),99)))
