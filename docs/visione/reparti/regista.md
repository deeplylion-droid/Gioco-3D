# Il Regista: ritmo, tensione, spaventi, durata

Reparto `regista`, 24 dicembre, sulla 0.6.1. (P) = provato con un prototipo di 200 partite simulate da 110 minuti; (S) = stimato. Tutti i numeri sono di partenza e stanno in un file di dati, non nel codice.

Dove trovare cosa: curva 3.0, sistema 3.1 e 3.2, morti e aiuti 3.3, 3.9 e 4, posto dello show 3.7, prove 3.10, dieci spaventi 3.11, catalogo 3.12.

## 1. Diagnosi
- **Il gioco non tace mai.** `addons/audio/audio.gd:952` lancia a caso gemiti, scricchiolii, tic, colpi e sirena attorno al giocatore: circa 460 rumori in 45 minuti, uno ogni 5,8 s. Il silenzio più lungo di un'intera partita dura in media 20 s (P, coi numeri del codice). Pioggia, vento e nave restano sempre al massimo (`:904`). Un rumore che c'è sempre non minaccia nessuno.
- **Il «silenzio vero» prima che lei esca non c'è.** `acqua_di_lei.gd:82` prevede mezzo secondo di silenzio, ma tace solo il canto. La pioggia resta, e nei 3,5 s dell'avviso c'è il 45% di probabilità che parta un rumore a caso (P). L'idea più bella della 0.4.0 si perde nel mix.
- **Dieci minuti vuoti.** Fra l'armadietto che sbatte (`interni.gd:482`) e la leva della sala pompe (minuto 10-17) non succede niente. In piscina il giocatore lavora per minuti a tre metri da lei, e il gioco non lo usa. In `sala_accesa_00` e `_03` la sala è una bella vetrina ferma.
- **La morte è un nastro.** Istanti e seme del glitch sono fissi (`jumpscare_glitch.gd:16` e `:34`): la seconda volta è già una replica. Peggio: chi cade nella torre legge per quasi tre secondi «[scena di morte provvisoria]» (`death_sequence.gd:48` e `:94`, causa `caduta` da `sala_torre.gd:645` e `player.gd:438`).
- **La caccia ha un battito solo.** Nel tunnel lei guadagna terreno per 15 s e poi carica per 2,5 s (`sala_sottomarino.gd:2192`): la stessa mossa 8-12 volte di fila (S).
- **Nessuno si accorge se ti perdi.** Il progresso non si misura e l'unico aiuto è il cartello dei tasti (`hud.gd:77`). Lo scarto fra 18 e 45 minuti è in gran parte smarrimento, non paura.
- **Il buio non è attesa, è nero.** In `tecnici_00`, `risalita_00` e `sottomarino_03` ci sono riquadri interi senza una sagoma. Dove non si intravede niente, spostare qualcosa non serve.
- **I bambini si vedono per caso.** Quello del corridoio del fiume compare solo a chi si ferma o torna indietro (GDD, 1° novembre).
- **Funziona e non si tocca:** la grammatica dell'acqua, gli oblò, il fischio nella sala al buio, SB1.

## 2. La visione
La nave scricchiola, gocciola, geme. Dopo mezz'ora non la senti più. Poi smette. E tu ti fermi con la lancia in mano, perché hai capito: quando la nave tace è perché qualcuno le ha fatto segno di stare zitta.

Un regista invisibile ti guarda giocare. Sa quante volte ti sei voltato, da quanto non corri, quando hai ricominciato a sentirti al sicuro. Toglie i rumori uno per uno, sposta una sedia mentre guardi altrove, aspetta. Dieci volte in due ore ti colpisce; tutte le altre la paura te la fai da solo. E quando muori non ti punisce: qualcuno ti rimette a posto e ti mette un cerotto.

**Correggo un pilastro: «mai due volte uguali» non vale per il pericolo.** Luce che arriva, canto che muore, silenzio, uscita: questa lingua resta identica dall'inizio alla fine, altrimenti imparare a leggere l'acqua non serve. Cambia il mondo intorno, non la grammatica di lei.

## 3. Interventi
### 3.0 La curva, minuto per minuto
Prima partita circa 110 minuti (95-125), circa 36 per chi sa le soluzioni (S). T = tensione voluta da 0 a 10. R riposo, A attesa, F finta, S scoperta, G regola (lei o lo squalo), C colpo (scene in 3.11).

| Minuti | Zona | Oggi | T | Regia |
|---|---|---|---|---|
| 0-1,5 | Risveglio, squalo | forte | 9→3 | Scena scritta, poi 40 s in cui non succede niente: il primo silenzio vero |
| 1,5-4 | Corridoio, spogliatoi | ok | 3→5 | S il primo disegno; A le docce si chiudono una alla volta, verso di te; F l'armadietto |
| 4-7 | Stanzino, lava-piedi, tornello | ok | 2→6 | R la gioia dello zaino, 60 s intoccabili; C1 «Le orme dentro le tue» |
| 7-13 | Sala, area bimbi, giocattoli | vuoto | 3→5 | S cartolina: cupola, vasca, lei, 6 s senza un suono. Poi solo piccole cose cambiate |
| 13-16 | Piscina a onde | vuoto | 5→8 | A sei sul fondo e lei ti dà la nuca; C2 «Si è girata» |
| 16-18 | Pozzo, camera delle onde | vuoto | 4→6 | R 30 s, poi attesa di soli suoni |
| 18-21,5 | Sala pompe | ok | 4→9 | R la gioia delle macchine; C3 «CAM 3»; leva, lampo, blackout, lezione. Poi 25 s senza un suono mentre te ne vai |
| 21,5-29,5 | Rapide | nuova | 5→8 | G la regola si impara; S le scarpe in fila; C4 «Ti avvicina il gommone»; l'agnellino ti tenta |
| 29,5-32,5 | Raccordo, corridoio del fiume | ok | 3→5 | R 45 s di scale e un disegno; l'agnellino nel muro; primo oblò |
| 32,5-38 | Fiume lento | ok | 2→8→4 | R il primo minuto è meraviglia; G lo squalo |
| 38-44,5 | Disegni falsi | nuova | 5→8 | Paranoia lenta, niente musica; C5 «I fogli che ti raggiungono» |
| 44,5-49,5 | Secondo oblò, infermeria | piatto | 5→2→4 | R il riposo più lungo; F la tenda: tutto prepara un colpo, dietro c'è l'orsetto col cerotto |
| 49,5-53,5 | Pozze | forte | 6→9 | G la mano e i tentacoli, il viso nella morte |
| 53,5-55 | Scala di servizio | piatto | 6→4 | C6 «Un passo in più»; terzo oblò, lei a testa in giù |
| 55-59 | Show: camerini | nuova | 2→5 | R luce calda; S il settimo letto |
| 59-65,5 | Show: teatro d'ombre, fossa | nuova | 3→9 | S i quattro quadri; C7 «Due ombre»; G da un faro all'altro |
| 65,5-72,5 | Show: vasca e casse | nuova | 5→9→6 | Per la prima volta comandi tu; l'agnellino stacca la spina; F l'applauso |
| 72,5-78,5 | Magazzino, tessera | nuova | 3→6 | R 45 s di bancali e silenzio; poi la caccia al contrario: insegui tu |
| 78,5-81,5 | Serranda, sala al buio, fossa | ok | 7→9 | C8 «Sei paia di piedi»; G il giro, il fischio, la fossa |
| 81,5-85,5 | Acquari, portone | piatto | 2→6→3 | R lei se n'è andata; C9 «L'occhio nella lente»; S il portone si apre: cartolina |
| 85,5-90,5 | Torre con gli scarichi | ok | 5→8 | Vertigine, lampo sulla balconata; G chi cade ha 5 s |
| 90,5-96 | Condotte | forte | 7→9 | G le tre vasche; SB1: 6 s in cui lei ti guarda e basta |
| 96-99,5 | Tunnel, prima metà | monotono | 8→9 | G caccia a battito variabile |
| 99,5-104,5 | Stazione | nuova | 9→1→6 | R 60 s senza un suono, il vuoto più grande del gioco; C10 «Bussa col tuo ritmo» |
| 104,5-108 | Tunnel, seconda metà | monotono | 9→10 | G il vertice: le lampade muoiono alle tue spalle |
| 108-110,5 | Portello, bambini, disegno | ok | 10→0 | Lo schianto, poi la tenerezza; nero |

Mai più di 15 minuti senza un riposo. I tratti lunghi senza colpi sono quelli dove comanda la regola: lo squalo, la vasca dello show, la caccia.
### 3.1 Il Regista (L, prima build)
- **Vive.** Arrivi in infermeria col cuore in gola: per due minuti non si muove niente, nemmeno la nave. Ti calmi, smetti di voltarti. Allora la sedia a rotelle è girata verso la porta da cui sei entrato. Chi corre dritto riceve prima qualcosa che lo fermi; chi si volta ogni tre passi non riceve niente, perché si sta già spaventando da solo.
- **Come.** `scripts/regia/mente_regista.gd` (RefCounted puro: `passo(dt, lettura)` restituisce ordini, si prova senza scena). `regista.gd`, autoload dopo `Audio`, legge il giocatore a 10 Hz ed esegue. `ZonaRegista` (Area3D: tensione voluta, colpo, famiglie), `PuntoRegista` (Marker3D), `PosaAlternativa` (le pose possibili di un oggetto). `scripts/game/vista.gd`: un solo «lo sta vedendo?» (cono della camera più 8° e tre raggi) al posto delle quattro copie in `Bambino`, `AcquaDiLei`, `ObloLei`, `LeiSbuca`. Dati in `assets/regia/curva.json` ed `eventi.json`.
- **Stati.** QUIETE → ATTESA (8-40 s: fondi −6 dB, la nave tace, al più due segni dalla stessa parte) → COLPO o FINTA → RESPIRO (almeno 90 s) → QUIETE. In più SILENZIO e COPIONE (comanda una scena scritta).
- **Chi comanda.** Scena scritta, poi regola di lei e dello squalo, poi Regista, poi nave. Il Regista non uccide, non tocca l'avviso di 3,5 s e tace finché `AcquaDiLei.fase` non è LONTANA o CALMA.
- **Paura P** (0-1, si dimezza in 25 s): voltarsi di 130° in 0,7 s +0,25; camminare all'indietro +0,15 al secondo; getto a vuoto +0,1; fermarsi di colpo dopo un evento +0,2. Se è alta, il silenzio si allunga e il colpo aspetta.
- **Noia N:** sale fra 60 e 180 s dall'ultimo evento, moltiplicata per (1 − P); +0,2 a chi corre dritto per 12 s o salta tre volte in 4 s. Se è alta, entro 20 s arriva un evento di una famiglia non ancora usata.
- **Smarrimento S:** secondi senza `Regista.progresso()` e senza zone nuove (griglia di 2 m). Se è alto arriva un aiuto (3.9), mai uno spavento.
- **Bilancio.** 10 colpi, 3 finte grandi, 22-31 eventi su 46 a partita: uno ogni 60-170 s di tempo libero, mai entro 90 s da un colpo né nei 40 s prima. Nel prototipo, con questa curva e questo catalogo: 27 eventi, colpi mai a meno di 195 s fra loro, vuoto più lungo 3 minuti e mezzo in media (oggi circa dieci), un evento su tre nuovo alla seconda partita (P). Silenzio vero: almeno 15 minuti in tutto.
- **Memoria e seme.** Un evento di forza 2 o 3 non torna nella stessa partita; mai la stessa famiglia (posa, suono, luce, sagoma, acqua, porta) due volte di fila; `user://regia_visti.json` fa preferire alla seconda partita quello che non si è visto. `seme_partita` è nuovo a ogni Nuova partita. Il nodo sta nel gruppo `persist`, che `GameState` salva già coi checkpoint (`game_state.gd:198` e `:241`). Dopo una morte: 45 s di grazia, e il colpo già preso diventa un'attesa senza colpo.
- **Costo.** GPU zero, CPU sotto 0,1 ms, memoria sotto 1 MB (S). **Rischio 3:** troppi eventi rovinano tutto; nel dubbio il Regista tace.
- **Prova.** `test_regista_mente.gd`: 200 semi per 110 minuti, zero ripetizioni, distanze rispettate, tensione entro 1,5 punti dalla curva. **Tocca:** i rumori a caso di oggi. **Indietro:** `Regista.attivo = false` rimette la 0.6.1.
### 3.2 Il silenzio vero, e la nave che parla solo quando rolla (S, prima build)
- **Vive.** Stai aspirando. Piove, gocciola, scricchiola. In un decimo di secondo non c'è più niente: né pioggia, né mare, né metallo. Senti la manica bagnata. Mezzo secondo. Poi l'acqua si apre.
- **Come.** `Audio.silenzio(secondi, db := -24.0)` abbassa il bus Ambiente in 0,15 s (la sfumatura di oggi in `_aggiorna_bus` si mangerebbe tutto il mezzo secondo) e blocca i rumori nuovi. Lo chiamano `AcquaDiLei` quando entra in SILENZIO, `SalaSottomarino.lei_carica` e il Regista. `eventi_casuali = false`: gemiti e scricchiolii cadono solo agli estremi del rollio, uno ogni 14-30 s, così il metallo ha una causa. Il silenzio da solo vuol dire che qualcuno ascolta; il pericolo resta luce, canto che muore, silenzio, in quest'ordine.
- **Costo** zero. **Rischio 1.** **Prova:** `test_silenzio.gd`, 200 uscite di lei: in SILENZIO nessun suono nuovo e Ambiente sotto −18 dB entro 0,2 s. **Tocca:** niente, realizza la scelta del 15 novembre. **Indietro:** due interruttori.
### 3.3 Morire senza repliche (M, prima build)
- **Vive.** La prima volta è com'è oggi: fauce, urlo, nero. La seconda dura 1,1 s. Dalla terza nello stesso punto lei non urla più: le braccia si chiudono, tutto si fa rosa, canta. Chi cade non legge più niente: acqua, buio, piedini che corrono.
- **Come.** Via la scritta provvisoria, subito. Seme e istanti del glitch dal Regista, urlo 3 dB più basso a ogni replica, una caduta vera di 1,4 s. Il nero dell'attesa (`game.gd:221`, «Caricamento…») diventa la sua ninna nanna. Mai più di 75 s da rifare: un checkpoint per ogni vasca, incrocio e fila di fari. I numeri dei checkpoint sono finiti (6, 7, 8, 9, 10: `game_state.gd:188` li confronta): si moltiplicano per 10 prima delle zone nuove, con `SAVE_VERSION` 2 che converte i salvataggi vecchi.
- **Costo** zero sulla scheda video. **Rischio 2** (salvataggi). **Prova:** `test_morte_breve.gd` esteso a dieci morti di fila; `test_ordini.gd`: ordini unici e crescenti lungo la strada, un salvataggio 0.6.1 riparte dal posto giusto. **Tocca:** il jumpscare A del 17 ottobre, intero solo la prima volta. **Indietro:** `morte_varia = false`.
### 3.4 Atto I: la bambola non sta ferma (M, prima build)
- **Vive.** Dopo lo squalo, per venti minuti nessuno ti attacca. Però il fischietto che hai visto non c'è più, l'orsacchiotto è sullo sdraio accanto a dove lavoravi, la paperella è sempre rivolta verso di te. E lei, che in piscina ti ha dato la nuca per tre minuti, quando alzi gli occhi sul pulsante ti sta guardando dal bordo.
- **Come.** Colpi 1, 2 e 3 ed eventi 1-19: nodi che ci sono già, mossi solo fuori vista. Per il colpo 2 basta girare il nodo `Vasca/Medusa` di 180° attorno al centro della vasca (z da 10,15 a 9,85), che è simmetrica: dal fondo della piscina il suo occhio sta 14-22° sopra l'orizzonte e il bordo della piscina 5-11°, quindi si vedono la testa e le mani (conti sulle quote di `sala_dati.json`).
- **Costo** GPU zero. **Rischio 2.** **Prova:** `test_fuori_vista.gd`, 2.000 camere a caso per ogni posa: nessun cambio mentre è inquadrata; ogni posa passa `controllo_posizionamento.gd` come stato a sé. **Tocca:** «prima delle pompe non succede niente» (14 ottobre): resta vero finché la guardi. **Indietro:** `attivo` su ogni evento.
### 3.5 I dieci colpi (L, i primi sei nella prima build)
- **Vive.** Dieci paure, dieci meccanismi diversi (3.11). In nessuna un volto salta addosso alla camera: quello resta alla morte, e così continua a valere.
- **Come.** Una scena `scenes/regia/colpo_NN.tscn` per ognuno, con `pronta()`, `parte()`, `pulisci()`; si prepara una zona prima con `RiscaldamentoShader` e parte solo se le condizioni ci sono, altrimenti si salta. Prima build: 1, 2, 3, 6, 8, 9, nelle zone che esistono; 4, 5, 7, 10 con le zone nuove.
- **Costo:** CAM 3 disegna 320x240 a 8 fotogrammi al secondo solo davanti al monitor (circa 1,5 ms ogni ottavo di secondo, S); il resto è vicino a zero. **Rischio 3.** **Prova:** `scatti_regia.gd` (prima, durante, dopo, dagli occhi del giocatore) e `test_colpi.gd` (parte, finisce, rimette a posto, regge morte e Continua). **Tocca:** «bocciato un altro spavento con lei» (25 ottobre), superato dal mandato. **Indietro:** un interruttore per colpo.
### 3.6 Il catalogo e il contratto di zona (L in due ondate, la prima nella prima build)
- **Vive.** Niente di quello che ti succede sembra un effetto: è sempre un oggetto che avevi già visto. La seconda partita è un'altra.
- **Come.** I 46 eventi di 3.12. Ogni zona nuova consegna: una `ZonaRegista`, almeno 6 `PuntoRegista`, l'elenco delle lampade sacrificabili, i segnali di progresso, una cartolina (6 s di silenzio alla prima entrata) e un angolo di riposo.
- **Costo:** 2-3 ore per evento (S); nessun materiale o luce nuova a gioco avviato. **Rischio 2.** **Prova:** due scatti per evento, prima e dopo, su un foglio per il collaudo. **Tocca:** gli arredi approvati, che restano come posa di partenza, e «nella stanza delle pozze non cambia niente» (15 novembre, evento 34). **Indietro:** si toglie la riga dal file.
### 3.7 Lo show: posto, perché, battute (regia M; la zona è di zone)
- **Dove.** Dopo le pozze e la scala di servizio, fra il corridoio C3 e il magazzino: minuti 55-72,5, il cuore del capitolo. Volume proposto x −46..−19, z 20,5..31, y 0..8, a ovest del magazzino (muro a x −18) e a nord delle rampe di servizio e della vasca dell'oblò (da z 31,2): libero secondo le costanti di `risalita_gioco.gd` e `ambienti2_raccordo.py`, da confermare con `sonda_spazi.gd`. Si entra dal primo tratto del magazzino, chiuso da una parete di scatoloni, e si esce dal retropalco oltre la parete: niente ritorni.
- **Perché.** (1) Lì ribalti la regola: chiamarla con la sigla fa effetto solo dopo tre quarti d'ora passati a scappare. (2) Dopo le pozze serve il riposo più caldo del gioco, e i camerini lo danno. (3) La storia dei bambini va vista prima della sala al buio: quando la serranda si alza, sai chi ti aspetta. (4) Memoria: fiume, disegni e infermeria si scaricano alla porta degli artisti, la sala grande non cresce. Subito dopo la sala pompe brucerebbe tutto prima che la regola sia imparata.
- **Vive.** 0-4 min, camerini: luce gialla, specchio a lampadine, mani di vinile di ricambio in ordine di misura. Nell'ultima stanza sei lettini fatti di giubbotti di salvataggio, ognuno con un peluche. Il settimo è lungo quanto te. 4-8,5: quattro quadri d'ombre da 25 s, poi il colpo 7. 8,5-10,5: la fossa dell'orchestra, da un faro all'altro. 10,5-17,5: due richiami con le casse; al secondo l'agnellino stacca la spina e la musica muore a metà della passerella.
- **Costo:** zona a richiesta, mai insieme al fiume; un faro con ombre alla volta. **Rischio 3.** **Prova:** `test_show_regia.gd` (i tempi delle battute col camminatore) e cinque cartoline. **Tocca:** risposte del 24 dicembre, tutte sì. **Indietro:** la porta degli artisti resta chiusa e la parete di scatoloni non c'è.
### 3.8 La caccia che cambia battito (M, seconda build)
- **Vive.** Smette di cantare, ti giri, spruzzi: come sempre. La volta dopo smette, e la sua luce ti affianca, gira e torna indietro. Poi, per dieci secondi, resta a otto metri e canta piano: aspetta che ti fermi.
- **Come.** In `SalaSottomarino` una mossa scelta quando riparte da RESPINTA: carica (com'è), doppia (torna dopo 4 s, una per metà tunnel), sotto (si immerge, la luce ti affianca e torna indietro: riemerge dietro a 18 m), veglia (8 m, 10 s, nessuna carica). Mai due uguali di fila; `avvicinamento` da 9 a 20 s; la finestra di 2,5 s e gli 8 m nei passaggi obbligati non cambiano. Nella seconda metà le lampade si spengono dietro di te. Condotte: `comparsa` ±30%.
- **Costo** zero. **Rischio 3** (test del tunnel). **Prova:** `test_tunnel_carica.gd` e `test_tunnel_attraversamenti.gd` verdi con `mossa_fissa`, più 200 fughe a semi diversi. **Tocca:** la carica ogni 15-20 s (15 novembre). **Indietro:** `mossa_fissa = CARICA`.
### 3.9 Aiuti che fanno parte della storia, e tre modi di giocare (M, seconda build)
- **Vive.** Giri a vuoto da un minuto. Una lampada dalla parte giusta esita due volte. Poi, su un tubo, una manina turchese ancora fresca. Se insisti, il bambino col cubo è lì, guarda la valvola, guarda te, scappa.
- **Come.** Sale con lo smarrimento: 75 s la nave (lampada e gocce verso la meta), 150 s il turchese (manina o pastello sul punto), 240 s il bambino (`BambinoSfuggita`), 360 s il gesto sull'HUD (`mostra_cartello`). Morti allo stesso checkpoint, senza dirlo: alla seconda avviso 4,2 s, alla terza un secondo in più per reagire, alla quarta lo specchio resta calmo 40 s. Tutto torna normale dopo due checkpoint senza morti.
- **Tre modi** (IT/EN): «Con la luce accesa», lei esce ma non ti prende (`letale = false` c'è già nelle vasche, nelle pozze, nella sala e nello squalo; da aggiungere a condotte e tunnel); «Al buio», di serie; «Da solo», niente aiuti e avviso 2,6 s.
- **Costo** zero. **Rischio 2.** **Prova:** `test_aiuti.gd`: giocatore finto fermo o in tondo in ogni enigma, i quattro gradini nell'ordine e mai con lei vicina. **Tocca:** niente. **Indietro:** `aiuti = false`.
### 3.10 Il banco di regia (M, prima build)
- **Vive.** L'autore apre F9, sceglie «Spaventi», ne prova dieci in dieci minuti invece di giocare due ore.
- **Come.** `Regista.prova(id)` porta sul posto e fa partire l'evento. Diario `user://regia_diario.csv` (tempo, zona, stato, T, P, N, S, evento), solo nelle prove. `tools/regia/curva.py` disegna curva voluta e curva vera; `strada_tempi.gd` lo scrive a ogni candidata.
- **In CI**, circa 6 minuti in tutto (S): mente, silenzio, fuori vista, ordini, colpi, aiuti, più `test_regista_checkpoint.gd` (visto, morte, Continua: niente si ripete, niente si perde).
- **Costo** zero nel gioco. **Rischio 1.** **Tocca:** il menu F9. **Indietro:** si toglie la voce.
### 3.11 I dieci spaventi
1. **Le orme dentro le tue** (minuto 6, tornello). Hai attraversato la vasca lava-piedi: lasci impronte bagnate. Il tornello è chiuso, devi voltarti a cercare il pulsante. Dentro ognuna delle tue orme ce n'è una più piccola, ancora lucida. Le ultime due sono a 60 cm dai tuoi talloni, a piedi uniti: si è fermato quando ti sei fermato tu. Nessun suono; dopo 4 s l'ultima doccia smette di gocciolare. *Scoperta muta.* Decal `impronta_dx/sx` lungo i passi di `Player.footstep`, posate solo fuori vista.
2. **Si è girata** (15, piscina). Per tre minuti lavori sul fondo e di lei vedi i capelli, di spalle. L'ultima acqua gorgoglia via, tutto tace. Dopo 2,5 s il lampeggiante giallo si accende sulla parete sud (`PiscinaOnde.pulsante_attivato`): alzi gli occhi. Tre metri dietro il pulsante, sopra il bordo, ci sono due mani e l'occhio. Non si muove, non si muoverà. Scendi nella botola con lei che ti guarda dal bordo: è l'ultima volta che la vedi ferma. *Trasformazione fuori vista.* Chiusa la botola torna al suo posto, così la scia di bava di `RitornoAlBuio` parte da dove deve.
3. **CAM 3** (19, sala pompe). Parte la seconda pompa e il monitor fa clic. Una stanza buia dall'alto, un uomo di spalle col giubbotto arancione e uno zaino: alzi la lancia, la alza. Sei tu l'omino dei disegni. Accanto a te un bambino con la testa a cubo tiene il tubo del tuo zaino. Ti volti: nessuno. Nell'angolo da cui ti riprende c'è una telecamera di carta, a pastello. Sul monitor il bambino saluta; neve. 9 s. *Lo sguardo di un altro.* SubViewport, sagoma e bambino su uno strato che vede solo quella camera.
4. **Ti avvicina il gommone** (27, rapide). Il prossimo gommone è troppo lontano. Canto, luce, silenzio: sei pronto a spruzzare. L'acqua si apre senza schizzi, esce solo la mano. Non cerca te: posa due dita sul gommone e lo spinge fino al tuo scoglio, piano, finché tocca. Resta aperta sul bordo, palmo in su, 4 s. Poi va giù. È l'unica strada, e devi salirci. *Gentilezza sbagliata.* È l'uscita dimostrativa della zona (`prima_volta_dimostrativa`): lì non prende.
5. **I fogli che ti raggiungono** (42, disegni falsi). Un foglio: questo corridoio, l'omino arancione di spalle, in fondo uno scarabocchio rosa. Cinque metri dopo, lo scarabocchio è a metà corridoio. Poi dietro di lui, con un occhio. Il quarto è bianco e bagnato. Un pastello rotola da dietro l'angolo e si ferma contro la tua scarpa. 25 s in tutto, nessuno. *Il racconto ti raggiunge.*
6. **Un passo in più** (54, scala di servizio). Sali sul grigliato e i tuoi passi rimbombano sotto. Ti fermi: ne fa uno in più. Riparti, ti fermi: due in più. La terza volta niente. 3 s. Il passo arriva da sopra, davanti a te. In cima, dietro l'oblò, lei è a testa in giù e guarda oltre la tua spalla. *Suono nello spazio.* Coda dei `footstep` ritardata di 0,42 s.
7. **Due ombre** (62, teatro). I burattini s'inchinano, il faro dietro il sipario si spegne, se ne accende uno alle tue spalle: sul telo c'è la tua ombra, enorme, con lo zaino. Alzi un braccio, lo alza. Dal basso ne sale un'altra, la campana, i capelli, e appoggia la testa sulla spalla della tua. Le accarezza i capelli. Tu non senti niente. Ti volti: è nella fossa, a cinque metri, la mano alzata, e guarda la tua ombra, non te. 2,5 s. Poi si accorge di te. *Ombra, tutta vera:* un faro e due modelli.
8. **Sei paia di piedi** (79, serranda). La tessera è verde, la serranda sale a 0,18 m/s. A 20 cm: dall'altra parte sei paia di piedi piccoli, bagnati, in fila, le punte verso di te. A 60 cm si inceppa. 1,2 s. Si girano tutti insieme. Quando riparte non c'è nessuno: sei file di impronte in sei direzioni e un disegno per terra. *Rivelazione dal basso.* I due modelli già in memoria, tagliati dalla serranda.
9. **L'occhio nella lente** (84, acquari). Lei si è tuffata, sei al sicuro. Aspiri il giallo, il livello scende e nella parte vuota il cilindro fa da lente: la sala capovolta, un punto rosa. Aspiri ancora, devi. Il punto è un occhio e riempie tutto il vetro, largo due metri. Sbatte la palpebra. Fai un passo di lato: niente; laggiù, sul bordo della piscina, una lucina rosa va sotto. *Scala e ottica.* L'occhio che c'è già, sul lato lontano del cilindro, nascosto dall'acqua opaca e spento oltre 35° dalla pedana.
10. **Bussa col tuo ritmo** (102, stazione). Sessanta secondi di silenzio assoluto. Aspiri la prima bocchetta: lunga, corta, lunga. Dal vetro: toc lungo, toc, toc lungo. Provi una corta; risponde corta. È un gioco, ed è contenta. Allora ti fermi e non fai niente. Dopo 6 s la risposta arriva dalla porta asciutta alle tue spalle. *Imitazione.* Durate da `WaterPack.suck_started/stopped`.
### 3.12 Il catalogo (46 eventi d'ambiente, forza 1-3)

| # | Zona | Cosa si vive | Innesco · durata · forza | Con cosa |
|---|---|---|---|---|
| 1 | Interni | Sul pannello dei fischietti un gancio è vuoto e il cordino dondola | zaino preso, pannello fuori vista 1 s · 5 s · 2 | fischietti dello stanzino, Tween (si paga al 38) |
| 2 | Interni | La radio: fruscio, tre note della sigla, clic | 25 s nello stanzino, di spalle · 4 s · 2 | radio, `crt_neve_loop`, `sigla_rovinata` |
| 3 | Interni | Qualcosa annusa la fessura della porta dove è scappato lo squalo | entro 2,5 m · 6 s · 3 | `porta_tagliafuoco`, `squalo_annusa` |
| 4 | Interni | Una doccia sola si riapre, calda, mentre esci | spalle alle docce · 6 s · 2 | `Interni._docce`, `Vapore` |
| 5 | Interni | L'armadietto che ha sbattuto è chiuso, con una manina bagnata | fuori vista 8 s · 2 | `armadietto_sbatte_anta`, manina delle sagome |
| 6 | Interni | La grata d'aerazione si chiude da dentro; zampette | entro 4 m · 4 s · 3 | `grata_aerazione`, `zampette_condotto` |
| 7 | Interni | I neon muoiono dietro di te e si fermano quando ti volti | oltre metà corridoio · 8 s · 3 | `Neon.spegni()`, mai l'ultimo |
| 8 | Sala | Un pallone rotola col rollio e si ferma a due passi da te | entro 8 m · 6 s · 2 | `ogg_pallone_spiaggia_*` |
| 9 | Sala | L'orsacchiotto grande siede sullo sdraio accanto a dove lavoravi | fuori vista 10 s · 2 | `ogg_orsacchiotto_grande`, lettini |
| 10 | Sala | La paperella gigante è sempre rivolta a te | fuori vista, 30° per volta · 1 | `ogg_paperella_gigante_0/1` |
| 11 | Sala | La sigla riparte da sola, più lenta, e muore sulla nota sbagliata | 40-90 s dopo il pulsante, oltre 10 m · 7 s · 3 | `Audio.suona_sigla` |
| 12 | Sala | Il secchio gigante si inclina di 8° e versa un filo d'acqua dov'eri prima | area bimbi · 6 s · 2 | `sala_secchio_gigante`, `secchio_ribalta` |
| 13 | Sala | Lampo: un bambino in cima allo scivolo; lampo: a metà; lampo: nessuno | guardi la struttura · 4 s · 3 | `Tempesta.lampo_ora`, `KidSighting` |
| 14 | Sala | Un'onda copre la cupola: quattro secondi di luce verde, sott'acqua | tempesta · 4 s · 3 | `vetro_cupola.gdshader`, uniform `onda` nuovo |
| 15 | Sala | La vasca d'arrivo respira: tre centimetri su, tre giù, due volte | entro 6 m · 8 s · 2 | `WaterTank.fill`, `add_impulse` |
| 16 | Piscina | Il lampione esita; dopo, una mano di lei è dieci centimetri più in là | solo prima del colpo 2 · 0,7 s · 3 | `Vasca/Sfarfallio`, variante di posa |
| 17 | Onde | Una pala ferma da anni fa mezza corsa; aria in faccia | fra le nicchie 1 e 2 · 5 s · 3 | `PALA_1..3`, `ARIA_bocchetta_*` |
| 18 | Onde | Qualcosa corre nel tubo, ti sorpassa, si ferma sopra la porta | metà tunnel · 4 s · 3 | `zampette_condotto`, sorgente mobile |
| 19 | Pompe | Una colonna di bolle nella vasca nera, che smette quando guardi | dopo la prima pompa · 3 s · 2 | `fossa_ribolle_loop`, `splash` |
| 20 | Rapide | Otto ciabattine in fila, punte all'acqua; dallo scoglio dopo, punte verso di te | fuori vista 3 s · 3 | `ciabatta.glb` in MultiMesh |
| 21 | Rapide | La luce rosa passa sotto il tuo gommone, rallenta, prosegue | fermo sul gommone · 7 s · 3 | `AcquaDiLei.percorri` |
| 22 | Rapide | Un pastello turchese rotola giù dal buio: il prossimo scoglio è segnato | smarrito 75 s · 3 s · 1 | `pastello.glb` |
| 23 | Raccordo | La macchia umida sotto l'oblò ha preso la forma di una mano | fuori vista 10 s · 3 | decal del corridoio del fiume |
| 24 | Fiume | L'altoparlante fa clic, respira quattro secondi, si chiude | fra le pile · 5 s · 3 | `altoparlante.glb`, `lei_tunnel_fiato_loop` filtrato |
| 25 | Fiume | Il pappagallo di vetroresina gracchia due note della sigla | a 4 m · 3 s · 3 | `pappagallo.glb`, `sigla_rovinata` |
| 26 | Fiume | Uno scatolone cade in acqua dietro di te: onde, nient'altro | fra due attacchi · 4 s · 2 | scatoloni, `splash` |
| 27 | Disegni | Un foglio bagnato si stacca e schiaffeggia il pavimento | spalle al foglio · 1 s · 2 | fogli della zona |
| 28 | Disegni | Cerchi nell'acqua ti vengono incontro da dietro l'angolo; nessuno | incrocio 2 o 3 · 6 s · 3 | `add_impulse` |
| 29 | Disegni | Una risatina bagnata nel tubo, poi lo strappo del nastro | strada sbagliata · 3 s · 3 | suono nuovo |
| 30 | Infermeria | La sedia a rotelle è girata verso la porta da cui sei entrato | fuori vista 8 s · 2 | `sedia_rotelle_N.glb` |
| 31 | Infermeria | La tenda scorre di 40 cm: dietro c'è l'orsetto con un cerotto (finta grande) | 90 s nella stanza · 3 s · 3 | `tenda_binario_B`, `orsetto_N` |
| 32 | Infermeria | Il cavallo a dondolo va col rollio e si ferma quando lo guardi | col rollio · 2 | `cavallo_dondolo_N` |
| 33 | Infermeria | Il negatoscopio sfarfalla: per un colpo, una manina dal lato di dietro | lastra appoggiata · 0,4 s · 3 | `Negatoscopio` |
| 34 | Pozze | Tutte le pozze fanno cerchi insieme, dal centro in fuori | prima del primo colore · 3 s · 3 | `add_impulse` |
| 35 | Show | Le lampadine dello specchio si accendono una a una fino a te; l'ultima scoppia | camerino 1 · 5 s · 3 | zona show |
| 36 | Show | La testa di ricambio ha la palpebra chiusa; quando esci è aperta | fuori vista · 3 | viso di lei, `medusa_palpebre` |
| 37 | Show | Due mani bagnate applaudono, poi dieci; le mascotte in platea ora guardano te (finta grande) | finita la vasca · 8 s · 3 | statue, gonfiabili, suono nuovo |
| 38 | Sala buia | Il fischietto che mancava suona nel buio | c'è già, `LeiSalaAlBuio._fischio` · 3 | paga il numero 1 |
| 39 | Sala buia | La scia di bava è più lunga di due metri e punta verso di te | fuori vista 6 s · 3 | `BavaRosa.punti` |
| 40 | Magazzino | La balena sgonfia si gonfia, sorride, crolla | fra i bancali · 9 s · 3 | gonfiabili del magazzino |
| 41 | Magazzino | Due file più in là qualcuno strappa piano un nastro adesivo; tace quando ti fermi | in cammino fra i bancali · 5 s · 2 | suono nuovo, sorgente dietro le pile |
| 42 | Magazzino | La chiazza rosa è lana su uno scatolone: l'agnellino è dietro di te, e si ferma quando ti fermi | fine labirinto · 4 s · 3 | agnello fluo B, `Bambino` OSSERVA |
| 43 | Torre | Qualcuno scende nello scivolo dopo di te; dalla bocca esce solo acqua | 5 s dopo l'arrivo · 4 s · 3 | `scivolo_loop`, `atterraggio_scivolo` |
| 44 | Torre | Un secchiello legato a una corda sale da solo, cigolando, e si ferma alla tua altezza | fermo su una pedana · 6 s · 2 | `secchiello.glb`, corda del tunnel |
| 45 | Condotte | Il lenzuolo gigante si gonfia: un viso e due mani piccole da dietro | vasca 2 · 5 s · 3 | `stendardi.glb`, vertex shader nuovo |
| 46 | Tunnel | Dopo la stazione i pesci di vetroresina sono girati dall'altra parte: scappano | alla riapertura · 3 | `pesce_vetroresina.glb` |

## 4. L'idea che nessuno si aspetta: «Ti rimette a posto»
**In questo gioco non si muore. Lei ti prende, ti stringe, e poi ti riporta dov'eri.** È la cosa più affettuosa che possa farti, e la più spaventosa.

- **La prima volta.** Urlo, fauce, nero. Nel nero, dove oggi c'è «Caricamento…», lei canticchia la sigla a un palmo dal tuo orecchio; uno strappo di cerotto; piedini che corrono via. Riapri gli occhi da terra, 1,2 s. Una scia di bava va dall'acqua fin dove comincia l'asciutto; da lì in poi solo impronte piccole, fino a te. Sul dorso del guanto c'è un cerotto con un pesce disegnato a pastello.
- **Più muori, più è dolce.** Seconda presa 1,1 s. Dalla terza non urla, canta. Dalla quarta ti lascia passare. Le attese non si allungano mai: il risveglio da terra c'è solo la prima volta a ogni checkpoint.
- **Nessuno lo spiega.** In infermeria la scatola di quei cerotti è aperta: ne mancano quanti ne hai sul guanto. Al teatro l'ultimo quadro sei tu: l'omino arancione viene abbracciato e rimesso all'inizio tante volte quante è successo davvero. Nel disegno finale ha i tuoi cerotti. Nel riepilogo, al posto di «Morti: 7», sette cerotti.
- **Sull'ottavo** c'è disegnato il suo occhio. Ogni tanto, quando non guardi, è chiuso. **Chi non muore mai** finisce col guanto bianco, e nell'ultimo disegno lei è l'unica che non sorride: non ti ha mai avuto.
- **Come.** `GameState.morti_totali` c'è e si salva già. Otto quadratini curvi sullo strato della lancia, un atlante da 1024 fatto con `assets_src/scarabocchi/pastello.py`; `BavaRosa` e decal `impronta_*` dal punto d'acqua più vicino al checkpoint (oltre 12 m solo le impronte); canto mentre lavora `Game.aspetta_caricamenti`; versione corta di `Interni._risveglio_semplice`; disegno finale composto in un SubViewport.
- **Quando:** nella prima build insieme a 3.3 (nero, risveglio, scia, cerotti sul guanto, scatola, riepilogo, disegno finale); il quadro a teatro arriva con lo show.
- **Costo:** M, 3-4 giorni-squadra, circa 2 MB, GPU nulla, rischio 2. **Prova:** `test_cerotti.gd` con 0, 1, 3, 8 e 12 morti, Continua compreso; scatti di guanto, scatola e disegno. **Indietro:** `cerotti = false`.
- **La frase per Steam:** «Quando muori, lei ti rimette a letto.»

## 5. Asset nuovi
- **Sagoma del giocatore** di spalle, giubbotto arancione e zaino, circa 4.000 triangoli, senza volto; fermo, passo, girata: base Quaternius CC0 rifinita in Blender. Serve a CAM 3, all'ombra a teatro, ai riflessi.
- **Jilly:** la mano che spinge e resta aperta (3 s), la presa dolce (1 s), la variante di posa con una mano spostata: Blender, sullo scheletro che c'è.
- **Pastello, con lo script che c'è:** i quattro fogli del colpo 5, la telecamera di carta, gli otto cerotti, il disegno finale senza sorriso, le manine turchesi.
- **Suoni, sintesi più Kenney CC0:** bussata sul vetro (3 lunghezze), cerotto strappato, ninna nanna da vicino (stessa gola del canto, 3 da 6 s), applauso bagnato, risatina bagnata, passo d'eco sul grigliato (posizionale: i passi di oggi non lo sono), nastro adesivo strappato piano (eventi 29 e 41), gonfiabile che si riempie.
- **Shader:** `onda` nel vetro della cupola, bozzo che cammina sul lenzuolo.

## 6. Cosa serve dagli altri reparti
- **zone:** il contratto di 3.6 per ogni zona nuova; lo show nel posto di 3.7; niente zona senza cartolina e senza riposo.
- **apertura:** i 40 s dopo lo squalo vuoti e muti; la prima orma bagnata del giocatore entro il minuto 6.
- **luce:** lampade sacrificabili per zona, mai quelle della strada; un controluce sul bordo nord della vasca di lei (colpo 2) e sulla scala di servizio (colpo 6).
- **atmosfera:** un solo rollio con il segnale `estremo(lato)`; tempesta da 0 a 1 comandata dalla curva; la grande onda sulla cupola.
- **acqua:** `respira(ampiezza, secondi)` sulle vasche; superficie leggibile in calma, lei c'è, lei arriva.
- **materiali:** impronte bagnate del giocatore che si asciugano in 40 s (riserva di 24 decal). **post_camera:** risveglio da terra, rosa della presa dolce, niente tremolii, rispetto di «riduci lampi».
- **jilly_corpo:** mano che spinge, presa dolce, mani sul bordo nord senza compenetrazioni. **jilly_mente:** chiede il permesso con `Regista.chiedi(&"lei")` per tutto quello che non è regola; non esce durante un RESPIRO.
- **bambini_squalo:** al massimo dodici apparizioni in due ore, un terzo solo come ombra, schermo o piedi; sei paia di piedi che si girano insieme; l'agnellino che si ferma quando ti fermi.
- **audio:** `Audio.silenzio()`; legge `Regista.tensione` e lo stato; al massimo tre stinger in due ore.
- **mani:** guanto con otto posti per i cerotti; respiro del personaggio legato alla paura P.
- **meccaniche:** `Regista.progresso(id)` a ogni passo di enigma; mosse nuove del tunnel; durate di getto e aspirazione.
- **interfaccia e menu:** i tre modi, la pagina «Spaventi» in F9, via «Caricamento…» e la scritta provvisoria; i cerotti nel riepilogo e, dopo una partita finita, nel menu.
- **racconto:** il settimo letto, il quinto quadro del teatro, cosa c'è sul palmo aperto del colpo 4.
- **tecnica:** salvataggio versione 2 e ordini per 10 prima delle zone nuove; riscaldamento dei colpi; 6 minuti di CI.

## 7. Trappole
- **Riempire.** Se nel dubbio si aggiunge un evento, il Regista ha perso. Il valore predefinito è il silenzio.
- **Barare sulla regola.** Mai un'uscita senza avviso, mai un avviso accorciato per fare effetto, mai silenzio seguito da niente nell'acqua dove lei prende, salvo la mossa «sotto», dove la luce lo dice.
- **Toccare i segnali degli enigmi:** cartelli verdi, led, lampeggianti, forme sui colori, lampade della strada non si spengono e non sfarfallano mai per paura.
- **Muovere cose sotto gli occhi** o sulla strada, o cambiare collisioni: ogni posa alternativa passa il controllo di posizionamento come le altre.
- **Creare materiali, luci o modelli a gioco avviato:** uno scatto di 200 ms uccide lo spavento e lo annuncia.
- **Usare troppo lei e i bambini.** Lei intera si vede meno di quattro minuti in due ore prima della caccia; ogni apparizione in più ne indebolisce un'altra.
- **Spaventare chi legge, raccoglie o è in pausa:** Polaroid, album e tessera sono zona franca, più 10 s.
- **Far vedere la mano:** nessuna barra della paura, nessun messaggio di difficoltà abbassata.
- **Accorciare i silenzi perché «non succede niente».** È il pezzo più importante del reparto, e sarà il primo che qualcuno vorrà tagliare.
