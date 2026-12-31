# Documento di progetto (GDD)

Titolo: **Jilly Jubilee** (scelta dell'utente, 22 ottobre: "Sì, chiamiamolo Jilly Jubilee"), come la mascotte. Prima era "Splash Lagoon", che resta il nome provvisorio del parco nel gioco. Il logo è **A, l'insegna del parco rovinata** (scelta dell'utente, 22 ottobre: "Senti usiamo l'A di prima", dopo il secondo giro D/E/F): "Jilly" in corsivo corallo e "JUBILEE" in oro su un nastro blu, con stelle e una piccola medusa, come insegna, targa e manifesto del parco, ma con lo smalto saltato fino alla ruggine, colature e crepe. Va nella schermata del titolo com'era nella prova che ha visto (`titolo_a.jpg`, in alto a sinistra sopra "Capitolo 1 · demo" e il menu). Scartati: B anni '90 e C horror del primo giro, D neon, E titolo da film e F disegno a pastelli del secondo giro. Le voci segnate **Da decidere** vanno proposte all'utente, con immagini o render e 2-3 opzioni, prima di andare avanti. **Sfondo della schermata del titolo: A+B** (scelta dell'utente, 22 ottobre): sopra la statua la cupola di vetro dell'acquapark con la pioggia, che a ogni lampo accende vetro e travi e mostra la sagoma della torre degli scivoli; ai suoi piedi l'acqua allagata con le gocce, la paperella, il pallone e l'insegna di Jilly che sfarfalla. La camera resta com'era (l'acqua quasi non si vede: scelta b). Scartate B+C e tutte e tre insieme. **Più buio** (richiesta dell'utente, 23 ottobre: "il background di jilly è troppo chiaro, deve essere più buio"): fra un lampo e l'altro circa metà della luce di prima, con Jilly leggibile in sagoma (approvato: "va bene"), e il lampo più debole, perché "durante i lampi si schiarisce troppo": la luce del lampo è circa la metà, con la cupola e la torre ancora in sagoma (approvato: "si va bene così"). È nella v0.3.11.

## Regola d'oro

Le scelte di **stile, trama e design** le decide l'utente: si preparano proposte e si aspetta il suo via, soprattutto all'inizio. Il lavoro tecnico (strumenti, pipeline, codice, ottimizzazione) si può fare liberamente.

## Genere e riferimenti

- Horror in prima persona del genere "mascot horror": Poppy Playtime capitolo 1, FNAF, Garten of Banban.
- L'idea di fondo è l'innocenza tradita: un posto fatto per far felici i bambini, con mascotte simpatiche, diventa una trappola.
- Gioco a sé, per PC, fatto con Godot 4. Modelli creati con Meshy (API) e Blender (script `bpy`).

## Ambientazione (decisa)

- Una **nave da crociera per famiglie** anni '90, abbandonata.
- **Capitolo 1**: l'**acquapark coperto** della nave.
- Per i capitoli successivi sono stati proposti teatro, club dei bambini e sala macchine (**da decidere**).

## Stile visivo (deciso)

- Base: **stile A, realistico e cupo** (`docs/concept/ambiente_A_realistico.jpg`). Luci d'emergenza rosse, neon che sfarfallano, nebbia bassa, piastrelle bagnate, ruggine, vernice scrostata, cupola di vetro con il mare in tempesta di notte.
- Ci vanno sopra i **giocattoli e i cartelloni colorati e saturi dello stile B** (`docs/concept/ambiente_B_colorato.jpg`): ogni tanto spunta un colore allegro, e inquieta di più.
- Anche lo **stile C**, anni '90 con pastelli sbiaditi (`docs/concept/ambiente_C_anni90.jpg`), va bene per alcune zone.
- L'atmosfera la fanno soprattutto **luci, nebbia e post-processing**, e l'utente è d'accordo.
- **L'acqua deve essere resa benissimo** (lo ha chiesto l'utente): riflessi, trasparenza, caustiche, schizzi, superfici bagnate, livello che sale e scende davvero.

## Trama (decisa)

- Il giocatore **si sveglia a bordo**, senza spiegazioni e senza prologhi lunghi. Il mistero resta.
- I nomi sono la nave *Jubilee*, la compagnia *Wonderwave Cruises* e l'acquapark *Splash Lagoon*: **confermati dall'utente il 22 ottobre** per lo spot della crociera, dove li dice lo speaker. Nei cartelli del parco resta la regola: solo disegni, e per scritto solo il nome di Jilly Jubilee.

### Lore nascosta (decisa dall'utente)

- La crociera **è naufragata**.
- **Un gruppo di bambini** a bordo è sopravvissuto, cavandosela da solo.
- **Un mostro marino ha preso possesso della bambola-mascotte** (la nostra medusa) e negli anni **li ha cresciuti e allevati**.
- Il gioco non la racconta in modo esplicito. Si scopre **solo in parte** con le Polaroid da collezione: nel capitolo 1 ce ne sono 10, e insieme non rivelano tutto.

### Creature minori: i bambini (decise dall'utente, aspetto da decidere)

- Sono i bambini cresciuti dal mostro, e compaiono **già nel capitolo 1**, magari solo **viste di sfuggita**.
- **Da decidere**, con proposte all'utente: aspetto, quanti sono, che età hanno ora, cosa fanno, dove e come si vedono nel capitolo 1.
- Vincoli fissi: sempre vestiti, niente nudità, niente gore e niente violenza esplicita sui bambini. Fanno paura con la postura, le maschere, gli occhi e il modo di muoversi.
- **Primi due bambini (decisi dall'utente, 14 ottobre)**, ispirati ai disegni di Maniani (l'utente dichiara di avere i diritti) ma nel nostro stile marittimo. Modelli in `assets_src/bambini/`.
  - **Il bambino col cubo**: in testa ha un cubo di **piastrelle da piscina** crepato, con cirripedi e alghe e una faccina carina disegnata. Quando si rivela, il cubo si apre e mostra una massa di tentacoli rosa traslucidi con **occhi gialli**. Il primo corpo era "troppo pacioccone". Rifatto il 15 ottobre: bambino magro di 7-9 anni, un po' curvo, con una muta da sub consumata (render inviato all'utente, in attesa di riscontro; il primo corpo è in `scartati/`).
  - **L'agnellino**: un peluche cucito, zuppo e macchiato di sale, con bottoni d'ottone al posto degli occhi e un fiocco alla marinara. Quando si rivela, il muso si spacca e mostra **un unico grande occhio**, scelto dall'utente. La testa di lupo resta solo come alternativa.
  - **Idea dell'utente (17 ottobre), da sviluppare**: la medusa ha modificato l'agnellino con i suoi geni e ora brilla al buio, come le pecore vere rese fluorescenti con un gene di medusa. Scelta del 18 ottobre: **variante B**, tutto il pelo brilla a chiazze del rosa dei tentacoli, più forte sul muso. Con la torcia addosso non si nota.

## Qualità grafica: prima di tutto (deciso dall'utente, 15 ottobre, dopo aver giocato la v0.2.0)

- **Non si fanno altri ambienti finché la qualità non è quella giusta.** Si lavora su un pezzo campione (corridoio del risveglio, zona davanti allo stanzino dei bagnini con il tornello) finché l'utente non lo approva; poi si porta tutto allo stesso livello.
- **Pezzo campione approvato dall'utente (15 ottobre)**: il "dopo" del confronto (modelli Meshy di ambienti-1 più la luce nuova di grafica, `docs/report/render_grafica/campione/combinato_*.jpg`). "Belle le luci e anche le grafiche". Lo giudicherà meglio in gioco. Questo è il livello minimo per tutto il resto: ora si porta la sala principale allo stesso livello, poi si va avanti con gli ambienti nuovi.
- **Grana della pellicola e glow spenti di serie** (deciso dall'utente giocando la v0.2.1, 15 ottobre): li ha spenti e gli piace di più. Restano attivabili dalle opzioni.
- Bocciato nella v0.2.0: forme troppo squadrate, texture che si ripetono troppo (soprattutto nel corridoio), tornello in bassissima definizione. I modelli devono essere di qualità vera: per oggetti e arredi si usa Meshy ad alta risoluzione, come deciso all'inizio.
- Luce e immagine: l'immagine è offuscata e piatta. Servono ombre, profondità, antialiasing nitido, profondità di campo e l'atmosfera giusta.
- La luce della torcia è troppo forte e brutta: va studiata diversamente.
- I poster si vede che sono generati con l'IA: serve un altro stile (da decidere più avanti).
- **Da fare più avanti (richiesta dell'utente, 16 ottobre)**: i poster grandi, e anche dei piccoli volantini da mettere in giro sulle pareti, con gli eventi e i manifesti della crociera. Stile e contenuti si propongono all'utente.

## Principi di livello (deciso dall'utente, 15 ottobre)

- **Il giocatore deve sentirsi guidato**: obiettivi chiari e oggetti da usare ben segnalati.
- **Niente backtracking**: non si torna indietro per strade già fatte.
- **Sempre un ambiente nuovo**: dopo ogni parte si entra in un posto mai visto, per esempio passando un cancello importante rimasto chiuso fino a quel momento.
- Le risposte al questionario del 15 ottobre sono in `docs/riscontri/2026-10-15_questionario.md`.
- **Ambienti nuovi pieni da subito** (17 ottobre): ogni ambiente nuovo si fa già pieno e credibile dalla prima proposta, tenendo conto di tutte le correzioni fatte finora. Niente prop messi in modo insensato: niente oggetti appesi al nulla o storti rispetto al muro, niente compenetrazioni, niente oggetti davanti a quello che devono lasciare libero, niente ripetizioni evidenti.

## Scelte del 16 ottobre (pagina delle proposte)

Risposte complete, con le note parola per parola, in `docs/riscontri/2026-10-16_proposte.md`.

- **Torcia**: sincronizzata con lo sguardo, cono di 40°, luce più uniforme. Approvata, ma l'utente la vuole rivedere in gioco.
- **Interni**: approvati il vetro del primo pulsante con le crepe e la turbina nuova del cancello. **Da rifare**:
  - la lamiera vicino all'estintore va tolta di lì del tutto;
  - le valvole rosse vanno sul tubo con lo stesso diametro della sezione con la valvola.
- **Sala principale**: approvati il soppalco tolto (neon, fari e cartelloni sulle pareti) e il cordone chiuso tutto intorno alla vasca della medusa, con un muro invisibile alto 2,5 m.
- **Medusa**:
  - approvate le 17 file di denti dentro la bocca;
  - l'occhio che si chiude (easter egg, circa 5 secondi quando le spruzzi la faccia) ha una palpebra sola che scende dall'alto, come negli occhi delle bambole;
  - voce della tappa 8: la versione gutturale.
- **Area bimbi**: disposizione 1. La struttura sta nell'angolo con la scala verso chi arriva, lo scivolo scende nella vasca piccola e due funghi sono nella piazza.
- **Piscina a onde (tappa 5)**:
  - si svuota con lo zaino in circa **30 secondi, 4 zainate**;
  - l'acqua sparata dentro la vasca ci torna, quindi va sparata fuori;
  - niente scritte a schermo;
  - l'acqua resta torbida com'è, ma ci nuotano **micro medusine luminose di vari colori** che attirano l'attenzione: si aspirano con l'acqua e si sparano via;
  - pulsante della botola: versione A, un fungo rosso su una cassetta gialla con il lampeggiante giallo, che diventa verde quando lo colpisci.
- **Sala pompe**: approvati la leva nuova, il cavo dalla leva al chiavistello, i tubi colorati dalle turbine alla chiusura stagna e lo schermo della TV appoggiato sul vetro.
- **Tappa 7**: dopo la sala pompe si risale dal **magazzino dei gonfiabili** (proposta B). Si esce da una serranda nell'angolo sud-ovest della sala e la scia va lungo il muro fino all'area bimbi.
- **Tappa 8**:
  - lei resta affacciata finché non la guardi bene per 2 secondi (entro 18°, a meno di 14 m, senza ostacoli), poi dopo 6 secondi scivola sotto;
  - la scia e la bava rosa sono **visibili al 75%**, cioè un po' trasparenti.
- **Suoni nuovi** (seconda pagina dello stesso giorno):
  - piscina che si svuota: gorgo;
  - pulsante della botola: richiamo, con un jingle giocattolo che cala e un bi-bu insieme al lampeggiante;
  - micro medusine: tintinnii di vetro;
  - portone: motore e rulli.
  L'utente ha notato le bollicine nel fondo della pioggia sulla cupola: si tolgono.
- **Ritocchi approvati (terza pagina)**:
  - il portone della torre si apre da solo dopo la tappa 8;
  - le micro medusine vanno bene così;
  - la pioggia resta senza bollicine;
  - i passi bagnati non hanno più le goccioline.
- **Dopo la tappa 8**: la sala della torre è dietro la parete est (versione 2). Si entra da un portone scorrevole con la torre dipinta e le bande a strisce, **senza il cartello sopra**. L'interno della sala, gli scivoli nuovi e i bambini della balconata si propongono a parte.

## Prova della v0.3.1 (16 ottobre)

L'utente ha giocato la v0.3.1. Il messaggio completo, parola per parola, è in `docs/riscontri/2026-10-16_prova_v031.md`. Le sue richieste:
- **Vaschetta lava-piedi davanti ai tornelli**: si riempie di nuovo quando la svuoti.
- **Portellone della piscina a onde**: deve notarsi di più, per esempio con una luce che si veda attraverso l'acqua. A piscina vuota deve restare all'asciutto.
- **I due cancelli stagni dopo la scala**: si aprono da soli al tuo passaggio, con un suono metallico forte.
- **Stanza dei generatori (sala pompe)**: l'acqua lì non si esaurisce mai. La scaletta della vasca deve far risalire.
- **Serranda di sud-ovest (tappa 7)**: resta chiusa finché non risali dal magazzino.
- **Strada di risalita**: è troppo vuota e brutta. Va arredata, con un'apparizione dei bambini mostriciattoli. Prima si mostra all'utente.
- **Scia di bava (tappa 8)**: parte dalla vasca centrale della sala, dove la medusa stava affacciata.
- **Medusa nella fossa dell'area bimbi (tappa 8)**: è già affacciata quando arrivi. Nel jumpscare guarda la camera da qualsiasi lato ti avvicini.

## Lo zaino (scelte del 16 ottobre, quarta pagina)

- **Getto**: B, "potenziata". Prima di partire c'è una carica di 0,35 s in cui la lancia trema, poi un getto grosso con rinculo e un ventaglio di spruzzi all'impatto. L'aspirazione è una colonna d'acqua che si torce fino all'ugello. Suoni della versione B.
- **Lancia**: C1, industriale, arancio antincendio e giallo, tenuta con **una mano**. Sopra la canna c'è la finestrella con il livello del serbatoio.

## Prova della v0.3.2 (16 ottobre)

L'utente ha giocato la v0.3.2. Le sue parole, punto per punto, sono in `docs/riscontri/2026-10-16_prova_v032.md`. Le richieste sono queste:
- **Musichetta in loop**: va tolta. Era il bi-bu del pulsante della botola, che si ripeteva col lampeggiante: ora resta solo il jingle, una volta.
- **Torcia**: 20% di luce in meno.
- **Luce del portellone**: va giù sul portellone, sotto l'acqua, non sopra.
- **Difetti**: il soffitto storto nel corridoio iniziale, i puntini bianchi nella cupola, la scia rosa che si interrompe (deve essere continua) e lo scivolo giallo che si attraversa.
- **Jumpscare della medusa**: più movimentato (scosse, effetto glitch) e rumoroso (un urlo alla FNAF). Si propone prima di metterlo nel gioco.
- **Quando sparisce nella fossa dell'area bimbi**: un'esplosione d'acqua la avvolge completamente, poi sparisce. Si propone prima.
- **Entrata della sala**: nei due angoli verso la prima entrata ci vanno due pile alte quasi fino al soffitto, una di palloni da spiaggia gonfi e sgonfi e una di scatoloni di vari colori. Si propone prima, con scatti dal gioco.

## Scelte del 17 ottobre (pagina delle scelte)

Risposte complete, con le note parola per parola, in `docs/riscontri/2026-10-17_scelte.md`.

- **Strada di risalita (tappa 7)**: l'arredo è un misto delle proposte A (deposito della festa) e B (manutenzione), con i modelli più riusciti dell'una e dell'altra. I bambini compaiono una volta: l'agnellino aspetta in cima alla scala del corridoio C2, inclina la testa quando lo guardi e scappa avanti dove devi andare.
- **Sala grande, vicino alla prima entrata**: entrando, a destra (sud-est) c'è la pila di palloni da spiaggia dentro la rete da carico, a sinistra (sud-ovest) la pila di scatoloni. Sono alte circa 10 m.
- **Area bimbi**: la variante HD ridisegnata, con la disposizione 1 di prima.
- **Jumpscare della medusa**: A, glitch forte, con l'urlo al massimo del volume.
- **Quando sparisce nella fossa (tappa 8)**: A, un geyser d'acqua. L'acqua non deve essere trasparente: deve coprirla del tutto mentre sparisce.

## Prova della v0.3.4 (17 ottobre)

Parole dell'utente in `docs/riscontri/2026-10-17_prova_v034.md`.
- **Tappa 8, nuova regola**: lei resta affacciata alla fossa finché non la spruzzi con la lancia. Appena il getto la colpisce, parte subito il geyser e lei sparisce. Questo prende il posto della regola del 16 ottobre ("la guardi 2 secondi, poi dopo 6 secondi scivola sotto").
- **L'agnellino della risalita** scappa molto più veloce: non lo devi mai raggiungere né vedere mentre sparisce.
- **Niente scatti al primo uso**: aspirazione, getto e geyser non devono bloccare il gioco la prima volta.
- **La pila di palloni** all'entrata della sala va senza rete: un mucchio a piramide, con la base molto più larga, appoggiato nell'angolo.

## Prova della v0.3.5 (18 ottobre)

Parole dell'utente in `docs/riscontri/2026-10-18_prova_v035.md`.
- **Niente scatti al primo uso**: per l'aspirazione e il geyser è risolto. Resta da risolvere per il primo spruzzo dello zaino.
- **Suoni più bassi**: tutto il suono è 20 dB più basso, e il massimo ora suona come il 10% a cui l'utente teneva il volume generale. Gli equilibri tra i suoni non cambiano, e il volume generale del menu resta regolabile.
- **Torcia**: un altro 50% di luce in meno, dopo il 20% del 17 ottobre.
- **Niente torcia** (decisione dell'utente, 18 ottobre sera): "togliamo la torcia". Le luci in più le indica lui. Per ora sono due: una lampada bianca a soffitto sopra la pozza d'acqua davanti ai tornelli e una luce rossa lampeggiante prima del portone stagno n. 1. I bambini scappano solo se ti avvicini troppo.
- **La torcia torna** (richiesta dell'utente, 21 ottobre): "nella prossima build mettimi la flashlight ma riducila di intensità di un ulteriore 50% dopo l'ultima riduzione che avevamo fatto". Quindi torna il tasto F, con l'energia dimezzata da 2,8 a 1,4. Le due luci aggiunte il 18 ottobre restano. I bambini continuano a scappare solo se ti avvicini troppo, non dalla luce della torcia ("lascia come ora").
- **Via di nuovo la torcia, e luci bianche al 40% fisse** (decisione dell'utente, 23 ottobre, giocando la v0.3.11): "la torcia la togliamo, le luci a 40% vanno bene quindi via la scelta e restano così".
  - Niente torcia: niente tasto F e niente riga nei comandi.
  - Tutte le luci bianche (lampade, neon, plafoniere) stanno al 40%, e non c'è più il tasto F7 per cambiarle.
  - Come il 18 ottobre, le luci in più dove non si vede la strada le decide l'utente: il collaudo fa il giro intero al buio e gli si propongono i punti.
  - Lo fa grafica, prima delle altre correzioni.
  - Giro al buio: i tre punti più bui (la scala del pozzo, il lato sinistro della sala pompe, il lato destro dell'area bimbi) restano così, senza luci in più ("Lasciamo così quei 3").
  - Nel giro al buio del collaudo l'unica cosa che non si trovava era la Polaroid 2, sul ripiano alto dell'armadietto aperto degli spogliatoi. Scelta dell'utente (A, 23 ottobre): va attaccata con lo scotch fuori dallo sportello di un armadietto, all'altezza delle feritoie, dove arriva la luce rossa.
- **Menu**: la medusa va inquadrata in modo che la faccia resti sempre visibile, dall'inizio dell'animazione.
- **Il geyser della tappa 8** è di bassa qualità e va rifatto. L'idea resta quella del 17 ottobre: una colonna d'acqua bianca, non trasparente, che la avvolge e poi ricade come pioggia pesante.
  - **Scelta del 19 ottobre: la V1**, cioè la colonna simulata con Mantaflow e portata in Godot come sequenza di mesh 3D, giusta da ogni lato (lavoro/ambienti-1, 867d33c e successivi). La V2, un flipbook su un piano, è stata scartata. Resta da togliere il punto bianco al centro della colonna, che si vede in tutte e due.
  - **Riserva approvata dall'utente** (21 ottobre): "se non riusciamo a essere soddisfatti col geyser possiamo eliminarlo e fare un'animazione di tuffo verso il basso di Jilly". Se la V1 nel gioco non convince, al posto del geyser lei si tuffa verso il basso nella fossa.
  - **Si passa al tuffo** (decisione del coordinatore, 22 ottobre notte, come autorizzato dall'utente). Nel gioco la V1 ha dei buchi da cui si vedono l'occhio e il viso di lei proprio mentre sparisce, ed è rosa a grumi, più gelatina che acqua. Chiuderli vorrebbe dire rifare la simulazione, giorni di lavoro con un risultato incerto. La V1 resta da parte nel branch lavoro/ambienti-1. Fino al tuffo resta il geyser di prima (GeyserFossa).
  - **Il tuffo: scelta A, di testa** (scelta dell'utente, 22 ottobre). Si spinge sulle mani sul bordo, ti guarda un'ultima volta, si inarca e si tuffa di testa nella fossa; i tentacoli entrano per ultimi, come una frusta. Le parti comuni sono già fatte: schizzo all'entrata, onde, tonfo, e lei che sparisce solo quando è tutta sotto. Lo schizzo su misura (corona alta, gocce grosse, schiuma bianca) si fa insieme all'animazione. Scartate: B "da medusa" e C all'indietro. **Il tuffo nel gioco, approvato dall'utente** (22 ottobre, "Approvo così"): lo schizzo è acqua bianca che si rompe in fili e spruzzi, con gocce chiare e tante alla fine; i tentacoli restano dietro di lei ed entrano per ultimi.
  - **Riscontro dell'utente sulla v0.3.11** (23 ottobre): "l'animazione di Jilly che si tuffa non è male, ma la parte inferiore del suo corpo non è snodata, tutti i tentacoli dovrebbero esser molto morbidi, migliorala e per le seguenti punta ad una qualità molto migliore". Quindi la campana si deforma col movimento, e tutti i tentacoli hanno un movimento secondario morbido (seguono in ritardo, ondeggiano, si smorzano). **Per tutte le animazioni di Jilly da qui in avanti si punta a una qualità molto più alta.** Il lavoro è di grafica, con un sistema da usare in tutte le sue scene. Il tuffo coi tentacoli morbidi, che poggiano sul bordo e non lo attraversano, è approvato dall'utente ("Va bene il tuffo di jilly"); è nella v0.3.12. Approvata anche lei che sbuca dalla fossa coi tentacoli morbidi (23 ottobre): mentre sale i tentacoli restano dentro, poi passano il bordo, scendono lungo il muretto e si stendono a terra. Gli stessi tentacoli vanno nella statua e nell'inseguimento.

## La sala della torre (idea dell'utente, 17 ottobre)

Prende il posto della salita della tappa 9 descritta in `docs/livello/capitolo1.md`.
- È una **struttura mastodontica di scivoli colorati**.
- **Non si scala: si scende**, scivolando tra diversi segmenti di scivoli spezzati, senza cadere.
- A volte ci si aiuta con il getto per saltare da un pezzo all'altro.
- Le versioni (dove entri in alto, come è fatta la discesa, dove stanno la balconata dei bambini, la luce di lei e la Polaroid 10) si propongono all'utente con scatti dal motore.
- **Scelta del 18 ottobre** (`docs/riscontri/2026-10-18_torre_agnellino.md`): si sviluppa la **versione A**.
  - Quattro torri di traliccio colorate alte 34 m, con più di 30 scivoli intrecciati e il vuoto centrale col pozzo da cui sale la luce di lei.
  - Si entra dal portone in cima e si scende fino al fondo, 20 m più giù nello scafo.
  - La discesa va fatta con **più salti**.
  - Le piattaforme stanno **solo dove servono**.
  - La luce resta com'è: rosso d'emergenza con fari e lampade da lavoro.

**Scelte del 18 ottobre:** discesa e aspetto approvati. L'utente vuole provarla nel gioco prima di dire altro: "Lo devo vedere in gioco per dirti". Nei due salti col getto resta la carica del getto B: si impara a spruzzare prima del bordo.

## La strada nella torre degli scivoli (prova del 19 ottobre, scelte del 21)

L'utente: "nella torre degli scivoli non si capisce dove bisogna andare, le vie sbagliate non ti devono portare a morire a caso, devono avere senso (es cadi ecc)". Scelte del 21 ottobre:
- **la strada giusta** si capisce in tutti e due i modi: segnali del parco (frecce disegnate, senza scritte, e luci verdi sulla via giusta) e l'ambiente (le vie sbagliate si vedono rotte o sbarrate);
- **nelle vie sbagliate non si muore**: cadi in una vasca di raccolta e risali da una scaletta fino all'ultimo checkpoint.
- **meno sostegni** (richiesta dell'utente, 21 ottobre): "togli un po' di barre di sostegno, vanno anche in mezzo ai percorsi dove devi scendere, sono brutti da vedere e fanno solo caos". Via quelli che attraversano i percorsi o la vista della strada; gli altri sfoltiti e ordinati, quanto basta perché nessun pezzo sembri sospeso.

**Come è fatta nella v0.3.8** (ambienti-2; approvata dall'utente il 22 ottobre, compresa la fascia liscia sul portale giusto):
- l'imbocco giusto di ogni discesa ha un portale con una fila di led verdi e una lampada verde. La fascia del portale è liscia: le strisce gialle e nere vogliono dire "chiuso";
- gli imbocchi sbagliati vicino alle pedane sono chiusi da un cancelletto a strisce, con una lampada rossa guasta che sfarfalla oppure spenta. Dalla v0.3.12 il cancelletto sta in piedi sulla pedana, 15 cm davanti alla testata dello scivolo, invece di pendere dentro lo scivolo, e la ringhiera si apre dove arriva uno scivolo, coi montanti ai lati (scelte dell'utente del 23 ottobre: B per la ringhiera, A per i cancelletti);
- sotto i salti ci sono vasche di raccolta, e una scaletta di servizio riporta alla pedana di partenza. Si muore solo per una caduta libera di più di 8 m;
- nessuna barra di sostegno nei 2,4 m sopra i canali di discesa.

## L'enigma degli acquari (idea dell'utente, 18 ottobre)

L'utente trova il capitolo corto e vuole un enigma in più nella sala principale. Le sue parole: "saranno tre acquari di acqua colorata, due pieni di due colori e uno vuoto, in quello vuoto bisognerà versare i due colori per formarne un terzo, per farlo serviranno due zaini di un colore e uno zaino dell'altro. Fare bene aprirà il cancello della torre degli scivoli, che a questo punto risulterà chiuso MA avrà lampade luminose prima spente che saranno invece accese quando rientriamo nella sala. Anche gli acquari saranno comparsi ora mentre prima, durante il primo accesso alla sala non c'erano. Se sbagli la combo dei colori devi poter resettare l'enigma. Deve esserci un riferimento al colore da creare."

Risposte alle domande (18 ottobre):
- **Colori**: giallo e blu; con due zainate di giallo e una di blu viene il verde.
- **Indizio**: accanto agli acquari c'è un disegno a pastello dei bambini con quel verde.
- **Quando**: gli acquari compaiono quando rientri nella sala dal magazzino (tappa 7), insieme alle lampade del portone della torre che si accendono. Si possono usare dopo la tappa 8, quando lei se n'è andata.
- **Se sbagli**: sotto l'acquario c'è una grossa valvola rossa da colpire col getto. L'acquario si svuota col gorgo e i due acquari colorati tornano pieni.
- **Cosa apre**: il portone della torre. Prende il posto della regola di prima ("si apre da solo dopo la tappa 8").
- L'aspetto (acquari, posizione, disegno, lampade) si propone all'utente con scatti dal motore prima di metterlo nel gioco.

**Scelte del 18 ottobre (pagina, risposte in `docs/riscontri/2026-10-18_scelte_acquari_torre_mascotte.md`):**
- stile B: grandi cilindri di vetro tra una base e un coperchio di acciaio rosso, con tubi e manometri;
- posizione 2: sul lato est, vicino al portone della torre. Dalla serranda non si vedono, si scoprono a metà sala;
- il miscuglio è basso e largo, in mezzo ai due alti, perché con lo zaino si versa solo fino a circa 0,8 m. Sotto c'è la valvola rossa;
- sul portone ci sono le lampadine da luna park, spente al primo passaggio e accese quando rientri dal magazzino;
- l'indizio è un disegno a pastello attaccato al vetro dell'acquario giallo, retroilluminato dall'acquario, così si legge anche senza torcia;
- i colori dell'acqua (giallo, blu, verde e torbido) sono approvati;
- zaino: quando inizi ad aspirare un colore, l'acqua normale che avevi nel serbatoio viene buttata via da sola.


**Acquari grandi il doppio** (prova del 19 ottobre e scelta del 21): gli acquari vanno ingranditi del doppio, tutta la struttura, e la valvola di reset va illuminata. Il miscuglio raddoppiato ha il bordo a circa 1,56 m, quindi davanti c'è una **pedana di servizio a gradini** (grigliato d'acciaio con parapetto), scelta dell'utente: "fai in modo che ci si possa arrampicare sulla bacinella su cui versare, è il modo più pratico per versare, farlo sotto i propri piedi". Le quantità restano uguali: 2 zaini di giallo e 1 di blu fanno il verde.

**Davanti al portone, vuoti fin dall'inizio** (richiesta dell'utente, 21 ottobre): "le vasche dell'enigma di fronte al portone della torre degli scivoli: mettile proprio davanti al portone suddetto. Inoltre mettile fin dall'inizio del gioco, ma VUOTE. Si riempiranno quando ritorni nella sala." Quindi gli acquari (con la pedana) stanno proprio davanti al portone della torre, lasciando libero il passaggio, al posto della posizione 2 del 18 ottobre. Ci sono dal primo passaggio, vuoti e con le lampadine del portone spente; quando rientri nella sala dal magazzino sono pieni (le pompe sono ripartite nella tappa 6) e le lampadine sono accese.

**Posizione davanti al portone** (enigmi, 22 ottobre). Raddoppiati sono lunghi quasi 16 m in fila e il portone è largo 6,3 m: una fila dritta davanti lo chiuderebbe. Tre modi, in attesa della scelta dell'utente:
- P1: in fila lungo il muro nord, accanto al viale del portone, con il giallo subito a sinistra del portone. È quella costruita, e la consiglia la squadra;
- P2: giallo e blu ai due lati del portone come colonne d'ingresso, il miscuglio con la pedana staccato, a circa 6 m;
- P3: fila a 9 m davanti al portone con un varco largo quanto il portone in mezzo, e i tubi che passano sopra il varco a 3,2 m.

**Scelta dell'utente (22 ottobre): P1**, quella costruita. È nella v0.3.8.

## La stanza delle pozze colorate (idea dell'utente, 31 ottobre)

Le parole dell'utente: "Una stanza quadrata con un 5x5 di piccole pozze quadrate piene d'acqua colorata. Stanza discretamente illuminata, per vedere bene i colori. L'enigma si risolve rimuovendo 3 colori esatti. Saranno i colori riportati a disegno pastello su un cartello di vietato l'accesso posizionato da qualche parte nella stanza precedente a questa." E subito dopo: "le pozze quadrate sono disposte a scacchiera, senza spazi vuoti, contigue."
- **Dove**: lo propone la squadra ("dove metterla mi fai tu delle proposte"), con una pagina di proposte per l'utente.
- **Da decidere con l'utente** prima di costruire: il posto e la stanza precedente col cartello; come si toglie un colore; cosa succede se sbagli; cosa apre l'enigma risolto; come ci si muove con le pozze contigue.
- **Già deciso**: 25 pozze quadrate in 5x5, contigue a scacchiera; acqua colorata; stanza ben illuminata; si risolve togliendo 3 colori esatti; l'indizio sono i 3 colori disegnati a pastello su un cartello di vietato l'accesso nella stanza prima. Vale la regola delle scritte: il cartello è solo disegni.

**Scelte dell'utente (31 ottobre, pagina "La stanza delle pozze", https://claude.ai/artifact/PnY4VnxtpQxUWfvLoco66Y; proposte di enigmi). Tutte le consigliate:**
- **Posto 1, dopo l'infermeria**: la strada diventa fiume lento, infermeria, pozze, scala di servizio, magazzino, sala grande. Il cartello sta accanto alla porta nord dell'infermeria, da cui si esce, all'altezza degli occhi, con sopra una piccola lampadina bianca, perché la luce verde dell'uscita falserebbe i pastelli; l'infermeria per il resto resta buia. La stanza è illuminata perché le sue luci sono sulla linea delle pompe riaccese. Si esce da una porta stagna sul piede della scala di servizio, che si sposta di qualche metro. La stanza si carica con fiume e infermeria, non nella sala grande.
- **Togliere un colore, A**: le pozze dello stesso colore sono collegate sotto il pavimento. Aspirando da una pozza col zaino si svuotano col gorgo tutte quelle del suo colore; bastano 3 aspirate. Il serbatoio prende il colore aspirato, e quello di prima si butta da solo, come agli acquari.
- **Colori, A e A**: 5 colori, 5 pozze per colore mescolate nella griglia, ognuno con almeno una pozza sul bordo. I colori sono arancione, rosa, viola, turchese e bianco latte, diversi da quelli degli acquari (giallo, blu, verde) e delle turbine della sala pompe (blu, giallo, rosso).
- **Se sbagli, A**: il controllo si fa al terzo colore tolto. Se uno è sbagliato si accende una lampada rossa, si sente lo scarico e in pochi secondi tutte le pozze si riempiono di nuovo; si riprova, non si muore.
- **Risolto, A**: si apre la porta d'uscita, una porta stagna con una lampada rossa finché è chiusa e verde quando si apre.
- **Come ci si muove, A**: una passerella di grigliato larga 1,2 m tutto intorno; le pozze sono profonde 70-80 cm, a filo del pavimento, con un bordino di piastrelle, e si aspira dalla passerella.
- **Cartello, A**: il cartello di divieto del parco (cerchio rosso, barra bianca, sagoma di un bambino con la mano alzata) e sopra, disegnati a pastello dai bambini, tre quadratini pieni dei 3 colori giusti, come tre pozze, con la stessa mano del disegno degli acquari. Nessuna scritta.
- **Vederla prima: no**: la squadra la costruisce, un'altra squadra la ricontrolla, e l'utente la vede nella build.
- Checkpoint all'ingresso della stanza e a enigma risolto. Prima di costruire si controlla lo spazio dietro l'infermeria.

**Com'è nella 0.3.19** (ambienti-1 ed enigmi, lavoro/stanza-pozze; dettagli in `docs/tecnico/pozze_colorate/LEGGIMI.md`):
- **La stanza**: 7,9 x 7,9 m, alta 3,6 m, a nord dell'infermeria. Le pozze hanno il lato interno di 1 m (1,1 m da centro a centro) e sono profonde 0,75 m. La passerella di grigliato zincato è larga 1,2 m. Il muro sud è grigio come gli altri dal lato delle pozze.
- **I colori giusti**: turchese, viola e arancione; restano il rosa e il bianco latte. Il colore di ogni pozza è (colonna + 2 riga) mod 5: ogni riga e ogni colonna ha tutti i colori, due pozze dello stesso colore non si toccano nemmeno in diagonale, e dalla passerella sud se ne vede una per colore.
- **Togliere un colore**: si aspirano 2 litri da una pozza e quelle del suo colore si svuotano col gorgo in 3,5 s. Lo zaino butta da solo l'acqua di un altro colore (dal fiume arriva pieno). Le pozze non prendono il getto.
- **Se sbagli**: al terzo colore la lampada rossa lampeggia e si sente lo scarico; dopo 1,5 s le pozze si riempiono di nuovo in 4 s.
- **Risolto**: la porta stagna si apre in 2,6 s e la sua lampada passa dal rosso al verde. Checkpoint 14 all'ingresso, 15 a enigma risolto. Dietro la porta c'è la scala di servizio, con una lampada rossa in cima alla seconda rampa.
- **Il cartello**: 34 x 46 cm, a ovest della porta nord dell'infermeria, col centro a 1,5 m. Il faretto è bianco neutro, forte e stretto, a soffitto a 1,2 m dal muro, perché i quadratini abbiano i colori delle pozze; il resto dell'infermeria resta buio.
- **Niente caustiche** sul fondo delle pozze: l'addon dell'acqua tiene al più 12 masse d'acqua, e le pozze stanno fuori per non togliere il posto alle vasche e ai canali del resto del gioco.

## Nuove mascotte (idea dell'utente, 18 ottobre)

Parole dell'utente: "su meshy abbiamo ancora troppi crediti. Vogliamo preparare qualche altra mascotte, tipo statue di animali marini personificati, da mettere in giro? Magari anche un mostro tipo questo" (con un acquerello di uno squalo-mostro in piedi su due zampe; è il disegno di un artista, quindi ci si ispira ma non lo si copia). Le sue risposte:
- **Stile delle statue**: mascotte del parco, cioè vetroresina dipinta da acquapark, sorridenti e colorate, ora scolorite e crepate. Sono della stessa famiglia della medusa.
- **Animali**: uno squalo e un polpo.
- **Il mostro-squalo**: per ora solo il modello. Il ruolo nel gioco si decide dopo.
- **Dove metterle**: si decide dopo aver visto i render, su scatti dal gioco.
- I crediti Meshy del mese (circa 12.600) si perdono il 15 novembre: si possono usare.

**Scelte del 18 ottobre:** statua dello squalo A (pollice in su, pantaloncini rossi, salvagente), tutte e due le statue del polpo (A rosa con le braccia aperte, B lilla con maschera, salvagente, pallone e gelato) e mostro-squalo A, quello vicino al disegno. Le posizioni si scelgono su scatti dal gioco.

**Posizioni, scelte il 19 ottobre** (scatti in `docs/proposte/mascotte/posti/`, lavoro/mascotte 961a53a):
- **squalo A in S2**: sul bordo est della piscina a onde, accanto alla sedia del bagnino e ai lettini, rivolto verso la piscina (x 10, z 1,5, -90°);
- **polpo A in A3**: all'ingresso dell'area bimbi, vicino allo scivolo giallo (x -5,5, z -18, -12°);
- **polpo B in B1**: nell'area bimbi contro il muro ovest, accanto al fungo (x -18,3, z -8, 90°). Nella tappa 8, al buio, resta quasi nascosto dietro la medusa della fossa: l'utente l'ha visto e l'ha scelto lo stesso.

## L'inizio con il mostro-squalo (idea dell'utente, 21 ottobre)

Parole dell'utente: "ritocchiamo l'inizio. Quando ti alzi da terra. Mettiamo che davanti a te c'è lo squalo mostro che abbiamo fatto, facciamo che vedi la bocca che ti sta per mangiare la faccia, addosso alla telecamera quindi, ma poi un boato dietro lo squalo, dove c'è la porta in fondo al corridoio lo fa scappare. Tu lo vedi proprio girarsi, esitare e poi correre via verso la porta che poi si chiude."

Quindi il mostro-squalo A (quello scelto il 18 ottobre) compare al risveglio nel corridoio: la bocca aperta addosso alla camera, poi il boato dalla porta in fondo al corridoio; lui si gira, esita, corre via verso quella porta, che si chiude dietro di lui. Le risposte dell'utente sui dettagli (21 ottobre):
- **La camera** (risposta dell'utente, 21 ottobre): "telecamera fissa che si muove come se fosse la faccia del personaggio spaventato". Il giocatore non la controlla durante la scena: la camera è guidata e si muove come la testa di chi è terrorizzato (sussulti, si ritrae dalla bocca, trema, segue lo squalo che si gira e scappa).
- **Il boato** (risposta dell'utente, 21 ottobre: opzione b): è il verso lontano e profondo di lei, Jilly, che lo chiama dalla porta in fondo al corridoio. Lo squalo obbedisce: si gira, esita e corre da lei.
- **La porta** (risposta dell'utente, 21 ottobre: sì): è la porta tagliafuoco del ponte inferiore che già si chiudeva da sola. Ora si chiude dietro lo squalo che scappa e resta chiusa: da lì non si passa.
- **Niente video prima** (risposta dell'utente, 21 ottobre): la scena va direttamente nel gioco e l'utente la giudica giocando. "Mi raccomando di farla bene. Lo squalo si vede in primissimo piano con la bocca spalancata."
- **Riscontro dell'utente giocando la v0.3.8** (22 ottobre): il gioco **inizia a torcia spenta**, per l'atmosfera (si accende con F dopo la scena); c'era un momento in cui la camera passava dentro lo squalo, da correggere; quando si gira e se ne va era troppo lento e goffo: la corsa va più veloce e decisa, con gli stessi momenti. Dettagli in `docs/riscontri/2026-10-22_prova_squalo.md`.
- **Dove ti svegli** (risposta dell'utente, 21 ottobre: a): il risveglio si sposta di circa 6 m verso ovest (x 14-15), davanti alla porta chiusa della sala pompe, guardando a est. Lo squalo corre per circa 7 m fino alla porta tagliafuoco. Finita la scena si torna verso ovest, la strada di sempre. Il tratto di corridoio che prima restava alle spalle va rifinito come il resto.
- **I dettagli della scena** (decisi da mascotte, approvati dall'utente il 22 ottobre): lo squalo scatta tre volte con la testa come per mordere; nell'esitazione si volta a guardarti con uno sbuffo; alla porta si abbassa per passare; durante la scena sei in ginocchio, con gli occhi a circa 1 m; dura circa 13 secondi, poi riprendi i comandi. La torcia e la riga dei comandi aspettano la fine della scena. È nella v0.3.8.
- **Riscontro dell'utente giocando la v0.3.10** (23 ottobre):
  - Il suono "che si sente sotto" è "strano, corrotto e non si capisce cosa sia": va rifatto. Mascotte ha rifatto il richiamo di Jilly, ma l'utente ha risposto "mi piace di più quello vecchio, forse il suono fastidioso non era quello". Quindi **il richiamo resta quello di prima**. I suoni da rifare sono **il fiato con i ringhi dello squalo** (`squalo_minaccia`), quello che si sente sotto mentre ti sta addosso, e **il ringhio quando si gira** (`squalo_ringhio`). Sentiti da soli, la risposta dell'utente è stata: "si sono questi, fanno cagare". Mascotte li ha rifatti senza distorsione e senza il brontolio a 50 Hz, in due caratteri: A "orso" e B "coccodrillo", più alto, rasposo, con più saliva e un fiato più bagnato. Scelta dell'utente: **B, "ma tienila bassa"**, cioè a volume basso, senza l'aumento di +6 dB di prima e sotto il resto della scena. Va nella v0.3.11.
  - La girata e l'uscita sono "ancora goofy". Scelta **C, arretra guardandoti**: fa 2-3 passi pesanti all'indietro senza staccarti gli occhi di dosso, si gira solo vicino alla porta, più lento, e poi corre. Scartate la A (un giro vero sul posto con i passi) e la B (luci al buio durante il giro).
  - La bocca va animata, perché "è la prima cosa che si vede":
    - **morsi veri**: la mascella si chiude di colpo a ogni scatto dei denti e si riapre piano, e respira a tempo con il fiato;
    - **la bava**: fili di saliva che si tendono quando la bocca si apre e si spezzano nei morsi, più gocce dal mento;
    - **più file di denti, in 3D**.
    Il labbro che scopre i denti non l'ha chiesto.
  - **Fatte da mascotte** (lavoro/squalo-bocca de66830f):
    - giro C con la testa che resta su di te fino a metà giro;
    - morsi veri a tempo con i denti;
    - 5 file di denti seghettati in più, in ombra verso la gola;
    - 3 fili di bava agli angoli che pendono e si spezzano, più una colata dal mento.
    Video e scatti dal motore in `docs/report/mascotte/squalo_bocca_giro/`. Risposta dell'utente: **"Lo squalo nuovo ci sta"** (approvato). Va nella build dopo la v0.3.11.
- **Luce viola e nebbia (richiesta dell'utente, 24 ottobre sera)**: "lo squalo all'inizio è ancora un po goofy. E se per dargli più atmosfera e nasconderlo un po' facessimo che da dietro di lui arriva una fortissima luce viola (il bagliore di Jilly) e magari nella stanza c'è pure una nebbia densa che si dirada appena inizi a entrare in controllo del personaggio?" Come si fa: la luce viola fortissima entra dalla porta in fondo al corridoio, da dove viene il boato di lei; lo squalo è una sagoma controluce (contorno, denti e bava che brillano ai bordi); quando la porta si chiude dietro di lui il viola si spegne; nebbia densa volumetrica durante la scena, che si dirada in circa 4 s quando il giocatore prende il controllo. Lo fa grafica (lavoro/squalo-viola), coi tempi della scena di mascotte. Seconda versione (la prima illuminava tutto il corridoio di viola e lo squalo si vedeva tutto): faro viola stretto dietro di lui solo sul suo strato, luce della corsa al 15%, lampade rosse che non lo illuminano durante la scena, nebbia a 0,3 fitta verso la porta e in basso con i raggi dalla porta; l'inizio resta buio (lavoro/squalo-viola 60f397d5, unita in lavoro/godot). Da approvare dall'utente nella pagina delle novità.

## Lo spot della crociera Jubilee (idea dell'utente, 22 ottobre)

Parole dell'utente: "su poppy playtime all'inizio parte un video stile VHS enigmatico. Noi potremmo avere uno spot pubblicitario, sempre stile tv a tubo catodico, della crociera Jubilee." Uno spot anni '90 della crociera per famiglie, girato nel gioco vero: l'acquapark acceso e pulito com'era, gli scivoli, Jilly star del suo show, il suo logo da nuovo e la sigla pulita, con il filtro della TV a tubo catodico e della VHS (righe, colori sbavati, tracking che salta). Scelte dell'utente (22 ottobre):
- **dove**: b, dopo "Nuova partita", subito prima del risveglio;
- **il finale**: lo spot va liscio e allegro, poi si guasta e arriva l'occhio di Jilly "con un effetto come ipnotico aggressivo crescente. Molto horror";
- **la voce**: a, uno speaker in inglese come una vera pubblicità americana anni '90; se non convince, c, solo la sigla e il logo.
Da fare dopo la v0.3.9. Prima si propongono all'utente per iscritto il testo dello spot e l'elenco delle inquadrature.
- **Bozza** (ambienti-2, 22 ottobre sera): `docs/proposte/spot/bozza.md`, circa 43 s in 9 inquadrature, 7 frasi dello speaker, stima 4-5 giornate di lavoro. Mandata all'utente con la pagina https://claude.ai/artifact/QdGpcHr3MvEKEHtMnFshfw (testo, nomi provvisori detti dallo speaker, inquadrature, piscina e torre, logo all'inizio, finale dell'occhio).
- **Risposte dell'utente (22 ottobre, sera)**: approvati il testo dello speaker (le 7 frasi), le 9 inquadrature e il finale dell'occhio; **confermati i nomi** detti dallo speaker (la nave *Jubilee*, la compagnia *Wonderwave Cruises*, l'acquapark *Splash Lagoon*); piscina a onde **e** torre, tutte e due; all'inizio **b**: subito il logo di Jilly da nuovo, senza ruggine (resta la scritta «PLAY» del videoregistratore). La produzione comincia la notte del 22 su rami a parte e si unisce dopo la v0.3.9. Per la sala dello spot (risposta dell'utente "A a"): **nessun giocattolo**, la sala tutta in ordine come prima dell'apertura (a, invece della b consigliata); **fari della vasca di Jilly rosa e viola** come i suoi tentacoli (a).
- **Risposte dell'utente (23 ottobre, mattina)**, dalla pagina https://claude.ai/artifact/8dJLrzi14sbt6snVY2jN2f: voce dello speaker **A** (uomo, caldo); Jilly sorride **con l'occhio e con il corpo** (c: la palpebra di sotto a mezzaluna, più testa inclinata, spalle su e campana che pulsa); il saluto con la mano approvato; sul palco **il monumento a gradoni** delle prime versioni al posto della vasca a scacchi (b, invece della a consigliata); logo, insegna e targa di Jilly da nuovi approvati; approvate le inquadrature 2 (cupola e sala accesa), 3 (piscina a onde) e 4 (discesa nel tubo della torre, che chiude sulla luce in fondo al tubo); il portellone dello scarico sul fondo della piscina resta com'è (a).

## Allungare il capitolo (scelte dell'utente, 18 ottobre)

L'utente: "al momento, arrivare alla porta della torre si impiegano 5 minuti". Con gli acquari e la torre per lui diventano circa 10 minuti, e per chi gioca la prima volta 20-25, mentre ne erano previsti 39-42. Per allungare, l'utente ha scelto:
- **l'inseguimento e il finale**, già nella scaletta (I1 e SB1): dopo la torre lei ti insegue negli scivoli, e il capitolo finisce con lei che sbuca dal bordo;
- **due stanze nuove con un enigma**: il **fiume lento**, un canale buio con la corrente che ti trascina, dove col getto colpisci le chiuse per deviare la corrente verso l'uscita giusta (se sbagli, il giro ti riporta all'inizio), e l'**infermeria**, la stanza del medico del parco con una cassaforte il cui codice è nascosto tra cartelle e Polaroid, e la storia delle pecore modificate con i geni della medusa.
Le stanze sono due, in sequenza: prima il fiume lento, poi l'infermeria. Il posto l'ha scelto l'utente: "possiamo collocarle lungo il percorso in risalita da dopo la stanza dei generatori, evitando che si apra la serranda che riporta alla sala centrale, finché non hai preso una keycard dall'infermeria. Aggiungi una lettore per leggere la keycard a quella serranda e fallo illuminato." Quindi le stanze stanno lungo la strada di risalita, dopo la sala dei generatori. Nell'infermeria si prende una keycard, e la serranda del magazzino che riporta nella sala grande si apre solo passando la keycard in un lettore illuminato accanto alla serranda, che si vede anche al buio.
Prima si fanno le proposte con render veri. Le altre idee (enigmi nelle zone che ci sono già, più esplorazione e Polaroid) si valutano dopo.

**Durata misurata dall'utente, 31 ottobre (0.3.17)**: "Andando dritto a risolvere gli enigmi e senza mai morire ci si mette 15 minuti", per il capitolo intero, dal risveglio alla fine del tunnel. È il tempo di chi sa già tutte le soluzioni; il capitolo era pensato per circa 40 minuti (percorso A).

**La logica, approvata dall'utente il 18 ottobre** (nota di enigma-logica in `docs/proposte/fiume_infermeria/nota_logica.md`):
- **Fiume lento** (4-6 minuti la prima volta, 80 s un giro giusto). La corrente c'è perché le pompe sono ripartite dopo la tappa 6. Si sta su una ciambella del parco a 2,2 m/s. Ci si guarda intorno, si spruzza e si aspira; spruzzando all'indietro si accelera fino a 3,2 m/s, in avanti si frena fino a 1,2 m/s. Tre bivi su un anello: prima di ognuno, 12-15 m prima, col getto si colpisce un disco a strisce di 80 cm che gira la paratia. Al bivio 1 la paratia va girata; al 2 è già giusta, e se la colpisci la sbagli; al 3 il disco si vede solo dopo averlo passato, quindi si spara all'indietro. L'indizio sono i cartelli verdi d'uscita d'emergenza: dopo il blackout sono accesi solo sui rami giusti (scelta dell'utente). Se sbagli, un ramo corto e uno scivolo ti riportano all'imbarco, e le paratie restano come le hai lasciate. Non si cade e non si muore.
- **Infermeria** (3-5 minuti, senza testi da leggere). 1) Col getto colpisci l'interruttore e si accende il negatoscopio. 2) Una Polaroid del medico mostra lo schedario con un cassetto segnato da un adesivo rosa, che al buio brilla. 3) Nel cassetto c'è la radiografia di un agnello: sul negatoscopio, nelle ossa brillano puntini rosa, 4 nella testa, 1 nel corpo e 7 nella coda. È anche la storia delle pecore modificate. 4) La cassaforte ha tre rotelle segnate testa, corpo e coda: il codice è 4-1-7. Dentro trovi la keycard per la serranda e una Polaroid della pecora che brilla.
- **Dove**: tra la sala pompe e il magazzino, lungo la strada di risalita. Prima il fiume, poi l'infermeria, poi dalla scala di servizio il magazzino con la serranda e il lettore della keycard.

**L'inseguimento e il finale, scelta del 19 ottobre** (proposta di ambienti-2 in `docs/proposte/inseguimento/inseguimento.md`, lavoro/ambienti-2 9aa6217): **versione A, "Le condotte"**. È una sala macchine piena e allagata, ricavata nello scafo dietro la bocca in fondo alla torre. Si scivola in tubi chiusi tra tre vasche sospese, con tre bivi. Ai bivi la paratia giusta ha la luce verde e l'anello di led verdi, la sbagliata una lampada rossa guasta; si colpisce il bersaglio col getto. Lei ti raggiunge nelle vasche, e un getto in faccia la respinge. Poi una spirale attorno al serbatoio, la grata che cala davanti a lei e, prima della porta, SB1: lei sbuca dal pozzo di scarico e ti guarda. Dura circa 5:40 senza errori. Le pose di lei sono provvisorie: le animazioni dell'inseguimento sono da fare.

**Nel gioco** (ambienti-2, 22 ottobre, branch lavoro/ambienti-2-inseguimento, non ancora unito): la sala c'è dietro il muro est della torre, con i tubi in cui si scivola accovacciati, le sei paratie col bersaglio, lei che sale nelle vasche, la grata, SB1 e i checkpoint. Due scelte da fare per l'utente:
- vasche ancora scure, l'acqua quasi nera: a) acqua meno torbida, verde-azzurra, col fondo che si intravede; b) una lampada da lavoro sopra ogni vasca; c) tutte e due (consigliata);
- strisce delle paratie: nella torre le strisce vogliono dire "chiuso". a) sulla paratia giusta la trave diventa liscia (consigliata); b) restano tutte a strisce, perché finché non colpisci il bersaglio sono chiuse.

**Scelte dell'utente (22 ottobre):** vasche **c**, cioè acqua meno torbida e verde-azzurra col fondo che si intravede, più una lampada da lavoro sopra ogni vasca; strisce **a**, la trave della paratia giusta diventa liscia e sulla sbagliata le strisce restano.

**Lei nell'inseguimento** (22 ottobre): animazioni fatte da mascotte (sale dall'acqua, incombe con la testa che ti segue, presa, respinta quando il getto la colpisce in faccia, scende, colpi alla grata, affacciata in SB1 che ti fissa). **La voce: scelta B dell'utente** ("B", 22 ottobre): versi nuovi fatti apposta, nello stesso stile dei suoi suoni di adesso (un verso quando sale e incombe, un grido quando ti prende, un lamento quando la colpisci, un rantolo mentre ti fissa dal pozzo, versi di rabbia contro la grata), da far sentire all'utente prima di metterli nel gioco. Scartata A (riusare i versi che ha già). **Approvate dall'utente sulla pagina del pomeriggio** (22 ottobre): le animazioni e la voce, dal video con la voce nuova. Scelte sulla stessa pagina: nella **seconda vasca** lei sale accanto alla vasca, come nella prima (b); dietro la **grata** c'è un pozzetto nel pavimento, come quello di SB1, da cui sale (a). Il fondo allagato della sala resta torbido: l'acqua chiara della scelta c è nelle vasche, negli scoli e nel bacino di SB1.
Nota dell'utente sulla B, "Le rapide": "Se hai già fatto anche le rapide possiamo usarle per qualcos'altro". Gli scogli, i gommoni e il canale delle rapide restano da parte per un altro punto del gioco, senza la scritta "LE RAPIDE".

**Il tunnel del viaggio sottomarino: l'inseguimento allungato, scelte del 24 ottobre** (piano di ambienti-2 in `docs/proposte/sottomarino/piano.md`, lavoro/sottomarino b481a092; questionario https://claude.ai/artifact/83uXbEE6rY2jWzBQ4yLdki). Richiesta dell'utente dopo la v0.3.12: "L'inseguimento con jilly va allungato. Recuperiamo quel percorso che avevamo lasciato indietro (sottomarino mi pare?) e facciamo che dopo gli scivoli sali la scaletta e inizia quello, con jilly che ti insegue visibilmente dietro, e tu che devi procedere e spruzzarla per rallentarla ogni tanto. Falla con la bocca aperta in questa fase." L'aspetto è il fiume B, "viaggio sottomarino", del 19 ottobre (`docs/proposte/fiume_aspetto/fiume_B_*.jpg`). Le risposte:
- **Inizio (A)**: SB1 resta com'è, lei ti fissa per circa 4 secondi. Poi si tuffa, tu sali la scaletta e dalla porta in cima la vedi riemergere nel canale del tunnel.
- **Come ti muovi (C, con la nota dell'utente)**: "facciamo che lungo il percorso sei costretto a fare parkour sui galleggianti che stanno sul corso d'acqua per passare da un lato all'altro del canale, perché trovi degli ostacoli che ti impedirebbero di proseguire sul lato da cui ti trovi. Se finisci in acqua sei rallentato ma puoi risalire e proseguire saltando." Quindi si va a piedi sulle banchine ai lati del canale; a turno un ostacolo chiude il lato dove sei e si passa all'altro saltando sui galleggianti; il canale è basso, con l'acqua al ginocchio: se ci cadi vai piano, a guado, ma puoi sempre risalire su una banchina o su un galleggiante e ripartire.
- **Durata (C)**: 4 minuti o più, da 500 m di tunnel in su.
- **Ostacoli (C)**: passaggi bassi in cui ti accovacci e salti (i salti sono il parkour sui galleggianti). Niente portelli da aprire col bersaglio lungo la strada. I passaggi bassi sono voluti dall'utente: nel controllo di posizionamento si segnano come casi "voluti", e devono leggersi chiaramente come ostacoli.
- **Ricarica (A)**: aspiri dal canale dove vuoi, e l'acqua non finisce mai.
- **Come si muove lei (B)**: fluttua intera sopra il canale. Il tunnel è alto almeno 6 m sopra il canale lungo tutta la strada, e i tentacoli si allargano di circa 2 m per lato.
- **Bocca (B)**: spalancata per tutta la fase, con l'occhio pieno di vene; quando ti è vicina, sotto i 6-8 m, morde a vuoto ogni 1-2 secondi, come lo squalo.
- **Getto (A)**: lei ti sta dietro fra 8 e 18 m e sotto i 2,5 m ti prende. Mezzo secondo di getto in faccia la ferma 2 secondi e la rimanda indietro di circa 6 m. Riparti dall'ultimo checkpoint. **Passaggi obbligati lenti** (collaudo della notte del 25 ottobre): mentre il giocatore fa senza errori un passaggio obbligato più lento della corsa (gli attraversamenti sui gommoni, le gallerie basse a 205 e 425 m, il guado obbligato all'approdo, il pontile verso il volantino), lei non scende sotto gli 8 m, e all'uscita lui ha almeno 8 m di vantaggio; se cade in acqua o si ferma valgono le regole di sempre. Mentre il portello si chiude lei non può prendere. Test in CI: `test_tunnel_attraversamenti.gd`.
- **Reazione (A)**: si ritrae strizzando l'occhio, rallenta e riparte.
- **Voce (A)**: sotto i versi già approvati, un fiato roco e basso, continuo, con un verso ogni 4-6 secondi. Va fatto sentire all'utente prima di metterlo nel gioco. **Approvato dall'utente** ("ok per il fiato", sera del 24 ottobre) sull'esempio di 30 s di mascotte (lavoro/sottomarino-lei a8638726, `docs/proposte/voce_lei_tunnel/`): fiato a -27 LUFS, versi intorno a -22.
- **Finale (A)**: passi il portello da sottomarino e lo chiudi col volantino; lei ci sbatte contro con la faccia sull'oblò e la bocca spalancata; poi nero e "FINE DEL CAPITOLO 1" (prima "FINE DELLA DEMO"; richiesta dell'utente del 25 ottobre sera: "toglilo fine della demo. Dovrebbe essere fine del capitolo 1"; il titolo "Capitolo 1 · demo" resta).
- **Dopo "FINE DEL CAPITOLO 1" (A)**: finita la scritta, il gioco torna da solo al titolo.
- **Menu di prova nascosto (scelta B dell'utente, sera del 24 ottobre)**. L'utente: "non posso provare e riprovare le stesse cose". Nel titolo un tasto (F9, non mostrato nei comandi) apre un menu per partire da: inizio, risalita, fiume lento, torre, inseguimento, tunnel sottomarino; ogni partenza mette il mondo come se il giocatore avesse fatto tutto quello che viene prima. I giocatori normali non lo vedono. Lo fa mascotte (lavoro/menu-prova), nella build del tunnel.
- **Prove (no)**: niente prove prima; l'utente lo giudica giocando. Parole sue: "ti ho risposto, vai e non commettere gli errori che ti ho corretto nuovamente."
- **Arredi, scelte della sera del 24 ottobre ("1A 2A")**. Le banchine sono tutta strada, quindi niente a terra fino a 2 m; gli arredi stanno sui muri sopra i 2 m, nella volta sopra di lei o a filo.
  - Pesci (A): una fila di pesci di vetroresina su mensole d'ottone sui due muri, a 2,3-2,6 m, girati tutti verso l'approdo come un branco che nuota con te, ognuno con un faretto sotto.
  - Abisso (A): tre oblò grandi per lato col blu profondo, dove passa lenta la sagoma lontana di un pesce enorme, con qualche bollicina; poche lampade blu scure e una fila di lucine azzurre a filo pavimento lungo i bordi delle banchine, ogni 3 m.
  - Reti con le stelle (A, "Voto A"): il modello Meshy era venuto male, quindi c'è una rete da pesca fatta da codice, color corda, con le maglie a rombi, il bordo di corda grossa, due chiodi d'ottone e quattro stelle marine impigliate, tesa sul muro sopra i 2 m in 3 posti (scatto in `docs/proposte/sottomarino/rete_stelle_da_codice.jpg`, lavoro/sottomarino-arredi-a1 5328fa70).
  - Fatti senza scelta, coerenti col fiume B: la tartaruga appesa alla volta con le catene, il buco nella volta sopra le lastre cadute, all'approdo bitte basse, fanali rosso e verde, salvagente fosforescente al muro e cartelli a disegni.
  - Galleggianti: i gommoni tondi delle rapide, legati con corde chiare agli anelli; si risale dal canale con un gradino continuo appena sotto il pelo lungo le due banchine; a guado si va a 2 m/s.

**Jilly dietro gli oblò, richiesta dell'utente del 24 ottobre sera**: "Vorrei aggiungere un paio di punti dove, attraverso dei grossi oblò da cui proviene la sua luce luminescente, si possa vedere Jilly che ci osserva attaccata al vetro, durante il percorso. C'è un corridoio vuoto e buio che sarebbe perfetto, ma trova tu un altro posto dove mettere lo stesso oblò." Proposti tre corridoi vuoti e bui della risalita (quello in fondo alla scala verso il fiume, quello del personale dopo l'approdo, la scala di servizio dall'infermeria a C3); risposta: "Mettilo in tutti e tre". In ognuno un oblò grosso nel muro, con dietro uno spazio allagato; lei schiacciata calma contro il vetro, con la sua luce rosa che entra nel corridoio e l'occhio che segue il giocatore; quando ti avvicini o distogli lo sguardo si stacca e sparisce lenta nel buio dell'acqua, mai di colpo; una volta sola per corridoio. **Pose diverse ogni volta** ("Pose diverse di Jilly ogni volta"): 1) schiacciata con faccia e palmi sul vetro; 2) che sbircia dal bordo con mezzo viso e una mano; 3) a testa in giù coi capelli che fluttuano; sempre calme, a fauce chiusa. **Quarto oblò nella torre: sì** (risposte dell'utente: "1 si" e "Aggiungilo"). Sta in basso vicino alla bocca dell'inseguimento e guarda sulla sala allagata delle condotte. Lei compare lì prima che l'inseguimento parta, mai mentre è visibile altrove, e anche qui con una posa diversa dalle altre tre. **Quarta posa: A** (risposta dell'utente: "A"): arriva dal buio dell'acqua e appoggia al vetro l'occhio enorme, che riempie tutto l'oblò e ti segue, poi si stacca lenta come nelle altre. Vetro della torre: **B**, grande come gli altri (risposta del 25 mattina). Niente piastra quadrata nera attorno agli oblò ("il bordo quadrato nero... mica me lo vorrai lasciare così?"): in tutti e quattro una cornice tonda d'ottone coi rivetti nel muro, come gli oblò del tunnel. Niente suono quando compare ("tonfo": no). Alla fine del distacco lei si dissolve piano nel buio, invece di sparire tutta insieme ancora illuminata (collaudo del 25 ottobre). Lo guida enigmi (lavoro/oblo-lei) con le pose di mascotte, e l'oblò della torre lo mette ambienti-2 con lo stesso pezzo.

**L'aspetto delle stanze nuove, scelte del 19 ottobre** (proposte di enigma-ambiente in `docs/proposte/fiume_aspetto/`, `infermeria_aspetto/` e `tessera_lettore/`, lavoro/enigma-ambiente 295e9c6):
- **fiume lento: A, "giungla finta"**. Riscontro dell'utente sulla v0.3.11 (23 ottobre):
  - i cartelli vanno rivolti verso chi arriva;
  - ai lati del percorso fra le transenne ci vanno **pile di scatoloni altissime**, senza spazi aperti, che portano fino al salvagente, e dopo il giro fino alla porta successiva;
  - il **salvagente è fosforescente** (glow in the dark);
  - le rocce ai bordi sono continue.
  - Scelte del 23 ottobre sera, "1 A 2 C 3 A":
    - le pile sono scatoloni su bancali avvolti nel film, impilati 3-4 (4-5,4 m), due file di profondità, i pesanti sotto, con un corridoio largo circa 4,5 m;
    - niente luci nuove: il corridoio resta più buio;
    - la ciambella su cui si sale è verde chiaro fosforescente, con un alone tenue.
  - Scatole colorate (richiesta dell'utente, 24 ottobre sera): "cambiare colore ad alcune scatole nei muri di scatole che abbiamo fatto, dalle multicolore, dobbiamo riprendere il tema giocoso ogni tanto, per fare contrasto con l'horror". Fatte scatola per scatola: circa una su quattro (757 su 3252) ha i colori dell'arcobaleno dei poster di Jilly (rosso, arancio, giallo, verde, azzurro, blu, viola), appena consumati e impolverati, con un disegno semplice bianco sui lati (stella, pois, cerchi, niente scritte); più fitte all'ingresso e alla piazza (ambienti-1, lavoro/scatole-colorate a64f7402). La prima prova a bancali interi in pastello slavato era troppo timida ed è stata rifatta. Da approvare dall'utente nella pagina delle novità.

  L'aspetto scelto il 19 ottobre: Rocce finte color ocra sotto il tetto del capannone, palme e liane di plastica, maschere tiki, pappagallo e scimmia di vetroresina, tettoia di paglia sull'imbarco, luce calda. La B, "viaggio sottomarino", non si butta. Parole dell'utente: "Però tieni anche l'altro, magari potrebbe essere il viaggio di ritorno, oppure una nuova sezione. Non è da buttare. Riproponimelo." Va riproposta più avanti;
- **infermeria: B, "per bambini del parco"**. **Luci, richiesta dell'utente del 24 ottobre sera**: "l'infermeria sembra low quality come ambiente, prova a renderla un po più buia illuminando però lo schermo dove si poggia la radiografia e puntando anche un faretto molto poco luminoso sulla cassaforte" (grafica-2, lavoro/infermeria-luci; scatti prima e dopo all'utente prima della build). **Negatoscopio: A** (risposta dell'utente: "a per linfermeria"): finché non colpisci l'interruttore resta spento, e lo illumina da fuori un faretto debole perché si noti; quando lo accendi si illumina lui. Dopo il pulsante la stanza **resta buia** (scelta A del 25 mattina): la luce principale è lo schermo acceso, più il faretto della cassaforte. Mobili pastello, adesivi grandi di balena, tartaruga, stella e cavalluccio, metro a giraffa, cavallo a dondolo, orsetto e trenino, con gli oggetti veri dell'enigma (pulsante del parco, negatoscopio, schedario con l'adesivo, cassaforte a rotelle); **Riscontro dell'utente sulla v0.3.11 (23 ottobre)**: la lucina sul cassetto giusto "fa cagare": si toglie, e al suo posto c'è **uno schizzo della melma viola di Jilly**. Le rotelle della cassaforte devono mostrare la cifra vera, dritta, e i tappi non devono avere cifre: "le rotelle con i numeri sono orribili, hanno le cifre anche di lato, e sono pure capovolte".
- **lettore della serranda: 1**, a strisciata anni '90, di plastica beige, con la spia tonda in alto (rossa, poi verde). La luce verde va più debole che negli scatti;
- **keycard: 1**, il tesserino bianco del personale del parco, con la foto, le onde e la banda magnetica. Vale la regola delle scritte: solo disegni.
- **il corridoio con le scale verso il magazzino** (C2) si chiude con la stessa grata verde con catena e lucchetto della scala degli interni (scelta dell'utente, 21 ottobre). Dove (scelta β, 21 ottobre): le scale del raccordo restano, l'agnellino compare e scappa nel buco come oggi, e subito dopo il buco c'è la grata; la porta di servizio sta nel tratto basso di C2, prima della grata, e da lì una scala scende all'imbarco del fiume;
- **nei rami sbagliati del fiume** non c'è niente da vedere: solo il ramo con lo scivolo che riporta all'imbarco (scelta dell'utente, 21 ottobre). Lo scivolo (scelta B, 22 ottobre): il fiume resta tutto alla stessa altezza, e la fine del ramo sbagliato è un canale stretto e veloce di vetroresina colorata, come uno scivolo, con una discesa di circa 20 cm, che sbocca nella vasca dell'imbarco. Scartate: A, vasca più bassa con nastro trasportatore; C, rapida d'acqua bianca;
- **le frecce gialle dipinte a terra in C2**, che puntavano al magazzino ora chiuso dalla grata, si tolgono (scelta dell'utente, 22 ottobre).
- **la Polaroid della pecora che brilla** nella cassaforte va direttamente nel gioco, fatta come le altre Polaroid (scelta dell'utente, 21 ottobre).

## Capitolo 1: scaletta (approvata)

- Il giocatore entra nell'acquapark dal ponte inferiore.
- Le zone sono gli **spogliatoi**, la **piscina a onde vuota**, l'**area bimbi con il secchio gigante**, la **torre degli scivoli** e la **sala pompe**.
- **Tra il 5° e il 7° minuto** il giocatore vede la mascotte **immobile come una statua**, come Huggy Wuggy nel primo capitolo di Poppy Playtime. Più tardi ripassa di lì e non c'è più.
- Nella sala pompe il giocatore **riattiva le pompe** e la mascotte si sveglia.
- **Finale**: inseguimento dentro gli scivoli.
### Livello: scelte dell'utente (14 ottobre 2026)

Le proposte complete stanno in `docs/proposte/livello/capitolo1.md`. La versione decisa è in `docs/livello/capitolo1.md`. Queste sono le scelte:

- **Percorso A, lineare** (circa 42 minuti, vedi `docs/livello/capitolo1.md`): risveglio, spogliatoi (zaino), statua, area bimbi (secchio gigante), piscina a onde vuota, sala pompe (lei si sveglia), ritorno al buio con il piedistallo vuoto, torre degli scivoli, inseguimento, fine.
- **Statua S1, "il benvenuto"**: vicina e immobile, il giocatore le gira intorno quanto vuole e non succede niente.
- **Piedistallo vuoto V1, "silenzio"**: una pozza d'acqua sul piedistallo e una scia di gocce che si allontana nel buio, senza musica.
- **Inseguimento I1**: scivolata veloce negli scivoli con l'acqua che scorre. Ai bivi si colpisce la paratia giusta; ci si gira e la si respinge col getto. Alla fine una grata di sicurezza cala davanti a lei.
- **Zaino Z1**: è una vera pompa. Aspira l'acqua da una vasca e la spara in un'altra, con un serbatoio; nell'acqua che scorre si ricarica.
- **La scena in cui sbuca dal bordo va messa due volte**: a metà capitolo (SB2) e come ultima immagine del capitolo (SB1).
- Il giocatore **si sveglia per terra nel corridoio**.
- **Lo zaino si trova nello stanzino dei bagnini.**
- **Oggetti da collezione: 10 Polaroid**, che rivelano una parte della lore nascosta.
- **Checkpoint invisibili ma frequenti.**
- **Morte**: la scena intera si può saltare.
- **Prima dell'inseguimento lei può prenderti solo se te la vai a cercare** (per esempio se le arrivi troppo vicino). Non ti dà la caccia.

**Confermato dall'utente il 14 ottobre:**
- La scena dal bordo a metà capitolo va al ritorno al buio dopo le pompe: le vasche basse dell'area bimbi si stanno riempiendo e lei sbuca dal bordo a pochi metri. Poi scivola sotto e la sua luce si allontana sott'acqua.
- La pianta comune: una sola sala sotto la cupola, con la piscina a onde al centro, l'area bimbi a sinistra e la torre degli scivoli a destra.
- Il ritorno al buio passando dagli spogliatoi.
- Nella scena della statua, quando parte la sigla, i canali della campana pulsano a tempo per un attimo.
- 10 Polaroid, che rivelano la lore nascosta ma non per intero (vedi sopra).

## Strumento: lo zaino-pompa (approvato)

- È uno zaino-pompa con lancia d'acqua, al posto delle mani di Poppy Playtime.
- Il getto attiva turbine e pulsanti a distanza.
- Riempie e svuota le vasche per raggiungere posti nuovi.
- Respinge i mostri per un attimo e dà una spinta per saltare.
- **Versione Z1, decisa dall'utente**: aspira l'acqua da una vasca o pozza (il livello scende davvero) e la spara altrove. Ha un serbatoio, che si ricarica nell'acqua che scorre.
- **Aspetto scelto dall'utente il 14 ottobre**: lo zaino-giocattolo anni '90, colorato (turchese, giallo e arancione, con adesivi di delfini), con un serbatoio trasparente e una pistola ad acqua tipo Super Soaker. È un modello 3D di Meshy, l'opzione 2 in `godot/assets/models/zaino/`.
- **Rework estetico chiesto dall'utente il 16 ottobre**: "Deve essere diversa in mano, ma anche il getto aspirato e sparato deve essere molto molto più imponente e soddisfacente da vedere e sentire. Pensa alla pompa dei pompieri e potenzia ancora. Dobbiamo competere con il grab pack e al momento abbiamo una pisciatina stupidita. La fisica delle pozze invece va bene."
  - Da rifare: la lancia in mano, il getto sparato, l'aspirazione e i loro suoni. La fisica delle pozze resta com'è.
  - L'utente sceglie da proposte con video e suoni veri. Riferimenti: la pompa dei pompieri potenziata e il Grab Pack di Poppy Playtime.

## La mascotte del capitolo 1: la medusa

**Il suo nome è Jilly Jubilee** (scelta dell'utente, 18 ottobre). Il gioco si chiama come lei: **Jilly Jubilee** (scelta dell'utente, 22 ottobre); "Splash Lagoon" resta il nome provvisorio del parco. I titoli proposti dal coordinatore ("No Lifeguard on Duty", "The Deep End" e simili) non gli sono piaciuti.

**Il nome nel parco, scelte del 19 ottobre** (render e scatti in `docs/proposte/mascotte/jilly/`, lavoro/mascotte 38c2738):
- **logo stile B**, "spettacolo della nave": "Jilly" in corsivo corallo, "JUBILEE" in oro su un nastro blu, stelle e una piccola medusa. Nota dell'utente: "ma molto più invecchiati", quindi targa, manifesto e insegna vanno invecchiati molto di più di quelli proposti;
- **la targa** smaltata (70 x 39 cm) sul lato ovest della vasca di Jilly, accanto al cordone: sì;
- **il manifesto dello spettacolo** (70 x 105 cm) sul muro ovest vicino all'ingresso, tra il cartello giallo e l'oblò: sì;
- **l'insegna** di lamiera (1,8 x 1 m) in alto sul muro ovest sopra la vasca d'arrivo: sì, **con le sue due lampade a collo d'oca**, luce calda e debole solo sul pannello.

**Poster di Jilly rovinati (richiesta dell'utente, 24 ottobre sera)**: "provare a bruciare e scarabocchiare e rovinare molto i poster di Jilly che ci sono appesi alle pareti, tipo nella stanza del bagnino". Bruciature coi bordi carbonizzati e i buchi, scarabocchi a pennarello sopra di lei (occhi cancellati, denti aguzzi disegnati sopra il sorriso, graffi; solo disegni, niente scritte), angoli strappati, macchie d'acqua e muffa; ognuno diverso, sempre attaccato al muro. Lo fa la squadra nuova grafica-2 (lavoro/poster-rovinati); prima di metterlo nel gioco l'utente vede gli scatti prima e dopo. I poster sono quattro: il cartellone della mascotte nel corridoio di servizio dove ti svegli, il poster del bagnino col fischietto e il delfino sulla bacheca dello stanzino, il manifesto dello spettacolo sul muro ovest della sala e il pannello rosa dell'infermeria, che ha la stessa stampa del cartellone e ha una rovina diversa, più scarabocchiata a pastello e meno bruciata. Il manifesto rovinato è una copia a parte: lo sfondo del menu principale, approvato dall'utente, resta pulito. Targa, insegna, cartelli e spot non si toccano. **Cartellone del corridoio: A** (25 ottobre; risposta dell'utente "aspettiamo la build completa"): 1,2 × 1,6 m invece di 1,5 × 2 m, a 3 mm dal muro, con la cornice gialla sotto la canalina dei cavi, e il listello del muro che si ferma ai lati della cornice come quello dell'infermeria. Prima stava 1,6 cm staccato dal muro, e il listello e la canalina lo attraversavano. Nella v0.3.14.

**Le scritte nel parco** (scelta dell'utente, 19 ottobre): **solo disegni, niente scritte**. Le scritte di Jilly Jubilee fanno eccezione. Parole dell'utente: "Togli la scritta le rapide, sostituiscila con un disegno. Le scritte di Jilly Jubilee fanno eccezione". Anche "LIVE SHOW" e gli orari del manifesto restano (scelta dell'utente, 19 ottobre).

### Riferimenti approvati

- `docs/concept/medusa_statua.jpg`: ferma come una statua sul piedistallo.
- `docs/concept/medusa_sottacqua.jpg`: brilla sott'acqua.
- `docs/concept/medusa_sbircia.jpg`: sbuca dal bordo della piscina, la scena preferita dall'utente.
- Il punto di partenza è un disegno dato dall'utente, che dichiara di avere i diritti per usarlo.
- `docs/concept/altri/sketch1_sbircia_da_tenere_presente.jpg` viene da un primo sketch dell'utente, poi abbandonato. L'utente vuole "tenerlo presente", ma non lo convince.

### Aspetto (deciso)

- Busto umanoide snello, pelle azzurro-pervinca.
- **Un solo grande occhio** con iride rosa al centro del viso.
- Capelli corti e mossi, argento-rosa.
- Dalla vita in giù, una **campana di medusa trasparente** con canali radiali luminosi e lunghi **tentacoli magenta**, ispirata alla medusa vera *Halitrephes maasi*.

### Scartato dall'utente

- La croce sulla fronte.
- La versione con due occhi.
- Il costume a fascia.

### Il centro della sala: la vasca sollevata con la medusa affacciata (deciso dall'utente, 15 ottobre, sostituisce la statua)

- La statua che poi si anima è "troppo Poppy Playtime". **La statua si tiene per più avanti** (modello e monumento restano negli asset).
- Al suo posto, al centro della sala, c'è la **vasca sollevata** del concept `docs/concept/medusa_sbircia.jpg`: bordo piastrellato rialzato, acqua quasi al bordo. Dentro c'è **la medusa vera, affacciata e immobile**: mani sul bordo, campana in acqua, tentacoli che ricadono fuori, l'occhio che guarda chi entra.
- **Poi sparisce**, nel punto della scaletta approvata in cui il piedistallo restava vuoto (tappa 7, ritorno al buio dopo la sala pompe). Con la stessa inquadratura, la vasca è vuota, l'acqua si muove ancora e una scia di gocce scende dal bordo e si allontana nel buio, verso l'area bimbi.
- Vale la regola sulla qualità: vasca e posa della medusa devono essere al livello del pezzo campione.

### La statua: il simbolo del gioco (deciso dall'utente, 15 ottobre)

- La medusa è **il simbolo del gioco**. La sua statua deve essere **imponente** e messa in scena come Huggy Wuggy nella hall di Poppy Playtime.
- Alta circa **4,5 m** in tutto, testa più tentacoli appoggiati. La creatura ha la stessa taglia.
- La statua **poggia sui tentacoli**, che si appoggiano al piedistallo e si piegano, e non galleggia. I tentacoli devono essere di alta qualità: nastri carnosi e trasparenti, non tubicini.
- **Tentacoli approvati dall'utente (15 ottobre)**: i nastri carnosi e traslucidi del commit ccbcfe5 ("molto belli"). Non cambiarli. Il resto della ragazza va portato allo stesso livello: prima i capelli, poi viso e occhio, superficie in vinile, mani e campana.
- Sta su un **piedistallo monumentale**: entrando nella sala il giocatore la vede subito, intera e centrata, illuminata come un monumento, e poi le gira intorno. Da vicino incombe.
- Alla base ci sono offerte lasciate dai bambini: un indizio silenzioso della lore.
- **Com'è nella v0.2.0 (15 ottobre)**: per avere la statua intera e centrata a circa 10 m dalla porta degli spogliatoi, la sala è stata allungata di 8 m verso sud. Il monumento a gradoni sta in (0, 0, 10) e ha il piano largo 3,7 m, così i tentacoli appoggiano tutti. Ai lati della statua pendono due teli con la mascotte. Dall'ingresso la statua compete ancora con la cupola: c'è da proporre all'utente una versione più grande, circa 6 m con il monumento in proporzione.

### Natura: fuori bambola, dentro viva (deciso)

- Il corpo è quello di una **bambola-mascotte in vinile**: liscio come un manichino, con un aspetto "plasticoso" voluto.
- **Campana, tentacoli e bocca sono organici e vivi.**
- Non si spiega niente: il giocatore si chiede da solo se sia un giocattolo diventato vivo o qualcosa che ci è cresciuto dentro.
- Nel modello 3D **niente capezzoli**: il busto è liscio. Il seno si copre di volta in volta con le mani, i capelli, i tentacoli o l'inquadratura.

### Bocca (deciso)

- Da chiusa **non si vede**.
- Quando attacca, la pelle del viso **si strappa sotto l'occhio** e si apre una **fauce enorme con file di denti da squalo**.
- Va costruita nel modello 3D: geometria nascosta, osso o shape key per aprirla, bordi strappati.
- **Versione malvagia (richiesta dell'utente, 15 ottobre)**: con la fauce aperta l'**occhio diventa più venato**, con capillari rossi dal bordo verso l'iride, così fa paura. Nel materiale è un parametro, così in gioco le vene compaiono quando attacca.
- **Approvazione definitiva del modello**: l'utente vuole una scheda con il giro completo, i dettagli in viste separate e la versione malvagia (`docs/proposte/medusa/scheda/`).
- **Modello approvato dall'utente (15 ottobre)** con la scheda di lavoro/medusa 94782be: giro, dettagli, versione malvagia e mani nuove ("a parte questo ci sta"). Resta da correggere solo la fauce: i denti sono tutti inclinati da una parte. Serve una fila sull'arcata di sopra e una su quella di sotto, inclinate in senso opposto, che si incastrano come in uno squalo.

### Movimento (deciso)

- **Non corre, fluttua**: veloce, inclinata in avanti, con la campana che pulsa come una medusa vera e le braccia tese verso il giocatore.
- I **tentacoli si muovono con la fisica in Godot**: 10-12 tentacoli grossi simulati, più quelli sottili mossi da uno shader.
- Busto, braccia, mani e testa sono animati in Blender.
- Meshy non può fare lo scheletro: il suo auto-rig funziona solo con personaggi a due gambe.

### Modello

- Base grezza in `assets_src/medusa/meshy_base.glb`, generata da Meshy multi-image-to-3D a partire da `docs/concept/medusa_turnaround.jpg`.
- Prime viste: `docs/concept/medusa_modello_grezzo.jpg`.
- **Da decidere**, con proposte all'utente:
  - finitura del vinile;
  - colore e intensità della luce della campana;
  - aspetto dell'occhio di vetro;
  - forma dei denti e dello strappo;
  - numero, lunghezza e forma dei tentacoli;
  - nome della mascotte.

## Le lingue: italiano e inglese (approvato dall'utente, 25 ottobre sera)

Il gioco anche in inglese, con la nota dell'utente: "anche eventuali scritte sui disegni o nel videoclip sono da
tradurre". Si sceglie nelle opzioni (prima riga della scheda Schermo, "Lingua": Italiano o English) e si salva.
**Di base l'italiano**; la prima volta il gioco parte in inglese solo se il sistema è in inglese (scelta tecnica,
proposta da ambienti-2). Tradotti: titolo, pausa, opzioni (audio compreso), calibrazione, comandi e nomi dei tasti,
caricamento e consigli, avvisi e azioni ("Pick up", "Open"...), oggetti, la domanda di Nuova partita, le scritte finali
e i sottotitoli dello spot VHS. Restano uguali i nomi (Jilly Jubilee, Jubilee, Wonderwave Cruises, Splash Lagoon) e le
scritte nel parco, che sono già solo disegni o nomi ("LIVE SHOW", "CAM 3", "● REC" e la data dei monitor). La voce
dello speaker nello spot è già inglese (Kokoro, voce A): in inglese i sottotitoli dicono le stesse parole della voce
(il testo approvato nella bozza), in italiano restano le traduzioni. Tecnica: `godot/lingue/testi.csv`
(chiave = la frase italiana), autoload `Lingua`, test `godot/tests/test_lingua.gd`.
Entra nel gioco solo dopo l'ok dell'utente sugli scatti in inglese (titolo, opzioni, comandi).

## Tecnica

- **Godot 4.7.2**, renderer Forward+, per PC. Build automatiche con GitHub Actions e Release su GitHub.
- **Blender 5.2** usato come modulo Python (`bpy`) per modellare, fare il rig, animare e fare i render da script.
- **Meshy API** per immagini concept, modelli 3D e rig degli umanoidi. La chiave è nella variabile `MESHY_API_KEY`. L'utente non bada ai crediti, ma non vanno sprecati.
- **Crediti Meshy (16 ottobre)**: 14.628 crediti mensili, che si azzerano il 15 novembre. L'utente è d'accordo a usarli di più per la qualità:
  - rifare ad alta definizione gli oggetti della sala che non sono ancora di Meshy (struttura dell'area bimbi, funghi, secchio);
  - la sala della torre e gli scivoli nuovi.
  Si propone sempre all'utente con i render prima di metterli nel gioco.
- **Asset CC0**: texture da Poly Haven e ambientCG, modelli da Kenney e Quaternius.

**Continua nel titolo** (richiesta dell'utente del 25 ottobre: "ciò non significa che non ci debba essere continua sul menu, ovviamente!!"): il primo pulsante del menu, che compare solo se c'è un salvataggio. Riparte dall'ultimo checkpoint salvato su disco, anche dopo una chiusura o un crash. Il menu di prova F9 resta nascosto.

**Zone non ancora pronte sui PC lenti: A** (scelta dell'utente del 25 ottobre): se arrivi a una zona caricata dopo (risalita, torre, tunnel) prima che sia pronta, la sua porta resta chiusa col rumore del meccanismo finché la zona è pronta, poi si apre. Scartate B (la zona che compare a pezzi) e C (un attimo di nero con l'icona di caricamento). I caricamenti partono prima, quindi su un PC buono non dovrebbe capitare.

**Luci del tunnel sottomarino**: la richiesta di una luce blu da ogni oblò (25 ottobre, pomeriggio) è stata annullata dall'utente dopo aver rigiocato il tunnel: "come luce ci siamo in realtà. Quindi lascia stare la cosa delle luci dagli oblò". Le luci restano come nella v0.3.14.

**Inseguimento nel tunnel, richieste dell'utente del 25 ottobre (sera)**:
- "aggiungici un canto da sirena distorto ed inquietante, che possa dare l'idea di inseguimento pauroso": il canto è di lei, con la stessa gola sintetica della sua voce, a frasi sempre diverse (niente loop), più vicino e forte quando lei si avvicina. Tre proposte (A vocalizzo lento in minore, B rotto e rallentato, C coro stonato coi sussurri) da far sentire all'utente prima di metterlo nel gioco (ambienti-1, lavoro/canto-sirena);
- "se finisci in acqua in quella sezione, non puoi saltare": nell'acqua del canale il salto non funziona (sui gommoni e sulle banchine sì); dall'acqua si esce camminando dal gradino lungo le banchine (ambienti-2, lavoro/acqua-senza-salto).

**Scelte della sera del 25 ottobre** (pagine "Scelte della v0.3.15" e "Lavoro della notte"):
- **Canto di sirena: A, ritoccato.** Nota dell'utente: "devi però abbassare il respiro del 70%, alzare la melodia del 30% ed eliminare quel suono fastidioso di grattamento che compare ritmicamente". Il fiato del tunnel va a ×0,3, il canto a ×1,3; il grattamento erano i versi di lei (il ringhio raschiato ogni 4-6 s), che mentre canta non ci sono più. Sentito l'esempio ritoccato: "va bene, ma non so se basterà a dare l'impressione di inseguimento". Scartate B (rotto) e C (coro coi sussurri).
- **Lei che si stacca dall'oblò: A**, si scurisce fino al nero insieme alla sua luce (così resta la palpebra). Scartata B, la trasparenza di prima corretta.
- **Nuova partita con un salvataggio: A**, prima di partire chiede "Ricominciare da capo?" ("Il salvataggio verrà sostituito"), Sì e No, col cursore su No. Il salvataggio vecchio resta comunque fino al primo checkpoint della partita nuova.
- **La scritta finale**: "toglilo fine della demo. Dovrebbe essere fine del capitolo 1". Diventa "FINE DEL CAPITOLO 1". Niente crediti alla fine.
- **Luce sui poster rovinati**: il cartellone del corridoio e il pannello rosa dell'infermeria restano come sono (B per tutti e due).
- **Per l'inseguimento nel tunnel** (approvati, da far sentire e vedere prima): il battito del cuore che accelera quando lei si avvicina; un ritmo di colpi bassi come tamburi nello scafo, senza melodia né loop; gli effetti quando è vicina (bordi che si scuriscono, la camera che trema appena a ogni morso, la sua luce rosa che ti supera sulle pareti). Bocciata "lei più addosso": la distanza resta 8-18 m.
- **Per allungare il capitolo 1** (approvati come proposte, da guardare prima di metterli nel gioco): i bambini visti di sfuggita (il bambino col cubo e l'agnellino lontani in 3-4 punti nuovi; nota: "attenzione alle animazioni. falle bene."), 4-6 Polaroid nuove nascoste nelle zone che ci sono, 2-3 idee per un enigma nuovo in una zona che c'è già. Bocciato un altro spavento con lei.
- **Capitolo 2: non ancora** (D): prima si finisce bene il capitolo 1.
- **Il gioco anche in inglese: sì**, con la lingua nelle opzioni; nota: "anche eventuali scritte sui disegni o nel videoclip sono da tradurre".

**Scelte del 28 ottobre** (pagina "Proposte del 28 ottobre", con gli scatti, il video e i suoni fatti nel motore):
- **Cuore e ritmo nell'inseguimento: A, tutti e due**, come negli esempi sentiti (sotto il canto, più fitti quando lei è vicina, zitti quando prende o sparisce).
- **Effetti quando è vicina: sì**, come nel video: bordi scuri sotto gli 8 m (fino ai 3 m), tremito di meno di mezzo grado a ogni morso a vuoto (niente se l'oscillazione della camera è spenta), la sua luce rosa 7 m davanti al giocatore.
- **Inglese**: le schermate vanno bene. **Lingua alla prima partenza: A**, l'inglese solo se Windows è in inglese, se no l'italiano. **Voce dello spot**: la domanda era partita da un errore del coordinatore ("lo spot ha la voce in italiano"), e l'utente aveva scelto B, "una voce inglese nuova". In realtà la voce dello speaker scelta (A_uomo_caldo, Kokoro-82M am_michael) è già inglese, e in italiano ci sono i sottotitoli italiani: in inglese lo spot è già tutto inglese. I sottotitoli inglesi si allineano alle parole della voce. Rifatta la domanda giusta, l'utente ha risposto: "lasciamo la voce in inglese coi sottotitoli". In italiano resta la voce inglese coi sottotitoli italiani, com'è.
- **Polaroid nuove P12-P16: tutte e cinque approvate**, foto e posti come negli scatti (P12 torre, P13 risalita sotto l'oblò, P14 sala davanti all'acquario giallo, P15 zona del personale, P16 approdo del fiume lento). Il totale passa a 16.
- **Enigma nuovo: A, "I giocattoli al loro posto"** nella piscina a onde, con la nota: "ma facciamo che puoi spingere i giocattoli anche una volta che hai svuotato la piscina". I giocattoli si spingono col getto sia sull'acqua della pozza sia sul fondo vuoto, quindi l'ordine (prima i giocattoli o prima lo svuotamento) è libero. Scartate B (disegni a cera) e C (telecamera).
- **Lavoro della notte: A**, tutte le squadre insieme, accettando il rischio di un altro fermo per il limite settimanale.
- **Prossima build: B**, niente 0.3.16 al mattino: al mattino solo le cose nuove da guardare, e la build quando la chiede l'utente.

**Scelte del 29 ottobre** (pagina "Proposte del 29 ottobre", con i video e gli scatti fatti nel motore):
- **Bambini visti di sfuggita: approvati.** Sono due punti:
  - il bambino col cubo nel corridoio del fiume della risalita, solo dopo lei all'oblò;
  - l'agnellino davanti alla prima galleria di servizio del tunnel.
  
  Approvate anche le animazioni rifatte per tutti i bambini. **Terzo punto: A**, bastano questi due. **Agnellino della scala: A**, si tuffa nel buco come nel video. Entrano dopo l'ultima correzione del collaudo: il bambino del corridoio sparisce solo quando è tutto coperto.
- **Enigma dei giocattoli: approvato** come nel video. Paperella, pallone e balena si spingono col getto sui loro cerchi, sull'acqua o sul fondo vuoto. I gonfiabili e i palloni da spiaggia vanno sulla spiaggia della piscina. **Disegno al buio: A**, un filo di luce propria, come i pastelli fosforescenti del bordo dei cerchi. **Suoni: A**:
  - il tonfo dei cerchi è la fine della saracinesca, più grave;
  - il risucchio degli scarichi è lo svuotamento della piscina, rallentato.
- **Scarabocchi a pastello: approvati**, i 18 muri in 7 zone dei fogli. **Nella luce rossa della risalita e nel fiume: A**, restano così e si scoprono avvicinandosi.
- **Squalo che si gira: A**, lo spazio fra il braccio alzato e la testa resta, perché fa parte della posa.
- **Lei nell'oblò della torre: B**, com'era prima. Si rimette un po' di rosso solo dentro la vasca, senza far tornare le righe rosa viste dalle condotte.
- **0.3.16: B**, più avanti, quando la chiede l'utente.
- **Lavoro: A**, tutte le squadre insieme.

**La nebbia viola (29 ottobre)**: l'utente ha passato la "nebbia viola" del suo gioco NotHuman, fatta per Three.js. È una nebbia volumetrica calcolata con la profondità, più un filtro colore viola. È stata tradotta in Godot e provata nell'infermeria, nella sala principale e nell'inseguimento del tunnel.
- Forza 1,2 ("la 1,2 ci sta", "la 2,2 è troppa").
- Meno nebbia lontano: "riducila un po' nella visuale lontana della stanza, è troppa". Scelta la **B**, che arriva fino a 4,5 m e si dirada da 1,8 m.
- "Potremmo anche tenerla solo in alcuni ambienti", e "assicurati solo di farla apparire gradualmente quando entri negli ambienti dove ci sarà".
- Nella prossima build va in infermeria, sala principale e inseguimento nel tunnel sottomarino. Compare piano entrando nella zona e svanisce uscendo.
- Nelle opzioni c'è la voce "Nebbia viola: sì/no", accesa di serie ("sì e sì" dell'utente, 29 ottobre).

**Riscontro dell'utente sulla v0.3.16 (30 ottobre)**, giocata la build. Correzioni chieste:
- **Nebbia sul fondo della piscina delle onde**: troppo forte. Va ridotta a "pochissimo più che nel resto della stanza" (grafica-2).
- **Corridoio vuoto prima della zona del fiume**: "sistemalo". È il corridoio in fondo alla scala che scende al fiume, quello con l'oblò di lei. **Scelta A+C** (pagina "Corridoio prima del fiume", 30 ottobre): corridoio di servizio coi tubi delle pompe (dalla sala pompe dietro la scala al capannone), quadro elettrico spento, valvola a volantino, bidoni, carrello con secchio, griglia di scolo e cartello a disegni, più le macchie umide, la muffa e la pozza della C, che filtrano dalla vasca dell'oblò. Arredo lungo il muro di fronte all'oblò, luce di adesso. **Vederlo prima: no**, lo vede nella build (ambienti-1).
- **Zona prima di prendere il salvagente**: "troppo luminosa ora". Torna buia come nella 0.3.15, come da scelta del 23 ottobre (grafica cerca la causa).
- **Tunnel dell'inseguimento sottomarino**: "troppo luminoso ora". Torna buio come nella 0.3.15; la nebbia resta, ma non deve illuminarlo (grafica-2 e grafica).
- **Agnellino del tunnel**: "si vede che sparisce perché gli corri dietro". Non deve mai sparire mentre si vede (mascotte).
- **L'altro agnellino**, che nella 0.3.16 "si gira lentamente per andarsene": "mi piaceva di più prima". Torna la girata veloce della 0.3.15 (mascotte).
- **Inseguimento, vasche dei bersagli verdi** (non la torre: le condotte dell'inseguimento): entrando negli scivoli si vede l'acqua trasparente da sotto. Da sotto deve sembrare acqua; l'occhio non deve andare sotto il pelo (ambienti-2).
- **Squalo all'inizio, quando si gira**: "mette male una pinna attaccata al braccio, anche il braccio stesso, animalo un po' di più in quella fase". Più animazione per braccio e pinna nella girata; la posa col braccio alzato resta (scelta A del 29 ottobre) (mascotte).
- **Squalo, ruggito in faccia**: "troppo buio, totalmente nero". Durante il ruggito la faccia e la bocca si devono vedere, tenendo la luce viola dalla porta (grafica).
- **Lo scivolo dalla torre all'area seguente** (il tubo dalla torre all'inseguimento): "piegato male e mezzo compenetrato". Va rifatto liscio, senza entrare in niente (ambienti-2).
- **Grana della pellicola**: "con la nebbia stona, mettiamola off by default". È già spenta di serie dalla v0.2.1; si rimette spenta anche per chi l'ha salvata accesa, e si controlla che la nebbia stessa non sembri granulosa (grafica-2).

**Riscontro della sera del 30 ottobre**, giocando ancora la v0.3.16:
- **Ambienti più luminosi?** "a me sembra che diversi ambienti siano più luminosi di prima". Poi: "Non credo sia la nebbia, la zona più diversa è quella del fiume, ingresso e uscita. Prova a vedere anche rispetto a due build fa, l'ultima mia modifica alle luci è stata quando ti ho fatto abbassare le luci bianche" (le bianche al 40% fisse sono della v0.3.12). Si misura il fiume, all'ingresso e all'uscita, nelle build dalla 0.3.12 alla candidata, e si torna come nella build giusta (grafica-2 e mascotte). Prima misura: fra 0.3.15 e 0.3.16 luci ed esposizione sono uguali dappertutto; cambia solo dove c'è la nebbia viola, dove i neri diventano grigio-viola. Pagina "Il buio con la nebbia": **C, la nebbia non si tocca**, con la nota "Non devi toccare nulla, la causa è nelle versioni precedenti e non l'avete trovata ancora". Fra 0.3.12 e 0.3.15 impostazioni grafiche, ambiente, progetto e luci bianche sono identici; nel fiume sono cambiati i contenuti (pile non più specchiate nella 0.3.13, scatole colorate nella 0.3.14, più fitte all'ingresso e alla piazza; oblò di lei nei corridoi dell'ingresso e dell'uscita nella 0.3.14): si misura quale cambia la luce. Mascotte: luce per luce, nel fiume tutte le bianche e calde sono al 40% al disegno anche dopo due morti, e fra 0.3.12, 0.3.14 e 0.3.16 le lampade del fiume sono identiche. Poi l'utente ha trovato la causa: "sono quelle tonde che sporgono dai muri del tunnel sottomarino. Abbassale al 20% di ora. tutte" e "il problema era questo, non toccare altro". **Le lampade tonde a muro del tunnel sottomarino (le lampade a gabbia col globo, calde e verde-azzurre dei coralli, e quelle di presa, portello, scala, bocche e ostacoli) scendono al 20% di adesso, luce e globo** (ambienti-2). Lo scurimento del fiume, la misura delle build vecchie e gli altri ritocchi di luce si fermano; restano solo le correzioni già fatte che aveva chiesto in mattinata (zona del salvagente, tunnel, fondo della piscina).
- **Linea a zig-zag sui muri**: "Questa texture di questa linea a volte più o meno stretchata me la togli ovunque" (foto in `docs/riscontri/foto/2026-10-30_linea_zigzag.jpg`). Si toglie in tutte le zone (ambienti-1).
- **Passi**: "il rumore dei passi va rifatto, è troppo ticchettoso al momento". **Scelta A, scarpe di gomma** (pagina "I passi del giocatore"): suoni nuovi, un tonfo morbido e smorzato senza tic; sul bagnato un piccolo sciac della suola, sulle grate e sul metallo un suono sordo e basso; atterraggi uguali; la camminata nell'acqua alta resta com'è. **Sentirli prima: no**, vanno direttamente nella build (ambienti-2). **Ritmo: A, "una via di mezzo"** (domanda 3 della pagina): passi più lunghi, a metà fra prima (4,5 al secondo camminando, 5,5 correndo) e la proposta (2,6 e 3,4): un passo ogni 1,0 m camminando, 1,3 m correndo e 0,7 m accovacciati; il dondolio della camera resta ampio uguale e segue i passi.
- **Poster della sala**: "ci sono due poster rettangolari sul muro in fondo della sala centrale, vanno bruciati e scarabocchiati moltissimo" (grafica-2, come gli altri poster rovinati, al livello più forte).

**Scelte del 31 ottobre** (pagine "I teli di Jilly" e "La mano dello squalo", dopo la v0.3.17):
- **Teli della sala** (i due teli con Jilly ai lati della statua, bruciati e scarabocchiati nella 0.3.17 per un errore del coordinatore: non erano i poster chiesti, vedi sotto): **"così"**, restano come sono, anche se da dove arrivi sono quasi neri e le bruciature si leggono solo da vicino. Scartate A (vernice chiara sulla faccia), B (meno bruciati dove arriva la luce), A+B e C (vernice fluorescente). **Vederli prima: no.**
- **Squalo, apertura a 6 s**: era la mano destra alzata. Le dita lunghe erano legate più alla testa e all'avambraccio che alla mano, e quando il braccio si allontana dal muso si stiravano a strisce; si legano alla mano. Con le dita legate alla mano, nella minaccia le punte arriverebbero a pochi centimetri dagli occhi e la camera si tirerebbe indietro. **Scelta A**: nella minaccia (2,6-5,3 s) la mano destra va 10 cm verso il lato e il polso gira di 30°; le punte restano a 26 cm, la camera non si sposta e la bocca resta addosso (circa 0,48 m). Scartate B (mano 15 cm verso il lato), C (ruggito 17 cm più lontano) e D (lasciare l'apertura). **Vederla prima: no** (mascotte).
- **Poster del muro in fondo della sala** (precisazione dell'utente, 31 ottobre): «i teli che dicevo io non sono quelli, sono i due sul muro in fondo, uno ha una balena tipo». Sono i cartelloni del muro nord, di fronte all'ingresso (delfino, balena, polpo): quelli che si vedono su quel muro vanno bruciati e scarabocchiati moltissimo, come chiesto il 30 ottobre (enigmi). I teli accanto alla statua restano come sono.

**Riscontro dell'utente sulla v0.3.19 (1° novembre)**, giocata la build:
- **Vasche con gli scivoli dell'inseguimento**: "si vede ancora sotto l'acqua nella zona delle vasche con gli scivoli. ne hai corretta solo 1!!". La correzione del 30 ottobre copriva solo una parte delle vasche. Vanno corrette tutte le acque in cui entra o sotto cui passa uno scivolo: da sotto sembrano acqua, e l'occhio non va mai sotto il pelo. Serve un test che le giri tutte (ambienti-2).
- **Bambino col cubo**: "Mi è spuntato il bambino con la testa di scatola per la prima volta. mi sa che l'hai scriptato male perché non era mai apparso." Si controlla quando compare davvero e perché nella 0.3.16, nella 0.3.17 e nella 0.3.18 non compariva (mascotte). La regola approvata il 29 ottobre resta finché l'utente non dice altro: nel corridoio in fondo alla scala verso il fiume, solo dopo lei all'oblò, mai sotto gli occhi.
- **Corridoio degli scatoloni del fiume**: "La parte con gli scatoloni è nuovamente più luminosa. Hai fatto casino un'altra volta con le luci?". Torna buio come nella 0.3.18. Si cerca la causa fra le novità della 0.3.19 e si corregge solo quella; dentro, la stanza delle pozze resta com'è (grafica-2).
- **Pile di scatoloni**: "le scatole di quella parte sono dei muri troppo regolari, puoi renderle più sfalsate tra di loro e anche aderenti ai vari muri, in modo che non rimangano spazi aperti nel percorso che fa il giocatore lì prima del salvagente?". Le pile diventano sfalsate fra loro (altezze, rientri e sporgenze diversi) e aderenti a muri, rocce e transenne, senza nessuno spazio aperto lungo il percorso fino al salvagente. Restano il corridoio di circa 4,5 m, le scatole colorate, il buio e niente luci nuove (ambienti-1).

**Risposte dell'utente del 1° novembre sera** ("1 Si 2 Molto di più crea un pattern interessante, disordinato, ma chiudendo bene tutto. 3 ERANO AL 20 QUELLE 4 A ma animalo meglio. 5 A"):
- **Acqua nelle bocche dei tubi dell'inseguimento: sì.** Va bene la parete d'acqua nella bocca dei 6 tubi che partono dalle vasche dei bivi, con l'acqua più bassa: vasche dei bivi e scoli a 70 cm, bacino a 74 (ambienti-2, lavoro/vasche-sotto).
- **Pile di scatoloni: molto più sfalsate.** Un disegno interessante e disordinato, ma tutto chiuso bene (ambienti-1).
- **Lampade del corridoio delle pile: al 20%.** "ERANO AL 20 QUELLE": per l'utente sono le stesse lampade tonde a muro che il 30 ottobre aveva fatto mettere "al 20% di ora. tutte". Noi le avevamo abbassate solo nel tunnel, e il corridoio era rimasto al 60%. Scendono al 20% di come erano nella 0.3.16, luce e globo (grafica-2). Le altre lampade uguali del fiume (16 sull'anello, una all'approdo e una sulla piazza) scendono anche loro al 20%, risposta dell'utente: "A 20 anche quelle". Restano com'erano le 5 rotte, che sono spente, e la lampada della valvola degli acquari nella sala, che segnala l'enigma.
- **Bambino col cubo: A, "ma animalo meglio".** La regola resta: compare a chi si ferma nel corridoio o torna indietro, solo dopo lei all'oblò, mai sotto gli occhi. Si migliora l'animazione di tutta la sequenza: quando è fermo, la testa che segue, la partenza e la corsa (mascotte).
- **Faretto del cartello delle pozze: A**, resta così, con l'alone sul muro.

**Versione 0.3.20 (2 novembre)**: contiene le correzioni qui sopra.
- Il giro finale del collaudo ha notato una cosa da sapere: col bacino più basso, la scaletta di SB1 parte sopra il bordo di piastrelle, che ora sta 26 cm sopra l'acqua.
- **Ancora da decidere con l'utente**: l'angolo vuoto di circa 2 m a sinistra dell'ingresso degli scatoloni, dove sparisce il bambino col cubo. Si vede dalla soglia girandosi a sinistra; da 4 m lo coprono le pile e l'anta.
  - A: resta vuoto.
  - B: una pila nell'angolo, e il bambino sparisce dietro di lei (ambienti-1 e mascotte).
  Nella 0.3.20 è come nella 0.3.19.
  **Deciso il 4 novembre: B** (vedi sotto).

**Dopo la 0.3.20: correzioni e ritocchi del capitolo 1 (4 novembre)**. L'utente: "ti faccio le correzioni ma tu aspetta a ripartire, mettiamo insieme tutte le correzioni e ti dico io quando andare". **Si parte solo quando l'utente scrive «vai».**
- **Cartello delle pozze**: "spostiamolo più lontano, così è troppo facile". **Scelta B**: va nel corridoio del personale prima dell'infermeria (dopo l'approdo, con l'oblò di lei), lontano dalla porta dell'infermeria, col suo faretto bianco. L'infermeria torna senza cartello e senza faretto (enigmi).
- **Giro di raffinamento**: "Come quantità di gameplay secondo me ci siamo col capitolo 1. Mi fai un giro di raffinamento con proposte per migliorare il gioco?". Le sette squadre hanno proposto ritocchi a quello che c'è (proposte in `docs/proposte/raffinamento/` sui branch `lavoro/proposte-raffinamento-*`); l'utente ha risposto sulla pagina "Ritocchi del capitolo 1" (https://claude.ai/artifact/7xSt3QTin66sQ79XNyxFDk). Non ha chiesto di vedere o sentire niente prima.
  - **Sì**:
    - scaletta del bacino allungata di due pioli fino sotto il pelo (A);
    - lampade rosse della scala di servizio alzate di 5 cm, fondo a 2,03 m (A);
    - entrando nei tubi dalle vasche gli occhi restano almeno 3 cm sopra l'acqua, con un test che lo controlla (A);
    - cima della scala di servizio: strisce gialle e nere sul pavimento e fascia catarifrangente sul muro, nessuna luce nuova (A);
    - Polaroid: album nel menu di pausa con 16 cornici, contatore sempre "n su 16" (A);
    - cassaforte: clic a ogni cifra, chiavistello e cigolio col codice giusto, niente col codice sbagliato (A);
    - dischi del fiume: colpo di lamiera sul disco, poi motore e catene della chiusa (A);
    - "fatto giusto": il jingle della botola accorciato a 2-3 note a ogni enigma risolto (A);
    - bambini: passi di corsa leggeri, diversi per il cubo e per l'agnellino (A);
    - agnellini animati come il bambino col cubo, tutti e due (A);
    - lei nelle condotte: una salita diversa per vasca, tempi uguali (A);
    - cuore nelle condotte solo quando lei è su; i colpi bassi restano nel tunnel (A);
    - luminosità del primo avvio: seconda prova su uno scatto vero del corridoio delle pile (A);
    - angolo all'ingresso degli scatoloni: una pila, e il bambino sparisce dietro (B);
    - ripartenze: togliere il lavoro ripetuto (obiettivo 2-4 s) e, dalla seconda morte nello stesso punto, scena della presa di 1 s (C = A+B);
    - pile del fiume costruite una volta e salvate già pronte (A);
    - peso: texture degli oggetti piccoli e della torre da 2048 a 1024 (circa -290 MB), con scatti prima e dopo da approvare (A);
    - effetti al primo uso preparati nel riscaldamento (A);
    - qualità scelta in automatico al primo avvio con una prova di pochi secondi (A);
    - "Avvio sicuro" proposto dopo una chiusura di colpo (qualità bassa e l'altro driver) (A).
  - **No, restano così**: reazione di lei al getto, occhio che si abitua al buio, usura della stanza delle pozze, segni sugli scoli, segni fosforescenti nel fiume, spie delle pozze, strisce nei tubi dell'inseguimento, volantini e stile dei poster.
  - **Giocattoli**: i cerchi restano coi loro colori, ma "puoi però spostare il disegno guida sulla torre con lo scivolo e il secchio gigante, in un punto facilmente raggiungibile e ben visibile" (la struttura dell'area bimbi della sala).
- **Scelte della 0.3.21 (6 novembre)**, risposte sulle pagine "Scelte della 0.3.21" (https://claude.ai/artifact/VoAahMHss4xuEdsmayrVon) e "Texture più leggere" (https://claude.ai/artifact/WPSBeWMYemURYegMdMKBzy). Non ha chiesto di vedere niente prima.
  - **Disegno guida dei giocattoli: A**, va bene così. Resta il cartoncino sulla ringhiera della torretta col tetto blu, all'altezza degli occhi.
  - **Salite di lei nelle vasche delle condotte: C**, lo scambio. La mano che si aggrappa al bordo va nella vasca 3, dove lei si arrampica davvero fuori da dietro il muro; la salita veloce con l'occhio puntato va nella vasca 2. Tempi uguali.
  - **Texture più leggere: sì**. Oggetti piccoli e torre da 2048 a 1024, exe da 1,92 a 1,79 GB.
  - **Strisce in cima alla scala di servizio: B** (risposta delle 11:47, senza chiedere di vederle). Il nastro giallo e nero sul pavimento e la fascia sul muro diventano appena fosforescenti, come la ciambella del fiume: brillano pochissimo di luce propria e non illuminano niente intorno, così la strada fino alla porta di C3 si vede nel buio. Solo qui: nel fiume e nei tubi resta il no ai segni fosforescenti. Prima l'utente aveva chiesto della "texture grigia sulla parete" in fondo al corridoio, quella con l'oblò di lei: "sembra un glitch". Era il cielo, visto solo negli scatti di prova fatti senza il corridoio C3 dietro la porta; nel gioco vero lì c'è C3 al buio. Cercando altri punti come questo, ambienti-1 ha chiuso una fessura vera di 31 cm nel pavimento fra la camera delle onde e la sala pompe, e un controllo della CI (tests/controllo_cielo.gd) guarda il cielo lungo tutta la strada.
- **Vasche delle condotte come giochi per bambini (richiesta dell'utente, 6 novembre)**: «miglioriamo un po la zona delle vasche dove Jilly si affaccia mentre tu spruzzi i bersagli. Sia le vasche che i bersagli sono troppo low quality. Dovrebbero sembrare giochi per bambini. Ci vorrebbe qualche decorazione tipo cartonati fatti sempre in stile pastello a cera. Robe così, fatte dai bambini negli anni». Le risposte sono sulla pagina "Vasche delle condotte" (https://claude.ai/artifact/YU4Vfrg1twVoJXimPrKbyL).
  - **Vasche**: restano uguali. Nota dell'utente: «Lascia le vasche uguali ma aggiungi degli stendardi giganti appesi nel vuoto dietro, nella distanza, niente disegni ai, falli come s'è fossero lenzuoli appesi e colorati dai bambini. Per il resto non toccare». Gli stendardi li fa grafica.
  - **Bersagli: A**, il tiro a segno da luna park a pastello sbiadito. Sulla paratia giusta un sole sorridente, sulla sbagliata un pesce con gli occhi a croce, spento e scrostato. I montanti sono a strisce caramella; luce verde, anello di led e lampada rossa restano. **L'utente vuole vederli prima**, negli scatti del gioco. Li fa grafica-2. **Approvati il 6 novembre** («Sì», pagina "Bersagli nuovi": https://claude.ai/artifact/CnUVRfW8uLRXFMVP3f5EhU), così come negli scatti di lavoro/bersagli-luna-park 90756a37.
  - **Cartonati: A**, le sagome in piedi del club dei bambini della nave: 12 animali del mare, 4 per vasca, da 60 cm a 1,3 m, legati alle ringhiere e ai pilastri. Hanno età diverse (slavate e gonfie d'acqua, riparate con lo scotch, una nuova per vasca). Al posto della firma c'è una manina colorata. Li fa enigmi.
  - **Jilly fra i disegni dei bambini: A**. Nei disegni vecchi è la mascotte sorridente coi pesci, nei recenti è alta coi tentacoli sopra i bambini piccoli, nell'ultimo c'è solo l'occhio. Niente sagoma di lei.
  - **Quando: B**, tutto nella 0.3.21, che aspetta queste cose.
  - **Stendardi giganti: A** (pagina "Stendardi giganti": https://claude.ai/artifact/K76usGjRpdHZHkyRavGAJv, risposta delle 14:56, senza chiedere di vederli). I primi, di 3 x 4,5 m, dalle vasche sembravano lenzuoli grandi e non stendardi giganti (ricontrollo di enigmi). Diventano di circa 6 x 9 m ciascuno, fatti di più lenzuoli cuciti, ognuno con la sua tinta sbiadita e le cuciture che si vedono, coi disegni dei bambini più grandi. Dalle vasche prendono dal 40 al 60% dell'altezza dello schermo. I posti sono quelli misurati da enigmi: il primo 5 m più a nord (prima copriva una lampada appesa), il secondo e il quarto appesi più in alto, il terzo a ovest della vasca 3. Ogni bastone è legato con corde annodate a golfari avvitati sotto le travi, e le mollette stanno a cavallo del bastone. Niente copre bocche, paratie, bersagli, lampade o i punti dove sale lei, e sopra dove si passa restano liberi 2 m.
- **Sala della torre chiusa in cima: A** (stessa pagina, voce TORRE_CIMA, risposta delle 14:56). Il controllo del cielo di ambienti-1 ha trovato che la sala della torre non ha soffitto: dalla discesa, guardando in su, si vede il cielo scuro sopra le bandierine (così dalla 0.3.8). Si chiude con un soffitto buio di travi e lamiere, come quello della sala delle condotte, e le luci della sala restano come sono. Si fa nella 0.3.22, dopo questa versione. Nella 0.3.21 ambienti-1 ha già chiuso la fessura vera sulla soglia del portone della torre.
  - **Niente disegni fatti con l'IA** per stendardi e cartonati: si usa il pastello del gioco (assets_src/scarabocchi/pastello.py).
- **Richieste dell'utente sulla 0.3.21 (7 novembre)**, dopo averla giocata. Si fanno nella 0.3.22.
  - **Luminosità iniziale: via.** «La regolazione della luminosità iniziale non mi piace, levala». Al primo avvio non c'è più la calibrazione; la luminosità resta nelle opzioni. La fa grafica.
  - **Crash del menu audio.** «Mi è crashato andando dal menu su audio»: da riprodurre e correggere, con un test in CI. Lo fa grafica.
  - **Squalo dell'inizio.** «Lo squalo all'inizio non mi incute timore ancora. La bocca non la chiude completamente, dovrebbe. Inoltre togliamo il tremore della camera che non fa nessun effetto. Arretriamo leggermente la camera, pochissimo.» La bocca si chiude del tutto nel morso, via il tremolio della camera, camera un poco più indietro: li fa mascotte. Per fargli più paura mascotte prepara 2-3 proposte scritte, da scegliere in un questionario.
  - **Schermata di caricamento con Jilly.** «Mettiamo un loading screen personalizzato, con jilly che ti guarda e sbatte l'occhio inclinando la testa.» Jilly vera del gioco, nel buio, in ogni caricamento; l'utente la vede prima che entri nel gioco. La fa grafica-2.
  - **Guanto sul fucile ad acqua.** «La mano del giocatore che tiene la pistola d'acqua è ancora uno stick grigio. Creiamo un guanto tipo topolino, posizionato bene sul fucile ad acqua.» Guanto bianco da cartone animato vecchio stile (quattro dita grosse, polsino arrotolato, cuciture sul dorso), generico e non di un personaggio, ben chiuso sull'impugnatura. L'utente lo vede prima che entri nel gioco. Lo fa ambienti-1.
  - **Domande della 0.3.22** (pagina https://claude.ai/artifact/Nwy412WqHU4CyCkFGDLsWz, risposte delle 10:49, senza chiedere di vedere niente):
    - **Soffitto della torre: B**, il tetto resta com'è nella 0.3.21, chiuso e buio, senza soffitto di travi e lamiere. Nella 0.3.21 mancavano due pezzi del tetto del modello (7,3 e 3,6 m²), rimessi. La scelta A del 6 novembre (soffitto di travi) non si fa più.
    - **Ombra sulla paratia sbagliata della vasca 3: C**, resta. La fa la lampada da lavoro della vasca 3 quando il pannello aperto sale dietro un pezzo della struttura.
  - **Guanto sul fucile ad acqua** (pagina "Il guanto sul fucile", https://claude.ai/artifact/P59THLguFh87iEnfXhbboK, risposte delle 19:30, senza chiedere di vederlo):
    - **Dove: A.** Il fucile resta dov'è. Il guanto va sulla mano destra, sull'impugnatura, che resta sotto il bordo dello schermo; il braccio sinistro grigio, l'unico che si vedeva, si toglie. Lo stick grigio sparisce, il guanto non si vede.
    - **Colore: A**, bianco pulito da cartone animato.
    - **Misura: A**, grosso da cartone animato: dita tonde di circa 2,5 cm e polsino largo.
  - **Schermata di caricamento con Jilly** (pagina "Caricamento con Jilly", https://claude.ai/artifact/9UKeHQngk7WT2XrxQ3SS7L, risposte delle 19:30): **approvata così com'è nel video** (lavoro/caricamento-jilly bb377830). Inquadratura A, Jilly a mezzo busto con le mani sul bordo della vasca e la sala dietro; sfondo A, video a tutto schermo con un velo scuro a sinistra dietro i testi; scritta A, lucina rossa, «Caricamento della sala…», percentuale e barra sottile azzurra.
  - **Lo squalo fa più paura** (pagina "Lo squalo fa più paura", https://claude.ai/artifact/SdCMWMqDwpgV7jHB7oyXxU, risposte delle 19:32, senza chiedere di vederle): **sì a tutte e tre le proposte di mascotte**, insieme:
    - **Il buio prima**: la scena parte quasi al buio, si sentono solo il fiato e le gocce di bava; la luce del corridoio sfarfalla e a ogni lampo lo squalo è più vicino (tre lampi), poi resta accesa con la bocca a 30 cm.
    - **Morsi imprevedibili**: una pausa lunga a bocca spalancata e immobile, in silenzio salvo il respiro, poi uno scatto improvviso fin quasi alla faccia; la bocca resta chiusa 0,3 s, coi denti incastrati, e il colpo è più secco e basso.
    - **Ti annusa**: prima di aprire la bocca il muso passa lento lungo il corpo del giocatore fino alla faccia, col fiuto da sinistra a destra in cuffia; una goccia di bava cade sullo schermo e scivola; poi la bocca si spalanca. La scena si allunga di 2-3 s.
    - Restano le correzioni già fatte: bocca chiusa del tutto nei morsi, niente tremolio, camera 10 cm più indietro (lavoro/squalo-0322 c8c732ce).
  - **Lo squalo nella 0.3.22, com'è uscito** (8 novembre, notte): i tre lampi hanno una luce rossa dall'alto che illumina solo lui, così al primo lampo si riconosce (collaudo di grafica-2: prima era una sagoma nera); mentre annusa la camera segue il muso solo al 15%, così il fiuto passa da sinistra a destra; la mano destra resta alzata e non entra nel cartello del pavimento bagnato. Due dettagli sono nella pagina «Lo squalo della 0.3.22» (https://claude.ai/artifact/8h1fPPKeAz2G87Qko7RvCf), senza risposta all'uscita, e la 0.3.22 esce con A in tutti e due: **faccia col riflesso viola mentre ti annusa** (A; B: scura, solo la sagoma) e **goccia lucida e tonda** (A; B: più bava, densa e filante).
  - **Risposte sulla pagina «Lo squalo della 0.3.22» (8 novembre, 10:42 ora italiana, con la build della 0.3.22 già in corso; vederli prima: no)**: **faccia A**, il riflesso viola resta acceso mentre ti annusa, com'è nella 0.3.22. **Goccia B**: «più bava», meno tonda e lucida, più densa e torbida, con un filo che la tiene al muso per un attimo prima di scivolare. Si fa nella 0.3.23 (mascotte, lavoro/squalo-goccia-b). Come promesso nella pagina, l'utente la vede su scatti veri dal gioco prima che entri nella versione. La goccia A è salvata in `assets_src/mascotte/scartati/goccia_schermo_A_0322.gdshader`.
  - **Crash al primo ingresso nella sala (trovato dal collaudo della 0.3.22, c'era già nella 0.3.21)**: con un profilo nuovo la prova automatica della qualità partiva dopo il cambio di scena con l'albero nullo; lo schermo restava nero e l'exe release andava in segfault. Corretto nella 0.3.22 (caricamento.gd prende l'albero prima), con test_primo_ingresso e il giro primo_avvio nella Prova su Vulkan. Probabilmente era il crash dell'utente.
  - **Guanto: passa alla 0.3.23** (8 novembre, notte). Il guanto è fatto (scelte A/A/A dell'utente, restano), ma la prima volta che la luce di lei all'oblò lo prende il gioco compila una pipeline e si ferma un attimo (test_riscaldamento_pipeline, caso 2); la causa non è ancora trovata. La 0.3.22 esce con la lancia di main. Il modello aggiornato è su lavoro/guanto c54e434a (spiraglio fra anulare e mignolo chiuso; lo strappo sulla punta dell'indice è ancora da correggere).
  - **Risposte sulla pagina «Domande della 0.3.23»** (https://claude.ai/artifact/P1Dyf9fPAfCXeaoLYyGEfE, 8 novembre, 22:45 ora italiana; vederle prima: no; tutte e tre A):
    - **Goccia di bava B: va bene così**, entra nella 0.3.23 (mascotte, lavoro/squalo-goccia-b 7ef6ed5b). È lattiginosa al centro e limpida sul bordo, dove fa da lente. Un filo curvo di bava la tiene al mento dello squalo per mezzo secondo, poi si spezza e i capi si ritirano; poi la goccia scivola giù lasciando una scia bagnata. La goccia A della 0.3.22 resta negli scartati.
    - **Pareti del canale vicino alla ciambella: così**, con le piastrelle verde-acqua illuminate dalla ciambella, come il resto della vasca. Prima erano nere perché le pareti dei canali erano girate al contrario; si sono girate correggendo la riga chiara del fiume lento (lavoro/riga-fiume).
    - **Suggerimento del visore delle Polaroid: elenca anche i tasti del joypad**, come i consigli della schermata di caricamento: «E · Spazio · clic · A · B per continuare», anche in inglese. Vale anche col visore aperto dall'album della pausa. Si fa nella 0.3.23 (grafica-2).
  - **0.3.23 uscita** (9 novembre; Release v0.3.23 pubblicata alle 13:35 UTC da main 48553e74, collaudo finale superato): guanto sulla lancia, goccia di bava B, clic del mouse nel menu F9, suggerimento del visore coi tasti del joypad, fiume lento senza la riga chiara, torre e inseguimento senza fotogrammi lunghi, lampade d'emergenza della torre attaccate al muro anche entrando dal portone (prima due finivano dentro il muro e una poggiava su un tubo). Per la 0.3.24, già in lavoro: costruzione del tunnel senza passi lunghi; Polaroid appoggiate 3-4 mm sopra il pavimento (P05 e P08 a 7-8 mm) da abbassare, con un controllo automatico; la Polaroid 16 col fiume fermo a lungo; la rete di sicurezza della goccia; uno scatto di 0,2-1 s caricando una zona a disco freddo.
  - **0.3.24 uscita** (10 novembre; Release v0.3.24 pubblicata alle 01:12 UTC da main 26f399fe, collaudo finale superato): il tunnel sottomarino si prepara a piccoli pezzi nelle condotte (prima fino a 0,4 s fermo, ora al massimo un piccolo scatto quando compare); le 16 Polaroid appoggiate a 0,2 mm, girate col piano sul fondo in pendenza, la P16 anche col fiume fermo a lungo; la goccia di bava pronta prima di comparire. Nelle note, il blocco di circa un secondo ripartendo dal primo checkpoint del tunnel (c'era già). Per la 0.3.25, già in lavoro (lavoro/caricamenti-thread, in ricontrollo): i caricamenti dal disco nel thread (sagome, suoni, materiali del tunnel), la torre e l'inseguimento tenuti fra le ripartenze, il tunnel sotto i 33 ms anche quando compare e quando è pronto, niente blocco ripartendo dal primo checkpoint del tunnel; poi test_torre robusto e l'oggetto in più a ogni morte.
  - **0.3.25 uscita** (10 novembre; Release v0.3.25 pubblicata alle 11:22 UTC da main 6da98e77). L'utente ha chiesto di fermare le prove («sono due giorni che fai prove») e di pubblicarla così: la Prova su Vulkan non era finita e il collaudo finale si è fermato a metà (ripartenze nel tunnel superate). Dentro: niente blocco di circa un secondo ripartendo dal primo checkpoint del tunnel, tunnel preparato a passi più corti, sagome, materiali e suoni caricati in sottofondo, ripartenze nella torre e nell'inseguimento più veloci, perno della porta del risveglio liberato. Squadre ferme. Pronti ma non uniti, da riprendere solo se l'utente lo chiede: tunnel sotto i 33 ms (lavoro/tunnel-fotogrammi-33 268a13b4, ricontrollato) e lancia a FOV largo (lavoro/lancia-fov 1e123eec).
- **Niente calibrazione della luminosità al primo avvio (richiesta dell'utente dopo la 0.3.21, 7 novembre)**: «non mi piace, levala». Al primo avvio il gioco parte dal titolo, senza la schermata della luminosità. La luminosità nelle opzioni resta: il cursore e «Calibra la luminosità…» nella scheda Luminosità. La scena che si apriva da sola è in `godot/addons/grafica/scartati/`. Si fa nella 0.3.22.

## Analisi del capitolo 1 e direzione nuova (15 novembre)

Richiesta dell'utente: «Ho lavorato a questo gioco per settimane. Si tratta di un gioco ispirato a poppy play time. Il risultato di questo primo capitolo non è male, ma sono sicuro che non stupirebbe abbastanza da distinguersi su Steam. Analizzalo come se tu fossi un giocatore di videogiochi stagionato. Trova i punti deboli in tutto il gameplay. Dopo proponimi miglioramenti.»

L'analisi è nella pagina "Analisi del capitolo 1", https://claude.ai/artifact/SHq2ZGYPCGbkhJvNPzQhEQ. È fatta sul codice, su questo documento, sui riscontri e sugli scatti: il gioco intero qui non gira. I dieci punti deboli:
1. non c'è la frase che lo distingue: la struttura è quella del primo capitolo di Poppy Playtime;
2. fino all'inseguimento non si rischia niente: lei si vede sei volte senza conseguenze;
3. nelle fughe non si decide niente: nel tunnel lei va a 4,6 m/s e il giocatore a 5,8, e nei passaggi lenti è tenuta a 8 m, quindi lo spruzzo non serve;
4. lo zaino fa quasi sempre da telecomando;
5. gli enigmi si risolvono copiando un disegno, e tre su sei sono sui colori;
6. lo squalo sparisce dopo il primo minuto;
7. la storia dei bambini quasi non si vede, lei non ha un carattere e il giocatore non ha uno scopo;
8. il finale non lascia niente;
9. è corto (15 minuti per chi sa le soluzioni) e non c'è motivo di rigiocarlo;
10. finiture per Steam: joypad solo nei menu, scritte e indicatori provvisori, provato solo dall'utente, niente obiettivi, parti fatte con l'IA da dichiarare.

**Risposte dell'utente alle 14 proposte (15 novembre, 10:20-10:24 UTC):**
- **Farlo provare a 3-5 persone nuove: sì.**
- **«L'acqua è sua. Tu hai la pompa»: sì.** Lei passa solo dove c'è acqua, la luce rosa sotto il pelo avvisa, l'asciutto è sicuro, e il giocatore ha l'unico attrezzo che sposta l'acqua. Cambia la scelta del 14 ottobre («Prima dell'inseguimento lei può prenderti solo se te la vai a cercare»): ora può prenderti se resti vicino all'acqua quando arriva.
- **I bambini giocano con te: sì.** Uno aiuta e uno ostacola. Restano i vincoli: sempre vestiti, niente violenza sui bambini.
- **Nel tunnel lo spruzzo serve davvero: A**, solo la carica da respingere e il serbatoio da pochi spruzzi. Non la B (lei che cambia ogni terzo del tunnel). La distanza resta fra 8 e 18 m e l'acqua del canale resta infinita.
- **Lo squalo torna: A**, nel fiume lento. Non nel finale.
- **Il canto si sente già prima del tunnel: sì.**
- **Due enigmi dove la soluzione è l'acqua (livello, peso, spinta): no.** Non riproporli.
- **Aiuto per chi confonde i colori: sì.** Un'opzione spenta all'inizio; i cerchi dei giocattoli tengono i loro colori.
- **Finale: A.** Dall'altra parte del portello i bambini aspettano in silenzio; uno porge un disegno: sei tu. Poi il riepilogo (Polaroid su 16, tempo, morti) e un'immagine sola del capitolo 2; niente crediti.
- **Uno scopo dal primo minuto: sì.** Un disegno dei bambini mostra dove andare; il mistero su chi è il giocatore resta.
- **Un motivo per rigiocarlo: nessuna scelta**, con la nota: «Lo allunghiamo fino alle 2 ore, piano piano, dopo averlo raffinato bene.» Quindi prima si raffina, poi il capitolo si allunga poco per volta fino a circa due ore. Diciassettesima Polaroid e obiettivi di Steam restano non decisi.
- **Joypad in tutto il gioco: sì.** Chiude la domanda rimasta aperta sul joypad nel mondo.
- **Scritte e indicatori definitivi: sì**, con le varianti descritte prima per iscritto.
- **Parti fatte con l'IA: sì.** Si prepara con l'utente il testo da dichiarare a Steam, e la voce dello spot la registra una persona.

**Proposte nel dettaglio, in attesa di risposta** (pagina "Proposte nel dettaglio", https://claude.ai/artifact/DagEbSgymA14naZ3dkfY1a, 20 voci). Sono proposte: niente entra nel gioco finché l'utente non risponde e non scrive «vai», e le squadre restano ferme. In breve:
- **La regola**: lei esce solo da vasche, pozze profonde e canali; vetri e grate la fermano; la luce rosa sotto il pelo e il canto che si avvicina avvisano, e quando il canto si ferma esce (circa 3 s); ci si salva allontanandosi dal bordo o col getto in faccia; se prende, la scena della morte e l'ultimo checkpoint. Vale da quando si riaccendono le pompe: lì la vasca di raccolta si accende di rosa da sotto e si sente il canto per la prima volta, senza che lei esca.
- **Dove**: oblò come oggi; nel fiume lo squalo; infermeria e acquari sicuri; stanza delle pozze (lei nuota sotto il pavimento, escono la mano e i tentacoli dalla pozza piena più vicina; stanza, colori, cartello ed enigma identici); sala al buio (la luce gira nella vasca grande e nelle vasche dei bimbi, poi la fossa come oggi); torre (chi cade in una vasca di raccolta ha circa 5 s per uscire).
- **Canto**: A, prima del tunnel la sigla del parco storpiata e nel tunnel il canto approvato il 25 ottobre; B, la sigla dappertutto.
- **Squalo nel fiume**: pinna e scia dopo il primo bivio, tre o quattro attacchi per giro, un getto sul muso lo ricaccia; se raggiunge la ciambella morde e si riparte dall'imbarco (A) oppure la fa solo girare (B). Tocca la scelta del 18 ottobre («non si cade e non si muore»).
- **Tunnel**: da 18 a 8 m in circa 15 s; a 8 m smette di cantare e scatta dopo 2 s (3 la prima volta) se non è colpita; mai durante i passaggi obbligati; serbatoio da tre spruzzi, ricarica 2 s.
- **Bambini**: aiuta il bambino con la scatola (tracce, disegni firmati, una apparizione nuova agli acquari), ostacola l'agnellino (la grata con la catena, un colore riempito di nuovo nella stanza delle pozze, un fischio che la chiama nella sala al buio), sempre solo sentito.
- **Scopo**: quattro disegni che portano alle scialuppe (A) o alla radio (B).
- **Finale**: i bambini nella camera dopo il portello, il bambino con la scatola porge il disegno; l'ultimo disegno è da scegliere (sulla barca con loro; in mezzo a loro con lei che tiene tutti per mano; il giocatore da bambino).
- **Finiture**: forme sui colori, tasti del joypad, acqua rimasta sulla lancia o in un disegno a pastello, scritte a disegni.
- **Steam e prova**: bozza del testo da dichiarare (con o senza il codice), chi registra la voce dello spot, foglio per la prova con persone nuove.
- **Ordine**: tre build (la regola; la storia; le finiture), poi l'allungamento verso le due ore.

Fatti controllati per le proposte (15 novembre): lei uccide oggi solo alla fossa, nelle condotte e nel tunnel; lo squalo ha un solo movimento, quello del risveglio; i bambini hanno fermo, testa inclinata, cammina, corsa, partenza e girata; il canto si sente solo nel tunnel; la voce dello spot è sintetica (Kokoro, Apache 2.0); suoni e sigla sono sintesi scritta per il gioco più campioni CC0 di Kenney.

**«Vai» dell'utente (15 novembre) e build 0.4.0.** L'utente ha scritto «Vai» senza toccare le 20 voci della pagina delle proposte nel dettaglio (nessuna risposta salvata). Il coordinatore parte con le scelte consigliate della sola prima build, che stanno dentro quello che l'utente aveva già approvato sulla prima pagina («L'acqua è sua», lo spruzzo nel tunnel A, il canto prima del tunnel):
- la regola come proposta, da quando si riaccendono le pompe, con la lezione nella sala pompe;
- dove può prendere: stanza delle pozze, sala al buio, vasche di raccolta della torre; oblò, infermeria e acquari come oggi;
- ogni zona ha un interruttore `letale`, acceso: se l'utente preferisce «solo paura» si spegne senza rifare niente;
- il canto A: prima del tunnel la sigla del parco lenta e storpiata, nel tunnel resta il canto del 25 ottobre. È un suono nuovo: l'utente lo sente prima che entri nel gioco;
- il tunnel coi numeri proposti, tutti esportati, da ritoccare dopo che l'ha giocato.
Squadre ripartite il 15 novembre: mascotte (motore della regola, movimenti nuovi, sala al buio), enigmi (stanza delle pozze), ambienti-2 (tunnel e torre), ambienti-1 (canto e sala pompe); il collaudo riparte sulla candidata. Un solo giro di prove: se si allunga oltre un giorno decide l'utente.
Le build dopo non si cominciano senza le sue risposte: la storia (squalo nel fiume, chi aiuta e chi ostacola, scopo, finale, ultimo disegno) e le finiture (indicatore dell'acqua, forme, joypad), più il testo per Steam e la voce dello spot.

**Il canto prima del tunnel, risposte dell'utente (15 novembre, pagina «Il canto di Jilly», https://claude.ai/artifact/D6HESAyRoTw1ZSshk4UpEh, tre esempi di ambienti-1 su lavoro/canto-prima 14e7c2be):**
- **Lontano nei tubi: va bene. Vicino: va bene.** È la sigla del parco lenta e storpiata, con la stessa gola sintetica del canto del tunnel, senza niente sotto (né fiato, né versi, né bollicine).
- **Avvicinamento: da cambiare**, con la nota «Si ferma di colpo». Il canto non si tronca mai di netto: quando lei sta per uscire si spegne da solo in circa un secondo (l'ultima nota cala e muore), poi c'è il silenzio. Vale in tutte le zone e per la carica nel tunnel. L'esempio rifatto va fatto sentire all'utente.
- **Nel tunnel: B.** Anche nel tunnel lei canta la sigla storpiata, al posto del canto approvato il 25 ottobre, che va negli scartati senza essere cancellato. La versione da tunnel tiene i livelli e le correzioni di allora (poco fiato, melodia in evidenza, nessun grattamento ritmico, frasi sempre diverse). È un suono nuovo: l'utente la sente prima che entri nel gioco.
- **Come lei esce dalle pozze larghe 1 m** (domanda di mascotte, aggiunta alla stessa pagina dopo le risposte): A, a testa in giù, escono la campana e i tentacoli; B, dritta, esce solo il braccio; C, di fianco, prima il braccio e poi tre o quattro tentacoli, con la presa della mano alla caviglia (consigliata, è quella descritta nella proposta). In attesa di risposta: se l'utente non dice niente entro le 7 UTC del 16 novembre si fa la C.

**Come lei esce dalle pozze: C** (risposta dell'utente, 15 novembre, 11:28 UTC; vederla prima: no). Di fianco: esce prima il braccio e la mano sbatte sul grigliato; poi dal bordo salgono tre o quattro tentacoli che strisciano lungo la passerella fino a circa 2 m; la presa la fa la mano, alla caviglia. La anima mascotte.

**«Procedi senza chiedermi per le prossime cose»** (parole dell'utente, 15 novembre). Come lo intende il coordinatore: per le tre build del piano del 15 novembre le scelte le fa lui con le opzioni consigliate della pagina «Proposte nel dettaglio», le scrive qui e le dice all'utente a cose fatte. Restano facili da cambiare: l'utente giudica nella build e può cambiare ogni scelta. Le regole di `CLAUDE.md` non cambiano: per tutto il resto le scelte di stile, trama e design restano dell'utente. Scelte prese così:
- **Canto**: l'avvicinamento rifatto (il canto si spegne in circa un secondo, senza taglio) e la versione da tunnel della sigla entrano nel gioco senza un altro ascolto; il coordinatore ne controlla durate, livelli e bande.
- **Build 1, «L'acqua è sua»** (scelte piccole prese mentre le squadre costruivano, ognuna con un parametro o un interruttore):
  - **avviso** di 3,5 s prima che esca: 2 s di luce rosa che arriva, 1 s di canto che si spegne, mezzo secondo di silenzio vero;
  - **nel tunnel lo zaino resta quello di sempre** (20 litri, ricarica a 10 litri al secondo): la proposta di un serbatoio da 6 litri solo lì è scartata, perché cambiava lo zaino di nascosto. Mezzo secondo di getto in faccia la respinge (il numero approvato il 24 ottobre), circa quattro respinte per serbatoio. La finestra per colpirla è di 2,5 s; è di 4 s finché il giocatore non l'ha respinta una prima volta in quella partita, così chi muore alla prima carica ritrova la finestra lunga;
  - **nella stanza delle pozze non si aggiunge niente**: nessuno scarico sul fondo. Era stato deciso uno scarico tondo da cui far passare braccio e tentacoli, ma dalle misure di mascotte il corpo attraversa il fondo su quasi tutta la larghezza: sarebbe servito un buco da 60 cm, che non può essere una griglia (le grate la fermano) e su cui il giocatore, sceso in una pozza vuota, resterebbe in piedi nel vuoto. In più all'utente è stato scritto che della stanza «non cambia niente di quello che vedi». Lei passa dal fondo sotto l'acqua pastello poco trasparente, con la pozza accesa di rosa da sotto: la condizione è che non si veda, e si controlla dagli occhi del giocatore nella scena di morte, dalla passerella guardando in giù e nell'uscita da lontano, per ogni colore. Gli scarichi già fatti da enigmi restano nel codice, spenti;
  - **mano e tentacoli** (modo MANO, scelta C dell'utente): la luce rosa resta nell'acqua e la pozza si accende da sotto; nella scena di morte la mano ti tira verso la pozza: la camera cade, viene trascinata al bordo e si ferma 15 cm sopra il pelo, guardando dove il braccio rientra nel liquido, poi il glitch e il nero; il viso lì non si vede mai. Era stata decisa la camera che scende al pelo e guarda il suo viso sott'acqua, ma con la testa sempre sotto il pelo la camera finiva dentro la pozza sopra la sua testa e il viso non si riconosceva (misura di enigmi); per farlo bene serve una posa nuova della presa, circa 3 ore di mascotte: rimandato, da proporre all'utente; dei tentacoli è allungato solo il primo osso, nascosto sotto il fondo, e il pezzo che si vede ha la lunghezza vera; strisciano sulla passerella fino a circa 1,9 e 1,5 m;
  - **la torre resta fuori dalla 0.4.0** (era nel piano: caduti in una vasca di raccolta, 5 secondi per risalire la scaletta). Le vasche di raccolta sono sospese, senza scarico né impianto, con 68 cm d'acqua: lei intera non ci sta, mano e tentacoli avrebbero bisogno di uno scarico, e lo scarico di un tubo che arrivi da qualche parte. La sonda di ambienti-2 ha trovato che lungo i tralicci il tubo non passa (piattaforme e scivoli): resterebbe una colonna libera di 4-16 m tenuta solo ai due capi, nel vuoto dove si cade. Non si mette una toppa: la torre resta quella collaudata della 0.3.25, e le vasche sospese e non collegate sono acqua dove lei non arriva. Per portarci la regola serve rigenerare la torre con gli scarichi lungo i tralicci (7-10 ore più i collaudi della torre): è un pezzo a sé, da proporre all'utente. Il lavoro già fatto resta sul branch `lavoro/torre-vasche-lei`, non unito;
  - **nella stanza delle pozze** svuotare il colore della pozza da dove sta arrivando la manda via, da quando il gorgo comincia; risolto l'enigma, lei se ne va;
  - nella **vasca d'arrivo della sala** (profonda 88 cm) lei sale da sotto il fondo: l'acqua è torbida e non si vede.
  - **quando lei c'è, il liquido della sua pozza è opaco** (decisione del 15 novembre, dopo gli scatti di enigmi dagli occhi del giocatore). Il corpo che attraversa le piastrelle non si vede, ma la testa sì: con la luce rosa nella pozza il liquido pastello lascia passare le pareti piastrellate e i capelli, nitidi, e la pozza sembra vuota. Così si perde l'idea che lei viene da sotto e il colore della pozza, che il giocatore deve riconoscere per svuotarlo, si legge peggio. Quindi: la pozza che si accende da sotto resta l'avviso finché c'è solo la luce; nel mezzo secondo di silenzio il liquido si fa opaco, prima che lei compaia; fuori si vedono solo braccio, mano e tentacoli, con la luce rosa su quello che sta sopra il pelo; al ritorno prima si nasconde lei e poi il liquido si schiarisce; resta opaco anche nella scena di morte (c'è un interruttore, spento, per farlo tornare trasparente dalla presa: servirà se si farà la morte col viso sott'acqua). Nel modo MANO la testa non esce mai dal pelo, nemmeno nell'uscita dimostrativa;
  - **uscita intera** (sala al buio): dalla posa «su» alla presa passano 1,6 s (`tempo_presa`), cioè 3,2 s da quando l'acqua si apre. Erano 0,8 s, ma il collaudo ha misurato che col giocatore vero per respingerla servono 0,9 s dall'inizio del getto (la carica, il volo dell'acqua e mezzo secondo in faccia): chi la vedeva tutta fuori non ce la faceva mai. Con 1,6 s chi reagisce entro mezzo secondo la respinge ancora. Per la mano nelle pozze restano 0,35 s (`tempo_presa_mano`). Dopo una presa nella sala al buio si riparte dalla serranda, a 12 m dal bordo della vasca;
  - **la fossa della sala al buio non sorprende mai** (il collaudo aveva trovato che lei sbucava col giocatore a 4,6 m e lo prendeva subito). La vasca grande sta fra la serranda e la fossa, coi punti d'uscita a 7-12 m dalla fossa, quindi il giro resta e le regole sono queste: il passaggio dal giro alla fossa parte quando il giocatore arriva a 13 m dalla fossa, oppure già a 21 m se è fuori dalla fascia della vasca grande (larga quanto la vasca più 5 m per parte: chi arriva dalla spiaggia, dalla statua o dalla torre; chi arriva dalla serranda resta nel giro, con le uscite dal bordo); la luce va alla fossa e fa lì l'avviso intero; finito l'avviso lei sbuca in vista se il giocatore è a più di 3,4 m da dove sarà il suo occhio (la presa, 2,4 m, più un metro: circa 5 m dal bordo); se è più vicino aspetta sotto, con la luce rosa che pulsa in silenzio, e sbuca appena lui si allontana oltre la soglia; compare già affacciata solo fuori vista o a schermo nero, col giocatore oltre gli 8 m (anche ripartendo vicino alla fossa dopo una presa, da F9 o con Continua); quando sbuca l'acqua della fossa sale subito alla quota che le copre il seno, come quando è affacciata; mentre sale non prende, e prende solo dopo essere rimasta ferma in vista 1,6 s se è sbucata, 3 s se è comparsa già affacciata. Il passaggio a 16 m è stato provato e scartato: chi cammina sul bordo sud perdeva l'uscita dalla vasca. Chi cammina dritto verso la fossa senza fermarsi a fine avviso è a 1-2 m dal bordo: trova la luce che pulsa, e lei sbuca appena lui torna oltre la soglia;
  - **canto nella sala pompe**: arriva insieme alla luce rosa della lezione e si spegne con lei in un secondo; prima e dopo la sala pompe tace. La luce della lezione è accesa solo dentro la vasca;
  - **la luce rosa è accesa solo dentro l'acqua**: nella sala al buio, passando da una vasca all'altra, si spegne al bordo e si riaccende nella vasca dopo;
  - **un bambino o un'altra lei tengono ferma la regola solo se si vedono davvero**: nell'inquadratura, entro 40 m e senza muri in mezzo;
  - **Continua** ricomincia la partita dall'ultimo checkpoint con gli stati della regola azzerati: tornano la finestra di 4 s del tunnel e la prima uscita dimostrativa. Va bene così;
  - **nel tunnel** uno scatto partito sulla banchina prende anche se il giocatore è già salito sui gommoni: sui gommoni lei non comincia una carica, ma quella cominciata finisce;
  - **menu di prova F9**: tre partenze nuove per i momenti di questa build, «Sala pompe», «Stanza delle pozze» e «Sala al buio».
- **Build 2, la storia**: lo squalo nel fiume lento morde e si riparte dall'imbarco con le paratie come le si era lasciate (A; cambia la scelta del 18 ottobre «non si cade e non si muore», con un interruttore); aiuta il bambino con la scatola e ostacola l'agnellino; l'aiuto è fatto di tracce, disegni firmati e una sola apparizione nuova agli acquari; gli ostacoli sono tre e si sentono soltanto (la grata con la catena, un colore riempito di nuovo nella stanza delle pozze, il fischio nella sala al buio); i quattro disegni portano alle scialuppe; il finale è quello descritto, e nell'ultimo disegno il giocatore è in mezzo ai bambini, con lei sopra che tiene tutti per mano.
  Scelte piccole prese alla partenza dei lavori (15 novembre), ognuna facile da cambiare:
  - **i disegni sono del bambino col cubo**, con la stessa mano dei due che ci sono già (piscina e acquari), e tutti firmati con un quadratino turchese col sorriso, anche i due esistenti. In ogni foglio le figure sono sempre le stesse: tu sei un omino arancione, lei è la medusa rosa che sorride del disegno degli acquari, lo squalo è grigio coi denti, la scialuppa è una barchetta arancione;
  - **i quattro disegni della strada**: nel corridoio del risveglio l'omino, una freccia e la scialuppa; dopo la sala pompe l'omino che gira lontano da una vasca con dentro la medusa, poi una scala e la scialuppa; prima della torre la torre con l'omino che sale; all'inizio del tunnel l'omino che corre e spruzza all'indietro con la medusa dietro, e in fondo una porta tonda e la scialuppa. Un quinto foglio resta nel corridoio del fiume dove stava lui: l'omino sulla ciambella che spruzza lo squalo;
  - **tracce**: sotto i fogli nuovi un pastello per terra e impronte bagnate piccole che arrivano al foglio. Al primo foglio, nel corridoio del risveglio, bastano le impronte: è attaccato basso, ad altezza di bambino, accanto alla porta degli spogliatoi;
  - **l'apparizione agli acquari**: il disegno dei colori resta dov'è, sul vetro del cilindro giallo fra 2,45 e 3,35 m da terra. Il bambino col cubo è in piedi lì davanti e lo guarda in su, col pastello a cera in mano; quando lo vedi da lontano o arrivi a 6 m gira la testa verso di te, resta un secondo e scappa, lasciando cadere il pastello, che resta per terra. Niente secondo foglio e niente appoggi nuovi;
  - **lo squalo** si vede solo come pinna e scia, e la testa quando attacca; il primo tratto del fiume resta calmo; il morso non ricarica la zona: nero, e ti ritrovi sulla ciambella all'imbarco con le paratie come le avevi lasciate. Conta come una morte. Dopo 2 morsi nello stesso giro lo squalo smette di mordere e urta soltanto (la ciambella gira 3 secondi) fino all'approdo, così chi non lo respinge mai finisce comunque il giro al terzo tentativo; il conto si azzera all'approdo e con la partita nuova, e gli urti non contano come morti;
  - **l'agnellino** non si vede mai mentre ostacola: catena e lucchetto dalla grata dopo il tuffo nel buco; nelle pozze, una volta sola, dopo il secondo colore tolto si riempie di nuovo il primo; nella sala al buio un fischio corto e la luce rosa viene verso di te, con l'avviso di sempre;
  - **il finale**: i bambini sono sei, il bambino col cubo e l'agnellino davanti e quattro sagome dietro fatte coi due modelli che ci sono (nessun personaggio nuovo); la camera oltre il portello si allarga dietro al giocatore, senza arredi; quando ti giri lei se n'è già andata e il canto è spento; il foglio che ti porge è il disegno B;
  - **il riepilogo** conta le Polaroid su 16, il tempo di gioco e le morti di tutta la partita; l'immagine del capitolo 2 non si fa ora, perché il capitolo 2 non è deciso.
  Scelte prese durante i lavori (15-16 novembre, col via libera «procedi senza chiedermi»), ognuna facile da cambiare:
  - **lo squalo e il fondo del fiume**: il fiume ha 0,68 m d'acqua e lo squalo sdraiato è alto 1,65 m. Resta com'è: il corpo passa il fondo, sotto un'acqua che non lascia vedere né il fondo né il corpo (scatti dalla ciambella con lo squalo a 3 e 6 m, al chiaro e al buio). Scartati lo squalo a metà scala, perché cambiava la creatura, e il fondo abbassato, perché non serve;
  - **lo squalo mentre ti segue si deve riconoscere**: dalla ciambella, con lo squalo a 6 e a 10 m, nel tratto illuminato e in quello buio, pinna e scia si vedono a colpo d'occhio. La pinna esce di 26 cm, la scia è schiuma continua larga 40 cm che parte dalla pinna, con un filo di luce propria come i disegni, e c'è un collare di schiuma dove la pinna taglia l'acqua. Le luci della zona non si toccano, la pinna non brilla, quando attacca resta com'era;
  - **dove stanno i disegni nuovi**: il primo basso, con le sole impronte; il terzo sul muro est della sala fra due oblò, 2,5 m a destra della porta della torre, col centro a 1,23 m e il pastello, senza impronte; il quarto dal lato delle condotte, sul muro verde a sinistra della porta di servizio in cima alla scaletta del bacino, in orizzontale, col pastello e senza impronte perché sotto c'è il grigliato; il quinto nel corridoio del fiume a 1,10 m, coi nastri ai quattro angoli, il pastello e le impronte dalla porta del capannone;
  - **il finale senza passi**: quando ti giri, il bambino col cubo ha già il foglio in mano, basso, a due mani, e lo guarda; poi lo alza, te lo porge e alza la testa verso di te. Non fa i due passi che erano previsti: con un foglio in una mano lungo il fianco, il foglio entrava nella gamba. Il foglio in mano è senza nastri; il bambino col cubo è il più leggibile dei sei, nessun rosa sui bambini, luce a cono. Durante il finale il giocatore è fermo a 2,34 m, di fronte;
  - **il fischio nella sala al buio**: una volta per attraversamento, un secondo e mezzo dopo l'inizio del giro, col giocatore fra 3 e 14 m dal punto d'uscita più vicino; viene dal buio, e dopo 0,7 s la luce va a quel punto con l'avviso intero. Mai durante un'uscita né dopo la fossa.
  Scelte prese alla chiusura della build 2 (17-18 dicembre), ognuna facile da cambiare:
  - **la luce di lei nella stanza delle pozze**: quando cominci a svuotare il colore dove sta lei, la luce rosa cala subito e si spegne entro un secondo; non si riaccende sotto un'altra pozza che si svuota, e il tratto nuovo riparte da una pozza piena;
  - **le due grate con catena e lucchetto** (quella che l'agnellino chiude e quella degli interni): la catena gira chiusa attorno a due sbarre sopra il traverso e il lucchetto ha l'arco che passa nei due capi; il suono del lucchetto parte dal lucchetto;
  - **un fondo nero nel vano della porta del capannone**, nel corridoio del fiume, finché la stanza dietro non è caricata.
- **Build 3, le finiture**: forme sui colori come opzione spenta all'inizio; i tasti del joypad proposti; l'acqua rimasta si legge sulla lancia, e scritte, mirino e aiuti diventano disegni.
  Scelte prese durante i lavori (17-18 dicembre, col via libera «procedi senza chiedermi»), ognuna facile da cambiare:
  - **forme sui colori**: opzione «Forme sui colori» nella scheda «Immagine», spenta all'inizio, si può accendere a partita in corso. Dieci forme a pastello dalla mano del bambino col cubo, col bordo bianco crema e un filo di luce propria: giallo sole, blu goccia, rosso cuore, verde foglia, arancione stella, rosa fiore, viola luna, turchese pesce, bianco latte nuvola, acqua torbida triangolo. Compaiono alla stanza delle pozze (passerella e cartello), agli acquari (basi, foglio dei bambini, miscuglio), sui cerchi dei giocattoli (i cerchi tengono i loro colori), alla sala pompe e alla spia della piscina. Senza forme, come approvato: paratie e dischi del fiume, cancelli dell'inseguimento, lettore della tessera, porta stagna, luce rosa di lei;
  - **mirino e inviti**: il mirino è un puntino bianco che diventa un anello a pastello sopra una cosa che si può usare; sotto compare un disegnino dell'azione col tasto accanto (prendere, aprire, chiudere, salire, girare la rotella, tessera, tessera che manca senza tasto, appoggiare la lastra). I messaggi brevi («Raccolto», «Polaroid N su 16», «Serbatoio vuoto») restano a parole;
  - **cartelli degli aiuti** in stile cartelli del parco, in basso a sinistra: i comandi all'inizio (12 s) e lo zaino quando lo prendi (10 s), coi tasti del dispositivo in uso. Nessuna opzione per spegnerli: è una possibile aggiunta che decide l'utente;
  - **joypad**: levetta sinistra per muoversi e destra per guardare; L3 fa correre finché la levetta non torna al centro; B si abbassa; A salta; X usa; RT spruzza; LT aspira; Start è la pausa e vale sempre come Esc (chiude anche la foto dell'album); B torna indietro nei menu; la scena di morte si salta tenendo A. Opzioni nuove: «Sensibilità della levetta» e «Vibrazione», accesa all'inizio; vibra anche quando lei esce dall'acqua, non per quella dietro gli oblò;
  - **acqua rimasta sulla lancia**: un tubicino verticale sul fianco sinistro della lancia, alto 18 cm, col liquido del colore del serbatoio. Una fascia chiara ad anello segna il quarto; sotto il quarto il liquido pulsa piano, a serbatoio vuoto l'anello lampeggia lento. Una staffa arancione lo tiene alla lancia; il riflesso della fascia sulla parte lucida della lancia resta.
- **Revisione dei difetti, build 0.6.1** (richiesta dell'utente del 17 dicembre: «voglio che tu riguardi il gioco alla ricerca di difetti e li risolva autonomamente»): dopo le tre build si riguarda tutto il capitolo e si correggono senza chiedere i difetti, cioè le cose sbagliate rispetto al GDD, alle scelte approvate e alle regole (posizionamento, luci, scritte a disegni). Non sono difetti, e restano dell'utente, le cose nuove, i cambi di scelte approvate, la torre con gli scarichi e la morte nelle pozze col suo viso. Il giro del capitolo si fa una volta sola, al massimo sei ore. Esce prima dell'allungamento.
  Scelte prese durante la revisione (dicembre), ognuna facile da cambiare:
  - **pezzi staccati dentro i modelli**: ogni pezzo deve toccare quello che lo regge, e un controllo nella CI ferma la build se ne compare uno nuovo. Restano staccati di proposito, col motivo scritto nel controllo: pozzanghere e colature (pochi millimetri sopra il pavimento, perché non sfarfallino), piastrelle mancanti e disegni a terra, l'anta della porta dello stanzino (si apre), i sostegni della torre a 3-4 mm dagli scivoli (il gioco dell'incastro). L'acqua regge solo quello che galleggia;
  - **il monumento** con fari e offerte non si corregge: si vede solo nel video già registrato dello spot. Si corregge se torna nel gioco;
  - **la lampada dei tornelli** resta «a soffitto» come deciso il 18 ottobre, ma appesa sotto l'ordinata a 2,54 m invece che dentro il tubo delle docce; la sua luce resta dov'era, così la vasca lava-piedi è illuminata come prima.
  - **la vasca dietro ogni oblò** resta 2 cm dietro il muro, coperta dalla piastra, perché le due facce non sfarfallino; dalla fessura non passa luce (controllato dal collaudo nel giro del capitolo).
  - **la rastrelliera dello stanzino**: i due salvagenti sono legati al gancio vicino con un cordino nero che passa nel buco (i ganci sono troppo stretti per infilarli), 15 cm più in basso di prima e appoggiati ai montanti; lo zaino-pompa è appeso per il manico al gancio accanto al montante centrale, col corpo fra il telaio e il muro.
- **Ordine**: le tre build una dopo l'altra, poi l'allungamento verso le due ore.
- **Restano dell'utente**, perché escono dal gioco: la prova con persone nuove, il testo da dichiarare a Steam (c'è la bozza) e chi registra la voce dello spot, che per ora resta sintetica.

## Il mandato del 24 dicembre: la build di stupore

Parole dell'utente (24 dicembre, 19:26 UTC): «Ti ho risposto nel tuo questionario, ma in più mi sento di dirti un'altra cosa. […] Voglio che tu parti a pieno regime, voglio che crei agenti, voglio che diventi un visionario, devi impazzire, vai a pieno regime e questo gioco me lo devi potenziare visivamente, graficamente, dammi più ambientazione, più grafica, più shader, ragiona tu col tuo cervello, deve essere un'esperienza horror, meravigliosa, dove il ritmo manca, spazia, libera la tua immaginazione, deve essere horror, deve fare paura, dobbiamo competere con Resident Evil Requiem. L'ultimo Resident Evil deve essere strapauroso, devi potenziare i personaggi, devi renderli più inquietanti, devi potenziare le meccaniche, raffinarle, pulirle, lucidarle alla perfezione. Deve stupire di più dal menu fino in poi. Il menu inventa, crea, spazia, devi renderlo unico, memorabile. Ogni parte del gioco, specialmente l'inizio, deve essere speciale e spettacolare. Devi andare, crea 25 agenti per volta, vai, spazia, fai del tuo meglio, impazzisci. Devi fare di tutto e di più, stupiscimi, io devo rimanere a bocca aperta, devi allucinare. E questo gioco deve venire meraviglioso e stupendo. È super horror.»

**Come lo intende il coordinatore.** Delega creativa piena su grafica, atmosfera, personaggi, meccaniche, ritmo, menu e inizio: per questo lavoro le scelte le fa lui, le scrive e le dice all'utente a cose fatte. Restano com'erano: niente si cancella (quello che esce va in `scartati/`, o resta dietro un interruttore), repository pubblico senza segreti, all'utente solo immagini vere del gioco, posizionamento e collaudo prima di ogni build, scritte nel mondo solo a disegni, nessuna violenza sui bambini, niente torcia. Resident Evil è il metro della qualità, non un modello da copiare.

**Risposte alla pagina «Allungare il capitolo 1»** (https://claude.ai/artifact/T2ncfRU1FxmscFtQovLviq, 24 dicembre, 19:23-19:24 UTC), tutte senza note:

| Voce | Risposta |
|---|---|
| Le rapide | A, dopo la sala pompe |
| L'agnellino si vede | sì |
| Lo show, prima e seconda parte | tutte e due insieme |
| I disegni falsi | sì |
| La tessera e il deposito | sì |
| La stazione prima del portello | sì |
| La torre con gli scarichi | sì |
| La morte col suo viso | sì |
| In che ordine | tutto insieme |

**Due build, da un canone solo.** La **0.7.0** rende perfetti i primi ventun minuti (menu, spot, risveglio, interni, sala, piscina, sala pompe) e ripara quello che vale per tutto il gioco (luce, neri, silenzi, getto, morti, viso di lei, peso in memoria). La **0.8.0** porta il capitolo verso le due ore con le sette zone nuove tutte insieme, come ha risposto lui.

**Dove sono le decisioni.** Il canone (frase del gioco, tema, atti, motivi, limiti, regole tecniche) è in `docs/visione/DECISIONI.md`; il progetto di ogni reparto in `docs/visione/reparti/`; quello che ogni squadra ha fatto davvero, con le scelte approvate che cambia e come si torna indietro, in `docs/visione/consegne/`. La tabella qui sotto si completa a ogni build.

| Scelta di prima | Cosa cambia | Come si torna indietro |
|---|---|---|
| Qualità scelta da sola al primo avvio (4 novembre, A) | (progetto, non ancora fatto: nella 0.7.0 resta com'era) si misura su tre punti pesanti del gioco e può scendere di un gradino anche dopo, quando non si nota | `Termostato.attivo = false`, e una voce nelle opzioni |
| Ordini dei checkpoint 1, 2, 3… | diventano 10, 20, 30… per far posto alle zone nuove; i salvataggi vecchi si convertono da soli | `SAVE_VERSION` 1 si legge ancora |
| Calibrazione della luminosità tolta dal primo avvio (7 novembre) | resta tolta; il «rito» del menu nuovo si trova solo nelle Opzioni | niente da rimettere |
| Niente torcia (23 ottobre) | la tanica viva: l'acqua di lei fa luce, senza fascio, non è gratis e ti tradisce; F / LB la copre | `LanternaViva.acqua_viva = false` |
| Carica di 0,35 s prima del getto (16 e 18 ottobre) | la pressione si accumula a riposo, l'acqua esce subito | `WaterPack.carica_vecchia = true` |
| Mezzo secondo di getto la respinge; a portata ti prende (15 novembre) | contano i litri, che acqua è, e se ti sente o ti vede | `AcquaDiLei.senso_acceso = false` |
| «Serbatoio vuoto / pieno» a parole (17 dicembre) | la lancia tossisce, l'ago fa tic | `Hud.messaggi_zaino = true` |
| Oblò del corridoio del personale: lei sbircia | in più si può appoggiare il palmo al vetro; «lei ti rifà» è pronta ma spenta fino alla 0.8.0 | `PalmoOblo.attivo = false`; `LeiTiRifa.acceso` è già falso (si accende con `LeiTiRifa.acceso = true`) |
| Luce della 0.6.1 in tutto il gioco | un banco solo, `RegiaLuce`, scrive esposizione, contrasto, luce ambiente, nebbia volumetrica e fuoco | `RegiaLuce.attiva = false` |
| Tubi al neon e lampade rosse della sala di ottobre: 29 e 20 accesi | vivono 4 tubi su 29 e, dopo il blackout, 5 rosse su 20, sulle uscite; gli altri restano appesi e spenti (deciso dal coordinatore) | `LuciSalaRegia.NEON_VIVI`, `ROSSE_VIVE` |
| Luce di lei sott'acqua (15 novembre): 2,6, portata 4,5, senza ombre | 5, portata 7, con le ombre: le sbarre dei grigliati girano intorno al giocatore; non ancora guardata in scena | `AcquaDiLei.GABBIA`, `LUCE_SOTTO`, `LUCE_SOTTO_PORTATA` |
| Lampo del risveglio al 40% | pieno: torna la corrente e ogni lampada è accesa del tutto | `VarianteLuci._fattore_di` |
| Nessun lumino da notte | pronti, spenti nella 0.7.0 | già così: `LuminoNotte.attivi = false` |
| Neon degli spogliatoi, acceso e tremolante (interni di ottobre) | morente: spento quasi sempre, ogni tanto ci prova (deciso dal coordinatore il 25 dicembre, guardando gli scatti del collaudo: la stanza era troppo chiara per fare paura) | in `interni.gd`, `modalita` 1 anche per i neon `neon_spogliatoi` |
| Lampada dei tornelli | c'è ancora, energia da 6 a 1,6: prima lavava il lava-piedi di bianco | `LookInterni`, `energia_neon_per_nome` |
| Esposizione degli interni 1,12 | 0,9 | `scripts/luce/schede/interni_viva.tres` |
| Muffa sulla carta da parati a griglia ripetuta | la stessa muffa, mescolata a zone: non si vede più il disegno che si ripete | nessun interruttore: è una correzione |
| Oblò in fondo alla stanza del finale | 9 cm più in basso: la cornice entrava nel soffitto | nessun interruttore: è una correzione |
| «Notte fredda» (15 ottobre) e colore viola sullo schermo (29 ottobre) | un grado di colore per zona; il viola è un peso della LUT | Opzioni, «Color grading», voce «Notte fredda» |
| Sfocatura lontana sempre (15 ottobre) | solo nelle scene | Opzioni, «Profondità di campo», voce «Sempre» |
| Risveglio a 25 cm e 25° | 6 cm e 78°, con l'acqua; lampi, annusata, goccia e niente tremore uguali | `RipresaRisveglio.accesa = false` |
| Glitch forte, dieci raffiche e tremito (17 ottobre) | tre raffiche nel morso, colpi con un verso; urlo e fauce uguali | `DeathSequence.presa_061 = true` |
| Invito a saltare sempre in vista nella morte | compare se si preme | `DeathSequence.presa_061 = true` |
| Prima presa di 5 s, caduta di 2,6 s, lucina rossa con «Caricamento…» | 2,7 s e 1,7 s, nessuna parola; il livello si ricarica a occhi chiusi, mentre lei canta, poi ci si risveglia da terra | `GameState.morte_varia = false`; per l'aspetto `Palpebre.shader_del_regista` |
| Piscina: «resta torbida com'è» | ancora torbida (il fondo non si vede oltre la riva), ma verde e senza le chiazze di sporco grigie | `godot/proposte/acqua/stile_2_torbida_prima.tres` |
| Verdi delle vasche della sala | più chiari, verde trasparente, anche in sala pompe | `godot/proposte/acqua/stile_3_scura_prima.tres` |
| Vetri neri degli oblò della sala | trentaquattro oblò sul mare, sette ciechi verso la torre | si toglie l'override del materiale |
| Acqua ferma | il pelo resta orizzontale mentre la nave pende; livelli di gioco, guado e nuoto uguali | `bordo_libero = 0` |
| Cielo della sala sotto l'orizzonte: una tenda di strisce | ora è il mare | la consegna dell'atmosfera non indica un interruttore |
| Superfici di interni e sala | muri, mattonelle e vasche con la biblioteca di superfici nuova | `Superfici.NUOVE = false`, più `import_script/path` com'era nei `.import` (vuoto per i tre glTF degli interni, `ambiente_post_import.gd` per i GLB della sala) e si reimporta |
| Suoni abbassati di 20 dB (18 ottobre) | diventano missaggio: volume generale di serie al 70% (−9 dB, deciso dal coordinatore), fondo molto più basso, colpi più alti; i volumi salvati prima ripartono da qui | `--audio-vecchio` |
| Sigla del titolo | non arriva più all'ultimo do | `SETTIMA = True` in `genera_musica.py`; il file è in `assets_src/audio/scartati/settima/` |
| Canto del 15 novembre | resta quando lei è lontana; quando arriva c'è la firma | `Audio.acqua.firma = false` |
| Tamburo del tunnel (28 ottobre) | sono le sue mani sulle pareti | `Audio.Statua.ritmo_mani = false` |
| Ninna nanna del fiume, stonata di un quarto di tono | stonata di mezzo tono pieno | la consegna dell'audio non indica un interruttore |
| Morso dello squalo nel fiume: si riparte dall'imbarco, con le paratie com'erano (15 novembre) | si riparte dall'ultima scena passata (Colazione, Bagnetto, Festa), e ogni giro è peggiore | `SCENE = false` |
| Squalo del fiume: pinna e scia, la testa quando attacca (15 novembre) | arriva in quattro modi; la chiusa può calare in faccia | `FiumeArrivi.attivi = false`, `artigli_prima_del_morso = 0` |
| Posto della Polaroid 16 | mezzo metro più in là, accanto alla porta del personale | la consegna del fiume non indica un interruttore |
| Scivolata fisica nelle condotte (22 ottobre) | si corre su un binario: 841 m di tubi in 84 s | `SalaInseguimento.serpentone` falso |
| «Lei nei tubi non entra» (19 ottobre) | nel tubo c'è anche lei | `Serpentone.lei_nei_tubi` falso |
| Salita di lei nella vasca 3 (6 novembre) | scende dall'alto, con la campana aperta, dopo la caduta | `SalaInseguimento.serpentone` falso |
| Tre colpi alla grata (22 ottobre) | nella 0.7.0 restano; il saluto alla grata è pronto ma spento fino alla 0.8.0 | `SalaInseguimento.finale_abbraccio` falso (già così con `Serpentone.OTTO` falso) |
| Soffitto chiuso della torre (7 novembre) e le sue luci (18 ottobre) | nella 0.7.0 restano; la lanterna di vetro e la conta sono pronte ma spente fino alla 0.8.0 | `SalaTorre.lanterna`, `SalaTorre.conta` falsi (già così con `Serpentone.OTTO` falso) |
| Titolo della 0.6.1 | il menu «Il vetro», e il vetro che si rompe prima dello spot | `messa_in_scena = false` e `passaggio = false` in `scenes/ui/menu_principale.tscn` |
| Caricamento con Jilly anche per «Continua» | «Continua» sviluppa la foto del luogo dove si era smesso; la partita nuova resta con Jilly | `Caricamento.schermata_061 = true` |
| Menu delle opzioni della 0.6.1 | cinque schede (Immagine, Controlli, Comodità, Gioco, Audio), quelle tecniche dentro «Avanzate» | `addons/grafica/scartati/menu_opzioni_061.gd` |
| Riepilogo del capitolo e visore delle Polaroid | rifatti, col retro delle Polaroid | `scripts/ui/scartati/` |
| Finale del 15 novembre | nuovo dal portello in poi | `SalaSottomarino.finale_050 = true` e `finale_culla = false`, tutti e due |
| Camera del foglio a 55° nel finale del 15 novembre | 34°, e ci si inginocchia; nella 0.7.0 non si vede, perché il finale è quello nuovo | `RipreseFinale.accese = false` |

Le righe qui sopra vengono dalle note di consegna in `docs/visione/consegne/`, raccolte il 24 dicembre per la 0.7.0. Le voci segnate come spente si accendono con la 0.8.0, dopo una prova dal vivo.

**Contatti segnati come voluti.** Il controllo di posizionamento della 0.7.0 non ha casi aperti; 142 contatti (collari sui tubi, anelli delle tende, legature e simili) sono in `godot/tests/posizionamento_eccezioni.json` come voluti. Li ha approvati il coordinatore per delega del 24 dicembre, col perché di ognuno nel file; la squadra di collaudo ha riletto i 78 aggiunti per questa build e non ne ha contestato nessuno.


## La 0.8.0: le scelte prese nella notte del 25 dicembre

Le ha prese il coordinatore, per la delega del 24 dicembre, mentre le squadre costruivano. L'ordine e i minuti di tutto il capitolo sono in `docs/visione/scaletta_080.md`, che è il documento che comanda sul ritmo. Nessuna di queste scelte è stata ancora vista dall'autore.

| Voce | Scelta | Come si torna indietro |
|---|---|---|
| Quanto si vede lei nello show | al massimo 100 secondi col corpo vero in vista; la sua ombra sul telo non conta, perché l'ombra è la regola: se c'è, sei al sicuro | i tempi sono in `ReteShow` |
| Fra lo show e la tessera | 4-5 minuti senza di lei: nel deposito la caccia è all'agnellino, e insegui tu | scaletta |
| L'agnellino | un alone caldo, mai rosa: il rosa è solo di lei | materiale dell'agnellino nelle zone |
| L'acqua ricorda | la prima volta dalla spiaggia della sala, dopo la fossa; la piscina si riempie da sola e nessuno lo spiega | `RicordoSala.acceso = false` |
| La sala riordinata al buio | qualcuno ha rimesso a posto: sdrai accatastati, palma in piedi. La piscina non è piena in quel momento | `OrdineSala.gioco = false`; `piena` è già falso |
| La grande onda | quando si apre il portone, non subito dopo la fossa | interruttore di atmosfera |
| La torre e gli scivoli | si accendono insieme la lanterna col temporale, la conta, l'anello di vetro, la foto ricordo, la grata e gli scarichi | `Serpentone.OTTO = false` |
| La conta | dieci colpi, dieci piani di buio, l'ultimo alla bocca del tubo | `SalaTorre.conta = false` |
| La seconda fuga del tunnel | lei non canta più. L'avviso sono due segnali insieme: le lampade che si spengono dietro di te e il tamburo delle mani che tace. Restano 2,5 secondi e 8 metri | `Lei.seconda_fuga()` |
| In curva nel tunnel | lei guadagna terreno come nei rettilinei (prima un errore la frenava) | nessuno: è una correzione |
| La stazione | il silenzio più lungo del gioco, 60 secondi. Se provi lo zaino, dal vetro risponde lo stesso ritmo | `RegiaZone`, «Bussa» |
| La bambola alle spalle | se le dai le spalle per 20 secondi, quando ti volti è sul bordo della vasca, a due metri. Una volta sola | interruttore di `BambolaAlleSpalle` |
| Infermeria: ci si siede | un undicesimo gesto oltre ai dieci di `DECISIONI.md`: la sedia dell'agnello, quando il quadretto chiama te | `TurnoInfermeria.attivo = false` |
| I lampi delle rapide | il bambino che tira la catena sta in piedi, con le mani davanti al petto. Mai a mezz'aria, mai la catena vicino alla testa: un bambino appeso nel gioco non ci sta | nessuno: è una regola |
| Il petto di lei | sempre coperto, in ogni posa, luce e scena: nastri fatti dei suoi tentacoli e la giacca | nessuno: è una regola |
| Quattro passaggi della sala | a ogni ritorno qualcosa è cambiato: la sala riordinata; le due paperelle giganti girate verso di te; la barchetta dove eri fermo; la paperella sulla soglia del portone. Cambia solo quello che non stai guardando | squadra sala |
| Il menu che ti ricorda | torna diverso a chi ha già giocato, all'alba e dopo il finale | `messa_in_scena = false` |
| La grande onda, più corta | la cupola resta verde un secondo solo, l'onda passa e se ne va: la traversata dell'inizio aveva già quell'immagine per quindici secondi. Restano il vuoto, il colpo e la lama d'acqua sul pavimento | atmosfera, `nave_onda` |
| La sala al buio | una sola lampada rossa chiama, quella della strada; le altre più basse o spente. Il collaudo: tutto dello stesso rosso, non si capiva dove andare | luci della sala |
| La sala riordinata e il ricordo | convivono: si riordina solo a terra (fogli, vetri, sdrai, palma), la piscina la riempie il ricordo | `OrdineSala.piena` falso |
| Il montacarichi del deposito | la manovella si tiene premuta, undici secondi in tutto; la cabina scende solo mentre giri e il rumore la attira | squadra tecnici |
| L'apertura | il televisore dello spot, trascinato accanto a te, si spegne quando apri gli occhi; il cavo arancione porta alla tana. Fino agli spogliatoi cammini scalzo, poi trovi le tue scarpe | `TelevisoreTrascinato.acceso`, `ScarpeInFila.scalzo` |
| Nel tunnel ti supera | una volta a partita si tuffa e ti aspetta più avanti, dove la strada è libera e la si vede. Dopo una morte torna al suo tempo; il primo ingresso tiene la scena del vetro | `MosseTunnel.attive = false` |
| Sotto la campana | si vedono la radice dei tentacoli e il manubrio, come in una medusa vera | modello di jilly-corpo |
| La luce di lei sotto la griglia del labirinto | è la sua luce vera, metà di quella dei primi scatti: la rete sui cieli dipinti è più tenue | `labirinto_cieli.gd` |
| La saracinesca degli spogliatoi (0.7.0) | si apre con una tanica sola e ricade piano. Prima arrivava al 70% e crollava mentre si tornava a riempire: c'era anche nella 0.6.1 | `interni.tscn`, `open_speed`, `close_speed` |
| Le palme della sala (0.7.0) | tronco ad anelli di plastica, piantato nella terra del vaso | `tools/sala_palma_tronco.py` |
| La balena sgonfia sul fondo della torre (0.7.0) | tolta: al buio sembrava un corpo steso a terra | `SalaTorre.TOLTI` |
| Lei nello scivolo rosso | appena entri nella sala al buio le lampade rosse si spengono davvero per due secondi; poi nel tubo scende solo la sua luce, con dentro la sua ombra. Tuffo, una risata, e le rosse tornano | `ArrivaDalloScivolo.nero`, `.suoni` |
| La lama d'acqua della grande onda | un fronte di schiuma che avanza per un secondo e un velo che specchia le lampade; quando si ritira resta per un attimo una mano di schiuma | `lama_onda.gdshader` |
| L'agnellino che non resiste | chi lo fissa da vicino per tre secondi, senza mai voltarsi, vede i suoi occhi spegnersi e lui che salta giù. Prima chi non si voltava restava fermo lì | `ParetePeluche.resiste` |
| La bambola di Jilly in infermeria (0.7.0) | il vestito le arriva alle spalle: anche nella sua bambola il petto è coperto | `tools/bambola_souvenir_corpetto.py` |
| Il secchio della torre | sulla pedana a -12, sotto un filo d'acqua che cola dalla pedana più alta: ci si riempie la tanica prima dell'ultimo salto, e non finisce. Con una tanica sola i due salti col getto non ci stavano. La conta parte dopo, sullo scivolo | `SalaTorre.mastello = false` |
| Davanti alla serranda del magazzino | nessuno resta chiuso: senza tessera viene rimessa, e se il deposito non arriva entro 25 secondi il lettore apre lo stesso | `TesseraRubata.PAZIENZA` |
| Tornare indietro dopo la serranda | superata la serranda il deposito dei premi non c'è più: davanti ai suoi due vani, la bocca dello scivolo e il montacarichi, sono calate due serrandine uguali a quella grande. Prima si vedeva il vuoto e ci si cadeva dentro (collaudo) | `DepositoARichiesta._chiudi_i_vani` |
| Il riepilogo alla fine del capitolo | tre foto con gli angolini: ieri (la foto nera, finita di svilupparsi), stanotte (quella del flash nella torre) e una ancora nera, che nessuno spiega. Chi ha saltato il flash trova il posto vuoto | `RiepilogoCapitolo._foto`; quello di prima in `scripts/ui/scartati/` |
| Lei sotto il salto della torre | si accende l'acqua attorno a lei, una macchia morbida che si muove con le onde, non una lampada | `ScarichiTorre.ACQUA_ACCESA`, `.LUCE_VASCA` |
| La parete ovest della sala | il neon 02 fa ombra come gli altri: senza, la sua luce passava attraverso il tubo e lavava tutto il muro | `LuciSala.SENZA_OMBRA` |
| La prima cosa che vedi | dopo la foto nera apri gli occhi con la guancia a terra, a mezzo metro dal televisore: l'ultima immagine dello spot, il suo occhio, si schiaccia in una riga e poi in un punto, sul vetro e sul pavimento bagnato insieme. Un battito di ciglia e parte lo squalo. Un secondo e mezzo in più in tutto | `SpegnimentoTele.acceso = false` |
| Le tue scarpe in fila | un filo di luce calda solo su di loro, con l'ombra a terra; le altre sei restano nel buio | `Scarpe.LUCE` |
| Il lato destro della vasca dello show | è il retropalco mai smontato: quinte dipinte accatastate, scaletta, corde coi contrappesi, una lampada di guardia blu. Resta scuro. Sul muretto non si cammina: lo spettacolo non si salta | `parete_destra.gd` |
| Il getto dell'ancora | si sfa in schiuma dove cade davvero, a cavallo del bordo della banchina | `mare_entra.gd` |
| L'acqua del finale | dopo l'ancora il mare sale: nera e increspata, prima sui gradini, poi sulle banchine, poi sopra le caviglie. Non frena chi corre. Il rosa è solo lei, là sotto, che ti viene dietro sempre più vicina fino al portello; chiuso quello, il buio. Prima c'era ma non si vedeva: i triangoli erano girati al contrario | `MareEntra.SALE`, `.ROSA` |
| I contatti voluti del controllo di posizionamento | 42, riletti uno per uno: targhette incollate, cinture cucite, il passaggio basso della stazione, tentacoli appoggiati e simili. Ognuno ha il suo perché scritto accanto | `godot/tests/eccezioni_080/*.json` |
| La qualità automatica | abbassa la risoluzione a gradini invece di togliere luci; non scende sotto «alto» se a due terzi di risoluzione si tengono 40 fotogrammi. Un disegno lo dice, tenendo premuto si torna indietro | opzioni |
| Gli eventi del Regista mai costruiti | diciannove, restano nel catalogo senza effetto fino ai riscontri dell'autore | catalogo del Regista |

**Regole tecniche nuove.**
- Niente `GI_MODE_DYNAMIC` su cose grandi o sparse: le barchette della sala facevano ridisegnare al motore tutta la luce di rimbalzo a ogni fotogramma (10,2 secondi su 10,7 nel renderer software).
- Niente ombre dalle particelle, e niente ombre che cambiano a ogni fotogramma attaccate alla testa di chi gioca.
- Negli shader, niente `pow` di un valore che può essere negativo e niente coseni senza limite: su una scheda vera danno macchie nere. Lo controlla `shader_rischi.py` del coordinatore.
- Nel gioco esportato l'uscita chiude il processo di netto dopo aver salvato (`Game.uscita_netta`).
- Mai chiamare una funzione di script su un oggetto liberato: in Godot 4.7.2 il processo cade, anche nel gioco esportato (`docs/tecnico/chiamate_su_oggetti_liberati.md`).
- Le prove che devono girare «come gioca chi gioca» accendono `Game.come_nel_gioco`: con `--script` il Regista, «Ti cerca», i gesti delle mani e il risveglio sono spenti, e i difetti che nascono lì non si vedono. Così sono stati trovati lo schermo nero di «Continua» e la saracinesca.
- Jolt tiene al massimo 32.768 corpi (`max_bodies`; di serie 10.240): oltre, i corpi in più non nascono e le collisioni spariscono senza fermare il gioco.
- Riducendo i triangoli di un modello, i pezzi lisci e sottili (tronchi, pali, tubi) si tengono fuori dalla riduzione: sono i primi a sparire.
- Le prove senza schermo (`--headless`) usano un renderer finto che non è protetto fra i thread: ogni tanto una mesh nasce vuota o il processo cade con signal 11 o codice 134. Si legge nel codice di Godot 4.7.2: gli elenchi di mesh, materiali, shader e texture del renderer finto non hanno la protezione (`servers/rendering/dummy/storage/*.h`, `RID_Owner` senza `true`), quelli del renderer vero sì (`renderer_rd/storage_rd/*.h`), e nei log con Vulkan gli stessi errori («already initialized RID») non compaiono mai. Che ogni crash venga da lì è una deduzione: uno senza schermo si rilancia, uno con Vulkan si studia.
- Chi costruisce una zona a pezzi controlla di essere ancora nella scena prima e dopo ogni fotogramma di pausa: cambiando partenza la costruzione andava avanti fuori dall'albero.

## La 0.8.1: il finale e le ripartenze (25 dicembre)

Sempre scelte del coordinatore, per la delega del 24 dicembre. L'autore non le ha ancora viste.

| Voce | Scelta | Come si torna indietro |
|---|---|---|
| Quando batte l'ancora | sempre con chi scappa fra s 507 e s 513, da qualunque punto del dondolo parta. È un pendolo vero, e la corrente lo spinge un poco per volta perché arrivi al vetro insieme a lui; se ci si ferma a guardarlo si calma. Prima, correndo, due volte su tre batteva tardi e il tunnel restava asciutto | `MareEntra`, `BATTE_DA` |
| La cresta | 10,5 m/s, fino a 16 per raggiungere chi è già avanti: l'acqua arriva ai piedi prima della scala, 24 corse su 24 dalle due banchine | `MareEntra.CRESTA_V` |
| Lei che ti supera | un filamento rosa solo, sotto il pelo del canale, una volta a partita, senza suono. Non parte se lei sta colpendo o se si guarda indietro | `MareEntra`, `FILO_*` |
| «Continua» e rinascita | la sala entra a pezzi anche ripartendo, a schermo nero e in pausa, e lo stato salvato torna in fondo alla fila. Il fermo più lungo passa da 1,5-4 s a 0,2-0,3 s; il nero dura circa lo stesso | `CodaSala.anche_ripartenze = false` |

**Regole tecniche nuove.**
- Con la sala che entra a pezzi, chi rimandava di un fotogramma per trovare la sala finita usa `CodaSala.dopo`, non `call_deferred`. Chi disegna una cosa una volta sola (riscaldamenti, cubemap, sonde dei riflessi) aspetta `CodaSala.stato_tornato`; chi vuole passare i suoi fotogrammi a schermo nero resta su `call_deferred`.
- Un momento pensato per chi corre si prova correndo coi comandi veri, da più punti di partenza: gli scatti fermi del finale erano perfetti, e chi correva non vedeva l'acqua.
- I caricamenti nel thread si chiedono solo con `Game.carica_in_thread` e si guardano solo con `Game.stato_thread`: ne partono al più «thread del pool meno due» per volta. Se occupano tutto il pool mentre uno shader è ancora da compilare, il gioco si ferma per sempre (visto con 4 thread, dal progetto con la cache vuota; il pacchetto esportato ha gli shader già cotti). Perché: `docs/tecnico/thread/LEGGIMI.md`, quinta regola.

## La 0.8.2: il primo minuto (25 dicembre)

L'autore ha provato la 0.8.1: «Non vedo il trailer iniziale, schermo nero e sento l'audio», e poi, sul caricamento, «è tutto scattoso e non va avanti». Tre difetti veri, nessuno nuovo della 0.8.1, e un quarto trovato rifacendo il primo avvio col pacchetto vero.

| Voce | Causa | Correzione |
|---|---|---|
| Spot nero (dalla 0.7.0) | il velo del vetro rotto entra nell'albero alla fine del fotogramma; il lettore dello spot, nato nello stesso, non lo trovava e non lo toglieva | `Dissolvenza` si ricorda del velo appena creato |
| Scatti la prima volta che si vede qualcosa (dalla 0.3.14 almeno) | il progetto diceva MSAA 4x, i preset usano SMAA: il motore prepara le pipeline nei thread per l'antialiasing del progetto, quindi quelle giuste nascevano tutte disegnando | tolto dal progetto; `ImpostazioniGrafiche` scrive nelle impostazioni del progetto quello che si usa |
| Nero fermo dopo il caricamento, al primo avvio | il primo fotogramma della sala aspettava più di 700 pipeline tutte insieme (sul pacchetto vero e sul renderer lento della CI: 516 secondi in un fotogramma) | `SogliaCaricamento`: la schermata resta davanti, lei continua a guardare; la sala entra col 3D spento e si accende quando i thread hanno finito, al massimo dopo 25 s |
| Caricamento a scatti e senza fine | 270 materiali disegnati appena messi, ognuno fermava il fotogramma; e si aspettavano tutti | prima fuori dall'inquadratura, dove li preparano i thread, poi davanti; un tetto (4 s dopo che il resto è pronto, mai più di 30); quelli rimasti in gioco, senza disegnare (`RiscaldamentoDopo`). Su llvmpipe a cache vuota: dopo 70 s la 0.8.1 è a 0,32 di discesa, la 0.8.2 a 0,82, e il fotogramma a metà classifica passa da 126 a 67 ms |

**Regole tecniche nuove.**
- L'antialiasing e i bit delle ombre scritti in `project.godot` devono essere quelli che il gioco usa davvero, con ogni preset (`test_riscaldamento_nei_thread.gd`).
- Una scena grossa entra col 3D spento (`Viewport.disable_3d`) dietro qualcosa che si muove, e si accende quando le sue pipeline sono pronte. Mai un nero che aspetta il motore.
- Una cosa nuova non si disegna nel fotogramma in cui nasce, se si può: un attimo fuori dall'inquadratura e il motore la prepara nei suoi thread. Dove non c'è nessuna camera 3D (schermate, neri) serve `OcchioVuoto`, se no non prepara niente.
- Una mesh che si carica in un thread aspetta le sue pipeline, in coda dietro a tutte le altre: finché si legge la sala i materiali campione vanno uno per volta, a lotti da 24 solo dopo, e quelli rimasti fuori dal tetto partono a gioco iniziato, uno quando i thread hanno finito con quello di prima. Durante lo spot non si prepara niente che disegni in 3D.
- Quando il motore scopre una funzione che non aveva ancora visto (la pelle che lascia passare la luce, una sonda dei riflessi, la griglia del rimbalzo, un'ombra a doppio paraboloide come quella della tanica) rifà da capo le pipeline di tutto quello che c'è: in gioco è un fermo. `OcchioVuoto` le contiene tutte, nascoste, dall'inizio del caricamento; chi ne porta una nuova nel gioco la mette anche lì.
- L'ordine del riscaldamento: effetti e schermo, poi la lancia, lei e l'oblò, in fondo i materiali delle zone lontane. Quello che resta fuori dal tetto deve essere quello che serve più tardi.
- La camera nascosta non scende sotto i 64 pixel: con 16 il motore scrive una ventina di errori a fotogramma (`test_occhio_vuoto.gd`).
- Nessuna attesa senza un tetto, e una schermata che dura più di cinque secondi dice a che punto è.
- I passaggi fra due pezzi giusti si provano insieme: spot, menu e velo erano provati ognuno da solo (`test_spot_si_vede.gd`).
- Gli shader si cuociono solo per Vulkan: l'avvio sicuro non passa a DirectX 12 al primo colpo.

## Il ritorno e il gioco misto (26-30 dicembre)

L'autore ha provato la 0.8.x e il 26 dicembre l'ha bocciata: «hai fatto un casino, riporta tutto indietro». Il 30 dicembre ha guardato, stanza per stanza, il prima e il dopo, e ha corretto il tiro: «Le stanze che ti ho segnato che era di aggiungere qualcosa del nuovo, in realtà mi è piaciuto il nuovo, quindi potresti tenere quasi tutto il nuovo bilanciando solo le luci […] per matchare la stessa luminosità del prima che era più buio generalmente».

**Queste righe comandano** sulle sezioni della 0.7 e della 0.8 qui sopra: dove dicono cose diverse, vale questa.

| Stanza | Com'è adesso | Da rinforzare |
|---|---|---|
| Corridoio del risveglio | nuova, col buio di prima | nebbia e vapore |
| Spogliatoi | com'era nella 0.6.1 | |
| Lava-piedi e tornelli | com'era nella 0.6.1 | superfici più vere |
| Stanzino dei bagnini | com'era nella 0.6.1 | più buio |
| Sala, appena entri | com'era nella 0.6.1 | |
| Piscina a onde, area bimbi, sala dopo il blackout | nuove, col buio di prima | |
| Sala pompe | nuova, col buio di prima | più buio |
| Fiume lento, tunnel, torre | nuove, col buio di prima | |

**Torna com'era nella 0.6.1**, in tutto il gioco: l'avvio, il menu, il caricamento, l'inizio («ti alzi e vedi lo squalo»), i comandi scritti a parole, la lancia col suo gesto, le morti e le prese, le regole dello zaino, i suoni di quello che c'era già.

**Via per sempre:** il televisore dell'inizio, le gocce davanti agli occhi, l'omino stilizzato dei comandi, le mani del giocatore e l'animazione nuova della lancia.

**Restano le zone nuove** (rapide, retro della giostra coi disegni falsi, camerini e teatro d'ombre, spettacolo, deposito dei premi, stazione nel tunnel), «da però adattare allo stile del gioco vecchio». Il teatro resta illuminato con le ombre, e i punti in cui le zone si attaccano al gioco vanno bene come sono.

**Le altre risposte del 30 dicembre.**
- Quanto più buio: come prima, né meno né di più.
- Vignettatura: sempre, leggera, e più stretta quando lei è vicina.
- Effetti da fargli vedere: la polvere nella luce e le ombre più vere.
- Rapide: prima il tramonto che muore, poi, quando il sole cade, il tramonto spento.

**Le regole che ne vengono.**
- «Mi hai schiarito tutto, cosa schiarisci?»: **non si schiarisce niente**. La luminosità di una stanza si misura contro la 0.6.1, dalle stesse camere: nero, mediana e punte entro mezzo stop. Le soglie minime di luce sul pavimento della 0.7 non valgono più.
- Quello che gli piace non si cambia senza farglielo vedere prima, su asset veri, e avere il suo sì. Luci e colori compresi.
- «L'ottimizzazione adesso è terribile, lagga tantissimo»: ogni zona pesa al più il 10% in più della stessa zona nella 0.6.1, e il caricamento non è più lungo.
- Lo squalo: «dovevi creare uno scheletro epico per quello squalo e animarlo benissimo». Prima si vede in video, poi entra nel gioco.
- Si resta su Godot («Allora tieni Godot»).

**Come sono venute le stanze (31 dicembre).**
- **Interni**: dal risveglio alla sala l'aria è quella dei locali tecnici (cielo nero, luce ambiente quasi a zero, esposizione 1,4), com'era giocando nella 0.6.1. Il corridoio nuovo ha le rosse di allora; durante la scena dello squalo ci sono solo le otto luci rosse e il viola della 0.6.1, poi sfumano in tre secondi e mezzo.
- **Cabine**: si entra dalla porta stagna e si torna indietro da lì. Si caricano solo quando la porta si apre.
- **Sala in due età**: chi entra vede quella della 0.6.1. Superata la vasca centrale compaiono, mai inquadrate, le cose nuove di piscina e area bimbi, e i neon si spengono uno alla volta alle spalle, a partire da quelli che non si guardano. Dal blackout è tutta quella nuova.
- **Rapide col sole**: un tramonto che muore, che accende quello che ha davanti e lascia il resto in sagoma. Una lampada rossa o a gabbia ogni 12-15 metri, sul punto dove si va.
- **Rapide, caduto il sole**: nero, il vulcano batte, un filo di freddo dal boccaporto. Dalla terrazza il faro caduto prova a ripartire circa ogni mezzo minuto: un secondo di rosso e si vede tutto. Mai più di tre colpi di luce al secondo; con «riduci i lampi» la luce sale e scende piano.
- **Stazione**: una pozza di luce sola sotto la lanterna, una lampada morta, pavimento bagnato e ruggine. Il freddo viene dal mare.
- **Camerini**: lampadine quasi tutte morte (nel corridoio ne restano due), carta a strisce umida e scollata, moquette fradicia, un neon freddo in fondo che chiama. Lo specchio ha quattro lampadine vive, una rossa bassa sta sotto il tavolo, il lampadario è solo una sagoma. Dei costumi si vedono due file, in controluce davanti a una rossa.
- **Teatro d'ombre**: sul telo una luce e un colore per scena; quando c'è Jilly il faro prende il suo rosa. Il telo manda un filo di luce in sala, due rosse d'emergenza restano accese in platea, sulle seggioline c'è il nylon. Nel nero resta acceso il posto dove andare: le lampadine del segno dopo, o quelle in punta alla passerella. Sul palco il faro è più basso.
- **Spettacolo nella vasca**: la luce sta sul palco. Due lavaparete, tre rosse come quelle della sala, lucernario blu, nebbia viola, sipario di velluto strappato. La tribuna è al buio: delle sagome si vede il profilo.
- **Deposito dei premi**: una lampada storta, una rossa in fondo al canyon, un neon blu che sfarfalla a nord, metà ghirlanda morta. Dei peluche si vedono le prime file. Il rosa sale dal boccaporto ogni 31 secondi, solo quando passa Jilly.
- **Retro della giostra**: una lampada col cappello per ogni cielo dipinto, teli macchiati e strappati agli angoli, sopra il capannone è nero. In fondo alla colonna giusta una rossa dice dove girare.
- **Muri di teatro, vasca e deposito**: le texture delle stanze vecchie con l'acqua che cola, uno shader solo.
- **La lancia**: aspetto, gesto e getto della 0.6.1; della 0.8 resta la mira, che va dove si guarda.
- **Il finale** è quello del 15 novembre: il nuovo usava le mani e la foto dell'inizio, che non ci sono più. Resta in git.
- **Lei** ha di nuovo l'aspetto approvato a ottobre (capelli, occhio, campana, nastri), sulle ossa e coi gesti nuovi. Nelle zone nuove il petto è sempre coperto.
- **Le ombre più vere** sono state provate e tolte: non si notavano, e sulle sbarre sottili facevano il bordo seghettato.
- **Le cose tolte** (televisore, gocce, omino, mani, icone, menu e finale nuovi, corpo nuovo di lei) non sono perse: stanno tutte intere nel tag `v0.8.2` e nella sua Release.

**Le risposte del 31 dicembre, dopo la 0.9.0** (pagina «Le ultime scelte»). Entrano nella 0.9.1.
- **Lo squalo del risveglio** è quello nuovo: «Mettilo nel gioco», dopo averlo visto in due filmati. Stesso aspetto e stessi eventi di sempre; 146 ossa, bocca che si apre e si protende, occhi che si rovesciano, animazioni scritte a mano. Come si rifà: `assets_src/mascotte/squalo2/LEGGIMI.md`.
- **Jilly**: «È lei».
- **La polvere nella luce**: «Mettila». Granelli lenti dove passa la luce, in tutte le stanze. Non nel menu, che è quello di prima, non nella scena dello squalo, che resta quella dei filmati, non sulla torre, dove piove, e non nelle luci di Jilly, dove i granelli le finivano davanti al viso. Col preset basso non c'è.
- **Infermeria e pozze colorate** restano quelle nuove.
- **La foto ricordo della torre**: «Rifalla senza mani». Chi gioca è sotto un impermeabile arancione lungo, col cappuccio calato: braccia e mani stanno sotto, e dentro il cappuccio è buio. La lancia è infilata nello zaino, dietro la spalla. Non ci sono nemmeno le mani di lei: erano quelle che l'autore voleva togliere, perché entravano nella parete del tubo (in chat, 31 dicembre). I capelli restano com'erano; davanti al collo, dove entra nella parete, le scende una ciocca bagnata («copri leggermente dove si vede che il suo collo si infila nel tubo»). Il viso di chi gioca non si vede mai, da nessuna parte guardasse.

**I riscontri del 31 dicembre, sulla 0.9.1.** Entrano nella 0.9.2.
- **I riflessi d'acqua finti si tolgono dappertutto**: «sui bordi delle piscine e anche sul bordo dello scivolo si vede un riflesso rossiccio che non ha senso di esserci, come se fosse una superficie acquosa»; «un po' dappertutto quei riflessi sono fatti a cazzo di cane, levali e basta». Erano due cose. I **riflessi a schermo** (SSR), che c'erano da sempre: le lampade rosse facevano macchie rosse per terra, sui bordi delle vasche e sui paletti. Spenti in tutto il gioco, a ogni qualità, e via la voce dalle opzioni; restano solo nel menu del titolo. E le **vene di luce** (0.7.0): la luce delle lampade disegnata come sul fondo di una piscina su bordi, scivoli, muri, colonne e porte vicino alle vasche. Via queste e via le vene della luce di Jilly: la sua luce sui muri resta, senza disegno. Via anche il disegno delle onde nella luce degli acquari colorati, in quella di Jilly dal fondo della sala pompe e sulle rocce delle rapide, e il mare che si specchiava sulle banchine del tunnel. Sott'acqua, sul fondo delle vasche, le caustiche restano: lì è acqua vera. **Nelle pozze colorate restano anche sui muri e sul soffitto**: «in quel caso ha senso», la luce viene da sotto l'acqua. Altrove **non si rimettono.**
- **La manopola della stazione** resta quasi nera: «Lasciala buia». Si trova dal «[E] Gira».
