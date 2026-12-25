# Consegna del menu «Il vetro»

Branch `lavoro/menu-vetro`. Il titolo di prima: `messa_in_scena = false` in `scenes/ui/menu_principale.tscn`.

## Tappa A, la cartolina
Mezzo sopra e mezzo sotto il pelo dell'acqua. Scatti in `docs/visione/scatti/menu/tappa_a/`, prima in `prima.jpg`.

## Tappa B, la regia
- `menu_regia.gd` (tempi, fasi, visite) e `menu_memoria.gd` (`user://menu.cfg`) sono collegati a `menu_scena.gd`.
- Da fermi: a 20 s l'acqua sale (3 cm/s), a 31 s un tentacolo si arriccia, a 35 s l'occhio guarda la voce scelta, a 53 s la luce
  le entra dentro, a 59 s chiude la palpebra, a 75 s il piedistallo è vuoto, a 83 s spunta, a 90 s è al vetro, a 95 s ci respira
  e disegna la faccina, a 104 s bussa. Qualunque tasto la rimanda al suo posto; il mouse in moto ferma la marea.
- `menu_tentacoli.gd`: sotto il pelo i tentacoli ondeggiano, sopra non si muove nessun osso.
- `menu_luce.gd`: la luce rosa cerca il puntatore o la voce scelta; uno strattone la fa sbattere contro il vetro.
- La rifrazione (tutto sotto il pelo è più grande di un terzo) e lo specchio sotto la linea stanno in
  `shaders/menu/vetro_gocce.gdshader`, sull'immagine finita: così si spostano insieme anche la campana e le altre cose trasparenti.
- Quel vetro sta su un CanvasLayer a 42, sotto la Lente (45): è un vetro della scena, non l'occhio del giocatore. All'emersione le
  gocce sugli occhi si tolgono (`GocceOcchi.asciuga`).
- Il corpo è quello vivo di jilly-corpo (`CorpoLei`): bambola sul piedistallo, `curiosa` con la luce addosso, `tenera` al vetro.
  `shaders/menu/tentacoli_menu.gdshader` è una copia di `medusa_tentacoli.gdshader` con la quota del pelo: se quello cambia, va rifatta.
- Il rollio è `Nave.gradi`, al massimo 2,4°; nei test e negli scatti, con la nave ferma, una formula sua.
- Il punto arancione (racconto): solo senza salvataggio e a capitolo non finito, solo nei lampi, più vicino a ogni lampo; a
  240 s un colpo sullo scafo.

## Che cosa manca
- Il suono dei tre colpi: si suona `tre_colpi` appena c'è nel catalogo dell'audio; oggi c'è solo la scossa.
- `MenuMemoria.capitolo_finito` lo deve scrivere la fine del capitolo (`sala_principale.gd`, `_fine_della_demo`).
- La visita è sempre la normale finché le altre non sono pronte (`MenuRegia.pronte`): tappa D.
- L'emersione funziona, ma sott'acqua lei non si vede intera nel cerchio della superficie come nel documento.

## Tappa C, il vetro si rompe (consegna 0.7.0)
- `passaggio_menu.gd` e `vetro_rotto.gdshader`: colpo, crepa su tutto lo schermo, un quarto di secondo di silenzio, l'acqua entra, nero,
  spot. Circa 2,7 s; un tasto lo accorcia. Indietro: `passaggio = false` in `menu_principale.tscn`.
- La sala si carica ancora dopo lo spot: il caricamento durante lo spot tocca `caricamento.gd` e non è fatto.
- La barra della voce scelta segue `TreMani` (ottone, rosso dopo il blackout), anche nella pausa.
- La campana è più bassa: l'occhio è il punto più luminoso sopra il pelo. Col preset basso una luce fredda tiene la cupola.
- Le texture del vetro stanno in `assets/menu/vetro/`: `assets/menu/*.png` è escluso dal `.gitignore`.

# 0.8.0

## Tappa A, le visite (`menu_visite.gd`)
- **Ritorno** (c'è un salvataggio e il capitolo non è finito): piedistallo vuoto, lei è davanti al vetro, di spalle. Scegliendo Continua si gira in
  0,8 s, poi il nero.
- **Alba** (`capitolo_finito`, scritto dal riepilogo): acqua calma e bassa, il cubo sul piedistallo coi piedi a mollo, niente lampi né luci
  d'emergenza, la luce rosa lontana sotto. Una partita nuova la toglie.
- **Notte** (0-5 del computer): sette lampadine rosse, lei le spegne una per volta da 9 s in poi. Si somma alle altre tranne l'alba.
- Per provarle: `-- --visita=ritorno` (o `alba`, `notte`, `normale`).
- Di spalle e ferma, ogni 20-40 s gira la testa di pochi gradi, mai due volte uguale. Con Nuova partita non si gira: abbassa la testa.

## Tappe B, C, D, E
- **Suoni:** ogni voce ha la sua goccia (`MenuScena.GOCCE`), «Esci» sorda. Un controllo con la meta `suono_suo` non suona né il clic né `ui_fuoco`.
- **Apertura** (`da_sotto.gdshader`): sott'acqua, lo sguardo in su, lei intera nel cerchio della superficie; il cerchio si allarga e si è fuori a 2,25 s.
  Non c'è nel ritorno e nell'alba.
- **Catena:** `precarica_sala.gd` carica spot, sala e innesti dal colpo sul vetro. Indietro: `PrecaricaSala.accesa = false`. Gli innesti servono
  tutti: senza, la sala entrava prima di loro e lo schermo restava fermo 10,9 s invece di 3,0.
- **Resta fermo** il fotogramma in cui la sala entra in scena (3,0 s qui, senza scheda video): non è del menu.
- **Formati** (scatti `e_*.jpg`): 21:9, 16:10, 4:3; sugli schermi alti «Esci» scende col pelo.
- **Il nero prima del risveglio** (`affondo_nero.gd`, `audio/interfaccia/affondo.ogg`, fatto da `assets_src/audio/genera_affondo.py`): col gioco fermo
  l'immagine non si può muovere, il suono sì. L'acqua si chiude, un cuore rallenta: parte quando la schermata di caricamento si scurisce e sfuma
  in 1,4 s quando la sala si vede. Indietro: `AffondoNero.acceso = false`.
