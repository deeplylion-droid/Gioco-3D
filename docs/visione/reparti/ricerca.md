# Ricerca: a che livello è oggi un horror che stupisce

Reparto `ricerca`, 24 dicembre 2026, sulla 0.6.1. Percorsi relativi a `godot/`. **(M)** misurato oggi su 238 viste di `scatti/occhi_*.jpg` (tolte le 6 che nel banco di scatto guardano fuori dal mondo) e tarato su 12 immagini buone della nostra storia; **(P)** provato; **(S)** stima. I numeri fra quadre sono le fonti, in fondo; ° = letta solo nel riassunto del motore di ricerca. Luminanza da 0 a 100, come nel reparto `luce`. Script da copiare in `tools/griglia/` il primo giorno, lo scratchpad non dura: `/tmp/claude-0/s/039842774802/scratchpad/ricerca/` (`griglia_misure.py`, `zone.py`, `video3.py`, `bordo_sim.py`).

**In tre righe.** Oggi il gioco risponde sì a 4 domande su 30 e prende 5 su 10. Per la pagina di Steam ne servono 27, e nessuna zona sotto il 7. La distanza non si copre aggiungendo: si copre finendo i primi ventun minuti, dando a lei una faccia che regge a un metro, e facendo pagare il biglietto a ogni idea, comprese le nostre.

## 1. Diagnosi

### 1.1 Che cosa fa paura nel 2026, e che cosa stanca

| | Che cosa dicono critica, giocatori e studi | La regola per noi |
|---|---|---|
| 1 | Il direttore di Resident Evil Requiem (89 su OpenCritic, 96% su Steam°): non sapere da dove arriveranno fa più paura dell'incontro; ritmo e tempi cambiano sempre, se no «ci si abitua» [1][2] | Il colpo si guadagna con l'attesa |
| 2 | La creatura più citata non sopporta le stanze illuminate. Impari a rifugiarti nella luce. Poi la luce si spegne [3][4] | Una regola chiara, mantenuta a lungo, tradita una volta |
| 3 | In The Bunker i giocatori dicevano «il generatore è acceso ma a lui non fa niente», finché il mostro non è stato tolto dalla luce [5] | Una regola esiste solo se si vede lui che la subisce |
| 4 | Gli infetti che rifanno il mestiere di prima spaventano perché «sembra di poterci parlare»; una voce che canta in fondo al corridoio è fra i momenti più ricordati [2][4] | Lei ha abitudini, non attacchi |
| 5 | In esplorazione niente musica: sei costretto ad ascoltare [6] | Il silenzio è un suono da scrivere |
| 6 | Il difetto numero uno di Requiem: la seconda metà si fa spettacolo e la tensione muore [8][9]; «prova a fare un po' troppo» [11]. Poi: trova il fusibile, metti il fusibile, spavento al ritorno [7]; soluzioni scritte su un foglio lì accanto [10] | Meno cose. Mai copiare un foglio per aprire una porta |
| 7 | Poppy Playtime 5, voti dei giocatori: le fughe «smettono di fare paura dopo la seconda o la terza», enigmi a riempire, animazioni goffe, 20 dollari per 4 ore [12]. Frictional l'aveva scritto nel 2009: una fuga perde quasi tutto dopo il primo tentativo [13] | Ogni cosa che fa paura ha un tetto |
| 8 | Un mostro che si teletrasporta è «da due soldi»; imprevedibile va bene, inspiegabile no [14]. Finding Frankie, mascotte in un parco acquatico: 59 su OpenCritic, il mostro compare davanti a te [15°] | Lei viaggia davvero, nell'acqua, e si può seguire |
| 9 | Stessa casa con tre luci, 17 persone: la bianca è la più spaventosa, il rosso che lampeggia secondo, il rosso fisso ultimo. «Se tutto è rosso, niente è speciale», e nel troppo buio gli indizi di paura non si vedono (limite: tutti hanno cominciato dalla bianca) [16] | Il rosso è un accento. Buio sì, cieco no [17] |
| 10 | POOLS: nessun mostro, solo piastrelle, eco e acqua «nera da lontano, azzurro chimico da vicino», e inquieta. Cade quando mette manichini e muri che scorrono [18] | L'acqua e il suo suono reggono una zona da soli |
| 11 | MiSide, dolce e poi sbagliato: 98% di 65.800 recensioni, circa 2 milioni di copie stimate [19°] | La tenerezza è il nostro vantaggio, non l'urlo |
| 12 | Nelle recensioni di Steam il gioco più chiamato «spaventoso» (49% su 5.439) ti fa lavorare con le mani mentre succede altro [20]. In laboratorio (60 persone) la risposta del corpo cresce col carico mentale; la paura dichiarata no [21°] | Si colpisce chi sta contando |
| 13 | Demo su Steam: mediana 14 minuti [23]. Una demo rifatta tre volte: chi arriva al minuto 10 passa dal 41 al 73% insegnando una cosa per volta e ripartendo in fretta [24] | Ventun minuti perfetti valgono più di centodieci buoni |
| 14 | 1.208 horror usciti su Steam nel 2025, 39 arrivati a mille recensioni: il 3,2% [25]. Dove l'IA si vede, un quarto di recensioni negative in più ogni positiva; negli attrezzi nessuno protesta [26] | O si riconosce in un'immagine, o non esiste |

**Che cosa fa sembrare economico un gioco**, per chi lo scrive [28][29][33]: luce uguale dappertutto, moduli ripetuti alla stessa distanza, scala sbagliata, nebbia di un colore che non c'entra, riflessi che friggono, tentacoli che passano i muri, facce belle sotto una luce brutta. Ne abbiamo tre su sette: la prima, la seconda, l'ultima.

### 1.2 Il voto di oggi, zona per zona

Dato su scatti e codice, non giocando. **Buio** = viste che passano la classe L o B di `luce`; **cieche** = oltre il 90% dei punti sotto 6; **miniatura** = a 160×90 in grigio almeno il 40% dei blocchi si stacca dal fondo. Le 12 immagini buone passano il buio 12 volte e la miniatura 11 (M).

| Zona | Voto | Buio · cieche · miniatura | Che cosa regge | Che cosa la affonda |
|---|---|---|---|---|
| Menu | 5 | nero 76% · miniatura no | logo, sagoma: si può già stampare | una vetrina ferma, mezzo schermo morto |
| Spot VHS | 6,5 | | idea, ritmo, allegria marcia | voce sintetica, un nero prima e uno dopo |
| Risveglio, squalo | **7,5** | scatti 0.3.19 | controluce viola, sagoma, profondità: la scena più bella che abbiamo | due secondi di nero, poi tutto torna rosso |
| Corridoio, spogliatoi, stanzino | 4,5 | 55 · 20 · 55 | lo stanzino coi suoi colori | nel 55% delle viste c'è una tinta sola; metà dei riquadri è pannello liscio |
| Sala, prima | 5 | 57 · 0 · 35 | piastrelle, palloni, oggetti | il pavimento non c'è, una collana di puntini in fondo |
| Piscina, pozzo | 4 | con la sala | le medusine | dieci minuti in cui non succede niente (`regista`) |
| Onde, sala pompe | 3 | **3 · 62 · 8** | macchine ben modellate | non si vedono (`tecnici_00`-`06`) |
| Corridoi, deposito | 2,5 | 25 · 54 · 25 | l'oblò con lei | rosso o nero, muri a tinta unita (`risalita_00`-`02`) |
| Fiume lento | 6 | scatti di ottobre | roccia calda, acqua che riflette | capannone grigio e nudo; da rifotografare |
| Infermeria | 5,5 | con i corridoi | pavimento, riflessi, sedia a rotelle | una parete verde piatta appena entri |
| Pozze | 5 | scatti 0.3.19 | un'idea che si ricorda | sembrano mattonelle di smalto, non acqua; una scatola nuda |
| Sala al buio | 4 | 62 · 0 · 31 | la bava, la fossa | negli scatti è la sala di prima (il blackout vero manca: `luce`) |
| Acquari, portone | 5 | con la sala | portone e lampadine | i cilindri sono insegne al neon; il bambino non si vede (1.3) |
| Torre | 6,5 | 59 · 11 · 52 | profondità, colore, vertigine | plastica pulita, cielo a strisce |
| Condotte | 6 | 62 · 6 · 62 | verde, piastrelle, bersagli | lei piccola, diritta, illuminata in pieno |
| Tunnel | 2,5 | **2 · 88 · 0** | gli oblò blu | 552 metri senza niente da guardare |
| Portello, bambini | 7 | | il disegno, la posa del cubo | dei sei se ne vedono due |
| **Lei, da vicino** | 5 | | riconoscibile in un attimo | occhio asciutto, capelli in un blocco, una faccia sola (`lei_oblo`) |
| **Media** | **5** | 37 · 34 · 29 | solo il 19% delle viste passa buio, miniatura e colore insieme | |

### 1.3 Quello che la tabella non dice

- **Lei viva arriva tardi.** Oggi fra il minuto 10 e il 17, nella curva nuova al 21. Metà di chi prova una demo se n'è andata al 14.
- **Le apparizioni migliori non hanno un controluce.** Agli acquari il bambino è alto il 12% dello schermo ma il corpo è a 2 e il pavimento dietro a 10 (M, `docs/proposte/storia_fiume/acquari/acquari_2_a_6m_gira_la_testa.jpg`): si vede una scatola posata nel nero.
- **Nessuno, a parte l'autore, ha mai giocato.** La domanda 27 non ha risposta.
- **Da tenere stretto:** la sagoma di Jilly; il disegno finale; i messaggi a disegni; il controllo di posizionamento; il campo visivo regolabile (a Requiem l'hanno rimproverato [7][10]); la grana spenta (M: su video da 2,5 e 6 Mbit il dettaglio scuro resta sopra il 96% senza grana e scende fra il 42 e l'80% con).
- **Il rischio nuovo siamo noi.** Nei 21 documenti consegnati finora: 131 interventi con «prima build» nel titolo; 13 segnali diversi che dicono dove sta lei; 12 ritratti del giocatore; 7 colpi di scena per l'ultimo minuto; 54 animazioni nuove di lei su uno scheletro solo. Uno per uno sono quasi tutti belli. Insieme sono l'errore di Requiem.

## 2. La visione

> Qualcuno compra il gioco per quattro secondi muti: acqua nera, una lampada spezzata in venti pezzi, la lampada che torna intera.
> Lo gioca di notte. Dopo un'ora non guarda più lei, guarda l'acqua. Quando spegne, lascia accesa la luce del corridoio.
> Il giorno dopo ha una frase sola da dire a un amico: «Quando muori, lei ti rimette a letto.»
> L'amico chiede: «E poi?» Lui ci pensa. «Poi ho riguardato il video.»

Tre esami: **l'occhio** (si riconosce in un'immagine), **la notte** (regge due ore senza stancare), **la frase** (si racconta da sola). Tutto quello che non serve a uno dei tre è rumore. Non contesto nessun pilastro: chiedo che ognuno porti la prova.

## 3. Interventi

### 3.1 La griglia: trenta domande · M, 3 giorni · prima build

- **Vive.** L'autore apre una pagina: trenta domande, accanto a ogni sì una foto. Dove c'è un no c'è il nome di chi ci lavora. Nessuno gli dice «è venuto bene»: lo vede.
- **S** scatto, **T** test, **G** giocando. ✱ = eliminatoria. Ultima colonna: oggi.

| | Domanda | Quando è sì | | Oggi |
|---|---|---|---|---|
| **Luce** 1 | In miniatura grigia si capisce che stanza è e dove si va? | giuria cieca 4 su 5; miniatura ≥ 40% | S | no, 29% |
| 2 ✱ | Il nero sta nei buchi e non sulle superfici? | classe L o B di `luce` in ogni vista della strada, zero cieche | S | no, 37% |
| 3 | Ci sono almeno due tinte, e si vede da dove vengono? | mai una sola oltre l'85% dei colorati; una sorgente per luce | S | no |
| **Materia** 4 | A 30 cm regge? | 10 punti di texture per cm o mappa di dettaglio, rilievo in luce radente, nessuna cucitura | S | no |
| 5 | Nessuna macchia, vite o crepa si riconosce due volte nella stessa vista? | giuria cieca, 10 secondi a vista | S | no |
| 6 | Ferro, vetro, gomma, stoffa si distinguono a occhio e a orecchio? | quattro riflessi e quattro suoni diversi, sotto il passo e sotto il getto | S G | no |
| **Acqua** 7 | È la cosa più bella dell'inquadratura? | nello stesso scatto: lampada spezzata nel riflesso, fondo che si perde, bordo bagnato | S | no |
| 8 ✱ | In due secondi, muta, dice calma, lei c'è, lei arriva? | tre filmati, cinque persone, 13 risposte giuste su 15 | G | no |
| 9 | Ti resta addosso dieci secondi quando esci? | gocce, impronte, passi, mani | S G | no, 2 s |
| **Lei e i bambini** 10 | La faccia regge dieci secondi a un metro? | 3.6 | S | no |
| 11 | In controluce a 15 m la riconosci in mezzo secondo? | sagoma nera, 4 su 5; almeno 8 punti di stacco dal fondo | S | **sì** |
| 12 | Prima di fare paura fa una cosa gentile? | un gesto di cura per incontro, mai lo stesso | G | no |
| **Movimento** 13 | Viva non è mai ferma, bambola non si muove mai? | viva: 5 ossa oltre 1 cm in mezzo secondo; bambola: zero; nessun ciclo sotto i 20 s | T | no |
| 14 ✱ | Mani, piedi, tentacoli e cose toccano davvero? | posizionamento verde, meno di 1 cm dentro, piedi che scivolano meno di 2 | T | **sì** |
| 15 | Risponde in meno di due decimi? | getto, luce, rumore, sguardo: primo movimento entro 0,2 s | T | no |
| **Suono** 16 | C'è silenzio vero? | almeno 15 minuti in tutto, uno da 60 s, 30 LU dal silenzio al colpo (`audio`) | T | no |
| 17 | A occhi chiusi sai dov'è l'acqua e dov'è lei? | in cuffia, 6 su 8 | G | no |
| 18 | Nessun suono si riconosce come già sentito? | 5 varianti per quello che torna, mai lo stesso file in 20 s | T | no |
| **Ritmo** 19 | Mai 4 minuti senza una cosa nuova, mai 15 senza riposo? | diario di regia | T | no |
| 20 ✱ | Niente spaventa due volte nello stesso modo? | i tetti (3.5) | T | no |
| 21 ✱ | Dopo la morte giochi entro 5 secondi e rifai meno di 60? | cronometro a ogni checkpoint; 30 nelle fughe | T | no |
| **Schermo** 22 | Si gioca dieci minuti senza leggere una parola? | filmato senza testo | G | **sì** |
| 23 | Ogni schermata è dello stesso gioco? | un carattere, una materia, zero grigi di serie, zero «provvisorio», contrasto 4,5:1 | S T | no |
| 24 | Ci gioca chi ha la nausea, chi confonde i colori, chi non sente? | campo visivo, movimento a zero, lampi ridotti ovunque, didascalie, tasti da cambiare | T | no |
| **Apertura** 25 | Da «Nuova partita» al primo passo mai un caricamento? | nessun nero oltre 0,6 s, nessuna barra | T | no |
| 26 ✱ | Entro 10 minuti hai avuto una meraviglia, una paura e un gesto d'acqua solo nostro? | 4 persone su 5 ne raccontano una senza domande | G | no |
| 27 | Dopo 15 minuti sai dire in una frase che gioco è? | 4 su 5 dicono «acqua» e «lei» | G | mai provato |
| **Menu** 28 | Se non tocchi niente per 40 secondi, succede qualcosa? | tre cambiamenti, l'ultimo riguarda te | S | no |
| 29 | È la prima scena del gioco? | dal clic al corridoio senza stacchi (il modello: premi «Nuova partita» e il menu diventa l'incidente [30]); si ricorda di ieri | T | no |
| 30 | Il fermo immagine è una copertina? | a 231×87 si riconoscono lei e il titolo, 5 su 5 | S | **sì** |

- **Soglie.** Una zona è pronta a 8 su 10 (sì diviso domande che la riguardano) con tutte le eliminatorie sì; con una eliminatoria no il voto si ferma a 5. **Prima build:** minuti 0-21 pronti, e altrove nessun sì che torna no. **Steam:** 27 su 30, tutte le eliminatorie, nessuna zona sotto 7.
- **Chi giudica.** Le T in CI. Le S una **giuria cieca**: cinque agenti nuovi, senza contesto, che vedono solo l'immagine («Che posto è? Dove andresti? Che cosa ti preoccupa?»). Le G cinque persone vere (3.8). Mai chi ha costruito la zona.
- **Come.** `tools/griglia/griglia.py` sulle cartoline di `luce` (`cartoline.json`, `scatti_luce.gd`); risposte in `docs/griglia/<zona>.json` con data, foto e firma, come `posizionamento_eccezioni.json`: il «voluto» lo scrive solo l'autore. **Costo** 17 s di macchina a vista. **Rischio** 2: diventare burocrazia. **Prova** gira sulle 12 buone (almeno 11 verdi) e sulla 0.6.1 (tecnici e tunnel rossi). **Tocca** niente. **Indietro** si toglie il passo dalla CI.

### 3.2 Il biglietto d'ingresso · S, mezza giornata, prima di ogni altra cosa

- **Vive.** Gioca due ore e alla fine ricorda sei cose. Non quaranta. Nessuna stanza cerca di stupirlo due volte.
- **Come.** Ogni intervento dichiara quale no della griglia fa diventare sì. Se nessuno, aspetta. Poi quattro domande: si dice in una frase? Si vede in quattro secondi muti? Regge la seconda volta? È solo nostro? Entra nella prima build solo se si incontra entro il minuto 21, oppure se ripara tutto il gioco in meno di tre giorni.
- **Il taglio che consiglio.** *Ripara tutto:* la tabella colore storta e il tappo alla luce (`post_camera` 3.1, `luce` 1), il silenzio col suo padrone (`audio` 1), la sua luce che entra nell'acqua (`acqua` 1), il getto a ritardo zero (`meccaniche` 1), la morte senza cartelli provvisori (`interfaccia` 1). *Verticale:* menu, apertura, interni, sala, piscina, sala pompe. *Una faccia:* lei a un metro.
- **Le firme.** Provato sulle 21 idee della sezione 4 degli altri: dodici passano tutte e quattro le domande. Di quelle, nei primi ventun minuti ci stanno quattro: i grandi di asciugamano (minuto 3), il pastello bianco (7), il fosfene (21), «ti rimette a posto» (la prima morte). Le altre otto aspettano la loro zona, e guadagnano: cupola, mare che trattiene il fiato, acqua in anticipo, sipario bagnato, finta di dormire, foto ricordo, lumino, quando crede di essere sola.
- **I segnali: tre alla volta.** Uno nel mondo (la lampada che torna intera, col rosa), uno nell'orecchio (le note, il silenzio), uno addosso (la tanica che batte). Gocce, pelo che pende, polso, pulci, lampade sfasate, cupola: ognuno in un posto solo, mai insieme.
- **I ritratti: quattro gradini.** Il riflesso nel menu, CAM 3, la foto ricordo, il foglio finale. **I finali: uno.** L'ultima cosa che si vede e l'ultima che si sente. Il resto va alla seconda partita o al menu dopo i titoli; sceglie `racconto`.
- **Costo** zero. **Rischio** 3: dire di no a cose belle. **Prova** una pagina: idea, no che diventa sì, zona, giorni. **Indietro** ogni idea scartata resta nel suo documento.

### 3.3 Ventun minuti, e la demo che finisce sul lampo · M, 4 giorni · prima build

| Entro | Che cosa è già successo |
|---|---|
| 0:10 | nel menu si è mosso qualcosa che non doveva |
| 1:30 dal clic | la prima paura (lo squalo), e un segno rosa al polso |
| 2:30 | i comandi in mano, e silenzio |
| 4:30 | la gioia: lo zaino spara al primo tocco |
| 7:00 | la meraviglia: la cupola, l'acqua, lei sotto l'unica lampada calda |
| **12:00** (nella curva: 15) | **lei si è mossa** |
| 21:00 | leva, lampo, lei è viva. Nero. Titolo |

- **Vive.** La demo. Tira la leva, la festa muore, nel nero gli resta negli occhi chi non c'era. Quando riapre gli occhi una mano rosa si chiude sul soffitto. Titolo. Sotto: «Ti hanno guardato due volte. Tu loro, nessuna.» Sono le due di notte e vuole il resto.
- **Come.** `tests/collaudo/strada_tempi.gd` scrive le tappe nel diario di regia. Il minuto 12 si raggiunge togliendo faccende, non scene: colpo di getto pieno (`meccaniche`: oggi 23 s di sola pompa), il disegno guida in vista dalla porta, la paperella che nasce a un metro dal suo cerchio (`enigma_giocattoli.gd`, `partenze`). Se a 12:00 il colpo «Si è girata» non è ancora partito, succede la versione piccola (evento 16 del `regista`, la mano spostata). La demo è un preset di esportazione che si ferma dopo `risveglio_sala_pompe.gd`.
- **Costo** GPU zero. **Rischio** 2: tagliare il respiro invece delle faccende. **Prova** `test_primi_minuti.gd`: camminatore più i tempi di prima volta, tappe in ordine e in ritardo al massimo del 20%. **Tocca** niente: i tre giocattoli restano. **Indietro** due numeri.

### 3.4 Una regola si vede in dieci secondi, e tradisce una volta sola · M · prima build

- **Vive.** Rapide, primo scoglio. La mano sale, le dita trovano la roccia asciutta e si fermano come contro un vetro. Tastano. Lasciano cinque aloni che si asciugano, e lei si guarda il palmo. Adesso sai che l'asciutto è tuo, e te l'ha detto lei. Settanta minuti dopo, nella stazione, sotto la porta asciutta passano due dita d'acqua.
- **Come.** Per ogni regola (asciutto, grata, getto, luce coperta, rumore) **lei** fa vedere che la subisce, entro 10 s dalla prima volta: `asciutto_tasta` e `palmo_guarda` nuove, le altre tre ci sono già o sono in `jilly_mente`. Un solo tradimento, dopo almeno tre ripari che hanno mantenuto la promessa: la festa sul fiume (minuto 35, `luce`) è presto; la stazione (102) è il posto giusto. Lei resta nell'acqua: è l'acqua che entra.
- **Costo** due clip. **Rischio** 2. **Prova** la domanda 8, più un filmato muto a cinque persone: «che cosa non può fare?», 4 su 5. **Tocca** «stazione asciutta e sicura»: lo resta per tre minuti su quattro. **Indietro** `stazione_si_bagna = false`.

### 3.5 I tetti · S · prima build

| Che cosa | Oggi | Tetto nel capitolo |
|---|---|---|
| La stessa carica nella fuga | 8-12 volte di fila (`regista`) | 2, e una pausa ogni 3 minuti |
| Fughe | due attaccate, 18 minuti nella curva nuova | due, con un verbo diverso ciascuna |
| Urlo in faccia | a ogni morte | 2: lo squalo e la prima presa |
| Enigmi risolti copiando un foglio | metà | 2 |
| Enigmi sul colore | tre, quattro con le pompe | 2; negli altri basta la forma |
| «Colpisci e si apre» | 13 (`meccaniche`) | 8, in quattro famiglie |
| Zone dove ci si nasconde | nessuna | 1 obbligata: Townfall è piaciuto finché il nascondersi non è diventato la regola [36°] |
| Regole nuove | | una ogni 10 minuti, mai due nella stessa stanza |

- **Vive.** Al terzo spavento non pensa «rieccola». Non sa mai quale carta è rimasta nel mazzo.
- **Come.** `assets/regia/tetti.json`, letto dal diario e da `test_tetti.gd` su una partita camminata: conta e si fa rosso. **Costo** un giorno. **Rischio** 1. **Prova** oggi deve uscire rosso in cinque righe. **Tocca** gli enigmi approvati solo dove si aggiunge la forma. **Indietro** si alza il numero, con la firma dell'autore.

### 3.6 La faccia a un metro · S il banco, L il modello (`jilly_corpo`) · prima build

- **Vive.** Primo oblò. Si ferma e cerca il trucco: la cucitura, la plastica. L'occhio è bagnato e dentro c'è il corridoio, piccolo, con la sua lanterna. Una ciocca è incollata al vetro. La pupilla si stringe. Non è più lui che guarda.
- **Come.** `tests/scatti_faccia.gd`: camera a 1,0 e 0,5 m, tre luci (lampada calda, il suo rosa da sotto, lampo), tre espressioni. Numeri: un riflesso sopra 90 dentro l'iride in ogni luce; pelle con dettaglio a tre scale (2-8, 8-32, 32-128 punti); fra due scatti a mezzo secondo almeno il 3% dei punti del viso cambia se è viva, zero se è bambola. **Lo scatto deve dire quale delle due è:** vinile fuori, viva dentro. Alla giuria: «che cos'è?». Valgono «una bambola che sembra viva» e «una cosa viva che sembra una bambola». Non vale «un pupazzo».
- **Perché qui.** Di Requiem lodano ogni goccia di sudore e ogni capello [11], e con la luce sbagliata le stesse facce diventano «orrende» [33]: metà del viso è luce. **Costo** 0,4 ms (S). **Rischio** 3. **Prova** è il banco stesso. **Tocca** niente: stesso viso. **Indietro** i materiali di oggi.

### 3.7 Colpire chi ha le mani occupate · S · prima build

- **Vive.** Cassaforte: uno, due, tre, quattro clic. È lì che, dietro, la tenda smette di frusciare.
- **Come.** Nel `regista`, `carico` da 0 a 1: +0,5 se una rotella gira o si aspira per un enigma, +0,3 se lo sguardo sta sotto 8° al secondo da 1,2 s, +0,2 con la tanica sotto un quarto. Colpi e scoperte aspettano `carico ≥ 0,6`; a carico basso si lavora di silenzio. Mai mentre si legge, si raccoglie o si è in pausa. **Costo** zero. **Rischio** 2: rovinare l'enigma; il colpo non sposta mai niente di quello che serve. **Prova** `test_regista_mente.gd`: 6 colpi su 10 partono a carico alto. **Tocca** niente. **Indietro** peso a zero.

### 3.8 Cinque persone, una stanza, nessuna parola · S · dopo la prima build

- **Vive.** Un amico dell'autore, cuffie, buio. Nessuno parla. Al minuto 9 si volta di scatto e non c'è niente. L'autore, dietro, lo vede succedere.
- **Come.** Quaranta minuti a testa, telefono puntato sulle mani, `regia_diario.csv` acceso. Poi sei domande: racconta il gioco in una frase; il momento che ti ricordi; **quando hai smesso di avere paura?**; che cosa vuole lei?; dove ti sei perso?; a chi non lo consiglieresti?
- **Sì se:** 5 su 5 arrivano al minuto 10 da soli; 4 su 5 dicono la frase; 3 su 5 nominano lo stesso momento; nessuno dice «già visto»; nella sala al buio si voltano almeno due volte al minuto. **Costo** due sere e una pagina. **Rischio** 1. **Prova** le risposte entrano nella griglia. **Tocca** la prova con persone nuove, già approvata il 15 novembre. **Indietro** niente da togliere.

### 3.9 Sei immagini, quattro secondi, una frase · M · prima build

- **Vive.** Scorre Steam col pollice. Il filmato parte muto [32]. Acqua nera, una lampada rossa in venti pezzi. Si ricompone. Ferma. Si apre qualcosa. Il pollice si ferma.
- **Sei cartoline, sei colori, sei gesti:** metà sopra e metà sotto (menu, petrolio); cupola e lampo sulla sua unica lampada (azzurro e giallo); le pozze accese da sotto e la mano sul grigliato (pastelli); il faro bianco e la platea di teste (bianco); sei paia di piedi sotto la serranda (verde e rosso); la tua ombra davanti, la sua luce dietro (rosa). Se una zona non sa quale delle sue viste finirebbe qui, non è pronta.
- **La frase.** Otto reparti ne hanno scritta una. Consiglio la regola più la svolta: **«L'acqua è sua. Tu hai la pompa. Quando muori, lei ti rimette a letto.»** Dice che cosa si fa, chi c'è e perché non si dorme.
- **Come.** Scatti dal gioco, niente ritocchi; `tools/griglia/pagina.py` compone il foglio a 1920, 460×215 e 160×90. **Costo** 2 giorni. **Rischio** 1. **Prova** giuria: fra venti miniature di horror, 4 su 5 indicano la nostra come «quella dell'acqua». **Tocca** niente. **Indietro** si cambia foglio.

### 3.10 Dove si vede la macchina, si rifà a mano · M · prima di Steam

- **Vive.** Niente. Nessuno scrive «è fatto con l'IA» sotto il filmato.
- **Come.** `tools/griglia/inventario.py`: per ogni file visibile o udibile da dove viene (Meshy, sintesi, CC0, a mano), da `assets_src/`; serve anche al testo da dichiarare. Giuria cieca su 40 ritagli a 30 cm: «quali li ha fatti una macchina?». Quello che due su cinque indicano si rifà in Blender o col pastello. La voce dello spot la registra una persona (deciso il 15 novembre): è il primo suono umano del gioco e oggi non lo è. **Costo** 3-5 giorni. **Rischio** 2. **Prova** l'elenco vuoto. **Tocca** i manifesti che l'autore stesso ha riconosciuto a ottobre. **Indietro** gli originali restano.

## 4. L'idea che nessuno si aspetta: «Guarda a sinistra»

Infermeria. Giri la rotella: uno, due, tre, quattro. Sul bordo sinistro dello schermo, all'altezza del materasso, la tenda si scosta di una mano. Due bottoni d'ottone. Guardano la rotella anche loro. A ogni clic la testa si inclina di un dito. Tre secondi. Poi la tenda ricade.

Nessun suono. Il gioco non te lo dirà mai. Se giochi da solo non lo saprai. Se c'è qualcuno seduto accanto a te, ha appena gridato.

- **Perché funziona.** Metà delle persone non vede un gorilla che attraversa lo schermo per nove secondi, se intanto conta dei passaggi di palla [22]. Chi conta è cieco; chi guarda chi conta, no. Gli horror piccoli che hanno sfondato li ha portati chi li guardava giocare [37°], e The Exit 8 ha superato il milione vendendo solo il gusto di accorgersi [35°]. Qui il pubblico vede un altro gioco: più lungo, e peggiore.
- **Sei volte, e sono sempre di più.** (1) *Stanzino*, allacci lo zaino: dietro la rete della porta passa una testa quadrata e si ferma. (2) *Sala*, spingi la paperella: in cima allo scivolo qualcuno dondola le gambe, a tempo con la nave. (3) *Infermeria*, la rotella. (4) *Pozze*, aspiri: nel vetro della porta stagna, una faccina disegnata. (5) *Magazzino*, infili la tessera: in cima ai bancali tre sagome a pancia in giù, il mento sulle mani. (6) *Torre*, miri al disco: sulla balconata di fronte sono in sei, per mano. L'ultimo ti saluta.
- **Alla fine.** Sotto il riepilogo, sei occhi a pastello: aperti quelli che hai incrociato, chiusi gli altri. **«Ti hanno guardato sei volte. Tu loro, nessuna.»** Ed è lì che uno riapre il video.
- **Se ti volti** non è un fantasma: ha un ritardo da bambino, 0,35 s, poi si tira giù. Chi è svelto prende l'ultima mezza testa, e l'occhio si apre.
- **Come.** `BambinoSfuggita` (`scripts/creature/bambino_sfuggita.gd`) sa già comparire fuori vista, farsi guardare, scappare e salvarsi: prende un modo `SUL_BORDO`. Fra 2-3 `Marker3D` per posto sceglie quello che con `unproject_position` cade fra il 62 e il 92% del mezzo schermo (33-45° dal mirino a campo 62), senza muri in mezzo, con una luce dietro e almeno 8 punti di stacco; parte solo con `carico ≥ 0,6` (3.7); dura 2,2-3,5 s; entra ed esce da dietro qualcosa, mai in dissolvenza. Fra 6 e 14 m un bambino è alto fra il 17 e il 7% dello schermo: 120-51 punti anche in un video a 720. `Interactor` e `CassaforteRotelle` dicono che le mani sono occupate; sei bit salvati coi checkpoint; `riepilogo_capitolo.gd` disegna gli occhi.
- **Quanto si nota (P, sguardo simulato, 4.000 prove per caso):** chi gioca se ne accorge 0,2-0,7 volte su sei; dalla metà a tre quarti delle persone, mai. Dalla seconda partita sai che ci sono, e non sai dove.
- **Costo** GPU quasi zero, due modelli che ci sono già. **Taglia** M, 4 giorni. **Rischio** 2: se uno solo si vede bene, è finita. **Prova.** `test_bordo.gd`: 200 lavori finti per posto, sagoma nella fascia per il 90% del tempo, mai sotto i 18° dal mirino, sparita entro 0,6 s dallo sguardo. `scatti_bordo.gd` e due giurie con la stessa immagine: a «che cosa sta facendo?» al massimo 1 su 5 nomina il bambino; a «c'è qualcuno?» lo trovano tutti.
- **Tocca** i bambini visti di sfuggita (25 ottobre): stesso spirito; sono sei delle dodici apparizioni di `bambini_squalo` e `regista`, non sei in più. **Indietro** `sul_bordo = false`.
- **La frase per Steam:** «Giocalo con qualcuno accanto. Vedrà cose che tu non vedi.»

## 5. Asset nuovi
- **Modelli e animazioni:** nessun modello. Due pose ai bambini in Blender (`pancia_a_terra`, `tenda_scosta`; `seduto_vuoto` e `per_mano` sono già di `bambini_squalo`); due clip a lei (`asciutto_tasta`, `palmo_guarda`).
- **Pastello**, con `assets_src/scarabocchi/pastello.py`: sei occhi aperti e sei chiusi.
- **Script:** `tools/griglia/` (metà già scritta), sei test o banchi di scatto. **Suoni:** la voce dello spot, registrata da una persona. Nient'altro.

## 6. Che cosa serve dagli altri reparti
- **Tutti:** una riga per intervento con il no che diventa sì; una cartolina per zona; nessun segnale nuovo su dove sta lei senza toglierne uno.
- **luce:** `cartoline.json` e gli scatti del blackout vero; un controluce per ogni apparizione, almeno 8 punti di stacco. **acqua:** i tre filmati muti della domanda 8 e i quattro secondi del trailer. **materiali:** la lista delle superfici da guardare a 30 cm.
- **jilly_corpo:** il foglio della faccia come primo lavoro, prima di ogni clip. **jilly_mente:** lei che subisce ogni regola; l'ordine delle 54 clip, dalle dieci che si vedono prima del minuto 21. **bambini_squalo:** sei apparizioni su dodici sul bordo.
- **regista:** `carico`, i tetti, il diario, la regola del minuto 12. **audio:** i numeri di 16-18 in CI. **racconto:** quattro ritratti, un finale, la frase.
- **menu:** resti una scena e non diventi un enigma: a ottobre è uscita la demo di «The Main Menu», dove i comandi del menu cambiano la stanza [31]. **apertura:** le tappe fino a 2:30. **interfaccia:** gli occhi nel riepilogo; le voci della 24.
- **post_camera:** grana spenta di serie e nessun rumore a tutto schermo che cambia a ogni fotogramma: chi guarda in video perde il buio. **mani:** respiro e panico con misura; a Requiem lo rimproverano [10].
- **meccaniche, torre_inseguimento, tunnel:** otto bersagli in quattro famiglie, ripartenza entro 5 s. **tecnica:** la griglia in CI, il preset di esportazione della demo. **atmosfera:** niente.

## 7. Trappole
1. **La griglia che si compila da sola.** Una domanda che per due build non cambia una decisione si toglie. Trenta è un massimo.
2. **Passare l'esame accendendo la luce.** Vale la regola di `luce`: se il riempimento da solo passa, la zona è bocciata.
3. **Confondere «di più» con «meglio».** Ogni sì a un'idea è un no a finire quella accanto.
4. **Vestirsi da Requiem.** Il metro è la cura. Niente fusibili, stanze sicure coi bauli, infermiere che cantano. Se una scena ricorda un gioco, si cambia la scena.
5. **I trucchi pronti:** manichini, muri che scorrono, corridoi che si ripetono, mostri dietro lo specchio. Un critico di POOLS li chiama scorciatoie [18].
6. **Il nascondino che si allunga.** Fermi dietro una cassa per venti minuti non è paura, è attesa del turno.
7. **Allungare per superare le due ore.** Con 110 minuti il capitolo si finisce dentro la finestra del rimborso di Steam: un horror da 90 minuti, con buone recensioni, ne è morto [27]. Prezzo, primo capitolo gratis o contenuti da seconda partita li decide l'autore. Il riempitivo no: è la prima accusa che fanno a Poppy.
8. **Spiegare la storia** per dare materiale ai teorici: è l'esca che stanca del genere. Si suggerisce, e si smette un attimo prima.
9. **Fidarsi troppo di questi numeri.** Molte fonti sono blog, stime di vendita, prove con poche persone; Eurogamer e IGN li ho letti solo di seconda mano [9]. Indicano una direzione. La verità la dicono le cinque persone nella stanza.

## Fonti
[1] thestar.com.my/tech/tech-news/2026/03/15/resident-evil-requiem039s-addictive-fear-is-keenly-calibrated · [2] gamingbolt.com/resident-evil-requiems-zombies-repeat-human-actions-because-its-creepier-says-director
[3] gamerant.com/resident-evil-requiem-re9-how-escape-deal-girl-shadow-ghost · [4] gamingbible.com/list/news/resident-evil-requiem-ranking-scariest-moments-938595-20260310 · [5] superjumpmagazine.com/the-making-of-amnesia-the-bunker
[6] playscored.com/review/resident-evil-requiem · [7] finalboss.io/12-hours-with-resident-evil-requiem-gorgeous-safe · [8] thebetanetwork.net/articles/resident-evil-requiem-review · [9] perthro.io/blog/2026-06-11-resident-evil-requiem-review-deep-dive-critics
[10] waytoomany.games/2026/03/03/review-resident-evil-requiem · [11] wccftech.com/review/resident-evil-requiem-encyclopedia-evil · [12] metacritic.com/game/poppy-playtime-chapter-5/user-reviews · [13] frictionalgames.com/2009-07-a-history-of-violence-part-3
[14] gamestudies.org/2002/articles/jaroslav_svelch · [15] opencritic.com/game/17553/finding-frankie · [16] uu.diva-portal.org/smash/get/diva2:1668274/FULLTEXT01.pdf · [17] book.leveldesignbook.com/process/lighting/darkness
[18] thumbsticks.com/pools-review · [19] wnhub.io/news/finance/item-46762 · [20] atvtoday.co.uk/318493-spooky-time · [21] researchgate.net/publication/374201900 · [22] neuroscientificallychallenged.com/posts/invisible-gorilla-1999-harvard-study
[23] steampageanalyzer.com/blog/how-long-should-a-steam-demo-be · [24] gamineai.com/blog/we-rebuilt-the-first-10-minutes-of-our-demo-three-times-retention-notes-from-real-playtests · [25] howtomarketagame.com/2026/01/27/what-the-hell-happened-in-2025
[26] indieforgames.com/steam-ai-art-backlash · [27] kotaku.com/steams-two-hour-refund-policy-forces-horror-developer-i-1847568067 · [28] pcgamesn.com/still-wakes-the-deep/review · [29] itechguides.com/how-to-make-a-horror-game-look-convincing-on-a-small-budget-a-practical-visual-recipe
[30] pcgamer.com/our-favorite-title-screens-and-main-menus-in-pc-gaming · [31] horror-gaming.com/the-main-menu-a-psychological-horror-game-where-the-menu-controls-the-room · [32] steampageanalyzer.com/blog/steam-trailer-best-practices
[33] resetera.com/threads/digital-foundry-how-resident-evil-requiem-pc-path-tracing-amplifies-the-horror.1459834/page-3 · [35] uk.news.yahoo.com/exit-8-went-indie-game-184952179.html · [36] opencritic.com/game/20763/silent-hill-townfall/reviews · [37] gamesradar.com/games/horror/this-is-incredibly-rare-how-mouthwashing-quietly-became-2024s-breakout-horror-hit
