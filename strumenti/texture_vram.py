#!/usr/bin/env python3
"""Mette in compressione per la scheda video (con le mipmap) le texture che il controllo della CI segna, tranne quelle di
interfaccia, che vanno nell'elenco delle eccezioni.  Uso: texture_vram.py <cartella del repo>   (poi --import)
Stampa i file cambiati e scrive le righe nuove in tools/ci/texture_lossless_volute.txt."""
import os, re, subprocess, sys
R = sys.argv[1]
ECC = {
 "assets/ui/traguardi.webp": "adesivi dei traguardi, interfaccia a schermo",
 "assets/ui/polaroid/nastri.png": "nastri dell'album delle Polaroid, interfaccia a schermo",
 "assets/ui/polaroid/retri.jpg": "retri scritti delle Polaroid, da leggere a schermo",
 "assets/ui/foto/carta.png": "carta della foto che si sviluppa, interfaccia a schermo",
 "assets/menu/vetro/crepa.png": "crepa del vetro del titolo, disegno a tutto schermo",
 "assets/menu/vetro/faccina.png": "faccina sul vetro appannato del titolo, disegno a tutto schermo",
 "addons/grafica/lente/sporco_lente.png": "sporco della lente, sfumature a tutto schermo",
 "assets/apertura/reti_di_luce.jpg": "disegno di luce proiettato, sfumatura: compressa fa le bande",
 "assets/apertura/reti_di_luce_fili.jpg": "fili di luce proiettati, sfumatura: compressa fa le bande",
}
FINI = re.compile(r"/(firme|lastre)/|firma_|/infermeria/texture/(tacche|vista)|faccia_l|lanterna_pesci|impronta_|telecamera_di_carta|secchielli_visi|stelle_cameretta|carta_conchiglie_col")
OGGETTI_1024 = re.compile(r"/meshy_(scarpe|carrello|regalo|cigno|sedia|mani_serranda)")
u = subprocess.run([sys.executable, "tools/ci/texture_compresse.py", "godot"], cwd=R, capture_output=True, text=True).stdout
fatti, nuove = [], []
for m in re.finditer(r"^ERRORE res://([^:]+):", u, re.M):
    f = m.group(1)
    if f in ECC: nuove.append("res://%s | %s" % (f, ECC[f])); continue
    p = os.path.join(R, "godot", f + ".import")
    t = open(p, encoding="utf-8").read()
    def metti(k, v):
        global t
        assert re.search(r"^%s=" % re.escape(k), t, re.M), (f, k)
        t = re.sub(r"^%s=.*$" % re.escape(k), "%s=%s" % (k, v), t, flags=re.M)
    metti("compress/mode", 2); metti("mipmaps/generate", "true"); metti("detect_3d/compress_to", 0)
    if FINI.search("/" + f): metti("compress/high_quality", "true")
    if re.search(r"(_nrm|normal)\.", f): metti("compress/normal_map", 1)
    if OGGETTI_1024.search("/" + f): metti("process/size_limit", 1024)
    open(p + ".tmp_", "w", encoding="utf-8").write(t); os.replace(p + ".tmp_", p); fatti.append(f)
e = os.path.join(R, "tools/ci/texture_lossless_volute.txt")
if nuove:
    t = open(e, encoding="utf-8").read().rstrip("\n")
    open(e, "w", encoding="utf-8").write(t + "\n\n# Build di stupore (24 dicembre)\n" + "\n".join(nuove) + "\n")
print(len(fatti), "in VRAM,", len(nuove), "eccezioni"); print("\n".join(fatti))
