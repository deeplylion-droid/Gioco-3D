# Controllo di posizionamento

Scritto da `godot/tests/controllo_posizionamento.gd` il 2026-12-24 22:49:25. Problemi: **sospeso** (niente a meno di 5 cm: né sotto, né una parete, un soffitto o un altro oggetto a cui sia attaccato), **ingombro** (qualcosa di visibile, con o senza collisione, a meno di 10 cm dall'asse del giocatore, fra 0.35 e 2.00 m sopra il pavimento), **compenetrato** e **coperto** (Polaroid, pulsanti, porte, cancelli, oggetti da raccogliere), **compenetra** (due oggetti di scena l'uno dentro l'altro), **estremita_libera** (un tubo o un cavo con un capo che non tocca niente). Come si usa: `LEGGIMI.md` qui accanto.

Nuovi: 7. Già noti (in `godot/tests/posizionamento_eccezioni.json`): 28. Eccezioni non più trovate: 49.

## Nuovi

### 30_racconto_flotta

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| da assegnare | compenetra | `30_racconto_flotta/Flotta_60` | 14.12, 0.06, 19.27 | il 20% dei suoi vertici è dentro Sala/AngoloPalloni/pallone_dentro_6 |
| da assegnare | compenetra | `30_racconto_flotta/Flotta_68` | 19.39, 0.06, 14.86 | il 27% dei suoi vertici è dentro Sala/Oggetti/ogg_panca_82 |
| da assegnare | compenetra | `30_racconto_flotta/Flotta_84` | 5.43, 0.05, 17.25 | il 20% dei suoi vertici è dentro Sala/Oggetti/ogg_tubi_galleggianti_70 |
| da assegnare | compenetra | `30_racconto_flotta/Flotta_93` | 0.67, -2.16, 2.87 | passa dentro Piscina/LucePortellone/Anello per 12 cm (nel pieno, per esempio, in (0.68, -2.16, 2.81)) |

### interni

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| ambienti-1 | compenetra | `Interni/Pastello_bianco_otto/@MeshInstance3D@2176` | 0.89, 0.57, 26.95 | passa dentro Interni/Ambienti/Spogliatoi/spogliatoi_statico per 4 cm (nel pieno, per esempio, in (0.89, -0.04, 26.5)) [modello: interni.tscn] |
| ambienti-1 | ingombro | `Interni/Pastello_bianco_otto/@MeshInstance3D@2176` | 0.75, -0.20, 28.25 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.38 m sopra il pavimento (7 celle da 25 cm) (pavimento a y -0.20), senza collisione (si attraversa) [modello: interni.tscn] |

### tecnici

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| grafica | compenetra | `Tecnici/LuciTecnici/Lumino02/lumino/Presa` | -17.24, 0.51, 27.20 | passa dentro Tecnici/Ambienti/Raccordo/scaffale_1_0 per 3 cm (nel pieno, per esempio, in (-17.24, 0.48, 27.22)) |

## Già noti

### interni

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tornello_rotore` | -0.25, 0.00, 25.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: si passa dal tornello: il rotore gira quando lo spingi, come una porta |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tornello_telaio` | -0.75, 0.00, 25.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (12 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: si passa dal tornello: il rotore gira quando lo spingi, come una porta |

### risalita

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | ingombro | `Risalita/ArredoCorridoioFiume/quadro_elettrico` | -5.50, -5.40, 52.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.15 e 1.83 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -5.40), senza collisione (si attraversa) | voluto: a muro (regola del coordinatore del 23 ottobre): il quadro elettrico del corridoio del fiume è avvitato al muro ovest, sporge 22 cm, fra 1,15 e 1,83 m; non pende nel passaggio; passaggio libero 1,78 m all'altezza della testa (corridoio largo 2 m, di fronte solo l'oblò a filo e le lampade sopra i 2,1 m) (ambienti-1, arredo A+C del 30 ottobre) |

### sala

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_2` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_3` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_4` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_5` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_6` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_7` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| ambienti-1 | ingombro | `Sala/AreaBimbi/sala_struttura_gioco` | -15.50, 0.00, -19.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (85 celle da 25 cm) (pavimento a y -0.00), con la collisione (ci si sbatte contro) | voluto: struttura per bambini: i tettucci e le sbarre stanno all'altezza della testa di un adulto, ci si urta come contro un muro e si passa accovacciati (scelta dell'utente, 22 ottobre) |

### tecnici

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_c3b_0` | -16.00, 2.35, 31.30 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 4 cm sotto la sua superficie (per esempio in (-16.0, 2.35, 31.3), lo spigolo da (-16.0, 0.01, 31.45) a (-16.0, 2.79, 31.27)) | voluto: i tubi lungo il muro passano nelle costole d'acciaio del corridoio come nei fori delle ordinate di una nave, con un collare di passaggio su ogni faccia della costola (scelta del coordinatore, 23 ottobre); le staffe sono fuori dalle costole |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_c3b_1` | -16.00, 2.34, 34.30 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 3 cm sotto la sua superficie (per esempio in (-16.0, 2.34, 34.3), lo spigolo da (-16.0, 0.01, 34.45) a (-16.0, 2.79, 34.27)) | voluto: i tubi lungo il muro passano nelle costole d'acciaio del corridoio come nei fori delle ordinate di una nave, con un collare di passaggio su ogni faccia della costola (scelta del coordinatore, 23 ottobre); le staffe sono fuori dalle costole |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_c3b_2` | -15.99, 2.33, 34.46 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 3 cm sotto la sua superficie (per esempio in (-15.99, 2.33, 34.46), lo spigolo da (-15.99, 2.79, 34.46) a (-15.99, 0.01, 34.46)) | voluto: i tubi lungo il muro passano nelle costole d'acciaio del corridoio come nei fori delle ordinate di una nave, con un collare di passaggio su ogni faccia della costola (scelta del coordinatore, 23 ottobre); le staffe sono fuori dalle costole |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/ArredoRisalita/G_tubi_r1_0` | -2.28, -6.90, 48.86 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.28, -6.9, 48.86), lo spigolo da (-2.39, -9.04, 48.86) a (-2.25, -6.26, 48.86)) | voluto: i tubi lungo il muro passano nelle costole d'acciaio del corridoio come nei fori delle ordinate di una nave, con un collare di passaggio su ogni faccia della costola (scelta del coordinatore, 23 ottobre); le staffe sono fuori dalle costole |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_13` | -15.90, 0.95, 20.34 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 1 cm sotto la sua superficie (per esempio in (-15.9, 0.95, 20.34), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_14` | -15.90, 1.01, 20.34 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 1 cm sotto la sua superficie (per esempio in (-15.9, 1.01, 20.34), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_15` | -15.90, 1.08, 20.35 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-15.9, 1.08, 20.35), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_16` | -15.90, 1.15, 20.35 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-15.9, 1.15, 20.35), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_17` | -15.90, 1.22, 20.35 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-15.9, 1.22, 20.35), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_18` | -15.90, 1.29, 20.35 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-15.9, 1.29, 20.35), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_19` | -15.90, 1.37, 20.35 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-15.9, 1.37, 20.35), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_20` | -15.90, 1.43, 20.35 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-15.9, 1.43, 20.35), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_21` | -15.90, 1.50, 20.36 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 1 cm sotto la sua superficie (per esempio in (-15.9, 1.5, 20.36), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | compenetra | `Tecnici/Logica/SerrandaMagazzino/Lamelle_22` | -15.90, 1.57, 20.36 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 1 cm sotto la sua superficie (per esempio in (-15.9, 1.57, 20.36), lo spigolo da (-15.9, 0.01, 20.32) a (-15.9, 2.49, 20.38)) | voluto: le lamelle della serranda alzata scorrono dentro le sue guide laterali, come in una serranda vera |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/ATTUATORE_stagno` | -2.50, -9.05, 47.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.52 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) | voluto: fissato al muro est della sala pompe accanto alla porta, a 1,2-1,52 m da terra: sporge 24,2 cm dal muro, staffa compresa (al più 25); non pende nel passaggio (staffa a muro); davanti, alla testa, 17,6 m liberi fino al muro ovest (almeno 80 cm). Regola del coordinatore per le cose a muro, 23 ottobre (ambienti-2) |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/QUADRO_elettrico` | -3.50, -9.05, 31.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.90 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) | voluto: quadro elettrico appeso al muro sud della sala pompe, da 0,9 a 2,65 m: sporge 24 cm dal muro (era 56; profondità 0,24 m nel generatore), fissato al muro, non pende nel passaggio; davanti, alla testa, la sala libera per oltre 3 m. Regola del coordinatore per le cose a muro, 23 ottobre (ambienti-2) |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/QUADRO_strumenti` | -3.50, -9.05, 36.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.30 e 2.00 m sopra il pavimento (5 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) | voluto: pannello degli strumenti appeso al muro sud della sala pompe, da 1,3 a 2,25 m: sporge 24 cm dal muro (era 36; profondità 0,24 m nel generatore), fissato al muro, non pende nel passaggio; davanti, alla testa, la sala libera per oltre 3 m. Regola del coordinatore per le cose a muro, 23 ottobre (ambienti-2) |
| ambienti-2 | ingombro | `Tecnici/Ambienti/SalaPompe/SALA_ringhiera` | -2.75, -9.05, 36.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.10 m sopra il pavimento (6 celle da 25 cm) (pavimenti fra y -9.05 e -8.89), senza collisione (si attraversa) | voluto: i montanti in cima alla scaletta della vasca di raccolta (escono 25 cm dal bordo, fino a 0,9 m): si esce dalla vasca passandoci in mezzo; la ringhiera vera ha le sue scatole di collisione |

## Copertura

Per ogni giro, quanti oggetti di scena si sono controllati in ogni parte. Una parte con 0 è una zona che il controllo non ha guardato.

| Giro | Parte | Oggetti controllati |
|---|---|---|
| sala_principale · inizio | `30_racconto_flotta` | 119 |
| sala_principale · inizio | `CieloSala` | 5 |
| sala_principale · inizio | `CieloSala/Vene` | 1 |
| sala_principale · inizio | `Gioco/EnigmaAcquari` | 196 |
| sala_principale · inizio | `Gioco/SogliaSala` | 1 |
| sala_principale · inizio | `Gioco/StoriaD3` | 7 |
| sala_principale · inizio | `Interni/Ambienti` | 182 |
| sala_principale · inizio | `Interni/Gioco` | 1 |
| sala_principale · inizio | `Interni/LampadaTornelli` | 2 |
| sala_principale · inizio | `Interni/Meccanismi` | 1 |
| sala_principale · inizio | `Interni/Pastello_bianco_otto` | 1 |
| sala_principale · inizio | `Interni/Polaroid` | 3 |
| sala_principale · inizio | `Interni/StoriaD1` | 6 |
| sala_principale · inizio | `Interni/Zaino` | 1 |
| sala_principale · inizio | `LuciSala/LuciAreaBimbi` | 92 |
| sala_principale · inizio | `Mascotte/InsegnaJilly` | 23 |
| sala_principale · inizio | `Mascotte/ManifestoJilly` | 4 |
| sala_principale · inizio | `Mascotte/StatuaPolpoA` | 1 |
| sala_principale · inizio | `Mascotte/StatuaPolpoB` | 1 |
| sala_principale · inizio | `Mascotte/StatuaSqualo` | 1 |
| sala_principale · inizio | `Mascotte/TargaJilly` | 1 |
| sala_principale · inizio | `Piscina/EnigmaGiocattoli` | 9 |
| sala_principale · inizio | `Piscina/LucePortellone` | 1 |
| sala_principale · inizio | `Polaroid/Polaroid04` | 1 |
| sala_principale · inizio | `Polaroid/Polaroid05` | 1 |
| sala_principale · inizio | `Polaroid/Polaroid06` | 1 |
| sala_principale · inizio | `Polaroid/Polaroid07` | 1 |
| sala_principale · inizio | `Polaroid/Polaroid08` | 1 |
| sala_principale · inizio | `Polaroid/Polaroid09` | 1 |
| sala_principale · inizio | `Risalita` | 427 |
| sala_principale · inizio | `Risalita/ArredoCorridoioFiume` | 9 |
| sala_principale · inizio | `Risalita/BambinoCorridoioFiume` | 3 |
| sala_principale · inizio | `Risalita/CartelloPozzeColorate` | 8 |
| sala_principale · inizio | `Risalita/Corrimano` | 7 |
| sala_principale · inizio | `Risalita/NastroCimaScala` | 26 |
| sala_principale · inizio | `Risalita/ObloFiume` | 3 |
| sala_principale · inizio | `Risalita/ObloPersonale` | 3 |
| sala_principale · inizio | `Risalita/ObloServizio` | 3 |
| sala_principale · inizio | `Risalita/Polaroid13` | 1 |
| sala_principale · inizio | `Risalita/Polaroid15` | 1 |
| sala_principale · inizio | `Risalita/StoriaDF` | 7 |
| sala_principale · inizio | `Risalita/lampada_emergenza` | 2 |
| sala_principale · inizio | `Sala/AngoloPalloni` | 129 |
| sala_principale · inizio | `Sala/AngoloScatoloni` | 148 |
| sala_principale · inizio | `Sala/AreaBimbi` | 4 |
| sala_principale · inizio | `Sala/Dettagli` | 733 |
| sala_principale · inizio | `Sala/Interattivi` | 8 |
| sala_principale · inizio | `Sala/Oggetti` | 68 |
| sala_principale · inizio | `Sala/Piscina` | 6 |
| sala_principale · inizio | `Sala/TorreScivoli` | 2 |
| sala_principale · inizio | `Sala/VascaCentrale` | 33 |
| sala_principale · inizio | `Tecnici/Ambienti` | 465 |
| sala_principale · inizio | `Tecnici/LampeggianteParatia1` | 2 |
| sala_principale · inizio | `Tecnici/Logica` | 38 |
| sala_principale · inizio | `Tecnici/LuciTecnici` | 6 |
| sala_principale · inizio | `Tecnici/StoriaD2` | 7 |
| sala_principale · inizio | `Vasca/Medusa` | 8 |

### Parti nascoste all'inizio

Le parti nascoste nel giro iniziale (compaiono più avanti, o sono le versioni spente o accese di una luce, o effetti). "Controllata nello stato" vuol dire che un giro con stato le ha viste visibili; "mai controllata" va guardato.

| Scena | Parte nascosta | Mesh | Controllata |
|---|---|---|---|
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2492` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2493` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2494` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2495` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2496` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2497` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioBlu/Acqua/Surface` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioBlu/Graybox/Superficie` | 1 | no: segnaposto graybox, al suo posto si vede il modello vero |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioBlu/Vetro/Volume` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioGiallo/Acqua/Surface` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioGiallo/Graybox/Superficie` | 1 | no: segnaposto graybox, al suo posto si vede il modello vero |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioGiallo/Vetro/Volume` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioMisto/Acqua/Surface` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioMisto/Graybox/Superficie` | 1 | no: segnaposto graybox, al suo posto si vede il modello vero |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioMisto/Vetro/Volume` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Gioco/EnigmaAcquari/BambinoAcquari/BambinoCubo` | 4 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola` | 6 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/LeiSbuca/MedusaFossa` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Gioco/LeiSbuca/SchizzoCoda/Corona` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/LeiSbuca/SchizzoCoda/Schiuma` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/LeiSbuca/SchizzoTesta/Corona` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/LeiSbuca/SchizzoTesta/Schiuma` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Corridoio/acqua_pozze_corridoio` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Spogliatoi/acqua_lavapiedi` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Spogliatoi/acqua_pozze_spogliatoi` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Stanzino/acqua_pozza_stanzino` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `LuciSala/@Node3D@2648/@MeshInstance3D@2649` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2648/@MeshInstance3D@2650` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2648/@MeshInstance3D@2651` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2648/@MeshInstance3D@2652` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2654/@MeshInstance3D@2655` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2654/@MeshInstance3D@2656` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2654/@MeshInstance3D@2657` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2654/@MeshInstance3D@2658` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2660/@MeshInstance3D@2661` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2660/@MeshInstance3D@2662` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2660/@MeshInstance3D@2663` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2660/@MeshInstance3D@2664` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2666/@MeshInstance3D@2668` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2666/@MeshInstance3D@2669` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2666/@MeshInstance3D@2670` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/SalaNave/OndaSala/@MeshInstance3D@2679` | 1 | **mai controllata** |
| sala_principale | `Mascotte/StatuaSqualo/PolliceGiu` | 1 | **mai controllata** |
| sala_principale | `Mascotte/StatuaSqualo/PolvereVetroresina` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_1` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_2` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_3` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_4` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_5` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_6` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_7` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_8` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/Corpo/Destra/mano_destra/ScheletroDestro/Skeleton3D/cerotto_8_chiuso` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/EffettoSottacqua/UnderwaterQuad` | 1 | **mai controllata** |
| sala_principale | `Player/Head/Camera3D/ViewModel` | 22 | **mai controllata** |
| sala_principale | `Player/WaterPack/Aspirazione` | 2 | **mai controllata** |
| sala_principale | `Player/WaterPack/GettoPotente/@MeshInstance3D@2972` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Player/WaterPack/GettoPotente/@MeshInstance3D@2973` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Regia/Colpo3Cam3/TelecameraDiCarta` | 1 | **mai controllata** |
| sala_principale | `Regia/CordinoVuoto` | 1 | **mai controllata** |
| sala_principale | `Risalita/BambinoCorridoioFiume/BambinoCubo/Calmo/Scheletro/Skeleton3D/RightHand/pastello` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/BambinoCorridoioFiume/BambinoCubo/Rivelato/Scheletro/Skeleton3D/RightHand/pastello` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/Fiume` | 665 | **mai controllata** |
| sala_principale | `Risalita/FondoVanoCapannone` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria` | 315 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/ObloFiume/Lei/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/ObloPersonale/Lei/Lei` | 12 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/ObloPersonale/PalmoControPalmo/Impronte` | 1 | **mai controllata** |
| sala_principale | `Risalita/ObloServizio/Lei/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/StanzaPozze` | 167 | **mai controllata** |
| sala_principale | `Tecnici/Ambienti/SalaPompe/ACQUA_vasca_raccolta` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Tecnici/LuciTecnici/Lumino00/lumino/Acqua` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Tecnici/LuciTecnici/Lumino02/lumino/Acqua` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Vasca/Medusa/@Node3D@101/@MeshInstance3D@102` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@101/@MeshInstance3D@103` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@101/@MeshInstance3D@104` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@101/@MeshInstance3D@105` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@101/@MeshInstance3D@106` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@101/@MeshInstance3D@107` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@109/@MeshInstance3D@110` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@109/@MeshInstance3D@111` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@109/@MeshInstance3D@112` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@109/@MeshInstance3D@113` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@109/@MeshInstance3D@114` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@109/@MeshInstance3D@115` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@117/@MeshInstance3D@118` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@117/@MeshInstance3D@119` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@117/@MeshInstance3D@120` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@117/@MeshInstance3D@121` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@117/@MeshInstance3D@122` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@117/@MeshInstance3D@123` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@125/@MeshInstance3D@126` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@125/@MeshInstance3D@127` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@125/@MeshInstance3D@128` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@125/@MeshInstance3D@129` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@125/@MeshInstance3D@130` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@125/@MeshInstance3D@131` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@133/@MeshInstance3D@134` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@133/@MeshInstance3D@135` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@133/@MeshInstance3D@136` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@133/@MeshInstance3D@137` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@133/@MeshInstance3D@138` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@133/@MeshInstance3D@139` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@93/@MeshInstance3D@94` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@93/@MeshInstance3D@95` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@93/@MeshInstance3D@96` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@93/@MeshInstance3D@97` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@93/@MeshInstance3D@98` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@93/@MeshInstance3D@99` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@86` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@87` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@88` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@89` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@90` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@91` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Denti` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Gola` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Strappo` | 1 | no: creatura, si muove (la guarda il collaudo) |

### MultiMesh non controllati

Senza le trasformazioni nel meta "trasformazioni" del nodo o della risorsa MultiMesh (vedi `_espandi_multimesh`):

- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2674`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2675`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2676`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2677`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@2610`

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
