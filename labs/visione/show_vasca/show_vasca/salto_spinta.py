"""Salto con la spinta del getto verso il basso (water_pack.gd:_apply_boost), stessa fisica del Player a 60 Hz.
Stampa la gittata orizzontale del centro del corpo, a parità di quota, per varie quote di arrivo."""
import math
G=9.8; DT=1/60
def salto(v, down, attacco, arrivo_dy=0.0, spin=0.12, acc=16.0, vmax=2.5, tempo=0.35, mindown=0.55, boost=True):
    vy=math.sqrt(2*G*1.0); y=0.0; x=0.0; t=0.0; left=tempo; flow=0.0; ymax=0
    while True:
        # Player._move_on_ground: gravita' poi move_and_slide; il pack gira dopo/prima (differenza di un tick)
        if t>0: vy-=G*DT
        y+=vy*DT; x+=v*DT; t+=DT; ymax=max(ymax,y)
        if boost and t>=attacco:
            flow=min(1.0,flow+DT/spin)
            if down>=mindown and left>0 and vy<vmax:
                left-=DT
                vy=min(vy+acc*down*flow*DT,vmax)
        if vy<0 and y<=arrivo_dy: return x,t,ymax
        if t>5: return None
for nome,v in (('di passo',3.4),('di corsa',5.8)):
    base=salto(v,1,9,boost=False)
    print(f'{nome}: senza spinta {base[0]:.2f} m in {base[1]:.2f} s')
    for down in (0.55,0.7,0.85,1.0):
        m=max((salto(v,down,a/60) for a in range(0,70)),key=lambda r:r[0])
        print(f'   spinta con lancia a {math.degrees(math.asin(down)):.0f} gradi in giu: {m[0]:.2f} m in {m[1]:.2f} s, quota massima {m[2]:.2f}')
