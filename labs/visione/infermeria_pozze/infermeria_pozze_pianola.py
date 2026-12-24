# verifica: le prime due battute della sigla (minore) si suonano nuotando sotto la griglia 5x5?
from itertools import permutations
N=5
col=lambda c,r:(c+2*r)%N   # EnigmaPozze.colore_di
nomi=["arancione","rosa","viola","turchese","bianco_latte"]
# battute 1-2 della sigla (genera_musica.FRASE_A_1_6) nel minore: Mib Sol Do [Si] Lab Sol | Lab Sol Mib Do Re Mib ; il Si non c'e' fra le cinque
base=["Mib","Sol","Do",None,"Lab","Sol","Lab","Sol","Mib","Do","Re","Mib"]
note=["Do","Re","Mib","Sol","Lab"]
def vicine(c,r,diag=True):
    for dc in(-1,0,1):
        for dr in(-1,0,1):
            if (dc,dr)==(0,0): continue
            if not diag and dc and dr: continue
            if 0<=c+dc<N and 0<=r+dr<N: yield c+dc,r+dr
def cammini(seq,ass,diag):
    inv={n:i for n,i in ass.items()}
    out=0; es=None
    front={}
    for c in range(N):
        for r in range(N):
            if col(c,r)==inv[seq[0]]: front[(c,r)]=[(c,r)]
    conta={k:1 for k in front}
    for n in seq[1:]:
        nf={}; nc={}
        for k,p in front.items():
            for v in vicine(*k,diag):
                if col(*v)==inv[n]:
                    nc[v]=nc.get(v,0)+conta[k]
                    nf.setdefault(v,p+[v])
        front,conta=nf,nc
        if not front: return 0,None
    k=next(iter(front)); return sum(conta.values()),front[k]
for diag in(False,True):
    ok=0
    for p in permutations(range(5)):
        ass=dict(zip(note,p))
        for sost in note:
            seq=[sost if x is None else x for x in base]
            if any(a==b for a,b in zip(seq,seq[1:])): continue
            n,_=cammini(seq,ass,diag)
            if n: ok+=1; break
    print("diagonali" if diag else "solo ortogonali","assegnazioni buone:",ok,"su 120")
# vincolo: rosa=Do, bianco latte=Mib (restano dopo la soluzione giusta: Mib-Do, il cucu')
print("--- con rosa=Do e bianco latte=Mib")
for p in permutations([0,2,3]):
    ass={"Do":1,"Mib":4,"Re":p[0],"Sol":p[1],"Lab":p[2]}
    for sost in("Re","Sol","Mib","Lab"):
        seq=[sost if x is None else x for x in base]
        if any(a==b for a,b in zip(seq,seq[1:])): continue
        for diag in(False,True):
            n,es=cammini(seq,ass,diag)
            print({k:nomi[v] for k,v in ass.items()},"Si->",sost,"diag" if diag else "orto","percorsi",n, es if n else "")
# ogni pozza ha fra le vicine tutti gli altri 4 colori?
for diag in(False,True):
    q=[len({col(*v) for v in vicine(c,r,diag)}) for c in range(N) for r in range(N)]
    print("colori diversi fra le vicine","diag" if diag else "orto","min",min(q),"max",max(q),"pozze con 4:",q.count(4))
print("rosa:",[(c,r) for r in range(N) for c in range(N) if col(c,r)==1],"bianco:",[(c,r) for r in range(N) for c in range(N) if col(c,r)==4])
print("riga nord:",[nomi[col(c,0)] for c in range(N)],"riga sud:",[nomi[col(c,4)] for c in range(N)])
