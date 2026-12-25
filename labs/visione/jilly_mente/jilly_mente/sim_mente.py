# Modellino della mente di Jilly: udito, attenzione, tubi, tregue. Tempo a passi di 0,1 s.
import random, statistics as st
DT=0.1
PASSO={'cauto':dict(v=2.6,corre=0.05,bagnato=0.06,getto=0.03,aspira=0.02),
       'normale':dict(v=3.4,corre=0.30,bagnato=0.18,getto=0.08,aspira=0.05),
       'rumoroso':dict(v=5.0,corre=0.75,bagnato=0.38,getto=0.18,aspira=0.08)}
# forza dello stimolo (0..1) e raggio (m) dal bordo dell'acqua
S={'passo_asciutto':(0.03,4),'corsa_asciutto':(0.07,8),'passo_acqua':(0.10,10),'corsa_acqua':(0.16,16),
   'getto_s':(0.16,14),'aspira_s':(0.22,12)}
def partita(tipo,seme,minuti=20,lanterna=0.0,decadi=0.045,viene=0.70,tregua=25.0,tubi=6.0,avviso=3.5):
    r=random.Random(seme); p=PASSO[tipo]; t=0.0; a=0.0; fine=minuti*60
    corre=bagn=getto=asp=False; cambio=0; passo_t=0; ultimo=-99; arrivi=[]; battito=0; curiosa=0.0
    dist=6.0
    while t<fine:
        t+=DT
        if t>=cambio:
            corre=r.random()<p['corre']; bagn=r.random()<p['bagnato']; getto=r.random()<p['getto']; asp=(not getto) and r.random()<p['aspira']
            dist=r.uniform(1.0,14.0); cambio=t+r.uniform(1.5,4.0)
        passo_t-=DT
        def sente(k,m=1.0):
            f,R=S[k]; return f*m*max(0.0,1.0-(dist/R)**2)
        if passo_t<=0:
            passo_t=(1.3 if corre else 1.0)/(5.8 if corre else p['v'])
            k=('corsa_' if corre else 'passo_')+('acqua' if bagn else 'asciutto')
            a+=sente(k)
        if getto: a+=sente('getto_s')*DT
        if asp: a+=sente('aspira_s')*DT
        battito+=DT
        if lanterna>0 and battito>=2.5:
            battito=0; a+=0.10+0.10*lanterna
        a=min(1.0,max(0.0,a-decadi*DT))
        if a>0.35: curiosa+=DT
        if a>=viene and t-ultimo>=tregua:
            viaggio=max(1.5,r.uniform(6,30)/tubi)
            t+=viaggio+avviso+4.0
            arrivi.append(t); ultimo=t; a=0.25
    return arrivi,curiosa/fine
for lan in (0.0,1.0):
    print('lanterna piena' if lan else 'senza la sua acqua')
    for tipo in PASSO:
        n=[];inter=[];cur=[]
        for s in range(200):
            ar,c=partita(tipo,s,lanterna=lan); n.append(len(ar)); cur.append(c)
            inter+=[b-a for a,b in zip(ar,ar[1:])]
        q=sorted(inter)
        print(f"  {tipo:9s} arrivi in 20 min: media {st.mean(n):4.1f}  (min {min(n)}, max {max(n)});  fra un arrivo e l'altro: mediana {st.median(q) if q else float('nan'):5.0f} s, minimo {q[0] if q else float('nan'):4.0f} s;  tempo in ascolto {100*st.mean(cur):3.0f}%")
print('--- taratura')
import itertools
base=dict(S)
best=None
for g,dec,bat in itertools.product((0.45,0.55,0.65,0.75,0.85),(0.05,0.065,0.08,0.10),(0.35,0.5,0.7)):
    for k,(f,R) in base.items(): S[k]=(f*g,R)
    def part(tipo,seme,lan):
        # il battito della sua acqua scalato
        r=random.Random(seme); p=PASSO[tipo]; t=0.0;a=0.0;corre=bagn=getto=asp=False;cambio=0;passo_t=0;ultimo=-99;ar=[];batt=0;dist=6.0
        while t<1200:
            t+=DT
            if t>=cambio:
                corre=r.random()<p['corre'];bagn=r.random()<p['bagnato'];getto=r.random()<p['getto'];asp=(not getto) and r.random()<p['aspira'];dist=r.uniform(1,14);cambio=t+r.uniform(1.5,4)
            passo_t-=DT
            def sente(k):
                f,R=S[k]; return f*max(0.0,1.0-(dist/R)**2)
            if passo_t<=0:
                passo_t=(1.3 if corre else 1.0)/(5.8 if corre else p['v']); a+=sente(('corsa_' if corre else 'passo_')+('acqua' if bagn else 'asciutto'))
            if getto:a+=sente('getto_s')*DT
            if asp:a+=sente('aspira_s')*DT
            batt+=DT
            if lan>0 and batt>=2.5: batt=0;a+=bat*(0.10+0.10*lan)
            a=min(1,max(0,a-dec*DT))
            if a>=0.70 and t-ultimo>=30:
                t+=max(1.5,r.uniform(6,30)/6)+3.5+4;ar.append(t);ultimo=t;a=0.15
        return len(ar)
    m={ (tp,l): st.mean(part(tp,s,l) for s in range(24)) for tp in PASSO for l in (0,1)}
    target={('cauto',0):5,('normale',0):12,('rumoroso',0):21,('cauto',1):12,('normale',1):18,('rumoroso',1):25}
    e=sum((m[k]-target[k])**2 for k in target)
    if best is None or e<best[0]: best=(e,g,dec,bat,m)
e,g,dec,bat,m=best
print('guadagno',g,'decadimento',dec,'battito',bat,'errore',round(e,1))
for k,v in m.items(): print(k,round(v,1),'arrivi in 20 min -> uno ogni',round(1200/max(v,0.1)),'s')
print({k:(round(f*g,3),R) for k,(f,R) in base.items()}, 'battito', round(bat*0.1,3), round(bat*0.1,3))
