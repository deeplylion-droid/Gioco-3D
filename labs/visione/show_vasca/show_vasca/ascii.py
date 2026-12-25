import math
# 1 carattere = 1 m in x (da -18 a 18), 1 riga = 1.5 m in z (da -22 a 25)
xs=list(range(-18,19)); zs=[-22+1.5*i for i in range(32)]
def cella(x,z):
    def r(x0,x1,z0,z1): return x0<=x<=x1 and z0<=z<=z1
    for n,(gx,gz) in {'1':(-1.0,9.83),'2':(0.9,5.09),'3':(-0.9,-5.09),'4':(1.0,-9.83)}.items():
        if abs(x-gx)<=1.3 and abs(z-gz)<=0.76: return n if abs(x-gx)<0.6 else 'o'
    if math.hypot(x,z)<=2.1: return 'I'
    for n,(px,pz) in {'A':(-15.8,9.6),'B':(10.4,-2.6),'C':(-5.2,-13.2),'D':(9.0,-9.3)}.items():
        if abs(x-px)<=0.5 and abs(z-pz)<=0.75: return n
    if abs(x-5)<=1 and abs(z+18.4)<=0.75: return 'H'
    if x==9 and -7.4<=z<=-4.6: return '|'
    if r(-9,9,-13,13): 
        return '~'
    if r(10,11,-7.4,-4.6) or r(11,15.5,-8.6,-3.4): return '~'
    if r(-16,-11.2,7.5,12.4): return '~'
    if r(-15,-5,13.0,15.7): return '='
    if r(-4.4,0,-17,-13.5): return '~'
    if r(-9,9,17.4,24): return 'T' 
    if z<-13 : return '.' if r(-9,9,-22,-13) else ' '
    if r(-17,17,13,17): return ','
    if r(-11,-9.5,-13,13) or r(9.5,10.5,-13,13): return ','
    return ' '
for z in zs:
    print('%6.1f '%z+''.join(cella(x,z) for x in xs))
