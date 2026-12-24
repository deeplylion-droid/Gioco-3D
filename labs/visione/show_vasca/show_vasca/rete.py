"""Prova della regola della sigla (vasca dello spettacolo): lei, la rete dell'acqua, la grata, la spina.
Passo 0,05 s. Strategie scritte: esperto, prima volta, sbagliate. Dice chi muore, con quanto margine."""
import math, itertools
V_M,V_C=4.5,3.6            # lei in vasca / nei canali (m/s)
SENTE=0.8                  # reazione alla musica
INTRO,FRASE=2.5,15.0       # 4 battiti d'intro + 6 battute a 96 BPM
ASPETTA=1.5                # finita la musica aspetta il bis
AVVISO,PRESA=3.5,3.2       # AcquaDiLei: avviso; dal silenzio alla presa
GRATA_REGGE=12.0           # quanto regge la grata chiusa con lei dentro
SPINA_GELO=1.2             # la musica tagliata: resta immobile
PORTATA=3.6
P={'M0':(5,0),'Wb':(-6.2,9.8),'Wg':(-6.2,12.5),'Wa':(-13.5,12.5),'W':(-13.5,8.0),
   'Eb':(8.0,-6.0),'Eg':(10.6,-6.0),'E':(12.4,-4.6),'Sb':(-4.2,-10.0),'S':(-3.6,-13.6)}
POS={'grigliato':(-6,12.6),'bordo':(0,11.4),'G1':(-1.6,8.13),'G2':(1.5,4.53),'isola':(0,0),'G3':(-2.2,-4.25),
     'G4':(2.6,-5.9),'G5':(-1.6,-8.1),'approdo':(-1.6,-11.8),'botola':(3.6,-15.8)}
CANALI={('Wb','Wg'),('Wg','Wa'),('Wa','W'),('Eb','Eg'),('Eg','E'),('Sb','S')}
def dist(a,b): return math.hypot(a[0]-b[0],a[1]-b[1])
def tappe(cassa,da,grata_aperta):
    """la strada solo per acqua aperta, dal punto in vasca 'da' alla cassa; se chiusa si ferma alla grata"""
    if cassa=='A': r=['Wb','Wg','Wa','W']
    elif cassa=='C': r=['Sb','S']
    else: r=['Eb','Eg','E'] if grata_aperta else ['Eb']
    pts=[('da',da)]+[(n,P[n]) for n in r]; t=0
    for (n0,p0),(n1,p1) in zip(pts,pts[1:]):
        t+=dist(p0,p1)/(V_C if (n0,n1) in CANALI else V_M)
    return t,r[-1]
def ritorno(da,verso):
    """dal bacino al punto in vasca piu' vicino al giocatore"""
    r={'W':['W','Wa','Wg','Wb'],'E':['E','Eg','Eb'],'S':['S','Sb'],'Eb':['Eb']}[da]
    t=0
    for a,b in zip(r,r[1:]): t+=dist(P[a],P[b])/V_C
    return t+dist(P[r[-1]],verso)/V_M
def cammino(chi,seq):
    """tempi del giocatore: esperto corre e salta, prima volta cammina ed esita"""
    v,salto,esita={'esperto':(5.0,0.35,0.15),'prima':(3.4,0.45,1.7)}[chi]
    t=0; out=[(seq[0],0)]
    for a,b in zip(seq,seq[1:]):
        t+=dist(POS[a],POS[b])/v+ (salto+esita if b not in('bordo','botola') else 0.0)
        out.append((b,t))
    return out
def prova(nome,chi,cassa,lei_da,seq,parte,grata=False,chiudi=False,spina_a=None,fine_sicura='isola'):
    """lei in 'lei_da' quando il getto colpisce la cassa a t=0; il giocatore parte a t=parte (o quando lei entra nel canale)"""
    ta,dove=tappe(cassa,lei_da,grata); ta+=SENTE
    fine=INTRO+FRASE
    passi=cammino(chi,seq); t_g=[(n,t+parte) for n,t in passi]
    if spina_a: fine=min(fine,[t for n,t in t_g if n==spina_a][0])
    attesa=SPINA_GELO if spina_a else ASPETTA
    if dove=='Eb':      # la grata la ferma: resta in vasca, sente il giocatore appena e' sull'acqua
        libera=[t for n,t in t_g if n.startswith('G')][0]
        meta=[POS[n] for n,_ in t_g if n.startswith('G')][1]
        arrivo=max(libera,ta)+dist(P['Eb'],meta)/V_M
    else:
        t0=max(fine,ta)+attesa
        if cassa=='B' and chiudi: t0+=GRATA_REGGE
        meta=[POS[n] for n,_ in t_g if n.startswith('G')][-1]
        arrivo=t0+ritorno(dove,meta)
        if cassa=='C': arrivo=min(arrivo,ta+1.6)   # e' gia' all'approdo quando arrivi
    presa=arrivo+AVVISO+PRESA
    if cassa=='C': presa=[t for n,t in t_g if n=='approdo'][0]+PRESA*0.5 if seq[-1]!='isola' else presa
    salvo=[t for n,t in t_g if n==fine_sicura][0]
    print(f'  {nome:46s} lei alla cassa {ta:4.1f}  musica fino a {fine:4.1f}  salvo a {salvo:4.1f}  presa a {presa:5.1f}  '+('OK margine %.1f'%(presa-salvo) if presa>salvo else 'MORTE'))
    return presa-salvo
print('TRAVERSATA 1 (cassa A, dal grigliato; si parte quando lei ti passa sotto i piedi)')
s1=['grigliato','bordo','G1','G2','isola']
for chi in('esperto','prima'):
    for da,l in(((-4.95,8),'vicina'),((5,0),'a est'),((0,-9),'in fondo')):
        t,_=tappe('A',da,False); passa=SENTE+dist(da,P['Wb'])/V_M+dist(P['Wb'],P['Wg'])/V_C
        prova(f'A, {chi}, lei {l} (parto a {passa:.1f})',chi,'A',da,s1,passa+0.3)
print('  senza chiamarla: lei ti sente al bordo -> avviso 3,5 + presa 3,2 = 6,7 s dal primo gommone')
print('TRAVERSATA 2 (dall isola)')
s2=['isola','G3','G4','G5','approdo','botola']
for chi in('esperto','prima'):
    prova(f'B aperta, {chi}, spina a G4, grata APERTA',chi,'B',(5,0),s2,3.0,True,False,'G4','botola')
    prova(f'B aperta, {chi}, spina a G4, grata CHIUSA dietro',chi,'B',(5,0),s2,6.5,True,True,'G4','botola')
    prova(f'B con la grata chiusa (trappola 1), {chi}',chi,'B',(5,0),s2,3.0,False,False,None,'botola')
    prova(f'C (trappola 2), {chi}',chi,'C',(5,0),s2,3.0,True,False,None,'botola')
for chi in('esperto','prima'):
    print(chi,'cammino 1:',[(n,round(t,1)) for n,t in cammino(chi,s1)]); print(chi,'cammino 2:',[(n,round(t,1)) for n,t in cammino(chi,s2)])
