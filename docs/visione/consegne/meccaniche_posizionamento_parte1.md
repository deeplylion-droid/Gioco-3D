# Controllo di posizionamento

Scritto da `godot/tests/controllo_posizionamento.gd` il 2026-12-25 01:55:16. Problemi: **sospeso** (niente a meno di 5 cm: né sotto, né una parete, un soffitto o un altro oggetto a cui sia attaccato), **ingombro** (qualcosa di visibile, con o senza collisione, a meno di 10 cm dall'asse del giocatore, fra 0.35 e 2.00 m sopra il pavimento), **compenetrato** e **coperto** (Polaroid, pulsanti, porte, cancelli, oggetti da raccogliere), **compenetra** (due oggetti di scena l'uno dentro l'altro), **estremita_libera** (un tubo o un cavo con un capo che non tocca niente). Come si usa: `LEGGIMI.md` qui accanto.

Nuovi: 35. Già noti (in `godot/tests/posizionamento_eccezioni.json`): 125. Eccezioni non più trovate: 23.

## Nuovi

### 60_rapide_innesto

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| da assegnare | compenetra | `60_rapide_innesto/PortaRapide/Anta/@MeshInstance3D@3060` | 9.25, -4.35, 52.96 | passa dentro 60_rapide_innesto/PortaRapide/Anta per 76 cm (nel pieno, per esempio, in (9.25, -4.31, 52.96)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaRapide/Anta/@MeshInstance3D@3061` | 9.25, -3.73, 52.96 | passa dentro 60_rapide_innesto/PortaRapide/Anta per 76 cm (nel pieno, per esempio, in (9.25, -3.69, 52.96)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaRapide/Anta/Costa` | 9.25, -4.97, 52.96 | passa dentro 60_rapide_innesto/PortaRapide/Anta per 76 cm (nel pieno, per esempio, in (9.25, -4.93, 52.96)) |
| da assegnare | compenetra | `60_rapide_innesto/PortaUscita/Anta/@MeshInstance3D@3067` | 9.25, -0.72, 45.88 | passa dentro 60_rapide_innesto/PortaUscita/Anta per 76 cm (nel pieno, per esempio, in (9.25, -0.69, 45.88)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaUscita/Anta/@MeshInstance3D@3068` | 9.25, -0.10, 45.88 | passa dentro 60_rapide_innesto/PortaUscita/Anta per 76 cm (nel pieno, per esempio, in (9.25, -0.07, 45.88)) [modello: 60_rapide_innesto.tscn] |
| da assegnare | compenetra | `60_rapide_innesto/PortaUscita/Anta/Costa` | 9.25, -1.34, 45.88 | passa dentro 60_rapide_innesto/PortaUscita/Anta per 76 cm (nel pieno, per esempio, in (9.25, -1.31, 45.88)) |

### risalita

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| enigmi | compenetra | `Risalita/NastroCimaScala/@MeshInstance3D@704` | -24.36, 1.01, 39.45 | passa dentro Risalita/@MeshInstance3D@446 per 390 cm (nel pieno, per esempio, in (-21.08, 1.01, 39.45)) [modello: risalita.tscn] |
| enigmi | compenetra | `Risalita/ZonaVasca/Uscita/Saracinesca/Barra` | -35.95, 2.33, 12.04 | il 100% dei suoi vertici è dentro Risalita/ZonaVasca/Uscita/Cassone |
| enigmi | compenetra | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga` | -35.95, 2.37, 12.04 | il 100% dei suoi vertici è dentro Risalita/ZonaVasca/Uscita/Cassone |
| enigmi | compenetra | `Risalita/ZonaVasca/Uscita/Saracinesca/Doga2` | -35.95, 2.49, 12.04 | il 100% dei suoi vertici è dentro Risalita/ZonaVasca/Uscita/Cassone |
| enigmi | staccato | `Risalita/Fiume/30_racconto_disegni/Pastello_bianco_corde/@MeshInstance3D@34518` | -4.16, -4.60, 48.21 | non tocca niente entro 5 mm (è a meno di 5 cm da qualcosa, ma non appoggia; sotto, il primo appoggio è a 20.0 cm) (stato: risalita_dopo) [modello: 30_racconto_disegni.tscn] |
| enigmi | staccato | `Risalita/Fiume/30_racconto_disegni/Pastello_bianco_letti/@MeshInstance3D@34515` | -28.12, -4.70, 51.01 | non tocca niente entro 5 mm (è a meno di 5 cm da qualcosa, ma non appoggia; sotto, il primo appoggio è a 25.0 cm) (stato: risalita_dopo) [modello: 30_racconto_disegni.tscn] |
| enigmi | staccato | `Risalita/ZonaQuinte/PortaDegliArtisti/Anta_assi` | -18.60, 0.52, 39.55 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a 20.0 cm. Con lui, staccati insieme, 1 oggetti che si reggono solo fra loro: Stella_ottone. (stato: risalita_dopo) |
| enigmi | staccato | `Risalita/ZonaQuinte/PortaDegliArtisti/Anta_porta_artisti` | -18.60, 1.04, 39.55 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a 1.0 cm. Con lui, staccati insieme, 2 oggetti che si reggono solo fra loro: Anta_assi, Stella_ottone. |
| enigmi | staccato | `Risalita/ZonaVasca/BuioVasca/Buio` | -48.00, 3.75, 21.20 | non tocca niente entro 5 mm (è a meno di 5 cm da qualcosa, ma non appoggia; sotto, il primo appoggio è a più di 5 m) |
| enigmi | staccato | `Risalita/ZonaVasca/Gola/Fianco1` | -48.65, 3.75, 21.45 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a 19.8 cm. Con lui, staccati insieme, 2 oggetti che si reggono solo fra loro: Fianco2, Architrave. (stato: risalita_dopo) |
| enigmi | staccato | `Risalita/ZonaVasca/Gola/Soglia` | -48.00, 2.50, 21.45 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a più di 5 m. Con lui, staccati insieme, 3 oggetti che si reggono solo fra loro: Fianco2, Fianco1, Architrave. |

### sala

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| ambienti-1 | staccato | `Risalita/ZonaQuinte/PortaDegliArtisti/Stella_ottone` | -18.60, 1.40, 39.51 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a 124.2 cm. (stato: forme_accese) |
| ambienti-1 | staccato | `Risalita/ZonaVasca/Gola/Fianco2` | -47.35, 3.75, 21.45 | tocca solo altri oggetti che non toccano un muro, il pavimento o un sostegno fisso: sotto, il primo appoggio fuori dal gruppo è a 19.8 cm. Con lui, staccati insieme, 1 oggetti che si reggono solo fra loro: Architrave. (stato: forme_accese) |

### show

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| show-vasca | compenetra | `VascaShow/Arredo/Montante_scaletta2` | -47.76, -0.78, -7.10 | passa dentro VascaShow/Tentacoli/Medusa_abbraccio per 4 cm (nel pieno, per esempio, in (-47.76, -1.53, -7.1)) (stato: show_isola) |
| show-vasca | compenetra | `VascaShow/Gommone3/Gommone/Tubolare` | -52.08, -0.25, -5.39 | passa dentro VascaShow/Tentacoli/Medusa_abbraccio per 27 cm (nel pieno, per esempio, in (-52.83, 0.01, -5.44)) (stato: show_isola) |
| mascotte | compenetra | `VascaShow/Lei/LeiDelloShow/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Tentacoli` | -48.31, -1.27, -7.48 | passa dentro VascaShow/Tentacoli/Medusa_abbraccio per 12 cm (nel pieno, per esempio, in (-47.73, -1.35, -7.88)) (stato: show_isola) |
| show-vasca | ingombro | `VascaShow/Arredo/Curva_scaletta3` | -51.75, 0.00, 8.25 | nello spazio di chi cammina, all'altezza delle gambe: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.60 e 0.64 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: show_isola) |
| show-vasca | ingombro | `VascaShow/Arredo/Curva_scaletta4` | -51.25, 0.00, 8.25 | nello spazio di chi cammina, all'altezza delle gambe: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.60 e 0.64 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: show_isola) |
| show-vasca | ingombro | `VascaShow/Arredo/Piede_scaletta3` | -51.75, 0.00, 8.25 | nello spazio di chi cammina, all'altezza delle gambe: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 0.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: show_isola) |
| show-vasca | ingombro | `VascaShow/Arredo/Piede_scaletta4` | -51.25, 0.00, 8.25 | nello spazio di chi cammina, all'altezza delle gambe: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 0.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: show_isola) |

### sottomarino

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| da assegnare | ingombro | `Stazione/Fascia` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 1.57 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/FasciaNera` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 1.57 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/GrataStazione/Sbarre` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/struttura_colli` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (6 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/struttura_costole` | -1.00, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/struttura_guscio_colli` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (6 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/struttura_guscio_parete` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |
| da assegnare | ingombro | `Stazione/struttura_parete` | -1.00, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) |

### tecnici

| Squadra | Problema | Nodo | Posizione | Dettaglio |
|---|---|---|---|---|
| enigmi | compenetra | `Tecnici/Ambienti/Raccordo/lampada_rc3` | 9.08, 0.39, 45.96 | passa dentro 60_rapide_innesto/PortaUscita/@MeshInstance3D@3066 per 23 cm (nel pieno, per esempio, in (9.07, 0.4, 45.96)) |

## Già noti

### interni

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| ambienti-1 | compenetra | `Interni/Ambienti/Spogliatoi/tenda_doccia_4` | -3.36, 2.14, 27.28 | passa dentro Interni/Ambienti/Spogliatoi/docce_asta per 14 cm (nel pieno, per esempio, in (-3.46, 2.13, 27.28)) | voluto: gli anelli della tenda sono infilati nell'asta delle docce: l'asta ci passa in mezzo apposta |
| ambienti-1 | compenetra | `Interni/Ambienti/Spogliatoi/tenda_doccia_5` | -2.36, 2.14, 27.28 | passa dentro Interni/Ambienti/Spogliatoi/docce_asta per 9 cm (nel pieno, per esempio, in (-2.55, 2.13, 27.28)) | voluto: gli anelli della tenda sono infilati nell'asta delle docce: l'asta ci passa in mezzo apposta |
| ambienti-1 | compenetra | `Interni/Ambienti/Stanzino/stanzino_pelle` | 2.60, 1.30, 32.50 | passa dentro Interni/Ambienti/Spogliatoi/spogliatoi_statico per 139 cm (nel pieno, per esempio, in (1.51, 0.81, 31.92)) | voluto: è la pelle dei muri dello stanzino: lamiere e fasce chiodate a 6 mm dalla faccia interna; la parete ovest si appoggia al muro degli spogliatoi (x 11,0-11,2) e sta tutta dalla parte dello stanzino |
| ambienti-1 | ingombro | `Interni/Ambienti/Cabine/cabine_corridoio` | -11.25, 0.00, 31.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: piatti_scesi) | voluto: sono le pareti, i telai delle porte e la boiserie del corridoio delle cabine (largo 1,5 m, corrimano a 8 cm dal muro est): il muro stesso, non un oggetto nel passaggio |
| ambienti-1 | ingombro | `Interni/Ambienti/Cabine/cabine_dietro` | -11.25, 0.00, 31.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: piatti_scesi) | voluto: è il pieno dei muri delle cabine, con la sua collisione |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_1` | -6.00, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: tenda di plastica raccolta davanti alla sua doccia, senza collisione, fuori dalla strada (la corsia è a y 11,2-13,5); segue il rollio ma non si scosta quando la si tocca |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_2` | -5.00, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_3` | -4.00, 0.00, 27.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_4` | -3.25, 0.00, 27.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tenda_doccia_5` | -2.25, 0.00, 27.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: come la tenda 1 |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tornello_rotore` | -0.25, 0.00, 25.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: si passa dal tornello: il rotore gira quando lo spingi, come una porta |
| ambienti-1 | ingombro | `Interni/Ambienti/Spogliatoi/tornello_telaio` | -0.75, 0.00, 25.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (12 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: si passa dal tornello: il rotore gira quando lo spingi, come una porta |

### risalita

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | compenetra | `Risalita/Fiume/paratia/Mesh_0` | -38.24, -6.12, 117.39 | dentro ci passa Risalita/Fiume/@MeshInstance3D@33669, 2 cm sotto la sua superficie (per esempio in (-38.24, -6.12, 117.39), lo spigolo da (-38.4, -5.4, 117.36) a (-38.2, -6.3, 117.4)) (stato: risalita_dopo) | voluto: il telaio della chiusa a saracinesca, di traverso alla bocca del ramo, poggia sul bordo delle due sponde e ci entra con le guide, come una paratia vera |
| enigmi | compenetra | `Risalita/Fiume/paratia4/Mesh_0` | -55.75, -5.40, 93.60 | dentro ci passa Risalita/Fiume/@MeshInstance3D@33669, 3 cm sotto la sua superficie (per esempio in (-55.75, -5.4, 93.6), lo spigolo da (-54.4, -5.4, 93.6) a (-56.0, -5.4, 93.6)) (stato: risalita_dopo) | voluto: il telaio della chiusa a saracinesca, di traverso alla bocca del ramo, poggia sul bordo delle due sponde e ci entra con le guide, come una paratia vera |
| enigmi | compenetra | `Risalita/Fiume/paratia5/Mesh_0` | -33.40, -5.40, 64.75 | dentro ci passa Risalita/Fiume/@MeshInstance3D@33669, 3 cm sotto la sua superficie (per esempio in (-33.4, -5.4, 64.75), lo spigolo da (-33.4, -5.4, 64.42) a (-33.4, -5.4, 64.85)) (stato: risalita_dopo) | voluto: il telaio della chiusa a saracinesca, di traverso alla bocca del ramo, poggia sul bordo delle due sponde e ci entra con le guide, come una paratia vera |
| enigmi | ingombro | `Risalita/ArredoCorridoioFiume/quadro_elettrico` | -5.50, -5.40, 52.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.15 e 1.83 m sopra il pavimento (2 celle da 25 cm) (pavimento a y -5.40), senza collisione (si attraversa) | voluto: a muro (regola del coordinatore del 23 ottobre): il quadro elettrico del corridoio del fiume è avvitato al muro ovest, sporge 22 cm, fra 1,15 e 1,83 m; non pende nel passaggio; passaggio libero 1,78 m all'altezza della testa (corridoio largo 2 m, di fronte solo l'oblò a filo e le lampade sopra i 2,1 m) (ambienti-1, arredo A+C del 30 ottobre) |

### sala

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_2` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: forme_accese) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_3` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: forme_accese) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_4` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: forme_accese) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_5` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: forme_accese) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_6` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) (stato: forme_accese) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_7` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) (stato: forme_accese) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_2` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_3` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.20 e 1.28 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_4` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_5` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.54 e 1.62 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_6` | 19.25, 0.00, -18.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| enigmi | ingombro | `Gioco/EnigmaAcquari/LampadePortone/Spente/Lampadine_7` | 19.25, 0.00, -11.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.88 e 1.96 m sopra il pavimento (1 celle da 25 cm) (pavimento a y 0.00), senza collisione (si attraversa) | voluto: a uno stipite (regola del coordinatore del 23 ottobre): la lampadina sta sul montante della cornice di lampadine del portone (a terra, con la sua collisione, x 19,58-19,63), sporge 14 cm dal montante (fronte a x 19,44); passaggio libero 6,8 m all'altezza della testa (il varco del portone fra i due montanti); non pende nel passaggio (enigmi) |
| ambienti-1 | ingombro | `Sala/AreaBimbi/sala_struttura_gioco` | -15.50, 0.00, -19.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (85 celle da 25 cm) (pavimento a y -0.00), con la collisione (ci si sbatte contro) | voluto: struttura per bambini: i tettucci e le sbarre stanno all'altezza della testa di un adulto, ci si urta come contro un muro e si passa accovacciati (scelta dell'utente, 22 ottobre) |

### sottomarino

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| da assegnare | ingombro | `Approdo/@MeshInstance3D@85850` | -62.00, -27.20, 23.00 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.18 e 1.22 m sopra il pavimento (15 celle da 25 cm) (pavimento a y -27.20), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il corrimano della scala dell'approdo, a fianco di chi sale, all'altezza della mano |
| da assegnare | ingombro | `Approdo/PortelloPerno/@MeshInstance3D@85869` | -57.50, -27.00, 21.00 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.03 e 1.57 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -27.00), senza collisione (si attraversa) (stato: sottomarino_t2) | voluto: il battente del portello aperto dentro la camera stagna (è la porta stessa): il giocatore entra e lo chiude col volantino, poi la fine (24 ottobre, scelta 11A) [la stessa voce approvata, riagganciata il 17 dicembre alla posizione con cui il controllo la trova ora: z 21.0 invece di 21.5] |
| da assegnare | ingombro | `Galleria_425/@MeshInstance3D@86497` | -22.75, -30.00, 117.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 1.57 m sopra il pavimento (11 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la fascia gialla e nera sopra la bocca della galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati |
| da assegnare | ingombro | `Galleria_425/@MeshInstance3D@86499` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 1.57 m sopra il pavimento (9 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la fascia gialla e nera sopra la bocca della galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati |
| da assegnare | ingombro | `Galleria_425/@MeshInstance3D@86500` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 1.57 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la fascia gialla e nera sopra la bocca della galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati |
| da assegnare | ingombro | `Galleria_425/@MeshInstance3D@86503` | -26.00, -30.00, 123.75 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.21 e 1.25 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Galleria_425/@MeshInstance3D@86505` | -30.75, -30.00, 127.25 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.21 e 1.25 m sopra il pavimento (9 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Galleria_425/Fascia` | -22.75, -30.00, 117.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 1.27 e 1.57 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la fascia gialla e nera sopra la bocca della galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati |
| da assegnare | ingombro | `Galleria_425/struttura_guscio` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.41 m sopra il pavimento (367 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il guscio di ferro dello stesso tratto del caso già voluto Galleria_425/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Galleria_425/struttura_mosaico` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.25 m sopra il pavimento (367 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `MareFuori/Riflesso_393` | -38.75, -30.79, 117.50 | nello spazio di chi cammina, all'altezza delle gambe: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 0.81 m sopra il pavimento (12 celle da 25 cm) (pavimento a y -30.81), senza collisione (si attraversa) (stato: sottomarino_t2) | voluto: è il riflesso del mare per terra: un velo di sola luce a 5-6 mm sull'acqua del canale e sulle banchine della vetrata, non un oggetto. È alto 0,81 m solo perché la stessa mesh copre i due piani, acqua e banchine. Si vede da vicino come luce sul pavimento, e ci si passa attraverso di proposito |
| da assegnare | ingombro | `Tunnel_192/struttura_guscio` | -1.25, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (6 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il guscio di ferro dello stesso tratto del caso già voluto Tunnel_192/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_192/struttura_mosaico` | -0.75, -30.00, 65.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_408/struttura_graniglia` | -22.75, -30.00, 118.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.50 m sopra il pavimento (23 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la graniglia della banchina dello stesso tratto del caso già voluto Tunnel_408/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_408/struttura_guscio` | -22.75, -30.00, 118.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.50 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il guscio di ferro dello stesso tratto del caso già voluto Tunnel_408/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_408/struttura_mosaico` | -22.75, -30.00, 117.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.50 m sopra il pavimento (11 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_408/struttura_vetro` | -22.75, -30.00, 117.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.80 e 2.00 m sopra il pavimento (11 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il vetro dello stesso tratto del caso già voluto Tunnel_408/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_432/struttura_costole` | -37.50, -30.00, 128.75 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (4 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la costola della vetrata sopra la bocca della galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): lì parte dall'architrave, a 1,27 m dal pavimento, e non attraversa la bocca; dal vetro sporge 8 cm |
| da assegnare | ingombro | `Tunnel_432/struttura_graniglia` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.50 m sopra il pavimento (22 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la graniglia della banchina dello stesso tratto del caso già voluto Tunnel_432/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_432/struttura_guscio` | -37.25, -30.00, 129.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.50 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il guscio di ferro dello stesso tratto del caso già voluto Tunnel_432/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_432/struttura_mosaico` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.50 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |
| da assegnare | ingombro | `Tunnel_432/struttura_vetro` | -37.00, -30.00, 128.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.80 e 2.00 m sopra il pavimento (10 celle da 25 cm) (pavimento a y -30.00), con la collisione (ci si sbatte contro) (stato: sottomarino_t2) | voluto: il vetro dello stesso tratto del caso già voluto Tunnel_432/struttura_mosaico (nelle vetrate il muro è diviso per materiale): la galleria di servizio bassa (1,25 m), passaggio basso voluto dall'utente (24 ottobre, scelta 4C): ci si passa accovacciati; i casi sono il soffitto basso, la fascia gialla e nera e le plafoniere sopra le bocche e dentro |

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

### torre

| Squadra | Problema | Nodo | Posizione | Dettaglio | Stato |
|---|---|---|---|---|---|
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_0` | 43.33, -19.10, -17.21 | il 97% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_0 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_1` | 47.81, -20.83, -15.06 | il 90% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_0 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_2` | 58.69, -23.21, -18.68 | il 90% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_1 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_3` | 61.52, -24.33, -26.15 | il 90% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_1 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_4` | 68.93, -26.15, -20.90 | il 90% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_2 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_6` | 62.98, -29.23, -1.46 | il 87% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_3 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | compenetra | `SalaInseguimento/Serpentone/Tenda_Serpentone_7` | 53.72, -32.83, -5.80 | il 90% dei suoi vertici è dentro SalaInseguimento/InseguimentoTubi/ins_A_tubo_3 (stato: inseguimento_dopo) | voluto: la tenda sta dentro il tubo cavo, retta da un anello di ferro incastrato nella parete |
| ambienti-2 | ingombro | `SalaInseguimento/InseguimentoStruttura/ins_A_struttura` | 67.25, -25.58, -30.00 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (8 celle da 25 cm) (pavimento a y -25.58), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: le celle sono dentro i tubi chiusi (sopra il tubo ci sono i suoi attacchi) e sulla scaletta di pioli del bacino, da dove si sale (ambienti-2, 22 ottobre) |
| ambienti-2 | ingombro | `SalaInseguimento/InseguimentoTubi/ins_A_tubo_0` | 50.75, -22.58, -14.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (8 celle da 25 cm) (pavimento a y -22.58), con la collisione (ci si sbatte contro) (stato: inseguimento_dopo) | voluto: dentro i tubi chiusi dell'inseguimento si scivola accovacciati: il tubo stesso (1,5 m) è il soffitto, e fuori ci sono i suoi attacchi; il controllo conta le celle del fondo del tubo (ambienti-2, 22 ottobre) |
| ambienti-2 | ingombro | `SalaInseguimento/InseguimentoTubi/ins_A_tubo_1` | 63.00, -25.58, -28.00 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (5 celle da 25 cm) (pavimento a y -25.58), con la collisione (ci si sbatte contro) (stato: inseguimento_dopo) | voluto: dentro i tubi chiusi dell'inseguimento si scivola accovacciati: il tubo stesso (1,5 m) è il soffitto, e fuori ci sono i suoi attacchi; il controllo conta le celle del fondo del tubo (ambienti-2, 22 ottobre) |
| ambienti-2 | ingombro | `SalaInseguimento/InseguimentoTubi/ins_A_tubo_2` | 69.50, -28.58, -7.25 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 2.00 m sopra il pavimento (3 celle da 25 cm) (pavimento a y -28.58), con la collisione (ci si sbatte contro) (stato: inseguimento_dopo) | voluto: dentro i tubi chiusi dell'inseguimento si scivola accovacciati: il tubo stesso (1,5 m) è il soffitto, e fuori ci sono i suoi attacchi; il controllo conta le celle del fondo del tubo (ambienti-2, 22 ottobre) |
| ambienti-2 | ingombro | `SalaInseguimento/InseguimentoTubi/ins_A_tubo_3` | 65.50, -29.02, -3.00 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (1 celle da 25 cm) (pavimento a y -29.02), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: dentro i tubi chiusi dell'inseguimento si scivola accovacciati: il tubo stesso (1,5 m) è il soffitto, e fuori ci sono i suoi attacchi; il controllo conta le celle del fondo del tubo (ambienti-2, 22 ottobre) |
| ambienti-2 | ingombro | `SalaInseguimento/Serpentone/Tenda_Serpentone_0` | 43.50, -19.96, -17.25 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (5 celle da 25 cm) (pavimenti fra y -19.96 e -19.82), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: è la tenda a strisce di gomma del sipario: si apre quando ci scivoli attraverso, non ha collisione e copre il passaggio al tubo lungo |
| ambienti-2 | ingombro | `SalaInseguimento/Serpentone/Tenda_Serpentone_1` | 47.75, -21.58, -14.75 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (4 celle da 25 cm) (pavimenti fra y -21.69 e -21.58), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: è la tenda a strisce di gomma del sipario: si apre quando ci scivoli attraverso, non ha collisione e copre il passaggio al tubo lungo |
| ambienti-2 | ingombro | `SalaInseguimento/Serpentone/Tenda_Serpentone_2` | 58.75, -24.01, -18.75 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (5 celle da 25 cm) (pavimenti fra y -24.01 e -23.92), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: è la tenda a strisce di gomma del sipario: si apre quando ci scivoli attraverso, non ha collisione e copre il passaggio al tubo lungo |
| ambienti-2 | ingombro | `SalaInseguimento/Serpentone/Tenda_Serpentone_3` | 61.75, -25.10, -26.25 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (5 celle da 25 cm) (pavimenti fra y -25.12 e -25.06), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: è la tenda a strisce di gomma del sipario: si apre quando ci scivoli attraverso, non ha collisione e copre il passaggio al tubo lungo |
| ambienti-2 | ingombro | `SalaInseguimento/Serpentone/Tenda_Serpentone_4` | 69.00, -26.96, -20.75 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (5 celle da 25 cm) (pavimenti fra y -26.96 e -26.89), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: è la tenda a strisce di gomma del sipario: si apre quando ci scivoli attraverso, non ha collisione e copre il passaggio al tubo lungo |
| ambienti-2 | ingombro | `SalaInseguimento/Serpentone/Tenda_Serpentone_6` | 63.25, -29.93, -1.25 | nello spazio di chi cammina, all'altezza del busto: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.35 e 1.05 m sopra il pavimento (5 celle da 25 cm) (pavimenti fra y -30.03 e -29.93), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: è la tenda a strisce di gomma del sipario: si apre quando ci scivoli attraverso, non ha collisione e copre il passaggio al tubo lungo |
| ambienti-2 | ingombro | `TorreScivoli/torre_tubo_inseguimento` | 38.00, -19.98, -16.50 | nello spazio di chi cammina, all'altezza della testa: a meno di 10 cm dall'asse del giocatore (20 cm sopra 1,2 m), fra 0.40 e 2.00 m sopra il pavimento (6 celle da 25 cm) (pavimento a y -19.98), senza collisione (si attraversa) (stato: inseguimento_dopo) | voluto: dentro i tubi chiusi dell'inseguimento si scivola accovacciati: il tubo stesso (1,5 m) è il soffitto, e fuori ci sono i suoi attacchi; il controllo conta le celle del fondo del tubo (ambienti-2, 22 ottobre) |

## Copertura

Per ogni giro, quanti oggetti di scena si sono controllati in ogni parte. Una parte con 0 è una zona che il controllo non ha guardato.

| Giro | Parte | Oggetti controllati |
|---|---|---|
| sala_principale · inizio | `30_racconto_flotta` | 114 |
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
| sala_principale · inizio | `Tecnici/Ambienti` | 506 |
| sala_principale · inizio | `Tecnici/Buio` | 27 |
| sala_principale · inizio | `Tecnici/CuorePompe` | 108 |
| sala_principale · inizio | `Tecnici/LampeggianteParatia1` | 2 |
| sala_principale · inizio | `Tecnici/Logica` | 38 |
| sala_principale · inizio | `Tecnici/StoriaD2` | 7 |
| sala_principale · inizio | `Vasca/Medusa` | 8 |
| livello_show · show_isola | `VascaShow` | 4 |
| livello_show · show_isola | `VascaShow/Anta0` | 1 |
| livello_show · show_isola | `VascaShow/Anta1` | 1 |
| livello_show · show_isola | `VascaShow/Argano` | 12 |
| livello_show · show_isola | `VascaShow/Arredo` | 191 |
| livello_show · show_isola | `VascaShow/Campane` | 36 |
| livello_show · show_isola | `VascaShow/CassaB` | 16 |
| livello_show · show_isola | `VascaShow/CassaC` | 16 |
| livello_show · show_isola | `VascaShow/Gommone1` | 1 |
| livello_show · show_isola | `VascaShow/Gommone2` | 1 |
| livello_show · show_isola | `VascaShow/Gommone3` | 15 |
| livello_show · show_isola | `VascaShow/Gommone4` | 15 |
| livello_show · show_isola | `VascaShow/GrataB` | 19 |
| livello_show · show_isola | `VascaShow/Lei` | 8 |
| livello_show · show_isola | `VascaShow/Pubblico` | 77 |
| livello_show · show_isola | `VascaShow/Tentacoli` | 1 |
| livello_show · show_isola | `VascaShow/jilly_luci` | 64 |
| rapide · inizio | `Fenicotteri` | 4 |
| rapide · inizio | `Fenicotteri/fenicottero2` | 1 |
| rapide · inizio | `Giro` | 4 |
| rapide · inizio | `Giro/GommoneGiallo` | 15 |
| rapide · inizio | `Giro/Nastro` | 39 |
| rapide · inizio | `Giro/lampada_emergenza` | 2 |
| rapide · inizio | `Guscio` | 119 |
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
| sala_principale · galleggianti_0 | `Sala/Oggetti` | 3 |
| sala_principale · galleggianti_3 | `Sala/Oggetti` | 3 |
| sala_principale · risalita_dopo | `Risalita` | 432 |
| sala_principale · risalita_dopo | `Risalita/ArredoCorridoioFiume` | 9 |
| sala_principale · risalita_dopo | `Risalita/BambinoCorridoioFiume` | 3 |
| sala_principale · risalita_dopo | `Risalita/CartelloPozzeColorate` | 8 |
| sala_principale · risalita_dopo | `Risalita/Corrimano` | 7 |
| sala_principale · risalita_dopo | `Risalita/Fiume` | 3982 |
| sala_principale · risalita_dopo | `Risalita/Infermeria` | 282 |
| sala_principale · risalita_dopo | `Risalita/NastroCimaScala` | 26 |
| sala_principale · risalita_dopo | `Risalita/ObloFiume` | 3 |
| sala_principale · risalita_dopo | `Risalita/ObloPersonale` | 3 |
| sala_principale · risalita_dopo | `Risalita/ObloServizio` | 3 |
| sala_principale · risalita_dopo | `Risalita/Polaroid13` | 1 |
| sala_principale · risalita_dopo | `Risalita/Polaroid15` | 1 |
| sala_principale · risalita_dopo | `Risalita/StanzaPozze` | 97 |
| sala_principale · risalita_dopo | `Risalita/StoriaDF` | 7 |
| sala_principale · risalita_dopo | `Risalita/ZonaQuinte` | 4 |
| sala_principale · risalita_dopo | `Risalita/ZonaVasca` | 91 |
| sala_principale · risalita_dopo | `Risalita/lampada_emergenza` | 2 |
| sala_torre · inseguimento_dopo | `SalaInseguimento` | 1 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/InseguimentoMobili` | 10 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/InseguimentoProp` | 4 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/InseguimentoTubi` | 7 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/Luci` | 71 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/SagomeClub` | 44 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/Serpentone` | 14 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/Stendardi` | 66 |
| sala_torre · inseguimento_dopo | `SalaInseguimento/StoriaD4` | 7 |
| sala_principale · piatti_scesi | `Piscina/EnigmaGiocattoli` | 9 |
| sala_principale · piatti_scesi | `Sala/Interattivi` | 1 |
| sala_principale · forme_accese | `Gioco/EnigmaAcquari` | 198 |
| sala_principale · forme_accese | `Piscina/EnigmaGiocattoli` | 9 |
| sala_principale · forme_accese | `Risalita` | 432 |
| sala_principale · forme_accese | `Risalita/ArredoCorridoioFiume` | 9 |
| sala_principale · forme_accese | `Risalita/BambinoCorridoioFiume` | 3 |
| sala_principale · forme_accese | `Risalita/CartelloPozzeColorate` | 8 |
| sala_principale · forme_accese | `Risalita/Corrimano` | 7 |
| sala_principale · forme_accese | `Risalita/Fiume` | 3982 |
| sala_principale · forme_accese | `Risalita/Infermeria` | 224 |
| sala_principale · forme_accese | `Risalita/NastroCimaScala` | 26 |
| sala_principale · forme_accese | `Risalita/ObloFiume` | 3 |
| sala_principale · forme_accese | `Risalita/ObloPersonale` | 3 |
| sala_principale · forme_accese | `Risalita/ObloServizio` | 3 |
| sala_principale · forme_accese | `Risalita/Polaroid13` | 1 |
| sala_principale · forme_accese | `Risalita/Polaroid15` | 1 |
| sala_principale · forme_accese | `Risalita/StanzaPozze` | 97 |
| sala_principale · forme_accese | `Risalita/StoriaDF` | 7 |
| sala_principale · forme_accese | `Risalita/ZonaQuinte` | 4 |
| sala_principale · forme_accese | `Risalita/ZonaVasca` | 91 |
| sala_principale · forme_accese | `Risalita/lampada_emergenza` | 2 |
| sala_principale · forme_accese | `Tecnici/Ambienti` | 506 |
| sala_principale · forme_accese | `Tecnici/Buio` | 27 |
| sala_principale · forme_accese | `Tecnici/CuorePompe` | 108 |
| sala_principale · forme_accese | `Tecnici/LampeggianteParatia1` | 2 |
| sala_principale · forme_accese | `Tecnici/Logica` | 38 |
| sala_principale · forme_accese | `Tecnici/StoriaD2` | 7 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_130` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_135` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_255` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_259` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_264` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_334` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_339` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_344` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_464` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_470` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_475` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_480` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_66` | 20 |
| sala_sottomarino · sottomarino_t2 | `Gommoni/Gommone_70` | 20 |
| sala_sottomarino · finale_fermi | `Approdo` | 17 |
| sala_sottomarino · finale_fermi | `Approdo/LampadaStanza` | 2 |
| sala_sottomarino · finale_fermi | `Approdo/PortelloPerno` | 12 |
| sala_sottomarino · finale_fermi | `Approdo/Telaio` | 5 |
| sala_sottomarino · finale_fermi | `Approdo/lampada_gabbia` | 2 |

### Parti nascoste all'inizio

Le parti nascoste nel giro iniziale (compaiono più avanti, o sono le versioni spente o accese di una luce, o effetti). "Controllata nello stato" vuol dire che un giro con stato le ha viste visibili; "mai controllata" va guardato.

| Scena | Parte nascosta | Mesh | Controllata |
|---|---|---|---|
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2570` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2571` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2572` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2573` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2574` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Atmosfera/GocceNellaPozza/@MeshInstance3D@2575` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioBlu/Acqua/Surface` | 1 | sì, in uno stato |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioBlu/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioBlu/Vetro/Volume` | 1 | sì, in uno stato |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioGiallo/Acqua/Surface` | 1 | sì, in uno stato |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioGiallo/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioGiallo/Vetro/Volume` | 1 | sì, in uno stato |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioMisto/Acqua/Surface` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioMisto/Graybox/Superficie` | 1 | no: segnaposto graybox, al suo posto si vede il modello vero |
| sala_principale | `Gioco/EnigmaAcquari/AcquarioMisto/Vetro/Volume` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Gioco/EnigmaAcquari/BambinoAcquari/BambinoCubo` | 4 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola` | 6 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola/@MeshInstance3D@67017` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola/@MeshInstance3D@67018` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola/@MeshInstance3D@67019` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola/@MeshInstance3D@67020` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Gioco/EnigmaAcquari/Valvola/GocceValvola/@MeshInstance3D@67021` | 1 | no: effetto o acqua, esclusi |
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
| sala_principale | `LuciSala/@Node3D@2726/@MeshInstance3D@2727` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2726/@MeshInstance3D@2728` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2726/@MeshInstance3D@2729` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2726/@MeshInstance3D@2730` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2732/@MeshInstance3D@2733` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2732/@MeshInstance3D@2734` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2732/@MeshInstance3D@2735` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2732/@MeshInstance3D@2736` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2738/@MeshInstance3D@2739` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2738/@MeshInstance3D@2740` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2738/@MeshInstance3D@2741` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2738/@MeshInstance3D@2742` | 1 | **mai controllata** |
| sala_principale | `LuciSala/@Node3D@2744/@MeshInstance3D@2746` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2744/@MeshInstance3D@2747` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/@Node3D@2744/@MeshInstance3D@2748` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `LuciSala/SalaNave/OndaSala/@MeshInstance3D@2757` | 1 | **mai controllata** |
| sala_principale | `Mascotte/StatuaSqualo/PolliceGiu` | 1 | **mai controllata** |
| sala_principale | `Mascotte/StatuaSqualo/PolvereVetroresina` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Piscina/AcquaPozza/Surface` | 1 | sì, in uno stato |
| sala_principale | `Piscina/LucePortellone/Anello` | 1 | sì, in uno stato |
| sala_principale | `Piscina/Pozza/Graybox/Superficie` | 1 | sì, in uno stato |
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
| sala_principale | `Player/WaterPack/GettoPotente/@MeshInstance3D@3052` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Player/WaterPack/GettoPotente/@MeshInstance3D@3053` | 1 | no: effetto o acqua, esclusi |
| sala_principale | `Regia/CordinoVuoto` | 1 | **mai controllata** |
| sala_principale | `Risalita/BambinoCorridoioFiume/BambinoCubo/Calmo/Scheletro/Skeleton3D/RightHand/pastello` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/BambinoCorridoioFiume/BambinoCubo/Rivelato/Scheletro/Skeleton3D/RightHand/pastello` | 1 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/Fiume` | 784 | sì, in uno stato |
| sala_principale | `Risalita/Fiume/Bagnetto` | 32 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/Colazione` | 39 | **mai controllata** |
| sala_principale | `Risalita/Fiume/Festa` | 47 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/FiumeLento/Ciambella/Asciugamano` | 1 | **mai controllata** |
| sala_principale | `Risalita/Fiume/FiumeLento/Ciambella/Gambe` | 2 | **mai controllata** |
| sala_principale | `Risalita/Fiume/FiumeLento/Squalo/Scia` | 1 | **mai controllata** |
| sala_principale | `Risalita/Fiume/FiumeLento/Squalo/SqualoFiume` | 2 | **mai controllata** |
| sala_principale | `Risalita/Fiume/liane3` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete108` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete109` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete11` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete129` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete13` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete130` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete187` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete189` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete199` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete209` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete210` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete23` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete247` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete248` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete257` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete265` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete266` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete278` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete279` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete33` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete34` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete71` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete72` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete73` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete90` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete91` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/roccia_parete93` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/scaletta_banchina2` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Fiume/transenna14` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/FondoVanoCapannone` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria` | 315 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto11/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto12/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto13/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto14/Frontale/Radiografia` | 1 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto14/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto15/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto21/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto22/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto23/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto24/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Cassetto25/Frontale/Tirato` | 5 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Catenella` | 15 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Keycard` | 2 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Negatoscopio/Lastra` | 2 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/Negatoscopio/Lastra_pugno` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria/PolaroidPecora` | 1 | sì, in uno stato |
| sala_principale | `Risalita/Infermeria/SalaAttesa/Posto1/Coniglio/CerottoPiu` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria/SalaAttesa/Posto2/Papera/CerottoPiu` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria/SalaAttesa/Posto3/Polpo/CerottoPiu` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria/SalaAttesa/Posto4/Elefante/CerottoPiu` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/Infermeria/SalaAttesa/Posto6/Foca/CerottoPiu` | 1 | no: variante nello stesso posto di una parte controllata |
| sala_principale | `Risalita/ObloFiume/Lei/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/ObloPersonale/Lei/Lei` | 12 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/ObloPersonale/PalmoControPalmo/Impronte` | 1 | **mai controllata** |
| sala_principale | `Risalita/ObloServizio/Lei/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/StanzaPozze` | 167 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Lei/AcquaDiLei/LeiNellAcqua` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Lei/AcquaDiLei/SottoLePozze` | 6 | no: creatura, si muove (la guarda il collaudo) |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_0_0/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_0_1/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_0_4/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_1_1/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_1_2/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_1_3/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_2_0/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_2_3/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_2_4/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_3_0/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_3_1/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_3_2/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_4_2/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_4_3/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/EnigmaPozze/Pozza_4_4/Graybox/Superficie` | 1 | sì, in uno stato |
| sala_principale | `Risalita/StanzaPozze/LampeggianteErrore/Acceso` | 1 | no: variante nello stesso posto di una parte controllata |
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
| livello_show | `VascaShow/AcquaDiLeiShow/LeiNellAcqua` | 11 | no: effetto o acqua, esclusi |
| livello_show | `VascaShow/CassaA` | 16 | no: variante nello stesso posto di una parte controllata |
| livello_show | `VascaShow/Gommone1/Corda` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Fondo` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Maniglia` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Maniglia2` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Maniglia3` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Maniglia4` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Maniglia5` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Maniglia6` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Sedile` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Sedile2` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Sedile3` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Sedile4` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Sedile5` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Sedile6` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Gommone/Tubolare` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone1/Matassa` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Corda` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Fondo` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Maniglia` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Maniglia2` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Maniglia3` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Maniglia4` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Maniglia5` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Maniglia6` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Sedile` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Sedile2` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Sedile3` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Sedile4` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Sedile5` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Sedile6` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Gommone/Tubolare` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone2/Matassa` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone3/Corda` | 1 | no: variante nello stesso posto di una parte controllata |
| livello_show | `VascaShow/Gommone3/Gommone/PelleSgonfia` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone4/Corda` | 1 | **mai controllata** |
| livello_show | `VascaShow/Gommone4/Gommone/PelleSgonfia` | 1 | **mai controllata** |
| livello_show | `VascaShow/Lei/LeiDelloShow/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Denti` | 1 | no: creatura, si muove (la guarda il collaudo) |
| livello_show | `VascaShow/Lei/LeiDelloShow/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Gola` | 1 | no: creatura, si muove (la guarda il collaudo) |
| livello_show | `VascaShow/Lei/LeiDelloShow/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Strappo` | 1 | no: creatura, si muove (la guarda il collaudo) |
| livello_show | `VascaShow/jilly_luci/Schizzi_sipario` | 1 | no: effetto o acqua, esclusi |
| rapide | `Agnellino/BambinoAgnello` | 3 | no: creatura, si muove (la guarda il collaudo) |
| rapide | `Giro/@MeshInstance3D@11826` | 1 | no: variante nello stesso posto di una parte controllata |
| rapide | `Giro/@MeshInstance3D@11827` | 1 | **mai controllata** |
| rapide | `Giro/Acqua_gorgo` | 1 | no: effetto o acqua, esclusi |
| rapide | `Giro/Acqua_onda` | 1 | no: effetto o acqua, esclusi |
| rapide | `LeiRapide/@Node3D@11752` | 11 | **mai controllata** |
| rapide | `Lei_laguna_a/LeiNellAcqua` | 11 | **mai controllata** |
| rapide | `Lei_laguna_a/LuceSottacqua/AloneDiLei` | 1 | **mai controllata** |
| sala_torre | `SalaInseguimento/Lei` | 11 | no: creatura, si muove (la guarda il collaudo) |
| sala_torre | `SalaInseguimento/Serpentone/CorpoOmbra` | 3 | **mai controllata** |
| sala_torre | `SalaInseguimento/Serpentone/G1` | 45 | **mai controllata** |
| sala_torre | `SalaInseguimento/Serpentone/G2` | 52 | **mai controllata** |
| sala_torre | `SalaInseguimento/Serpentone/G3` | 30 | **mai controllata** |
| sala_torre | `SalaInseguimento/Serpentone/G4` | 30 | **mai controllata** |
| sala_torre | `SalaInseguimento/Serpentone/LeiNelTubo` | 11 | **mai controllata** |

### MultiMesh non controllati

Senza le trasformazioni nel meta "trasformazioni" del nodo o della risorsa MultiMesh (vedi `_espandi_multimesh`):

- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2752`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2753`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2754`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@2755`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@2688`
- `livello_show · Player/WaterPack/SciaViva/@MultiMeshInstance3D@10514`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@15176`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@15177`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@15178`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@15179`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@15111`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@25310`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@25311`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@25312`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@25313`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@25245`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@35444`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@35445`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@35446`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@35447`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@35379`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@57041`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@57042`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@57043`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@57044`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@56976`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@67173`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@67174`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@67175`
- `sala_principale · LuciSala/SalaNave/@MultiMeshInstance3D@67176`
- `sala_principale · Player/WaterPack/SciaViva/@MultiMeshInstance3D@67108`
- `sala_sottomarino · MareFuori/Alghe`
- `sala_sottomarino · MareFuori/Neve`
- `sala_sottomarino · Approdo/Telaio/Rivetti`
- `sala_sottomarino · Approdo/Telaio/@MultiMeshInstance3D@85864`
- `sala_sottomarino · Approdo/PortelloPerno/Rivetti`
- `sala_sottomarino · MareFuori/Alghe`
- `sala_sottomarino · MareFuori/Neve`
- `sala_sottomarino · Approdo/Telaio/Rivetti`
- `sala_sottomarino · Approdo/Telaio/@MultiMeshInstance3D@89828`
- `sala_sottomarino · Approdo/PortelloPerno/Rivetti`

## Eccezioni non più trovate (si possono togliere dal file)

- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_4`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_6`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_2`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_7`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_5`
- acquari · ingombro · `Gioco/EnigmaAcquari/LampadePortone/Accese/Lampada1/Modello_3`
- sottomarino · compenetra · `Ostacolo_vetrina_484/corallo/Mesh_0`
- sottomarino · ingombro · `Galleria_205/struttura_mosaico`
- sottomarino · ingombro · `Tunnel_216/struttura_mosaico`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@813`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@811`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@827`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@826`
- sottomarino · ingombro · `Galleria_205/@MeshInstance3D@824`
- sottomarino · ingombro · `Galleria_205/Fascia`
- sottomarino · ingombro · `Galleria_205/struttura_guscio`
- sottomarino · ingombro · `Tunnel_216/struttura_guscio`
- sala · ingombro · `Gioco/LeiSbuca/MedusaFossa/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Tentacoli`
- torre · compenetra · `ObloLei/Vetro`
- torre · compenetra · `ObloLei/Lei/Lei/Modello/Medusa_Scheletro/Skeleton3D/Medusa_Cornea`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_1`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_2`
- interni · compenetra · `Interni/Ambienti/Spogliatoi/tenda_doccia_3`
