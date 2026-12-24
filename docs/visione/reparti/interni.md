# Interni: il corridoio, le cabine, gli spogliatoi, lo stanzino

Reparto `interni`, 24 dicembre 2026, sulla 0.6.1. Coordinate in metri come in `tools/blender/ambienti1_build.py`: x est, y nord, z in alto (in Godot x, z, −y; nella sala si somma (−9,7; 0; 40,9)). (M) misurato, (P) provato con un prototipo, (S) stimato. Taglie: S un file, M uno script e pochi modelli, L una squadra per una settimana.

## 1. Diagnosi

1. **Il rosso non è una luce, è una vernice.** In sei riquadri su otto della metà est del corridoio dal 57 all'88% dei punti è solo rosso (M, `interni_00` g001, `interni_01` g002). Sono otto lampade in 22 m (`ambienti1_build.py:472`), energia 2,8 e raggio 4,2 (`look_interni.gd:27`), e da quando le bianche stanno al 40% (`project.godot:43`) niente le contrasta. Un colore che sta ovunque non vuol dire più niente.
2. **Le pareti sono due fogli.** Giunti e rivetti sono disegnati nello shader (`parete.gdshader`), le ordinate sporgono 7 cm. Il dettaglio di g001_n vale 0,4; quello dello zaino, 5,7 (M, gradiente medio).
3. **Più di un terzo è nero:** 39% dei punti sotto 8 su 255; nelle docce il 93 e il 99,6% (M, `interni_02` g004_e e g004_n).
4. **Il corridoio non si percorre.** Ti svegli a x 14,5 e giri a x 7,6: sette metri, due secondi. Il resto è un vicolo cieco.
5. **Non è una nave.** Nessun oblò, nessuna soglia, niente che penda: potrebbe essere una scuola. Della tempesta arriva solo la pioggia sulla cupola, forte uguale anche in fondo al corridoio (`audio.gd:910`).
6. **Niente risponde.** Due eventi, una volta sola, davanti agli occhi (`interni.gd:471` e `:482`). Trentatré armadietti, cinque rubinetti, due radio, quattro fischietti: inerti.
7. **Lo zaino è un cappotto su un gancio.** Un tasto e `queue_free()` (`pack_pickup.gd:30`): l'oggetto del gioco arriva senza un gesto.
8. **Si esce da una serranda che resta aperta** e tiene gli interni in memoria fino alla torre (`sala_principale.gd:1018`), con la sala al limite. E 27 delle loro texture sono copie identiche (M, stesso hash: estintore, radio, asciugamano tre volte).

**Non si tocca:** il corridoio piastrellato col tornello, la rastrelliera gialla, i colori degli armadietti, il cartellone rovinato, lo squalo.

## 2. La visione

> Qui nessuno ti dà la caccia. **Ti stavano aspettando.**
> Per otto minuti la nave si muove: pende, sbatte le porte, ti porta l'acqua ai piedi. E tu ti ripeti: è il mare. Poi in mezzo al bagnato trovi un asciugamano piegato a forma di cigno. È asciutto. Il mare non sa piegare gli asciugamani.

Tre materie, e il giocatore impara a leggerle senza una parola:
- **Ferro**: la nave. Muore, geme, si torce.
- **Carta**: la festa. Una pelle incollata sul ferro, che si stacca a strisce. Come il viso di lei.
- **Stoffa**: loro. L'unica cosa bianca e asciutta. Dov'è piegata, qualcuno è appena passato.

**L'alibi del mare** (preciso il pilastro 3). Su una nave tutto si muove da solo: è una fortuna che nessun altro posto ci dà. Ogni cosa strana degli interni può essere colpa del mare. Tranne una, in ogni stanza. È la grammatica di `atmosfera`, e il giocatore la impara qui: quello che si muove insieme è la nave, quello che va fuori tempo è qualcuno.

**Le paure che solo un corridoio di nave ha.** *La gola*: due direzioni, una è sempre alle tue spalle. *Dodici millimetri*: il mare è dall'altra parte della lamiera, ed è più alto di te. *Il pavimento decide*: acqua, porte e cose vanno dove pende. *Il fondo si sposta*: perdi la verticale. *Le porte uguali*: tutte chiuse, tutte che respirano. *L'acqua bassa*: dice dove sei a ogni passo.

| Min. | Stanza | Colori | Suono | Cartolina: da → verso |
|---|---|---|---|---|
| 1,5 | Corridoio dello scafo | rosso solo sulle porte, blu di mare, losanghe calde | metallo, riverbero lungo, acqua che va e viene | (13,4; 1,25) → (0; 1,35; z 1,2) |
| 3 | Corridoio delle cabine | ambra che muore | moquette: il mondo si chiude | (−0,95; 1,6) → (−0,95; 12,9; z 1,15) |
| 3,5 | La cabina | lampada da comodino | una molla del letto | (−1,95; 7,4) → (−3,2; 9,5; z 0,75) |
| 4,3 | Biancheria | bianco, un filo di latte dalla porta | gocce, lontane, intonate | (−0,6; 12,1) → (2,8; 12,2; z 1,1) |
| 4,6 | Docce | latte dal vetrocemento, vapore | cinque note | (3,4; 11,9) → (7,9; 13,7; z 1,3) |
| 5,3 | Spogliatoi | verde acqua e una striscia d'oro | un'anta che batte col rollio | (6,2; 10,6) → (9,1; 3,0; z 1,35) |
| 6 | Lo stanzino, la tana | ambra, ombre di pesci | carillon, 60 s di pace | (11,6; 8,5) → (15,1; 8,4; z 1,25) |
| 7,3 | Lava-piedi, gabbiotto | bianco, poi nero e una luce viva | eco di piastrelle | (9,7; 11,5) → (9,7; 16,4; z 0,9) |
| 8,3 | La saracinesca | blu da sotto | la turbina, poi il silenzio | (9,7; 18,9; z 1,0) → (9,7; 20,6; z 1,1) |

| Quando ci passi | Quando ti volti | Il mare c'entra? |
|---|---|---|
| Un mucchio di asciugamani sotto il neon | Il mucchio non c'è più. A tre metri da te, un cigno | no |
| Tre porte: *clac*, *clac*, e la terza si apre | Dal fondo: tutte e sei aperte di un palmo, ferme, mentre la nave si muove | no |
| Due persone che dormono, l'una di fronte all'altra | Lui, che ti dava le spalle, ha la testa girata verso di te | forse, il letto pende |
| Una figura di spugna senza faccia, a metà | Dalle docce: adesso ha una mano | no |
| Un'anta batte a ogni rollio, *clac*, *clac* | Il colpo che manca. L'anta è chiusa, e la nave pende | no |
| Nello specchio sei bambini di spalle | La panca è vuota; nello specchio si sono girati | no |
| Il guardiano del gabbiotto guarda il tornello | Passato il tornello guarda te (mai insieme al colpo 1 del regista) | forse, l'hai bagnato tu |
| Otto dita sotto la saracinesca | Orme bagnate che corrono via | no |

## 3. Interventi, in ordine di importanza

**Chi fa cosa.** Tre squadre insieme: *set* (1, 3, 4), *stoffa e oggetti* (5, l'idea della sezione 4, 8, 11), *regia* (2, 6, 9, 10, poi 7). Se c'è posto per tre cose sole: 1 con 3, il corridoio delle cabine, i grandi di asciugamano.

### 1. Due pareti, una nave: il kit ferro, carta, stoffa · L · prima build
- **Vivi.** Ti alzi. A sinistra la nave: lamiere in fondo a nicchie buie, cavi, un bullone che piange ruggine. A destra la vacanza: corrimano d'ottone, boiserie, carta da parati a conchiglie. La tocchi: è gonfia, e sotto è fredda. Più avanti pende a strisce, e si gonfia e si sgonfia piano, come se dietro qualcosa respirasse.
- **Come.** `tools/blender/interni_kit.py` (nuovo): 18 moduli a passo 1,25 m, che `ambienti1_build.py` mette in fila al posto di `L.stanza` e `costole()`. *Ferro, sette*: cieco, ruggine che piange, oblò, coibente, impianti, cassetta, pannello piatto. Il fasciame arretra di 25 cm (dietro il muro sud c'è il vuoto, tranne la scala delle pompe fra x 16,2 e 18,8, dove resta il pannello piatto col cartellone): nicchie vere, ombre vere, niente che sporga. *Carta, sette*: intera, gonfia, strappata, applique, porta di cabina, angolo, testata; boiserie fino a 0,95, corrimano a 1,05 (sporge 10 cm), carta fino a 2,30, cornice. *Comuni, quattro*: ordinata, soffitto pieno, soffitto aperto, soglia con la mastra (il gradino alto delle porte stagne). Lo stesso kit veste poi C2, C3, il corridoio del fiume, la zona del personale e i disegni falsi. `pelle_nave.gdshader` (nuovo; `parete.gdshader` resta ai tecnici) ha sei strati: lamiera, ruggine, minio arancio, vernice o carta, muffa, condensa. Dove uno finisce c'è un bordo sollevato, con la normale presa dal gradiente della maschera. Il colore dei vertici dice dove: R carta, G muffa, B ruggine, A gonfiore. La quota si misura da `quota_pavimento`, non dallo zero del mondo.
- **Due righe sui muri, tutta la storia.** *Il mare*: la vecchia linea dell'acqua, un solo piano nello shader (z = 0,30 + 0,07·x), sale sul bordo e alghe sotto. È storta di quattro gradi, perché quando la nave si allagò era già inclinata: un palmo nelle cabine, all'altezza della fronte davanti alla porta tagliafuoco. Attraversa tutte le stanze senza spezzarsi. *I bambini*: a 85 cm, lungo la carta, una fascia scura e lucida larga una mano. Sono anni di dita che strusciano passando. Sugli stipiti si allarga, svolta dove si svolta, e arriva alla tana: è anche la guida, senza una freccia.
- **Costo** (S) 250 mila triangoli in tutto il reparto; due fogli di dettaglio da 2048 e uno da 1024, circa 36 MB, ripagati dalle 27 copie; 1,2 ms. **Rischio** 3: VoxelGI da ricuocere, posizionamento da rifare. **Prova** nove scatti con `screenshots_interni.gd`: dettaglio medio almeno 2 in ogni riquadro, anche a naso contro il muro.
- **Tocca** il pezzo campione (15 ottobre) e i «muri più calmi» (23 ottobre): le colature restano come sono. **Indietro:** i tre glTF di oggi in `scartati/`.

### 2. Il corridoio che si torce · M · prima build
- **Vivi.** Dopo lo squalo, silenzio. Ti giri verso ovest, fai due passi, e arriva un gemito lungo. La porta in fondo, a quattordici metri, si inclina. Non tu: lei. Il fondo del corridoio si torce di cinque gradi, scivola di un palmo, torna. Il neon appeso per un capo solo si porta a spasso tutte le ombre. Da sotto la porta viene avanti una lama d'acqua nera, sei metri, ti bagna le punte, ti lascia davanti una paperella e si ritira. Dieci secondi dopo torna. È vero: col mare grosso i corridoi lunghi delle navi si vedono flettere.
- **Come.** (a) `Lente.torsione`, dentro la lente unica di post_camera e sotto l'HUD: gira e sposta solo l'immagine attorno al punto di fuga; la distanza si ricava dal raggio sullo schermo (d = f·1,3/r) e sotto i 4 m non succede niente. Niente geometria che si muove, collisioni ferme. Non è il rollio, che qui è di 0,9° appena (`forza` 0,25): è lo scafo che flette, un evento, due volte al massimo. La prima aspetta un `estremo` di `Nave` e che tu guardi lungo il corridoio da più di 8 m. Con 5° e 25 cm il fondo si sposta di 19 pixel a 1080p e il primo piano resta immobile (P, in Godot e su uno scatto vero). (b) Il **velo**: in `piastrelle.gdshader` il pelo dell'acqua è un piano che segue `nave_pendenza_acqua`, calcolato nel pavimento, opaco, quindi prende i riflessi SSR come le pozze di oggi (P). Con guadagno 0,65 la lama è lunga 6,8 m e profonda al più 7 cm: la mastra ovest ne misura 15. (c) Neon e cancelletto si appendono con `Nave.appendi()`.
- **Costo** (S) torsione 0,15 ms, velo 0,1, ombra mobile del neon 0,3; al preset basso solo la torsione. **Rischio** 2: il mal di mare. Si spegne con «Movimento della nave» e non torna prima di 30 s. **Prova** `scatti_torsione.gd`: agli estremi lo stipite lontano si muove di 12-20 pixel, quello a 3 m di meno di uno.
- **Tocca** le pozze ferme. **Indietro:** `torsione = 0`, `velo = 0`.

### 3. Un colore per stanza, e il mare dietro il vetro · M · prima build
- **Vivi.** Passi davanti a un oblò. Cielo nero, un lampo, nuvole. Poi il vetro va sotto. Verde, bolle: il mare è più alto di te. Tre secondi. Quando l'onda scende, sul vetro resta un nastro magenta che scivola via. Sembra un'alga.
- **Come.** Tre oblò da 45 cm (x 3,1 · 10,6 · 19,4, centro a 1,52) con `Oblo.metti()` e il mare calcolato di atmosfera (`oblo_mare.gdshader`, già provato), e dietro ognuno una `FinestraTempesta` di luce: spot blu da 24°, 6,5 m, che sott'acqua diventa verde e scende a un terzo. Le otto lampade rosse diventano **tre, una sopra ogni porta stagna**: il rosso torna a dire «qui si chiude». Dove si entrava negli spogliatoi c'è un cancelletto a pantografo con la catena. Di là qualcuno ti ha lasciato la luce accesa: una lampada da cantiere (7,3; 4,6; z 2,1) che getta le losanghe sul pavimento bagnato, così la meta si vede prima di poterla raggiungere. Il rosa c'è una volta sola: una lingua che esce da sotto la porta tagliafuoco appena chiusa. Se ci metti il piede si accende intorno alla suola; dopo 40 s si ritira.
- **Regola misurabile:** le classi di luce, L ovunque e B per docce e gabbiotto, più una mia: il rosso sotto il 25% dei punti visibili. PROVA_QUI
- **Costo** (S) nel corridoio nove luci, cinque con ombra, come oggi: tre rosse, un neon, tre blu, una calda, più il rosa per 40 s. **Rischio** 2: le luci calde contano come bianche e scendono al 40% (`luci_bianche.gd`), quelle blu no: le tara luce. La sfocatura lontana qui si toglie (post_camera è d'accordo): a 14 m la porta che si torce deve essere nitida. **Tocca** «solo luci d'emergenza rosse» (14 ottobre) e il 40%. **Indietro:** `look_interni.gd` di oggi.

### 4. Le porte seguono il mare. Una no · L · prima build
- **Vivi.** Giri il volantino, e dall'oblò vedi il corridoio di là: la nave pende, e tre porte si aprono insieme, di un palmo, come se qualcuno avesse respirato. Entri. Moquette: il rumore muore. Dodici metri, largo uno e mezzo, il soffitto basso e gonfio d'acqua. La nave torna. La prima porta si chiude, *clac*. La seconda, *clac*. La terza si apre di più. Dentro c'è la luce accesa. E tutte le altre si fermano.
- **Come.** Corridoio nuovo x −1,7…−0,2, y 0,6…12,9, alto 2,25; la cabina a ovest, la biancheria a est e di lì le docce: il posto c'è, senza toccare C3, magazzino e sala (P, pianta e mobili, sovrapposizioni zero; la strada passa da 36 a 69 m). Al posto dei numeri, sulle porte, sei animali d'ottone. La porta ovest di oggi diventa stagna, col volantino e una mastra di 15 cm che il giocatore sale da solo (`step_height` 0,32). `porte_mare.gd` (nuovo): quelle di sinistra si aprono fino a 25° quando `Nave.u` pende a sinistra, quelle di destra a destra, con 0,25 s fra l'una e l'altra; dietro ogni anta una nicchia nera fonda un metro con una cosa chiara dentro. **Il tempo non si lascia al caso:** aspettando il mare il respiro giusto arriva in media dopo 6 s, e chi cammina ne ha 1,6 (P, conto). Perciò il volantino chiama una `Nave.spinta()`: 1,7 s dopo il primo tocco le tre di sinistra sono aperte, a 2,9 la nave torna, a 3,4 la terza (y 7,4) va contro, fino a 40°. Chi cammina ce l'ha davanti a 4,6 m, chi corre a 2,2. `Nave.sfasa()` ferma le altre; mentre sei in cabina si mettono tutte a 12°, e così le ritrovi. Dal corridoio si vede solo la luce: per guardare dentro la devi spingere. Entrando, `Audio` porta la coda del riverbero da 2,2 s a quasi niente.
- **Costo** (S) 0,3 ms, 80 mila triangoli, materiali del kit. **Rischio** 3: varchi, checkpoint, `test_interni`. **Prova** `controllo_varchi.gd` con tre varchi in più; `test_porte_mare.gd`: a passo, di corsa e con una sosta sulla soglia, la storta si apre sempre fra 1,5 e 5 m dagli occhi, e le altre mai contro il mare.
- **Tocca** l'ingresso diretto agli spogliatoi. **Indietro:** il cancelletto si apre, la porta ovest resta chiusa, e la strada è quella di oggi.

### 5. La stoffa: il cigno, la biancheria, il guardiano · M · prima build
- **Vivi.** Giri il volantino, un secondo e mezzo con la faccia contro la porta. Alle tue spalle, *flop*. Ti volti. Il mucchio di asciugamani sotto il neon non c'è più. A tre metri, in mezzo all'acqua, nel fascio dell'oblò, c'è un cigno. Oltre le cabine passi da una stanza stretta: scaffali fino al soffitto, centinaia di asciugamani piegati in tre, perfetti. Sul tavolo ce n'è uno a metà, che gocciola ancora. Ha due braccia, un giubbotto arancione, e non ha la faccia.
- **Come.** Stoffa vera simulata in Blender sopra una forma, poi congelata: cigno, figura a metà, guardiano seduto col berretto da bagnino, tre pieghe da scaffale in MultiMesh (240 copie). Un materiale solo: spugna ruvida, riga azzurra, bordo che prende la luce. Gli scambi li fanno `PosaAlternativa` e `vista.gd` del regista: niente strumenti miei. Il mucchio di oggi (`asciugamano_corridoio`) si sposta da x 8,4 a 9,7, sotto il neon. Chi non si volta vede il cigno lo stesso, dall'oblò della porta che gli si chiude dietro.
- **Costo** (S) 40 mila triangoli, 10 MB. **Rischio** 2: devono sembrare asciugamani al primo sguardo. **Prova** a tre persone, uno scatto a 3 m e una domanda: «che cos'è?». `test_fuori_vista.gd` del regista su ogni scambio. **Tocca** l'asciugamano vicino al muro sud. **Indietro:** `stoffa = false`.

### 6. Cinque docce, cinque note · M · prima build
- **Vivi.** Le docce scorrono nel buio, dietro le tende. Le tende vanno tutte a sinistra, poi tutte a destra, con la nave. Un rubinetto si chiude da solo. Poi quello dopo, verso di te. Restano le gocce. *Mi. Sol. Do. Si. La. Sol.* È la musichetta della pubblicità, l'hai sentita cinque minuti fa. L'ultima goccia cade su una paperella e stona. Prendi la paperella. Le gocce ricominciano da capo. La nota stonata c'è ancora.
- **Come.** La prima battuta della sigla ha esattamente cinque altezze (`genera_musica.py`, `FRASE_A_1_6`: Mi5 Sol5 Do6 Si5 La5 Sol5) e le docce sono cinque: suonano 1-2-5-4-3-2, a 60 battiti, con `Gocce.goccia_caduta` a tempo di spartito e cinque campioni intonati; sotto ognuna un secchiello, un vassoio, un barattolo. **La luce c'è già, basta un muro:** nel doppio tramezzo fra docce e lava-piedi (x 8,2-8,6) si apre una finestra di vetrocemento, y 12,0-14,2 e z 0,3-2,1, e la lampada dei tornelli, che oggi illumina solo di là, riempie il vapore. Il bambino col cubo sotto l'ultima doccia (bambini_squalo, 9) lo scopre la tenda che scorre, due secondi. La grata d'aerazione va a y 13,3-13,9.
- **Costo** (S) 0,4 ms. **Rischio** 2: la melodia si deve riconoscere; si ripete finché non esci. **Prova** `test_docce_note.gd`: ordine, tempi, altezze; scatto con meno del 40% di nero, oggi 93-99. **Tocca** le docce che si aprono tutte insieme per 6 s (14 ottobre). **Indietro:** `docce_cantano = false`.

### 7. Lo specchio appannato · L · prima build in versione corta
- **Vivi.** In fondo agli spogliatoi, sopra i lavandini, una striscia di specchio appannato fa luce. Luce calda, da dentro. Ci passi la mano. È questa stanza: gli stessi armadietti, la stessa panca. Ma è sera, è pulita, è tutto acceso, e sulla panca alle tue spalle ci sono sei bambini con l'asciugamano in testa, di schiena. Tu non ci sei. Ti volti: la panca è vuota, sei macchie bagnate. Riguardi. Il vetro si sta riappannando, e nell'ultimo pezzo pulito i sei cappucci si sono girati.
- **Come.** Muro sud, x 7,9-10,4, z 1,15-2,00. Un `SubViewport` con mondo suo (1024 × 384) e la camera specchiata come in `water_planar_reflection.gd`: le stesse mesh degli spogliatoi coi materiali puliti e due luci calde; si disegna solo se lo specchio è in vista entro 6 m. L'appannamento è una maschera dipinta (`Lavabile` di meccaniche) che si richiude in 6 s; dove è appannato si vede sfocato, quindi ai bambini bastano una mesh sola col cappuccio, due ossa e sei tinte. Versione corta: solo appannato, con le sei macchie scure che si girano. Dopo la scena l'anta che batteva col rollio tace.
- **Costo** (S) 0,8 ms solo lì, 12 MB. **Rischio** 3. **Prova** `scatti_specchio.gd`: gli spigoli riflessi entro il 2% dalla posizione esatta; spento oltre i 6 m. **Tocca** niente; segue la legge di bambini_squalo, «i riflessi dicono la verità». **Indietro:** vetro opaco.

### 8. La tana e il regalo · M · prima build
- **Vivi.** La prima cosa calda del gioco. Sulla scrivania un barattolo bucato gira piano attorno a una lampadina, e sui muri nuotano ombre di pesci. Sotto la scrivania, due asciugamani appuntati come un sipario: sei tazze, i pastelli, un cuscino. Sulla rastrelliera gialla c'è un pacco: un telo a righe, un fiocco. Sul biglietto il quadratino turchese, e un omino arancione che ride. Tiri il fiocco. Il telo scivola giù. È la pompa, e qualcuno l'ha lucidata.
- **Come.** `RegaloZaino extends PackPickup`: la sinistra tira il fiocco (1,2 s, tre forme di stoffa cotte in Blender), la destra prende; sei secondi in tutto, comandi a 3,5, con le mani e la lancia vera di `mani`. Lo zaino resta sul suo gancio (`GANCIO_ZAINO`). La lanterna è un cilindro coi pesci ritagliati che gira attorno a una `OmniLight3D`: le ombre sono vere (`grafica_priorita_ombra` 0). Poi 60 s in cui nessuno tocca niente. Dei cinque ganci dei fischietti il terzo è già vuoto nel modello: gli si dà il segno della polvere.
- **Costo** (S) 0,4 ms, 4 MB. **Rischio** 1. **Prova** `test_interni` con due gesti; scatto a lanterna ferma. **Tocca** lo zaino in vista (22 dicembre). **Indietro:** `regalo = false`.

### 9. Le dita sotto la saracinesca · M · prima build
- **Vivi.** Tieni il getto sulla turbina. La serranda sale e la luce fredda della sala ti corre incontro sul pavimento. A un metro e venti la guida è storta: si inceppa. La turbina rallenta, si ferma. La serranda viene giù di dieci centimetri, e si blocca con uno strattone. Sotto il bordo, dall'altra parte, ci sono otto dita piccole. Cera turchese sotto le unghie. Tremano. Devi abbassarti e passare. A metà le hai a un palmo dal viso. Sei fuori. Le dita lasciano. Alle tue spalle vengono giù due quintali. Ti volti: nessuno, orme bagnate che corrono a destra. Un lampo, e la sala.
- **Come.** In `saracinesca.gd` una `tenuta` a 0,55 di `open_amount` (1,25 m con l'`_ease` di oggi), poi giù a 1,15: da accovacciati si è alti 1,05. Ci si arriva in 4,6 s, e un serbatoio ne dà 7: 3,3 di getto più 4 di inerzia (conti su `turbine.gd`). Le mani sono figlie del pannello; un'`Area3D` un metro oltre le stacca, la serranda cade in 0,35 s e `AccensioneAPezzi.libera` toglie gli interni **qui e non alla torre**: tre VoxelGI, cinque sonde e le loro texture escono di memoria proprio quando la sala ne ha bisogno. Prima, la `scala_pompe` passa ai tecnici, perché si vede dietro la grata verde. Niente piedi: quelli sono del regista (colpo 8).
- **Costo** meno di oggi. **Rischio** 3: ripartenze, F9, Polaroid non prese. **Prova** `test_interni`, `test_memoria_morti`, `controllo_varchi` da accovacciati; memoria della sala prima e dopo. **Tocca** «la saracinesca resta su» (14 ottobre) e le apparizioni del cubo (29 ottobre). **Indietro:** `cade = false`.

### 10. La vaschetta è l'unica luce · S · prima build
- **Vivi.** Torni con la pompa in spalla. La lampada bianca fa *tic* e muore. Nove metri di piastrelle al buio, tranne la vaschetta: una medusina accesa gira piano, e la sua rete di luce ti nuota sul soffitto. Per passare devi aspirarla. La luce lascia l'acqua e ti viene in mano.
- **Come.** È il set dell'intervento 8 di meccaniche e del colpo 1 del regista, «Le orme dentro le tue». `LampadaTornelli.spegni()` quando hai lo zaino e superi y 11,3; una sola `Medusina` in `VascaLavapiedi`; di là dal vetro rotto resta la lucina rossa del pulsante, a dire dove mirare. **Rischio** 2: buio per chi non capisce; dopo 40 s fermi la lampada torna al 30%. **Prova** scatto prima e dopo: la medusina porta le pareti fra 25 e 60 su 255. **Tocca** la lampada voluta dall'autore (18 ottobre): resta accesa al primo passaggio, ed è lei che accende le docce. **Indietro:** `muore = false`.

### 11. Si tocca tutto · M · metà nella prima build
- **Vivi, quattordici cose.** *Prima build:* il volantino (tre quarti di giro, stride); la carta, una striscia che viene via per 80 cm; la maniglia di una cabina chiusa, che qualcuno gira dall'altra parte; la paperella; lo specchio; il fischietto: lo suoni, e dalla sala, lontanissimo, un altro risponde. *Dopo:* corrimano, cancelletto, asciugamani dello scaffale (ne togli uno, la pila è di nuovo perfetta), rubinetti (uno è già caldo), lanterna (la fermi con un dito e i pesci si fermano), radio, ricetrasmittente (il tuo respiro torna con mezzo secondo di ritardo), otto armadietti. In uno, ciuffi di lana e briciole di pastello: da lì qualcuno ti ha disegnato (tecnici_tessera, 10).
- **Come.** `Interactable` coi gesti di `mani`: il 13 corto per il volantino, il 17 per la carta, il 16 per lo specchio, l'1 per la paperella; nuovo solo il fischietto alla bocca. `WaterHitbox` su carta, stoffa e vetro. **Costo** nullo. **Rischio** 1. **Prova** `test_tocca.gd`: ognuno risponde entro 2 tick, col suono, e si salva. **Tocca** niente. **Indietro:** uno per uno.

### 12. Nove cartoline, cinque cancelli · S · prima build
Gli interni escono solo se: (1) i nove scatti della tabella passano la regola del punto 3 ai preset alto e basso, con la nave ferma ai due estremi (`Nave.ferma`); (2) posizionamento e varchi sono verdi in ogni stato (cigno, porta aperta, serranda a 1,15); (3) `test_interni` fa tutta la strada nuova, anche ripartendo da ogni checkpoint; (4) 9 ms al massimo ad alto su una scheda media, misurati su un PC vero; (5) un giocatore che non sa niente arriva alla sala in 7-9 minuti (oggi 3-5) e, senza che glielo si chieda, racconta almeno due cose di quelle scritte qui.

## 4. L'idea che nessuno si aspetta: i grandi di asciugamano

Sulle crociere gli steward piegano gli asciugamani a forma di animale e te li lasciano sul letto. Qui gli steward non ci sono più, e qualcuno ha continuato. Ha cominciato coi cigni. Poi, siccome ai bambini mancavano, **ha rifatto i genitori.**

La porta che va contro il mare dà su una cabina con la lampada accesa. La spingi. Letto matrimoniale. Due persone dormono, rimboccate fino al petto, una di fronte all'altra: lui con la camicia a fiori, di spalle a te; lei con le perle e i capelli avvolti nell'asciugamano. Per mezzo secondo sei salvo: ci sono dei grandi. Ti avvicini. Sono asciugamani. Arrotolati, piegati, legati con le cinture degli accappatoi; i capelli di lui sono le frange. Sulle facce, a pastello, due sorrisi disegnati da chi non le ha più viste. In mezzo a loro, dove guardano tutti e due, una conca vuota, piccola, ancora umida. Te ne vai, e sulla porta ti volti: lui ha la testa girata verso di te.

- **Perché è l'idea giusta.** Racconta naufragio, orfani e lei che li cresce, senza una parola e senza un mostro. È gentile, ed è orribile. Ha chi manca al centro. E cresce: il guardiano nel gabbiotto; la figura arancione senza faccia nella biancheria, perché **ne stanno facendo uno anche di te**; più avanti, se gli altri reparti la vogliono, due grandi stesi sui lettini in fondo alla sala, e una platea intera di genitori allo show. I fantocci degli altri reparti sono bambini: questi sono gli unici adulti della nave.
- **Come.** Rotoli di spugna simulati in Blender su un'ossatura di cilindri, niente anatomia; un osso solo, per la testa; facce con `assets_src/scarabocchi/pastello.py`; `PosaAlternativa` per la testa girata. Taglia M, 25 mila triangoli, 8 MB, GPU nulla. **Rischio** 2, di tono: niente corpi, niente ferite, niente che si alzi. **Prova** tre scatti: dalla soglia, a 2,6 m, tre persone su tre dicono «due che dormono»; a 1,5 m, «asciugamani». PROVA_GRANDI **Indietro:** `grandi = false`, il letto resta rifatto e vuoto.
- **La frase per Steam:** «Qualcuno, su questa nave, piega ancora gli asciugamani.»

## Piano d'arredo

| Stanza | Che cosa, dove | Da vicino, a 30 cm |
|---|---|---|
| **Scafo** 0…22 × 0…2,6, h 2,70 | *Sud, nelle nicchie:* oblò 3,1 · 10,6 · 19,4; naspo in cassetta 6,9 (z 0,9-1,5); estintore 9,6 com'è; coibente strappato 5,6 e 13,1; valvole 1,9 e 21; cartellone 14,6 e porta pompe 17-18 sul pannello piatto. *Nord:* cancelletto 6,0-7,6; disegno D1 8,6 com'è; carta a strisce 9,2-12; applique a conchiglia 3,6 spenta e 12,6 che muore; tre unghiate dello squalo 16-17,5 a z 1,7. *A terra:* mucchio 9,7/0,55; cigno 3,4/1,3; cestino e cartello giallo come sono. Tubi, valvole e condotto di oggi restano al soffitto | Le gocce di condensa cambiano strada quando la nave pende |
| **Cabine** −1,7…−0,2 × 0,6…12,9, h 2,25 | Porte ovest y 2,6 · 5,0 · 7,4 (non oltre 10,3: lì c'è il magazzino), est 3,8 · 6,2 · 9,0; si aprono verso l'interno, luce 0,75 × 1,98, rientro 18 cm; scarpe a coppie contro lo stipite, di papà, di mamma, le piccole mancano; carrello della biancheria 0,45 × 0,80 contro ovest a y 11,9; pannelli gonfi a y 6 e 8,5, mai sotto 2,05 | La riga delle mani, e una mano sola, più grande, un po' più su |
| **Cabina** −4,1…−1,9 × 6,6…10,2 | Letto 1,50 × 1,95 con la testata a nord, centro −3,3/9,18; lui dalla parte della porta; comodino e lampada −2,2/10,0; armadio −4,1…−3,2/6,6-7,15; quattro bicchieri sul lavabo −3,95/7,7 | Sul comodino un dentino da latte e una moneta verde di sale |
| **Biancheria** 0…2,8 × 11,4…12,9 | Scaffali a nord, fondi 40 cm, fino a 2,10; fra x 1,2 e 2,2 il tavolo con la figura; corsia libera 1,05 | Le pile hanno tutte la riga azzurra alla stessa altezza |
| **Docce** 3…8,2 × 11,2…14,6 | Porta dalla biancheria a ovest, y 11,7-12,6; tende a y 13,65 sul tubo a z 1,98; vetrocemento a est; secchiello, vassoio, barattolo, tazza e paperella sotto i cinque soffioni | Nei fori dei soffioni crescono i cirripedi |
| **Spogliatoi** 3…11 × 3…11 | Armadietti e Polaroid 2 come sono; lavabo a canale 7,9-10,4/3,00-3,45, z 0,80, specchio sopra; panca est da 4,6 a 7,8; il cartello coi divieti passa sul muro nord | Trentatré targhette a cera: ventisei sbiadite, sei ripassate di fresco, e una nuova: un omino arancione |
| **Stanzino** 11,2…15,2 × 6,2…10,6 | Tutto com'è; lanterna 12,1/6,55 sulla scrivania; tana sotto il piano, tende fino a z 0,74; muro nord 14,9 a z 1,5 libero per il cartello del soccorso (bambini_squalo, 3) | Sei tazze piccole e una grande, capovolta |
| **Gabbiotto** 11…13,2 × 14,6…17,4 | Guardiano seduto 12,2/15,1, il braccio sul banco: fuori dalla linea del getto (y 15,8-16,2) | Al polso ha un orologio, disegnato |

**Appesi alla nave** (`Nave.appendi`, da tre a sei per stanza): *scafo* neon, cancelletto, lampada da cantiere; *cabine* le sei ante; *cabina* l'anta dell'armadio, due accappatoi al gancio; *biancheria* le maniche del giubbotto; *docce* le cinque tende; *spogliatoi* l'anta che batte, il cartello dei divieti; *stanzino* lanterna, spallina dello zaino, fischietti; *lava-piedi* la lampada, finché vive. **Il lampo entra** dai tre oblò, da sotto la porta delle pompe e da sotto la serranda. **Lumini di luce, spenti:** scafo 12,1/2,58 e cabine est, y 10,6, a z 0,35; il primo sta sotto la vecchia linea dell'acqua e ha la cupola piena di sale.

**Regole di posa.** (1) Passo 1,25: le giunture cadono dietro un'ordinata o un montante. (2) Nel ferro tutto sta dentro la nicchia; nella carta niente oltre i 10 cm del corrimano; applique solo sopra 1,80 e al massimo 14 cm. (3) Corsia libera 1,5 m nello scafo e 1,05 nelle cabine, fino a 2,05 d'altezza. (4) Ogni tubo passa l'ordinata con una flangia e finisce in un muro, una valvola o uno scarico. (5) L'acqua comanda: le cose leggere stanno dove il velo le lascia, contro la mastra ovest e gli angoli; le pesanti non si sono mosse. (6) Sotto la vecchia linea niente carta intatta e niente stoffa asciutta. (7) Una cosa bianca per cartolina, una sola; nella biancheria, al contrario, una sola colorata: il giubbotto. (8) Mai due moduli con lo stesso seme nella stessa inquadratura: tre semi per tipo. (9) `posa.py` nel generatore, `Posa` nel gioco, poi il giro dagli occhi.

## 5. Asset nuovi

- **Blender, per via procedurale:** i 18 moduli, cancelletto, vetrocemento, porte di cabina con sei animali d'ottone, tende, lavabo, lanterna, scaffali. **Blender, simulazione di stoffa** (Meshy solo se non convince): cigno, due grandi, guardiano, figura a metà, telo del regalo, cappuccio, tre pieghe, strisce di carta.
- **Texture:** lamiere, ruggine, spugna, moquette e legno da ambientCG e Poly Haven (CC0); il disegno della carta (conchiglie e righe, niente scritte), 33 targhette e le facce con `pastello.py`. **Meshy:** scarpe anni '90 (due paia), naspo, carrello.
- **Suoni,** sintesi del progetto e Kenney: cinque gocce intonate più quella stonata, scrocco di cabina, moquette fradicia, *flop* di stoffa, molla del letto, tende sull'asta, volantino, carta che si strappa, lanterna-carillon, fischietto che risponde, caduta della serranda.

## 6. Che cosa mi serve dagli altri

- **atmosfera:** `Nave` com'è nella sua tabella (0,25; i gradi grossi li fanno i miei guadagni), `spinta()` al volantino, `sfasa()` due volte (la porta storta, l'anta dell'armadietto), un gemito prima di ogni torsione. **apertura:** lo squalo finisce a x 14,5, lascia le unghiate, poi 40 s muti. **luce:** una `SchedaLuce` per ambiente, calde e fredde tarate col 40%, la cottura dei VoxelGI, due lumini spenti.
- **acqua:** il pelo inclinato in un file condiviso, usato da pavimento e muro. **materiali:** gli strati in comune con tecnici e risalita; `superficie` con moquette, ferro e piastrella. **post_camera:** `Lente.torsione`, niente sfocatura lontana, il passaggio da accovacciati.
- **regista:** due minuti in più prima della sala; `PosaAlternativa` e `vista.gd`; gli eventi 1-7 restano suoi e trovano ancora ogni oggetto al suo posto (la grata si sposta di un metro). Le ciabattine che si girano (evento 20) restano alle rapide: qui le scarpe stanno ferme.
- **bambini_squalo:** le mani col pastello, il cubo dietro la tenda, il cappuccio seduto. **mani:** volantino, passata sul vetro, fiocco, mano sul bordo della serranda. **meccaniche:** la medusina, `Lavabile`. **audio:** due riverberi opposti e il coraggio di tacere. **interfaccia:** il disegno «abbassati» davanti alla serranda.
- **racconto:** il sì ai grandi di asciugamano e alle ventisei targhette sbiadite, e che nessuno dica mai chi piega. **zone, show, menu:** se il motivo piace, un grande per zona, mai di più. **tecnica:** lo scarico alla serranda, la scala delle pompe ai tecnici, i checkpoint rinumerati.

## 7. Trappole

- Inclinare davvero la geometria o la gravità del giocatore. Si muove solo quello che pende, scorre o sbatte.
- Due idee nella stessa stanza. Se due eventi si incontrano, il secondo salta.
- Far muovere la stoffa sotto gli occhi, farla alzare, farla inseguire. Muore subito.
- Mostrare chi piega. Mai, nemmeno le mani.
- Riempire il pavimento di roba per farlo sembrare ricco: è il posto dell'acqua.
- Rimettere rosso dove è buio. Il buio si apre con un controluce, un riflesso o una cosa bianca.
- Il rosa qui: solo sotto la porta tagliafuoco. La sua lezione è nella sala pompe.
- Numeri sulle porte, parole sulla carta da parati, nomi sulle targhette.
- Lasciare acceso il `SubViewport` dello specchio, o tenere gli interni in memoria «per sicurezza» dopo la serranda.
