# Il racconto: di chi è quel posto?
Reparto `racconto`, 24 dicembre 2026, sulla 0.6.1. Percorsi relativi a `godot/`, misure in metri. **(M)** contato o misurato oggi sui file; **(P)** provato (le immagini sono calcolate in numpy con le quote vere: non sono scatti del motore); **(S)** stima, RTX 3060 a 1080p, preset alto. Taglie in giorni-squadra: S 1-2, M 3-5, L 6-9, XL 10 o più. Prove in `/tmp/claude-0/s/039842774802/scratchpad/racconto_foto/`, da copiare in `labs/racconto/` il primo giorno: bozze interne, all'autore non si mostrano. Scritto dopo aver letto i ventisei documenti arrivati. Quello che chiedevo al canone è già in `DECISIONI` (tema, settimo posto, 15, 32-36, finale): i numeri fra parentesi con «canone» sono i suoi, e se qui e là si litiga vince quello.
**Spoiler.** La 2.3 è tenuta fuori dal repository.

## 1. Diagnosi
1. **La cosa che cerchi non esiste.** Quattro fogli del cubo su cinque ti promettono una barca arancione; l'ultimo, D4, la disegna subito dietro la porta tonda (M, `assets/storia_disegni/`). Ci arrivi, e dietro la porta tonda c'è una stanza vuota. Il foglio del finale non la disegna nemmeno più.
2. **Nelle foto sono otto, sulla nave sei.** Contati a occhio sulle sedici Polaroid (M): in P4 e P7 ci sono tutti, in P6 ne hanno disegnati otto. Oggi sono sei, e uno, il cubo, non era dei loro: in P9 le teste in acqua sono nove. Quindi ne mancano tre. È il mistero migliore che abbiamo, è già pagato, e nessun documento lo nomina.
3. **C'è un protagonista, e non lo sa nessuno.** Il più piccolo: maglia con la balena, braccioli arancioni, l'unico senza giubbotto. In sette foto su sette sta accanto alla bambina con l'agnellino (M: P2, P3, P4, P5, P7, P9, P12). In P8 lui non c'è: lei sta dietro a tutti, non mangia, guarda l'obiettivo. E i suoi braccioli sono già nel gioco, in cima alla rastrelliera, sopra lo zaino (`docs/collaudo/interni/scatti/int_braccioli_stanzino_a.jpg`).
4. **Qualcuno ha camminato scalzo.** Le impronte accanto ai fogli sono piedi nudi da 8,5 × 19 cm: cinque o sei anni (M, `scripts/game/disegno_bambino.gd:88`). Il cubo ha i calzari.
5. **Il finale risponde a una domanda che nessuno ha fatto.** Sei sagome, quattro sotto 1 su 255 (`docs/proposte/finale_bambini/v7_guarda_con_te/02b_posa_finale.jpg`), un foglio, nero, tre righe di testo (`riepilogo_capitolo.gd`). E l'ultimo gesto lo fa la camera, non tu.
6. **Il settimo posto è diventato un timbro.** Nei documenti di oggi i posti vuoti sono quindici (M). Il quinto uguale è già tappezzeria.
7. **Dieci reparti hanno scritto l'ultimo minuto.** Sei note, gocce, manina, seconda mano, riflesso, disegni bianchi, foglio, girotondo, lumino, voce nella testa. Uno per uno sono belli; in fila sono dieci finali.
8. **L'oggetto più numeroso della sala è un foglio bianco:** 119, più 66 appallottolati (M, `assets/ambiente/dettagli/posizionamento.json`). Il gioco si racconta coi fogli, e questi non dicono niente.

**Funziona e non si tocca:** i fogli del cubo, DZ e il modo in cui te lo porge; le sedici foto; i bambini zitti nel finale; il silenzio dopo lo schianto.

## 2. La visione
> Apri gli occhi per terra, su una nave che affonda da una vita. In mano hai una fotografia nera.
> Per due ore cerchi una scialuppa. Te la disegnano, te la promettono, e intanto in ogni stanza ci sono sei bambini e un posto vuoto. Pensi: ne manca uno, sono qui per lui. Poi pensi: quel posto lo vogliono dare a me.
> La scialuppa c'è. Sta in fondo al mare, dietro una porta tonda, appesa a due corde, con una coperta. È una culla. È della tua misura.
> E la fotografia, finalmente, si vede.

### 2.1 La domanda che ti porti dietro: «di chi è quel posto?»
| Atto | Che cosa credi | Chi te lo fa credere |
|---|---|---|
| I · 0-21 | Di un bambino che manca. **Sono venuto a prenderlo** | la sedia nello spot, otto bambini nelle foto, un padre con la camicia a fiori (P1) |
| II e III · 21-85 | È per me. **Mi vogliono tenere** | la tazza che fuma, il letto su cui sei già seduto, la platea che aspetta te |
| IV · 85-110 | **Era il mio** | la culla, la fotografia |

Il tema, «C'è un posto anche per te», è la bugia gentile del gioco: *anche* è la parola sbagliata. **Il cambio lo fa il giocatore con le mani, non una scena che glielo dice.** La falsa pista è voluta: P1 (padre, madre, due figli) va sul comodino dei due grandi di asciugamano di `interni`. Due che dormono, la loro foto accanto: chiunque pensa «il padre sono io». No.

### 2.2 La stessa nave, due volte
Ogni cosa che ti spaventa è qualcuno che ti riconosce. È l'arco con lei, ed è la seconda partita.

| Min | Che cosa ti fanno | La prima volta credi | La seconda sai |
|---|---|---|---|
| 1 | Un nastro ti stringe il polso mentre dormi | ti trascina | ti tiene per mano, come allora |
| 1 | Lo squalo ti preme sul petto | ti mangia | è la seconda volta che ti tira fuori dall'acqua |
| 1 | Attorno a dov'eri steso c'è un contorno a pastello | lì è morto qualcuno | ti hanno preso le misure del letto |
| 6 | Sulla rastrelliera, un pacco col fiocco | che fortuna, uno zaino | è il tuo compleanno |
| 21-50 | L'agnellino ti chiude la strada | è cattivo | era la tua amica: *non andare via un'altra volta* |
| 21-60 | Il cubo ti disegna la barca | ti fa scappare | ti ha già fatto scappare |
| 50 | Lei ti prende il mento e ti gira la faccia | sceglie dove mordere | cerca un viso di cinque anni |
| 70 | Suoni l'ultima nota, e lei la impara | l'hai distratta | era la tua: per questo la sbagliava |
| 96-108 | Nel tunnel, e solo lì, si infuria | vuole ucciderti | **te ne stai andando di nuovo** |

Quindi non ti uccide subito perché **non sa se sei tu**. Ti conta (atto I), ti studia (II), ti riconosce (III), non ti lascia andare (IV). «Ti sta adottando» vale fino allo show; dopo, la parola giusta è **«ti sta riprendendo»** (canone, 15). L'agnellino e il cubo non mentono mai, nessuno dei due: siamo noi che leggiamo male.

### 2.3 La verità della casa (mai nel gioco: serve a non contraddirsi)
(Il paragrafo con la verità sta fuori dal repository, che è pubblico: ce l'ha il direttore creativo. Chi ha un dubbio di coerenza chiede.)
- **Chi è chi,** coi segni delle maglie: margherita = l'agnellino · berretto = rosso, il secchiello · squalo (il biondo) = verde, il coccodrillo · aquilone = viola, l'ombrello · ape = blu, il delfino · la nona testa di P9 = il cubo · **balena, il più piccolo = tu** · **treccia e fiocco: mancano ancora** (9).
- **Numeri uguali per tutti:** otto allora, sei oggi, tre che mancano, uno sei tu. Ventuno grandi scesi prima di te. Sei note e una. Candeline e notti non sono numeri fissi (3).

### 2.4 La mappa: un'immagine, un seme, un raccolto
In grassetto quello che chiedo io; il resto è già negli altri documenti, e qui prende un senso solo.

| Min | L'immagine della zona | Il seme: che cosa, dove poggia | Come lo vedi | Si paga |
|---|---|---|---|---|
| Menu | qualcuno che arriva | **un punto arancione nel mare, oltre le lastre rotte: a ogni lampo è più vicino. Poi un colpo piccolo sullo scafo** | nei lampi, solo prima della prima partita | alba: la barca |
| 1 | la mano nel buio | **fra le tue dita, una Polaroid nera; attorno a dov'eri, un contorno a pastello arancione, con un occhio solo** | è la prima inquadratura; poi quando ti alzi, sotto il neon | ultima inquadratura; barca |
| 2-4 | i genitori che dormono | **accanto alle tue orme bagnate, le stesse più piccole** (4); **P1 appoggiata alla lampada del comodino** | luce radente; l'unica luce della cabina | stazione |
| 5 | le scarpe in fila | trentatré targhette, una nuova con l'omino arancione, **incollato sopra una coda di balena** | sull'anta, a 1,45 m; se la bagni l'omino scivola | stazione, barca |
| 6 | un regalo di compleanno | i braccioli in cima alla rastrelliera. **Ti volti per uscire, e non ci sono più** | già illuminati dalla lanterna dei pesci | uno al braccio dell'agnellino da C2; finale |
| 7-13 | la festa mai cominciata | **sul muro bagnato, in bianco, otto per mano** (2); **la torta di sale sul tavolo basso dei bambini** (3); **la flotta** (6) | dove il getto è obbligatorio; a tre metri dalla strada; per terra ovunque | sala al buio; la fine |
| 16-18 | il calendario | **il muro delle notti** (3) | quindici metri di muro, luce di taglio | l'ultima riga del gioco |
| 18-21 | la gita al cuore della nave | sei stivaletti; il monitor fermo al 12-08-1997 | dalle orme da grande | la fine |
| 21-30 | il tramonto finto | **un'orma da bambino: il suo dito ci ripassa sopra** (4) | sul terzo scoglio, contro il sole | stazione |
| 30-44 | la giornata dei sei; due mani che disegnano | la settima tazza **fuma**; **a colori sei, in bianco otto** (2) | clac, in controluce; bagni il muro | soffitto del finale |
| 46-55 | la visita medica | **due lastre, un guanto solo** (10); **il barattolo col coperchio bucato e un sorriso turchese sul vetro**, sulla scrivania; **la riga alta** (9) | sullo schermo acceso; in controluce, sopra la tua testa | la foto; torre |
| 55-60 | la sartoria | **sei lettini, due corde tagliate, e sul tavolo il cartamodello della tua sagoma, con gli spilli** | sotto le lampadine dello specchio | barca |
| 60-72 | lo spettacolo | la campana del Do col cappellino impolverato, **e sul cappellino una balena** | la guardi per forza: è il bersaglio | la culla |
| 78-85 | hanno riordinato | **la torta accesa; la flotta a galla, e una barca che viene verso di te** | nel nero, l'unico giallo | la fine |
| 85-96 | la giostra | bacheca e metro delle altezze: **tre anni crescono, poi sempre uguali; la fila arancione ha una tacca sola**; **una corda rossa che pende dal buio** (9) | all'ingresso; dal bordo, guardando su | capitolo 2 |
| 99-104 | l'appello | **il quadro** (11); **le orme piccole finiscono a piedi uniti sul bordo dell'acqua** | torna la corrente per tre secondi | finale |

**Di che cosa discuteranno.** Domande aperte apposta, e nessun reparto le chiude. *Chi scatta le foto? Chi ha la mano a due metri e trenta? Di chi è la voce nella testa? Lo cullano o lo spingono? Chi manca ancora? Perché la seconda volta la foto è un'altra? Che giorno è, su quella nave?*

## 3. Interventi, in ordine di importanza
### 1. «Tutti giù per terra»: il finale · XL · prima build
Guardi per due ore, e l'ultima cosa la fai tu. La regola la sai già: *giro giro tondo, casca il mondo, casca la terra.* In inglese funziona uguale: *we all fall down*.

| T dallo schianto | Che cosa vivi |
|---|---|
| 0 | Portello, commiato, specchio (`tunnel_finale`, 6). Il vetro nero ti restituisce la tua giacca, e dietro, in fila, sei sagome |
| 12 | Ti giri tu. *Clic*: una lanterna su un secchiello rovesciato, fra due orme dipinte da grande. Ci sei sopra. Sei bambini. Il cubo ti porge il foglio, com'è oggi. Loro sei, tu in mezzo, lei sopra. **La barca non c'è** |
| 28 | Si prendono per mano intorno a te e girano, piano. Sei passi sul ferro, uno per nota. Nel cerchio c'è un buco. **Sul muro no:** dietro ogni bambino c'è la sua ombra, enorme, e nel buco c'è solo un'ombra. È piccola. Ha i braccioli |
| 34 | Al quinto passo la nave dà un colpo: *casca il mondo*. Al settimo, **giù tutti.** Sei teste all'altezza delle tue ginocchia ti guardano. Sul muro le ombre grandi sono scese. La piccola è ancora in piedi. Come te |
| 40 | *Clic*, in fondo. Un'altra lanterna. Sopra le loro teste, appesa a due corde, bagnata, che dondola con la nave: **la scialuppa. È una culla.** Corrono ai loro posti, tre per parte, e aspettano. **Comandi tuoi** |
| 43 | La sinistra alza la foto (capitolo 4) |
| 55 | Cammini in mezzo a loro. Dentro: la coperta rovesciata, e sul lenzuolo un contorno a pastello arancione. È quello del risveglio. Accanto al cuscino, un gancio con la balena: ci appendi la pompa, come l'avevi trovata |
| 62 | E: ti sdrai. Il fondo cede di due centimetri e mezzo. *Tum.* È il rumore dei tre giocattoli quando li hai rimessi sui loro cerchi. E dopo, il suono di sempre: **giusto.** Stavolta, sotto, c'è il Do. In quell'istante la tempesta smette |
| 64 | Lampade, corde, gocce: tutto a piombo, per la prima volta in due ore. Solo la barca dondola ancora. Sono mani. Il bagnato si allarga sul soffitto, e sopra di te compaiono i disegni bianchi, a centinaia, come le stelline delle camerette. Nel vetro tondo, ai tuoi piedi, la luna si chiude e si riapre |
| 69 | A sinistra uno zoccolo ti infila un bracciolo arancione, fino al polso, sopra il segno: *resta*. A destra un guanto di gomma ti mette in mano un pastello **bianco** e ti chiude le dita, perché lei non lo veda: *scappa*. Il cubo è l'unico che guarda la porta |
| 74 | Le gocce sui tuoi occhi si fermano. Cerchi dov'è lei. **Vengono verso di te.** *Toc. Toc. Toc.* Dalla tanica, accanto al tuo orecchio. Sei teste si alzano insieme. Il rosa sale sul soffitto. Hai chiuso fuori lei, e ti sei portato dentro il suo mare |
| 82 | *Clac.* Il flash arriva da dietro la tua testa. Per un decimo, sul muro, le ombre non hanno più le maschere: un berretto, due codini, una testa riccia. E una mano grande, aperta, già sopra di te. Nero |
| 84-92 | Un motorino, un foglietto freddo fra le dita. Il lumino: turchese, poi rosa. Le mani che ti tengono sono due, e una sola è di lana. Nella sinistra c'è una fotografia. È nera. **È la prima inquadratura del gioco.** La settima nota, a bocca chiusa. Titolo |

- **Perché così.** Ti ci metti da solo, sapendo che non dovresti, perché è il gesto giusto: sono due ore che rimetti le cose al loro posto. **L'ultima cosa fuori posto eri tu.** Una cosa per volta, una fase per riga, ognuna col suo interruttore: se un reparto non consegna, la riga salta.
- **Come.** `scripts/game/finale_culla.gd`, chiamato da `_dopo_lo_schianto()` (`sala_sottomarino.gd:1789`) dal clic della lanterna, con fasi nuove in `fase_finale`: `girotondo`, `giu`, `posti`, `foto`, `culla`, `toc`, `flash`. Nella girata scivoli di un metro, fino a 3,2 dal portello. Il cerchio è **un solo `Node3D` che ruota**: sei bambini in posa fissa per mano, a 0,98 m l'uno dall'altro, raggio 1,13, sette posti; si anima solo il passo di lato, quindi le mani combaciano sempre. Mezzo giro in 7,5 s; il buco si ferma sul muro di lato che stai guardando. La lanterna sta sotto i tuoi occhi, a 0,55 m, quindi **ogni ombra cade esattamente dietro al suo bambino**: sul muro di lato le grandi sono alte 2,76 m, la piccola 1,88; quando i sei si abbassano scendono a 0,9 e in piedi resta solo lei (P, a volumi, `girotondo3.jpg`: con la lampada per terra, la prima idea, i due momenti si confondevano). È una mesh da 1.500 triangoli, alta 1,02, `SHADOWS_ONLY`; qui il tuo corpo non fa ombra.
- **La barca:** `scialuppa_culla.glb`, 3,1 × 1,56 m, bordo a 0,88, centro a 4,25 m dalle orme. Corde a V fissate a ±1,35 m: una sola in asse ti passerebbe davanti agli occhi. `Nave.appendi` finché c'è mare, poi 1,5° ogni 3,5 s. Il fondo che cede è `_scendi()` (`enigma_giocattoli.gd:1302`), stesso suono abbassato fino al Do. Colpo: `Nave.spinta(2.0, 1.0)`; quiete: `Nave.forza` a zero in 0,4 s. La luna: `ObloLei` nella posa che riempie il vetro, sul muro di fondo, a 2,02 m. **Chi non si sdraia:** a 20 s l'agnellino batte sul materasso, a 45 si voltano tutti verso la barca, a 90 ti prendono per mano e ti ci portano.
- **Costo** (S) 3 ms per un minuto, 3 MB oltre ai quattro bambini nuovi. **Rischio** 4: otto squadre nella stessa stanza; deve stringere lo stomaco, non far piangere. **Prova** `mostra_finale_per_controllo` con le fasi nuove, foglio di dodici scatti; `test_finale_culla.gd`: il titolo arriva entro 150 s qualunque cosa fai, mani a meno di 3 cm, facce ad almeno 18 su 255; `sonda_spazi.gd` per i 2,7 m d'acqua dietro il muro di fondo. **Tocca** «dopo il foglio, nero» (15 novembre), «lei se n'è già andata», la stanza spoglia. **Indietro**, a gradini: `finale_foto = false`, `finale_culla = false` (si resta al girotondo), `finale_050 = true`.
### 2. A colori sei, in bianco otto · M · prima build, con `materiali` e `interni`
- **Vivi.** Lava-piedi. Bagni il pulsante e metà muro. Nel bagnato affiorano otto figure per mano, dalla più alta alla più bassa; l'ultima ha due cerchi alle braccia. Si asciuga, non c'è più niente. Un'ora dopo ritrovi i bambini a colori, per mano, sul muro del fiume. Li conti. Sei. **Quello che lei può vedere dice sei. Quello che non può vedere dice otto.**
- **Come.** Una legge per tutti i pastelli, e i soggetti dei cinque disegni bianchi «che raccontano»: gli otto (minuto 7); otto letti, uno è una barca (fiume); una figura con la treccia che taglia due corde (scala di servizio); la stessa, altissima, con la mano su una riga (torre); sul soffitto del finale la barca torna, e accanto, in acqua, c'è una treccia rossa. Più gli otto **contrassegni**, i disegnini che all'asilo stanno al posto dei nomi: atlante 1024 da `assets_src/scarabocchi/pastello.py`, per targhette, torta, campana, quadro, gancio. Il cubo non ne ha: a lui basta il sorriso.
- **Costo** 2 MB, GPU nulla. **Rischio** 1. **Prova** gli otto segni riconosciuti a 3 m; `test_pastelli.gd` conta le figure in ogni disegno a colori dove sono per mano. **Tocca** le «quattro figure per mano» di `materiali`, che diventano otto. **Indietro** si cambia l'atlante.
### 3. Le notti vere · M · prima build
- **Vivi.** *Camera delle onde:* il muro lungo è graffiato dal pavimento a un metro e trenta, per quindici metri. Tacche a gruppi di cinque, a migliaia, piccole, pazienti. L'ultima è arancione, e lascia le briciole sul dito. *Sala:* una torta di sale, un piatto con la balena, e troppe candeline per un bambino. *Un'ora dopo*, nel nero, sono accese. *Alla fine*, sotto i cerotti, una riga: **«Ti hanno aspettato 10.726 notti.»** Uno fa il conto all'indietro e trova la data del monitor. Un altro gioca il giorno dopo, e legge 10.727.
- **Come.** Una funzione, `scripts/racconto/notti_vere.gd`: giorni dal 12 agosto 1997 all'orologio del computer (se è assurdo, la data della build). Il numero è vero ovunque: 10.726 tacche, quelle di stasera, occupano 19 m² (M) e le disegna uno shader solo; le candeline sono 5 più gli anni passati, oggi 34, una `MultiMesh` con fiammelle a emissione e una omni senza ombra. La riga prende il posto di «Ti hanno aspettato 3 notti» di `interfaccia`: è l'orologio delle sue lune.
- **Costo** 0,1 ms, 1 MB. **Rischio** 1. **Prova** `test_notti_vere.gd` con sei date; il muro a 5 m e a 40 cm. **Tocca** il muro spoglio: nella P6 le tacche ci sono già. **Indietro** tre interruttori.
### 4. Due misure dello stesso piede · S · prima build, con `apertura`
- **Vivi.** Cammini scalzo, da `apertura`. Sotto il neon ti volti: le tue orme, bagnate, e accanto altre, già lì, più piccole. Stesso secondo dito lungo, stesso mignolo di traverso. Per due ore vanno dove vai tu. Nelle rapide una mano esce, e non cerca te: con un polpastrello **ne ripassa una**, piano, perché non si asciughi. In stazione finiscono a piedi uniti sul bordo dell'acqua.
- **Come.** Lo stesso disegno (`impronta_sx`, `impronta_dx`, mignolo ritoccato) a 26 e a 19 cm, in cinque posti: corridoio, rapide, scala di servizio, torre, stazione; nella tua direzione, mai sbagliate. Sotto i fogli del cubo, le sue impronte di calzari. Una clip di lei, `ripassa_orma`, 5 s. **Costo** nullo. **Rischio** 1. **Prova** scatto radente con le due file. **Tocca** le impronte di D1 e DF. **Indietro** le decal di oggi.
### 5. Dieci posti, dieci verbi · S, è una regola · prima build
Il posto vuoto non torna mai uguale. Ogni volta è un passo più vicino al tuo corpo.

| Dove | Con quel posto | |
|---|---|---|
| Spot, la settima sedia · spogliatoi, le scarpe · piscina, la traversata | lo guardi · l'hai lasciato vuoto tu · è in mezzo a loro | come sono |
| Cuore della nave, le orme · fiume, la tazza · fiume, il letto | ci stai in piedi · è ancora caldo · ci sei già sopra | una tazza che fuma, non anche sedia e cappellino |
| Tana dei camerini | **non c'è più** | non un letto rifatto: due corde tagliate dal soffitto, e sotto un rettangolo pulito |
| Platea · stazione, il quadro · finale, la barca | ti siedi, e comincia · ha il tuo segno · ti ci sdrai | (11), (1) |

- **Escono** la sedia dell'infermeria (lì parla la lastra, 10) e il cerchio nel pozzetto della stazione. L'alba del menu è un premio. Se il letto si vede al minuto 57 la culla del finale è già spesa: ai camerini fa più paura che manchi. **Costo** meno di oggi. **Rischio** 1. **Prova** nei `tetti.json` di `ricerca`: dieci, contati. **Indietro** si rimettono.
### 6. La flotta · M · prima build, con `sala`
- **Vivi.** Entri, e quella per terra non è spazzatura. Sono barchette di carta: centodiciotto, bianche, lucide di cera, tutte con la prua al mare. Una è arancione, e va dalla parte opposta. Un'ora dopo, al buio, la piscina che avevi vuotato è piena fino all'orlo, e loro **galleggiano**. La cupola respira rosa. Le prue vanno tutte via da te. Una torna: ci mette quaranta secondi, tocca il bordo davanti ai tuoi stivali, e aspetta.
- **Come.** I 119 posti dei fogli ci sono già (`det_foglio_1..4`): stessa `MultiMesh`, mesh da 60 triangoli. Al blackout una seconda lista di trasformazioni sulla piscina di `sala` (8); il beccheggio lo fa il vertex shader con `Nave`; l'arancione è un `WaterFloater`. Le cartacce restano alla pila di `sala` (6). **Costo** 0,1 ms. **Rischio** 2: che sembrino carta buttata; la prua comune si legge nel lampo. **Prova** due scatti dallo stesso punto, prima e dopo. **Tocca** i fogli a terra. **Indietro** `flotta = false`.
### 7. La nave è una culla · S, è una legge · prima build
- **Vivi.** Niente, finché non smette. Il rollio dura dieci secondi e sette. Anche quattro battute della sua ninna nanna. Quando canta da lontano, la nave pende con lei. Dopo lo show si calma un poco. Quando ti sdrai, si ferma. **Quella che per due ore hai chiamato tempesta era qualcuno che cullava.**
- **Come.** Il rollio di `atmosfera` non si tocca, è in risonanza con la piscina: cambia la ninna nanna, a **89,7 battiti**, e comincia sempre quando `Nave.angolo` passa da zero. Solo la nanna e il canto lontano, mai la firma del pericolo. La macchia che spegne gli oblò nel blackout è un nastro che si richiude attorno allo scafo. **Costo** zero. **Rischio** 1. **Prova** venti minuti simulati, ogni inizio entro 80 ms dallo zero. **Tocca** il ritmo del canto. **Indietro** 96.
### 8. La foto nera · M · prima build: è il capitolo 4
### 9. La riga alta: una è cresciuta · S · con scala, infermeria e torre
- **Vivi.** Dal raccordo in poi, sopra la riga lucida lasciata dalle mani dei bambini, ce n'è un'altra. A due metri e trenta. Va dove è asciutto. In infermeria una fila di tacche non si è fermata: esce dalla giraffa e sale sul muro fino a due metri e sessanta. Nella torre, dal buio, pende una corda rossa grossa come un braccio. La guardi. Sale di trenta centimetri.
- **Perché.** Tre reparti hanno inventato lo stesso personaggio senza saperlo. Lei non lascia mai l'acqua, quindi **non è lei**. È la treccia, la più grande, quella che ha tagliato le corde. Nel capitolo 1 non si vede mai: riga, tacche, corda, disegno bianco, e basta. È il gancio per il capitolo 2, e ti toglie l'unica certezza che avevi: *all'asciutto sono solo.*
- **Come.** La riga è di `materiali`; la corda è una treccia da 4 m, Ø 9 cm, che si ritira una volta, vista da più di 12 m. **Costo** nullo. **Rischio** 2: che sembri lei. **Prova** nessun tratto alto sopra un'acqua sua. **Tocca** niente. **Indietro** `riga_alta = false`.
### 10. Due lastre, un guanto solo · M · con la sua zona, dentro `infermeria_pozze` 6
- **Vivi.** In fila fra gli orsetti c'è una mano piccola ai raggi X. Sta dentro un guanto troppo grande: si vedono le tre cuciture sul dorso, e le ossa arrivano a metà delle dita. Prendi la keycard, torna la luce, e la lastra accanto non è più vuota. Stesso guanto. Pieno. Gocciola: è la tua.
- **Come.** Sono le due lastre che hanno già: la mano piccola indossa `guanto_destro.glb`. La giraffa ha otto file: sei si fermano insieme, una esce dal foglio, la balena ha **una tacca sola a 1,02 m** e, fresca, una all'altezza dei tuoi occhi. **Costo** nullo. **Rischio** 1. **Prova** scatto a 0,9 m: quattro persone su cinque dicono «è lo stesso guanto». **Tocca** la loro mano con la pelle fra le dita. **Indietro** la loro.
### 11. L'appello · M · con la stazione
- **Vivi.** Sessanta secondi senza un suono. Sul muro un quadro di lamiera smaltata: una scialuppa dipinta e otto tondini, coi contrassegni. Colpisci l'interruttore, torna la corrente per tre secondi. Otto lucine: sette rosse. Una verde. La balena. *Uno, una volta, è partito.*
- **Come.** Lamiera 1,6 × 0,9 m, otto emissioni, nessuna luce in più. **Costo** nullo. **Rischio** 1. **Prova** scatto a 2 m anche con «forme sui colori». **Tocca** niente. **Indietro** quadro spento.
### 12. I sedici retri: un foglio solo · M · dopo la prima build, con `interfaccia`
- **Vivi.** Giri una foto, e dietro c'è un pezzo di disegno che non vuol dire niente. All'ottava ti accorgi che le righe continuano da una all'altra. Tutte e sedici, quattro per quattro, sono un foglio solo: la nave di notte, **tenuta in braccio**. Dal dito di chi la tiene parte un filo rosa, e finisce su una barchetta arancione.
- **I soggetti,** quattro per riga. P1 pioggia, un lampo · P2 la sua fronte · P3 l'occhio, chiuso · P4 la cima della torre, da cui pende una treccia rossa || P5 un braccio · P6 la cupola, sei finestre accese · P7 due finestre spente · P8 l'altro braccio || P9 una mano sotto la prua · P10 la chiglia · P11 il tunnel, e una porta tonda · P12 l'altra mano, un filo rosa al dito || P13 onde · P14 un barattolo aperto sul fondo · P15 il filo fra le onde · P16 la barca. In ogni angolo, il contrassegno di chi te l'ha lasciata. **Costo** 4 MB. **Rischio** 1. **Prova** i sedici affiancati, righe continue entro 1 mm. **Tocca** `retro.jpg`, oggi uguale per tutte. **Indietro** quello.

**Ordine di lavoro.** (1) `notti_vere.gd`, atlante dei contrassegni, soggetti dei disegni: li aspettano in sette. (2) La foto, resa a volumi: al 40% cinque persone su cinque devono dire «una barca sotto la luna», o si rifanno le soglie. (3) Il finale a cubi grigi, col giocatore vero, tutti i tempi e gli interruttori: se al settimo passo nessuno nota l'ombra in piedi, ci si ferma lì. (4) Gli innesti, senza toccare scene altrui: `innesti/interni/40_racconto_contorno.tscn`, `innesti/sala/40_racconto_flotta.tscn` e `41_racconto_torta.tscn`, `innesti/tecnici/40_racconto_notti.tscn`. (5) Modelli, clip, suoni, collaudo. **Biglietto d'ingresso:** 2, 3, 4, 6 e 8 si incontrano entro il minuto 21; il finale entra perché è l'ultima cosa che vede chi prova la build, e oggi è nera. **Se c'è posto per tre cose sole: 1, 8, 3.** **Griglia di `ricerca`:** la 12 (prima di far paura, una cosa gentile) con 1 e 4; la 19 con 3 e 6; la 20 con 5; la 26 con 2; la 27 con 8.

## 4. L'idea che nessuno si aspetta: la foto nera
La prima cosa che vedi nel gioco è la tua mano, e in mano c'è una Polaroid nera. Ti alzi, la infili in tasca. Per due ore è la prima del mazzo: ogni volta che raccogli una foto, per un attimo c'è lei sopra. Nera. Poi un po' meno. **Si sviluppa solo con la luce di lei.** Ogni volta che ti ha quasi preso, in tasca, hai visto qualcosa di più. Se vuoi vederla crescere devi starle vicino.

| Fino a | Quando | Che cosa ci leggi (P, `foglio_sviluppo.jpg`) |
|---|---|---|
| 6 · 14% | risveglio · sala pompe | niente; dietro, a pastello, una balena · un disco chiaro: la luna |
| 40 | fiume | **una barca arancione, di notte, sotto la luna.** Allora esiste |
| 62 · 86 | show · stazione | ai lati c'è gente, la spingono in acqua · le corde: è appesa. Dentro c'è un cuscino |
| 100 | finale | la luna ha una pupilla. La barca è una culla. Dentro è seduto un bambino coi braccioli arancioni, e contro il flash alza una mano: **ha un guanto bianco, enorme, di tre misure più grande.** Quello che hai tu |

E alla fine non è più una foto. Sei fermo davanti alla barca vuota, coi sei ai loro posti, e la sinistra la alza davanti agli occhi. Dentro il bordo bianco **c'è la stanza di allora, ferma al suo posto**: giri la testa, e la foto scorre sul passato come una finestra. La passi sulla barca vuota: c'è il bambino. Sul coccodrillo: c'è il biondo. Sull'agnellino: una bambina coi riccioli. In due posti dove non c'è nessuno, una treccia e un fiocco. La passi sul cubo. Non cambia niente. **Lui era già così.** Dieci secondi, poi la carta si raffredda e torna una foto.

**La seconda volta** ricominci, e hai in mano una foto nera. La stessa? Si sviluppa uguale: la luna, la barca, la gente ai lati. Alla fine la alzi, e dentro il bordo bianco la stanza è identica a quella che hai davanti. Niente bambini del 1997. Solo che la barca, lì dentro, non è vuota. **Ci sei già tu**, con la giacca, i cerotti che ti eri preso, la mano alzata contro il flash. E sopra la tua testa ce n'è un'altra, grande, aperta. È la foto dell'altra volta. Quella mano, l'altra volta, non l'avevi vista.
- **Perché è solo nostra.** L'obiettivo, il nemico e la domanda stanno in un quadrato di carta di otto centimetri. Dice che la verità la illumina lei. E la seconda partita non è la stessa: chi l'ha finita due volte racconterà una cosa che agli altri non è successa.
- **Come (P).** Due strati di soglie (barca vuota; poi, dopo l'80%, bambino e pupilla) e un numero, `sviluppo`, salvato coi checkpoint: cresce con `Lei.vicinanza` oltre 0,5, col tetto della tappa. È lo `sviluppo.gdshader` di `interfaccia` con dentro questo:
```glsl
// SCREEN_UV e non VERTEX: le mani hanno fov_override e z_clip_scale, la stanza no
vec2 n = SCREEN_UV * 2.0 - 1.0;
vec3 v = vec3(n.x * tan_mezzo_fov * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -n.y * tan_mezzo_fov, -1.0);
vec3 d = mat3(INV_VIEW_MATRIX) * v;                               // dove stai guardando, nel mondo
vec2 p = vec2(dot(d, base_x), -dot(d, base_y)) / dot(d, base_z);  // dove cade nella foto di allora
ALBEDO = textureLod(allora, mix(UV, p / (2.0 * mezzo_campo) + 0.5, finestra), 0.0).rgb;
```
- **Numeri (P).** A 18 cm dagli occhi la foto copre 24,7°, il 36% dell'altezza a campo 62: dentro c'è il passato, intorno resta il presente. Più vicina, dove combacerebbe da sola, copriva tutto e l'effetto moriva (`finestra.jpg`, `combacia.jpg`). La formula qui sopra dà lo stesso punto del mondo vero in otto prove, testa girata e campo 62 e 90 (`formula.py`); la stessa prova nel motore è scritta (`prova_giro/prova.gd`), in coda sul blocco comune.
- **L'immagine** si rende dal motore, dalle due orme, a 1024 (sullo schermo non ne occupa mai più di 780), con barca e stanza vere; gli altri sette vengono dal cast delle Polaroid approvate (`assets_src/polaroid/`), sfocati e mezzi in ombra. Il viso del più piccolo **non si vede mai**: lo copre il guanto. La seconda foto è un `SubViewport` da 1024 `UPDATE_ONCE` dallo stesso punto, sullo strato 13 (il braccio di lei lo vede solo la macchina), sotto il bianco del flash, in `user://foto_finale.png`; valgono le stesse soglie, perché barca e luna stanno nello stesso posto.
- **Non aggiunge un secondo** ai tempi di `apertura`: è un oggetto in un'inquadratura che c'è già. Chi vuole la guarda e la gira con le altre. **Costo** GPU nulla, 2 MB. **Taglia** M. **Rischio** 3: che al 40% si capisca già tutto (cuscino e corde escono solo dopo il 70) o che al 100 non si capisca il guanto; si prova su cinque persone. **Prova** `test_foto_nera.gd`: sale e non scende, 40% entro il fiume sia per chi corre sia per chi si nasconde, 100 sempre nel finale; `test_foto_finestra.gd`, scarto sotto 3 su 255. **Tocca** niente di approvato: le Polaroid restano sedici. **Indietro** `foto_nera = false`.
- **La frase per Steam:** «Ti ha tenuto il posto.» Per la riga lunga voto quella di `ricerca`: «L'acqua è sua. Tu hai la pompa. Quando muori, lei ti rimette a letto.»

## 5. Asset nuovi
| Che cosa | Da dove |
|---|---|
| Scialuppa-culla, corde, cuscino, coperta, lenzuolo col contorno, gancio con la balena | Blender, 6 mila triangoli; tela da ambientCG |
| Contrassegni, cinque disegni bianchi, contorno del risveglio, cartamodello, quadro, sedici retri | `assets_src/scarabocchi/pastello.py`: mai immagini generate |
| Ombra del più piccolo coi braccioli, in piedi; sei sagome senza maschera per il flash | Blender, dai contorni delle Polaroid |
| Foto finita e due mappe di soglie | render dal motore più il cast del 1997, `polaroid_cornice.py` |
| Barchetta di carta, candelina, tacche | procedurale; la torta è di `materiali` |
| Clip dei bambini `passo_di_lato`, `giu`, `al_posto`, `infila_bracciolo`, `chiude_le_dita`; di lei `ripassa_orma` | `bambini_animazioni.py`, `medusa_inseguimento.py` |
| Suoni: dodici piedini sul ferro, tela che cede sul Do, motorino della Polaroid, nave che si ferma | sintesi del progetto e Kenney CC0 |

## 6. Che cosa mi serve, e le risposte che dovevo
- **tunnel_finale:** **no** ai ventuno nelle scialuppe, qui: la culla deve essere l'unica scialuppa vera che si vede in tutto il gioco. È un bel primo minuto per il capitolo 2. **Sì** a lei che ti fa da scudo, e al toc dalla tanica. **tecnica:** **sì** al filmino dei primi passi; la borsa dei megabyte non ha una riga per `racconto`: ne chiedo 8 (foto 2, culla 3, segni e disegni 2, il resto 1), e ne escono i fogli bianchi e `retro.jpg`; F9 «Finale, passo per passo».
- **apertura:** la foto fra le dita, il contorno, le due misure di orme. **Sì** alla mano che volta la bambola, alle scarpe, alla cassetta consumata. **interni:** P1 sul comodino, i braccioli che spariscono, la balena sotto l'omino. **Sì** ai grandi e alle targhette sbiadite, due raschiate: treccia e fiocco. Chi piega non lo dice nessuno.
- **audio:** la ninna nanna a 89,7, il *tum* sul Do. **Sì** alla voce nella testa: è tua, di quando avevi cinque anni. Sei note all'inizio, la settima alla fine: canti una canzone che non hai ancora sentito.
- **atmosfera, acqua:** la quiete di colpo. **Sì** all'ombra dei nove nastri, dopo la traversata. Il riflesso in sette resta nel menu. **menu:** il punto arancione; nell'alba, dietro i bambini, la barca appesa e vuota, la coperta scostata. **Sì** alla faccina e al settimo posto.
- **materiali:** i soggetti della 2; tutti i bianchi sul soffitto, invece che al portello. **Sì** alla riga alta (9) e alle conche, sei.
- **bambini_squalo:** il cerchio che gira, i sei ai posti della foto, i calzari. **Sì** al soccorso nella VHS e al foglio coi segni della partita. **mani:** la foto nella sinistra; guanto e giacca non si spiegano mai. **post_camera:** **sì** a «vengono verso di te», da sdraiato: chi non ha gocce le prende dallo schianto.
- **jilly_mente, regista, luce:** niente settimo letto ai camerini. **Sì** a «conta sei posti, al settimo batte la mano», al lumino, all'omino abbracciato. Il palmo delle rapide resta vuoto: è un invito.
- **show_quinte:** il cartone dell'omino arancione è **alto come i piccoli**, ed è il più consumato; al muro due contorni senza chiodo, treccia e fiocco. **show_vasca:** la balena sul cappellino. **Sì**, lo spettacolo si fermò quella notte, e **sì** alla foto dal palco: è la diciassettesima, e l'album dice «17 su 16».
- **infermeria_pozze:** la 10; **sì** a «eri già stato qui» e ai cerotti nel disegno. **tecnici_tessera:** **sì** ai ventuno. La tua faccia no, nemmeno alla fine: l'ovale resta vuoto. **torre_inseguimento:** bacheca corretta, corda. **rapide, risalita_fiume:** l'orma ripassata; **sì** al bambino che tiene il sole, ai due omini, ai sei posti uguali a DZ.
- **meccaniche:** nel barattolo c'era il cubo. La lancia si posa perché era un regalo, e a letto non si portano i giochi.
- **interfaccia:** «Ti hanno aspettato {n} notti» / «They waited {n} nights for you»; nel riepilogo tre foto invece di due ritratti: ieri, la nera finita; stanotte, quella della torre; e una ancora nera. Traguardi: «Tutti giù per terra» (la fine), «Otto» (i bianchi), «Un foglio solo» (i retri), «Due misure» (le orme), «Ci sei già» (la seconda fine).

## 7. Trappole
1. **Spiegare.** Se un tester dice «ho capito tutto», si toglie un seme. Se dice «ma allora io…», basta così.
2. **Dire «sei tu» due volte.** Il guanto nella foto è l'unica prova. Prima solo indizi, dopo solo silenzio.
3. **La finestra come potere.** Una volta, dieci secondi. Mai un enigma, mai in un'altra stanza.
4. **Il viso.** Né tuo, né di quando eri piccolo. E nessuna immagine generata di bambini passa davanti all'autore.
5. **Far piangere.** Niente musica che dica che cosa provare, niente lacrime, niente abbracci lunghi. Lei è tenera e la porta è chiusa: devono restare vere tutte e due.
6. **Raccontare che cosa è successo** ai ventuno, ai genitori, ai due che mancano. Niente corpi, niente croci.
7. **Aggiungere un posto vuoto** perché «qui ci starebbe bene». Sono dieci.
8. **Una lettera sola:** nomi sulle targhette, un numero sulla torta, «1997» sul quadro. I contrassegni ci sono apposta, e non entrano mai in un enigma: le «forme sui colori» sono un'altra lingua.
9. **Il giallo delle candeline e della lanterna** passa dal taglio al 40% (nodi sotto `jilly_luci`) e dalla lingua dei colori: la torta accesa sta lontana dalla strada, o sembra un riparo.
10. **La treccia che si vede.** Una mano, una sagoma, un occhio: no. Quattro segni, e il capitolo 2.
11. **Il finale montato per ultimo.** È l'inquadratura che uno ha in testa quando scrive la recensione. Volumi grigi subito, o arriva stanco come quello di oggi.
