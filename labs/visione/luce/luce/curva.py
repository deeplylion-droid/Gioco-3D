import numpy as np
# AgX di Godot 4.6+/4.7 (curva allenwp), solo la parte bassa: la stessa per i neri
def srgb(l): 
    l=np.asarray(l,float); return np.where(l<0.0031308,12.92*l,1.055*np.power(np.maximum(l,1e-9),1/2.4)-0.055)
def toe(x,c,mid=0.18):
    a=((1/mid)-1)*mid**c
    t=x**c; return t/(t+a)
def pass_viola(x,contr=0.45,tinta=0.9):
    # colore_viola.gdshader sui grigi (tono: contrasto a S, poi ^1.12*0.9)
    y=x*(1-contr)+contr*(x*x*(3-2*x))
    z=np.maximum(y,0)**1.12*0.9
    return y*(1-tinta)+z*tinta
print('luce lineare -> schermo (segnale %) con contrasto AgX 1.00 / 1.15 (sala) / 1.20 (interni) / 1.25 (tecnici) ; poi col colore viola')
for x in [0.002,0.004,0.006,0.008,0.012,0.02,0.03,0.05,0.08,0.12,0.18]:
    r=[srgb(toe(x,c))*100 for c in (1.0,1.15,1.2,1.25)]
    print('%.3f  '%x,' '.join('%5.1f'%v for v in r),'  viola su 1.15: %.1f'%(pass_viola(r[1]/100)*100))
print('passaggio viola da solo: ')
for x in [2,3,4,5,8,10,15,20,30,40,60,80]:
    print(x,'->','%.1f'%(pass_viola(x/100)*100))
