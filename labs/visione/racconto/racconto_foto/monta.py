import sys, math, time
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
from scena import *
t0=time.time()
N=int(sys.argv[1]) if len(sys.argv)>1 else 640; CAMPO=44.7
SU=-0.045     # la camera guarda appena in giu'
o,d=raggi(N,CAMPO,1.0,SU)
PUL=(len(sys.argv)<3 or sys.argv[2]=='vecchia')
vec,t,obj=colore(o,d,PUL)
np.save(O+('vec' if PUL else 'ora')+'.npy',vec); np.save(O+('t' if PUL else 'to')+'.npy',t)
k=math.tan(math.radians(CAMPO/2))
def pr(p,n=N,campo=CAMPO):
    kk=math.tan(math.radians(campo/2)); q=np.array(p,float)-OCCHI
    u=q[0]/q[2]; v=q[1]/q[2]-SU
    return ((u/(2*kk)+0.5)*n,(0.5-v/(2*kk))*n)
def srgb(x): return (np.clip(1-np.exp(-x*1.25),0,1)**(1/2.2)*255).astype('uint8')
im=Image.fromarray(srgb(vec)); im.save(O+('stanza_vecchia' if PUL else 'stanza_ora')+'.png')
print('stanza', time.time()-t0)
