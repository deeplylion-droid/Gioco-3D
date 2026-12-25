import numpy as np
from PIL import Image
D='/home/user/lettura/scatti/fasce/'
def T(f,i):
    im=np.asarray(Image.open(D+f+'.jpg').convert('RGB')).astype(np.float32)/255
    r,c=divmod(i,3); return im[r*270:(r+1)*270,c*480:(c+1)*480]
def L(t): return (t*[0.2126,0.7152,0.0722]).sum(-1)[16:]*100
# g005 e,n,o,s : accesa_00 riquadri 0..3 ; buio_00 riquadri 0..3
# g007 e,n,o,s : accesa_00 4,5 accesa_01 0,1 ; buio_01 2,3,4,5
# g009 e,n,o,s : accesa_01 2,3,4,5 ; buio_02 4,5 buio_03 0,1
# g011 e,n,o,s: accesa_02 0,1,2,3 ; buio_04 0,1,2,3
co=[('g005',[('sala_accesa_00',k) for k in range(4)],[('sala_risolta_buio_00',k) for k in range(4)]),
('g007',[('sala_accesa_00',4),('sala_accesa_00',5),('sala_accesa_01',0),('sala_accesa_01',1)],[('sala_risolta_buio_01',k) for k in range(2,6)]),
('g009',[('sala_accesa_01',k) for k in range(2,6)],[('sala_risolta_buio_02',4),('sala_risolta_buio_02',5),('sala_risolta_buio_03',0),('sala_risolta_buio_03',1)]),
('g011',[('sala_accesa_02',k) for k in range(4)],[('sala_risolta_buio_04',k) for k in range(4)])]
for n,a,b in co:
    for (fa,ia),(fb,ib),d in zip(a,b,'enos'):
        A,B=T(fa,ia),T(fb,ib); la,lb=L(A),L(B)
        print(n,d,'media accese %.1f buio %.1f  diff media assoluta %.2f  max %.0f'%(la.mean(),lb.mean(),np.abs(la-lb).mean(),np.abs(la-lb).max()))
