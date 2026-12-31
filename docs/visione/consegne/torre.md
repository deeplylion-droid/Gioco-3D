# Torre e inseguimento: che cosa c'è adesso

**Nella 0.7.0:** il Serpentone col binario, lei nel tubo, l'affiancata, il silenzio e lei davanti, di spalle coi tre affondi, la caduta e l'ombrello, le
ripartenze in corsa. **Nella 0.8.0, in più:** gli scarichi della torre e le sei scene che aspettavano. Un interruttore per scena in `serpentone.gd`: `ANELLO`,
`BRACCIA`, `SALUTO`, `CONTA`, `TEMPESTA`, `FOTO` (falso: quella scena torna com'era nella 0.7.0). Gli scarichi: `SalaTorre.scarichi`.

## Che cosa vive il giocatore
- **La torre.** Al posto del soffitto una lanterna di vetro col temporale dietro. La pioggia cade nel vuoto, bianca in alto e rosa in fondo; una
  paperella scivola giù e dopo due secondi e mezzo fa *ciac*; scendendo, tre vetri cedono e gli passano accanto girando.
- **Gli scarichi.** Dalle cinque vasche sotto i salti un tubo di ferro coi manicotti di vetro va al pozzo. Un battito rosa sale dal pozzo e si ferma sotto il
  salto che stai per fare: si vede prima di saltare. Chi cade in quella vasca ha 4 s per risalire dalla scaletta.
  Chi salta e non cade, per due volte: una mano esce dalla vasca appena passata, bussa sul bordo e torna giù. Non prende, e bussa solo quando la vasca si vede.
- **La conta.** Comincia imboccando lo scivolo dopo l'ultima pedana alta (-12): dieci colpi sullo scafo, a ogni colpo si spegne un piano, dall'alto. La bocca
  del serpente resta accesa e cresce. Il decimo colpo cade quando si arriva alla bocca: chi è in anticipo sente accelerare, a chi è in ritardo i numeri si
  allungano (0,38-2,2 s). Dopo il decimo, 3,5 s di rosa nella vasca e poi viene preso. In una vasca di raccolta la conta si ferma; gli scarichi, mentre
  conta, sono spenti. Misure (`test_conta_corsa`, secondi e colpi sentiti fino alla bocca): senza sbagliare 6,9 s e 8; camminando 8,4 e 9; esitando 10,9 e
  10; ripartendo da -15 4,1 e 8; fermo al fondo, preso dopo 10,5 s.
- **Il suo petto è sempre coperto** dal corpetto del modello (`Medusa_Corpetto`, jilly-corpo). I nastri fatti prima qui (`NastriPetto`) sono spenti e la mesh sta in `scartati/`.
- **Il Serpentone.** 841 m di tubi, 84 s, 57 km/h. Lei vera nel tubo, distesa lungo la curva; il rosa arriva prima di lei; l'ombra accanto; l'anello di vetro
  sul mare e l'occhio (una volta per partita, solo per chi guarda da quella parte); il cuscino che ti gira, tre affondi; la caduta di nove metri e lei
  che scende con la campana aperta; la spirale; il buio; in fondo lei a braccia aperte.
- **La presa** nei tubi non ricarica niente: rosa, nero, e dopo 1,35 s si sta già scivolando dall'ultimo tratto `riparte` della partitura.
- **La foto.** Il flash alla fine dell'anello la scatta (un vero fotogramma 3D: lo sguardo e la parete di quel secondo; dal 31 dicembre chi gioca è sotto un impermeabile col cappuccio, senza mani né viso, con la lancia nello zaino, e nemmeno lei ha le mani: davanti al collo le scende una ciocca). In fondo al bacino il
  baracchino la stampa; chi la guarda, abbassandola trova SB1. Resta in `user://foto_ricordo/` e in `FotoRicordo.ultima` per il riepilogo.

## Come è fatto
| Cosa | File |
|---|---|
| La partitura (una riga per tratto) | `godot/assets/ambiente/serpentone/partitura.json`; se cambia la forma: `godot/tools/serpentone_cuoci.gd` |
| Binario, corda, velocità | `scripts/serpentone/binario_tubo.gd`, `corda_lei.gd`, `corsa.gd` |
| Lei nel tubo, a braccia aperte, in posa | `strozza_tubo.gd` (posa calcolata, nessuna clip) |
| La regia dei tubi | `serpentone.gd`, `anello_mare.gd`, `fondo_scivolo.gd`, `ombrello_lei.gd`, `saluto_grata.gd` |
| La torre | `tempesta_torre.gd`, `conta_torre.gd`, `scarichi_torre.gd` (strade in `torre_scarichi.json`, trovate da `tools/torre_scarichi_rotta.py`) |
| La foto | `foto_ricordo.gd`, `baracchino_foto.gd`, `tools/blender/corpo_foto.py` |
| Prove | `tests/serpentone/` (scatti) e `tests/squadre/torre/` (tre test in CI) |

## Come si torna indietro
`SalaInseguimento.serpentone`, `SalaInseguimento.finale_abbraccio`, `Serpentone.lei_nei_tubi`, `Serpentone.spalle`, `SalaTorre.lanterna`, `SalaTorre.conta`: falso, e torna
com'era. `Engine.set_meta(&"serpentone_spento", true)` riporta i tubi di prima (lo usano i test di prima).

## Scelte approvate cambiate
La scivolata fisica nelle condotte (22 ottobre), «lei nei tubi non entra» (19 ottobre), i tre colpi alla grata (22 ottobre), il soffitto chiuso della torre
(7 novembre) e le sue luci (18 ottobre), la salita di lei nella vasca 3 (6 novembre).

## Nausea ed epilessia
«Oscillazione della camera» spenta: campo fisso, niente inclinazione, niente bordi allungati, niente colpi ai giunti, e il giro di spalle diventa un battito di nero.
«Riduci i lampi»: flash e lampi a un quarto o un terzo, anelli dei tubi di un colore solo.

## File comuni toccati nella 0.8.0
`shaders/mare/occhio_mare.gdshader`: il disegno dell'occhio è passato, identico, in `occhio_mare.gdshaderinc`; `occhio_sul_mare.gdshader` lo usa per chi lo vede dal cielo.

## Ritocchi del collaudo (25 dicembre)
Tolta la balena sgonfia dal fondo (`SalaTorre.TOLTI`: nel GLB c'è ancora); lampade d'emergenza col vetro e la gabbia; 656 collari fra travi e colonne
(`giunti_tralicci.gd`); la nascita di lei dietro l'oblò divisa in passi.

## Il mastello a -12 (25 dicembre)
Sulla pedana a -12, l'ultima prima della conta, un secchio gigante di quelli della torre (metà misura) sta sotto l'acqua che cola dalla griglia della
pedana più alta. Ci si riempie col gesto di sempre e non finisce (`scripts/game/mastello_torre.gd`). Si spegne con `SalaTorre.mastello = false`.
Prova: `tests/squadre/torre/test_mastello.gd` (da -9 con 20 litri si arriva a -12 con 1,5; pieno in 1,8 s; da -12 si arriva a -15). Scatto: `consegna_080_mastello.jpg`.

## Note di post-camera (25 dicembre)
- Bocca del tubo: lo scivolo viola aveva intagliato uno spicchio di muro fuori dalla flangia. Toppa nel file delle toppe (`tools/torre_toppa_bocca.py`: va rilanciato
  dopo `tests/aggiorna_toppe_torre.gd`). Scatto: `consegna_080_bocca_chiusa.jpg`.
- Collari a 16 lati con lo smusso verso la trave (`giunti_tralicci.gd`): la torre passa da 675 a 685 mila triangoli.
- Dalla porta, all'altezza degli occhi, si vedono tre portali verdi in fila: non cambiato (viste `porta_occhi`, `porta_sx`, `porta_dx`).

## Ritocchi 0.8.1 (25 dicembre)
- **Il disco nero sul muro est** era l'ombra di una lampadina: la luce di ogni grappolo appeso sta a 35 cm dalle sue tre lampadine, e una di loro sul muro
  diventava un disco di quasi 4 m. Le lampadine accese non fanno più ombra (`SalaTorre._catena`). Travi, tubi e vasche la fanno come prima.
- **Il rosa sotto il salto:** si accende l'acqua, non una lampada. `water_murky.gdshader` ha `lei_punto` (dove, quanto): una macchia morbida coi filamenti, storta
  dalle onde. La guida `ScarichiTorre._mostra` (`LUCE_VASCA`, `ACQUA_ACCESA`); senza lei è zero. Nessuno shader in più.
- **Il riepilogo con tre foto** (`RiepilogoCapitolo`, racconto.md «interfaccia»): ieri (la foto nera sviluppata), stanotte (`FotoSpeciali` «scivoli», il flash),
  una nera. Angolini di carta; senza flash il posto resta vuoto. Prima la foto della torre non arrivava mai: nessuno riempiva `ritratto_di_lei`.
- Scatti: `consegna_081_prima_dopo.jpg` (alto e basso), `consegna_081_riepilogo.jpg`. Prova: `tests/squadre/torre/test_riepilogo_foto.gd`.

## Non fatto
Dell'intervento 9 mancano i tre scivoli lunghi al posto dei nove pezzi corti (la torre provata non si rigenera).

## Per le altre squadre
- **mani:** il corpo per ombra e foto è `corpo_foto.glb`, dal vostro stesso corpo CC0. Nei tubi l'ombra è ancora fatta di capsule (`Serpentone._corpo_ombra`).
- **audio:** montati tenda, flash, stampa, risucchio, vetri, `conta_scafo` con le dieci note di lei, `lei_sale_scarico`, il mezzo secondo di silenzio prima dell'affondo, `Audio.corsa.modo` nell'anello ("vetro") e alle braccia ("vuoto"). Vento e giunti li fa `CorsaTubo`. Nessuno li ha ancora ascoltati nel gioco.
- **regista:** `Serpentone.preso(abbraccio)` e `ripartito(s)` per cerotti e aiuti.
- **luce, atmosfera, apertura:** `mare_notte`, `muro_pioggia`, `fiancata`, `vetro_lanterna` in `shaders/serpentone/` possono diventare comuni.
