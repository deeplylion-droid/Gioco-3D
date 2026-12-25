# Consegna: le rapide (il tramonto finto)

Branch `lavoro/rapide`. La zona è una scena sola, `scenes/rapide/rapide.tscn`, costruita dal codice in coordinate R (origine sulla
soglia della porta nuova; mondo = 9,4 + x; −5,425 + y; 52,96 + z). La pianta è `assets_src/rapide/pianta.py` → `assets/rapide/pianta.json`,
la stessa per la roccia, gli shader, il gioco e i test.

## Che cosa cambia rispetto a `docs/visione/reparti/rapide.md`

| Scelta | Perché | Come si torna indietro |
|---|---|---|
| Il bacino nord è una laguna sola (70 cm, senza fondo sotto il traghetto) al posto delle pozze A e B | il sole ci si specchia fra gli scogli, e «il pavimento è lava» si capisce da solo | tabella `ta`/`qa` in `assets_src/rapide/roccia.py` |
| Nella laguna il bagnato si misura in altezza: 50 cm sopra il pelo, poi il sale. R3 è tutto sotto la riga | con l'acqua attorno a ogni scoglio la distanza in pianta li faceva tutti bagnati | `laguna.mano` nella pianta |
| Il sole è largo 7,8 m, non 5 | da 34 m, cinque metri erano una moneta | `SoleFinto.DISCO` |
| Il canale del giro esce più a est | tagliava la pozza B | `corsa` nella pianta |
| Il giro dura 28 s più 19 di nastro, non 24 | la vista gira al più a 58° al secondo invece di 68 | costanti in testa a `giro_rapide.gd` |
| Dopo la spinta il gommone esce all'indietro: la vedi rimpicciolire nella bocca del vulcano, poi si gira | è l'inquadratura più bella della scena, e la camera non si muove da sola | `dentro` in `GiroRapide.metti` |

## I file

- `pianta_rapide.gd` pianta e regola (`bagnato()`); `guscio_rapide.gd` scenografia; `rapide_gioco.gd` zona, tappe, salvataggio, ripartenze 81-87.
- `sole_finto.gd`; `lezione_sale.gd`; `traghetto_rapide.gd`; `agnellino_rapide.gd`; `fenicotteri_rapide.gd`; `gola_rapide.gd`; `giro_rapide.gd`.
- `lei_rapide.gd` e `braccia_di_lei.gd`: le mani di lei su un punto preciso sopra qualunque animazione (due ossa risolte a mano, dita e palmo).
  Riutilizzabile: `braccia.porta(&"R", punto, dita, palmo)` e `braccia.peso[&"R"]`.
- `innesto_rapide.gd` (montato da `innesti/sala/60_rapide_innesto.tscn`): la porta tiepida in L1 con la riga d'oro, l'uscita in T, la paratia che
  mura F2, i due fogli; carica nel thread dal checkpoint 70, costruisce un pezzo a fotogramma, libera la zona oltre C2. Per tornare alla 0.7.0:
  `attive = false` sul nodo. Nei test che riguardano solo il fiume: `Engine.set_meta(&"senza_rapide", true)`.
- `lampi_rapide.gd` (i due lampi di giorno; il terzo è nel nero, `giro_rapide.gd`), `lezione_orma.gd`, `scaglie_rapide.gd`, `tubo_rapide.gd`,
  `nastro_rapide.gd`.
- Le forme d'urto della roccia sono pronte in `assets/rapide/collisioni_rapide.scn` (le rifà `tools/rapide_roccia.sh`).
- Shader in `assets/rapide/shader/`: il cielo è una funzione sola, letta dalla tela e dal riflesso.
- Strumenti: `tools/rapide_roccia.sh` (rifà la roccia in 45 s), `tools/scatti_rapide.sh`, `tools/film_rapide.sh`, `tools/rapide_prova.sh`.

## Il momento prima e lo scatto della luce

La vacanza: per i primi quaranta secondi, finché si resta all'ingresso e sulla pedana, lei non c'è. Gola d'ingresso col riverbero d'oro e una fila di
orme piccole di sale, uccelli, lucine accese piano, il sole. Poi arriva la mano sullo scoglio e le lucine si spengono. Chi scende subito sugli scogli la
vede subito (la regola va mostrata prima del rischio): per lui la vacanza è più corta.

Chiusa la quarta pozza passano 3,4 secondi in cui tutto è troppo bello: il sole cresce della metà, le lucine si accendono una fila alla volta,
l'acqua si ferma e le fiammelle tornano intere, gli uccelli cantano giusti. Un tremito da lampadina. Poi la catena corre: le lucine muoiono in
quattro scatti, il sole è giù in mezzo secondo, tre secondi di nero e silenzio, con un lampo solo: il bambino è in piedi. «Riduci i lampi»: niente
tremito, e i lampi diventano un chiarore lento a meno di metà forza.

Dietro la tela ci sono due passerelle, larghe quanto lei, che si vedono solo nei lampi: il bambino ci sta in piedi. Al secondo lampo tira lui, buttato
indietro, le mani davanti al petto; al terzo è fermo con la catena rotta.

«Meno movimento sullo schermo» (Opzioni) vale anche qui: un giro in meno nel gorgo (14 gradi al secondo invece di 56), niente dondolio, il salto diventa
uno scivolo. Stessa durata, stesse mani, stesse battute.

## File d'altri toccati

- tecnici: `tools/blender/ambienti2_raccordo.py` (i vani delle due porte, il corrimano di F2 più corto) e `tappa7_arredo.py` (tolti i quattro
  oggetti davanti alle porte e la cassa sotto il foglio); la lampada rossa rc3 un metro più in là, era sopra la porta di T, coi loro gltf.
- risalita-fiume: `scripts/risalita/risalita_gioco.gd`, tre righe in `_serve`: finché non si è al bivio delle rapide il fiume non si carica.
- racconto: `assets_src/storia_disegni/genera_disegni.py` e `prepara_fogli.py` (i fogli R1 e R2).
- post-camera: `addons/grafica/lente/gradi.json` (due gradi). interfaccia: `menu_prova.gd`, `lingue/testi.csv`.
- test: `controllo_posizionamento.gd` (tre stati nuovi), `test_conti.gd`, `genera_partenze_prova.gd`, `test_strada.gd` (passa dalle rapide),
  `test_tappa7`, `test_tappe56`, `test_risalita_tardi`, `test_risalita_ripartenza_thread`, `percorri_risalita` (`senza_rapide`).

## Stato (25 dicembre)

- **Montata nella sala.** Provato senza schermo col giocatore vero: tutta la zona a piedi, da L1 a T, senza teletrasporti (`test_rapide_innesto.gd tutta`,
  114 s di fila; anche dentro `test_strada`); le sette ripartenze montate; caricamento, attesa e liberazione. Mentre si costruisce i fotogrammi stanno
  sui 30 ms o sotto (il peggiore visto: 38); mentre arrivano i file grossi ne restano tre da 50-70 ms.
- Test della zona: strada, scene, giro, ripartenze, ingresso, innesto, stupore.
- Posizionamento in quattro stati (inizio, notte, dopo il giro, montata nella sala): 0 casi aperti. All'ultimo giro due capi delle lucine erano nel vuoto (le palme sotto sono più basse): adesso ci sono due pali. Casi voluti, con
  la misura, in `tests/eccezioni_080/rapide.json` (le cinture cucite nei sedili; una cella sull'orlo della terrazza).
- Conti: 1,32 M triangoli, 263 disegni, 42,5 MB di texture, 14 shader; tetti in `bilanci/rapide.json`. Pacchetto: circa 21 MB in più
  (12 la roccia, 4-5 le sue collisioni, 2,8 i due fogli, 2 i fenicotteri).
- Rosa (tinta 300-350) nel tramonto: 0,01% nella cartolina e nella gola. Il rosa acceso è solo di lei: qui l'agnellino ha un materiale suo, sbiadito e senza luce (`peluche_sbiadito.gdshader`).
- Scatti: `docs/visione/scatti/rapide/foglio_correzioni.jpg` (secondo lampo, terzo lampo, mano), `ingresso_e_vacanza.jpg`, `foglio_stupore.jpg`
  (di prima delle correzioni).

- La gola di notte: un riverbero rosso del cratere, senza ombra (`jilly_gola`), perché mentre arriva l'onda si deve vedere dove si va (mediana 16-21
  negli scatti, era 4). Il resto della laguna di notte resta quasi nero, col vulcano come punto solo.

- Passate le rapide le due porte si richiudono a chiave; finché la zona non è caricata, dietro c'è un fondo nero e solido (prima, dalla porta di T
  rimasta aperta, si vedeva fuori dalla nave).

## Collaudo di post-camera (25 dicembre, `docs/griglia/cand_080/rapide.jpg` sul loro ramo)

| Trovato | Adesso |
|---|---|
| gommone rosso sospeso sopra i fenicotteri | arenato: cerca il posto più piano fuori dalla strada e ci si posa; il test ne misura l'appoggio in 24 punti |
| le due mani di lei una dentro l'altra alla fibbia | avambracci in linea con le mani, che convergono appena; sulla fibbia ci arrivano le punte. I due colpetti più lontani dagli occhi |
| a 14 s i polsi spezzati a 90 gradi | la catena ha un limite: mai più di 42 gradi fra avambraccio e mano (provato su tutto il tratto). Le braccia erano anche incrociate, ognuna dalla spalla sbagliata: scambiate. Lei sale di 38 cm, gomiti larghi, avambracci sopra la gomma e mai dentro. I colpetti cadono sopra la cinghia. Scatti: `foglio_mani.jpg` |
| «schegge bianche» nell'occhio | era il globo girato troppo, col retro in vista: solo negli scatti senza giocatore. Nel giro vero non supera i 17 gradi (test) |
| triangolo di cielo sopra la terrazza | il soffitto copre anche la galleria del nastro |
| terrazza e imbarco illeggibili | una lampadina calda sopra l'uscita, una torcia all'imbarco |
| scheggia nera a 30 s, mano destra sospesa a 12 s | era la fibbia, un foglietto piatto a un palmo dagli occhi: è piena e finisce in grembo; la mano è scesa di 3 cm sul bordo |
| paletti dei bracieri staccati di 1-2 cm | piantati per quattro centimetri |
| agnellino viola, piedi | materiale sbiadito; i piedi poggiano (`agn_v`) |

## Non fatto o non verificato

- Mai girata su una scheda vera, né vista in movimento: solo scatti fermi col renderer software e test senza schermo.
- I suoni sono quelli dell'audio (nastro degli uccelli, scatto e caduta del sole, cratere, onda, scaglie, fiato): nessuno li ha ascoltati nella zona.
- Le lucine e le liane che oscillano con la nave (atmosfera) non le ha viste nessuno.
- La testa aperta nell'ombra dell'agnellino non si distingue: si vede un'ombra lunga, sua, che arriva verso chi guarda.
- L'orma: la mano è in posa col comando delle braccia (palmo sulla pietra, dita intere), non con la clip `ripassa_orma`.
- Lei nel vulcano ha ancora le mani giunte: la posa nuova di jilly-corpo non era arrivata.
