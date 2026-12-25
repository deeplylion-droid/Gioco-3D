import glob,numpy as np
from PIL import Image
from griglia_misure import misura
ref=['ok_corridoio','ok_stanzino','ok_tornello','ok_sala_a','ok_sala_b','ok_sala_c','ok_sala_d','sala_lampo','fiume_a','lei_vasca','lei_sb1','lei_incombe','acq_bimbo','fin_foglio','caric']
print(f"{'immagine':14s} <4  <6  med  p95  p99 dom% 2a% miniStd stacca% piatti%")
for n in ref:
    r=misura(Image.open(f'repo/{n}.jpg'))
    print(f"{n:14s} {r['sotto4']:3.0f} {r['sotto6']:3.0f} {r['med']:4.1f} {r['p95']:4.0f} {r['p99']:4.0f} {r['dom']:4.0f} {r['seconda']:3.0f} {r['mini_std']:6.1f} {r['mini_stacca']:6.0f} {r['piatti']:6.0f}")
r=misura(Image.open('/home/user/lettura/scatti/titolo.jpg')); print('titolo061     ',{k:round(float(v),1) for k,v in r.items()})
