# la coda (mi re re si sol si [do]) sulla griglia vera 5x5: colore = (colonna + 2*riga) mod 5
seq=['mi','re','re','si','sol','si','do']; import itertools
def strade(mappa):
    col=lambda c,r: mappa[(c+2*r)%5]
    n={(c,r):1 for c in range(5) for r in range(5) if col(c,r)==seq[0]}; part=len(n)
    for a,b in zip(seq,seq[1:]):
        m={}
        for (c,r),k in n.items():
            if a==b: m[(c,r)]=m.get((c,r),0)+k; continue
            for dc in (-1,0,1):
                for dr in (-1,0,1):
                    q=(c+dc,r+dr)
                    if (dc or dr) and 0<=q[0]<5 and 0<=q[1]<5 and col(*q)==b: m[q]=m.get(q,0)+k
        n=m
    return sum(n.values()),part
r=[strade(p) for p in itertools.permutations(['mi','re','si','sol','do'])]; print('per ogni modo di assegnare le note ai colori: strade min %d max %d, partenze %d'%(min(x[0] for x in r),max(x[0] for x in r),r[0][1]))
