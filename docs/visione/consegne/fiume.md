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
  `in_piedi_fronte`, `braccia_aperte`, `unghie_chiusa` (nome vuoto: via). Le pose in piedi ci sono. La mano sul bordo e le
  unghie sulla chiusa sono spente (`SqualoFiume.pose_a_contatto`): lì per ora si sentono solo peso e suono.
- **jilly-corpo**: la mano di lei la muove `BraccioDiLei` sopra la clip `affacciata`; se arriva `rimbocca`, si toglie.

## Tempi
Il giro giusto, senza toccare niente, dura 125 s (`test_tempo_fiume`, limite 130). Soste: Colazione 3 s, Bagnetto 5, Festa 9 (`durata` nelle
scene), nanna 13,5. **La nanna ha un tetto di 15 s** qualunque cosa si faccia; se lei ti prende si aggiungono circa 3 s, e al passaggio dopo la
corrente non si ferma più. Se la scena si inceppa, `FiumeLento` riparte da solo a 20 s. Le velocità: `PROFILO` in `fiume_giostra.gd`.

## Che cosa manca
- **Non misurati**: millisecondi su una scheda vera e preset basso a schermo.
- `docs/visione/scatti/fiume/rosso_che_passa.jpg` mostra una versione vecchia del rosso.

## 0.8.0, che cosa è cambiato
- **Ninna nanna guardata a schermo** coi tempi nuovi (`nanna_tempi_nuovi.jpg`, `nanna_asciugamano.jpg`).
- **Triangoli in vista**: il punto peggiore era a 8,3 milioni senza livelli di dettaglio. Ora, coi livelli, è a 1,51 e la mediana a 0,67
  (`tests/collaudo/triangoli_in_vista_fiume.gd`). La roccia leggera è accesa (`ROCCIA_LEGGERA`, confronto in `roccia_prima_dopo.jpg`); roccia e
  arredi spariscono oltre i 34 m, dove le luci sono già spente (`LONTANO`); dalla Galleria l'anello si accende solo davanti ai portali.
- **Chi non fa niente**: sbaglia sempre il bivio 1 e al primo giro non incontrava lo squalo. Ora gli passa sotto anche lì, e dal secondo
  giro anche all'imbarco (`test_fermo_sul_fiume`: mai più di 35 s vuoti).
- **L'asciugamano si vede**: quando arriva al mento un lembo a righe, sfocato, entra per un secondo dal bordo basso (`T_LEMBO`, `nanna_lembo.jpg`).
- **Il labirinto (10, 11) è acceso** (`labirinto_cieli.gd`; `LabirintoCieli.attivo = false` lo toglie, la porta torna accanto all'approdo). Un palco di
  griglia a 1,05 m con l'acqua del fiume a 35 cm sotto, che si inclina con la nave; lei ci nuota sotto e la griglia diventa una rete rosa sui cieli.
  Quinte dipinte (`cieli_dipinti.py`). **I cieli dicono la verità**: per la strada giusta l'ora va avanti (alba, mezzogiorno, tramonto, notte), nei
  quattro anelli sbagliati torna indietro. Il rientro di ogni anello è chiuso da un fondale finché non si è passati dall'incrocio, poi il
  fondale sale: mai un vicolo cieco. Fogli, bambino e mano dalle buche: racconto, `innesti/fiume/31_racconto_falsi.tscn`.
  Prove: `test_labirinto_cieli`; `test_strada` ci passa. Scatti: `labirinto_cieli.jpg`, `labirinto_incroci.jpg`.
- **Il corridoio finale** (`lei_sotto_i_piedi.gd`, nodo `CorridoioFinale`): lei nuota a pancia in su sotto la griglia, al tuo passo, l'occhio che ti
  segue; quando la nave pende l'onda la porta più su. Non prende, e in fondo va giù. `labirinto_corridoio.jpg`.
- Al primo incrocio l'ora NON torna indietro (`INDIETRO[0]`): lì il giocatore deve cascarci, il dubbio viene al secondo.
- **Suoni del labirinto** (`genera_fiume.py`): nel corridoio finale tre secondi di silenzio (restano i tuoi passi), poi a ogni passo le nocche di lei
  scorrono sulle sbarre (`nocche_sbarre`); ti fermi, si fermano (`LeiSottoIPiedi.SILENZIO`, `RITARDO`). Sciacquio sotto la griglia, e ogni 6-13 s
  una quinta che respira alle tue spalle (`tela_quinta`). **Mai ascoltati da una persona**: controllati solo a numeri.
- **Il riflesso dice la verità**: nell'acqua dei tre anelli sbagliati dopo il primo, dove sulla tela c'è il sole si riflette un occhio
  (`riflesso_bugiardo.gdshader`, `BUGIARDI`). Le due facce di ogni quinta portano ognuna il cielo della sua cella.
- **Da J1 non si vedono i fogli di J2**: fra C3 e C4 c'è una quinta in mezzo e si passa ai lati (82 cm). Dall'approdo le quinte mostrano il retro,
  assi e tela grezza. Scatti: `labirinto_riflesso_corridoio.jpg`.
- **Corretti dopo il collaudo**: la luce di lei che gira sotto la griglia in partita non si accendeva (le si dava una mesh come acqua), e gli scatti fino a
  `labirinto_incroci.jpg` la mostravano perché l'accendeva il banco di prova: quella vera è in `labirinto_luce_vera.jpg`, ultimo riquadro (nome `lab_vera`, niente
  acceso a mano). Il bambino di J4 ha la griglia sotto i piedi (`labirinto_piedi_j4.jpg`). Cordoli delle buche gialli. Luce del tramonto spostata su J3.
- **Mancano al labirinto**: una prova coi tempi di un giocatore vero, l'ascolto dei suoni, un po' di luce sul retro delle quinte dall'approdo.
- **Transenne cadute**: cadono sempre verso fuori, così nessun sorteggio può chiudere la fila.
- **Raccordo con le rapide**: si sbocca al pianerottolo T del raccordo, poi C2 a piedi fino alla porta di servizio.

## I tre passi, com'erano stati decisi
1. **Collaudo a schermo della Galleria e delle scene**, in tutti gli stati e nei due preset: ninna nanna coi tempi nuovi, terzo giro, roccia
   leggera sì o no, millisecondi. Poi accendere con bambini-squalo la mano sul bordo e le unghie sulla chiusa, quando si vedono appoggiate.
2. **Il labirinto dei cieli dipinti (10)**: ala nord del capannone (x da -41 a -31, z da -28,6 a -6,6), 4 x 9 celle, scena e generatore casuale
   suoi, così la roba sparsa del fiume non si sposta. Prima una prova grigia da percorrere, poi le tele.
3. **L'acqua dice la verità (11)**: il riflesso che mostra quello che sopra non c'è, partendo da `riflessi_acqua.gdshaderinc`, prima in un punto solo.

Scatti delle soste nuove: `docs/visione/scatti/fiume/soste_bagnetto_colazione.jpg`.

## Prove
`test_seduto`, `test_tempo_fiume`, `test_squalo_arrivi`, `test_ninna_nanna` (quattro giocatori finti), `test_scene_giostra`. Gli scatti: `tests/collaudo/scatti_fiume_stupore.gd`
(nomi in testa al file; `SERVO=<cartella>` tiene acceso il motore e riscatta a comando).
