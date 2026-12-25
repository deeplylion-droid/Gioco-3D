import sys, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
import genera_ambiente as g
rng=np.random.default_rng(2026)
p=normalize_lufs(g.pioggia_cupola(rng),-24); v=normalize_lufs(g.vento(rng),-27); n=normalize_lufs(g.nave(rng),-28)
np.savez_compressed('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/fondi.npz',p=p.astype(np.float32),v=v.astype(np.float32),n=n.astype(np.float32))
print('pioggia',round(lufs(p),1),'vento',round(lufs(v),1),'nave',round(lufs(n),1))
L=min(len(p),len(v),len(n))
bed=p[:L]*db(0)+v[:L]*db(-2)+n[:L]*db(0)
print('fondo in tutte le zone (Tempesta nell albero): %.1f LUFS -> al Master (-20 dB): %.1f LUFS'%(lufs(bed),lufs(bed)-20))
bed2=p[:L]*0.22+v[:L]*db(-2)*0.3+n[:L]
print('fondo pensato per gli interni (0,22 / 0,3): %.1f -> %.1f'%(lufs(bed2),lufs(bed2)-20))
# quanto balla il fondo: loudness a finestre di 3 s
from lib_audio import _ms_blocks
ms=-0.691+10*np.log10(_ms_blocks(bed,3.0,1.0)); print('fondo, finestre 3 s: min %.1f max %.1f'%(ms.min(),ms.max()))
# spettro del fondo per bande d'ottava
from scipy import signal
f,P=signal.welch(mono(bed),SR,nperseg=16384)
for lo,hi in [(31,63),(63,125),(125,250),(250,500),(500,1000),(1000,2000),(2000,4000),(4000,8000),(8000,16000)]:
    m=(f>=lo)&(f<hi); print('%5d-%5d Hz %6.1f dBFS'%(lo,hi,10*np.log10(P[m].sum()*(f[1]-f[0]))))
