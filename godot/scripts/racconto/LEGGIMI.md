# I segni del racconto

Si rifanno con `blender-venv/bin/python assets_src/scarabocchi/racconto.py [contrassegni bianchi contorno orme targhette]`. Mai immagini generate.
Tutto quello che esce da `Contrassegni` guarda verso +Z e sta a 2 mm dal suo muro: mettete la radice sul muro.

```gdscript
Contrassegni.segno(&"balena", 0.12, bianco)      # un contrassegno di 12 cm (MeshInstance3D). ID in ordine: margherita berretto squalo aquilone ape balena treccia fiocco
Contrassegni.uv(&"balena")                       # il ritaglio dell'atlante, per il vostro shader (torta, campana, quadro, gancio)
Contrassegni.targhetta(cella)                    # 0-5 fresche (la 5 è il sorriso del cubo) · 6 balena · 7-8 raschiate · 9-32 sbiadite · 33 vuota
Contrassegni.omino()                             # l'omino arancione, da mettere sopra la 6: 14 mm a sinistra e 2 mm più in fuori, resta scoperta la coda
Contrassegni.contorno()                          # il contorno del risveglio, steso a terra, 2 x 1 m, +X dalla testa ai piedi
Contrassegni.orme(padre, da, a, piccole, uniti)  # la fila di orme bagnate, 26 cm o 19 cm; uniti: finisce a piedi pari
Contrassegni.texture_disegno(&"bianco_otto")     # per cera.gdshader; misura_disegno() dà i metri
NottiVere.quante() · .candeline() · .scritto()   # 10726 · 34 · «10.726»
```

| Disegno | Che cosa si vede | Dove |
|---|---|---|
| `bianco_otto` 2,36 m | otto per mano, dalla più alta al più basso; l'ultimo ha due cerchi alle braccia | lava-piedi (minuto 7) |
| `colori_sei` 1,77 m | gli stessi a colori: sei | muro del fiume |
| `bianco_letti` 1,96 m | otto letti, uno è una barca | fiume |
| `bianco_corde` 1,24 m | la più grande taglia due corde; nella barca c'è una testa | scala di servizio |
| `bianco_riga` 1,30 m | la stessa, altissima, la mano su una riga; sotto, sei piccoli | torre |
| `bianco_torna` 2,13 m | la barca torna, e in acqua accanto c'è una treccia | soffitto del finale |

**La legge:** quello che lei può vedere dice sei, quello che non può vedere dice otto. I disegni a colori coi bambini per mano sono sempre sei.
Il cubo non ha contrassegno. I contrassegni non entrano mai in un enigma. Niente misure più grandi di queste: il tratto è quello di un pastello vero.

## Il finale
`scripts/game/finale_culla.gd`: `FinaleCulla.nuovo()`, `await parti()`, segnali `fase_cambiata(fase)` e `finito`. Una riga si spegne con
`FinaleCulla.spente[&"foto"] = true`. Da F9 «Finale, passo per passo»; i tasti 1-9 ripartono dalle fasi dopo.
Prova: `tests/squadre/racconto/test_finale_culla.gd`. Scatti: `tests/squadre/racconto/scatti_finale.gd <cartella> [fasi]`.

## La foto nera
`FotoNera.monta(livello)` la fa crescere con la luce di lei e la salva; `FotoNera.tappa(&"fiume")` quando si entra in una zona;
`FotoNera.oggetto()` è la Polaroid da mettere in mano. `PrimaInquadratura` è la prima e l'ultima immagine del gioco.
