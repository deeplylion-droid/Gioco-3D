# Il suono della traversata, un file solo coi tempi di Traversata.vai_a(): il gemito, il vuoto, il colpo, il mare sulle
# orecchie, sei note sul vetro (Mi Re Re Si Sol Si), mezzo secondo di niente, il tocco, il mare che scola. Solo sintesi.
import numpy as np, sys, subprocess
from scipy.signal import butter, sosfilt
R=44100; D=23.0; n=int(R*D); t=np.arange(n)/R; rng=np.random.default_rng(12)
def bp(x,a,b,o=2):
    s=butter(o,[a/(R/2),b/(R/2)],'band',output='sos'); return sosfilt(s,x)
def lp(x,f,o=2): return sosfilt(butter(o,f/(R/2),output='sos'),x)
def su(a,b,x=t): k=np.clip((x-a)/(b-a),0,1); return k*k*(3-2*k)
canali=[]
for c in range(2):
    w=rng.standard_normal(n); w2=rng.standard_normal(n); brown=np.cumsum(w2); brown-=lp(brown,18,1); brown/=np.abs(brown).max()
    y=np.zeros(n)
    # il gemito dello scafo, e il mare che arriva
    f=62-14*su(0,3); y+=0.30*np.sin(2*np.pi*np.cumsum(f)/R+0.8*np.sin(2*np.pi*3.1*t))*su(0.2,2.4)*(1-su(2.8,3.05))
    y+=lp(w,340)*2.2*su(1.2,3.4)**2*(1-su(2.95,3.1))*0.55
    # il colpo
    d=np.clip(t-3.5,0,None); on=(t>=3.5)
    y+=on*(1.15*np.sin(2*np.pi*(34*d+22*(1-np.exp(-d*7))))*np.exp(-d*1.5)+1.5*lp(w,900)*np.exp(-d*2.4)+0.55*bp(w,900,5200)*np.exp(-d*3.6))
    # sott'acqua: un letto cupo, le colonne che cadono, il cuore di lei
    sotto=su(3.9,5.2)*(1-su(19.1,20.4)); tace=1-su(15.55,15.62)*(1-su(16.1,16.25))
    y+=sotto*tace*(2.0*brown+0.9*lp(w,420)*(0.8+0.2*np.sin(2*np.pi*0.23*t+c))+0.10*bp(w2,700,1900))*0.42
    lei=su(8,11)*(1-su(14.8,15.6)); bat=(t*0.95)%1.0
    y+=lei*tace*0.55*(np.exp(-((bat-0.08)/0.035)**2)+0.7*np.exp(-((bat-0.30)/0.04)**2))*(np.sin(2*np.pi*46*t)+0.45*np.sin(2*np.pi*128*t))
    # sei note, un dito bagnato su un bicchiere grande come una piazza
    note=[164.81,146.83,146.83,123.47,98.0,123.47]
    for k,f0 in enumerate(note):
        a=12.0+k*0.6; e=su(a,a+0.28)*np.exp(-np.clip(t-a-0.35,0,None)*1.25)*tace*(t<15.62)
        vib=1+0.0022*np.sin(2*np.pi*4.6*t+k+c*0.6); ph=2*np.pi*np.cumsum(f0*2*vib)/R
        y+=0.20*e*(np.sin(ph)+0.42*np.sin(2.756*ph+c)+0.20*np.sin(5.40*ph)+0.07*bp(w,2000,5000)*3)
    # esce: la luce che scende, il tocco di vinile
    y+=0.16*su(16.1,16.9)*(1-su(17.0,17.3))*np.sin(2*np.pi*np.cumsum(520-300*su(16.1,17.1))/R)
    d=np.clip(t-18.1,0,None); y+=(t>=18.1)*0.55*np.exp(-d*38)*(np.sin(2*np.pi*410*d)+0.5*np.sin(2*np.pi*980*d))
    # il mare scola, lo schianto della nave che si raddrizza
    y+=lp(w,2600)*0.75*su(19.05,19.5)*(1-su(19.9,22.4))
    d=np.clip(t-19.6,0,None); y+=(t>=19.6)*0.8*np.sin(2*np.pi*41*d)*np.exp(-d*2.4)
    y*=1-su(21.8,23)
    canali.append(y)
x=np.stack(canali,1); x=np.tanh(x*0.95)*0.92; x/=np.abs(x).max()/0.89
subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(R),'-ac','2','-i','-','-c:a','libvorbis','-q:a','5',sys.argv[1]],input=x.astype('<f4').tobytes(),check=True)
for a,b in[(0,3),(3.5,4.5),(6,8),(12,15.5),(15.65,16.05),(19.2,20)]:
    s=x[int(a*R):int(b*R)]; print(a,b,round(20*np.log10(np.sqrt((s**2).mean())+1e-9),1),'dB')
