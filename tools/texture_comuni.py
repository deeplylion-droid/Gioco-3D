#!/usr/bin/env python3
"""Una texture sola per tutti i modelli che usano la stessa immagine.

Ogni GLB estrae la sua copia delle texture: la torre, l'inseguimento e la sala hanno gli stessi metalli e le stesse piastrelle, e la
scheda le tiene in memoria una volta per copia. Questo elenco dice quale copia vale per tutte; lo legge, a ogni importazione di un modello,
addons/esportazione/texture_comuni.gd, che cambia il riferimento nei materiali. Si uniscono solo le copie con gli stessi byte
IMPORTATI (stessa immagine e stesse impostazioni): alla vista non cambia niente.

  python3 tools/texture_comuni.py scrivi       dopo un'importazione completa: rifa' l'elenco (poi si reimportano i modelli)
  python3 tools/texture_comuni.py rinfresca    su un'importazione gia' fatta: se l'elenco e' cambiato, i modelli si reimportano
  python3 tools/texture_comuni.py controlla    per la CI: rosso se ci sono copie identiche nuove che l'elenco non ha
"""
import collections, fnmatch, hashlib, json, os, re, sys

RAD = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot')
ELENCO = os.path.join(RAD, 'addons', 'esportazione', 'texture_comuni.json')
PELLE = os.path.join(RAD, 'addons', 'superfici', 'post_import_superfici.gd')
# sotto questo peso (MB importati, per copia) non vale la pena
MINIMO = 0.08


def md5(p):
    with open(p, 'rb') as f:
        return hashlib.md5(f.read()).hexdigest()


def esclusi():
    t = open(os.path.join(RAD, 'export_presets.cfg'), encoding='utf-8').read()
    return [x.strip() for x in re.search(r'exclude_filter="(.*?)"', t)[1].split(',')]


def immagini_del_glb(p):
    """I nomi delle immagini che questo GLB estrae oggi (senza nome: il numero)."""
    with open(p, 'rb') as f:
        b = f.read(20)
        if b[:4] != b'glTF':          # (nei lavori della CI il modello puo' non esserci: allora non si giudica)
            return None
        j = json.loads(f.read(int.from_bytes(b[12:16], 'little')))
    nomi = [re.sub(r'[^0-9A-Za-z]', '', os.path.splitext(i.get('name') or str(n))[0]) for n, i in enumerate(j.get('images', []))]
    return set(nomi) | {f'{x}{n}' for n, x in enumerate(nomi) if x in nomi[:n]}      # (al nome doppio Godot aggiunge il numero)


def dei_modelli():
    """Le immagini che appartengono a un modello: estratte da un GLB (nome_del_glb_...) o nominate da un .gltf."""
    out = set()
    for d, sotto, file in os.walk(RAD):
        sotto[:] = [x for x in sotto if not x.startswith('.')]
        glb = {f[:-4] + '_': immagini_del_glb(os.path.join(d, f)) for f in file if f.endswith('.glb')}
        for f in file:
            if f.endswith('.gltf'):
                for im in json.load(open(os.path.join(d, f), encoding='utf-8')).get('images', []):
                    if 'uri' in im and not im['uri'].startswith('data:'):
                        out.add(os.path.normpath(os.path.join(d, im['uri'])))
            elif f.endswith(('.jpg.import', '.png.import', '.webp.import')) and any(
                    f.startswith(g) and (nomi is None or re.sub(r'[^0-9A-Za-z]', '', f[len(g):-11]) in nomi) for g, nomi in glb.items()):
                # (solo quelle che il modello estrae ancora: gli avanzi di un modello vecchio ci sono su una macchina sola)
                out.add(os.path.join(d, f[:-7]))      # (nei lavori della CI le immagini sorgenti non ci sono, i .import si')
    return out


def gruppi():
    fuori = esclusi()
    per = collections.defaultdict(list)
    for p in dei_modelli():
        rel = os.path.relpath(p, RAD).replace(os.sep, '/')
        if any(fnmatch.fnmatchcase(rel, e) for e in fuori) or not os.path.exists(p + '.import'):
            continue
        t = open(p + '.import', encoding='utf-8').read()
        if 'importer="texture"' not in t:
            continue
        q = [x for x in re.findall(r'^path(?:\.\w+)?="res://(.*?)"', t, re.M) if '.etc2.' not in x and '.astc.' not in x]
        if not q or not os.path.exists(os.path.join(RAD, q[0])):
            continue
        dati = os.path.join(RAD, q[0])
        if os.path.getsize(dati) >= MINIMO * 1e6:
            per[md5(dati)].append((rel, os.path.getsize(dati)))
    return [sorted(g) for g in per.values() if len(g) > 1]


def ordine(rel):
    # quella che resta: prima una che sta nel repository (c'e' gia' alla prima importazione), poi la sala (lo strumento dello spot
    # riconosce le texture dal nome), poi in ordine di nome
    return (not rel.startswith('assets/ambiente/sala/'), rel)


def rinfresca():
    """Godot non sa che l'elenco conta per i modelli: si tolgono le impronte dei modelli che hanno copie, e li rifa'.
    Lo stesso per i modelli con la pelle (Superfici) quando cambia lo script che li importa."""
    segno, ora = os.path.join(RAD, '.godot', 'texture_comuni.md5'), md5(ELENCO) + md5(PELLE)
    if not os.path.isdir(os.path.join(RAD, '.godot', 'imported')) or (os.path.exists(segno) and open(segno).read() == ora):
        return 0
    prima = open(segno).read() if os.path.exists(segno) else ''
    solo_pelle = prima[:32] == ora[:32]          # (l'elenco delle texture e' lo stesso: gli altri modelli sono a posto)
    copie = {k[6:] for k in json.load(open(ELENCO, encoding='utf-8'))}
    n = 0
    for d, sotto, file in os.walk(RAD):
        sotto[:] = [x for x in sotto if not x.startswith('.')]
        for f in file:
            p = os.path.join(d, f)
            rel = os.path.relpath(d, RAD).replace(os.sep, '/')
            if f.endswith('.glb'):
                sue = any(c.startswith(f'{rel}/{f[:-4]}_') for c in copie)
            elif f.endswith('.gltf'):
                sue = any(os.path.relpath(os.path.normpath(os.path.join(d, i.get('uri', ''))), RAD).replace(os.sep, '/') in copie
                          for i in json.load(open(p, encoding='utf-8')).get('images', []))
            else:
                continue
            if not os.path.exists(p + '.import'):
                continue
            pelle = 'superfici.gd"' in open(p + '.import', encoding='utf-8').read()
            if pelle or (sue and not solo_pelle):
                m = re.search(r'^path="res://(.*?)\.scn"', open(p + '.import', encoding='utf-8').read(), re.M)
                if m and os.path.exists(os.path.join(RAD, m[1] + '.md5')):
                    os.remove(os.path.join(RAD, m[1] + '.md5'))
                os.utime(p)
                n += 1
    open(segno, 'w').write(ora)
    print(f'texture_comuni: elenco nuovo, si reimportano {n} modelli')
    return 0


def main():
    comando = sys.argv[1] if len(sys.argv) > 1 else ''
    if comando == 'rinfresca':
        return rinfresca()
    G = gruppi()
    if comando == 'scrivi':
        copie, mb = {}, 0
        for g in G:
            tiene = min((r for r, _ in g), key=ordine)
            for r, peso in g:
                if r != tiene:
                    # l'impronta dell'immagine: se il modello cambia, la sua texture torna sua finche' non si rifa' l'elenco
                    copie['res://' + r] = ['res://' + tiene, md5(os.path.join(RAD, r))]
                    mb += peso / 1e6
        json.dump(dict(sorted(copie.items())), open(ELENCO, 'w', encoding='utf-8'), indent=0, ensure_ascii=False)
        print(f'texture_comuni: {len(G)} gruppi, {len(copie)} copie, {mb:.0f} MB in meno in memoria se tutto e\' caricato')
        return 0
    if comando == 'controlla':
        copie = json.load(open(ELENCO, encoding='utf-8'))
        nuove = []
        for g in G:
            capi = {(copie.get('res://' + r) or ['res://' + r])[0] for r, _ in g}
            vecchie = [r for r, _ in g if 'res://' + r in copie and os.path.exists(os.path.join(RAD, r)) and copie['res://' + r][1] != md5(os.path.join(RAD, r))]
            if len(capi) > 1 or vecchie:
                nuove.append(g)
        for g in nuove:
            print(f'COPIE IDENTICHE ({g[0][1] / 1e6:.1f} MB l\'una):', ', '.join(r for r, _ in g))
        if nuove:
            print(f'texture_comuni: {len(nuove)} gruppi nuovi. Si lancia: python3 tools/texture_comuni.py scrivi, e si manda l\'elenco.')
            return 1
        print(f'texture_comuni: nessuna copia nuova ({len(G)} gruppi, tutti nell\'elenco)')
        return 0
    print(__doc__)
    return 2


if __name__ == '__main__':
    sys.exit(main())
