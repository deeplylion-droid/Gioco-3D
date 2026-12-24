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
