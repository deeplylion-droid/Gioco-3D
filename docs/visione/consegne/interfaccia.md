# Interfaccia: cosa c'è e come si usa

## A. Le tre mani (per tutte le squadre)
- `TreMani` (`scripts/ui/stile/tre_mani.gd`): colori, misure e tema. Il tema vale già per ogni schermata del gioco (`project.godot`, `[gui]`):
  un `Label` o un `Button` nuovo esce giusto da solo. Mai testo sotto 18 px. L'accento è ottone, e rosso dopo il blackout: da sé.
- `StileMenu` resta per le voci grandi (titolo e pausa) e adesso parte da lì.
- `DisegnoPastello.nuovo("corri", 120)`, `.traccia()`, `.cancella()`: un disegno dei bambini che si traccia, bolle e se ne va. Disegni pronti:
  tutte le icone di prima, più guarda, cammina, corri, abbassati, salta, sdraiati, siediti, aspira, spruzza, lampada, gira_foto, orecchio,
  salvato, freccia_suono, goccia, corona, cerotto. Per farne altri: una funzione in `assets_src/schermo/disegna_aiuti.py`.
- Suoni nuovi: `ui_fuoco` (relè e smalto, 5; suona da solo quando la scelta si sposta), `cera` (6).
- Se cambia `TreMani`: `godot --headless --path godot --script res://tools/genera_tema.gd`.
- Indietro: togliere `[gui] theme/custom`; il tema vecchio delle opzioni è in `addons/grafica/scartati/tema_opzioni_061.gd`.

## B. La pausa e il pelo
- `Pausa` (`scripts/ui/menu/pausa.gd`, il nodo `PauseOverlay` di Game). `Game.riprendi()` fa calare l'acqua e poi riparte;
  `Game.set_paused(false)` resta immediato. L'occhio è il modello vero (`scenes/ui/pausa/registra_occhio.gd`).
  Interruttori: `Pausa.vetro`, `Pausa.tranquilla`. Prima di «Torna al titolo» ed «Esci» c'è la domanda, col fuoco su No.
- Con la tensione voluta della zona da 7 in su i tempi di lei in pausa si accorciano (×0,7).
- `ReservoirGauge`: il pelo pende con `Nave.giu`, con gli scossoni e verso `ReservoirGauge.dove_lei()` (l'autoload `Lei` se c'è, se no
  `Nave.richiamo`). Solo con la sua acqua nella tanica. Interruttori: `ReservoirGauge.tira`, `tira_zona` (0 nello show).
- `Interfaccia.memoria`: quello che l'interfaccia ricorda in una partita (va nel salvataggio, la partita nuova lo azzera).

## C. A occhi chiusi
- Il motore è del regista («Ti rimette a posto», `DeathSequence`, `Palpebre`). Nostro è quello che si vede: `shaders/ui/palpebre.gdshader`
  (pelle, vene, ciglia, il mondo fuori fuoco), nessuna parola in nessuna morte, l'anello solo mentre si tiene premuto (0,4 s, prima 1).
  La prima presa dura 2,7 s (prima 5): il livello comincia a ricaricarsi mentre lei canta. La caduta 1,7 s (prima 2,6).
  La lucina rossa con «Caricamento…» non c'è più. Indietro: `Palpebre.shader_del_regista`.
- `Dissolvenza.chiudi_occhi()` / `apri_occhi()`: per chi continua una partita.

## D. Lo schermo vuoto
- `Aiuti.chiedi(&"sdraiati")` quando una zona vuole un gesto, `Aiuti.fatto(&"sdraiati")` quando è fatto. Gli altri (guarda, cammina, corri,
  abbassati, salta, aspira, spruzza) arrivano da soli, uno alla volta, al massimo due volte, mai a chi il gesto l'ha già fatto.
- `Hud.segno(&"goccia" | &"corona" | &"orecchio", secondi)` al centro. `Hud.guasto("...")` è l'unico modo di scrivere parole.
- `show_message` e `mostra_cartello` si vedono solo con «Aiuti: tutti». `Preferenze` tiene tutte le comodità.

## E. La foto che si sviluppa, chi dorme, le lune
- `FotoDelLuogo` scatta a ogni salvataggio dallo schermo che c'è già (lettura asincrona, nessuno scatto): `user://luogo.jpg`. «Continua» la
  sviluppa (`FotoSviluppo`) mentre carica; oltre 20 secondi si vede anche l'avanzamento. Mai il viso, mai una foto nera.
- **Cambiata la logica di `caricamento.gd`** (in comune con menu e tecnica): aspetta che la foto sia sviluppata e sveglia il giocatore con
  `Interfaccia.svegliati`. Indietro: `Caricamento.schermata_061 = true`.
- `FotoDiChiDorme`: uscendo, a schermo nero, tre foto di te che dormi dove ripartirai (`assets/models/dorme/`, strato 13).
- `LuneSulMuro`: una luna per ogni notte vera. Il muro lo trova da sola: libero, visto di fronte, illuminato; se non c'è una parete lunga le
  lune vanno a capo o in colonna. **Una zona che ne vuole uno preciso** mette un `Marker3D` nel gruppo `posto_lune` (il suo +Z esce dal muro)
  entro 3 m dalla ripartenza, anche con un innesto. Dalla settima notte una è di lei, solo se l'acqua è entro 4 m. In F9: «Notti via».
  Perché un muro va bene o no: `tests/diagnosi_lune.gd`. Interruttore: `LuneSulMuro.attive`.
- `PastelloCheRotola`: dopo dieci minuti di pausa, una volta per partita, solo dopo il blackout.

## F. La fine, le Polaroid, le opzioni
- `RiepilogoCapitolo` («Siete stati insieme») e il visore delle Polaroid coi retri e i nastri rosa. Quelli di prima: `scripts/ui/scartati/`.
- **Opzioni** (`addons/grafica/menu_opzioni.gd`): Immagine, Controlli, Comodità, Gioco, Audio, sul 62% di sinistra col gioco vivo a destra.
  Le schede tecniche di prima sono tutte dentro «Avanzate». Una voce nuova: una riga in `Preferenze.BASE`, una in `MenuOpzioni`, la sua
  spiegazione in `SPIEGA`. Il menu della 0.6.1: `addons/grafica/scartati/menu_opzioni_061.gd`.
- **Preferenze che le squadre possono leggere:** `Preferenze.parte(&"movimento_testa" | &"movimento_mani" | &"movimento_nave" | &"gocce" | &"bordi")`
  da 0 a 1. `Comodita` le porta già a testa, lancia, `Nave.movimento`, Lente e gocce. Ci sono le chiavi ma **non ancora la voce nel menu**, perché
  l'effetto nel gioco non c'è: `scia` (tubi della torre), `pulci`, `contorni`. Chi fa l'effetto legge la chiave e me lo dice.
- **Tasti:** `Rimappa` cambia la `InputMap` e salva in `[comandi]`. Chi scrive un tasto a schermo usa `Tasti` o `TastoDisegnato`: è già giusto.
- **Didascalie:** ascoltano il segnale nuovo `Audio.suono_partito(nome, dove)`. Un suono di pericolo nuovo vuole la sua riga in
  `Didascalie.SUONI` e in `testi.csv` (lo pretende `test_didascalie`). I suoni in giro continuo e quelli fuori da `Audio.suona` non si scrivono da soli:
  `Audio.suono_partito.emit(&"nome", posizione)`.
- Al primo avvio il gioco parte a schermo intero senza bordi. Chi ha già le impostazioni non cambia.

## G. Per la build delle zone nuove
- **Camera stagna** (`scenes/passaggi/camera_stagna.tscn`): si dà `avanzamento` (una funzione, da 0 a 1) e si ascolta `chiusa` (libera la zona di
  prima, prepara quella nuova), `asciutta`, `aperta`. Ingombro `CameraStagna.SCATOLA`, più un metro per parte per le porte. Di suo ognuna ha una cosa:
  `oblo`, `rosa`, `risale`. `gia_passata()` per chi riparte da oltre. **Non è ancora in nessuna zona:** la mettono tecnica e le zone, al massimo quattro.
- **Pagine** (`Pagine`): il primo salvataggio di ogni zona e la sua foto in `user://pagine/`. A capitolo finito, nell'album c'è «Riparti da qui».
  L'album è l'unione di tutte le partite. Zona nuova: una riga in `Pagine.ZONE`.
- **Salvataggio di riserva** (`game_state.gd`): `salvataggio.json.prima`. Se l'ultimo si rompe si riprende da lì e il gioco lo dice.
- **Traguardi:** `Traguardi.dai(&"id")`, quante volte si vuole. **Aspettano le zone:** `ninna_nanna` (fiume o infermeria), `palmo` (tunnel),
  `in_posa` (torre). Per un negozio: `Traguardi.adattatore`.
- **Diretta** (Opzioni, Gioco): angolo libero di 320×180, picchi a -6 dB, «Torno subito» in pausa. `Diretta.libero(misura)` dà il rettangolo.

## Per la 0.8.0: cosa manca
- **Riepilogo:** le foto devono essere tre (ieri, stanotte dalla torre, una ancora nera); oggi ci sono i due ritratti.
- **Camera stagna:** pronta e provata, ma non è in nessuna zona. Tre traguardi (`ninna_nanna`, `palmo`, `in_posa`) aspettano le zone.
- **Opzioni:** i modi del regista, «buio», ascolto, mono, colpi attenuati, contorni, pulci, riconoscimenti.
- **Tasti:** `skip` (salta la scena) non si cambia.
- **Non provato:** `test_joypad_giro` sulla sala intera dopo le ultime modifiche, scatti a 1080p e nel preset basso, costo su una scheda
  vera, pacchetto esportato. Le lune sono state guardate in infermeria e al fiume, non nelle altre zone; al fiume finivano anche sulle casse
  a listelli: ora si scartano, ma non è stato riscattato.
- **Peso:** le immagini e i modelli nuovi stimati sui 3-4 MB nel pacchetto, contro 1 previsto. Da misurare sull'esportazione.
- I testi nuovi stanno ancora in `lingue/testi.csv`, da spostare in `lingue/interfaccia.csv`.

## H. 0.8.0, primo giro
- **La foto nera.** Raccogliendo una Polaroid, per 0,6 s c'è lei sopra il mazzo (0,9 se è cresciuta), poi scivola via. Nell'album è a sinistra
  delle due file, fuori dal conto; quando è cresciuta da quando l'hai guardata sta un po' storta, e guardata torna dritta. Nessuno lo spiega.
- **Le stampe in più** (`FotoSpeciali`): `await FotoSpeciali.dal_palco(giocatore, camera_transform)` per la foto dal palco (l'album dice «17 su
  16»), `FotoSpeciali.tieni(&"scivoli", carta)` per la foto ricordo, già chiamata da `FotoRicordo`. **La foto dal palco aspetta la zona dello show.**
- **Joypad:** `Tasti.marca()` riconosce PlayStation e Nintendo dal nome; le quattro forme le disegna `SegnoJoypad`. Chi usa `Tasti`,
  `TastoDisegnato` o `StileMenu.tasto` non deve fare niente.
- **Disegni nuovi:** fischietto, fiocco, tira_carta, passa_mano, maniglia (tasto giù).
- **Il caricamento di una partita nuova** (`Discesa`, `shaders/ui/discesa.gdshader`): si affonda lungo la nave, e in fondo c'è il video di Jilly
  dietro un vetro. La profondità è l'avanzamento vero; la prima volta di ogni sessione almeno 6 s più 1,4
  davanti a lei; dopo, o premendo un tasto passato il primo secondo, circa 2,5. I pesi (`profondita`): sala 0,3, creare gli shader 0,1, disegnarli
  0,6. Prova col caricamento vero: `tests/prova_caricamento_vero.gd`. Indietro:
  `Caricamento.senza_discesa = true` (il video a tutto schermo, com'era). «Continua» resta la foto che si sviluppa.
