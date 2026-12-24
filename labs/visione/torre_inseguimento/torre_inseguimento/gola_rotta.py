# La Gola: linee dei tubi nuovi e partitura, con la simulazione del binario (tempi, velocita, angolo in curva).
import json, math
G=9.8; KF=0.35; R=0.78; RC=R-0.33
# (nome, metri, giro in gradi (+ a sinistra), pendenza a fine tratto (gradi in giu), v corrente m/s, distanza di lei voluta, nota)
PEZZI={
 # nome, metri, giro, pendenza finale, v corrente, attrito 1/s, distanza voluta di lei, nota
 "G1":[("risucchio",12,0,3,3.0,0.6,99,"l'acqua si ritira"),("ciglio",10,0,36,3.5,0.35,60,""),("salto",22,0,36,6,0.35,40,"primo salto"),
       ("risale",14,20,6,10,0.35,26,""),("anelli_a",40,150,6,11,0.45,20,"anelli di colore"),("anelli_b",40,-150,6,11,0.45,16,""),("dritto",30,0,5,11,0.45,14,"mani turchesi, bivio di corpo"),
       ("chicane_a",24,-100,5,11,0.45,12,""),("chicane_b",20,90,4,10,0.45,11,""),("uscita",22,0,3,7,0.6,10,"sipario, vasca 1")],
 "G2":[("via",10,0,12,7,0.35,16,""),("curvone",50,-200,7,11,0.45,11,"lei dietro"),("affiancata",56,25,5,11,0.45,99,"lei nel tubo accanto"),
       ("buio_scafo",12,0,3,10,0.6,99,""),("anello_a",18,0,2,9.5,0.6,99,"fuori dallo scafo"),("anello_b",60,150,2,9.5,0.6,99,"il mare"),
       ("anello_c",18,0,3,9.5,0.6,99,"l'occhio"),("rientro",14,0,12,11,0.45,22,"flash della foto"),("verso_v2",36,-90,3,7,0.6,14,"sipario, vasca 2")],
 "G3":[("via",10,0,12,7,0.35,14,""),("tuffo",30,-90,22,9,0.4,10,""),("cuscino",4,0,8,9,0.6,9,"ti gira"),("spalle_a",36,70,5,9.5,0.6,8,"primo affondo"),
       ("spalle_b",36,-80,5,9.5,0.6,6.5,"secondo affondo"),("spalle_c",34,50,5,9.5,0.6,5.5,"terzo affondo, fine del tubo")],
 "G4":[("via",8,0,14,8,0.35,9,""),("spirale",90,720,8,13,0.45,6,"la piu veloce"),("muore",16,20,1.5,4.5,1.5,12,"l'acqua muore, le luci muoiono"),
       ("nero",24,-15,1.5,4.0,1.5,99,"silenzio"),("braccia",36,0,3,4.0,1.5,99,"lei in fondo, a braccia aperte"),("botola",9,60,38,8,0.4,99,"sipario, bacino")],
}
def linea(pezzi,passo=0.5):
    p=[0.0,0.0,0.0]; h=0.0; pend=pezzi[0][3]; out=[tuple(p)]; info=[]; s=0
    for nome,L,giro,pe,vc,kf,gap,nota in pezzi:
        n=int(round(L/passo)); p0=pend
        for i in range(n):
            u=(i+0.5)/n
            a=p0+(pe-p0)*min(1,u*L/ min(L,8.0)) if L>8 else p0+(pe-p0)*u
            # curva con raccordi (dolce all'inizio e alla fine)
            w=6*u*(1-u) if abs(giro)<200 else 1.0
            h+=math.radians(giro)/n*w
            c=math.cos(math.radians(a))
            p=[p[0]+math.cos(h)*c*passo,p[1]+math.sin(h)*c*passo,p[2]-math.sin(math.radians(a))*passo]
            out.append(tuple(p)); s+=passo
        info.append((nome,s-L,s,vc,kf,gap,nota)); pend=pe
    return out,info
def corri(pts,info,v0,passo=0.5,dt=1/120):
    s=0;v=v0;t=0;th=0;om=0;log=[];tempi={};L=passo*(len(pts)-1);vm=0;thm=0
    def tang(i): 
        i=max(1,min(len(pts)-2,i)); a=pts[i-1];b=pts[i+1]; d=[b[k]-a[k] for k in range(3)]; m=math.sqrt(sum(x*x for x in d)); return [x/m for x in d]
    k=0
    while s<L-0.01 and t<200:
        i=int(s/passo); tt=tang(i); t2=tang(i+3)
        while k<len(info) and s>=info[k][1]:
            tempi[info[k][0]]=(t,v); k+=1
        vc=info[max(0,k-1)][3]; KF=info[max(0,k-1)][4]
        h1=math.atan2(tt[1],tt[0]);h2=math.atan2(t2[1],t2[0]); dh=(h2-h1+math.pi)%(2*math.pi)-math.pi
        kap=dh/(3*passo)
        v+= (G*(-tt[2]) - KF*(v-vc))*dt; v=max(1.0,min(v,20))
        # pendolo nel tubo: th>0 = sale a destra quando si gira a sinistra
        acc=(v*v*kap/RC)*math.cos(th)-(G/RC)*math.sin(th)-4.5*om
        om+=acc*dt; th+=om*dt
        thm=max(thm,abs(math.degrees(th))); vm=max(vm,v)
        s+=v*dt; t+=dt; log.append((t,s,v,math.degrees(th)))
    return t,vm,thm,tempi,log
if __name__=="__main__":
    tot=0;Lt=0;out={}
    for g,pz in PEZZI.items():
        pts,info=linea(pz); v0={"G1":3.0,"G2":4.0,"G3":4.0,"G4":6.0}[g]
        t,vm,thm,tempi,log=corri(pts,info,v0)
        L=0.5*(len(pts)-1); tot+=t; Lt+=L
        print("%s  %.0f m  %.1f s  max %.1f m/s (%.0f km/h)  angolo max %.0f gradi  dislivello %.1f m"%(g,L,t,vm,vm*3.6,thm,-pts[-1][2]))
        nomi=[x[0] for x in info]
        for a,b in zip(nomi,nomi[1:]+[None]):
            ta,va=tempi[a]; tb=tempi[b][0] if b else t
            print("   %-12s da %5.1f s  dura %4.1f s  v %4.1f"%(a,ta,tb-ta,va))
        out[g]={"punti":[[round(x,3) for x in p] for p in pts],"tratti":[list(i) for i in info]}
    print("totale tubi %.0f m, %.1f s, media %.1f m/s"%(Lt,tot,Lt/tot))
    json.dump(out,open("proto/gola.json","w"))
