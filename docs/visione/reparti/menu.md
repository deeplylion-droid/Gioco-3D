# Il menu del titolo: «Il vetro»

Reparto `menu`, 24 dicembre, sulla 0.6.1. (P) = provato nel motore coi modelli veri; (S) = stimato. Coordinate di schermo a 1280×720; i percorsi sono sotto `godot/`.

**Il prototipo gira:** `/tmp/claude-0/s/039842774802/scratchpad/menu_proto/`, da copiare in `labs/menu/` prima che la macchina si spenga. Foglio degli scatti: `foglio_menu.jpg`, nella stessa cartella. Sono scatti veri del motore, da guardare prima di leggere.

## 1. Diagnosi

- **È una vetrina, non una scena.** `scatti/titolo.jpg`: la statua ferma e mezzo schermo di nero piatto. In 40 s si muove solo la camera (`menu_principale.gd:423-440`). `MedusaStatue` sa pulsare, chiudere l'occhio e svegliarsi (`medusa_statue.gd:105`, `:118`, `:162`): il titolo non lo chiama mai.
- **L'acqua, il nostro vanto, qui non si vede.** È un piano con `water_murky` alto mezzo metro (`menu_sfondo.gd:252-266`), e la camera guarda in su: è fuori quadro dal primo secondo. L'addon sa fare la vista da sotto, la finestra di luce, la luce immersa, le gocce sull'obiettivo. Nel menu non c'è niente di tutto questo.
- **La tempesta è un temporizzatore.** Un lampo a caso ogni 8-16 s (`menu_principale.tscn:68`) illumina sempre la stessa torre vuota. I fulmini non rivelano niente.
- **Nessuno guarda nessuno.** L'unica cosa che il menu sa di te è se hai un salvataggio (`menu_principale.gd:516`). Dopo venti morti è identico. La fine del capitolo non viene nemmeno scritta su disco (`sala_principale.gd:1058`).
- **Tre neri e un caricamento prima di giocare.** Nero di 0,9 s, spot di 44,6 s, nero di 0,4 s, schermata di caricamento, nero di 0,7 s. E il caricamento comincia solo dopo lo spot (`caricamento.gd:72`): per 44 secondi il disco dorme.
- **I pannelli sono di un altro gioco.** Le opzioni sono grigie, con angoli tondi e accento azzurro; il file stesso si dichiara provvisorio (`menu_opzioni.gd:7`, `:348`). Uscire è una riga sola (`menu_principale.gd:347`).
- **Il logo è un adesivo.** Un rettangolo 2D che non prende i lampi, non si bagna, non oscilla con la nave.
- **Funziona e non si tocca:** logo, cupola, sagoma della torre, buio scelto dall'autore, navigazione con tastiera, mouse e joypad, F9, avvio sicuro.

## 2. La visione

Fra te e lei c'è un vetro. Sopra il pelo dell'acqua c'è una bambola di vinile, asciutta, con le mani giunte. Sotto il pelo qualcosa di rosa nuota al buio e la cerca.

Se non tocchi niente, l'acqua sale. Quando arriva alla bambola, il mare se la infila come un guanto: la luce le risale i tentacoli, la campana si accende, la palpebra scende e si rialza. L'occhio che fissava l'orizzonte adesso fissa te. Poi un lampo, e il piedistallo è vuoto. Poi qualcuno bussa al vetro.

Premi un tasto: l'acqua scende, lei è di nuovo al suo posto con le mani giunte. Gocciola.

Quando scegli «Nuova partita», il vetro si rompe.

**Le regole, che sono già quelle del gioco:** (1) stare fermi fa salire l'acqua, ogni tasto la pompa via: l'acqua è sua, tu hai la pompa; (2) asciutto è bambola, bagnato è lei; (3) il rosa sott'acqua è lei che ti cerca; (4) vetri e grate la fermano, finché sono interi; (5) il menu ricorda. **E una regola per noi:** le voci non aspettano mai lo spettacolo. Rispondono dal primo secondo, in ogni fase.

### Il copione dei primi 40 secondi (avvio normale, senza toccare niente)

| s | Si vede | Si sente |
|---|---|---|
| 0,0 | Nero. Siamo sott'acqua | Una pompa lenta, 54 battiti al minuto. La tempesta, lontana e ovattata |
| 0,5 | A destra sale una luce rosa. In controluce i tentacoli della bambola, dal basso, fermi come canne | Bollicine |
| 1,0 | **Le voci sono già al loro posto e rispondono** | |
| 1,2 | Lampo. Sopra di noi si accende il cerchio della superficie: dentro, piegata dalle onde, c'è lei intera sotto la cupola | |
| 1,9 | L'obiettivo rompe il pelo. L'acqua cola sul vetro per 2 s. Il logo si accende in due sfarfallii | Il suono si spalanca: pioggia, vento, catene |
| 2,6 | | Tuono, vicino |
| 3-6 | La camera galleggia e si posa: due terzi sopra, un terzo sotto, la linea dell'acqua a tre quarti dello schermo | Lo sciabordio contro il vetro |
| 6,5 | | Da un altoparlante della cupola parte la sigla, carillon stanco. Si ferma sempre prima dell'ultima nota (audio) |
| 8,0 | La luce rosa passa sotto le voci da destra a sinistra, illumina «Esci» da sotto, si ferma sotto la voce scelta | Un sibilo d'acqua spostata |
| 11,5 | Lampo lontano. Sulla torre, oltre il vetro, sei sagome piccole in fila | |
| 14,0 | Un colpo di mare. Pende tutto, acqua, logo, lampade, corde. **Lei no: resta a piombo.** Per il colpo la palpebra le cade a metà, come alle bambole vere, e torna su | Metallo che geme. *Toc* di vinile |
| 18,5 | Una goccia dalla cupola le cade sull'occhio e scende come una lacrima | *Plic* |
| 20,0 | L'acqua comincia a salire, 3 cm al secondo | |
| 23,0 | Lampo: sulla torre non c'è più nessuno | Tuono lungo |
| 31,0 | Sott'acqua la punta di un tentacolo si arriccia. Lo stesso tentacolo, sopra il pelo, è fermo | |
| 35,0 | La pupilla non guarda più l'orizzonte. Guarda la voce che hai scelto | |
| 38-40 | La luce rosa è ferma sotto il vetro, davanti a te | La pioggia si abbassa e restano sole le ultime note della sigla. Al posto della settima, **un colpo da sotto**. Due secondi dopo, dall'acqua, una voce ci prova e la sbaglia |

**Se resti fermo:** a 50 s l'acqua tocca la campana e la luce rosa si ferma sotto di lei. 53-58 s: le risale i tentacoli e si accende; la pioggia cala di 12 dB. A 59 s la palpebra si chiude, resta giù 0,6 s, si rialza piano: ti guarda. La camera sale con la marea, quindi è il suo viso che scende verso il tuo. A 75 s lampo e tuono insieme: **piedistallo vuoto**. Otto secondi in cui non succede niente. A 83 s mezzo viso e una mano sbucano dal bordo destro, a sessanta centimetri. A 90 s faccia e palmi sul vetro, immobile; poi la testa si piega a sinistra, in un gesto solo. A 97 s ci respira sopra e col dito disegna una faccina che sorride. Con un occhio solo. A 106 s bussa tre volte. Poi resta. **Nessun urlo, mai:** vuole solo compagnia.

### La mappa dei passaggi

| Da → a | Come si passa | Durata | Intanto |
|---|---|---|---|
| Accensione → titolo | la prima volta il rito (3.8), poi l'emersione | 8-20 s, poi 2 s | si preparano shader e pose |
| Titolo → Opzioni | fiato sul vetro: il pannello è condensa; chiudendo si schiarisce e lei ha cambiato posa | 0,25 / 0,5 s | |
| Titolo → Comandi | due mani piccole premono un foglio contro il vetro, dall'altra parte | 0,35 s | |
| Titolo → Polaroid | le foto trovate, attaccate col nastro dall'altra parte | 0,35 s | |
| Titolo → «Esci» col fuoco | la camera va sotto di 20 cm: per uscire devi guardare in acqua | 0,35 s | |
| Esci premuto | una mano si posa sul vetro e fa ciao come i bambini piccoli, chiudendo le dita due volte; le luci muoiono una alla volta, l'ultima è l'iride | al massimo 1,6 s; un secondo tasto chiude subito | `Game.esci()` parte al primo istante |
| Titolo → Nuova partita | colpo, crepa, silenzio, l'acqua entra, si affonda verso un televisore acceso sul fondo: è lo spot | 4,4 s; un tasto la porta a 1,4 | la sala si carica da qui |
| Spot → risveglio | l'occhio, il nero, il ronzio del tubo che continua nel buio del corridoio | nessun caricamento visibile se la sala è pronta | |
| Titolo → Continua | un angolo di cerotto si stacca, un'onda copre il vetro, si riemerge dove eri con le gocce sull'obiettivo | 1,4 s più il caricamento | dietro l'onda, la Polaroid che si sviluppa di `interfaccia` |
| Gioco → titolo | l'onda copre tutto per almeno dieci fotogrammi, poi si riemerge | 1,2 s | sotto l'onda `interfaccia` scatta la foto di dove hai smesso |
| Fine capitolo → titolo | l'alba (3.5) | | |

## 3. Interventi

### 3.1 Mezzo sopra, mezzo sotto: la marea (L, prima build)
- **Vive.** Accende il gioco e vede in un colpo solo tutta l'idea: sopra una statua innocua sotto la cupola, sotto gli stessi tentacoli che si muovono in una luce rosa. È la cartolina per Steam. In due minuti nota che la statua è più vicina, e non sa dire quando si è mossa: non si è mossa lei, è salita l'acqua.
- **Come.** In `menu_sfondo.gd` `_acqua()` lascia il posto a `_marea()`: un `WaterBody` vero (27×27 m, preset `stile_3_scura` con assorbimento 0,42 0,17 0,15 e torbidità 0,10) e un `UnderwaterEffect` figlio della camera. `underwater_post.gdshader` decide già punto per punto se il vetro è sotto il pelo. Manca una cosa sola, e l'ho aggiunta nel prototipo **(P)**: un parametro `distanza_vetro` (qui 0,65 m) nei due shader dell'acqua, circa 25 righe, spento di serie. Senza, un'onda di 2 cm farebbe saltare la linea di 208 pixel; così di 32. Più il menisco e la pendenza del rollio.
- **La camera è una funzione sola del livello** (FOV 42, sempre 2 cm sopra il pelo):

| Livello | Raggio, angolo | Mira, spostamento | L'occhio di lei | Il pelo tocca |
|---|---|---|---|---|
| 2,05 m, bassa | 6,9 m, -0,10 | 3,45, -1,75 | 867, 116 | metà tentacoli |
| 2,95 m, a 50 s | 6,0 m, -0,06 | 4,35, -1,45 | 858, 218 | la campana |
| 3,70 m, a 75 s | 5,2 m, 0 | 4,75, -1,25 | 858, 272 | la vita |

- **Rollio:** `Nave.angolo(t)` di atmosfera, lo stesso di tutto il gioco, con un colpo a 14 s. Pendono camera, pelo, logo e lampade; la statua gira al contrario e resta a piombo. **Logo:** stesso file e stesso posto (`LOGO_RETTANGOLO`), con uno shader 2D da smalto bagnato che prende il lampo e il rosa, colature, e pende con la nave come se fosse appeso.
- **Costo:** 2 ms in più a 1080p su RTX 3060 (S), meno di 10 MB: i modelli sono quelli di oggi. Preset basso: acqua a qualità 0, niente nebbia volumetrica; il bagliore rosa resta, perché lo calcola lo shader dell'acqua. **Rischio 3:** la compilazione degli shader all'emersione; per questo il primo mezzo secondo è nero e disegna già tutto.
- **Prova:** `scatti_menu_vetro.gd bassa,lampo,emersione,mezza,alta` (il prototipo è il suo seme). La linea dell'acqua fra 540 e 600 px per 10 s simulati.
- **Tocca:** lo sfondo A+B, con la camera che sale in 40 s e l'acqua quasi invisibile. Il «più buio» del 23 ottobre resta. **Indietro:** `messa_in_scena = false` in `menu_principale.tscn` ridà il titolo di oggi, identico.

### 3.2 La luce che cerca, la bambola che si riempie (L, prima build)
- **Vive.** Muove il mouse e sotto il pelo la luce rosa gli va dietro, un secondo in ritardo. Se lo strattona, la luce scatta e sbatte contro il vetro da sotto: *tonf*, due pixel di scossa. Se la lascia stare, la luce trova la bambola e ci entra. È tutta la storia del gioco in cinque secondi, e nessuno la spiega.
- **Come.** `menu_luce.gd`: una `WaterGlowLight` (rosa 1 0,32 0,62) 70 cm sotto il pelo, che va a 1,1 m/s verso il punto sotto il puntatore o sotto la voce col fuoco. Un secondo strato sui tentacoli accende le vene solo sotto la quota del pelo **(P)**; nella possessione quella quota sale di 0,9 m in 4 s, poi `luce_canali` della campana va da 0,4 a 3. `MorbidezzaLei` prende un'opzione `solo_in_acqua`: i punti sopra il pelo restano inchiodati alla posa. Occhio con `LookAtModifier3D` come in `MedusaAffacciata`, mai oltre 15°, sempre due secondi in ritardo su di te (jilly_mente).
- **Costo:** 0,2 ms GPU, 1 ms CPU (S). **Rischio 3.** **Prova:** scatti a 45, 56 e 60 s; test che sopra il pelo nessun osso si muova più di 1 mm.
- **Tocca:** la statua «ferma davvero» del titolo. **Indietro:** `possessione = false`.

### 3.3 Viene al vetro (L, prima build)
- **Vive.** È andato a rispondere al telefono. Torna, e lei è lì con la guancia schiacciata sullo schermo. Muove il mouse. Due secondi dopo l'occhio va dove era il mouse. Passa il mouse sulla condensa e la pulisce; prova a pulire la faccina e non va via: è dall'altra parte. Fa clic due volte. Dopo un secondo, dal vetro: *toc, toc*. Il secondo arriva tardi.
- **Come.** Non serve animare **(P)**: le pose contro un vetro ci sono già, fatte per gli oblò (`oblo_sbircia`, `oblo_schiacciata`, `oblo_capovolta` e i distacchi, in `medusa_inseguimento.res`; misure in `lei_oblo.gd`). Si usa **la stessa istanza** della statua, cambiata di posa e di materiali (`*_bagnata.tres`) durante il lampo, coi materiali già disegnati una volta nel nero iniziale: nessun secondo modello in memoria. Condensa e gocce sono quelle della Lente di post_camera; sopra, un solo shader, `vetro_menu.gdshader`, tiene faccina, crepa, manata e alghe **(P)**. La pulizia è una maschera di 320×180 aggiornata solo se ti muovi. Joypad: levetta destra pulisce, X bussa; tastiera: B.
- **Al primo tasto** la voce agisce subito; lei scivola giù in 1 s, il livello scende a 0,6 m/s col rumore della pompa, un lampo, ed è sul piedistallo. La faccina resta sul vetro, e al prossimo avvio se ne vede ancora l'ombra.
- **Costo:** 0,4 ms (S), 2 MB di texture. **Rischio 3:** non deve sembrare un blocco del gioco: le voci si attenuano al 60%, mai di più. **Prova:** scatti a 76, 84, 92 e 100 s; test: in ogni fase una voce premuta agisce entro un fotogramma.
- **Tocca:** niente di approvato. **Indietro:** `viene_al_vetro = false`. Nelle opzioni, scheda Immagine, «Menu tranquillo»: la marea non sale.

### 3.4 Il vetro si rompe: da «Nuova partita» al risveglio senza uno stacco (L, prima build)
- **Vive.** Clic. La luce rosa arriva di corsa, un palmo batte sul vetro. La crepa attraversa tutto, logo e scritte compresi. Un quarto di secondo di silenzio assoluto. Poi l'acqua entra **dalla sua parte alla tua**. Si affonda al buio, la bambola lassù si spegne. Sul fondo c'è un televisore acceso, schermo blu. Gli cadiamo dentro: «PLAY». È lo spot. Era l'unica cosa che la fermava, e l'hai tolta tu.
- **Come.** `passaggio_menu.gd` sotto la radice, come `Dissolvenza`. Colpo 0,25 s, crepa 0,35 (texture con la linea, l'istante d'arrivo e la direzione di ogni scheggia **(P)**), silenzio 0,25, acqua 0,7 (si alza solo `body_level` dello shader), discesa 2,2, taglio sul blu: lo spot comincia già con 1,1 s di blu pieno. Televisore: `hq_monitor_crt` dei tecnici con lo shader VHS dello spot.
- **Il caricamento sparisce.** `Game.carica_in_thread(SCENA_SALA)` parte alla crepa; `RiscaldamentoShader` lavora durante lo spot con 6 ms a fotogramma invece di 30. Se alla fine è pronto, `caricamento.gd` entra a schermo nero, senza mostrarsi. Se no, o se lo spot è saltato, si vede la schermata con Jilly. Al primo avvio la prova della qualità, fino a 6 s di nero (`qualita_automatica.gd:22`), resta coperta dal ronzio del tubo.
- **Costo:** 4-6 giorni, GPU nulla. **Rischio 4:** i caricamenti nel thread hanno già dato blocchi; un interruttore per caricare come oggi e un giro della Prova su Vulkan. **Prova:** foglio con 8 fotogrammi; `test_menu.gd`, `test_joypad_giro.gd` e `test_primo_ingresso.gd` verdi; secondi dal clic al primo passo, prima e dopo.
- **Tocca:** nero prima dello spot e schermata di caricamento sempre visibile; lo spot resta identico. **Indietro:** `passaggio = false`.

### 3.5 La memoria: le visite che si raccontano agli amici (L, metà nella prima build)
- **Vive.** Il vetro dice a che punto sei. Mai giocato: intero. Partita cominciata: la crepa c'è ancora, **tenuta insieme dai cerotti dei bambini, uno per ogni morte** (gli stessi del regista, coi disegnini). Finito il capitolo: il vetro non c'è più, restano le schegge negli angoli.
- **Le visite di stato** vincono sul caso e non si sommano fra loro:

| Quando | Che cosa trovi | Build |
|---|---|---|
| Sei morto | un cerotto nuovo, messo davanti a te da due mani piccole; al primo ritorno dopo una presa di lei, lei accarezza la crepa dall'altra parte | prima |
| Capitolo finito | **L'alba.** Ha smesso di piovere. Il piedistallo è vuoto. Sul bordo, di spalle, sei bambini coi piedi nell'acqua ferma, per mano. In mezzo un posto libero, col lumino da notte acceso. Se aspetti, il cubo ci batte sopra la mano due volte. La sigla finalmente finisce. Qui «Nuova partita» non rompe niente: la camera va a sedersi nel posto libero, le mani si stringono, e si affonda tutti insieme | prima |
| Fra le 0 e le 5 | **Dorme.** Palpebra chiusa, la campana respira. Qui stare fermi è sicuro. Se strattoni il mouse o corri fra le voci, apre l'occhio e tutto tace per 2 s | prima |
| Decima apertura | **La festa.** Ghirlande accese (lo strato C del 22 ottobre, già nel codice), cappellini, tutti girati verso di te; 12 s, poi un lampo e sono lampadine morte | seconda |
| Assente da 7 giorni (`assenza.gd`) | il vetro è verde di alghe; lo pulisci col mouse, e lei è già lì dietro | seconda |
| Dopo un'uscita | la sua manata ancora sul vetro; evapora in 20 s (si somma a tutto) | prima |
| 24 dicembre - 6 gennaio | una fila di lucine mezza rotta intorno a lei (si somma a tutto) | prima |
| Dopo una chiusura di colpo | la domanda dell'avvio sicuro, acqua ferma, nessun colpo | prima |

- **Le visite a caso**, solo se non c'è uno stato: normale 58%; di spalle, capelli e basta, e dopo un pannello è girata 10%; conta con le mani sull'occhio, e a ogni lampo sulla torre c'è un bambino in meno 9%; la pinna taglia l'acqua sotto le voci 8%; il cubo passa seduto su una ciambella e saluta 7%; blackout, solo il rosa 5%; «1997», dodici secondi di sole, logo nuovo e cupola pulita, poi il lampo 2%; emergi e lei è già al vetro 1%. Mai la stessa due volte di fila; i primi tre avvii sono fissi (rito, normale, normale).
- **Le reazioni:** strattone del mouse (oltre 2500 px/s) 35%, una ogni 45 s; bussare: risponde le prime tre volte, la quarta no, e venti secondi dopo arriva un colpo solo; ritorno alla finestra dopo 20 s: 30%, la trovi al vetro che scende.
- **Come.** `menu_regia.gd` (fasi, visite, tempi, estrazione con seme) e `menu_memoria.gd` (`user://menu.cfg`: aperture, ultima data, ultima uscita, visite già viste, capitolo finito scritto da `_fine_della_demo`). Cerotti da `morti_totali` del salvataggio. Bambini: i due modelli che ci sono, più quattro sagome, come nel finale. In F9 una riga «Visite del menu»: l'autore le prova tutte senza aspettare. Per i test: `--menu-fase`, `--menu-t`, `--menu-visita`, `--menu-ora`, `--menu-seme`.
- **Costo:** ogni visita da mezza giornata a 2 giorni; meno di 15 MB. **Rischio 2.** **Prova:** `test_menu_regia.gd`: 10.000 estrazioni entro l'1,5% dalle probabilità, uno scatto per visita. **Indietro:** `visite = false`.

### 3.6 Ogni voce cambia la stanza, ed «Esci» sta sott'acqua (M, prima build)
- **Vive.** «Opzioni» scalda il faro sul suo viso. «Comandi»: tre dita piccole spuntano dal bordo con l'angolo di un foglio. «Esci» è l'ultima voce, e la bagna l'acqua: quando la scegli vai sotto, il suono si chiude, i tentacoli sono lì che si muovono e la luce rosa si volta verso di te.
- **Come.** Ordine e posti fissi: Continua, Nuova partita, Polaroid (solo se ne hai), Opzioni, Comandi, da y 312, passo 52; **Esci sempre a 572**, anche quando le voci sono quattro. Lo stile delle voci è quello comune di `interfaccia` (scelta in oro, 10 px a destra, rosso su Esci): il colore lo mette la stanza, rosa sotto Continua e Nuova partita, turchese per Comandi e Polaroid, caldo per Opzioni. Sotto Continua, piccolo: «Infermeria · 41:20». Il tuffo ha 0,15 s di ritardo, così passare col mouse non dà fastidio; con «Oscillazione della camera» spenta è di 5 cm.
- **Leggibilità.** Sugli scatti del prototipo il contrasto delle voci non scende sotto 6,7:1, nemmeno nel lampo **(P)**. **Prova:** `test_menu_leggibile.gd` lo misura in ogni visita (almeno 4,5:1, 7:1 la voce col fuoco), anche a 1280×800 e 2560×1080; niente ondeggia più di 2 px; il fuoco cambia nello stesso fotogramma del tasto.
- **Costo:** nullo. **Rischio 2:** la mano che saluta è un pezzo nuovo (sezione 5). **Tocca:** la barra rossa e i posti delle voci. **Indietro:** `voci_vive = false`.

### 3.7 I pannelli di condensa (L, seconda build; lo stile delle Opzioni nella prima)
- **Vive.** Le opzioni sono scritte sul vetro appannato dal suo fiato, a sinistra. A destra la scena resta viva e **mostra quello che cambi**: tocchi i lampi e arriva un lampo, la nebbia e la vedi, il volume e senti la sigla. Dietro la condensa si intravede lei, sfocata. Quando chiudi, il vetro si schiarisce e non è più dove l'avevi lasciata.
- **Come.** Un solo materiale, sfocatura dello schermo più un velo freddo: contrasto alto senza rettangoli neri. `MenuOpzioni._crea_tema()` passa a `StileMenu`, pannello al 62% sinistro. Comandi: la griglia che c'è, su un foglio coi disegnini di `assets/ui/icone/`. Album: `AlbumPolaroid` che legge le foto da `GameState.salvataggio()`, perché al titolo la memoria è vuota. «Ricominciare da capo?» resta col fuoco su No: mentre ci pensi, i cerotti si alzano di un angolo. I tre modi di gioco del regista stanno qui, e ognuno accende o spegne la stanza.
- **Costo:** 0,3 ms solo a pannello aperto. **Rischio 2.** **Prova:** scatti di ogni scheda in italiano e inglese; `test_menu_schede.gd`. **Indietro:** il tema di oggi resta in `_crea_tema_neutro()`.

### 3.8 Il rito della prima accensione (S, prima build)
- **Vive.** La prima volta in assoluto. Nero, pioggia lontana. Appena, nel buio, sei bambini in piedi nell'acqua, girati verso di te. Una riga: **«Abbassa la luce finché non li vedi più.»** Abbassi. Spariscono uno alla volta. Confermi. «Bene. Sono ancora lì.» Poi il lampo.
- **Come.** `CalibrazioneLuminosita` con un'immagine sola: sei sagome a livelli sRGB esatti da 0,034 a 0,014, quindi sei tacche vere di taratura; gamma mai sotto 0,8. Frecce, rotella, croce e levetta. Una seconda riga avvisa dei lampi e li riduce, «Lampi: pieni · ridotti» (`riduci_lampi`), prima che ne arrivi uno. Chi conferma subito o non tocca niente per 25 s ha il valore di serie.
- **Attenzione, qui c'è un no dell'autore.** Il 7 novembre ha tolto la calibrazione al primo avvio («non mi piace, levala»). Questa è una scena, non quella schermata, ma va detto nelle note e fatto provare da F9. Chi ha già giocato non la vede. **Indietro:** `rito = false`, si parte dal titolo come oggi. **Costo:** 1 giorno. **Rischio 2.** **Prova:** scatti a gamma 1,35, 1,0 e 0,8: sei, circa tre, nessuno.

### 3.9 Il suono del vetro (M, prima build, con audio)
- **Vive.** A occhi chiusi sa se è sopra o sotto. La cosa più forte di tutto il menu è il silenzio di un quarto di secondo prima che l'acqua entri.
- **Come.** Sopra e sotto li fa già l'addon quando trova un `UnderwaterEffect`. Il copione al decimo di secondo è di audio (cap. 8), compreso il canto nascosto sotto la pioggia. Voci: gomma bagnata sul vetro al posto dei clic, e ogni voce sfiorata suona la nota dopo della sigla; la settima è muta. Solo la crepa supera i -14 LUFS, e la fa partire il giocatore. **Costo:** 1 MB. **Rischio 1.** **Prova:** spettrogramma dei primi 40 s e della rottura; il quarto di secondo sta sotto -55 dB. **Tocca:** la sigla pulita a tutto schermo dal primo istante. **Indietro:** `Audio.musica_titolo()` resta com'è.

**Ordine di lavoro.** (a) 3.1 con lo scatto «bassa»: se quella cartolina non stupisce ci si ferma lì e si rifà. (b) `menu_regia.gd` col suo test, senza grafica. (c) 3.2 e 3.3. (d) 3.4. (e) 3.6, 3.8, 3.9, le visite della prima build. In tutto circa 30 giorni-squadra (S), 22 per la prima build: due squadre in parallelo, una sull'acqua e su di lei (3.1-3.3), una su regia, passaggi e suono. **Se si deve tagliare**, nell'ordine: festa, alghe, 1997, il televisore sul fondo (si taglia dal nero d'acqua al blu). Mai la marea, la crepa, i cerotti, l'alba.

## 4. L'idea che nessuno si aspetta: qualcuno dietro di te

Lei è al vetro. L'occhio è largo mezzo schermo, e una cornea è uno specchio. Se guardi bene, ci vedi riflesso quello che vede lei: il vetro con le scritte del menu, piccole, e la voce scelta che si sposta **mentre la sposti tu**. Dietro, una stanza buia e una persona seduta davanti a uno schermo. Sei tu. Dietro di te una porta socchiusa, con la luce del corridoio.

Dopo dodici secondi la porta è aperta un palmo di più. Dopo venti, nella luce, c'è qualcuno. Piccolo. Ha la testa quadrata. Non fa niente. Alle tue spalle, in cuffia, scricchiola il pavimento.

Ti volti. Quando torni a guardare, lei sbatte la palpebra, e la porta è chiusa.

- **Come (P).** Tre piani veri davanti alla cornea (il vetro a 65 cm, tu a 45 cm dalla camera, la porta a 2,6 m), ognuno tagliato dal raggio riflesso: quando la testa si inclina i piani scorrono uno sull'altro e la stanza ha profondità. Cinque letture di texture, solo sui pixel dell'occhio. Due immagini da 1024×576. Lo scricchiolio è un suono binaurale già pronto.
- **Quante volte.** Sempre la seconda volta che lei viene al vetro, poi il 15%. Mai due volte nella stessa sessione, mai nel resto del gioco: l'idea si spende qui.
- **Niente dati veri:** nessuna webcam, nessun nome del computer, una sagoma qualunque. Lo si scrive anche nella pagina di Steam, perché qualcuno lo chiederà.
- **Costo** 2 giorni, 1 MB, GPU nulla. **Rischio 1.** **Prova:** scatto `occhio`, con e senza il bambino. **Indietro:** `riflesso = 0`.

## 5. Asset nuovi

| Che cosa | Da dove |
|---|---|
| Vetro: faccina, crepa, cerotti (4 colori, 8 disegni), manata, alghe | script in `assets_src/menu/`, numpy e pastello: già scritti per il prototipo |
| Riflesso: la tua sagoma, la porta, il bambino | render del modello vero più disegno procedurale |
| Logo: normali e maschera della ruggine | `assets_src/logo/logo_jilly.py`, che ha già i livelli separati |
| `mano_vetro.glb`: mano e avambraccio di Jilly, tre gesti (batte, si posa, fa ciao) | Blender, dalla mesh di `medusa.glb`; meno di 2 MB |
| Mani dei bambini coi fogli e i cerotti | render dal cubo, clip `porge_tiene`; da due a quattro immagini |
| Bambini seduti di spalle | posa nuova in Blender (`seduto_vuoto` è già nella lista di bambini_squalo) |
| Sei sagome sulla torre | sagome dal modello, una mesh sola |
| Suoni: vetro bagnato, crepa, ghiaccio, tre bussate, fiato, dito sul vetro, onda, ronzio del tubo, passo binaurale | sintesi come gli altri, più Kenney CC0 |

## 6. Che cosa mi serve dagli altri

- **acqua:** `distanza_vetro`, menisco e pendenza nell'addon (la differenza è pronta), l'acqua entrata dal vetro. **atmosfera:** `Nave.angolo(t)` col colpo a 14 s, una tempesta sola, l'alba senza vento. **tecnica:** la sala caricata durante lo spot, il titolo nel giro degli scatti.
- **apertura:** ricevere dal menu un nero col ronzio del tubo, il corridoio bagnato, le gocce sull'obiettivo; togliere il nero di 0,4 s in coda allo spot. **post_camera:** la Lente anche nel titolo, con la quota del pelo decisa da me.
- **jilly_corpo:** le pose degli oblò rifatte sul modello nuovo, la palpebra comandata da un numero, la mano. **jilly_mente:** lo sguardo in ritardo e la testa a sinistra, visti qui per la prima volta; la luce che insegue è quella di `AcquaDiLei`; bussare è il seme della stazione.
- **bambini_squalo:** cubo che siede, che batte la mano, che attacca un cerotto; il cubo sulla ciambella ormeggiata ai piedi della statua dopo il primo incontro. **regista:** cerotti, mazzo di carte comune, tre modi. **racconto:** via libera all'alba col settimo posto e alla faccina con un occhio.
- **audio:** il copione del cap. 8, la sigla tagliata prima del do, il coro dei sei per l'alba. **interfaccia:** tema e tinte delle voci, la Polaroid che si sviluppa, i nomi delle zone, `assenza.gd` per i sette giorni; io le do condensa e onda. **materiali:** lo smalto bagnato. **luce:** le quattro tinte della lingua dei colori in un file solo, il lumino per l'alba.
- **meccaniche, mani, zone:** niente.

## 7. Trappole

- **Bloccare le voci per far vedere la scena.** Mai: chi vuole giocare gioca. Nessuna voce si sposta sotto il puntatore, il mouse non si cattura e non si muove da solo.
- **Lo spavento urlato nel menu.** Stanca al secondo avvio, e a volume alto fa chiudere il gioco. Qui la paura è che lei è gentile.
- **Fingere un guasto:** finti errori, finestre che si muovono, gioco che finge di chiudersi. L'autore ha avuto crash veri, i giocatori penserebbero a quelli.
- **Il pelo letto sul piano vicino della camera:** salta a ogni onda. Serve il vetro a 65 cm.
- **Contare sul bagliore (glow):** è spento di serie (`impostazioni_grafiche.gd:59`). Il rosa deve venire dalla luce nell'acqua.
- **Due Jilly in memoria** per l'arrivo al vetro. Una basta, si cambia nel lampo.
- **Scritte nel mondo:** faccina, cerotti e foglio sono disegni. Le parole stanno solo nell'interfaccia.
- **Lampi fitti.** Mai più di tre al secondo, e con «Riduci i lampi» uno solo e lento.
- **Troppe visite insieme.** Una per avvio. La scena base deve bastare da sola: le altre valgono perché sono rare.
