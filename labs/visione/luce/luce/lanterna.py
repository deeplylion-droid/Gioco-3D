import numpy as np
def srgb(l): return np.where(l<0.0031308,12.92*l,1.055*np.power(np.maximum(l,1e-9),1/2.4)-0.055)
def toe(x,c,mid=0.18):
    a=((1/mid)-1)*mid**c; t=x**c; t=t/(t+a); return np.where(x<mid,t,x)
def viola(x):
    y=x*.55+.45*(x*x*(3-2*x)); z=np.maximum(y,0)**1.12*.9; return y*.1+z*.9
def omni(d,r,decay): nd=(d/r)**4; nd=np.maximum(1-nd,0)**2; return nd*d**-decay
L=.2126*1+.7152*.45**2.2+.0722*.75**2.2     # luma lineare del rosa calmo
for litri in (5,10,20):
    k=np.sqrt(litri/20); e=1.6*k; r=2.2+4*k
    for oriz in (2,3,5,7):
        d=np.hypot(oriz,1.2); cos=1.2/d
        lin=omni(d,r,1.0)*e*L*cos*.22
        a=srgb(toe(np.array(lin*1.4),1.0))*255; b=viola(srgb(toe(np.array(lin),1.15)))*255
        print('%2d l  a %d m: scheda nuova %3.0f/255   catena di oggi in sala %3.0f/255'%(litri,oriz,a,b))
