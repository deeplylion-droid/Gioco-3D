# Controllo di posizionamento

Scritto da `godot/tests/controllo_posizionamento.gd` il 2026-12-25 01:50:11. Problemi: **sospeso** (niente a meno di 5 cm: né sotto, né una parete, un soffitto o un altro oggetto a cui sia attaccato), **ingombro** (qualcosa di visibile, con o senza collisione, a meno di 10 cm dall'asse del giocatore, fra 0.35 e 2.00 m sopra il pavimento), **compenetrato** e **coperto** (Polaroid, pulsanti, porte, cancelli, oggetti da raccogliere), **compenetra** (due oggetti di scena l'uno dentro l'altro), **estremita_libera** (un tubo o un cavo con un capo che non tocca niente). Come si usa: `LEGGIMI.md` qui accanto.

Nuovi: 14. Già noti (in `godot/tests/posizionamento_eccezioni.json`): 75. Eccezioni non più trovate: 67.

## Nuovi

### 60_rapide_innesto

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| da assegnare | compenetra | `60_rapide_innesto/PortaRapide/Anta/@MeshInstance3D@3157` | 9.25, -4.35, 52.96 | passa dentro 60_rapide_innesto/PortaRapide/Anta per 76 cm (nel pieno, per esempio, in (9.25, -4.31, 52.96)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaRapide/Anta/@MeshInstance3D@3158` | 9.25, -3.73, 52.96 | passa dentro 60_rapide_innesto/PortaRapide/Anta per 76 cm (nel pieno, per esempio, in (9.25, -3.69, 52.96)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaRapide/Anta/Costa` | 9.25, -4.97, 52.96 | passa dentro 60_rapide_innesto/PortaRapide/Anta per 76 cm (nel pieno, per esempio, in (9.25, -4.93, 52.96)) |
| da assegnare | compenetra | `60_rapide_innesto/PortaUscita/Anta/@MeshInstance3D@3164` | 9.25, -0.72, 45.88 | passa dentro 60_rapide_innesto/PortaUscita/Anta per 76 cm (nel pieno, per esempio, in (9.25, -0.69, 45.88)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaUscita/Anta/@MeshInstance3D@3165` | 9.25, -0.10, 45.88 | passa dentro 60_rapide_innesto/PortaUscita/Anta per 76 cm (nel pieno, per esempio, in (9.25, -0.07, 45.88)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaUscita/Anta/Costa` | 9.25, -1.34, 45.88 | passa dentro 60_rapide_innesto/PortaUscita/Anta per 76 cm (nel pieno, per esempio, in (9.25, -1.31, 45.88)) |

### risalita

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| enigmi | compenetra | `Risalita/NastroCimaScala/@MeshInstance3D@705` | -24.36, 1.01, 39.45 | passa dentro Risalita/@MeshInstance3D@447 per 390 cm (nel pieno, per esempio, in (-21.08, 1.01, 39.45)) [modello: risalita.tscn] |
| enigmi | compenetra | `Risalita/ZonaVasca/Uscita/Saracinesca/Barra` | -35.95, 2.33, 12.04 | il 100% dei suoi vertici è dentro Risalita/ZonaVasca/Uscita/Cassone |
| enigmi | compenetra | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga` | -35.95, 2.37, 12.04 | il 100% dei suoi vertici è dentro Risalita/ZonaVasca/Uscita/Cassone |
| enigmi | compenetra | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga2` | -35.95, 2.49, 12.04 | il 100% dei suoi vertici è dentro Risalita/ZonaVasca/Uscita/Cassone |
| enigmi | staccato | `Risalita/ZonaQuinte/PortaDegliArtisti/Anta_porta_artisti` | -18.60, 1.04, 39.55 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a 1.0 cm. Con lui, staccati insieme, 2 oggetti che si reggono solo fra loro: Anta_assi, Stella_ottone. |
| enigmi | staccato | `Risalita/ZonaVasca/BuioVasca/Buio` | -48.00, 3.75, 21.20 | non tocca niente entro 5 mm (è a meno di 5 cm da qualcosa, ma non appoggia; sotto, il primo appoggio è a più di 5 m) |
| enigmi | staccato | `Risalita/ZonaVasca/Gola/Soglia` | -48.00, 2.50, 21.45 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a più di 5 m. Con lui, staccati insieme, 3 oggetti che si reggono solo fra loro: Fianco2, Fianco1, Architrave. |

### tecnici

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/lampada_rc3` | 9.08, 0.39, 45.96 | passa dentro 60_rapide_innesto/PortaUscita/@MeshInstance3D@3163 per 23 cm (nel pieno, per esempio, in (9.07, 0.4, 45.96)) |

## Già noti

### interni

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| ambienti-1 | compenetra | `Interni/Ambienti/Spogliatoi/tenda_doccia_2` | -5.22, 2.13, 27.28 | passa dentro Interni/Ambienti/Spogliatoi/docce_asta per 38 cm (nel pieno, per esempio, in (-5.19, 2.15, 27.28)) | voluto: gli anelli della tenda sono infilati nell'asta delle docce: l'asta ci passa in mezzo apposta |
| ambienti-1 | compenetra | `Interni/Ambienti/Spogliatoi/tenda_doccia_3` | -4.27, 2.13, 27.28 | passa dentro Interni/Ambienti/Spogliatoi/docce_asta per 25 cm (nel pieno, per esempio, in (-4.18, 2.15, 27.29)) | voluto: gli anelli della tenda sono infilati nell'asta delle docce: l'asta ci passa in mezzo apposta |
| ambienti-1 | compenetra | `Interni/Ambienti/Spogliatoi/tenda_doccia_4` | -3.32, 2.13, 27.28 | passa dentro Interni/Ambienti/Spogliatoi/docce_asta per 38 cm (nel pieno, per esempio, in (-3.29, 2.15, 27.28)) | voluto: gli anelli della tenda sono infilati nell'asta delle docce: l'asta ci passa in mezzo apposta |
| ambienti-1 | compenetra | `Interni/Ambienti/Spogliatoi/tenda_doccia_5` | -2.30, 2.13, 27.28 | passa dentro Interni/Ambienti/Spogliatoi/docce_asta per 31 cm (nel pieno, per esempio, in (-2.43, 2.15, 27.27)) | voluto: gli anelli della tenda sono infilati nell'asta delle docce: l'asta ci passa in mezzo apposta |
| ambienti-1 | compenetra | `Interni/Ambienti/Stanzino/stanzino_pelle` | 2.60, 1.30, 32.50 | passa dentro Interni/Ambienti/Spogliatoi/spogliatoi_statico per 139 cm (nel pieno, per esempio, in (1.51, 0.81, 31.92)) | voluto: è la pelle dei muri dello stanzino: lamiere e fasce chiodate a 6 mm dalla faccia interna; la parete ovest si appoggia al muro degli spogliatoi (x 11,0-11,2) e sta tutta dalla parte dello stanzino |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_1` | -6.00, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: tenda di plastica raccolta davanti alla sua doccia, senza collisione, fuori dalla strada (la corsia è a y 11,2-13,5); segue il rollio ma non si scosta quando la si tocca |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_2` | -5.00, 0.00, 27.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_3` | -4.25, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_4` | -3.25, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_5` | -2.00, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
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
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_0` | -0.64, -6.75, 48.14 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.75, 48.14), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_1` | -0.64, -6.75, 48.58 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.75, 48.59), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_10` | -2.21, -4.53, 53.72 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.21, -4.53, 53.72), lo spigolo da (-2.22, -6.15, 53.71) a (-2.2, -2.9, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_11` | -2.21, -4.08, 53.73 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.21, -4.08, 53.73), lo spigolo da (-2.22, -6.15, 53.71) a (-2.2, -2.9, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_12` | -2.21, -3.62, 53.73 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.21, -3.63, 53.73), lo spigolo da (-2.22, -6.15, 53.71) a (-2.2, -2.9, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_13` | -2.20, -3.18, 53.73 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.2, -3.18, 53.73), lo spigolo da (-2.22, -6.15, 53.71) a (-2.2, -2.9, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_14` | -1.13, -2.52, 53.75 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-1.13, -2.52, 53.75), lo spigolo da (-1.65, -2.52, 53.75) a (8.7, -2.55, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_15` | -0.68, -2.52, 53.75 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.68, -2.52, 53.75), lo spigolo da (-1.65, -2.52, 53.75) a (8.7, -2.55, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_16` | 0.47, -2.35, 53.74 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (0.47, -2.35, 53.74), lo spigolo da (-1.65, -2.35, 53.74) a (8.7, -2.35, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_17` | 0.92, -2.46, 53.77 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (0.92, -2.46, 53.77), lo spigolo da (-1.65, -2.45, 53.77) a (8.7, -2.49, 53.77)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_18` | 2.47, -2.35, 53.74 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (2.47, -2.35, 53.74), lo spigolo da (-1.65, -2.35, 53.74) a (8.7, -2.35, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_19` | 2.92, -2.49, 53.77 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (2.92, -2.49, 53.77), lo spigolo da (-1.65, -2.49, 53.77) a (8.7, -2.49, 53.77)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_2` | -0.64, -6.76, 49.09 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.76, 49.09), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_20` | 4.17, -2.54, 53.74 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (4.17, -2.54, 53.74), lo spigolo da (-1.65, -2.52, 53.75) a (8.7, -2.55, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_21` | 4.62, -2.38, 53.75 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (4.62, -2.38, 53.75), lo spigolo da (-1.65, -2.38, 53.75) a (8.7, -2.38, 53.75)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_22` | 7.32, -2.55, 53.74 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (7.32, -2.55, 53.74), lo spigolo da (-1.65, -2.52, 53.75) a (8.7, -2.55, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_23` | 7.77, -2.55, 53.74 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (7.77, -2.55, 53.74), lo spigolo da (-1.65, -2.52, 53.75) a (8.7, -2.55, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_24` | 6.57, -2.37, 50.97 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (6.57, -2.37, 50.97), lo spigolo da (6.57, -2.61, 51.3) a (6.57, 0.05, 47.62)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_25` | 6.57, -2.08, 50.62 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (6.57, -2.08, 50.62), lo spigolo da (6.57, -2.59, 51.31) a (6.57, 0.07, 47.63)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_26` | 6.60, -1.54, 49.73 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (6.6, -1.54, 49.73), lo spigolo da (6.61, -2.66, 51.26) a (6.59, 0.01, 47.59)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_27` | 6.73, -1.24, 49.39 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (6.73, -1.24, 49.39), lo spigolo da (6.73, -2.62, 51.3) a (6.73, 0.04, 47.6)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_28` | 6.61, -0.40, 48.12 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (6.61, -0.4, 48.12), lo spigolo da (6.61, 0.0, 47.58) a (6.63, -2.66, 51.26)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_29` | 6.70, -0.13, 47.77 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (6.7, -0.13, 47.77), lo spigolo da (6.7, -2.65, 51.27) a (6.7, 0.01, 47.58)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_3` | -0.64, -6.76, 49.53 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.76, 49.54), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_4` | -0.64, -6.76, 49.89 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.76, 49.89), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_5` | -0.64, -6.76, 50.33 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.76, 50.34), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_6` | -0.64, -6.77, 51.09 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.77, 51.09), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_7` | -0.64, -6.77, 51.53 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-0.64, -6.77, 51.54), lo spigolo da (-0.64, -6.75, 47.96) a (-0.64, -6.77, 51.61)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_8` | -2.22, -5.82, 53.71 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.22, -5.82, 53.71), lo spigolo da (-2.22, -6.15, 53.71) a (-2.2, -2.9, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/Vene/Collari_9` | -2.22, -5.37, 53.72 | dentro ci passa Tecnici/Ambienti/Raccordo/RACCORDO_dettagli, 2 cm sotto la sua superficie (per esempio in (-2.22, -5.38, 53.72), lo spigolo da (-2.22, -6.15, 53.71) a (-2.2, -2.9, 53.74)) | voluto: il collare d'ottone stringe il tubo: il tubo ci passa in mezzo apposta |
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
| ambienti-2 | ingombro | `Tecnici/CuorePompe/INSEGNA_cuore` | 3.25, -9.05, 36.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_10` | 2.75, -9.05, 38.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.67 e 1.77 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_11` | 2.75, -9.05, 38.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.47 e 1.56 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_19` | 2.75, -9.05, 36.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.46 e 1.57 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -9.05), senza collisione (si attraversa) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_20` | 2.75, -9.05, 36.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.67 e 1.77 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_21` | 2.75, -9.05, 36.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.89 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |
| ambienti-2 | ingombro | `Tecnici/CuorePompe/Lampadine_cuore_9` | 2.75, -9.05, 38.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.89 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -9.05), con la collisione (ci si sbatte contro) | voluto: è l'insegna a forma di cuore in piedi davanti alla turbina 2: ci si gira intorno; la lamiera ferma il giocatore, le lampadine sono avvitate sulla lamiera e sporgono pochi centimetri |

## Copertura

Per ogni giro, quanti oggetti di scena si sono controllati in ogni parte. Una parte con 0 è una zona che il controllo non ha guardato.

| Giro | Parte | Oggetti controllati |
|---|---|---|
| sala_principale · inizio | `30_racconto_flotta` | 113 |
| sala_principale · inizio | `31_racconto_torta` | 10 |
| sala_principale · inizio | `31_racconto_torta/TortaDiSale` | 3 |
| sala_principale · inizio | `60_rapide_innesto` | 1 |
| sala_principale · inizio | `60_rapide_innesto/ParatiaF2` | 1 |
| sala_principale · inizio | `60_rapide_innesto/PortaRapide` | 10 |
| sala_principale · inizio | `60_rapide_innesto/PortaUscita` | 10 |
| sala_principale · inizio | `CieloSala` | 5 |
| sala_principale · inizio | `CieloSala/Vene` | 1 |
| sala_principale · inizio | `Gioco/EnigmaAcquari` | 196 |
| sala_principale · inizio | `Gioco/SogliaSala` | 1 |
| sala_principale · inizio | `Gioco/StoriaD3` | 7 |
| sala_principale · inizio | `Interni` | 1 |
| sala_principale · inizio | `Interni/Ambienti` | 203 |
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
| sala_principale · inizio | `Risalita` | 432 |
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
| sala_principale · inizio | `Risalita/ZonaQuinte` | 4 |
| sala_principale · inizio | `Risalita/ZonaVasca` | 91 |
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
| sala_principale · inizio | `Tecnici/Ambienti` | 501 |
| sala_principale · inizio | `Tecnici/Buio` | 27 |
| sala_principale · inizio | `Tecnici/CuorePompe` | 108 |
| sala_principale · inizio | `Tecnici/LampeggianteParatia1` | 2 |
| sala_principale · inizio | `Tecnici/Logica` | 38 |
| sala_principale · inizio | `Tecnici/StoriaD2` | 7 |
| sala_principale · inizio | `Vasca/Medusa` | 8 |

### Parti nascoste all'inizio

Le parti nascoste nel giro iniziale (compaiono più avanti, o sono le versioni spente o accese di una luce, o effetti). "Controllata nello stato" vuol dire che un giro con stato le ha viste visibili; "mai controllata" va guardato.

| Scena | Parte nascosta | Mesh | Controllata |
|---|---|---|---|
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2656` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2657` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2658` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2659` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2660` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2661` | 1 | no: effetto o acqua, esclusi |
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
| sala_principale | `Interni/Ambienti/Cabine/figura_mano` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Interni/Ambienti/Corridoio/acqua_pozze_corridoio` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Corridoio/cigno` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Interni/Ambienti/Spogliatoi/acqua_lavapiedi` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Spogliatoi/acqua_pozze_spogliatoi` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Spogliatoi/mani_serranda` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Interni/Ambienti/Stanzino/acqua_pozza_stanzino` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Interni/Ambienti/Stanzino/regalo` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Interni/Ambienti/Stanzino/regalo_telo` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Interni/DocceNote/GocciaNota0` | 1 | **mai controllata** |
| sala_principale | `Interni/DocceNote/GocciaNota1` | 1 | **mai controllata** |
| sala_principale | `Interni/DocceNote/GocciaNota2` | 1 | **mai controllata** |
| sala_principale | `Interni/DocceNote/GocciaNota3` | 1 | **mai controllata** |
| sala_principale | `Interni/DocceNote/GocciaNota4` | 1 | **mai controllata** |
| sala_principale | `Interni/DocceNote/GocciaNota5` | 1 | **mai controllata** |
| sala_principale | `Interni/PaperellaVelo` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2812/@MeshInstance3D@2813` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2812/@MeshInstance3D@2814` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2812/@MeshInstance3D@2815` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2812/@MeshInstance3D@2816` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2818/@MeshInstance3D@2819` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2818/@MeshInstance3D@2820` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2818/@MeshInstance3D@2821` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2818/@MeshInstance3D@2822` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2824/@MeshInstance3D@2825` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2824/@MeshInstance3D@2826` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2824/@MeshInstance3D@2827` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2824/@MeshInstance3D@2828` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2830/@MeshInstance3D@2832` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2830/@MeshInstance3D@2833` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2830/@MeshInstance3D@2834` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/SalaNave/OndaSala/@MeshInstance3D@2843` | 1 | **mai controllata** |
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
| sala_principale | `Player/WaterPack/GettoPotente/@MeshInstance3D@3137` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Player/WaterPack/GettoPotente/@MeshInstance3D@3138` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Regia/CordinoVuoto` | 1 | **mai controllata** |
| sala_principale | `Risalita/BambinoCorridoioFiume/BambinoCubo/Calmo/Scheletro/Skeleton3D/RightHand/pastello` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/BambinoCorridoioFiume/BambinoCubo/Rivelato/Scheletro/Skeleton3D/RightHand/pastello` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/Deposito/Zona` | 97 | **mai controllata** |
| sala_principale | `Risalita/Fiume` | 784 | **mai controllata** |
| sala_principale | `Risalita/FondoVanoCapannone` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria` | 317 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/ObloFiume/Lei/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/ObloPersonale/Lei/Lei` | 12 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/ObloPersonale/PalmoControPalmo/Impronte` | 1 | **mai controllata** |
| sala_principale | `Risalita/ObloServizio/Lei/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/StanzaPozze` | 167 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga10` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga11` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga12` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga13` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga14` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga15` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga16` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga17` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga18` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga19` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga20` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga3` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga4` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga5` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga6` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga7` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga8` | 1 | **mai controllata** |
| sala_principale | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga9` | 1 | **mai controllata** |
| sala_principale | `Tecnici/Ambienti/SalaPompe/ACQUA_vasca_raccolta` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Vasca/Medusa/@Node3D@102/@MeshInstance3D@103` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@102/@MeshInstance3D@104` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@102/@MeshInstance3D@105` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@102/@MeshInstance3D@106` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@102/@MeshInstance3D@107` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@102/@MeshInstance3D@108` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@110/@MeshInstance3D@111` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@110/@MeshInstance3D@112` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@110/@MeshInstance3D@113` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@110/@MeshInstance3D@114` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@110/@MeshInstance3D@115` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@110/@MeshInstance3D@116` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@118/@MeshInstance3D@119` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@118/@MeshInstance3D@120` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@118/@MeshInstance3D@121` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@118/@MeshInstance3D@122` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@118/@MeshInstance3D@123` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@118/@MeshInstance3D@124` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@126/@MeshInstance3D@128` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@126/@MeshInstance3D@129` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@126/@MeshInstance3D@130` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@126/@MeshInstance3D@131` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@126/@MeshInstance3D@132` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@134/@MeshInstance3D@135` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@134/@MeshInstance3D@136` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@134/@MeshInstance3D@137` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@134/@MeshInstance3D@138` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@134/@MeshInstance3D@139` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@134/@MeshInstance3D@140` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@94/@MeshInstance3D@100` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@94/@MeshInstance3D@95` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@94/@MeshInstance3D@96` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@94/@MeshInstance3D@97` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@94/@MeshInstance3D@98` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/@Node3D@94/@MeshInstance3D@99` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@87` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@88` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@89` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@90` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@91` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Gocce/@MeshInstance3D@92` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Denti` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Gola` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Vasca/Medusa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Strappo` | 1 | no: creatura, si muove (la guarda il collaudo) |

### MultiMesh non controllati

Senza le trasformazioni nel meta "trasformazioni" del nodo o della risorsa MultiMesh (vedi `_espandi_multimesh`):

- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2838`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2839`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2840`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2841`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@2774`
- `sala_principale · 31_racconto_torta/TortaDiSale/Candeline`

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
- interni · ingombro · `Interni/Ambienti/Cabine/cabine_corridoio`
- interni · ingombro · `Interni/Ambienti/Cabine/cabine_dietro`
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
