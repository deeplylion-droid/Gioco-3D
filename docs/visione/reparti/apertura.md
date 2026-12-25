# L'apertura: da «Nuova partita» al decimo minuto

Reparto `apertura`, 24 dicembre 2026, sulla 0.6.1. Percorsi relativi a `godot/`. **(M)** misurato sugli scatti o letto nel codice; **(P)** provato oggi in Godot 4.7.2 coi modelli veri; **(S)** stimato, RTX 3060 a 1080p, preset alto. Sala: x est, y alto, z sud. Prototipi in `/tmp/claude-0/s/039842774802/scratchpad/`: `apertura_proto3/` (la cupola, nella sala vera, a bagliore spento come nel gioco) e `apertura_proto2/` (il televisore). Vanno copiati in `labs/apertura/` il primo giorno. Scritto dopo aver letto gli altri reparti: quello che è loro si cita e basta. Miei sono lo spot, il risveglio, il primo minuto in piedi e l'ingresso nella sala. In mezzo c'è `interni`.

## 1. Diagnosi

1. **Ottantadue secondi senza toccare niente** (M, dal clic al primo passo): spot 44,6 s, nero, caricamento, nero, 17,3 s di scena (`risveglio_squalo.gd:103`). Lo spot finisce sulla cosa più forte che abbiamo, l'occhio, e subito dopo c'è una percentuale che sale a 100 (`caricamento.gd:20`, `:134-147`). L'ipnosi muore lì.
2. **Lo spot promette, e poi nessuno mantiene.** «Jilly ama i bambini. Li terrà al sicuro. Per sempre.» (`scenes/spot/spot_inquadrature.json`, frase 6). È la frase più bella del gioco, e mezzo minuto dopo arriva uno squalo che non c'entra. Nelle nove inquadrature non c'è una cosa sola da ritrovare a bordo.
3. **Lo squalo ce l'hai davanti.** Ti svegli già girato dalla sua parte (tu a x 14,5, lui a 16,05, sguardo a est): tre lampi te lo mostrano tre volte dallo stesso verso. Fa più paura quello che hai alle spalle.
4. **Non sei nessuno.** Ti alzi con le scarpe già ai piedi, e lo zaino sparisce con `queue_free()` (`pack_pickup.gd:43`). In cinque minuti non scopri una cosa di te.
5. **La sala si apre come un garage.** La serranda sale a 0,12 (`interni.gd:136`) e dietro c'è un rettangolo nero: luminanza media 12,7 su 255, il 67% dei punti sotto 10 (M, `sala_accesa_00`, g005_n). Il fuoco finisce a 14 m (`impostazioni_grafiche.gd:506`), il lampo è tagliato al 40% (`luci_bianche.gd`) e arriva a caso (`tempesta.gd:17`). Eppure dalla stessa porta il render del 15 ottobre (`docs/proposte/ambiente/sala/sala_cycles_vasca_ingresso.jpg`) toglie il fiato.
6. **La cupola è un soffitto.** Ventisei metri di vetro, trentadue costole, otto lastre rotte, una tempesta fuori, e in cinque minuti non ci succede niente.
7. **Sui due momenti più belli c'è un manuale:** il cartello dei comandi per 12 s appena ti alzi (`sala_principale.gd:373`), quello dello zaino per 10 (`:380`).

**Non si tocca:** l'occhio, la voce e le frasi approvate dello spot; i tre lampi, la bava, i morsi, il richiamo, la porta che sbatte; lei sul bordo della vasca, sotto l'unica lampada calda.

## 2. La visione

> «Jilly ama i bambini. Li terrà al sicuro. Per sempre.» La pubblicità finisce, apri gli occhi, e qualcuno ti sta tenendo per mano.
> Un nastro d'acqua, stretto al polso. Un televisore lasciato acceso perché non fossi solo. Un bagnino che ti soffia in bocca. Le tue scarpe, in fila con altre sei paia, piccole. **Ogni cosa che ti spaventa, in questi dieci minuti, è una gentilezza.**
> Poi esci sotto una cupola grande come una piazza, e il mare ci passa sopra. Nel mare passa lei. Suona il vetro con le dita. E prima di andarsene volta la bambola dalla tua parte, come si fa quando arriva un ospite.

**Sotto, mai detto: l'apertura è una nascita.** L'acqua che esce dai polmoni, il primo fiato, i primi passi scalzi, le scarpe allacciate da altri, una luce lasciata accesa, una ninna nanna. Il settimo bambino sei tu.

**Tre promesse.** *Lei:* quella nella vasca è la bambola; la mano è più grande. *L'acqua:* se è rosa c'è lei, e senz'acqua lei non è niente. *La nave:* è una culla nel posto sbagliato, e il mare è più alto di te.

**Una scena madre sola: la traversata (3.1).** Tutto quello che viene prima succede a mezzo metro dagli occhi, in un vetro di trentatré centimetri. Poi, un vetro di ventisei metri. È il salto di scala che toglie il fiato, non gli effetti.

**Dove si respira:** quaranta secondi dopo lo squalo; la tana, un minuto; la pioggia dopo la traversata. Tensione, sulla scala del `regista`: 2 (spot) · 9 (squalo) · 1 · 4 (cabine, docce) · 0 (tana) · 7 (lava-piedi, serranda) · 3 (soglia) · **10 (traversata)** · 2.

### La sceneggiatura (tempi dal clic)

| Quando | Si vede | Si sente | Comandi e camera |
|---|---|---|---|
| 0:00 | La crepa, l'acqua, si affonda verso un televisore acceso sul fondo (`menu`, 3.4). La sala comincia a caricarsi | silenzio, poi acqua | un tasto accorcia |
| 0:04 | Lo spot, inquadrature 1-4, coi semi di 3.5 | sigla pulita, speaker | tenere premuto salta |
| 0:23 | **Nuova.** Il bagnino, un uomo in un costume da squalo coi calzoncini rossi, preme tre volte sul petto di un pupazzo, gli soffia in bocca, pollice in su | «And our lifeguard never takes a break!» | camera dello spot |
| 0:27 | Jilly saluta. In primo piano, di spalle, sei cappellini da festa e una settima sedia, da adulto, vuota | «…Li terrà al sicuro. Per sempre.» | |
| 0:40 | Il guasto. Per quattro fotogrammi i sei cappellini sono voltati verso di te | sigla rovinata | |
| 0:46 | L'occhio | la sigla si ferma alla sesta nota | |
| 0:51 | L'immagine si schiaccia in una riga bianca. La riga, piano, si inclina di quasi quaranta gradi. Il televisore era dritto: sei tu che stai per terra, con la testa su un braccio. Diventa un punto, il punto muore | *tunf* del tubo; il suono esce dalla scatola e diventa la nave | |
| 0:52,6 | Nero, tre secondi, l'unico dell'apertura | dentro la testa, a bocca chiusa, qualcuno canticchia sei note (`audio`) | |
| 0:55,6 | Apri gli occhi. Una luce rosa. Non viene dal televisore, che è spento a mezzo metro da te: viene dalla tua mano. Un nastro d'acqua ti stringe il polso, tre giri | la prima boccata apre il mondo | **primo comando: lo sguardo**, ±14° e ±8° |
| 0:57 | Il nastro lascia un dito alla volta e scivola via, dietro di te. Nel vetro spento lo vedi andarsene per il corridoio. La sua luce passa in mezzo a **due piedi**. Grandi. Poi sotto la porta. Buio | acqua che striscia | se ti muovi, nel vetro si muove una sagoma: sei tu |
| 1:01 · 1:03,5 · 1:05,5 | I tre lampi di oggi, nel vetro, alle tue spalle: a 2,8 metri, a 1,7, a 0,6. Ogni suo passo fa un'ondina che ti copre l'occhio; quando scende, lui è più vicino | passi nell'acqua, branchie | tuo |
| 1:06 | Sul vetro si allarga un alone di fiato. Viene dall'alto: non è il tuo | niente | |
| 1:07 | Una mano ti prende per la spalla e ti gira sulla schiena. Il televisore scivola via e si crepa | vetro | 0,45 s, della scena |
| 1:08 | La scena approvata, dal vivo, col soccorso di `bambini_squalo` (3.3): tre spinte sul petto e l'acqua che ti esce di bocca, il fiuto sul polso segnato, la bava, il fiato in bocca, i morsi, la mano che trema | gomma e fiato | sguardo ±20° |
| 1:16 | Lei chiama. Da sotto la porta entra una lama d'acqua, due centimetri, con la luce dentro: viola come la voce, poi rosa. Gli passa fra i piedi e arriva alla tua mano. Il segno risponde, un lampo solo. Lui obbedisce | il richiamo di oggi | le gocce sugli occhi vanno alla porta |
| 1:21,5 | La porta sbatte. L'acqua si ritira, tranne una lingua rosa sotto l'uscio (`interni`, 3.3) | schianto, poi niente | |
| 1:25 | Ti alzi col primo passo: è il tuo dito che ti rimette in piedi, 1,1 s. Sei scalzo | il tuo fiato | **tutti i comandi** |
| 1:25-2:05 | Niente. Una scia larga un metro va dalla porta a dove eri: ti ci hanno trascinato. Le tue orme bagnate hanno cinque dita. Dal televisore parte un cavo arancione e se ne va a ovest, lungo il muro | la nave | si respira |
| 2:05-5:15 | Torsione, **primo oblò che va sotto**, cancelletto con la lampada, cabine, biancheria, docce: di `interni` | | |
| 5:15 | Spogliatoi. **Le tue scarpe** (3.6) | da qui i passi sono di gomma | |
| 6:00-7:15 | La tana e il regalo (`interni` 3.8, `mani`). Il cavo finisce qui, davanti a un rettangolo pulito nella polvere, largo quanto il televisore | carillon | si respira |
| 7:15-8:45 | **La seconda onda** spegne la lampada dei tornelli; resta la medusina nella vaschetta (`interni` 3.10, `meccaniche`). La turbina, otto dita, giù in ginocchio, la serranda che cade | | |
| 8:45 | La soglia, tredici secondi, di `sala` (3.3): la cupola capovolta in una pozza ai tuoi piedi, l'eco, il lampo, il tuono, il lampione. **Lei guarda in su** | poi sei secondi senza un suono | tuoi, sempre |
| 9:04-9:25 | **La traversata** | | |
| 9:25-10:20 | Piove. Tre cose sono cambiate (3.9). Le rosse si riaccendono verso l'area dei bambini | la pioggia | si respira |

## 3. Interventi, in ordine di importanza

### 3.1 La traversata · XL · prima build · la scena madre
| s | Cosa vivi |
|---|---|
| 0 | Le otto colonne di pioggia si assottigliano. Le ultime gocce, una per una. Le lampade pendono, e non tornano |
| 1,8 | Oltre il vetro, a ovest, il cielo sale. Non è cielo |
| 3,0 | Il pavimento manca sotto i piedi. Mezzo secondo |
| 3,5 | **Il colpo.** Un fronte bianco attraversa ventisei metri di vetro in due secondi. Sotto, le rosse muoiono in fila. Dalle otto lastre rotte cadono otto colonne di mare. Il boato si chiude come due mani sulle orecchie |
| 6 | Verde. Sei in piedi, asciutto, in fondo al mare. Reti di luce sulle piastrelle, sulle tue mani. È bellissimo |
| 8 | **La luce.** Rosa, da ovest. E con la luce si muovono le ombre: le trentadue costole scendono dal muro, attraversano il pavimento, ti passano addosso. Sopra il vetro entra un orlo a festoni largo quanto la stanza, e non finisce: ci mette quattro secondi a passare |
| 12 | **Il canto.** Dietro vengono i nastri, nove, larghi un metro, e strisciano. A ogni costola il vetro suona, come un dito bagnato sull'orlo di un bicchiere grande come una piazza. *Mi. Re. Re. Si. Sol. Si.* È la musica della pubblicità. Sul bordo della piscina ci sono sei sagome piccole, col naso in su: girano la testa tutte insieme, come davanti ai fuochi d'artificio. In mezzo, un posto |
| 15,6 | La sesta nota muore. **Mezzo secondo di niente** |
| 16,1 | **Esce.** La luce cade dentro una colonna, quella dietro la testa della bambola: quattordici metri in un secondo. Dall'acqua sale la punta di un nastro, sottile come un dito. Le sfiora i capelli. Le prende il mento. *Toc*: la bambola che guardava in su adesso guarda te, con la testa un po' a sinistra |
| 18,6 | La punta si volta verso di te |
| 19,1 | Lampo. Il mare scola, la colonna si spezza dall'alto. Il nastro resta senz'acqua, si affloscia, si sfila. La nave si raddrizza con uno schianto |
| 21 | Gocce, poi pioggia. Le rosse tornano una alla volta. Sul bordo della piscina non c'è nessuno |

- **Perché questa.** È la grammatica del pericolo per intero: la luce arriva, il canto, il canto muore, mezzo secondo di niente, esce. Dal minuto 24 il giocatore la sentirà decine di volte, sussurrata da una pozza. La prima volta gliela scriviamo grande come una piazza, dove non può fargli male. E dopo, ogni volta che vede piovere da quegli otto buchi, sa che cosa sono: le porte da cui infila le mani.
- **Le regole.** Parte finiti i sei secondi di silenzio, con la cupola in vista (`Vista`) o comunque dopo 9 s; una volta per partita. Comandi sempre tuoi. Nessun urlo, nessuna inquadratura forzata, non ti tocca mai. Lei non si vede mai intera e **non si vede l'occhio**: quello è di `sala` (minuto 85) e di `torre_inseguimento` (88). La cupola non si accende: le costole restano nere, la luce sta fuori. Il respiro rosa della cupola resta tutto di `sala`, dopo il blackout, e il suo vetro strofinato è l'eco di questo. (Cupola accesa e iride le avevo provate anch'io, con la cupola vera, e riescono: `apertura_proto_foglio2.jpg` e `foglio3.jpg`, coi loro shader, sono a disposizione di `sala`.)
- **Come.** `scripts/apertura/traversata.gd`: un tempo solo, `vai_a(t)`, uguale ogni volta, quindi si scatta e si prova.
  - *Il mare:* `Nave.grande_onda()` di `atmosfera` (3.8) con la cupola coperta 13 s. `cupola_sommersa.gdshader` (scritto) prende il posto del materiale del vetro solo per questi 21 s: fronte, schiuma, finestra di luce; un guscio 30 cm fuori (mezza sfera, 64×48) riempie le lastre rotte. Le reti di luce sono uno `SpotLight3D` fermo a (0; 36; −5) con `light_projector`.
  - *Lei:* nessun modello, due strati nello stesso shader. Una campana di 17 m di raggio, più larga della cupola (13), a quattro metri dal vetro, con la parallasse dello sguardo; nove nastri larghi un metro appoggiati al vetro. Un numero solo, `lei_c`, la porta da −40 a +45 m.
  - *La luce che cammina:* uno `SpotLight3D` rosa a 25 m d'altezza che si sposta con lei e fa ombra con le costole. È l'unica ombra in moto; la direzionale intanto è spenta. Scheda TRAVERSATA di `RegiaLuce`, rosa e battito di `LuceDiLei`.
  - *Le colonne:* cilindri aperti con `cascata.gdshader`, negli otto buchi della pioggia di `atmosfera` (3.5). Quella giusta c'è già: (1,0; 14,5; 5,6), che dalla porta cade dietro la testa di lei (`sala`). *Il nastro:* 160 segmenti lungo una `Curve3D` di cinque punti. *La bambola:* ossa `collo` e `testa`, −21° l'una per guardare in su, poi 0° e 8° di lato.
  - *I sei:* i due modelli veri più quattro tinte, clip `guarda_su` che c'è già (`bambino.gd:50`), di spalle sul bordo sud della piscina (z 5,35, x da 3,25 a 6,55, posto vuoto a 4,9): dalla porta stanno accanto alla vasca, sopra il suo filo. Sul bordo est si perdono fra gli sdrai (P).
  - *Il suono:* il quadro «sott'acqua» di `audio` in 1,2 s; le sei note di `spartito.gd`, due ottave sotto, su un risuonatore di vetro; il cuore a 38-55 Hz con le armoniche a 110-165 per le casse piccole.
- **Costo** (S) 3 ms per 20 s, mentre pioggia, neon e rosse sono spenti; memoria sotto 1 MB. Preset basso: rumore a due ottave, cinque nastri, niente reti di luce. **Rischio** 3: sembrare un effetto. Per questo dura venti secondi, non torna, e la luce si muove invece di pulsare.
- **Prova.** @@PROVA_TRAVERSATA@@ Da fare: `scatti_traversata.gd`, nove fotogrammi e la cartolina a 1920×1080; `test_traversata.gd`: in ogni istante si cammina e si spara, dopo restano identici materiali, luci, livello della piscina e memoria, uscire a metà la fa ripartire.
- **Tocca** «prima delle pompe non succede niente» (14 ottobre), «terzo punto dei bambini: no» (29 ottobre), le grandi onde contate da `atmosfera` (due: diventano tre). **Indietro**, a gradini: `traversata = 2` tutto, `1` solo il mare (0-6 e 19-21: resta una scena enorme), `0` niente.

### 3.2 Il vetro spento · L · prima build
- **Vivi.** Lo spot si spegne e il televisore diventa uno specchio: a mezzo metro dagli occhi, un vetro con la polvere e l'impronta di una manina. Dentro c'è il corridoio dietro di te. Un lampo: laggiù c'è qualcuno. Buio. Muovi la testa per vedere meglio, e la tua sagoma gli va davanti. Secondo lampo. È il primo comando del gioco, ed è anche la prima lezione: **guardati alle spalle.**
- **Come.** `scenes/interni/televisore.tscn`: il televisore bianco della sala pompe (`hq_monitor_crt`, già nel gioco, con lo schermo bombato di `MonitorCrt.costruisci_schermo_sul_vetro`), lo stesso in cui sei caduto dal menu. Vetro a (13,96; 0,20; −1,60), normale (0,95; 0,20; 0,29). `SubViewport` da 512×384 nello stesso mondo, camera sul raggio riflesso, campo 74°; maschera senza il televisore e con la tua sagoma (il corpo unico di `mani`); ambiente senza riflessi né nebbia. Vive quindici secondi e si libera. `vetro_televisore.gdshader` (scritto): specchio, curva, polvere, manina, fosforo che muore, condensa. L'animazione dello squalo va a un terzo della velocità fino a `LUCE`: i lampi di oggi (0,55 · 1,3 · 2,0) cadono ogni due secondi e un quarto.
- **Costo** (S) 1,2 ms per 15 s, 2 MB. **Rischio** 3: leggerlo in un decimo di secondo. **Prova** (P) con lo squalo vero e la sua animazione: con la testa a 16° e a 38° denti e artigli si riconoscono subito, a 78° (quello che chiede `post_camera`) è un groviglio coricato. Quindi 38° finché guardi il vetro, poi le sue `Ripresa`. Fogli `apertura_proto_tv1.jpg` (specchio, manina, fiato, sagoma che si sposta) e `apertura_foglio_televisore.jpg` (le tre inclinazioni). Da fare: `scatti_risveglio.gd`.
- **Tocca** «ti svegli guardandolo» e i lampi visti dal vivo (21 ottobre-8 novembre): tempi, animazione, bava, morsi e richiamo sono gli stessi. **Indietro** `tv_spenta = false`.

### 3.3 Chi ti teneva per mano · M · prima build, con `mani`, `bambini_squalo`, `post_camera`, `interni`
- **Vivi.** La prima luce del gioco è rosa, e ti tiene il polso. Se ne va quando ti svegli, come chi si alza piano dal bordo di un letto. Venti secondi dopo torna: entra sotto la porta, arriva alla tua mano, controlla. Chiama via il cane. Poi resta quaranta secondi sulla soglia, da sotto l'uscio, a guardare se ti alzi.
- **Come.** Cinque reparti hanno scritto la stessa scena da cinque lati: la monto io, con un file e un padrone solo. `risveglio_squalo.gd` è di `apertura`; `bambini_squalo` consegna GLB e JSON coi tempi nuovi, `post_camera` le `Ripresa`, `mani` nastro e gesti, `interni` la lingua sotto la porta. Mia è la lama: una striscia di 7 × 2,6 m con `water_flow.gdshader` e bordo di schiuma, alta 2 cm, che va da x 21,9 a 14,6 in 1,1 s e torna in 2,4; luce da (0,62; 0,36; 1,0), quella di `atmosfera_squalo.gd`, al rosa in 1,2 s.
- **Costo** (S) 0,3 ms. **Rischio** 2: troppe cose in venti secondi. Regola: una alla volta, e fra l'una e l'altra almeno un secondo di niente. **Prova** `scatti_risveglio.gd`, dodici fotogrammi sui tempi della tabella; `test_interni` (24 cm dalla pelle). **Tocca** la luce viola del 24 ottobre, che adesso porta l'acqua. **Indietro** `lama = false`.

### 3.4 Dall'occhio agli occhi, senza uno stacco · M · prima build
- **Vivi.** Dall'occhio di lei ai tuoi, senza una schermata in mezzo. La riga bianca che si inclina è il momento in cui capisci di avere un corpo, e che è per terra.
- **Come.** `menu` (3.4) fa partire il caricamento alla crepa, io lo faccio atterrare. `LettoreSpot` sta sul livello 110 della radice e sopravvive al cambio di scena: resta lui sopra finché `RisveglioSqualo.schermo_pronto()`, e la `Dissolvenza` (livello 120) qui non si usa. `spegnimento_crt.gdshader`, tre parametri: riga, giro, punto; l'angolo finale è quello della prima `Ripresa` (38°), il punto cade sul centro del vetro in 3D. Il fermo di `change_scene_to_packed` finisce nei tre secondi di nero, dove c'è solo una voce, che gira su un altro thread. `RiscaldamentoShader.MS_PER_FOTOGRAMMA` da 30 a 6 durante lo spot, a 20 durante il guasto: lì un fotogramma perso è il nastro. **Se la sala non è pronta** l'occhio resta e il nastro s'inceppa: «Stay aboard… Stay aboard…», al massimo 8 s; poi Jilly del caricamento, che resta anche per «Continua» e per chi salta lo spot. La prova della scheda video (`qualita_automatica.gd`, fino a 6 s dietro il nero) si fa nel titolo.
- **Costo** nullo. **Rischio** 3: i caricamenti nel thread hanno già dato blocchi. **Prova** `test_dallo_spot_al_risveglio.gd`: a memoria fredda, primo comando entro 57 s dal clic e primo passo entro 87; nessun fotogramma nero fuori dai tre secondi; giro su Vulkan. **Tocca** la schermata di caricamento del 7 novembre. **Indietro** `caricamento_nascosto = false`.

### 3.5 Lo spot semina tutto il gioco · M · prima build
- **Vivi.** La prima volta è una pubblicità buffa. La seconda ti si gela il sangue, perché c'era già tutto.

| Inquadratura (secondi dello spot) | Il seme, uno solo | Dove si paga |
|---|---|---|
| 2, cupola · 3-8 | il sole fa girare l'ombra delle costole sul pavimento | la traversata |
| 3, piscina · 8-13 | su uno sdraio, un cigno di asciugamano | `interni`, minuto 2,5 |
| 4, torre · 13-19 | l'anello di vetro sul mare, a mezzogiorno | `torre_inseguimento`, 88 |
| **4b, nuova · 19-22,6** | il bagnino, tre spinte e un fiato | il risveglio, quarantacinque secondi dopo |
| 5, la festa · 22,6-29,6 | sei cappellini di spalle, la settima sedia; sulla sedia la bambola souvenir | tutto il gioco; `infermeria_pozze` |
| 6, primo piano · 29,6-35,6 | il saluto, intero; per dodici fotogrammi due guanti bianchi tengono per mano due manine | `show_vasca`; `mani` |
| 7, guasto · 35,6-41,6 | quattro fotogrammi: i cappellini sono girati verso di te | sezione 4 |
| 8, occhio · 41,6-46,6 | sei note, la settima no | tutto |

- **Come.** Si rigirano i segmenti `2_3_sala` e `5_8_jilly`, più quello nuovo, con `tools/spot/registra_spot.sh`, uno per processo; chiavi e frasi in `spot_inquadrature.json`; voce A di `genera_voci.py` («And our lifeguard never takes a break!» / «E il nostro bagnino non va mai in pausa!»). I sei sono la mesh col cappuccio di `interni` (3.7), il bagnino è la statua dello squalo del parco con una clip di tre pose. `spot.ogv` passa da 40 a circa 43 MB: il limite è 50.
- **Costo** nullo in gioco. **Rischio** 2: la memoria durante la registrazione; e la tentazione di aggiungere il nono seme. **Prova** foglio di otto fotogrammi, sottotitoli in due lingue. **Tocca** lo spot approvato il 22-23 ottobre (3,6 s e una frase in più). **Indietro** `spot_060.ogv` resta nel progetto.

### 3.6 Le tue scarpe · M · prima build
- **Vivi.** Cammini scalzo da quattro minuti. Nel corridoio delle cabine hai visto scarpe a coppie davanti alle porte, di papà, di mamma: le piccole mancavano. Eccole. Negli spogliatoi, sotto la panca, sei paia di stivaletti in fila, dal più grande al più piccolo, punte al muro. E in fondo alla fila un settimo paio, da adulto, coi lacci. Sono le tue. Premi E: ti siedi, vedi i tuoi piedi, lividi e grinzosi. I lacci sono già annodati, a fiocco doppio, come si fa ai bambini: ci infili il piede a fatica. Ti alzi, e da qui in poi hai un passo. Ti volti: nella fila c'è un posto vuoto.
- **Perché.** È l'origine del settimo posto: è vuoto perché ti sei alzato tu. Qualcuno te le aveva tolte, come a chi si mette a letto. Le scarpe in fila tornano in altre cinque zone: qui si capisce che una era per te. E le orme scalze a cinque dita che il gioco usa già (`bambini_squalo`, 6) sono finalmente di qualcuno: tue.
- **Come.** `scripts/apertura/scarpe.gd`, un `Interactable` col gesto «sedersi» di `mani` (vista giù di 45 cm, gambe visibili solo da seduto, 4 s, si interrompe con S). Passi scalzi fino a lì: `superficie` di `meccaniche` con la voce `scalzo`, tre file per pavimento. È la panca dello specchio di `interni` (3.7): i sei seduti nello specchio stanno dove stanno le scarpe, il posto in mezzo è quello dove ti sei appena seduto. Sei paia uguali a quelle che i `tecnici` mettono davanti al cuore: un asset solo.
- **Costo** 8 mila triangoli, 3 MB. **Rischio** 1: chi non le vede. Le prende lo stesso da solo, passando sulla strada, senza sedersi. **Prova** `test_scarpe.gd` (passi prima e dopo, ripartenze); scatto della fila prima e dopo. **Tocca** niente. **Indietro** `scalzo = false`.

### 3.7 Il sipario: tre cose mie dentro la soglia di `sala` · S · prima build
- **Vivi.** Sei in ginocchio, al buio, con lo schianto della serranda che ti torna addosso dopo un quarto di secondo da un muro lontanissimo. Per terra una pozza, e nella pozza una ragnatela pallida, grande, capovolta. Alzi la testa.
- **Come.** Tempi e file sono di `sala` (3.3, `soglia_sala.gd`). Aggiungo: (1) **il sipario aspetta te**: se ti sei voltato a cercare le dita dei bambini, il conto si ferma finché non guardi a nord entro 40° per 0,3 s, al massimo 6 s; (2) **lei guarda in su**, la cupola, dal primo lampo: sa che cosa arriva, e tu guardi dove guarda lei; (3) sotto la serranda, mentre passi, si vede solo pavimento bagnato: niente cupola, niente lampione, o la sorpresa è già spesa.
- **Prima di girarla** devono essere dentro quattro cose non mie: la luna da nord (`sala`, 3.1), il fuoco lontano spento (`post_camera`), il lampo fuori dal 40% e un `Environment` solo (`luce`). Senza, resta un garage.
- **Costo** zero. **Rischio** 1. **Prova** foglio di sette fotogrammi, e la media del primo sguardo, oggi 12,7 su 255, con la luna di `sala` arriva a 33 (P, primo riquadro di `apertura_foglio_traversata.jpg`); nel lampo oltre 40. **Tocca** la posa della statua finché non finisce la traversata. **Indietro** `guarda_su = false`.

### 3.8 Tre volte il mare · S · prima build
- **Vivi.** *Minuto 2:* un oblò di quarantacinque centimetri va sotto, tre secondi, uno schiaffo. *Minuto 7:* il colpo lo senti nei piedi, e si spegne la luce. *Minuto 9:* ventisei metri. Ogni volta le stesse tre avvisaglie: le lampade pendono e non tornano, l'acqua smette di gocciolare, un gemito. Alla terza lo sai con tre secondi d'anticipo, e non serve a niente.
- **Come.** Tre chiamate a `Nave` (`spinta(3°, 3 s)`, `spinta(5°, 4 s)`, `grande_onda()`) dal copione (3.12), con le avvisaglie in un solo metodo, `Nave.avvisa(secondi)`, che serve anche alle due onde dopo. **Costo** zero. **Rischio** 1. **Prova** `test_onde_apertura.gd`: avvisaglie identiche, 3 s prima, tutte e tre le volte. **Tocca** la lampada bianca dei tornelli (18 ottobre), che muore al ritorno come vuole `interni`. **Indietro** una per una.

### 3.9 Dopo la traversata: tre cose cambiate, e la strada · S · prima build
- **Vivi.** Piove come prima. Lei ti guarda. Sul bordo della piscina ci sono sei paia di impronte bagnate, e in mezzo lo spazio per un altro. Nella pozza, dove prima c'era acqua nera, nuotano quindici lucine di tutti i colori: le ha portate il mare. Le rosse si riaccendono una alla volta, da dove sei tu verso l'area dei bambini. L'ultima è sopra il secchio gigante.
- **Come.** `Medusine` (`medusine.gd`) nasce qui invece che all'inizio; impronte dal `regista`; `RegiaLuce.accendi_fila()`, otto lampade in 9 s. Da qui comanda il `regista`: niente eventi per quattro minuti. **Costo** zero. **Rischio** 1. **Prova** uno scatto prima e uno dopo dallo stesso punto. **Tocca** le medusine presenti da subito (16 ottobre). **Indietro** `dopo = false`.

### 3.10 La tele accesa e il filo arancione · S · prima build
- **Vivi.** Il cavo del televisore passa sotto il cancelletto degli spogliatoi, dove tu non puoi, e arriva alla lampada accesa. Lo ritrovi dall'altra parte, e ti porta alla tana. Lì, davanti a un rettangolo pulito nella polvere, ci sono sei cuscini piccoli in semicerchio. Il televisore stava qui. Qualcuno l'ha trascinato per più di venti metri fino a te, perché non ti svegliassi al buio da solo. E la cassetta è consumata perché l'hanno guardata tutte le sere, per anni: lì sopra c'è lei che saluta. Mai detto; chi conta i cuscini ci arriva.
- **Come.** Cavo procedurale lungo una `Curve3D`, circa 25 m, diametro 9 mm, sempre appoggiato (`Posa`), con la spina vera ai due capi; il videoregistratore; lo stampo nella polvere. Arancione sei tu. **Costo** 6 mila triangoli. **Rischio** 1. **Prova** posizionamento verde; il cavo in campo da ogni bivio. **Tocca** niente. **Indietro** `cavo = false`.

### 3.11 Imparare senza cartelli · S · prima build, con `interfaccia`
- **Vivi.** Impari senza accorgertene, e ogni lezione è una cosa che succede. *Guardare:* la tua sagoma nel vetro spento. *Alzarsi e camminare:* il primo passo, che ti rimette in piedi. *Usare:* il volantino della porta stagna, rosso, l'unico. *Sedersi, interrompere:* le scarpe. *Aspirare:* la medusina, l'unica luce sulla strada. *Sparare, tenere premuto:* il pulsante rosso oltre il vetro, la turbina che si ferma se molli. *Abbassarsi:* le otto dita. *Alzare la testa:* la bambola che guarda in su. **Il rosa non mente:** la traversata.
- **Come.** Il disegnino arriva solo a chi esita, coi tempi di `interfaccia`, uno alla volta. **Prova** un giocatore finto che non fa niente riceve ogni aiuto entro il tempo; uno normale arriva alla sala senza vederne uno. **Costo** zero. **Rischio** 1. **Tocca** i due cartelli a pittogrammi. **Indietro** «Aiuti: tutti».

### 3.12 Il copione, il salto, i cancelli · M · prima build, per primo
- **Come.** `scripts/apertura/copione_apertura.gd`: una lista di istanti e azioni, sola, che chiama gli altri; stato COPIONE del `regista`; righe F9 «Occhio», «Televisore», «Scarpe», «Soglia», «Traversata». Dalla seconda partita, tenere premuto porta dallo spot al primo passo. «Riduci i lampi»: i tre lampi diventano tre bagliori di mezzo secondo, il lampo finale uno solo e lento. «Movimento ridotto»: testa a 25° come oggi, niente ondine sull'occhio, e la camera nella traversata resta a zero.
- **Cinque cancelli per uscire:** (1) i tempi di 3.4; (2) i fogli di `scatti_risveglio` e `scatti_traversata` ai preset alto e basso; (3) 60 fotogrammi al secondo nella traversata su una scheda vera; (4) `test_interni`, `test_primo_ingresso`, posizionamento e varchi verdi in ogni stato; (5) tre persone che non sanno niente: alla domanda «che cosa hai visto sopra la cupola?» rispondono in modo diverso, e nessuna dice «un effetto».
- **Costo** nullo. **Rischio** 1. **Tocca** niente. **Indietro** `apertura_061 = true` rimette tutta la sequenza di oggi.

**Ordine di lavoro.** 3.12 vuoto coi tempi; 3.1 col solo mare, e lo scatto dalla soglia: se non toglie il fiato ci si ferma lì e si rifà; 3.2 e 3.4; 3.3 coi pezzi degli altri; 3.5 (la registrazione è lunga, va in coda presto); 3.6, 3.7, 3.8, 3.9; 3.10 e 3.11. **Se si taglia**, nell'ordine: il cavo, i sei sul bordo, i guanti nello spot. Mai la riga che si inclina, il vetro spento, la bambola voltata.

## 4. L'idea che nessuno si aspetta: la settima sedia

La seconda volta che qualcuno preme «Nuova partita», dopo essere stato preso almeno una volta o dopo aver finito, lo spot è uguale. Stessa voce, stessa musica. Quasi nessuno lo riguarda con attenzione.

La settima sedia è occupata.

È di spalle, come gli altri. Ha un giubbotto arancione e uno zaino, e in testa un cappellino da festa troppo piccolo. La bambola souvenir gliel'hanno messa sulle ginocchia. Non si muove. Nel guasto, quando i cappellini si voltano, si voltano in sette. E il settimo non ha la faccia: è di asciugamano, piegato bene. È quello che stavano facendo nella biancheria (`interni`, 3.5), finito.

Poi l'occhio, il nero, e la voce che canticchia. Le note sono sempre sei.

- **Perché.** Tutto il gioco dice «c'è un posto anche per te». La seconda volta l'hanno riempito. È l'unico spavento che si prende chi ha già finito, e nessuno glielo annuncia: lo troverà uno, farà un fermo immagine, e gli altri torneranno a guardare.
- **Come.** Il solo segmento `5_8_jilly` registrato una seconda volta: `spot_b.ogv`, 24 s, circa 21 MB. La figura è il modello di `interni`, più cappellino e zaino: nessun asset nuovo. `LettoreSpot` passa al secondo file a 22,6 s, sul taglio fra due inquadrature, col primo fotogramma già pronto. Il conto sta in `user://menu.cfg` di `menu`. In F9, «Spot, seconda volta».
- **Costo** 2 giorni, GPU zero. **Rischio** 1. **Prova** gli stessi otto fotogrammi, prima e dopo; test: mai alla prima partita. **Tocca** niente. **Indietro** `settima_sedia = false`.
- **La frase per Steam:** «La prima volta, in quella pubblicità, c'era una sedia vuota.»

## 5. Asset nuovi

| Che cosa | Da dove |
|---|---|
| Televisore, scheletri dei bambini, medusine, figura di asciugamano, cappuccio | ci sono già, o li fa `interni` |
| Shader `cupola_sommersa`, `cascata`, `nastro_lei`, `vetro_televisore` | scritti nei prototipi; da fare `spegnimento_crt` |
| Reti di luce 512² | con numpy (`apertura_proto/caustica.png`) |
| Sei paia di stivaletti e uno da adulto, videoregistratore, sette cuscini | Blender su base Quaternius o Poly Haven; Meshy se non convince |
| Cavo arancione, stampo nella polvere, cappellini, sedia | Blender, per via procedurale |
| Clip del bagnino nello spot (tre spinte, soffio, pollice) | statua dello squalo del parco, tre pose |
| Suoni: spegnimento del tubo, nastro che lascia la pelle, lama che entra e si ritira, passi scalzi su tre pavimenti, mare che copre il vetro, vetro strofinato in sei note, colonna che si spezza, *toc* di vinile, nastro bagnato che cade | sintesi del progetto e Kenney CC0 |
| Voce: una frase dello speaker | Kokoro A come le altre; se un giorno c'è una voce umana, si rifanno tutte e otto |

## 6. Cosa mi serve dagli altri reparti

- **menu:** la crepa che avvia il caricamento, il televisore bianco sul fondo, il conto delle partite, la prova della scheda video nel titolo. **interfaccia:** i disegnini solo a chi esita; Jilly del caricamento senza percentuale.
- **mani:** nastro e mano, il gesto di sedersi, il corpo-sagoma per il vetro; **un ottavo momento per il segno: batte durante la traversata**, quando lei è sopra. **bambini_squalo:** GLB e JSON con 1,9 s in più, i sei che girano la testa insieme. **post_camera:** le `Ripresa`, l'ondina sull'occhio, le gocce che nella traversata vanno in su e poi dietro di lei; i tre secondi di nero al posto del nero lungo.
- **interni:** cancelletto col varco per il cavo, panca dello specchio con le scarpe sotto, stampo e cuscini nella tana, la serranda che cade e libera la memoria **prima** della traversata. **sala:** la soglia; la statua che guarda in su; un accordo sul vetro: `campana` è sua, `cupola_sommersa` è mia, mai montate insieme.
- **atmosfera:** `grande_onda()` con copertura lunga, `avvisa()`, la posizione degli otto buchi in una costante sola; l'ombra dei nove nastri sul fondo della piscina **dopo**, non prima del minuto 13. **luce:** la scheda TRAVERSATA, una luce mobile con ombra per otto secondi, `accendi_fila()`. **acqua:** la lama condivisa con la grande onda; la vasca di lei che trabocca al colpo.
- **audio:** i tre secondi di nero con la voce a bocca chiusa; le sei note sul vetro; `silenzio(0.5)` alla sesta. **jilly_corpo, jilly_mente:** `lei_c` come `vicinanza` e `punto_luce` durante la traversata; dopo, testa a sinistra e sguardo in ritardo. **regista:** COPIONE fino a 2:05 e dalla soglia alla fine; niente evento 14 (è questa scena). **meccaniche:** `superficie` coi passi scalzi; la medusina.
- **racconto:** il sì a tre cose: la mano grande che volta la bambola, le scarpe che spiegano il settimo posto, la cassetta consumata. **materiali:** vetro strofinato, polvere, gomma vecchia. **tecnica:** la sala nel thread sotto lo spot, shader nel riscaldamento, F9. **torre, infermeria, show, risalita, tecnici:** ognuno ha il suo seme nello spot; la foto ricordo no, due semi nella stessa inquadratura si ammazzano.

## 7. Trappole

1. **Farne un filmato.** Nella traversata non si toglie mai un comando, non si gira mai la testa del giocatore. Se guarda altrove, le ombre gli passano addosso lo stesso.
2. **Mostrarla.** Orlo, canali, nastri: mai tutta, mai l'occhio, mai un verso. Se si può disegnarla dopo averla vista, si è vista troppo.
3. **Accendere la cupola.** Le costole restano ferro nero. Il rosa che pulsa è di `sala`, dopo il blackout.
4. **Aggiungere paura.** Un urlo, un salto addosso, un colpo di musica: rovinano la sola scena del gioco in cui il giocatore sta a bocca aperta e non sa se ha paura.
5. **Riempire i quaranta secondi.** Dopo lo squalo non succede niente. Niente vuol dire niente.
6. **Spiegare le gentilezze.** Nessuno dice che il bagnino ti salva, che la tele era per te, che le scarpe le ha allacciate lei.
7. **Allungare.** Fra il clic e il primo passo mai più di 87 secondi. Ogni secondo nuovo ne toglie uno vecchio.
8. **Il riflesso che mente, o che va fuori sincrono.** Lo squalo nel vetro è quello vero, visto da un'altra camera. Mai un'immagine preparata: basta muovere la testa per scoprirlo.
9. **Un volto nel vetro.** Della tua sagoma si vede il contorno e basta.
10. **Compilare a scena cominciata.** Shader, luci mobili e `SubViewport` passano da `RiscaldamentoShader` e da `test_riscaldamento_pipeline`. La traversata a scatti è peggio di nessuna traversata.
11. **Rifarla.** Una volta per partita, e mai citata: né dal menu, né da un evento, né da un cartello.
