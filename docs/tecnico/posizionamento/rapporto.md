# Controllo di posizionamento

Scritto da `godot/tests/controllo_posizionamento.gd` il 2026-12-25 02:37:04. Problemi: **sospeso** (niente a meno di 5 cm: né sotto, né una parete, un soffitto o un altro oggetto a cui sia attaccato), **ingombro** (qualcosa di visibile, con o senza collisione, a meno di 10 cm dall'asse del giocatore, fra 0.35 e 2.00 m sopra il pavimento), **compenetrato** e **coperto** (Polaroid, pulsanti, porte, cancelli, oggetti da raccogliere), **compenetra** (due oggetti di scena l'uno dentro l'altro), **estremita_libera** (un tubo o un cavo con un capo che non tocca niente). Come si usa: `LEGGIMI.md` qui accanto.

Nuovi: 3. Già noti (in `godot/tests/posizionamento_eccezioni.json`): 33. Eccezioni non più trovate: 153.

## Nuovi

### rapide

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| da assegnare | compenetra | `60_rapide_innesto/Rapide/Guscio/Palo` | 39.30, -1.82, 58.56 | passa dentro 60_rapide_innesto/Rapide/Guscio/Lucine_corda2/Lucine_3 per 11 cm (nel pieno, per esempio, in (39.3, -1.42, 58.61)) (stato: rapide_sala) |
| da assegnare | compenetra | `Guscio/Palo` | 29.90, 3.61, 5.60 | passa dentro Guscio/Lucine_corda2/Lucine_3 per 11 cm (nel pieno, per esempio, in (29.9, 4.0, 5.65)) |
| da assegnare | compenetra | `Guscio/Palo` | 29.90, 3.30, 5.60 | passa dentro Guscio/Lucine_corda3/Lucine_0 per 11 cm (nel pieno, per esempio, in (29.9, 4.0, 5.55)) |

## Già noti

### interni

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_1` | -6.00, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: tenda di plastica raccolta davanti alla sua doccia, senza collisione, fuori dalla strada (la corsia è a y 11,2-13,5); segue il rollio ma non si scosta quando la si tocca |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_2` | -5.00, 0.00, 27.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_3` | -4.25, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_4` | -3.25, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_5` | -2.00, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tornello_rotore` | -0.25, 0.00, 25.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: si passa dal tornello: il rotore gira quando lo spingi, come una porta |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tornello_telaio` | -0.75, 0.00, 25.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (12 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: si passa dal tornello: il rotore gira quando lo spingi, come una porta |

### rapide

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| da assegnare | compenetra | `60_rapide_innesto/Rapide/Giro/GommoneGiallo/Cintura0` | 15.05, -1.45, 43.55 | il 33% dei suoi vertici è dentro 60_rapide_innesto/Rapide/Giro/GommoneGiallo/@Node3D@6294/@MeshInstance3D@6298 (stato: rapide_sala) | voluto: i due capi della cintura sono cuciti nel tubolare del sedile: entrano 3-4 cm nella gomma, il resto (che si vede) passa sopra |
| da assegnare | compenetra | `60_rapide_innesto/Rapide/Giro/GommoneGiallo/Cintura1` | 14.95, -1.45, 42.23 | il 25% dei suoi vertici è dentro 60_rapide_innesto/Rapide/Giro/GommoneGiallo/@Node3D@6294/@MeshInstance3D@6302 (stato: rapide_sala) | voluto: i due capi della cintura sono cuciti nel tubolare del sedile: entrano 3-4 cm nella gomma, il resto (che si vede) passa sopra |
| da assegnare | compenetra | `60_rapide_innesto/Rapide/Giro/GommoneGiallo/Cintura2` | 14.85, -1.38, 43.21 | il 50% dei suoi vertici è dentro 60_rapide_innesto/Rapide/Giro/GommoneGiallo/@Node3D@6294/@MeshInstance3D@6300 (stato: rapide_sala) | voluto: i due capi della cintura sono cuciti nel tubolare del sedile: entrano 3-4 cm nella gomma, il resto (che si vede) passa sopra |
| da assegnare | compenetra | `Giro/GommoneGiallo/Cintura0` | 5.51, 3.97, -9.41 | il 50% dei suoi vertici è dentro Giro/GommoneGiallo/@Node3D@2141/@MeshInstance3D@2147 (stato: rapide_dopo) | voluto: i due capi della cintura sono cuciti nel tubolare del sedile: entrano 3-4 cm nella gomma, il resto (che si vede) passa sopra |
| da assegnare | compenetra | `Giro/GommoneGiallo/Cintura1` | 5.55, 3.97, -10.73 | il 25% dei suoi vertici è dentro Giro/GommoneGiallo/@Node3D@2141/@MeshInstance3D@2149 (stato: rapide_dopo) | voluto: i due capi della cintura sono cuciti nel tubolare del sedile: entrano 3-4 cm nella gomma, il resto (che si vede) passa sopra |
| da assegnare | compenetra | `Giro/GommoneGiallo/Cintura2` | 5.45, 4.05, -9.75 | il 50% dei suoi vertici è dentro Giro/GommoneGiallo/@Node3D@2141/@MeshInstance3D@2147 (stato: rapide_dopo) | voluto: i due capi della cintura sono cuciti nel tubolare del sedile: entrano 3-4 cm nella gomma, il resto (che si vede) passa sopra |
| da assegnare | ingombro | `60_rapide_innesto/Rapide/Guscio/Roccia/roccia_00` | 11.00, -1.96, 54.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -1.96), senza collisione (si attraversa) (stato: rapide_sala) | voluto: una cella di 25 cm sull'orlo sud della terrazza, dove la roccia risale: ha la sua collisione, ci si ferma contro; l'uscita e' dalla parte opposta, a 8 m |

### risalita

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | ingombro | `Risalita/ArredoCorridoioFiume/quadro_elettrico` | -5.50, -5.40, 52.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.15 e 1.83 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -5.40), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a muro (regola del coordinatore del 23 ottobre): il quadro elettrico del corridoio del fiume è avvitato al muro ovest, sporge 22 cm, fra 1,15 e 1,83 m; non pende nel passaggio; passaggio libero 1,78 m all'altezza della testa (corridoio largo 2 m, di fronte solo l'oblò a filo e le lampade sopra i 2,1 m) (ambienti-1, arredo A+C del 30 ottobre) |

### sala

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_2` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_3` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_4` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_5` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_6` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_7` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: rapide_sala) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| ambienti-1 | ingombro | `Sala/AreaBimbi/sala_struttura_gioco` | -15.50, 0.00, -19.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (85 celle da 25 cm) (pavimento a y -0.00), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: struttura per bambini: i tettucci e le sbarre stanno all'altezza della testa di un adulto, ci si urta come contro un muro e si passa accovacciati (scelta dell'utente, 22 ottobre) |

### tecnici

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/ATTUATORE_stagno` | -2.50, -9.05, 47.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.52 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) (stato: rapide_sala) | voluto: fissato al muro est della sala pompe accanto alla porta, a 1,2-1,52 m da terra: sporge 24,2 cm dal muro, staffa compresa (al più 25); non pende nel passaggio (staffa a muro); davanti, alla testa, 17,6 m liberi fino al muro ovest (almeno 80 cm). Regola del coordinatore per le cose a muro, 23 ottobre (ambienti-2) |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/QUADRO_elettrico` | -3.50, -9.05, 31.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.90 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: quadro elettrico appeso al muro sud della sala pompe, da 0,9 a 2,65 m: sporge 24 cm dal muro (era 56; profondità 0,24 m nel generatore), fissato al muro, non pende nel passaggio; davanti, alla testa, la sala libera per oltre 3 m. Regola del coordinatore per le cose a muro, 23 ottobre (ambienti-2) |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/QUADRO_strumenti` | -3.50, -9.05, 36.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.30 e 2.00 m sopra il pavimento (5 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: pannello degli strumenti appeso al muro sud della sala pompe, da 1,3 a 2,25 m: sporge 24 cm dal muro (era 36; profondità 0,24 m nel generatore), fissato al muro, non pende nel passaggio; davanti, alla testa, la sala libera per oltre 3 m. Regola del coordinatore per le cose a muro, 23 ottobre (ambienti-2) |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/SALA_ringhiera` | -2.75, -9.05, 36.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.10 m sopra il pavimento (6 celle da 25 cm) (pavimenti fra y -9.05 e -8.89), senza collisione (si attraversa) (stato: rapide_sala) | voluto: i montanti in cima alla scaletta della vasca di raccolta (escono 25 cm dal bordo, fino a 0,9 m): si esce dalla vasca passandoci in mezzo; la ringhiera vera ha le sue scatole di collisione |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/INSEGNA_cuore` | 3.25, -9.05, 36.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_10` | 2.75, -9.05, 38.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.67 e 1.77 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_11` | 2.75, -9.05, 38.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.47 e 1.56 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_19` | 2.75, -9.05, 36.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.46 e 1.57 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_20` | 2.75, -9.05, 36.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.67 e 1.77 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_21` | 2.75, -9.05, 36.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.89 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_9` | 2.75, -9.05, 38.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.89 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) (stato: rapide_sala) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |

## Copertura

Per ogni giro, quanti oggetti di scena si sono controllati in ogni parte. Una parte con 0 è una zona che il controllo non ha guardato.

| Giro | Parte | Oggetti controllati |
|---|---|---|
| rapide · inizio | `Fenicotteri` | 4 |
| rapide · inizio | `Fenicotteri/fenicottero2` | 1 |
| rapide · inizio | `Giro` | 4 |
| rapide · inizio | `Giro/GommoneGiallo` | 15 |
| rapide · inizio | `Giro/Nastro` | 39 |
| rapide · inizio | `Giro/lampada_emergenza` | 2 |
| rapide · inizio | `Guscio` | 115 |
| rapide · inizio | `Guscio/FoglioUscita` | 6 |
| rapide · inizio | `Guscio/Lucine_corda` | 4 |
| rapide · inizio | `Guscio/Lucine_corda2` | 4 |
| rapide · inizio | `Guscio/Lucine_corda3` | 4 |
| rapide · inizio | `Guscio/Lucine_corda4` | 4 |
| rapide · inizio | `Guscio/Roccia` | 16 |
| rapide · inizio | `Guscio/capanna_tiki` | 1 |
| rapide · inizio | `Guscio/corallo` | 1 |
| rapide · inizio | `Guscio/corrimano_bambu` | 1 |
| rapide · inizio | `Guscio/fiori` | 1 |
| rapide · inizio | `Guscio/griglia_scolo` | 1 |
| rapide · inizio | `Guscio/liane` | 1 |
| rapide · inizio | `Guscio/pallone` | 1 |
| rapide · inizio | `Guscio/palma_finta` | 1 |
| rapide · inizio | `Guscio/pappagallo` | 1 |
| rapide · inizio | `Guscio/scimmia` | 1 |
| rapide · inizio | `Guscio/tartaruga` | 1 |
| rapide · inizio | `Guscio/totem_tiki` | 1 |
| rapide · inizio | `Traghetto/GommoneTraghetto` | 15 |
| rapide · inizio | `Tubo` | 1 |
| rapide · rapide_notte | `Fenicotteri` | 4 |
| rapide · rapide_notte | `Fenicotteri/fenicottero2` | 1 |
| rapide · rapide_notte | `Giro` | 4 |
| rapide · rapide_notte | `Giro/GommoneGiallo` | 15 |
| rapide · rapide_notte | `Giro/Nastro` | 39 |
| rapide · rapide_notte | `Giro/lampada_emergenza` | 2 |
| rapide · rapide_notte | `Guscio` | 115 |
| rapide · rapide_notte | `Guscio/FoglioUscita` | 6 |
| rapide · rapide_notte | `Guscio/Lucine_corda` | 4 |
| rapide · rapide_notte | `Guscio/Lucine_corda2` | 4 |
| rapide · rapide_notte | `Guscio/Lucine_corda3` | 4 |
| rapide · rapide_notte | `Guscio/Lucine_corda4` | 4 |
| rapide · rapide_notte | `Guscio/Roccia` | 16 |
| rapide · rapide_notte | `Guscio/capanna_tiki` | 1 |
| rapide · rapide_notte | `Guscio/corallo` | 1 |
| rapide · rapide_notte | `Guscio/corrimano_bambu` | 1 |
| rapide · rapide_notte | `Guscio/fiori` | 1 |
| rapide · rapide_notte | `Guscio/griglia_scolo` | 1 |
| rapide · rapide_notte | `Guscio/liane` | 1 |
| rapide · rapide_notte | `Guscio/pallone` | 1 |
| rapide · rapide_notte | `Guscio/palma_finta` | 1 |
| rapide · rapide_notte | `Guscio/pappagallo` | 1 |
| rapide · rapide_notte | `Guscio/scimmia` | 1 |
| rapide · rapide_notte | `Guscio/tartaruga` | 1 |
| rapide · rapide_notte | `Guscio/totem_tiki` | 1 |
| rapide · rapide_notte | `Traghetto/GommoneTraghetto` | 15 |
| rapide · rapide_notte | `Tubo` | 1 |
| rapide · rapide_dopo | `Fenicotteri` | 4 |
| rapide · rapide_dopo | `Fenicotteri/fenicottero2` | 1 |
| rapide · rapide_dopo | `Giro` | 4 |
| rapide · rapide_dopo | `Giro/GommoneGiallo` | 18 |
| rapide · rapide_dopo | `Giro/Nastro` | 39 |
| rapide · rapide_dopo | `Giro/lampada_emergenza` | 2 |
| rapide · rapide_dopo | `Guscio` | 115 |
| rapide · rapide_dopo | `Guscio/FoglioUscita` | 6 |
| rapide · rapide_dopo | `Guscio/Lucine_corda` | 4 |
| rapide · rapide_dopo | `Guscio/Lucine_corda2` | 4 |
| rapide · rapide_dopo | `Guscio/Lucine_corda3` | 4 |
| rapide · rapide_dopo | `Guscio/Lucine_corda4` | 4 |
| rapide · rapide_dopo | `Guscio/Roccia` | 16 |
| rapide · rapide_dopo | `Guscio/capanna_tiki` | 1 |
| rapide · rapide_dopo | `Guscio/corallo` | 1 |
| rapide · rapide_dopo | `Guscio/corrimano_bambu` | 1 |
| rapide · rapide_dopo | `Guscio/fiori` | 1 |
| rapide · rapide_dopo | `Guscio/griglia_scolo` | 1 |
| rapide · rapide_dopo | `Guscio/liane` | 1 |
| rapide · rapide_dopo | `Guscio/pallone` | 1 |
| rapide · rapide_dopo | `Guscio/palma_finta` | 1 |
| rapide · rapide_dopo | `Guscio/pappagallo` | 1 |
| rapide · rapide_dopo | `Guscio/scimmia` | 1 |
| rapide · rapide_dopo | `Guscio/tartaruga` | 1 |
| rapide · rapide_dopo | `Guscio/totem_tiki` | 1 |
| rapide · rapide_dopo | `Traghetto/GommoneTraghetto` | 15 |
| rapide · rapide_dopo | `Tubo` | 1 |
| sala_principale · rapide_sala | `60_rapide_innesto/FoglioEntrata` | 6 |
| sala_principale · rapide_sala | `60_rapide_innesto/ParatiaF2` | 1 |
| sala_principale · rapide_sala | `60_rapide_innesto/PortaRapide` | 13 |
| sala_principale · rapide_sala | `60_rapide_innesto/PortaUscita` | 13 |
| sala_principale · rapide_sala | `60_rapide_innesto/Rapide` | 249 |

### Parti nascoste all'inizio

Le parti nascoste nel giro iniziale (compaiono più avanti, o sono le versioni spente o accese di una luce, o effetti). "Controllata nello stato" vuol dire che un giro con stato le ha viste visibili; "mai controllata" va guardato.

| Scena | Parte nascosta | Mesh | Controllata |
|---|---|---|---|
| rapide | `Agnellino/BambinoAgnello` | 3 | no: creatura, si muove (la guarda il collaudo) |
| rapide | `Giro/Acqua_gorgo` | 1 | sì, in uno stato |
| rapide | `Giro/Acqua_onda0` | 1 | sì, in uno stato |
| rapide | `Giro/Acqua_onda1` | 1 | sì, in uno stato |
| rapide | `Giro/Acqua_onda2` | 1 | sì, in uno stato |
| rapide | `LeiRapide/@Node3D@1158` | 11 | **mai controllata** |
| rapide | `LeiRapide/@Node3D@2098` | 11 | **mai controllata** |
| rapide | `LeiRapide/@Node3D@226` | 11 | **mai controllata** |
| rapide | `Lei_laguna_a/LeiNellAcqua` | 11 | **mai controllata** |
| rapide | `Lei_laguna_a/LuceSottacqua/AloneDiLei` | 1 | **mai controllata** |
| sala_principale | `60_rapide_innesto/Rapide/Agnellino/BambinoAgnello` | 3 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `60_rapide_innesto/Rapide/LeiRapide/@Node3D@6251` | 11 | **mai controllata** |
| sala_principale | `60_rapide_innesto/RigaDOro` | 1 | no: variante nello stesso posto di una parte controllata |

### MultiMesh non controllati

Senza le trasformazioni nel meta "trasformazioni" del nodo o della risorsa MultiMesh (vedi `_espandi_multimesh`):

- `rapide · Scaglie`
- `rapide · Scaglie`
- `rapide · Scaglie`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@5662`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@5663`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@5664`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@5665`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@5597`
- `sala_principale · 31_racconto_torta/TortaDiSale/Candeline`
- `sala_principale · 60_rapide_innesto/Rapide/Scaglie`

## Eccezioni non più trovate (si possono togliere dal file)

- torre · ingombro · `SalaInseguimento/InseguimentoStruttura/ins_A_struttura`
- torre · ingombro · `SalaInseguimento/InseguimentoTubi/ins_A_tubo_3`
- torre · ingombro · `SalaInseguimento/InseguimentoTubi/ins_A_tubo_2`
- torre · ingombro · `SalaInseguimento/InseguimentoTubi/ins_A_tubo_1`
- torre · ingombro · `SalaInseguimento/InseguimentoTubi/ins_A_tubo_0`
- torre · ingombro · `TorreScivoli/torre_tubo_inseguimento`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_4`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_6`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_2`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_7`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_5`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_3`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_r1_0`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_c3b_0`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_c3b_1`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_c3b_2`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_13`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_14`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_15`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_16`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_17`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_18`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_19`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_20`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_21`
- tecnici · compenetra · `Tecnici/Logica/SerrandaMagazzino/Lamelle_22`
- risalita · compenetra · `Risalita/Fiume/paratia/Mesh_0`
- risalita · compenetra · `Risalita/Fiume/paratia4/Mesh_0`
- risalita · compenetra · `Risalita/Fiume/paratia5/Mesh_0`
- sottomarino · compenetra · `Ostacolo_vetrina_484/corallo/Mesh_0`
- sottomarino · ingombro · `Approdo/PortelloPerno/@MeshInstance3D@243`
- sottomarino · ingombro · `Approdo/@MeshInstance3D@226`
- sottomarino · ingombro · `Galleria_425/struttura_mosaico`
- sottomarino · ingombro · `Tunnel_432/struttura_mosaico`
- sottomarino · ingombro · `Galleria_425/@MeshInstance3D@844`
- sottomarino · ingombro · `Galleria_425/@MeshInstance3D@842`
- sottomarino · ingombro · `Tunnel_408/struttura_mosaico`
- sottomarino · ingombro · `Galleria_205/struttura_mosaico`
- sottomarino · ingombro · `Tunnel_216/struttura_mosaico`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@813`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@811`
- sottomarino · ingombro · `Tunnel_192/struttura_mosaico`
- sottomarino · ingombro · `Galleria_425/@MeshInstance3D@898`
- sottomarino · ingombro · `Galleria_425/@MeshInstance3D@897`
- sottomarino · ingombro · `Galleria_425/Fascia`
- sottomarino · ingombro · `Galleria_425/@MeshInstance3D@895`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@827`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@826`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@824`
- sottomarino · ingombro · `Galleria_205/Fascia`
- torre · ingombro · `SalaInseguimento/Serpentone/Tenda_Serpentone_4`
- torre · ingombro · `SalaInseguimento/Serpentone/Tenda_Serpentone_3`
- torre · ingombro · `SalaInseguimento/Serpentone/Tenda_Serpentone_2`
- torre · ingombro · `SalaInseguimento/Serpentone/Tenda_Serpentone_1`
- torre · ingombro · `SalaInseguimento/Serpentone/Tenda_Serpentone_0`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_0`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_3`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_1`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_2`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_4`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_7`
- torre · compenetra · `SalaInseguimento/Serpentone/Tenda_Serpentone_6`
- torre · ingombro · `SalaInseguimento/Serpentone/Tenda_Serpentone_6`
- interni · compenetra · `Interni/Ambienti/Stanzino/stanzino_pelle`
- interni · ingombro · `Interni/Ambienti/Cabine/cabine_corridoio`
- interni · ingombro · `Interni/Ambienti/Cabine/cabine_dietro`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_0`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_1`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_2`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_3`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_4`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_5`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_6`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_7`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_8`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_9`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_10`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_11`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_12`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_13`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_14`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_15`
- sottomarino · ingombro · `Galleria_205/struttura_guscio`
- sottomarino · ingombro · `Galleria_425/struttura_guscio`
- sottomarino · ingombro · `Tunnel_192/struttura_guscio`
- sottomarino · ingombro · `Tunnel_216/struttura_guscio`
- sottomarino · ingombro · `Tunnel_408/struttura_guscio`
- sottomarino · ingombro · `Tunnel_408/struttura_vetro`
- sottomarino · ingombro · `Tunnel_408/struttura_graniglia`
- sottomarino · ingombro · `Tunnel_432/struttura_guscio`
- sottomarino · ingombro · `Tunnel_432/struttura_vetro`
- sottomarino · ingombro · `Tunnel_432/struttura_graniglia`
- sottomarino · ingombro · `MareFuori/Riflesso_393`
- sottomarino · ingombro · `Tunnel_432/struttura_costole`
- sala · ingombro · `Gioco/LeiSbuca/MedusaFossa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Tentacoli`
- torre · compenetra · `ObloLei/Vetro`
- torre · compenetra · `ObloLei/Lei/Lei/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Cornea`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_1`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_2`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_3`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_4`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_5`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_16`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_17`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_18`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_19`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_20`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_21`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_22`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_23`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_24`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_25`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_26`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_27`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_28`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_29`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_est2_02_anta/Targhetta10`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_est_01_anta/Targhetta13`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_est_07_anta/Targhetta14`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietto_sbatte_anta/Targhetta31`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_est_09_giallo_anta/Targhetta15`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_ovest_02_anta/Targhetta18`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_ovest_05_anta/Targhetta21`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_ovest_11_anta/Targhetta26`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/armadietti_ovest_15_anta/Targhetta30`
- show · ingombro · `VascaShow/Arredo/Piede_scaletta4`
- show · ingombro · `VascaShow/Arredo/Curva_scaletta4`
- show · ingombro · `VascaShow/Arredo/Piede_scaletta3`
- show · ingombro · `VascaShow/Arredo/Curva_scaletta3`
- show · compenetra · `VascaShow/Lei/LeiDelloShow/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Tentacoli`
- show · compenetra · `VascaShow/Gommone3/Corda`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_16`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_17`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_18`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_19`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_20`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_21`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_22`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_23`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_24`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_25`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_26`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_27`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_28`
- tecnici · compenetra · `Tecnici/Ambienti/Raccordo/Vene/Collari_29`
- sottomarino · ingombro · `Stazione/GrataStazione/Sbarre`
- sottomarino · ingombro · `Stazione/Fascia`
- sottomarino · ingombro · `Stazione/FasciaNera`
- sottomarino · ingombro · `Stazione/struttura_costole`
- sottomarino · ingombro · `Stazione/struttura_guscio_parete`
- sottomarino · ingombro · `Stazione/struttura_parete`
- sottomarino · ingombro · `Stazione/struttura_colli`
- sottomarino · ingombro · `Stazione/struttura_guscio_colli`
