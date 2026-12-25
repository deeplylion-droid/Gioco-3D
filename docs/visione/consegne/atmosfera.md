# Atmosfera: la nave che respira

Il documento del reparto è `docs/visione/reparti/atmosfera.md`; qui c'è quello che è nel gioco, come si usa e come si torna indietro.

## Cosa c'è
| Cosa | Dove | Si spegne con |
|---|---|---|
| `Nave`: un orologio, un angolo, una verticale; cose appese, tempesta, fulmine, grande onda, fiato | `addons/grafica/nave/nave.gd` | `Nave.attiva = false` |
| `ZonaNave`: quanta tempesta, che aria, quanta pioggia in ogni stanza | `zona_nave.gd` | si toglie la zona |
| L'acqua pende: il pelo resta orizzontale, fascia bagnata compresa. Livelli di gioco, guado e nuoto non cambiano | `WaterBody.bordo_libero` (squadra acqua): quanta parete asciutta c'è sopra il pelo | `bordo_libero = 0` |
| Trentaquattro oblò della sala sul mare, sette ciechi verso la torre | `oblo_mare.gdshader`, `SalaNave` | si toglie l'override del materiale |
| Otto colonne di pioggia dai buchi veri della cupola: in calma righe sottili davanti alle luci e schizzi, nel lampo d'argento | `pioggia_buco`, `velo_pioggia` (solo nel lampo), `cerchi_pioggia`, `spruzzi_pioggia` | `Nave.pioggia_dentro = false` |
| I due teli con la mascotte pendono coi loro cavi | `SalaNave._teli` | `Nave.attiva = false` |
| Granelli e fiato attorno a chi guarda, coni di luce | `AriaVicina`, `Fascio` | `aria = 0` nella zona |
| Il mare trattiene il fiato | `FiatoDelMare`, `SalaNave.trattieni_il_fiato(lei)` | `Nave.fiato = false` |
| La quiete del finale e il battito della culla (10,7 s) | `Nave.quiete(0.4)`, segnale `Nave.zero` | non si chiama |
| Tempesta e aria delle stanze senza ZonaNave, dal nome della ZonaRegista | `Nave.ZONE` | si toglie la riga |
| L'ombra sulla cupola, una volta per partita | `SalaNave.ombra_sulla_cupola()` | non si chiama |

## Come si aggancia una zona
```gdscript
add_child(ZonaNave.crea(&"rapide", centro, misure, 0.45, 0.6))   # forza dalla tabella 3.0 del documento, aria 0-1
var a := Nave.appendi(lampada, perno, 0.8)                       # perno nel mondo; la lampada pende da sola
Fascio.metti(lampada.get_node("Luce"))                           # il cono di luce nell'aria
Nave.sfasa(a, &"ferma", 4.0)                                     # «è lei»: al più due volte per zona, mai a caso
```
- Una stanza sola vince su una zona grande: per una stanza con un'aria sua basta una `ZonaNave` più piccola.
- Chi fa dondolare qualcosa da sé usa `Nave.u` o `nave_giu`, mai un seno suo.
- La nave si vede agli estremi con `Nave.ferma_a(-1.0)`, `0.0` e `1.0`: tre scatti per ogni cosa appesa, per le compenetrazioni.

## Scelte approvate toccate
- I vetri neri degli oblò della sala, l'acqua ferma, il cielo sotto l'orizzonte (era una tenda di strisce, ora è il mare).
- Le quattro gocce isolate della sala restano.

## Prove
- `tests/test_nave.gd` (in CI). Scatti della sala a pezzi: `tests/nave/scatti_sala_nave.gd`, con `LEGGERA=1` per guardare un effetto in
  mezzo minuto a scatto e senza per la qualità piena.
- Memoria degli scatti: circa 7 GB invece dei 14 della sala intera, perché `tests/nave/parti_sala.gd` toglie le parti lontane prima che
  entrino in scena.

## Acceso nella 0.8.0
| Cosa | Quando | Si spegne con |
|---|---|---|
| L'ombra sulla cupola: 2,6 s, un corpo e nove nastri strisciano fuori dal vetro in tre strattoni, un lampo lungo per ognuno (0,42, 1,24 e 2,05 s); la bambola la segue con l'occhio | una volta, prima del blackout, nella piscina, fermo da 2 s a guardare in alto (`Regista.chiedi_meraviglia(&"ombra_cupola")`) | `Nave.attiva = false` |
| La grande onda, l'unica del capitolo: 3 s di pendenza, il vuoto, il colpo, il mare che passa sopra la cupola in poco più di un secondo (la cupola che resta sott'acqua a lungo è dell'apertura) col suo verde che scivola sul pavimento da un lato all'altro (`OndaSala._verde`), i buchi che versano, la lama sul pavimento con una mano dentro | dal portone della sala aperto (`&"grande_onda"`), riprova ogni 5 s finché si è in sala | `Nave.onde_grandi = false` |
| Il viso col dito sull'oblò | una volta, da vicino, guardandolo per 1,8 s | `vetri_appannati.gd`, `col_dito` |
| I muri che piangono | torre 0,5 e condotte 0,6: un velo (`velo_muro.gdshader`) steso sopra i materiali del modello, solo dove è bagnato e mai col preset basso. La roccia delle rapide ha uno shader suo e non piange; la stazione è asciutta | `ZonaNave.bagnato`, `ZoneCapitolo._piangi` |
| Le pulci di mare | due posti nella sala; col preset basso la metà | `PulciDiMare.accese`, opzione «pulci» |
| Il cono di luce del lampione, uno solo in sala; uno sulla lanterna della stazione | sempre che la lampada sia accesa | `Fascio`, forza 0,08 |
| La pioggia porta la luce che ha dietro: mai una riga accesa contro il nero | sempre | |
| Il deposito dei premi: asciutto, aria ferma, polvere d'oro, due lampade che pendono, un cono | la pioggia si risente e l'oro si spegne quando rubano la tessera | `ZoneCapitolo._vesti_deposito` |
| Pendono: lucine e liane delle rapide, le quattro quinte e la mantovana del palco (le quinte di lato, un grado). Le campane dello show no, sono un enigma | quando la zona è pronta | `_vesti_rapide`, `_vesti_show` |
| La stazione: tutto fermo, si muove solo la barchetta; il cono si spegne con la lanterna | sempre | |
| Preset basso (particelle basse): strisce di pioggia 3/5, schizzi, granelli e pulci la metà, niente velo sui muri | da solo | |
| Zone: rapide, vasca dello show, torre, condotte, tunnel, stazione (`innesti/sala/20_atmosfera_zone.tscn`) | da sole | `--senza-innesti=20_atmosfera_zone` |

Gli scatti sono in `docs/visione/scatti/atmosfera/080/`, della sala montata a pezzi, senza VoxelGI né sonde (`LEGGERA=1`): il rimbalzo della
luce nel gioco è diverso. Ombra e mano sono messe in posa a un istante. La lama è guardata in otto fotogrammi a 0,1 s (`lama_otto_fotogrammi.jpg`), non dal vivo.


### I conti (25 dicembre, `test_conti`, preset alto)
- `test_conti` misura le zone caricate da sole, senza `ZoneCapitolo`: il velo sui muri va aggiunto a mano, uno shader per zona. Torre 27+1
  su 28 (al limite), condotte 23+1 su 27.
- Sala: 48 shader. Cinque sono della nave (oblò, cono, pioggia, cerchi, schizzi); quelli della grande onda e dell'ombra ci sono solo mentre si
  vedono. Chi porta gli altri lo dice `tests/nave/sonda_shader_sala.gd`: cinque vengono dalla torta, uno dalla flotta, uno dalle rapide.
- Il costo vero sulla scheda video non è misurato: qui c'è solo il renderer software.
- Fogli: `foglio_C.jpg` (prima e dopo, preset alto) e `foglio_D_basso.jpg`. Lo scatto delle condotte è di prima dell'ultimo ritocco ai rivoli.
- La lama d'acqua (`lama_onda.gdshader`): un orlo di schiuma continuo che arriva in 1,2 s, dietro un velo che specchia le lampade (legge lo
  schermo sei volte per pixel: conta solo mentre c'è), pochi fili, e al ritorno la riga e il bagnato.
