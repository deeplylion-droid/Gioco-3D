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
