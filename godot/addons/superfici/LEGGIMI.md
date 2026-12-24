# Superfici: come si veste un muro

Una biblioteca sola per tutto il gioco (20 strati, 56 MB in memoria video una volta sola). Niente shader dei muri vostri e
niente `StandardMaterial3D` a tinta unita: se manca una cosa, chiedetela a **materiali** e diventa un parametro.

```gdscript
muro.material_override = Superfici.materiale("cemento", "tecnici")          # ricetta o strato, zona
muro.mesh = Superfici.scatola(Vector3(4, 2.7, 0.2))                         # al posto di BoxMesh: spigoli consumati
Superfici.piani(muro, [-9.05])                                              # quota dei pavimenti sotto la mesh (mondo)
Superfici.applica(ambienti, "interni")                                      # tutti i materiali importati che hanno una ricetta
Superfici.marea("infermeria", [0.95, 0.82, 0.55, 0.30])                     # la riga del mare, poi le righe vecchie (mondo)
Superfici.materiale("vernice", "torre", {"tinta": Color(0.2, 0.3, 0.4), "lucido": -0.1, "pannelli": true})   # variante
```

- **Strati**: vernice, ruggine, antiruggine, cemento, intonaco, malta, zinco, ottone, vetroresina, plastica, gomma, moquette,
  legno, roccia, carta, cartone, tela, mattonelle_12 (12,5 cm lucide), mattonelle_25 (antiscivolo), mosaico. Le ricette pronte sono in
  `superfici.gd`; le vostre passatele con `extra`, o mandatemele e le aggiungo.
- **`tinta` è il colore medio che si vede**: gli strati sono neutri. Muri calmi: niente disegno nel colore, la vita sta nel riflesso.
- **`piani`**: senza, il pavimento è a quota 0. Fino a quattro quote; vale la più alta sotto il punto. È un parametro d'istanza
  (tetto 4096 mesh nel gioco): per le cose a centinaia usate una MultiMesh.
- **`proiezione`**: 0 dal mondo (muri fermi, le UV non servono), 1 dal modello (porte e tutto quello che si muove), 2 dalle UV **in metri**
  e con le tangenti (tubi, scivoli, curve).
- **`Superfici.passo(nome)`** dice che cosa suona: metallo, piastrella, cemento, moquette, legno, gomma, plastica, carta, tessuto. Sta anche nella
  meta `superficie` del materiale.
- **Bagnato nei vostri shader**: `#include "res://addons/superfici/superficie.gdshaderinc"` e `n *= bagna(alb, rgh, quanto, poroso);`
  (quanto 0-1; poroso 0 smalto, 1 cemento). Con lo stesso include, uno shader speciale si scrive con `sup_nuova`, `sup_strato`, `sup_mazzo`,
  `sup_mare`, `sup_marea`, `sup_mani`, `sup_bagna`: guardate `superficie.gdshader`, sono venti righe.
- **Atmosfera e luce** riempiono i tre agganci di `superficie_nave.gdshaderinc` (tempo, pendenza dei rivoli, velo; luce di lei). I fili di
  lei restano spenti finché `sup_lei().w` è 0.
- **Caricamento**: `Superfici.precarica()` durante una schermata nera. **Preset**: `Superfici.qualita(0..3)`.
- **Indietro**: `Superfici.NUOVE = false` ridà i materiali di prima; quindi scrivete `var m = Superfici.materiale(...)` e tenete il vecchio se è null.

Memoria della zona (colature con la loro sorgente, riga delle mani) e crescita di lei sono già parametri: le cuoce e le accende materiali.

**Rifare uno strato**: `blender-venv/bin/python assets_src/superfici/genera_biblioteca.py <cartella> [nome]`, poi `comprimi_biblioteca.gd` col renderer
acceso (riga di comando in testa al file). Campionario: `tests/superfici/scatto_campionario.gd`. Prova: `tests/superfici/test_superfici.gd`.
