# jilly-mente: decisioni e consegne

Branch `lavoro/jilly-mente`. Quello che è cambiato, come si spegne, che cosa manca.

| Pezzo | File | Come si torna indietro |
|---|---|---|
| L'acqua non mente (7) | `acqua_di_lei.gd` (`Bagliore`, `fai_brillare`) | `AcquaDiLei.acqua_brilla = false` |
| La mente e l'API (2) | `cervello_lei.gd`, `mente_lei.gd` (autoload `Lei`), `assets/lei/*.json` | `Lei.guida[zona] = false`; `Lei.attiva = false` |
| Il banco (9) | `tests/test_mente_lei.gd`, `user://diario_lei.csv` | |
| Il faro (1) | `luce_occhio.gd`, `assets/lei/iride_faro.png` | `LuceOcchio.faro = false` |
| Fuori bambola, dentro viva (3) | `pausa_bambola.gd`, `volto_lei.gd` | `MedusaAffacciata.bambola = 0` |
| Ti cerca (4) | `ti_cerca.gd`, `lei_sala_al_buio.gd`, il regalo in `lei_sbuca.gd` | `TiCerca.gioco = false`, `LeiSbuca.fa_regali = false` |
| Quando crede di essere sola (sez. 4) | `scena_sola.gd`, `assets/lei/scene_sole.json` | `Lei.cervello.scene_sole = false` |
| Le prese (5) | `ui/morte_lei.gd`, `death_sequence.gd` | `MorteLei.prese_nuove = false` |
| I ricordi (6) | `stato_lei.gd` | `ricordi_accesi[&"nome"] = false` |

`TiCerca` e `MorteLei` sono accesi nel gioco e spenti nei test e negli scatti, come il Regista: chi li vuole li accende.

## Per chi costruisce le zone

Le istruzioni sono in testa a `scripts/creature/mente_lei.gd`. In breve: `Lei.specchio(id, zona, acqua, marker, vicini, ripari)`
per ogni uscita, poi `Lei.guida[zona] = true`. Senza un riparo raggiungibile a passo normale nei 3,5 s dell'avviso lei non viene.

## Che cosa è provato, e come

- Il banco: 200 partite finte da 110 minuti, nessuna scorrettezza. Le zone del banco sono finte, tranne la sala.
- L'ombra e la regola coincidono in 348 palline su 360 (`tests/collaudo/vista_ombra.gd`); gli errori sono tutti dalla parte
  buona, accese ma non viste. È una scena di prova con la fila vera, non la sala.
- `test_ti_cerca`, `test_scene_sole`, `test_prese`, `test_ricordi`, `test_volto_lei`, `test_lei_api`, `test_mente_lei`.
- Scatti in `docs/visione/scatti/jilly-mente/`: le anteprime sono nella sala a pezzi, preset alto, in posa e con l'energia del
  faro di prima (38; adesso è 60, coerente con la regola ma non riguardata nella sala). Le prese e le scene da sola sono su un
  palco di prova (`scatti_lei_palco.gd`), preset basso: valgono per le pose, non per le luci.
- `foglio_acqua_pozze_prima_taratura.jpg`: il bagliore bruciava sul bianco. Dopo è stato abbassato (16 -> 9) e reso più rosa,
  ma non riguardato.

## 0.8.0, prima tappa (25 dicembre)

- **L'acqua parla:** `Lei` chiama `LinguaAcqua` a ogni cambio di segno; la calma si dice sempre, anche con l'avviso annullato
  (`test_lei_api`).
- **La morte col viso** (`morte_lei.gd`), coi gesti veri di jilly-corpo. La prima che uccide resta la fauce. Poi: ti ha visto
  la luce → *la pupilla*; le hai dato le spalle → *l'abbraccio*; ti hanno tradito i rumori → *il polso*: ti prende per lo
  stivale, due colpetti, alza il viso, ti porta giù. Nessuna lampada davanti a lei: si accende la campana. L'orizzonte non rolla.
- **«Ce l'hai»** (`ce_l_hai.gd`): il primissimo tocco non uccide. Vale solo dove esce intera, non nelle pozze.
- **La conta** (`conta_lei.gd`, `test_conta`): pronta per il deposito, senza la stanza. Impara: guarda per primo dove ti eri
  nascosto; se ci sei ancora fa cucù; la terza volta il riparo te lo porta via.
- **Ti imita all'oblò** (`lei_ti_rifa.gd`): accesa. Rifà i tuoi primi secondi di spalle, si volta, ti copia dal vivo con mezzo
  secondo di ritardo, e una volta sola lo fa prima di te.
- **La partita intera** (`tests/partita_intera.gd`, `assets/lei/incontri.json`, `tools/mente/grafico_tensione.py`,
  `docs/visione/scatti/jilly-mente/tensione.svg`): attenzione, solo rapide, fiume, pozze e acquari simulano la mente; altrove la
  linea ricopia la curva del regista. I secondi degli incontri sono stime mie: ogni squadra corregga la sua riga.

| Simulazione, 40 partite per tipo | attento | normale | rumoroso |
|---|---|---|---|
| secondi in cui la si vede, tutta la partita | 778 | 709 | 705 |
| prima dell'atto IV (tetto del canone: 240 s «intera») | 448 | 380 | 375 |
| volte in cui compare | 29 | 23 | 26 |
| attesa mediana fra due comparse (s) | 127 | 162 | 142 |
| respiri di almeno 45 s | 8 | 8 | 7 |

Che cosa dice: prima dell'atto IV la si vede troppo, e un quarto viene dallo show da solo (100 s stimati). La prima comparsa vera
arriva dopo circa 27 minuti (la bambola della sala non è contata). Fra il minuto 67 e l'82 ci sono quattro scene grosse di fila.

## 0.8.0, seconda tappa (25 dicembre)

| Che cosa | Dove | Come si torna indietro |
|---|---|---|
| I due modi di guardarti: fino all'ultima nota dello show il viso ti arriva 0,6 s dopo, da lì è già dove sei | `Lei.sguardo`, `Lei.ti_riconosce()` | `CURIOSA = 0` |
| La bambola dell'atto I: girata verso dov'eri, ferma finché la guardi | `Lei.sguardo` con l'umore BAMBOLA | togliere la riga in `sguardo` |
| Le rapide ascoltano: sull'asciutto viene solo se ti sente, sul bagnato la regola resta del posto | `Lei.mappa()`, `rapide_gioco.gd` | `Lei.guida[&"rapide"] = false` |
| Le quattro mosse del tunnel scelte da come scappi (solo la scelta: le mosse le monta il tunnel) | `occhio_fuga.gd`, `Lei.mossa_tunnel()` | `Lei.fuga.mossa_fissa = &"carica"` |
| La presa al polso scende con te, il viso resta sempre in quadro | `morte_lei.gd` | `MorteLei.prese_nuove = false` |
| All'oblò la sua luce indietreggia con lei: la copia dal vivo adesso si legge | `lei_ti_rifa.gd` | `LeiTiRifa.acceso = false` |

Scatti: `docs/visione/scatti/jilly-mente/presa_polso.jpg`, `copia_dal_vivo.jpg` (renderer software, preset basso il primo, palco di prova: valgono per
pose e tempi, non per le luci della nave). La luce della copia dopo lo scatto è scesa da 3,6 a 2,7: non riguardata.

**Non provato:** le rapide con la mente viste a schermo; i due sguardi visti a occhio; la bambola nella sala intera; «Ce l'hai» e le prese in una
partita vera; costi e preset alto. La conta aspetta la stanza del deposito.

## 0.8.0, terza tappa (25 dicembre)

| Che cosa | Dove | Come si torna indietro |
|---|---|---|
| Lei conta nel boccaporto del deposito quando riprendi la tessera; il riparo che ti porta via affonda; nel canyon nord smette | `conta_deposito.gd`, `conta_lei.gd` | `ContaDeposito.acceso = false` |
| L'atto I, a luci accese: 20 s di spalle vicino alla vasca e la ritrovi sul bordo a circa 2 m; se insisti 9 s ti tocca e ti lascia, una volta sola | `bambola_alle_spalle.gd`, `innesti/sala/45_mente_bambola.tscn` | `BambolaAlleSpalle.acceso = false` |
| `Vista` non scambia più per «in vista» una cosa larga che sta tutta alle spalle | `scripts/game/vista.gd` | |
| Le scene da sola sono al massimo due a partita (erano tre) | `SOLA_MASSIMO` | rimettere 3 |

Il blackout è al minuto 20, non al 12: per questo la bambola lavora a luci accese e non esce dalla sua vasca.

**Il ritmo** (banco, 120 partite finte; i secondi degli incontri sono stime): il canone conta solo lei *intera* prima dell'atto IV, meno di 240 s.
Giocatore normale 200 s, rumoroso 180 s, attento 260 s (20 oltre il tetto; il taglio delle scene da sola qui non pesa, il banco ne conosce due).
I numeri di oggi sono in `docs/visione/scatti/jilly-mente/tensione.svg` e si rifanno con `tests/partita_intera.gd`.

**La bambola nella sala vera** (preset basso e alto, `bambola_sala_vera.jpg`): voltata funziona. Il tocco si legge poco, si vedono soprattutto i
capelli: aspetta il finale nuovo di `abbraccia` (jilly-corpo), dove si sporge e ti guarda. Prima di voltarsi chiede al Regista.

**Seconda fuga** (`Lei.seconda_fuga()`): da montare nel tunnel. **`LeiAlVetro`** è da parte: «Bussa col tuo ritmo» l'ha montato il regista
(`colpo_bussa.gd`), non vanno insieme.

**Non provato:** la conta vista nella stanza vera solo in tre scatti fermi, prima di
accendere di più le mani (`conta_deposito.jpg`); dal covo al canyon ci sono 13 m, quindi si passa durante la prima conta finché i tecnici non
montano la leva del montacarichi.

## 0.8.0, quarta tappa (25 dicembre)

| Che cosa | Dove | Come si torna indietro |
|---|---|---|
| I rumori: `in_fila` (due dita sulla testa, ti raddrizza, scorre la fila, torna, chiude la palpebra) | `MorteLei._fila` | `Lei.presa_per` torna `&"polso"` |
| L'abbraccio e il tocco alle spalle finiscono col viso addosso, occhio aperto (4,2 s) | `MorteLei._abbraccio` | |
| Dalla seconda morte allo stesso punto anche la sua clip comincia a metà (prima ripartiva da zero e il viso non si vedeva) | `MorteLei.passo` | |
| Le tre sagome: ferma e scatta se l'hai appena sfidata (una per sfida), ragno se esce più in alto di te, si allunga se sei oltre 4 m; se no a turno. Mai la stessa due volte | `Lei.sagoma()` | far tornare -1 |
| Deposito: lei guarda la passerella, porta via il riparo alla seconda volta di fila, mai l'ultimo | `conta_deposito.gd` | `porta_via_dopo = 3` |

**La conta giocata coi comandi** (`tests/misura_conta.gd`): chi va calmo ci mette 42 s, due ricerche, scoperto una volta, mai preso. Chi va di
fretta arriva al montacarichi in 3,7 s senza nascondersi mai: aspetta nel canyon. Ai tecnici ho proposto l'argano da girare tenendo premuto.

**La mano contro il viso** (squadra mani) va d'accordo con `pupilla`: `presa_con_la_mano.jpg`. Le prese nuove: `prese_nuove.jpg`.

## 0.8.0, quinta tappa (25 dicembre): l'argano

L'argano si gira tenendo il tasto, 11 s in tutto (`Montacarichi.CHIAMATA`), a manovelle da un secondo. La cabina scende solo mentre si gira, se si
molla resta dov'è, e ci resta anche morendo. File dei tecnici, cambiati d'accordo col coordinatore: `argano_montacarichi.gd`, `montacarichi.gd`.

- **La prima conta del deposito dura 8 s, non 12** (dieci note lo stesso; `ContaDeposito.GIRI`): con 12 bastava per tutte le manovelle.
- **Quando lei tace tiene la catena:** la ruota trema e non gira. Chi tira ancora dopo 0,7 s perde il «fa finta di niente» (`MOLLA_ENTRO`).
- **Il rumore la attira:** la prima cosa che guarda è l'argano, e un rumore forte la fa voltare anche mentre cerca.
- **La sua mano arriva all'argano** (`PORTATA` 4,4 m; era 3,6 e l'argano sta a 4,1).
- **Il riparo lo porta via alla terza volta, non più alla seconda.** Il rosso in CI («dietro il riparo non trova nessuno») era il gioco, non la prova:
  alla seconda ricerca toglieva il riparo a chi stava rispettando la regola.

| Misura (`tests/misura_conta.gd`), dalla tessera al canyon | Tempo | Nascosto | Esito |
|---|---|---|---|
| Di fretta, si nasconde quando lei tace | 21 s | 1 volta | passa |
| Con calma | 25 s | 1 volta | passa |
| Ostinato, gira sempre | | mai | visto a 13,8 s, poi preso |

**Non provato:** mai guardato a schermo (la ruota, le mani che la tengono, la catena che trema). Il gioco non dice a parole che il tasto va tenuto.

## 0.8.0, sesta tappa (25 dicembre): il regalo alla fossa

- **Il regalo è acceso** (`LeiSbuca.fa_regali = true`, scena in `scripts/game/regalo_fossa.gd`). La Polaroid 9 sparisce da terra
  mentre non la guardi. Lei la posa sul bordo della vasca, la spinge verso di te con un dito, poi guarda da un'altra parte. La
  foto resta sul bordo e si raccoglie come le altre. Se le spari durante il dono la mano molla, la foto resta lì, e lei se ne va
  offesa senza prenderti. Scatti: `scatti/jilly-mente/regalo_fossa.jpg` (sala vera a pezzi, preset basso).
- La foto si muove solo col dito: distanza massima misurata fra polpastrello e foto 0,4 mm; i quattro angoli restano sul bordo.
- **L'oblò si aggancia sempre a «Lei ti rifà»**, anche con «Continua» e dopo una morte: lo fa `ObloLei` da solo.
- **L'anello accanto a «Gira l'argano»**: dice di tenere premuto, poi si riempie con la discesa della cabina
  (`scatti/jilly-mente/argano_anello.jpg`).
- `test_oblo_lei` era rosso: scriveva la fase del blackout senza il segnale, e lei restava «bambola», cioè ferma mentre la guardi.
  Nel gioco la fase cambia sempre col segnale; corretto il test.
- Prove: `test_regalo` (nuovo), `test_lei_ti_rifa`, `test_conta_deposito`, `test_oblo_lei`, `test_tappa8`, `test_ti_cerca`.
- **Non provato:** il regalo in una partita vera dall'inizio alla fine e col preset alto; le mani del giocatore sulla ruota
  dell'argano (nei test i gesti sono spenti).

## Che cosa manca per la 0.8.0

1. **Non fatto:** il controllo di posizionamento completo della sala. Interrotto: nello stato `ti_cerca` ha dato zero oggetti
   sospesi, il resto dei controlli non è arrivato in fondo.
2. **Non fatto:** prima e dopo dalla stessa inquadratura, la cartolina a 1920x1080, uno scatto col preset basso nella sala, le
   metriche del buio, il costo (draw call, luci, memoria), una partita vera col faro in movimento.
3. Il regalo alla fossa è provato e guardato a pezzi (sesta tappa): manca una partita vera. Se dà noia:
   `LeiSbuca.fa_regali = false`.
4. Le scene da sola oggi si vedono solo nella sala dopo la fossa: nessun'altra zona ha ancora la guida accesa.
5. «Ce l'hai», «In fila», «Fare il morto», «La fauce» del tunnel, e nella pupilla il riflesso del giocatore con la lancia.
6. Le clip di jilly-corpo, in ordine: affiora, si_copre, manata, offre; prova_sorriso, io_e_te, nasconde_dietro; prende_viso,
   tocca_segno, abbraccia; mette_in_fila, regge_a_galla, prova_nota, nanna; strappo, disegna_vetro, congeda. Finché mancano la
   posa è «affacciata» e i nomi delle clip sono già cercati dal codice.
7. L'intervento 8 (SB1, tunnel, stazione, portello), il resto dei ricordi e delle scene da sola, la voce F9.
8. Negli oblò la testa premuta contro il vetro tiene la pausa: da guardare da vicino, con il broncio.
