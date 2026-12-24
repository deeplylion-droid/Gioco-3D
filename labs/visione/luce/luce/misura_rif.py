import sys,glob,os
import numpy as np
from PIL import Image
for f in sys.argv[1:]:
    im=Image.open(f).convert('RGB'); a=np.asarray(im).astype(np.float32)/255
    L=(a*[0.2126,0.7152,0.0722]).sum(-1)*100
    v=L.ravel(); H,W=L.shape
    yy,xx=np.mgrid[0:H,0:W]
    fr=(yy>H*0.60)&(abs(xx-W/2)<W*(0.10+0.30*(yy-H*0.60)/(H*0.40)))
    p=lambda q:np.percentile(v,q)
    print('%-34s %dx%d p5 %.1f p50 %.1f p95 %.1f p99 %.1f | <2 %.0f%% <4 %.0f%% >10 %.0f%% >25 %.0f%% >60 %.1f%% | strada %.1f'%(os.path.basename(f),W,H,p(5),p(50),p(95),p(99),(v<2).mean()*100,(v<4).mean()*100,(v>10).mean()*100,(v>25).mean()*100,(v>60).mean()*100,np.median(L[fr])))
