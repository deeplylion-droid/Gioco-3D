"""Verifica dell'enigma come lo fara' il test automatico: tutti gli stati raggiungibili, niente vicoli ciechi,
la sigla e la grata sono necessarie, soluzione piu' corta. Stato: (giocatore, lei, grata, musica, A c'e', argano1, spina)"""
from collections import deque
CASSE={'bordo':['A','B'],'isola':['B','C'],'palco':['C']}      # da dove arriva il getto (pianta2.py)
def mosse(s,vieta=()):
    g,lei,grata,mus,a,arg,spina=s
    out=[]
    if g=='fuori': return out
    # suonare una cassa
    if mus is None and lei in('M','S','E') :
        for c in CASSE[g]:
            if c in vieta or (c=='A' and not a): continue
            dove={'A':'W','C':'S','B':'E' if grata else 'M'}[c]
            out.append((f'suona {c}',(g,dove,grata,c,a,arg,spina)))
    # il disco della grata
    if g in('isola','palco') and 'disco' not in vieta:
        if grata and lei=='E': out.append(('chiudi la grata con lei dentro',(g,'Ech',False,mus,a,arg,spina)))
        elif lei!='Ech': out.append(('disco',(g,lei,not grata,mus,a,arg,spina)))
    # la musica finisce, lei torna (dalla grata chiusa la forza: resta aperta)
    if mus is not None or lei!='M':
        out.append(('la musica finisce',(g,'M',True if lei=='Ech' else grata,None,a,arg,spina)))
    # argano dell'isola: poi lei si porta via la cassa A e scoppia il canotto (indietro non si torna)
    if g=='isola' and not arg:
        if lei in('W','M','S'): out.append(('argano 1 (lei torna con la cassa in braccio)',(g,'M',grata,None,False,True,spina)))
        else: out.append(('argano 1',(g,lei,grata,mus,False,True,spina)))
    # traversate: il canotto e' al suo posto solo se lei e' fuori dalla vasca grande
    if g=='bordo' and lei!='M': out.append(('traversata 1',('isola',lei,grata,mus,a,arg,spina)))
    if g=='isola' and not arg and lei!='M': out.append(('torna al bordo',('bordo',lei,grata,mus,a,arg,spina)))
    if g=='isola' and arg and lei!='M':
        if lei=='S': out.append(('traversata 2 verso di lei',('MORTE',lei,grata,mus,a,arg,spina)))
        else: out.append(('traversata 2 (la spina)',('palco',lei if lei=='Ech' else 'M',grata,None,a,arg,True)))
    if g=='palco': out.append(('argano 2',('fuori',lei,grata,mus,a,arg,spina)))
    return out
INIZIO=('bordo','M',False,None,True,False,False)
def esplora(vieta=()):
    visti={INIZIO:None}; coda=deque([INIZIO])
    while coda:
        s=coda.popleft()
        if s[0]=='MORTE': continue
        for n,t in mosse(s,vieta):
            if t not in visti: visti[t]=(s,n); coda.append(t)
    return visti
v=esplora(); fin=[s for s in v if s[0]=='fuori']; print('stati raggiungibili',len(v),' finali',len(fin),' morti possibili',sum(s[0]=='MORTE' for s in v))
# soluzione piu' corta
s=min(fin,key=lambda s:0); 
cammini=[]
for f in fin:
    p=[];x=f
    while v[x]: p.append(v[x][1]); x=v[x][0]
    cammini.append(p[::-1])
print('soluzione piu\' corta:',' > '.join(min(cammini,key=len)))
# niente vicoli ciechi: da ogni stato vivo si arriva alla fine
def arriva(s):
    vis={s};c=deque([s])
    while c:
        x=c.popleft()
        if x[0]=='fuori': return True
        if x[0]=='MORTE': continue
        for n,t in mosse(x):
            if t not in vis: vis.add(t);c.append(t)
    return False
ciechi=[s for s in v if s[0] not in('MORTE',) and not arriva(s)]
print('vicoli ciechi:',len(ciechi),ciechi[:5])
for viet in(('A',),('B',),('disco',),('C',),('A','B','C')):
    e=esplora(viet); print('senza',viet,'-> si esce?',any(s[0]=='fuori' for s in e))
