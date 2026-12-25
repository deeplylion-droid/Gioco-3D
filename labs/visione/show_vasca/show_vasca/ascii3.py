import math
xs=list(range(-17,14)); righe=[-21,-19.4,-17.2,-15.5,-13.5,-12.4,-9.8,-8,-6,-5,-2.6,-1,0.4,2.6,5.1,7.5,9.8,12,14.6,16.5,18,20,22,24]
def cella(x,z):
    r=lambda x0,x1,z0,z1: x0<=x<=x1 and z0<=z<=z1
    sp={(5,-19.4):'H',(0,-19.4):'q',(6,-12.4):'C',(-10,-2.6):'B',(-16,9.8):'A',(-9,-9.8):'D',(0,18):'P'}
    if (x,z) in sp: return sp[(x,z)]
    for n,(gx,gz) in {'1':(-1,9.8),'2':(1,5.1),'3':(1,-5),'4':(3,-9.8)}.items():
        if z==gz and abs(x-gx)<=1: return n
    if z==-13.5 and x in(-4,-2,0,2,4): return '!'
    if math.hypot(x,z)<=2.7 and z>-2.6: return 'I'
    if x==-9 and z==-6: return '|'
    if r(-3,2,-17.25,-13.8): return '~'
    if r(-9,9,-13,13): return '~'
    if r(-11,-10,-7,-5) or r(-15,-11,-8.6,-3.4): return '~'
    if r(-15,-11,7.4,12.4): return '~'
    if r(-14,-5,13,15): return '='
    if r(-8,8,17.4,23): return 't'
    if r(-9,9,-22,-13): return '.'
    if x in(11,12) and r(11,12,-22,25): return 'g'
    if x==10 and z in(-9.8,-5,0.4,5.1): return '#'
    if r(-17,9,13,17): return ','
    if r(-8,8,23,25): return ','
    return ' '
for z in righe: print(('%6.1f  '%z+''.join(cella(x,z) for x in xs)).rstrip())
