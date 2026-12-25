exec(open('/tmp/claude-0/s/039842774802/scratchpad/audio_banco/ricette.py').read().split("rng=np.random.default_rng(24)")[0])
x=mono(read_audio('/home/user/Gioco-3D/godot/audio/musica/sigla_pulita.ogg',2)); y=bp(x,600,3000,2)
from scipy import signal
for t,n in ((31.5,'mi 1318'),(31.75,'re 1175'),(32.0,'re 1175'),(32.25,'si 988'),(32.5,'sol 784'),(32.75,'si 988'),(33.0,'do 1046')):
    s=y[n_of(t+.02):n_of(t+.22)]*np.hanning(n_of(t+.22)-n_of(t+.02)); S=np.abs(np.fft.rfft(s,1<<17)); f=np.fft.rfftfreq(1<<17,1/SR); m=(f>600)&(f<1500); print('%.2f s atteso %s, trovato %.0f Hz'%(t,n,f[m][S[m].argmax()]))
print('durata',len(x)/SR)
