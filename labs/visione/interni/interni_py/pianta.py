# Verifica della pianta nuova (coordinate Blender: x est, y nord). Rettangoli (x0,y0,x1,y1).
from PIL import Image, ImageDraw
OFF=(-9.7,40.9)  # interni -> mondo: X=x-9.7, Z=40.9-y
def dal_mondo(x0,z0,x1,z1): return (x0+9.7, 40.9-z1, x1+9.7, 40.9-z0)
esist={ # vani esistenti (interno) che restano
 'corridoio1':(0,0,22,2.6),'oltre_porta':(22.2,0.4,25,2.2),'scala_pompe':(16.2,-3.9,18.8,-0.2),
 'spogliatoi':(3,3,11,11),'docce':(3,11.2,8.2,14.6),'lavapiedi':(8.6,11.2,10.8,20.5),'gabbiotto':(11,14.6,13.2,17.4),
 'stanzino':(11.2,6.2,15.2,10.6)}
altri={ # altre zone allo stesso livello (y mondo 0), dalle note dei tecnici
 'C2 (z45-46.9)':dal_mondo(-16,45,8,46.9),'C3 (x-16..-14)':dal_mondo(-16,30.2,-14,45),
 'magazzino':dal_mondo(-18,20.2,-12,30.2),'sala grande':dal_mondo(-20,-24,20,20),
 'pianerottolo T':dal_mondo(-1,44.8,8.8,47)}
nuovi={'corridoio2 cabine':(-1.7,0.6,-0.2,12.9),'cabina pronta':(0.0,6.6,2.8,10.2),'biancheria':(0.0,11.4,2.8,12.9)}
M=0.20 # muro
def ov(a,b,m=0): return a[0]-m<b[2] and b[0]-m<a[2] and a[1]-m<b[3] and b[1]-m<a[3]
ok=True
for n,r in nuovi.items():
    for g in (esist,altri):
        for k,q in g.items():
            if ov(r,q,0.0): print('SOVRAPPOSTO',n,k); ok=False
            elif ov(r,q,M): print('  muro sottile fra',n,'e',k, 'distanza', round(max(q[0]-r[2],r[0]-q[2],q[1]-r[3],r[1]-q[3]),2))
print('sovrapposizioni:', 'nessuna' if ok else 'CI SONO')
# distanza libera a ovest del corridoio 2
for k,q in altri.items():
    print(k,[round(v,2) for v in q])
# lunghezza della strada: vecchia e nuova (assi)
import math
def L(p): return sum(math.dist(a,b) for a,b in zip(p,p[1:]))
vecchia=[(14.5,1.3),(6.8,1.3),(6.8,4),(8,8.45),(13.6,8.43),(10,9),(9.7,11.6),(9.7,20.6)]
nuova=[(14.5,1.3),(0.3,1.3),(-0.95,1.3),(-0.95,7.4),(1.0,7.6),(-0.95,7.6),(-0.95,12.1),(3.3,12.1),(5.6,11.6),(6.5,8),(8.4,3.9),(8.4,8.45),(13.6,8.43),(10,9),(9.7,11.6),(9.7,20.6)]
print('strada vecchia %.1f m, nuova %.1f m; a 3,3 m/s %.0f s e %.0f s'%(L(vecchia),L(nuova),L(vecchia)/3.3,L(nuova)/3.3))
# disegno
S=26; X0,Y0,X1,Y1=-6,-7,26,22
im=Image.new('RGB',(int((X1-X0)*S),int((Y1-Y0)*S)),'white'); d=ImageDraw.Draw(im)
def R(r,c,t=''):
    a=((r[0]-X0)*S,(Y1-r[3])*S); b=((r[2]-X0)*S,(Y1-r[1])*S)
    d.rectangle([a,b],fill=c,outline='black'); d.text((a[0]+3,a[1]+3),t,fill='black')
for k,r in altri.items(): R(r,(225,225,225),k)
for k,r in esist.items(): R(r,(200,215,235),k)
for k,r in nuovi.items(): R(r,(250,205,190),k)
for p,c in ((vecchia,'blue'),(nuova,'red')):
    d.line([((x-X0)*S,(Y1-y)*S) for x,y in p],fill=c,width=3)
im.save('/tmp/claude-0/s/039842774802/scratchpad/interni_pianta.png'); print(im.size)
