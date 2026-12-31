"""La roccia delle rapide in settori più piccoli: gli stessi triangoli, divisi in celle di LATO metri invece che di undici. Così il taglio fuori
vista e i livelli di dettaglio (li fa l'importazione, col bordo fermo: niente fessure) lavorano davvero: con pezzi grandi la camera stava
quasi sempre dentro due o quattro di loro, e quelli si disegnavano interi. L'interno del vulcano sta a parte: da fuori non si vede.
Uso: settori.py <roccia_rapide.glb> [lato 8]   (riscrive il file; la forma non cambia, quindi le collisioni restano quelle)"""
import json, struct, sys
import numpy as np
via = sys.argv[1]; LATO = float(sys.argv[2]) if len(sys.argv) > 2 else 8.0
b = open(via, 'rb').read(); nj = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+nj]); buf = b[28+nj:]
T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; N = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}
def leggi(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0)+a.get('byteOffset', 0); n = N[a['type']]
    return np.frombuffer(buf, T[a['componentType']], a['count']*n, o).reshape(-1, n)
P = []; NN = []; C = []; F = []; n = 0
for m in j['meshes']:
    p = m['primitives'][0]; at = p['attributes']; v = leggi(at['POSITION']); P.append(v); NN.append(leggi(at['NORMAL'])); C.append(leggi(at['COLOR_0'])); F.append(leggi(p['indices']).reshape(-1, 3).astype(np.int64)+n); n += len(v)
P = np.concatenate(P); NN = np.concatenate(NN); C = np.concatenate(C); F = np.concatenate(F)
# i vertici doppi sui bordi di prima tornano uno
_, primo, dove = np.unique(np.ascontiguousarray(P).view(np.dtype((np.void, 12))).ravel(), return_index=True, return_inverse=True)
P, NN, C, F = P[primo], NN[primo], C[primo], dove[F]
c = P[F].mean(1); r = np.hypot(c[:, 0]-22.0, c[:, 2]-11.0)
y = c[:, 1]
# l'interno del vulcano: di qua dalla superficie di mezzo fra il vuoto (ri) e il cono (rv), gli stessi due raggi di roccia.py
rv = 1.75+6.95*np.power(np.clip((8.0-y)/9.0, 0, 1.6), 1.18); ri = np.clip(np.minimum(6.2*np.sqrt(np.maximum(1-(np.maximum(y+0.4, 0)/8.6)**2, 0)), rv-1.15), 1.0, 6.2); ri = np.where(y > 5.5, np.maximum(ri, 0.75*rv), ri)
dentro = (r < 0.5*(ri+rv)) & (y > -4.8) & (y < 7.0)
cella = (np.floor(c[:, 0]/LATO).astype(int)*100+np.floor((c[:, 2]+8.0)/LATO).astype(int)); cella[dentro] = 9900
# le briciole ai margini si attaccano alla cella accanto con cui confinano di più
for k in np.unique(cella):
    q = cella == k
    if q.sum() < 1500 and k != 9900:
        g = c[q].mean(0); altre = [(np.hypot(*(c[cella == h].mean(0)-g)[[0, 2]]), h) for h in np.unique(cella) if h != k and h != 9900]; cella[q] = min(altre)[1]
out = b''; bv = []; ac = []; me = []; no = []
def agg(a, tipo, ct, tgt, mm=False):
    global out
    while len(out) % 4: out += b'\0'
    bv.append({'buffer': 0, 'byteOffset': len(out), 'byteLength': a.nbytes, 'target': tgt}); out += a.tobytes(); x = {'bufferView': len(bv)-1, 'componentType': ct, 'count': len(a), 'type': tipo}
    if mm: x['min'] = a.min(0).tolist(); x['max'] = a.max(0).tolist()
    if tipo == 'VEC4': x['normalized'] = True
    ac.append(x); return len(ac)-1
for k in np.unique(cella):
    f = F[cella == k]; u, inv = np.unique(f, return_inverse=True); nome = 'roccia_dentro' if k == 9900 else 'roccia_%d%d' % (k//100, k % 100)
    at = {'POSITION': agg(P[u].astype(np.float32), 'VEC3', 5126, 34962, True), 'NORMAL': agg(NN[u].astype(np.float32), 'VEC3', 5126, 34962), 'COLOR_0': agg(C[u].astype(np.uint8), 'VEC4', 5121, 34962)}
    i = agg(inv.reshape(-1, 1).astype(np.uint32), 'SCALAR', 5125, 34963); ac[i]['count'] = f.size
    me.append({'name': nome, 'primitives': [{'attributes': at, 'indices': i, 'material': 0}]}); no.append({'name': nome, 'mesh': len(me)-1})
    print(nome, len(f), P[u].min(0).round(1), P[u].max(0).round(1))
while len(out) % 4: out += b'\0'
j2 = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(no)))}], 'nodes': no, 'meshes': me, 'accessors': ac, 'bufferViews': bv, 'buffers': [{'byteLength': len(out)}], 'materials': j['materials']}
js = json.dumps(j2).encode(); js += b' '*(-len(js) % 4)
open(via, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(js)+len(out))+struct.pack('<II', len(js), 0x4E4F534A)+js+struct.pack('<II', len(out), 0x004E4942)+out)
print(len(F), 'triangoli,', len(P), 'vertici,', len(no), 'pezzi')
