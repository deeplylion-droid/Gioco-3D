# manine di bambini sul vinile: solo ruvidita'
import numpy as np
from PIL import Image, ImageFilter
n=512; rng=np.random.default_rng(12); im=np.zeros((n,n)); yy,xx=np.mgrid[0:n,0:n]
def ell(cx,cy,a,b,ang):
    x=xx-cx; y=yy-cy; x=(x+n/2)%n-n/2; y=(y+n/2)%n-n/2; c,s=np.cos(ang),np.sin(ang); u=(x*c+y*s)/a; v=(-x*s+y*c)/b; return u*u+v*v,u*a,v*b
for k in range(7):
    cx,cy=rng.random(2)*n; ang=rng.uniform(-.7,.7); sc=rng.uniform(.8,1.05)*15; forza=rng.uniform(.5,1)
    def pt(dx,dy): c,s=np.cos(ang),np.sin(ang); return cx+dx*c*sc-dy*s*sc, cy+dx*s*sc+dy*c*sc
    parti=[(0,0,1.25,1.15,0)]+[(-1.05,-1.95,.30,.72,-.18),(-.38,-2.25,.31,.82,-.05),(.32,-2.2,.31,.80,.06),(.98,-1.85,.28,.66,.2),(-1.75,-.35,.33,.72,-1.0)]
    for dx,dy,a,b,rot in parti:
        px,py=pt(dx,dy); e,u,v=ell(px,py,a*sc,b*sc,ang+rot); m=np.clip(1.15-e,0,.35)/.35; cre=.55+.45*np.sin((np.hypot(u*1.3,v+6))*1.5); im=np.maximum(im,m*cre*forza)
im*=(.6+.4*rng.random((n,n)))
Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6)).save('/tmp/claude-0/s/039842774802/scratchpad/jilly_corpo/prova/ditate.png')
