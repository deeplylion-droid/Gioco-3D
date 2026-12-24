# fiume: il fiume lento, la Galleria della nanna, i teatrini

Il documento della visione è `reparti/risalita_fiume.md`; qui c'è quello che è nel gioco, come si usa e come si torna indietro.

## Che cosa c'è
| N. | Che cosa | File | Indietro |
|---|---|---|---|
| 1 | Seduto sulla ciambella: gambe, orizzonte che pende, corrente che parte piano | `fiume_lento.gd`, `player.gd` (`siedi`, `alzati`, `pendi`) | `FiumeLento.seduto = false` |
| 2 | La lucina che corre, i fari sommersi, i settori | `filo_lampadine.gd`, `fiume_giostra.gd` | `LUCI_GIOSTRA = false` (`fiume_gioco.gd`) |
| 3 | L'acqua che si legge | `shaders/fiume/acqua_fiume.gdshader`, `fiume_acqua.gd` | `ACQUA_NUOVA = false` |
| 4, 7 | Colazione, Bagnetto, Festa; ogni giro è peggiore; dopo un morso si riparte dall'ultima scena passata | `scena_giostra.gd` e le tre scene | `SCENE = false` |
| 5, 6 | Lo squalo in quattro modi; la chiusa in faccia; la ciambella perde aria | `fiume_arrivi.gd` | `FiumeArrivi.attivi = false`, `artigli_prima_del_morso = 0` |
| 8 | La Galleria della nanna e «Fai finta di dormire» | `galleria_nanna.gd`, `ninna_nanna.gd`, `braccio_di_lei.gd` | `NANNA = false`; solo la scena: `NinnaNanna.attiva = false` |
| 9 | «Alto così» | `fiume_giostra.gd` (`_alto_cosi`) | nodo `AltoCosi` |
| 12 | Il rosso che passa | `rosso_che_passa.gd` | `ROSSO_CHE_PASSA = false` (`risalita_gioco.gd`) |

## Cose da sapere
- **I fari sommersi fino alla 0.6.1 non sono mai comparsi**: il conto alternato in `_giungla` scartava tutti e due i lati.
- **La giungla usa un generatore casuale comune**: un tiro in più sposta le transenne, e una può finire in mezzo alla fila. Il vecchio ramo
  d'uscita faceva due tiri e la Galleria li rifà. Le cose nuove non tirano mai da lì.
- **Dopo un morso si ripartiva girati all'indietro** (un `+ PI` di troppo): corretto.
- **La presa della nanna non ha fauce né urlo** (decisione 18): la terza volta ti chiude gli occhi lei, con la mano, e aggiunge un cerotto.
- La Polaroid 16 è spostata di mezzo metro, accanto alla porta del personale. Il muro di pile a sud dell'approdo si salta al caricamento: nel
  file c'è ancora.
- Lo squalo non entra nella Galleria: la chiusa del bivio 3 è il confine.

## Per le altre squadre
- **Ciambella** (`FiumeLento`): `sobbalza(m)`, `pesa(chi, verso, gradi)` (0 lo toglie), `spingi(verso, gradi)`, `perdi_aria(m)`, `artiglia()`,
  `sdraia(occhi, indietro, secondi)`, `rialza()`, `ricomincia_da(tratto, metro)`. Le fermate di scena: `fermate.append({id, tratto, s, durata, giri})`
  e il segnale `fermata(id, inizio)`.
- **Acqua** (`FiumeAcqua`): `corpo(Massa.SQUALO, dove, raggio, alto, verso, scia, schiuma)`, `eclissi(dove, raggio)`, `calma_voluta`, `calma_in`.
  La marcia dei riflessi da sola: `shaders/fiume/riflessi_acqua.gdshaderinc`.
- **Bambini-squalo**: `FiumeArrivi` chiama, se ci sono, `SqualoFiume.arriva(come, dove)`, `lascia()` e `posa(nome, dove)` coi nomi `in_piedi_spalle`,
  `in_piedi_fronte`, `braccia_aperte`, `unghie_chiusa` (nome vuoto: via). Finché non ci sono, la mano sul bordo è solo peso e suono, e i tre lampi prima
  del bivio 3 illuminano una conca vuota.
- **jilly-corpo**: la mano di lei la muove `BraccioDiLei` sopra la clip `affacciata`; se arriva `rimbocca`, si toglie.

## Prove
`test_seduto`, `test_squalo_arrivi`, `test_ninna_nanna` (quattro giocatori finti), `test_scene_giostra`. Gli scatti: `tests/collaudo/scatti_fiume_stupore.gd`
(nomi in testa al file; `SERVO=<cartella>` tiene acceso il motore e riscatta a comando).
