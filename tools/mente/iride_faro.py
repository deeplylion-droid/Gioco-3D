#!/usr/bin/env python3
"""Disegno del faro: l'iride di lei proiettata dalla sua luce (godot/assets/lei/iride_faro.png, 512x512)."""
import numpy as np, os
from PIL import Image, ImageFilter
N=512; r=np.random.default_rng(7)
y,x=np.mgrid[0:N,0:N]; u=(x-N/2+.5)/(N/2); v=(y-N/2+.5)/(N/2)
R=np.hypot(u,v); A=np.arctan2(v,u)
def rumore(a,f,seme):
    t=np.random.default_rng(seme).random(f); k=(a+np.pi)/(2*np.pi)*f; i=np.floor(k).astype(int); q=k-i; q=q*q*(3-2*q)
    return t[i%f]*(1-q)+t[(i+1)%f]*q
fibre=.45*rumore(A+.10*np.sin(R*9),140,1)+.35*rumore(A-.06*np.sin(R*14),61,2)+.2*rumore(A,17,3)
def sm(a,b,t): t=np.clip((t-a)/(b-a),0,1); return t*t*(3-2*t)
pupilla=sm(.20,.30,R)                                  # il centro resta illuminato: la regola e l'immagine sono la stessa
iride=sm(.24,.34,R)*(1-sm(.80,.90,R))
limbo=np.exp(-((R-.84)/.045)**2)
L=.70+.16*pupilla+iride*(fibre-.55)*.62-.30*limbo+.10*np.exp(-((R-.31)/.03)**2)
L*=1-sm(.90,1.0,R)
L=np.clip(L,0,1)
rosa=np.stack([L,L*(.90-.16*iride*(1-fibre)),L*(.95-.05*iride)],-1)
im=Image.fromarray((np.clip(rosa,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.1))
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','godot','assets','lei','iride_faro.png'))
