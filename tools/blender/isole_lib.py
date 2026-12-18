"""Pezzi staccati dentro una mesh (revisione dei difetti del 18 dicembre, controllo tools/blender/controllo_isole.py):
le isole (parti connesse) di un modello Meshy o costruito a pezzi che restano a qualche millimetro dal corpo, si
avvicinano fino a toccarlo. Si usa sui modelli importati prima di metterli in scena (il secchio gigante, i tubi
galleggianti): nel modello finito ogni pezzo tocca il corpo, come chiede il controllo (entro 2 mm)."""
import bmesh
from mathutils import Vector
from mathutils.kdtree import KDTree


def isole(me):
    """Le isole della mesh [param me] come insiemi di indici dei vertici (i vertici doppi uniti a 0,1 mm contano come
    uno, come nell'esportazione)."""
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    # (i vertici doppi delle cuciture UV: si uniscono solo per contare le isole, la mesh non cambia)
    kd = KDTree(len(bm.verts))
    for v in bm.verts:
        kd.insert(v.co, v.index)
    kd.balance()
    padre = list(range(len(bm.verts)))

    def radice(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    def unisci(a, b):
        ra, rb = radice(a), radice(b)
        if ra != rb:
            padre[ra] = rb
    for e in bm.edges:
        unisci(e.verts[0].index, e.verts[1].index)
    for v in bm.verts:
        for (_co, j, _d) in kd.find_range(v.co, 0.0001):
            unisci(v.index, j)
    gruppi = {}
    for v in bm.verts:
        gruppi.setdefault(radice(v.index), set()).add(v.index)
    bm.free()
    return sorted(gruppi.values(), key=len, reverse=True)


def attacca_isole(me, massimo=0.05, margine=0.0005, minimo=0.002, scala=1.0):
    """Ogni isola staccata dal corpo (la più grande di misura) di più di 2 mm e meno di [param massimo] si sposta verso il pezzo
    più vicino già attaccato, fino a [param margine] da lui. Restituisce [(vertici, distanza prima in mm)] dei pezzi
    spostati. [param scala] = metri per unità della mesh (per le mesh condivise e scalate dall'oggetto)."""
    gr = isole(me)
    if len(gr) < 2:
        return []
    co = [v.co.copy() for v in me.vertices]

    def misura(g):
        lo = [min(co[i][k] for i in g) for k in range(3)]
        hi = [max(co[i][k] for i in g) for k in range(3)]
        return sum((hi[k] - lo[k]) ** 2 for k in range(3))
    # le isole a meno di 2 mm l'una dall'altra fanno un pezzo solo (un pezzo appoggiato a un altro lo segue)
    alberi = []
    for g in gr:
        kd = KDTree(len(g))
        for i in g:
            kd.insert(co[i], i)
        kd.balance()
        alberi.append(kd)
    padre = list(range(len(gr)))

    def radice(i):
        while padre[i] != i:
            i = padre[i]
        return i
    for a in range(len(gr)):
        for b in range(a + 1, len(gr)):
            if radice(a) != radice(b) and min(alberi[b].find(co[i])[2] for i in gr[a]) * scala <= minimo:
                padre[radice(a)] = radice(b)
    uniti = {}
    for a, g in enumerate(gr):
        uniti.setdefault(radice(a), set()).update(g)
    gr = list(uniti.values())
    if len(gr) < 2:
        return []
    # il corpo è l'isola più grande di misura (come nel controllo), non quella con più vertici
    corpo = max(gr, key=misura)
    fermi = set(corpo)
    spostati = []
    rimasti = [g for g in gr if g is not corpo]
    while rimasti:
        kd = KDTree(len(fermi))
        for i in fermi:
            kd.insert(co[i], i)
        kd.balance()
        # il pezzo più vicino al corpo per primo: così i pezzi appoggiati su un altro pezzo seguono lui
        migliore = None
        for g in rimasti:
            d, i_g, j_f = min(((t[2], i, t[1]) for i in g for t in (kd.find(co[i]),)), key=lambda t: t[0])
            if migliore is None or d < migliore[0]:
                migliore = (d, g, i_g, j_f)
        d, g, i_g, j_f = migliore
        rimasti.remove(g)
        if minimo < d * scala < massimo:
            spinta = (co[j_f] - co[i_g]).normalized() * (d - margine / scala)
            for i in g:
                co[i] = co[i] + spinta
            spostati.append((len(g), round(d * scala * 1000, 1)))
        fermi |= g
    for i, v in enumerate(me.vertices):
        v.co = co[i]
    me.update()
    return spostati
