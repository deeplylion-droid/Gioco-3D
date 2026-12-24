# Consegna: materiali

Come si usa: `godot/addons/superfici/LEGGIMI.md`. Qui che cosa è cambiato, i numeri, come si torna indietro.

## Che cosa c'è
- **La biblioteca**: 20 strati BC7, 56 MB in memoria video una volta sola per tutto il gioco, 49 MB nel repository, un file per strato.
  Colori neutri: `tinta` è il colore medio che si vede.
- **Tre shader** su un file comune: `superficie` (muri), `superficie_mattonelle` (il mazzo), `superficie_vasca` (con l'acqua dell'addon).
- **La memoria della nave** degli interni (due volumi, 4,6 MB): colature e ruggine solo sotto sorgenti vere, pozze, riga delle mani a 85 cm sul
  lato destro di chi va verso l'uscita. Si rifà con `bash tools/superfici/cuoci_memoria.sh interni` quando cambia la geometria.
- **Il pastello bianco**: `PastelloBianco`. Al lava-piedi c'è `bianco_otto` di racconto. Dieci disegni miei pronti da mettere.
- **Lei cresce**: trecce pettinate e cucite, non un'infezione. Spente sono carne scura; si accendono solo con `lei_dove`. `Superfici.presenza(zona, 0..1)`.
  Nessuna zona ha ancora presenza sopra zero.

## Numeri
| | Prima | Dopo |
|---|---|---|
| Sala principale intera, `memoria_video.gd sala` (interni già rifatti in tutti e due) | 1042 MB | 874 MB |
| Interni da soli, memoria texture del renderer nello stesso scatto | 1697 MB | 1622 MB |
| Sala, solo modelli e luci, memoria texture del renderer | 2007 MB | 1899 MB |
| Celle bianche nella luce cotta degli interni, coi colori veri | 62% | 0% |

Le misure sono state prese prima di unire la dieta di tecnica. La sala coi soli modelli e luci ora si fotografa su llvmpipe con circa 7 GB
(`tests/superfici/scatti_sala_nuda.gd`).

## Scelte cambiate, e come si torna indietro
- **Interni e sala: superfici nuove.** `Superfici.NUOVE = false` non basta da solo, perché i modelli importati non hanno più le loro texture: si rimette
  anche `import_script/path` com'era nei `.import` (vuoto per i tre glTF degli interni, `ambiente_post_import.gd` per i GLB della sala) e si reimporta.
- **Fuori dai disegni**: quattro bambini per mano, sei bambini e la sedia, tre ritratti del giocatore, il foglio del finale. Contraddicevano il canone (otto
  nei disegni bianchi, cinque ritratti e basta) o li fa già racconto. Gli script restano in `assets_src/scarabocchi/bianchi.py`, elenco `FUORI`.
- **La luce cotta è ancora quella vecchia**: coi colori giusti il corridoio si scurisce molto. Si ricuoce una volta sola con luce e tecnica.
  `cuoci_gi_*.gd` mettono già da soli i colori veri.
