import sys, numpy as np
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/audio_src')
from lib_audio import *
z=np.load('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/fondi.npz'); t=t_axis(n_of(6))
# un ciclo di 4 s che mette in difficolta la giunta: ronzio della nave piu due toni puri continui
base=mono(z['n'])[:n_of(6)]+.05*np.sin(2*np.pi*np.round(220*4)/4*t)+.03*np.sin(2*np.pi*np.round(311*4)/4*t)
nave=make_loop(mono(z['n'])[:n_of(6)],4.0,1.0); tt=t_axis(n_of(4)); L=f32(nave+.05*np.sin(2*np.pi*220*tt)+.03*np.sin(2*np.pi*311*tt))
P='/tmp/claude-0/s/039842774802/scratchpad/audio_banco/prog/'
write_ogg(P+'ciclo_oggi.ogg',L,4); write_ogg(P+'ciclo_battute.ogg',np.concatenate([L,L[:n_of(.5)]]),4)
