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

## Scritto ma spento (0.8.0): mai guardato in uno scatto
- **La grande onda** (`Nave.onde_grandi = false`): il moto è provato in `test_nave`, la lama d'acqua (`OndaSala`) e la cupola sommersa no.
- **Il viso col dito** sull'oblò (`vetri_appannati.gd`, `col_dito = false`). La condensa che si pulisce col getto è accesa, non guardata.
- **I muri che piangono**: `nave_velo()` è già in `wet_surface`, ma vale solo con `ZonaNave.bagnato` sopra zero, e nessuna zona lo usa.
- Il lampo e il soffitto: `SalaNave._fogli` chiude soffitto e pareti alte alla luce del lampo (prima la attraversava); si torna indietro svuotando la lista.
- **Le pulci di mare** (`PulciDiMare`) e **i coni di luce** (`Fascio`): nessuna zona li mette ancora.
- **L'ombra sulla cupola**: nessuno la chiama ancora.

## Non misurato
Il costo sulla scheda del giocatore, la memoria della sala intera, le metriche del buio leggibile. Gli scatti sono della sala montata a
pezzi; tranne `ingresso_prima` e `buco_prima` sono senza VoxelGI né sonde (`LEGGERA=1`), quindi col rimbalzo della luce diverso dal gioco.
