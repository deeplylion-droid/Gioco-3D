# Il vetro degli acquari (revisione 0.6.1, 22 dicembre)

Nel giro del collaudo della 0.6.1 il vetro dell'acquario blu era un blu piatto e uniforme, senza calcare, colature, riflessi e senza la banda alla quota dell'acqua. Il giallo accanto il vetro ce l'aveva.

**La causa.** `AcquarioVetro` costruisce due trasparenti con lo stesso centro: il `Volume` dell'acqua, coprente (ALPHA 1, legge lo schermo), e i `Vetri` sporchi. Fra trasparenti alla pari Godot sceglie l'ordine a caso, e può cambiare con la vista e da un acquario all'altro. Quando il volume viene disegnato dopo copre tutto il vetro e resta solo la luce propria dell'acqua, che è uniforme. Era così anche nella 0.6.0: questi file non sono cambiati.

**La correzione.** I `Vetri` hanno `sorting_offset = VETRO_SOPRA_IL_VOLUME` (0,1 m) e vanno sempre sopra il volume, in tutti e tre gli acquari. `test_acquari` lo controlla: se l'ordine si inverte, o se i due tornano alla pari, il controllo cade (provato con 0,0: 85 ok, 1 fallito).

**Gli scatti** (`godot/tests/collaudo/scatti_vetro_acquari.gd`). Sono presi dagli occhi del giocatore, con le parti della sala e gli acquari pieni (il miscuglio verde):

- PRIMA vuol dire alla pari, cioè l'ordine scelto da Godot; DOPO vuol dire con la correzione.
- `foglio_vetri_accese.jpg` e `foglio_vetri_buio.jpg`: i tre acquari da vicino e da lontano, con le forme sui colori accese e spente.
- `foglio_vetri_difetto_lei.jpg`:
  - il difetto forzato (il volume sopra il vetro) accanto al DOPO;
  - lei dell'inseguimento (la campana è trasparente) con la sua luce rosa, davanti al vetro del blu e di fianco, al buio con le forme accese. Questi scatti hanno solo l'enigma: con lei la sala in parti non sta nei 15 GB, e lo sfondo è il cielo dell'ambiente.
- `blu_vicino_prima_dopo_ritaglio.jpg`: il blu da vicino, ritagliato.

**I numeri.** Sono la deviazione R, G, B in un riquadro di 0,5 m al centro del vetro:

| Scatto | Deviazione R, G, B |
|---|---|
| Blu da vicino, PRIMA | 0,8 / 0,2 / 0,0 (blu piatto, uguale al difetto forzato: 0,9 / 0,2 / 0,0) |
| Blu da vicino, DOPO | 1,0 / 1,2 / 2,2 |

Il blu da vicino ha questi numeri in tutte e quattro le combinazioni di luci e forme.

Negli altri scatti l'ordine scelto da Godot era già quello giusto, e PRIMA e DOPO sono uguali: blu da lontano, giallo e miscuglio, lei davanti e di fianco. Lei, la sua luce e le forme restano sopra il vetro:

- la luce rosa è una OmniLight e le forme sono Decal sulla base e sul foglio, quindi non entrano nell'ordine dei trasparenti;
- lei sta davanti al vetro di almeno un metro, mentre lo spostamento è di 0,1 m.

Nel giallo da lontano a luci accese con le forme spente, fra PRIMA e DOPO la sala ha cambiato luce. È tutta l'inquadratura a cambiare, non il vetro.
