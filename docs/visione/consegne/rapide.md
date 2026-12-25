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

Chiusa la quarta pozza passano 3,4 secondi in cui tutto è troppo bello: il sole cresce della metà, le lucine si accendono una fila alla volta,
l'acqua si ferma e le fiammelle tornano intere, gli uccelli cantano giusti. Un tremito da lampadina. Poi la catena corre: le lucine muoiono in
quattro scatti, il sole è giù in mezzo secondo, tre secondi di nero e silenzio, con un lampo solo: il bambino è in piedi. «Riduci i lampi»: niente
tremito, e i lampi diventano un chiarore lento a meno di metà forza.

## File d'altri toccati

- tecnici: `tools/blender/ambienti2_raccordo.py` (i vani delle due porte, il corrimano di F2 più corto) e `tappa7_arredo.py` (tolti i quattro
  oggetti davanti alle porte), coi loro gltf.
- risalita-fiume: `scripts/risalita/risalita_gioco.gd`, tre righe in `_serve`: finché non si è al bivio delle rapide il fiume non si carica.
- racconto: `assets_src/storia_disegni/genera_disegni.py` e `prepara_fogli.py` (i fogli R1 e R2).
- post-camera: `addons/grafica/lente/gradi.json` (due gradi). interfaccia: `menu_prova.gd`, `lingue/testi.csv`.
- test: `controllo_posizionamento.gd` (tre stati nuovi), `test_conti.gd`, `genera_partenze_prova.gd`, `test_strada.gd` (passa dalle rapide),
  `test_tappa7`, `test_tappe56`, `test_risalita_tardi`, `test_risalita_ripartenza_thread`, `percorri_risalita` (`senza_rapide`).

@@STATO@@
