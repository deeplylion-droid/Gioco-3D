# Consegna: materiali

Come si usa: `godot/addons/superfici/LEGGIMI.md`. Qui che cosa è cambiato, i numeri, come si torna indietro.

## Che cosa c'è
- **La biblioteca**: 20 strati BC7, 56 MB in memoria video una volta sola per tutto il gioco, 49 MB nel repository, un file per strato.
  Colori neutri: `tinta` è il colore medio che si vede.
- **Tre shader** su un file comune: `superficie` (muri), `superficie_mattonelle` (il mazzo), `superficie_vasca` (con l'acqua dell'addon).
- **La memoria della nave** degli interni (due volumi, 4,6 MB): colature e ruggine solo sotto sorgenti vere, pozze, riga delle mani a 85 cm sul
  lato destro di chi va verso l'uscita. Si rifà con `bash tools/superfici/cuoci_memoria.sh interni` quando cambia la geometria.
- **Il pastello bianco**: `PastelloBianco`. Al lava-piedi c'è `bianco_otto` di racconto. Otto bambini, visto nel gioco (`scatti/materiali/lavapiedi_otto.jpg`).
  Dieci disegni miei pronti ma non ancora messi in nessuna zona.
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

## Aperto, per la 0.8.0
**La luce della parete ovest della sala cambia, e non so ancora perché** (`scatti/materiali/sala_prima_dopo.jpg`, prima riga). Dalla camera (−16,5; 1,65; 12) verso
(−20; 1,3; 8,5), coi GLB vecchi la luce del neon accanto (probabilmente `luce_neon_04`, a −19,68; 3,88; 8) non arriva sul muro né sul pesce; coi GLB nuovi sì. Attorno alle
lampade rosse, nel prima, si vedono strisce d'ombra che nel dopo mancano: il sospetto è l'ombra delle plafoniere. **L'effetto è nel gioco dal commit 8aede694:** la sala lì è più chiara
di com'era approvata. Già esclusi con uno scatto:
- lo shader delle vasche sulle plafoniere (rimesso quello senza acqua: la luce resta);
- lo sfarfallio a tempo dei neon in `look_sala.gd` (luci ferme e tutte accese: la differenza resta).

Prossima prova: gli stessi GLB nuovi con `Superfici.NUOVE = false`, per separare l'importazione dai materiali; poi l'elenco delle mesh attorno alla lampada con ombra e materiali.

**Mai controllato:** lo spot con la sala vestita (lo scatto non ha finito in tempo: da guardare prima di pubblicare), il menu con la cupola nuova, il controllo di
posizionamento (superati 15 minuti senza arrivare in fondo), `test_mai_uno_scatto`, il preset basso, i millisecondi, il getto vero del giocatore sul pastello (negli scatti
l'acqua è data da script). La memoria degli interni è cotta sui modelli della 0.6.1: con la geometria nuova di interni va rifatta.

**Lavoro in corso sul branch `lavoro/materiali-080`**, non provato nel gioco e da non unire così: oggetti con riga del mare e polvere (`Superfici.converti`), pelle dei
tecnici con tre volumi di memoria e riga alta (come innesto), memoria per le zone girate, trecce che crescono quando non guardi (`CrescitaDiLei`).
Non cominciati: vetri, quello che marcisce, i kit; gli spigoli veri ci sono solo negli interni.

## 0.8.0, tappa 2 (25 dicembre)
**Che cosa vede chi gioca.** Tecnici: ruggine a veli lunghi sui muri e a isole consumate per terra, mattonelle annerite a gruppi, muri più calmi di prima
(`scatti/materiali/080_tecnici.jpg`: in alto a sinistra prima, a destra dopo). Vasca dello show: gradinata bagnata, pareti con colature e una riga di sale
(`080_show.jpg`: a sinistra prima, a destra dopo). Lo show prende le ricette `show_*` in `struttura_show.gd`.

**Regole nuove per chi tocca le mesh con la pelle.**
- La `shadow_mesh` si rifà dagli stessi vertici (`post_import_superfici.gd`): se non combacia, col preset basso la superficie sparisce. Test: `test_mesh_ombra`.
- Chi taglia un muro passa il formato di CUSTOM0 a `add_surface_from_arrays` (vedi `UscitaShow.togli` e `TagliaMuro.taglia`), se no la superficie è rifiutata.
- Se cambia lo script d'importazione, `python3 tools/texture_comuni.py rinfresca` e poi `--import`: Godot da solo non reimporta.

**Peso.** `.pck` Windows con gli shader cotti 2017 MB, prima di rimettere 11 MB di texture che le quinte caricano per nome e che la dieta toglieva per errore:
circa 2028. `tools/verifica_pck.py` ora esce rosso se ne manca una.

**Non provato.** L'exe vero e una scheda video; l'inseguimento con normali e ORM a 1024; la riga alta del raccordo (lo scatto era al buio) e se lì sotto passa
un'acqua di lei; i due vani nei muri dei tecnici guardati a occhio (i test passano); i millisecondi; il controllo di posizionamento; `test_mai_uno_scatto`.
Lo scatto della luce sulla parete ovest della sala resta senza spiegazione.

**Non fatto.** Camerini e quinte (le righe da usare sono state mandate alla squadra), rapide (la roccia ha già il suo bagnato), stazione, primi piani a 30 cm.

## 0.8.0, il peso del pacchetto (25 dicembre)
`.pck` Windows con gli shader cotti: 2028 → **1934 MB** (misurato prima dell'ultima unione con ottanta, 71 commit).
- Luce cotta compressa, dati identici: `godot/tools/comprimi_risorse.gd` (vuole il renderer vero) e FLAG_COMPRESS negli script che la cuociono.
- Sedici arredi di infermeria e fiume che nessuna scena carica: esclusi in `export_presets.cfg`, restano nel repository.
- Quinte dello show: lamiera, cemento e ferro dalla pelle, approvati dalla squadra (`080_quinte.jpg`; ferro definitivo in basso in `080_ferro_e_inseguimento.jpg`).
- Inseguimento con normali e ORM a 1024: tubo da fuori e vasche uguali a 2048 (stessa immagine, in alto). Dentro il tubo lo scatto è nero: non giudicato.
