# La mente di Jilly: comportamenti, sensi, incontri, catture

Reparto `jilly_mente`, 24 dicembre 2026, sulla 0.6.1. Percorsi relativi a `godot/`. (M) misurato, (P) provato oggi con un programma sulle mesh vere della sala o con partite finte, (S) stimato. Taglie: S un file e un test; M due o tre file, o poche clip; L una zona o molte clip. Scritto dopo aver letto i reparti già consegnati: i nomi sono i loro (`SensoDiLei`, `Regista.chiedi`, `LuceDiLei`, `Corpo.presa`, `RegistroGesti`), e quello che hanno già scritto qui si cita e basta.

## 1. Diagnosi

Il motore della regola è buono e resta: avviso in tre tempi, una lei sola, mai con un bambino in vista, nastri morbidi. Manca qualcuno dentro. È il punto 7 dell'analisi del 15 novembre: «lei non ha un carattere».

1. **È sorda.** Passi, getto, aspirazione e colpi li ascolta solo l'audio (`addons/audio/audio.gd:1192`, `:1524`, `:1536`). Lei viene a tempo, ogni 14-26 s (`scripts/creature/acqua_di_lei.gd:115`), dal punto più vicino (`:404`). Correre o trattenere il fiato è lo stesso.
2. **Ti vede sempre, e non serve a niente.** L'occhio punta la camera anche al buio e dietro un muro (`scripts/environment/medusa_affacciata.gd:153`). Nascondersi non esiste.
3. **È un orologio.** Nelle condotte compare a 20, 1,5 e 4 s, ogni volta (`scripts/game/sala_inseguimento.gd:60`); nel tunnel 15 s di avvicinamento e 2,5 di carica (`sala_sottomarino.gd:2192`). Chi muore rivede la stessa scena.
4. **Non ricorda e non si parla.** Tutta la sua memoria è `static var dimostrate := {}` (`scripts/game/stato_lei.gd:7`). Otto file, 7.005 righe (M): sala, fossa, pozze, oblò, condotte, tunnel. Ognuno la reinventa, e infatti fa ovunque la stessa cosa: esce, incombe, prende o va via.
5. **Ha una faccia e non la usa.** `pupilla`, `vene` e `sorriso` li muove solo lo spot (`scripts/spot/jilly_spot.gd:136`). La palpebra ha dieci forme e si chiude solo se la spruzzi. In `docs/report/oblo_lei/foglio.jpg` ti saluta da cinque punti con lo stesso sguardo da vetrina; in `docs/report/mascotte/lei_inseguimento/2_incombe_3.0s.jpg` è dritta, simmetrica, al centro.
6. **Una morte sola, che non insegna niente.** Viso, glitch, urlo (`scripts/ui/death_sequence.gd:55`), con «Tieni premuto Spazio per saltare» sopra dal primo fotogramma (`docs/proposte/pozze_mano/a1_morte_presa.jpg`).
7. **Il segnale più importante non si vede.** In `docs/proposte/pozze_opaco/e2_luce_che_gira_da_lontano.jpg` il rosa accende le piastrelle del muro e nessuna pozza brilla: `WaterManager.register_underwater_light()` (`addons/acqua/scripts/water_manager.gd:198`) c'è, e per lei non lo chiama nessuno.

## 2. La visione

> Jilly non ti dà la caccia. Ti sta adottando. In quella nave ha cresciuto dei bambini, e tu sei arrivato per ultimo.
> Prima sta ferma, come una bambola in vetrina, e ti studia. Poi ti copia. Poi vuole giocare, e mette in fila i giocattoli perché tu trovi la strada. Se le spari in faccia non si arrabbia: resta lì con l'acqua che le cola dall'occhio, e smette di inclinare la testa. E quando capisce che te ne stai andando davvero, qualcosa alle tue spalle si strappa.
> Ma se stai zitto abbastanza a lungo da farle credere di essere sola, smette di recitare.

**Tre leggi, uguali dal primo minuto all'ultimo.**
1. **L'acqua non mente.** Senza la sua luce lei non esce. Se il pelo diventa uno specchio, sta per uscire.
2. **Testa sotto, ti sente. Occhio fuori, ti vede, e vede solo dove arriva la sua luce.** Due sensi, mai insieme, e due modi di sparire: fermo quando è sotto, in ombra quando è fuori. (La prima metà è già di infermeria_pozze: vale ovunque.)
3. **Se inclina la testa, gioca. Quando la tiene dritta, ha smesso.**

**Sui pilastri.** Al 3 metto il confine del regista: cambia la forma, mai la lingua. All'8: il viso si strappa tardi, nel tunnel, con le tue spalle voltate (unica eccezione i 0,3 s della «Visita» di infermeria_pozze). Se la fauce si apre a ogni morte, quando serve è già vecchia. **Un no al compito:** «un due tre stella» non lo faccio, è un gioco riconoscibile di Poppy Playtime, capitolo 2. Al suo posto nascondino con la luce: la torcia che il giocatore non ha ce l'ha lei, in faccia.

| Umore | Minuti | Il corpo | Che cosa vuole | Finisce quando |
|---|---|---|---|---|
| **Bambola** | 0-19 | immobile; se ti volti, guarda il punto dove eri due secondi prima e fa finta di niente | che ti avvicini | la leva della sala pompe |
| **Curiosa** | 19-44 | mezza fuori, testa a sinistra, ti copia | capire che cosa sei | ti ha toccato, e sei tornato |
| **Compagna** | 44-96 | gioca, riordina, conta, canta | che tu resti | dopo gli scivoli indica «ancora?», e non torni |
| **Delusa** | 96-98 | ferma, muta; la testa si raddrizza | che ti volti | le dai le spalle |
| **Cacciatrice** | 98-108 | liscia, svelta, la fauce | riprenderti | il portello |
| **Sola** | 108-110 | richiude il viso, una mano sul vetro | niente | nero |

## 3. Interventi, in ordine di importanza

### 1. Dove arriva la sua luce, ti vede · M · prima build
- **Cosa vivi.** Sala buia. A dodici metri un occhio sale dall'acqua e si accende: è un faro. Scorre piano. Una paperella che le galleggia davanti mette sul muro un'ombra alta sei metri; i lettini lontani, ombre alte come persone. Arriva al pallone dietro cui sei accucciato. Si ferma 0,8 s. Tu sei nero, la lancia è nera, e a venti centimetri dalla tua mano il pavimento è rosa. Passa oltre. Se invece ti tocca, il cerchio si stringe su di te in 0,35 s come un seguipersona. Nessuna scritta: lo sai.
- **Come.** `scripts/creature/luce_occhio.gd` (nuovo): `SpotLight3D` con ombra figlia di `MedusaAffacciata`, in `get_eye_position()`, girata con l'iride; `spot_angle` 48°, portata 26 m in sala e 14 altrove, `light_projector` col disegno della sua iride (512²), fuori dal VoxelGI. Quando ti trova: `pupilla` da 1,7 a 0,6, cono da 48 a 14°. `chiudi_occhio()` spegne anche il faro. `Lei.vede()`: tre raggi dall'occhio a viso, petto e stivali; visto vuol dire due liberi su tre, dentro il cono, per 0,35 s (ne basta uno se la lanterna è scoperta). In `medusa_affacciata.gd:153` lo sguardo punta `Lei.crede_sia_li`, non più la camera.
- **Dove.** Sala, magazzino, stazione, oblò (il vetro la ferma, lo sguardo no). Nelle pozze, sotto le grate e nella torre la testa resta sotto: lì conta solo l'udito, com'è scritto in «Mosca cieca».
- **Costo** (S) 0,6-0,8 ms, una mappa d'ombra al posto di quella della sua omni, mai insieme: il conto di `luce` non cambia. **Rischio 3:** regola e immagine devono dire la stessa cosa. **Prova.** `test_vista_ombra.gd`: 40 manichini bianchi in giro per la sala, uno scatto 320×180 dall'alto, la luminosità di ognuno contro `Lei.vede()`: d'accordo almeno 38 su 40. **Tocca** l'occhio che segue sempre il giocatore (24 ottobre). **Indietro:** `faro = false`.

### 2. La mente · L · il nucleo nella prima build
- **Cosa vivi.** Rapide. Atterri in una pozza: tonfo. Tre passi nell'acqua. Lontano il canto si ferma a metà nota. Due secondi. Un gorgoglio corre nel tubo sopra di te, ti supera, scende. Non si accende la pozza dove sei caduto. Si accende quella dove stai andando.
- **Come.** `scripts/creature/mente_lei.gd`, autoload `Lei`; dentro, una classe senza nodi, `passo(dt, lettura) -> Array[ordini]`, dieci volte al secondo. Stati: ALTROVE, ASCOLTA (attenzione 0,2), VIAGGIA (0,5), AVVISA (3,5 s), FUORI, poi GIOCA, SOLA o PRENDE, e VIA per 45 s.
- **L'attenzione** sta sopra la tabella di `SensoDiLei` e ne usa le due soglie. Insegue il richiamo pesato con la distanza lungo l'acqua (pieno fino a 4 m, zero a 16): sale in 4 s, scende in 8. Così un passo falso si perdona, un'abitudine no. La sigla da una cassa vale 1 ovunque arrivi l'acqua, sopra tutto il resto.

| (P) In 20 minuti viene | Attento | Normale | Rumoroso |
|---|---|---|---|
| lanterna coperta o spenta | 0,7 volte | 4,7 (una ogni 4 minuti) | 15,3 (ogni 78 s) |
| con 10 litri di luce scoperta | 1,3 | 11 (ogni 109 s) | 18,4 (ogni 65 s) |

- 300 partite per tipo, mai due arrivi a meno di 54 s. Chi tace da 3 minuti riceve una visita che non prende (5-6 in 20 minuti): **il silenzio ti salva, ma non la fa sparire dal gioco.**
- **La nave come la vede lei.** `assets/lei/specchi.json`, una sessantina di specchi d'acqua (25 sono le pozze): posto, tipo (INTERA, MANO, VETRO, SOLO LUCE), vicini in metri di tubo, grate. Viaggia a 6 m/s, mai meno di 1,5 s, e il gorgoglio corre davvero lungo il tubo (`Audio.viaggia`). Dove non c'è strada non arriva. `Lei.punto_luce` è dov'è davvero, dal primo istante, e `Lei.vicinanza`, da 0 a 1 anche da lontano, è la distanza su questo grafo: li leggono il cuore rosa di `luce`, la tanica, il segno sul polso di `mani`, `post_camera`.
- **Sembra furba perché sbaglia bene.** Va dove ha *sentito* l'ultimo rumore, non dove sei: un getto lontano la porta via. Due rumori in fila le danno una direzione, e allora ti precede. Controlla i due nascondigli più vicini, poi sospira e se ne va. Al massimo una volta su quattro finge: la luce si allontana, gira, e torna sotto di te. Anche la finta la vedi nell'acqua.
- **Le carte.** Ogni incontro non obbligato è una riga di `assets/lei/carte.json`: zona, umore, senso, gesto, durata, letale, pazienza (tre ninne nanne nel fiume, due sguardi nel magazzino, tre in sala). Una carta giocata non torna; dopo una morte torna cambiata; due di fila non hanno mai lo stesso senso né la stessa uscita. Per giocarle chiede `Regista.chiedi(&"lei")`; per la regola no. I corpi restano quelli (`AcquaDiLei`, `LeiSbuca`, `LeiPozze`, `ObloLei`, `SalaInseguimento`, `SalaSottomarino`) e ricevono quattro verbi, `vai`, `guarda`, `gesto`, `vattene`, più `ignora_bambini` per i soli passaggi di luce (tecnici_tessera).
- **Giusta.** Le promesse di `meccaniche` valgono tutte. In più l'ordine si annulla se entro l'avviso, a passo normale, non c'è un posto asciutto o in ombra da raggiungere (`LeiPozze.via_di_salvezza`, `lei_pozze.gd:673`, portata a tutte le zone), se hai le mani occupate, e nei 6 s dopo una ripartenza.
- **Costo** CPU sotto 0,05 ms (S). **Rischio 3.** **Prova:** intervento 9. **Tocca** i giri a tempo (15 novembre). **Indietro:** `Lei.guida[zona] = false`, e quella zona torna la 0.6.1. Prima sala al buio e pozze, poi gli oblò, poi il resto, una alla volta.

### 3. Fuori bambola, dentro viva · M · prima build
- **Cosa vivi.** È dietro l'oblò, a tre metri. Per due secondi non si muove niente, e stai ancora decidendo se è viva. Solo la pupilla fa un salto piccolo. Poi la testa si piega a sinistra, in un gesto solo, e i capelli arrivano mezzo secondo dopo. La palpebra scende piano. Resta chiusa. Risale.

| Il segno | I tempi | Vuol dire |
|---|---|---|
| Attesa | collo, testa e mani fermi 1,5-4 s; vivi solo pupilla (salti di 2-4°), campana e nastri | ti studia |
| Il gesto | 0,16 s, 10-18°, uno solo, poi ferma; i capelli ci mettono 0,5 s | ha deciso qualcosa |
| Testa a sinistra, 14° | finché gioca, sempre dallo stesso lato | gioca. Dritta: ha smesso |
| Palpebra lenta | giù 0,9 s, chiusa 0,4, su 0,9 | si fida; se resti fermo la rifà |
| Le mani | la sinistra 0,12 s dopo la destra | non è una macchina |
| Tutto fermo, pupilla compresa | 0,6 s | adesso |
| La voce (`jilly_voce.gd` di `audio`) | tre note in su; una che cala; niente | contenta; delusa; adesso |

- **Come.** Realizza la decisione di ottobre, «fuori bambola, dentro viva». `PausaBambola` (`SkeletonModifier3D` nuovo, dopo `SguardoTesta`, prima di `SguardoOcchio` e `MorbidezzaLei`) tiene la rotazione di collo, testa e mani e poi la porta alla posa viva in un gesto solo: le 36 animazioni che ci sono prendono le pause senza rifarne nessuna. (P, motore 4.7.2, su uno scheletro di prova e non ancora sul suo modello: testa ferma nel 95% dei fotogrammi contro l'8% della stessa animazione senza, nastri sempre in moto, 9 gesti in 30 s, 3 µs a fotogramma.) `VoltoLei` (nuovo, creato in `MedusaAffacciata._dopo_rebuild()`) muove pupilla, vene, `sorriso` e palpebra. Finché è bambola l'occhio segue il posto dov'eri due secondi prima, e si congela appena la inquadri.
- **Non deve sembrare un gioco che va a scatti.** L'autore vuole morbidi i nastri, il tuffo e la corsa: lì `quanto` vale 0. Mai due gesti in meno di 1,5 s, mai sulle braccia, mai mentre caccia. Così nel tunnel la differenza la senti prima di capirla: si è mossa liscia.
- **Costo** GPU zero, nessuna pipeline nuova. **Rischio 2.** **Prova.** `test_volto_lei.gd`: testa ferma almeno il 75% dei fotogrammi, nastri mai; foglio di 12 fotogrammi a 10 al secondo e un filmato di 8 s per l'autore, prima di metterlo ovunque. **Tocca** le pose approvate degli oblò: restano, cambia il tempo. **Indietro:** `quanto = 0`.

### 4. Ti cerca · L · prima build
Nel magazzino conta (tecnici_tessera). Nella sala viene a cercarti. Un gioco solo, in due stanze.

| s | Cosa vivi |
|---|---|
| 0 | La serranda è ferma dietro di te. Laggiù, sul bordo della fossa, una schiena: pettina con le dita la lana dell'agnellino e canticchia (bambini_squalo). Dura finché fai silenzio, o finché lui non ti vede e fischia |
| +1 | Smette a metà nota. Non si volta. Si copre l'occhio con tutte e due le mani e scivola sotto |
| +4 | Adesso vedi dove sei. I giocattoli grandi, che erano sparsi, stanno in fila dalla serranda alla fossa, uno ogni quattro metri. **Li ha riordinati perché tu trovassi la strada** |
| +8,5 | Scivola nella vasca grande, e la cupola si accende di rosa (`sala`, 4). La luce sceglie un lato. Specchio, e si spegne tutto. L'occhio sale a mezzo metro da terra e si accende: come il sole basso, allunga tutte le ombre |
| ×5 | **Sotto**, 2,4-3,2 s (3,5 pieni se sei a tiro): la cupola respira e vedi il prossimo riparo, la luce nell'acqua ti dice da che lato uscirà. Cambi giocattolo, piano, perché ti sente. **Fuori**, 5-7 s: il faro spazza, indugia su due nascondigli, poi la palpebra. Se esce da un altro lato le ombre girano, e tu giri con loro intorno alla paperella |

- **Se ti trova.** La prima volta tre note in su, e una manata sull'acqua: l'onda arriva sul pavimento e si porta via il giocattolo, due metri più in là. La seconda sale dal lato più vicino, e se sei sul bordo ti prende. La terza, o dopo 90 s, il faro si spegne: è andata avanti.
- **Come finisce, alla fossa.** *Non ti ha trovato:* canta due note verso l'angolo sbagliato, cucù. Aspetta. Un'altra volta, più piano; l'ultima cala. Quando arrivi è lì di spalle, i giocattoli piccoli in fila e un posto vuoto in mezzo. Posa la Polaroid sul bordo, la spinge con un dito, si tira indietro e guarda altrove, come si fa coi gatti. La prendi, e se ne va da sola: hai vinto senza sparare. *Ti ha trovato, o hai corso:* è già fuori e ti aspetta, il mare trattiene il fiato (`atmosfera`), e si passa col getto come oggi. *L'hai spruzzata mentre giocava:* resta immobile. L'acqua le cola dall'occhio. La testa si raddrizza. Una manata, e tutta la fila cade.
- **Come.** Stato `CERCA` in `LeiSalaAlBuio`, fra GIRO e FINITO, sulle quattro `Uscita` che ci sono; `LeiSbuca` riceve l'esito. Sette giocattoli, istanze di quattro mesh che la sala ha già (paperella, pallone, lettino sul fianco, orsacchiotto) alti da 0,95 a 1,5 m, con `ConvexPolygonShape3D`, posati col blackout in (x; z): −14,4; 15,7 · −16,6; 13,0 · −13,3; 12,2 · −17,6; 10,2 · −18,2; 7,2 · −18,2; 4,0 · −18,3; 0,9. Lungo la vasca restano liberi almeno 90 cm dal lato dell'acqua. Un'ottava, la paperella grande, galleggia a 2,5 m da dove lei esce: è quella dell'ombra da sei metri.
- **(P) sulle mesh vere della sala.** Oggi chi si accuccia ha in ombra il 4% del pavimento e 11,6 m scoperti di fila: non si potrebbe giocare. Coi sette giocattoli l'ombra è il 13-17% e il tratto scoperto più lungo 4,3-6,6 m, meno di 2 s a passo normale. Quando lei cambia lato si scopre dal 14 al 41% dei nascondigli, e basta spostarsi in media di mezzo metro. In 400 traversate finte per tipo: 40 s, cinque uscite; mai visto il 96% degli attenti, l'86% dei normali, il 50% dei distratti.
- **Costo** 70 mila triangoli (30 con le mesh leggere di `sala`), nessuna texture. Quattro clip (`si_copre`, `affiora`, `manata`, `offre`). **Rischio 3:** non capirlo. Il primo giro del faro si ferma sempre un metro prima di te, e il disegno dei «Sei paia di piedi» (regista) mostra l'omino dietro la paperella. **Prova.** `test_ti_cerca.gd` coi quattro giocatori finti; quattro scatti dall'alto, uno per uscita; posizionamento. **Tocca** il giro della luce e la fossa (15 novembre), il posto della Polaroid 9. **Indietro:** `gioco = false`.

### 5. La presa dice l'errore · L · le prime tre nella prima build
Muori in un modo diverso secondo come ti sei tradito: dopo tre morti la regola la sai, e nessuno te l'ha spiegata.

| Ti ha tradito | Presa | Al secondo |
|---|---|---|
| Niente: è la prima volta che ti tocca (dalle rapide in poi) | **«Ce l'hai»**, non uccide, 4,2 s | 0,0 la mano si chiude sullo stivale e il mondo tace. Fino a 1,4 niente: il tuo fiato. 1,4 due colpetti, come a chi dorme. 2,2 un dito sale, trova il segno sul tuo polso (`mani`) e lo segue puntino per puntino: si accendono. 3,2 tre note in su. Lascia, e la luce scappa nel tubo a 8 m/s. Adesso tocca a te |
| La sua luce | **«La pupilla»**, 2,8 s | 0,0 il faro si stringe, tutto rosa. 0,3 è a un metro; due mani ti tengono dritto il viso, piano. 1,2 la pupilla si allarga finché il nero è tutto quello che c'è, e dentro, piccolo, ci sei tu con la lancia alzata. 2,4 sbatte la palpebra. Buio |
| Le hai dato le spalle | **«L'abbraccio»**, 3,2 s | 0,0 due mani bagnate si chiudono sugli spallacci. 0,5 i piedi si staccano da terra. Ti dondola, due volte, a tempo. 1,8 la sua tempia contro la tua: un bordo d'iride a destra dello schermo. 2,6 l'acqua sale. L'ultima nota la finisce dentro il tuo orecchio |
| I tuoi rumori (boccaporti, scarichi, torre) | **«In fila»**, 3,8 s | 0,0 ti tira giù per lo zaino, acqua sulla lente. 0,8 sei seduto su un bordo che non conosci: a destra una paperella, a sinistra un orsetto. 1,9 due dita sulla testa: tac, dritta. 2,4 si allontana di un metro, guarda la fila, piega la testa. 3,2 torna e ti raddrizza ancora, di un niente. Adesso va bene. Buio |
| Sei in acqua | **«Fare il morto»**, 3,6 s | 0,0 non ti afferra: una mano aperta sotto la schiena ti tiene a galla. 0,4 vedi solo il soffitto e le lampade che scorrono, le orecchie sono sotto. 1,6 il suo viso, capovolto, entra dall'alto. 2,6 toglie la mano, piano, come si fa con chi ha imparato. 2,9 vai giù. Lei è ancora lì sopra, e aspetta di vederti nuotare |
| Stai scappando (tunnel) | **«La fauce»**, 2,6 s | 0,0 un nastro ti si chiude sul polso, preciso sul segno, e ti gira. 0,5 silenzio. 0,8 lo strappo, 0,35 s, dall'angolo dell'occhio. 1,2 l'urlo approvato. 2,3 glitch, solo adesso. Buio |

- Nelle pozze vale «La visita» (infermeria_pozze), nello show «Il bis» (show_vasca). Dalla seconda morte allo stesso punto 1,1 s, solo l'ultima immagine. L'invito a saltare compare se premi un tasto. Poi il regista «ti rimette a posto».
- **Come.** `scripts/ui/morte_lei.gd` (nuovo): una tabella di curve di camera, clip e suoni, scelta da `Lei.presa_per(causa)`, agganciata in `DeathSequence` e in `Corpo.presa()`. Cinque clip nuove; per «In fila» un angolo di bordo piastrellato a parte, 40 m più sotto, come il set della «Visita». Il mondo si zittisce con `Audio.silenzio()`.
- **Costo** quasi nullo, il set si carica solo per la presa. **Rischio 3:** compenetrazioni da vicino. **Prova.** `test_prese.gd`, otto fotogrammi per presa: camera ad almeno 35 cm dalla sua pelle, busto coperto in tutti (maschera di materiale, zero punti), tempi, comandi restituiti. **Tocca** il jumpscare del 17 ottobre, che resta intero solo nel tunnel. **Indietro:** `prese_nuove = false`.

### 6. La memoria che si vede · M · prima build (i primi tre ricordi)
- **Cosa vivi.** Terzo oblò. L'hai spruzzata tre volte mentre voleva giocare. Ti dà le spalle: capelli contro il vetro, un dito che va su e giù. Ogni tanto la testa si gira appena, per controllare se la guardi. Se te ne vai, due colpetti. Se resti quattro secondi si volta. Palpebra lenta. Pace fatta.

| Che cosa ricorda | Come te ne accorgi |
|---|---|
| Dove ti nascondi | la seconda volta guarda lì per prima; la terza quel giocattolo non c'è più, ce l'ha in braccio lei |
| Se la spruzzi mentre gioca | una volta: testa dritta per cinque minuti. Tre: il broncio. Difendersi da una presa non conta |
| Come ti muovi | rifà i tuoi gesti veri (`RegistroGesti` di meccaniche, secondo oblò) |
| Il ritmo della tua pompa | bussa nei tubi coi tuoi colpi, più uno (rapide, stazione) |
| Se la guardi | se la fissi abbassa l'occhio per prima; se la eviti si china per entrarti nello sguardo |
| Il suo regalo | se l'hai lasciato lì lo ritrovi agli acquari, asciugato, un metro più vicino alla strada |
| Dove ti ha preso | quando ripassi guarda quel punto, non te |
| I disegni bianchi letti con la sua acqua (`materiali`) | li ha letti anche lei: sul muro dopo il disegno non c'è più, e nell'angolo ne ha fatto uno suo. Voi due, per mano |

- **Come.** `ricordi` in `stato_lei.gd`, salvati coi checkpoint, azzerati da `GameState.reset_progress()`. Una sola risposta per zona, ognuna una volta. Il broncio è la posa `schiacciata` girata di 180° con `InclinaTesta`; `ObloLei.vicino` scende da 1,6 a 0,9 m quando sta facendo qualcosa. **Costo** nullo. **Rischio 2:** che non si noti, quindi ogni risposta si legge in meno di tre secondi. **Prova.** `test_ricordi.gd`: una partita finta per ricordo, e uno scatto della risposta. **Tocca** «quando ti avvicini si stacca» (24 ottobre). **Indietro:** un interruttore per ricordo.

### 7. L'acqua non mente · S · prima build, per prima (con `acqua` e `luce`)
- **Cosa vivi.** Quattro stati, sempre quelli. *Calma*: onde vere, niente rosa. *C'è*: il rosa sotto il pelo, un anello ogni 2,4 s, le medusine che si spengono dove passa. *Arriva*: una gobba di 6 cm con la scia a V verso il punto d'uscita, e quello che galleggia si scosta. *Specchio*: per mezzo secondo le onde muoiono e il pelo riflette la stanza come un vetro. Poi si rompe.
- **Come.** Li disegna `acqua` (3.1 e 3.2, già provati): la sola `register_underwater_light()` in `AcquaDiLei._assicura_lei()` (`:1020`) non basta, il rosa diventa grigio, serve l'assorbimento che ha trovato quel reparto. La mente dà `Lei.segno(specchio, stato)`, `punto_luce` e `vicinanza`, e garantisce l'ordine: mai un'uscita senza i quattro stati in fila. **Costo** quello di `acqua`. **Rischio 1.** **Prova.** Lo scatto `e2` rifatto: rosa nella pozza almeno il triplo, sul muro la metà; il banco controlla l'ordine. **Tocca** niente. **Indietro:** `Lei.segni = false`.

### 8. Quando smette di giocare: SB1, tunnel, stazione, portello · L · seconda build
- **SB1.** Com'è: cinque secondi, ti fissa, niente. Cambia una cosa sola: alla fine la testa, piegata a sinistra da un'ora, si raddrizza. Ti volti per correre. Alle tue spalle, nel silenzio, qualcosa di bagnato si strappa, piano, per un secondo e due. Se ti giri, sotto l'occhio adesso c'è una bocca.
- **Le mosse le sceglie guardando come scappi.** Sono le quattro del regista (3.8). Chi non si volta mai riceve la «sotto»: la luce lo sorpassa e lo aspetta avanti. Chi spara al primo silenzio riceve la «doppia». Chi si tiene lontano riceve la «veglia». La carica è per tutti. Mai due uguali di fila; finestra di 2,5 s e 8 m invariati.
- **Stazione.** Dietro il vetro la fauce si richiude: resta una riga. Lei appanna il vetro, e col dito disegna sei testoline in fila. Poi una più grande. Ci mette dentro due occhi. È l'unica volta che ti chiede qualcosa.
- **Portello.** Non urla. Il viso si richiude, la testa si piega a sinistra, la palpebra scende piano. Canta la sigla che le hai insegnato tu allo show, e si ferma una nota prima della fine. La lascia a te.
- **Come.** `SalaSottomarino`: fauce chiusa per i primi 3,5 s o finché non ti volti oltre 100°; `Lei.mossa_tunnel()` da quattro numeri (quanto ti volti, ritardo del getto, distanza media, colpi a vuoto); clip `strappo`, `disegna_vetro`, `congeda`. **Costo** nullo. **Rischio 4:** tutti i `test_tunnel_*` devono restare verdi con `mossa_fissa`. **Prova.** 200 fughe a semi diversi, foglio dei quattro momenti. **Tocca** «bocca spalancata per tutta la fase» (GDD, 24 ottobre) e lo schianto sul vetro del finale A. **Indietro:** un interruttore per momento.

### 9. Il banco: duecento partite in un minuto · M · prima build, insieme al nucleo
- **Cosa vive il giocatore.** Che lei non sbaglia mai: né una presa ingiusta, né dieci minuti di vuoto.
- **Come.** `test_mente_lei.gd` gioca 200 partite finte da 110 minuti senza scena e controlla: avviso mai sotto 3,5 s; nessun arrivo senza strada né oltre una grata; sempre un riparo raggiungibile; prese ad almeno 45 s; nessuna carta ripetuta; mai più di 3 minuti senza un suo segno; stesso stato dopo salva e carica a metà. `user://diario_lei.csv` scrive ogni decisione col perché («viene: corsa sul bagnato a 6 m, attenzione 0,54»). F9 «Lei»: posto sul grafo, attenzione, umore, e «gioca questa carta».
- Si parte da quello che gira già: `sim_senso.py`, `ombre_sala.py`, `ombre_mosse05.py`, `sim_nascondino3.py` e `prova2/pausa_bambola.gd` in `/tmp/claude-0/s/039842774802/scratchpad/jilly_mente/`, da copiare in `tools/mente/` prima che la macchina si spenga. **Costo** un minuto e mezzo di CI (S). **Rischio 1.** **Tocca** il menu F9. **Indietro:** si toglie la voce.

### 10. La tabella degli incontri

| Min | Dove | La novità | Che cosa provi | Prende? | Chi la scrive |
|---|---|---|---|---|---|
| 7-14 | Sala, piscina | lo sguardo in ritardo di due secondi; poi si è girata | dubbio, freddo | no | io, regista |
| 19 | Sala pompe | riprende la tua canzone, solo luce | nascita | no | tecnici_tessera |
| 24 | Rapide | ti sente e ti precede; «Ce l'hai»; il gommone | la regola | dal secondo tocco | io, regista |
| 30 | Oblò 1 | palmo contro palmo, col tuo guanto | intimità | no | mani |
| 37 | Fiume, galleria | fai finta di dormire | tenerezza da fermi | la terza volta che ti muovi | risalita_fiume |
| 40 | Labirinto dei cieli | nuota a pancia in su sotto i tuoi stivali | paranoia | sì, ti sente | risalita_fiume |
| 46-48 | Oblò 2, infermeria | rifà i tuoi primi otto secondi; bussa prima di te | vergogna, poi riposo | no | meccaniche, infermeria_pozze |
| 50 | Pozze | tasta nel buio | terrore da fermi | sì, ti sente | infermeria_pozze |
| 54 | Oblò 3 | capovolta; oppure il broncio | complicità, o colpa | no | regista, io |
| 60 | Teatrino | accarezza la tua ombra | pietà | sì, nella fossa | regista |
| 66 | Vasca dello show | segue la canzone, non te | per una volta comandi tu | sì | show_vasca |
| 75 | Magazzino | conta | attesa | alla seconda | tecnici_tessera |
| 79 | Sala al buio | cerca, col faro nell'occhio | nascondino vero | sì, sul bordo | io |
| 81-84 | Fossa, acquari | un regalo; l'occhio nella lente | la scelta, la scala | se l'hai tradita | io, regista |
| 88 | Torre, oblò 4 | le vene, tamburella sul bordo; conta dieci colpi | vertigine, conto alla rovescia | sì, ti sente | torre_inseguimento |
| 92 | Condotte | acchiapparella; a braccia aperte; «ancora?» | euforia | sì | torre_inseguimento |
| 96 | SB1, tunnel | lo strappo alle tue spalle | tradimento | sì | io |
| 100 | Stazione | ti disegna in fila | supplica | no | io, regista, bambini_squalo |
| 104 | Tunnel, fine | sceglie le mosse da come scappi | vertice | sì | regista, io |
| 109 | Portello | si ferma una nota prima | perdita | no | io, mani |

**Ordine.** 7; poi 2 e 9 insieme; poi 1 e 3 in parallelo; poi 4; poi tre prese del 5, due scene della sezione 4, i tre ricordi del 6. L'8 con le zone nuove. **Se c'è posto per tre cose sole:** 1, 4 e la sezione 4.

## 4. L'idea che nessuno si aspetta: quando crede di essere sola

Per due ore lei recita: la bambola, la compagna di giochi, il mostro. Ma se taci abbastanza a lungo si dimentica di te. E allora, una volta tanto, sei tu quello che sbircia dal buio.

- **Come succede.** Non fai rumore da 25 s (attenzione sotto 0,15), la lanterna è coperta, e c'è un suo specchio d'acqua fra 7 e 16 m. La luce arriva piano, e **lei continua a cantare mentre esce**. È l'unico caso in tutto il gioco, e vuol dire che non è venuta per te.
- **Il sorriso** (rapide, 14 s). Si guarda nell'acqua. Con due dita si tira su la palpebra di sotto, finché l'occhio diventa una mezzaluna: è il sorriso dello spot. Lo lascia andare. Lo rifà, troppo. La terza volta le viene da solo. Allora prova anche il saluto con la mano: quello che ti farà fra dieci minuti, uguale.
- **Io e te** (magazzino, o sala dopo la fossa, 20 s). Mette sul bordo una paperella con un filo arancione legato al collo. È il colore del tuo giubbotto. La fa camminare, a saltini. Dall'acqua fa salire una bambolina di sé stessa, che la abbraccia. Vanno sotto insieme. Poi la rimette sul bordo, la asciuga con un dito, e ricomincia da capo.
- **Le altre tre.** *La nota* (corridoio dei camerini, dal tombino): prova la fine della sigla sottovoce, la sbaglia, si dà un colpetto sulla fronte, la sbaglia più piano. *La nanna* (rapide): un orsetto, l'asciugamano fino al mento, tre colpetti; conta sei posti col dito, al settimo non c'è nessuno e ci batte sopra la mano. *La pettinata*: è quella di bambini_squalo, e apre l'intervento 4.
- **Se fai rumore.** Tutto si ferma in 0,16 s. Il giocattolo sparisce dietro la schiena, come un bambino colto sul fatto. La pupilla diventa un punto. Ti guarda. Poi, lentamente, **fa il sorriso che stava provando**. Il canto si spegne, e adesso comincia l'avviso.
- **Se resti zitto fino in fondo** se ne va, e sul bordo rimane la paperella bagnata col filo arancione. Non si raccoglie, non si conta. Nel disegno del finale, accanto all'omino, c'è una paperella.
- **Perché.** Nei giochi il silenzio serve a non morire. Qui serve a capire: chi corre finisce il capitolo e ha visto un mostro, chi ascolta ha visto lei. E la paura è più cattiva, perché quando ti scopre non è arrabbiata. Si vergogna.
- **Come si fa.** Carta di tipo SOLA in `assets/lei/scene_sole.json` (specchi ammessi, clip, oggetti su `BoneAttachment3D`, durata). Al massimo tre su cinque a partita, a otto minuti l'una dall'altra: la seconda partita ne ha di nuove. È l'unica carta che il regista può lasciar passare anche nel RESPIRO. Il sorriso è `sorriso`, che lo shader dell'occhio ha già. Sempre immersa fino alle spalle, di tre quarti da dietro. Se in 5 s non ce l'hai in vista, la scena non parte e non si consuma.
- **Taglia** M per le prime due (prima build), S per le altre. **Costo** GPU solo lei. **Rischio 3:** passare inosservata; il canticchiare viene da lì, e fa voltare. **Prova.** `test_scene_sole.gd`: il giocatore zitto ne vede due o tre, il rumoroso nessuna; interrotte in 40 fotogrammi a caso, entro 0,3 s c'è l'avviso normale e nessun oggetto resta in aria; foglio di otto fotogrammi per scena. **Tocca** niente di approvato. **Indietro:** `scene_sole = false`.
- **La frase per Steam:** «Se stai zitto abbastanza a lungo, smette di recitare.»

## 5. Asset nuovi

- **17 clip di lei**, da `tools/blender/medusa_inseguimento.py` sullo scheletro che c'è (`medusa.glb` non cambia): `si_copre`, `affiora`, `manata`, `offre`; `tocca_segno`, `prende_viso`, `abbraccia`, `mette_in_fila`, `regge_a_galla`; `strappo`, `disegna_vetro`, `congeda`; `prova_sorriso`, `prova_nota`, `io_e_te`, `nanna`, `nasconde_dietro`.
- **Oggetti.** Filo arancione, asciugamano, angolo di bordo per «In fila»: Blender. La bambolina è quella di infermeria_pozze. I giocattoli grandi sono quattro mesh che la sala ha già. L'iride come disegno del faro esce dallo shader dell'occhio con uno script.
- **Suoni**, sintesi del progetto (`genera_canto_sigla.py` per la voce) più Kenney CC0: gorgoglio nel tubo, manata sull'acqua, tre note in su, nota che cala, sospiro, pelle che si strappa (1,2 s), dito sul vetro, vinile che cigola nel gesto, orecchie sott'acqua.
- **Dati** scritti a mano e controllati dal test: `specchi.json`, `carte.json`, `scene_sole.json`.

## 6. Cosa mi serve dagli altri

- **regista**: `Regista.chiedi(&"lei")` con l'intensità di zona, il via libera alla carta SOLA nel RESPIRO, le quattro mosse del tunnel. **meccaniche**: `SensoDiLei`, la mano sulla lanterna, `RegistroGesti`. **tecnici_tessera**: nella conta del magazzino via il «fermo», che è proprio il gioco dell'altro: tre bancali sulla passerella e vale la regola dell'ombra, così la sala la impari lì.
- **luce**: il faro nel conto delle due ombre che si muovono, ombra accesa anche al basso. **sala**: la cupola comandata da «sotto» e «fuori», e la fila dei giocattoli lasciata libera dagli sdrai. **acqua**: i quattro stati, lo specchio di mezzo secondo, la gobba. **atmosfera**: aria nella sala quanto basta a vedere il cono.
- **jilly_corpo**: le 17 clip, palpebra e iride da reggere a un metro, avambracci davanti al petto quando si copre l'occhio. **mani**: il segno che si accende sotto il suo dito, le mani in ogni presa. **bambini_squalo**: la pettinata; la paperella nel disegno finale.
- **zone**: per ogni specchio tipo, vicini, grate, punti asciutti e ripari ogni 5 m; la fila dei giocattoli nel controllo dei varchi. **materiali**: gonfiabili che in controluce restano neri. **post_camera**: orecchie sott'acqua, nero che chiude come una palpebra.
- **audio**: canto che muore in un secondo in ogni zona, tranne nelle scene sole; il suono che viaggia nel tubo. **racconto**: conferma di «ti sta adottando» e del settimo posto. **interfaccia**: invito a saltare solo a richiesta. **menu**, **apertura**: lo sguardo in ritardo e la testa a sinistra vanno visti presto. **tecnica**: autoload `Lei`, ricordi nei salvataggi, clip e faro nel riscaldamento, un minuto e mezzo di CI.

## 7. Trappole

1. **L'acqua non mente mai.** Una sola uscita senza luce, e il giocatore smette di guardare l'acqua: il gioco è finito lì. Mai accorciare l'avviso per fare più paura: la paura è vederla arrivare in tempo.
2. **Non farla comparire di più: farla esistere di più.** Gli incontri della tabella bastano; fra uno e l'altro si sente, non si vede.
3. **Un occhio che fa luce e ti cerca c'è già in Little Nightmares**, e lì ti pietrifica. Il nostro non punisce: trova, ride, sposta un giocattolo. Se diventa un raggio che uccide, è il loro.
4. Se il pavimento accanto a te è nero, non ti può aver visto. Senza `test_vista_ombra.gd` verde il faro non esce.
5. Non spiegare niente: né il faro, né la testa, né le scene sole, nemmeno nelle note della build.
6. **Tenera, mai sensuale.** Mani su viso, polso e zaino. Il busto resta coperto da braccia, capelli o acqua in ogni clip. Mai la camera sotto la campana: è una gonna.
7. La pausa è una pausa, non un balbettio: un gesto solo, sotto 0,2 s, poi ferma. Se all'autore sembra a scatti, `quanto = 0` e restano occhio e palpebra.
8. L'applauso c'è già in pozze, show e regista: qui non ce n'è un altro. Tre in tutto il gioco, se no è un tic.
9. Mai due corpi di lei: faro, oblò e vasca non si accendono insieme.
10. Chi gioca in silenzio deve vedere più cose, non meno: senza visite e scene sole gli attenti giocherebbero un gioco vuoto.
11. Una zona alla volta, ognuna col suo interruttore: la mente accesa ovunque al primo colpo rompe pozze, fossa, condotte e tunnel insieme.
