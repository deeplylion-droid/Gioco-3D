import sys
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
from scena import *
o,d=raggi(1024,44.7,1.0,-0.045); t,m=marcia(o,d); ts,w=scatola(o,d); m=np.where((m>=0)&(t<ts),m,-1); np.save(O+'strati.npy',m.astype('int8'))
