# Consegna: le mani, il corpo del giocatore

L'API per le altre squadre è in `mani_api.md`. Qui: cosa c'è, dove, come si spegne, cosa manca.

## Cosa c'è
| Pezzo | File | Indietro |
|---|---|---|
| Due braccia vere, IK esatta, dita a molla | `mani_corpo.gd`, `mani_braccio.gd`, `mani_guida.gd`, `mani_pose.gd` | `Corpo.attivo = false` |
| La lancia pesa: mira, riposo, corsa, una mano, appesa | `mani_corpo.gd` (`POSTI`), `lance_rig.gd` | `lancia_a_riposo = false` |
| Il segno: dorme, si sveglia con lei | `shaders/corpo/pelle_viva.gdshader` | `segno = false` |
| Il risveglio visto dalle mani, il nastro che ti lascia | `mani_risveglio.gd`, `mani_nastro.gd` | `ManiRisveglio.attive = false` |
| Palmo contro palmo (oblò del corridoio del personale) | `mani_palmo.gd`, `mani_dita_lei.gd`, `vetro_impronta.gdshader` | `PalmoOblo.attivo = false` |
| Gesti: raccogliere, staccare, cassetto, rotelle, tessera, maniglione, lastra, zaino, tocco | `mani_gesti.gd` | `GestiMani.attivi = false` |
| La Polaroid si guarda in mano, col mondo vivo | `mani_foto.gd` | `FotoInMano.attiva = false` |
| Mani sui pioli; mani su un volantino (`scala.su_volantino`) | `mani_scala.gd` | `ManiScala.attive = false` |
| La sinistra sul muro, le impronte, bagnato, la mano sulla faccia | `mani_strada.gd` | `ManiStrada.appoggio`, `.impronte` |
| La mano sulla tanica viva (carne e ossa in controluce) | `mani_corpo.gd` (`_copri_tanica`) | segue `LanternaViva.coperta` |
| Quando ti prende | `mani_prese.gd` | `PreseMani.attive = false` |
| Partenza, arresto, passo di lato, chinarsi | `mani_camera.gd`, uno strato in `RegiaCamera.corpo` | «Movimento della testa» a 0 |
| Il corpo-ombra | `mani_corpo_ombra.gd`, `corpo_giocatore.glb` | `ombra_corpo = false` |

## Scelte cambiate rispetto al documento
- La mano nuda viene dal corpo intero CC0 (tre livelli di scultura), non dalla mano singola. Il guanto è la stessa mano, lisciata e gonfiata.
- La lancia è disegnata in scala 0,68 dall'occhio: a schermo è dov'era, ma sta in una mano. Solo resa.
- Niente `fov_override`: con un campo largo le braccia si allargano come la lancia di prima.
- Il muro: sopra 0,7 m/s la mano striscia invece di piantarsi (a passo accovacciato si sarebbe staccata quattro volte al secondo).
- La camera non la scrivo io: do uno strato a `RegiaCamera`.

## Suoni che servono (squadra audio)
Il codice li chiama già e tace se non ci sono: `palmo_muro`, `palmo_vetro`, `toc_vetro` (un dito su vetro spesso, dall'altra parte), `mano_piolo`,
`grilletto_vuoto`, `zaino_spallaccio`, `zaino_fibbia`.

## Costo
- Disegni: 4 mesh (due mani da 27.000 triangoli, due maniche da 11.000) e il corpo-ombra (6.000, solo nelle luci con ombra). Tre materiali.
- Texture: circa 35 MB in VRAM (contati dalle misure e dal formato, non sulla scheda). Due lumi senza ombra, spenti col segno che dorme.
- Tempo sulla scheda del giocatore: **non misurato** (qui c'è solo il renderer software); la stima del documento era 0,25 ms.

## File degli altri toccati
`regia_camera.gd` (lo strato `corpo`), `interactor.gd` (la mano prima di `interact()`), `interactable.gd` (campo `gesto`), `polaroid_photo.gd`,
`risalita_gioco.gd` (una riga all'oblò del personale), `riscaldamento_shader.gd` (i materiali delle mani), `tools/ci/elenco/mani.toml`.

## Test
Nuovi: `test_mani`, `test_gesti`, `test_camera_ferma`, `test_mani_palmo`. `test_album_polaroid` e `test_joypad` hanno voci rosse che ci sono già
uguali su `lavoro/stupore` senza le mani (provato in un albero a parte).

## Cosa manca
- La rastrelliera con la C1 al posto della pistola giocattolo, e il tubo morbido: quello di adesso è rigido.
- `riposo`: la lancia copre un po' più schermo di prima; se dà fastidio si abbassa in `Corpo.POSTI`.
- Il fiato (sezione 8): servono 28 registrazioni dell'audio; il ritmo c'è già (`Corpo.fiato()`).
- Le otto tracce sulle mani, i giri in più del segno, la mano sul negatoscopio, le mani di lei ai lati del viso.
- L'ultimo fotogramma del capitolo (le mani che ti tengono sono due): aspetto la scena del finale.
- Bordi, acqua alta, risalite (11): con le zone nuove.

## 0.8.0

| Cosa vede il giocatore | Dove | Per tornare indietro |
|---|---|---|
| Due mani sul volantino: portello del finale (un passo avanti, tre tirate, un passo indietro), porta stagna degli interni, camere stagne | `mani_scala.gd`, `sala_sottomarino.gd`, `porta_stagna_interni.gd`, `camera_stagna.gd` | `SalaSottomarino.mani_sul_volantino = false`; `gesto = &"nessuno"` |
| Tira la carta, prova la maniglia, suona il fischietto (va alla bocca e torna al suo posto), passa la mano sullo specchio (la striscia si apre con la mano), tira il fiocco, prendi la paperella (sul palmo, una strizzata) | `mani_gesti.gd`, `gesto` e `mano_su` negli interni | `gesto = &"tocca"` |
| La keycard in mano mentre si striscia | `mani_gesti.gd` | |
| Tu nel vetro nero del finale: giacca e cappuccio, sotto niente | `partitura_finale.gd`, `CorpoOmbra` | togliere il nodo `TuNelVetro` |
| Nei tubi l'ombra è il corpo vero, sdraiato con la lancia | `serpentone.gd` (`CorpoOmbra`, posa `sdraiato`) | |
| Impronte bagnate: più piene, lucide, con le colature; asciugano in 80 secondi | `mani_strada.gd`, `tools/blender/mani_impronta_bagnata.py` | `ManiStrada.impronte = false` |
| Paura: tremito per 26 secondi dopo una presa, dita che si riassestano e stringono quando lei canta, presa che cede quando va via la luce | `mani_paura.gd` | `PauraMani.attiva = false`; spenta con «meno movimento» |
| La mano all'orecchio: dopo 7 secondi fermi (o quasi) col canto vicino, una volta sola nella partita (si salva) | `mani_paura.gd`, `stato_storia.gd` | `PauraMani.attiva = false` |
| Il segno è una frustata irregolare con la pelle gonfia; pieghe più scure; lancia a riposo più bassa e più a destra | `pelle_viva.gdshader`, `Corpo.POSTI` | |

Corretto: l'oggetto appena preso stava per un fotogramma davanti agli occhi; chinandosi si vedeva la bocca della manica.

Non provato: costo sulla scheda vera, gli interni e le camere stagne interi con lo schermo (solo gli oggetti veri in una stanza
di prova, e il portello nella stanza vera del finale), l'ombra nuova nei tubi.
Mancano: le valvole della torre (non trovate), il telo del teatro d'ombre (il corpo è pronto: `con_lancia`, `tende`, `solleva`, `mano_sinistra()`; lo aggancia show-quinte sul suo ramo).

Visto nella sala pompe con la regia vera del buio (`tests/squadre/mani/scatti_buio.gd`, sala alleggerita): la lancia cede quando va via la luce, la stretta dura finché risale il rosa.
La leva della sala pompe resta al getto (deciso col coordinatore).

| Terza tappa | Dove | Per tornare indietro |
|---|---|---|
| Il corpo tradisce: la sinistra trema dopo la presa (2,4 s in vista, 20 in tutto), il segno si accende prima che lei si veda, la lancia scossa a vuoto, le dita scrollate fuori dall'acqua. Sparando si saltano | `mani_tradisce.gd` | `CorpoTradisce.attivi = false` |
| La morte col viso: la tua sinistra contro il suo occhio, la destra di lei ti chiude il polso e la porta giù | `mani_prese.gd`, `mani_presa_di_lei.gd` | `PreseMani.viso = false` |
| Il portello del finale: vernice vecchia e ruggine | `sala_sottomarino.gd` (`_pelle_portello`) | `Superfici.NUOVE = false` |

Campo visivo: provate la lancia, il polso, i gesti e il muro a 62, 90 e 100 gradi verticali (100 è il massimo delle opzioni).
La torre non ha valvole da girare (confermato dalla squadra torre).
Deposito dei premi: l'argano del montacarichi si gira a due mani; quando l'agnellino ti strappa la tessera la sinistra sale con le
dita chiuse su niente e poi si apre (`tradisce.mano_vuota()`); la tessera ritrovata si prende e poi si striscia in mano. Un telo da
scoprire nel deposito non c'è: il gesto `telo` resta pronto.
