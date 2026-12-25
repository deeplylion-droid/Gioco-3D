# Consegna della squadra luce (in corso)

Come si usa: `docs/luce/LEGGIMI.md`. Il perché: `docs/visione/reparti/luce.md`.

## Decisioni prese
1. **Un banco solo.** `RegiaLuce` è l'unico a scrivere esposizione, contrasto dell'AgX, luce ambiente, nebbia volumetrica e fuoco. Dove non c'è una `ZonaLuce` non tocca niente.
2. **Le lampade che si vedono restano al 40%** (scelta dell'autore). La luce che fanno, quando è la chiave della stanza, è piena: nel corridoio e nei tecnici il tubo è quello di prima, il muro no.
3. **Al massimo 28 luci in ogni rimbalzo.** Il motore ne conta 32 e la sala ne aveva una novantina: il lampo e la luna non rimbalzavano più.
4. **La luna sta a nord e respira.** Il cerchio della cupola cade sulla vasca di lei, che resta in controluce; le ombre dei costoloni le girano intorno e arrivano ai piedi di chi entra.
5. **Sala: dei 29 tubi ne vivono 4, delle 20 rosse ne restano 5, sulle uscite.** Gli altri sono appesi, spenti. Dopo il blackout 8 rosse a 30 cm da terra, dietro le cose.
6. **Il colore della nebbia viola non schiaccia più i neri**; la nebbia sullo schermo resta quella scelta dall'autore: la sua forza segue l'esposizione.
7. **Un rosa e un cuore soli** (`LuceDiLei`): 55 battiti al minuto quando è lontana, 140 quando è addosso, fermo mentre trattiene il fiato. La sua luce sott'acqua fa ombra: le sbarre dei grigliati girano intorno al giocatore.
8. **L'azzurro della tempesta può arrivare all'85% della tinta** (per gli altri il limite è 65): negli scatti approvati dall'autore arriva a 82.

## Scelte approvate cambiate, e come si torna indietro
| Cosa | Prima | Indietro |
|---|---|---|
| Tutta la luce nuova | 0.6.1 | `RegiaLuce.attiva = false` |
| Neon e rosse della sala di ottobre | 29 e 20 accese | `LuciSalaRegia.NEON_VIVI`, `ROSSE_VIVE` |
| Luce di lei sott'acqua (15 novembre) | 2,6, portata 4,5, senza ombre | `AcquaDiLei.GABBIA`, `LUCE_SOTTO`, `LUCE_SOTTO_PORTATA` |
| Lampo del risveglio | al 40% | `VarianteLuci._fattore_di` |
| Lumini da notte | non c'erano | `LuminoNotte.attivi = false` |

Lo spegnimento dei tubi e delle rosse in sala è approvato dal direttore (24 dicembre). I lumini sono spenti nella 0.7.0: `LuminoNotte.attivi`.

## Da dove riprendere (0.8.0)
1. **La gabbia** (`AcquaDiLei.GABBIA`, luce a 5, portata 7) è nel codice ma nessuno l'ha ancora guardata in scena: sei fotogrammi in pozze, onde e rapide. Il raggio del bagliore nell'acqua è rimasto a 5 m.
2. **Passi di luce**: `scripts/luce/passi_di_luce.gd` e `.gdshaderinc` sono pronti, non collegati. La squadra acqua dà l'ok a metterli in `wet_surface.gdshader`: l'include; `EMISSION += passi_di_luce(wp.xz) * max(puddle, wet * 0.6)` **dopo** l'assegnazione di `EMISSION` che c'è già; `min(d.w, 1.5)` in `water_drop_rings`.
3. **Sala**: misurarla fra un respiro e l'altro (gli scatti sono all'80% del respiro) e nella vista `sala_torre`. `Tempesta.luna(direzione, energia, colore)` c'è, la chiamerà `campana.gd`: mai provata in scena. Guardare `WaterManager.register_underwater_light(l, 1.0, 4.0)` nel ramo `luce_subacquea` di `look_sala.gd`.
4. **Sala pompe**: l'ingresso è al 91-93% di nero. Le luci motivate sono della squadra tecnici, qui si accordano.
5. **Schede che mancano**: rapide, fiume, infermeria, pozze, show, torre, condotte, tunnel, `finale` (quasi nera e neutra, esposizione ferma; le lanterne con la meta `luce_piena`). Via il riempimento uniforme.
6. **Rimbalzo**: col VoxelGI acceso il riempimento arriva per un quarto, quindi si tara due volte, con e senza. I volumi si ricuociono una volta sola con `Superfici.per_cottura()`, insieme a materiali e tecnica.
7. `RegiaLuce` deve ancora chiamare `LutViva.grado(scheda.grado)`.
8. Lumini (dove vanno: `LuminoNotte.metti`; i due dei tecnici non sono stati visti in uno scatto), impronta della luce, tua ombra nel tunnel, ombre senza corpo.
9. Mai fatti per questa parte: controllo di posizionamento, preset basso, costo in millisecondi.

## 0.8.0, sala (25 dicembre)
- **Le distese azzurre a sud e a ovest** erano la luna che passava attraverso il soffitto (un foglio): fuori dal lampo faceva ombra da una faccia sola. Ora soffitto e pareti alte sono chiusi sempre (`sala_nave.gd`, una condizione).
- **Rosse basse**: da 26 a 28, ma quella dietro la vasca guarda la piscina; verso l'ingresso passava attraverso le pareti della vasca. Respiro rosa dalla soglia: mediana 5,2.
- **Tagli**: via 2 fari e il controluce della statua che non c'è più, 1 calda a ovest, metà delle luci del festone (le lampadine restano accese), 5 ombre contro i muri. Differenza media sull'immagine 0,7 su 100 dall'ingresso e 1,3 nell'area bimbi. Millisecondi veri non misurati: qui non c'è scheda video.
- `RegiaLuce` comanda la gradazione (`SchedaLuce.grado` -> `LutViva.grado`).

## 0.8.0, deposito dei premi
- **La luce la dà il covo**: una lama calda larga come il buco (`LamaDalBuco`), dentro un cerchio solo sulla cassa della tessera (`LuceCassa`), un raso sulle doghe a nord (`RasoNord`). Le tre si spengono oltre 14 m. Quando passa lei, il suo rosa è il secondo colore.
- `SchedaLuce.senza_nebbia`: quante volte tanto riempimento dove la nebbia volumetrica è spenta (preset basso). Oggi solo nel deposito (4). Foglio: `docs/visione/scatti/luce/080_deposito_alto.jpg`.
- Aperto: al basso l'acqua del boccaporto è una lastra nera (non è la luce: va vista con la squadra acqua).

## 0.8.0, stazione, vasca dello show, teatro, camerini
Fogli con alto e basso affiancati in `docs/visione/scatti/luce/`: `080_stazione.jpg`, `080_vasca.jpg`, `080_teatro.jpg`, `080_camerini.jpg`.
- **Stazione**: nessuna luce cambiata, solo la scheda. Il punto è la lanterna. Al basso un pezzo del parapetto a mosaico è blu con un taglio netto: segnalato alla squadra tunnel, causa non trovata.
- **Vasca**: il punto è lei nel faro (da 4,6 a 7), il palco è il colore; i due fasci sull'acqua da 16 e 11 a 5 e 4, il chiarore dal lucernario da 2,8 a 1,8, scheda meno piatta. `senza_nebbia` da 2,4 a 3,2 dopo il foglio: non rimisurato (dall'isola al basso la strada era 3,4).
- **Teatro**: il punto è il telo. Zona e scheda nuove, strada 4,3 e 4,1. Al basso la sonda `AriaTeatro` copre il riempimento della scheda: lì è a 0,22 e il rimbalzo del telo vale 2,5 volte; passerella 3,1, platea durante la recita ancora nera (0,4).
- **Camerini**: solo zona e scheda. Il punto è lo specchio, nella tana il cartamodello. Fuori soglia la tinta, calda per scelta.
- `tests/scatti_show_quinte.gd` salvava il preset sul disco e i test dopo giravano al basso: corretto.
- Non misurate: rapide di notte (lo scatto prende la sfumata a metà), torre (la zona non ha ancora la riga `ZonaLuce`), interni con l'esposizione a 0,9, stivaletti, le due rosse dell'area bimbi.
- **Deposito dopo l'unione**: valgono le luci della squadra tecnici (stanza nuova: gabbia con la cassetta, scaffale dei peluche). I fogli e i numeri del deposito qui sopra sono della stanza di prima: da rifare.
- Le zone di camerini e teatro le mette la squadra quinte (`_zone()`).

## 0.8.0, la strada della sala al buio e le vetrate
- **Una cosa sola chiama.** Dalla serranda: otto lumini in fila al muro (`LuciSalaRegia.FILA`), già accesi al blackout, sopra la scia rosa, e in fondo la rossa sotto la struttura dei bimbi (48). Le altre basse valgono fra 4 e 20 (`BASSE_ENERGIE`), le rosse sulle uscite il 35% (`USCITE_AL_BUIO`). Dalla spiaggia chiamano i due acquari.
- **I lumini della partita** (`GuidaLumini`: uno ogni quattro minuti se resti fermo al buio) sono accesi: `LuminoNotte.attivi`. Quello del magazzino aspetta il raccordo, che si carica a richiesta.
- **Vetrate** e acqua viva accese: `Vetrate.gioco`, `AcquarioVetro.vivo`. Le loro due ombre le hanno cedute la rossa dietro la vasca e quella dello squalo.
- I fari della statua, già spenti, avevano ancora il vetro acceso: spento.
- Banco: `scatti_luce.sh zona=buio collaudo=ritorno` ha l'aria, gli acquari, il portone e la scia, ma non la piscina né la vasca di lei (non stanno in memoria). Foglio prima/dopo: `080_sala_buio_lumini.jpg`. Test: `tests/squadre/luce/test_fila_lumini.gd`.
- Al preset basso le vetrate vanno senza sagoma e al 45%: la sagoma si proietta con la matrice dell'ombra e senza ombra il fascio spariva. Per tutte le altre luci vedi qui sotto.
- Indietro: `LuminoNotte.attivi = false`, `Vetrate.gioco = false`, `AcquarioVetro.vivo = false`.
- **Il fiocco sulla catasta di sdrai** (`Gioco/Ordine`): un filo di luce calda senza ombra, `FiloSulFiocco`.

## 0.8.0, le luci con una sagoma al preset basso
La sagoma (`light_projector`) si proietta con la matrice dell'ombra: senza ombra sparisce tutto il fascio. La regola sta in `Grafica._applica_sagoma`: al
livello minimo delle ombre chi resta senza ombra va anche senza sagoma, liscio, e la riprende risalendo. Chi riscrive la sua energia ogni fotogramma la
abbassa con `Grafica.forza_senza_sagoma(luce, media)`. Prova: `tests/squadre/luce/test_sagome_al_basso.gd`.

| Luce | Al basso | Fatto |
|---|---|---|
| Torcia, LuceViva (tanica), LuceLanterna (pesci), luce del risveglio (tecnici), Seguipersona (vasca) | tengono l'ombra (priorità 0) | niente |
| LuceOcchio (l'occhio di lei) | la perdeva | liscia, 60% |
| Le due vetrate | la perdevano | lisce, 45% |
| LuceDallaPorta (corridoio) | la perdeva | liscia, 75% |
| LuceDelMare (apertura) | nasce senza ombra | liscia, 20% |
| ReteMedusina (vaschetta) | non ha mai l'ombra | liscia, 20%, solo al basso |

`FinestraTempesta` usa una sagoma ma non è in nessuna scena. **Aperto:** `ReteMedusina` è senza ombra a tutti i preset, quindi anche all'alto la sua rete sul
soffitto non dovrebbe vedersi: lì non è toccata, per non cambiare un interno già approvato senza guardarlo.

## 0.8.1, la parete ovest della sala
**Causa:** `luce_neon_02` (−19,7; 3,9; 12) era senza ombra. L'avevo tolta io coi tagli della 0.8.0 (`LuciSalaRegia.SENZA_OMBRA`): senza, la sua luce attraversa il
tubo che corre 60 cm sotto e lava tutta la parete. **Corretto:** ha di nuovo l'ombra, nient'altro. Ombre accese nel banco: da 8 a 9.
Foglio: `docs/visione/scatti/luce/081_parete_ovest.jpg`. Media lineare per mille della stessa fetta, camere speculari a 7 m, z 11 / 1 / −7.

| Fattore | Ovest | Est | Esito |
|---|---|---|---|
| tutto, prima | 28,5 / 3,5 / 2,7 | 1,0 / 8,5 / 6,1 | la differenza è a z 11 |
| la stessa lampada di prova davanti alle due pareti, senza rimbalzo | 18,1 / 17,4 / 18,1 | 18,3 / 18,3 / 19,8 | uguali: materiale, UV e nebbia esclusi |
| idem, senza le sonde di riflesso | 18,1 / 17,4 / 18,1 | 18,3 / 18,3 / 19,7 | sonde escluse |
| idem, col rimbalzo | 31,8 / 32,9 / 33,3 | 45,2 / 33,7 / 35,2 | non schiarisce l'ovest (a est, z 11, c'è la luna che respira) |
| solo `luce_neon_02`, senza ombra / con | 18,1 / 7,7 | | **è lei** |
| tutto, dopo | 16,9 / 3,5 / 2,7 | 1,0 / 8,5 / 6,1 | cambia solo quella fetta |

**Al buio non c'è un difetto.** L'ovest è più chiaro per la strada: tolta `RossaBassa2`, a z 1 le pareti danno 2,56 e 2,66. Neon e correzione lì non contano.
**A luci accese l'ovest resta più chiaro a z 11**: lì vivono un neon e una rossa, a est di fronte nessuno. È la scelta delle lampade vive, non un errore.
**Non spiegato:** il salto che la squadra materiali vide col commit 8aede694, prima di questi tagli, attorno a `luce_neon_04`. Quel neon oggi è spento e i GLB
di allora non li ho riprovati; il meccanismo (la luce che passa o no dal tubo) è lo stesso che misuro oggi: senza ombra 16,7, con l'ombra 7,2.

**L'anellino chiaro sul cordone** (catasta di sdrai, `OrdineSala._cordone`): ogni giro cominciava e finiva su un punto dello spigolo ovest, con due tappi e due
direzioni diverse. Ora si chiude a metà del tratto dritto più lungo, dietro, senza tappi. **Non confermato a occhio:** nei miei due scatti ravvicinati
l'anellino non si vedeva nemmeno prima. Il cordone tocca ancora la catasta (`squadre/sala/misura_cordone`).
