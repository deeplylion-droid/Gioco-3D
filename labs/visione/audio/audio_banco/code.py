import sys, glob, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
R='/home/user/Gioco-3D/godot/audio/'
for n in ('lei/lei_insegue_sale_01','lei/lei_insegue_sale_02','lei/lei_insegue_grata_01','lei/lei_insegue_presa_01','lei/lei_insegue_sb1','lei/lei_sbuca','lei/morso'):
    m=np.abs(mono(read_audio(R+n+'.ogg',2))); p=m.max(); k=len(m); print('%-28s'%n,'livello (dB dal picco) negli ultimi 200, 100, 50, 20, 8, 3 ms:',[round(to_db(np.sqrt((m[k-n_of(a):k-n_of(a)+n_of(a/3)]**2).mean())/p),1) for a in (.2,.1,.05,.02,.008,.003)])
l=[f for f in glob.glob(R+'*/*_loop.ogg') if 'anteprima' not in f]; print('cicli:',len(l))
