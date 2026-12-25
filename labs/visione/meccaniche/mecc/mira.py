import math
# punta della lancia rispetto alla camera: view_offset (0.24,-0.3,-1.15) (lancia_c1.tscn), convergenza 6 m (water_pack.gd), 27 m/s e g 9.8 (getto_potente.gd B)
m=(0.24,-0.30,-1.15); conv=6.0; v=27.0; g=9.8
d=(0-m[0],0-m[1],-conv-m[2]); L=math.sqrt(sum(x*x for x in d)); u=[x/L for x in d]
print("dist  laterale  verticale  tempo_volo")
for z in (3,4,6,8,10,12,13.5,15,18,20):
    # tempo per arrivare al piano z
    t=(z+m[2])/(-u[2]*v)
    x=m[0]+u[0]*v*t; y=m[1]+u[1]*v*t-0.5*g*t*t
    print(f"{z:5.1f} {x:+.2f} m   {y:+.2f} m   {t:.3f} s   errore {math.hypot(x,y):.2f} m")
# giro di 180 gradi con la levetta tutta spinta: 150 gradi/s (player.gd)
print("giro 180 levetta:",180/150.0,"s")
# svuotare la piscina
print("piscina 4 zainate:",4*(20/10.0+0.35+0.12/2+20/6.0),"s di sola pompa")
# respinta: carica + volo + mezzo secondo
for z in (3,8):
    print("respinta a",z,"m:",0.35+z/27.0+0.5)
