import sys, glob, os, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
from lib_audio import _ms_blocks
from scipy import signal
R='/home/user/Gioco-3D/godot/audio/'
righe=[]
for f in sorted(glob.glob(R+'*/*.ogg')):
    c=f.split('/')[-2]
    if c=='anteprima': continue
    x=read_audio(f,2); m=mono(x)
    if len(m)<2048: continue
    fr,P=signal.welch(m,SR,nperseg=min(4096,len(m)))
    cs=np.cumsum(P)/P.sum(); ro=fr[np.searchsorted(cs,0.95)]
    ms=-0.691+10*np.log10(_ms_blocks(x,0.1,0.025)+1e-12)
    larg=np.std(x[:,0]-x[:,1])/(np.std(x[:,0]+x[:,1])+1e-12)
    righe.append((c,os.path.basename(f)[:-4],len(m)/SR,ro,ms.max(),lufs(x) if len(m)>SR*0.5 else np.nan,larg))
import collections
d=collections.defaultdict(list)
for r in righe: d[r[0]].append(r)
print('cartella      file   95%% energia sotto (mediana)  loudness max 100 ms: mediana, 10-90 perc.')
for c,l in d.items():
    a=np.array([r[3] for r in l]); b=np.array([r[4] for r in l]); print('%-12s %4d   %6.0f Hz    %6.1f   %6.1f .. %6.1f'%(c,len(l),np.median(a),np.median(b),np.percentile(b,10),np.percentile(b,90)))
b=np.array([r[4] for r in righe]); ro=np.array([r[3] for r in righe])
print('tutti: %d file; loudness max 100 ms p10 %.1f, mediana %.1f, p90 %.1f; file con il 95%% dell energia sotto 4 kHz: %d; sotto 1,5 kHz: %d'%(len(righe),np.percentile(b,10),np.median(b),np.percentile(b,90),(ro<4000).sum(),(ro<1500).sum()))
for n in ['nave_gemito_01','lei_sbuca','lei_urlo','morso','sigla_pulita','lei_canto_prima_vicino_01','lei_tunnel_canto_01','passo_bagnato_01','stinger_morte','squalo_minaccia','jilly_richiamo','tuono_vicino_01','zaino_getto_loop']:
    for r in righe:
        if r[1]==n: print('  %-28s %5.1f s  95%% sotto %5.0f Hz  max %5.1f  int %5.1f  larghezza stereo %.2f'%(n,r[2],r[3],r[4],r[5],r[6]))
