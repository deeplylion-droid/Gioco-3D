import math
xs=list(range(-17,18)); righe=[-21,-19.5,-17.9,-15.5,-13.5,-12.2,-9.9,-8,-6,-4.6,-2.6,-1,0.4,2.6,5.1,7.5,9.8,12,14.6,16.5,18,20,22,24]
def cella(x,z):
    r=lambda x0,x1,z0,z1: x0<=x<=x1 and z0<=z<=z1
    if (x,z)==(5,-19.5): return 'H'
    if (x,z)==(-1,-19.5): return 'q'
    if (x,z)==(-6,-12.2): return 'C'
    if (x,z)==(10,-2.6): return 'B'
    if (x,z)==(-16,9.8): return 'A'
    if (x,z)==(9,-9.9): return 'D'
    if (x,z)==(0,18): return 'P'
    for n,(gx,gz) in {'1':(-1,9.8),'2':(1,5.1),'3':(1,-4.6),'4':(3,-9.9)}.items():
        if z==gz and abs(x-gx)<=1: return n
    if z==-13.5 and x in(-4,-2,-1,1,3): return '!'
    if math.hypot(x,z)<=2.7 and z>-2.6: return 'I'
    if x==9 and z in(-6,): return '|'
    if r(-3,2,-17.95,-13.8): return '~'
    if r(-9,9,-13,13): return '~'
    if r(10,11,-7,-5) or r(11,15,-8.6,-3.4): return '~'
    if r(-15,-11,7.4,12.4): return '~'
    if r(-14,-5,13,15): return '='
    if r(-8,8,17.4,23): return 't'
    if r(-9,9,-22,-13): return '.'
    if r(-17,17,13,17): return ','
    if r(-8,8,23,25): return ','
    if x in(-10,10) and r(-10,10,-13,13): return ','
    return ' '
for z in righe: print(('%6.1f  '%z+''.join(cella(x,z) for x in xs)).rstrip())
