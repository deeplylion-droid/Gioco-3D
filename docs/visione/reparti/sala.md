# La sala principale, prima e dopo il blackout

Reparto `sala`, 24 dicembre 2026, sulla 0.6.1. Coordinate di Godot in metri: x est, y alto, z sud. Percorsi relativi a `godot/`. **(M)** misurato sugli scatti o letto nel codice; **(P)** provato oggi in Godot 4.7.2 con una sala di volumi grigi a misure vere; **(S)** stima, RTX 3060 a 1080p, preset alto. Taglie: S un file, M uno script e pochi modelli, L una squadra per una settimana. Prova, shader e scatti: `/tmp/claude-0/s/039842774802/scratchpad/sala/prova/` (`out1/`, `out2/`) e `sala/iride/`, da copiare in `tools/sala/` il primo giorno. Scritto dopo aver letto i venticinque reparti già consegnati: dove una cosa è loro, si cita e basta.

## 1. Diagnosi

1. **Entri e il pavimento non c'è.** La luna cade quasi a piombo: 73°, direzione 0,25 · −1 · 0,18, energia 0,3 (`look_sala.gd:25` e `:532`). La sua pozza finisce a z 10,1, sul bordo della vasca di lei. Dalla soglia accende **il 7% del pavimento che si vede**, e la testa di lei è in ombra (M, calcolato). Il pavimento è un terzo dello schermo: la prima immagine della stanza più grande del gioco è un rettangolo nero.
2. **Metà è nera, il resto è dello stesso blu.** 46 viste (M): il 50% dei punti sotto 12 su 255, la mediana a 14, i mezzi toni a 4 · 5 · 18. Quel blu non è una luce, lo dipinge la correzione colore: un grigio 10 esce 0 · 5 · 12 (`impostazioni_grafiche.gd:592`).
3. **Dopo 14 metri finisce il mondo.** Fuoco fisso (`:506`) in una sala lunga 44: cupola, torretta dei bambini e acquari sono macchie.
4. **Fra il pavimento e la cupola non c'è niente.** Undici metri vuoti. Torre e scivoli sono usciti il 16 ottobre e nessuno ha preso il loro posto. L'immagine più bella che questa stanza abbia mai avuto è del giorno prima: `docs/report/render_grafica/sala_reale/dopo_lampo_ingresso.jpg`.
5. **Una collana di puntini.** 29 neon e 20 rosse, tutti sui muri, uno ogni quattro metri, circa 27 con l'ombra. Nessuno conta più degli altri, quindi l'occhio non sa dove andare.
6. **Per terra c'è una discarica, non una festa finita male.** 696 cose (M): 176 fogli, 167 piastrelle rotte, 113 macchie, 30 vetri. Riempiono. Non raccontano.
7. **Dopo il blackout è la stessa stanza con meno lampadine.** Nel blackout vero (collaudo 0.4.0, `buio_giro_occhi.jpg`) il 64% sta sotto 12, la scia è un nastro fucsia, l'acqua una lastra. Nei fotogrammi col lampo si scende al 35%, e di colpo è bellissima. Gli scatti «risolta buio» di oggi non mostrano il blackout: differiscono di 2 punti su 255 dalla sala accesa (M, 16 coppie). Quella stanza al buio nessuno l'ha ancora guardata.
8. **Lei cambia vasca per magia.** Si spegne in una e si riaccende nell'altra (`lei_sala_al_buio.gd:338`). Nell'unico momento in cui potresti vederla passare, sparisce: è la cosa che `ricerca` (1.1, punto 8) chiama «da due soldi».
9. **La piscina non può riflettere la cupola.** La sua sonda è centrata a z +4, ma la piscina va da −13 a 5: il segno è sbagliato. E senza `max_distance` vede solo 2,8 m sopra di sé (M, `look_sala.gd:624-633`). Ventisei metri di vetro in tempesta, e l'acqua sotto è nera.
10. **È più grande della scheda dell'autore.** 4.062 MB di memoria video (CI, `tecnica`), su una scheda che ne ha quattromila. E pesa dove non si vede: una paperella ha 12.532 triangoli, e sono diciannove (M).

**Funziona e non si tocca:** il suo viso sotto l'unica lampada calda; la cupola con le otto lastre rotte; i lampi; il fischio; la fossa coi suoi tempi; colori e dosi degli acquari; i teli.

## 2. La visione

> Passi sotto la saracinesca in ginocchio. La prima cosa che vedi è un palmo d'acqua nera, e dentro l'acqua, capovolta, una cupola. Alzi la testa. Lampo: palme di plastica, uno scivolo spezzato che attraversa il cielo, e in mezzo una ragazza sul bordo della sua vasca, sotto l'unica lampada accesa. Guarda la porta.
>
> Un'ora dopo torni. Le luci sono morte. E qualcuno ha messo in ordine.
> Poi la cupola si accende. Rosa, costola per costola, da sola. Si spegne. Si riaccende. Respira.
> Non sei in una sala. Sei dentro la sua campana.

| Un posto, due corpi | Prima, minuti 7-16: un parco che finge di dormire | Dopo, minuti 78-85: dentro di lei |
|---|---|---|
| Cupola | la luna va e viene, azzurra, ogni sei secondi e mezzo | va e viene allo stesso passo, ed è rosa |
| Scivoli | due sagome asciutte, nere su nero | ci scorre l'acqua, e lei ci gioca |
| Piscina | la vuoti tu, ci cammini dentro | piena fino all'orlo, uno specchio |
| Le cose per terra | buttate ovunque | nemmeno un foglio: ha riordinato |
| La palma caduta | di traverso sulla piscina | di nuovo in piedi, nel suo vaso |
| La porta da cui sei entrato | si è chiusa alle tue spalle | sette sdrai accatastati, un cordone, un fiocco |
| Lampade della nave | un lampione caldo, quattro neon, cinque rosse | otto rosse a trenta centimetri da terra (`luce`) |
| Suono | pioggia enorme, neon che ronzano | nessun ronzio; acqua che scorre dove prima non c'era |

**Tre cose da raccontare a un amico,** oltre alla traversata di `apertura`: lei che scende dallo scivolo; la stanza in ordine; la cupola, alla fine.

**Gli assi.** *Verticale:* l'oculo, la colonna di pioggia di (1; 5,6), che dalla porta cade proprio dietro la sua testa, l'acqua. *Diagonale:* lo scivolo rosso, dal muro della torre alla vasca d'arrivo; dalla porta sta fra 5 e 18° sull'orizzonte, sotto la cupola e sopra di lei (M): una cornice, non un tappo. *Orizzontale:* quattro neon in fondo, a 43 metri, e il filo della piscina. *La strada:* prima è calda (lampione, festone giallo, anello ambra della botola); dopo è rosa, e due linee convergono sulla fossa, la scia a terra e lo scivolo turchese in alto.

| Cartolina | Da → verso (campo 62°) | Vicino · in mezzo · lontano | Il fuoco |
|---|---|---|---|
| 1 La soglia, lampo | (0; 1,6; 19,0) → (0; 3,0; 0) | ragnatela d'ombre sull'acqua · lei · scivolo, cupola, neon | il suo occhio, sotto l'arco |
| 2 Dal fondo | (0,6; −0,65; −2,0) → (−1,5; 3,2; 10) | anello ambra · filo della piscina · la sua testa, le mani | lei che ti guarda da sopra: si è girata (`regista`, colpo 2) |
| 3 Lo scivolo | (−15,0; 1,6; 18,2) → (−5,5; 3,6; 0) | giocattoli grandi in fila · palma · luce nel tubo | l'ombra dentro la plastica |
| 4 Il faro | (−19,2; 1,05; 9,2) → (−16,2; 1,15; 5,1) | la paperella nera · il fascio · l'occhio | il bordo della paperella: di là c'è lei |
| 5 La fossa | (−17,8; 1,6; −0,6) → (−13,4; 2,6; −8,5) | scia · bocca del tubo · fossa | l'acqua che cade accesa |
| 6 Le vetrate | (3,0; 1,6; −13,8) → (14,5; 2,8; −19,5) | macchie di colore per terra · cilindri · portone | la sagoma contro il giallo |

| Quando | Dove | Il punto focale | La scoperta |
|---|---|---|---|
| 0-13 s | soglia | l'acqua, poi il lampo, poi lei, che guarda in su | intervento 3 |
| 19-40 s | dove sei | la cupola | **la traversata** (`apertura`, 3.1): il mare copre il vetro, e nel mare passa lei |
| 1 min | porta → sua vasca | l'occhio sotto la lampada | la lampada pende con la nave; il suo sguardo no, è in ritardo di due secondi (`jilly_mente`) |
| 3 min | → torretta dei bambini | il festone giallo | il disegno alla ringhiera; di spalle, il pesce al neon nuota capovolto nell'acqua |
| 5 min | → spiaggia, fondo | la palma caduta, poi l'anello ambra | l'ombra dei nove nastri sul fondo (`atmosfera`); si è girata |
| 9 min | botola | lei sul bordo, lassù | l'ultima occhiata è sua |
| **dopo**, 0 s | serranda | una schiena che pettina, unica cosa accesa | la pettinata |
| +4 s | corridoio ovest | lo scivolo si accende | nella sua luce, i giocattoli grandi in fila |
| +9 s | | l'oculo | **la cupola fa il primo respiro** (sezione 4); nascondino, circa 40 s (`jilly_mente`, 4) |
| +55 s | ultimo riparo | la luce che ti passa sulla testa | adesso è davanti |
| +60 s | fossa | lei | il mare trattiene il fiato, o il regalo |
| +2 min | spiaggia | due colori in fondo al nero | la stanza in ordine; le vetrate |
| +7 min | portone | la tua ombra sul portone | i giocattoli guardano in su. Guardi anche tu |

## 3. Interventi, in ordine di importanza

### 1. La luna dalla parte giusta, e via il velo · S · prima build
- **Vivi.** Un passo dentro, e il pavimento c'è: acqua nera, e sopra la ragnatela della cupola che ti arriva alle scarpe. Ogni sei secondi e mezzo una nuvola si apre, la ragnatela si accende, cammina di due metri, ti passa sulle mani, muore. Lei ha un filo azzurro sui capelli. In fondo, a quaranta metri, la torretta dei bambini: piccola, grigia, nitida.
- **Come.** Una rotazione, `look_sala.gd:532`: da 0,25 · −1 · 0,18 a **0,12 · −1 · 0,80**, cioè da nord e a 51°. La pozza passa da z −15,9…10,1 a −8,8…17,2 (M): dalla soglia il pavimento in luce sale **dal 7 al 92%**, lei è dentro, e chi entra ha tutto in controluce. È la direzione di base della direzionale unica di `luce`; il suo «respiro» nella sala va da 0,3 a 1,5, tre secondi e mezzo di luce su sei e mezzo: **sei battiti di `lei_battito` a riposo, non il rollio della nave**. Per la regola di `atmosfera` l'unisono è la nave e lo sfasamento è lei: chi guarda bene ha l'indizio un'ora prima. Fuoco lontano spento in gioco e LUT nuova (`post_camera`, 3.1). `FOG_MODE_DEPTH` da 9 a 46 m, curva 1,1, densità 0,72, colore 0,040 · 0,052 · 0,060: ogni piano un gradino più chiaro di quello davanti, ed è questo che fa le sagome. Nebbia viola nella sala solo dopo il blackout. Lo stesso giorno, la sonda della piscina al suo posto: z −4 e `max_distance` 60. **(P)** Stessa inquadratura, stessi volumi grigi, meno lampade di oggi (`out2/1_soglia__oggi_accese.png` e `__nuovo_accese.png`): pixel sotto 4 su 100 dal 63 al 20%, mediana da 1,8 a 11, strada da 0,5 a 12.
- **Costo** zero: l'ombra della luna si paga già. **Rischio** 1. **Prova** il conto del pavimento (`sala/iride/luna.py`) diventa un test; le stesse 46 viste: classe L di `luce`, blu su rosso nei mezzi toni da 4,5 a meno di 1,8. **Tocca** fuoco e «Notte fredda» (15 ottobre), nebbia viola dall'inizio (29 ottobre). **Indietro** `regia_061 = true`.

### 2. Due scivoli nel cielo, cinque palme · M · prima build
- **Vivi.** Un lampo, e sopra la testa di lei passa uno scivolo: rosso, largo quanto un uomo è alto. Attraversa tutta la stanza e finisce spezzato nel vuoto, coi ferri storti. C'era anche prima, nero su nero. La pioggia ci tamburella sopra.
- **Come.** `tools/blender/sala_vene.py` (nuovo) riusa `percorsi_scivoli()`, `campiona()` e `controlla_scivoli()`, che in `ambiente_sala.py` ci sono ancora e non chiama più nessuno. **Rosso**, Ø 1,72, 38,3 m: (20; 8,6; −8) (15; 8,5; −8,4) (10; 8,2; −6,4) (5,6; 7,7; −1,8) (1,6; 7,1; 1,9) (−3,4; 6,4; 3,3) (−7,8; 5,5; 2,7) (−10,9; 4,5; 1,0) (−12,6; 3,5; −0,4), bocca spezzata sopra la vasca d'arrivo. **Turchese**, Ø 1,24, 20 m: (−20; 8,9; 10,8) (−18,2; 8,6; 9,6) (−17,2; 7,9; 6,5) (−17; 7,1; 2,5) (−17; 6,2; −1,2) (−16,6; 5,4; −4) (−15,7; 4,6; −5,6) (−14,7; 3,9; −6,6), bocca sopra la fossa. Flange ai muri, tiranti alle travi (y 10,94) e all'anello della cupola (r 12,9), un mozzicone dall'altra parte, nella torre. Pelle: la `vetroresina.gdshader` di `torre_inseguimento`.
- **Controllato con uno script (M):** sempre in discesa, da 1 a 27°; niente sotto 3,35 m sopra dove si cammina; nessuna compenetrazione (0,67 m dalla condotta ovest, 1,42 dalle travi, 1,50 da lei quando esce dalla fossa). La colonna di pioggia di (−6,8; 3,2) (`atmosfera`, 3.5) cade proprio sul rosso: si ferma lì, è un tamburo, e gocciola dalla bocca.
- **Palme.** `palma_finta.glb`, già nel pacchetto, da 28.407 a 6.000 triangoli, ×1,25, in una `MultiMesh`: (−8,2; −13,4) (8,6; −13,6) (13,6; 10) (−4,6; 16,6); la quinta è caduta di traverso sul bordo est della piscina, (7,2; −9). Pendono con `Nave` nel vertex shader.
- **Costo** 9 mila triangoli di tubi e 30 mila di palme, nessuna texture nuova, 0,3 ms (S). **Rischio** 2. **Prova** cartolina 1 con e senza lampo (P); posizionamento; varchi. **Tocca** «torre e scivoli fuori dalla sala» (16 ottobre): tornano due tubi soli, in alto, senza scale e senza ritorni sui propri passi. **Indietro** `vene = false`.

### 3. La soglia: tredici secondi · S · prima build
- **Vivi.** *0,0* la saracinesca cade alle tue spalle (`interni`, 9); sei ancora piegato, gli occhi a novanta centimetri da terra. *0,25* l'eco del colpo torna dal muro in fondo: è così che capisci quanto è grande. *2,0* lampo da nord: lo vedi prima nell'acqua, sotto di te, poi alzi la testa. *3,2* il tuono fa suonare seicento metri quadri di vetro; teli, palme e lampada si muovono insieme. *4,5* i quattro neon in fondo provano ad accendersi; il terzo non ce la fa. *7,0* il lampione ronza, tenta tre volte, e le accende il viso. Poi sei secondi senza un suono (`regista`), e la traversata (`apertura`).
- **Come.** `scripts/game/soglia_sala.gd`: una `Area3D` e sette tempi. `Nave.fulmine(1.4, 0.4)` con direzione scritta, da nord a 47°: così la ragnatela arriva a z 18,7, a un palmo dalle tue scarpe (M); più alto, no. Davanti alla soglia una pozza vera, 4 × 3 m, dove la sonda specchia la cupola. Si conta da quando ti rialzi. Nelle ripartenze e da F9 si salta.
- **Costo** zero. **Rischio** 1. **Prova** foglio di sette fotogrammi. **Tocca** il lampione che si accende quando ti avvicini (`_on_lamp_trigger`): resta come riserva per chi corre. **Indietro** `soglia = false`.

### 4. La campana · M · prima build
È la sezione 4. Apre la seconda ondata e usa la luce della 1.

### 5. Arriva dallo scivolo · M · prima build
- **Vivi.** Laggiù, alla fossa, lei si copre l'occhio e scivola sotto. Buio. Due secondi. *Toc*, in alto a destra: si accende il primo anello dello scivolo rosso. La luce parte. Trentotto metri in cinque secondi, sopra la piscina e verso di te, e dentro la plastica una cosa lunga e scura, a braccia avanti, come i bambini. Le ombre delle palme e dei giocattoli girano per tutta la stanza. In fondo allo scivolo mancano tre metri. Cade. L'acqua ti arriva alle scarpe. Due note, basse, che salgono: ride. *Non è venuta a prenderti. È venuta a giocare.*
- **Dopo il nascondino** il rosa si spegne nella vasca. Si riaccende dietro di te, nel muro, a nove metri d'altezza, e ti passa sopra la testa nel tubo turchese: quattro secondi, la tua ombra ti gira intorno ai piedi. Adesso è davanti.
- **Se spari a un tubo**, *bum*. Due secondi, e da dentro rispondono: *bum, bum*.
- **Come.** Il motore c'è già: `AcquaDiLei.percorri(punti, 8.0, null, 0.0)` coi punti del rosso, poi il giro di sempre; `percorri(punti, 5.0, fossa)` coi punti del turchese, che finisce da solo con l'uscita e l'avviso di 3,5 s. Il canto sale da sé: la distanza si misura in pianta, quindi sopra la tua testa è al massimo. I tubi pieni d'acqua entrano in `acque_extra` come scatole: sono acqua vera, quindi il rosa non mente. La luce è la sua sola, con l'ombra (`luce`, 5), un metro sotto l'asse del tubo, energia fra 4 e 6; mentre passa, la cupola è spenta. Sagoma e alone nella plastica: `lei_s` della `vetroresina`. Tonfo: `SchizzoTuffo.schizza(pelo, 1.6)`. Sparisce il «passa sotto il pavimento». Regole della fossa, avviso e soglie di `LeiSbuca` non cambiano.
- **Costo** 0,4 ms per nove secondi (S). **Rischio** 3: si deve capire che è lei senza vederla mai intera. **Prova** `test_scivolo_lei.gd` (tempi; luce mai fuori dall'acqua o dai tubi), cartolina 3 (P, `out2/4_serranda__scivolo.png`: si legge, ma lì la luce era a 16, troppa). **Tocca** il giro del 15 novembre e «luce accesa solo in acqua». **Indietro** `scivolo = false`.

### 6. Ha riordinato · S · prima build
- **Vivi.** C'è qualcosa che non va, e non è il buio. Per terra non c'è più un foglio. Stanno tutti in una pila sola, pareggiata, con sopra una paperella perché non volino. La palma caduta è in piedi. Gli sdrai non ci sono: sono tutti contro la porta da cui eri entrato, uno sull'altro, legati col cordone di velluto. Il cordone finisce in un fiocco.
- **Come.** `scripts/game/ordine.gd`, una volta sola, al blackout, quando sei già di sotto: spegne i 343 pezzi di carta e piastrella e i 30 vetri, sposta sette sdrai a (0; 19,3), davanti alla saracinesca che `interni` (9) ha chiuso, mostra pila, fiocco e palma dritta, già posati e controllati. L'ottavo sdraio resta al suo posto, con sopra uno dei grandi di asciugamano di `interni`, di spalle. I giocattoli in fila sono di `jilly_mente`; davanti a tutti ci sono i tre che avevi messo a posto tu sul fondo della piscina, ancora bagnati. Già nel primo atto le cartacce scendono da 343 a 170.
- **Costo** meno di oggi. **Rischio** 1. **Prova** posizionamento nello stato nuovo; due scatti identici, prima e dopo. **Tocca** posto di sdrai, giocattoli e detriti. **Indietro** `ordine = false`.

### 7. Cinque isole, e il pesce che muore per ultimo · S (dentro l'intervento 3 di `luce`) · prima build
- **Vivi.** In fondo alla sala, sopra l'acqua, un pesce rosa al neon nuota sul posto: coda su, coda giù, *bzz*. Un pezzo di pinna non si accende più. È lui che ti porta verso la spiaggia, a testa in giù nel riflesso. Quando arriva il blackout tutto si spegne di colpo, tranne lui: ci mette tre secondi.
- **Come.** Il conto è di `luce`: 26 luci nel rimbalzo, 6 con l'ombra. Restano vivi quattro neon, quelli che fanno l'orizzonte (`_18`, `_20`, `_25`, `_27`), e cinque rosse, una per uscita (`_39` porta, `_48` serranda, `_34` fossa, `_36` parete di fondo, `_45` portone). Il lampione esce dal taglio al 40%: è la protagonista. Il pesce (`luce_insegna_rosa` e il suo tubo) ha due code che si alternano ogni 0,7 s, un tratto morto, e uno sfarfallio che cresce dopo ogni tuono.
- **Costo** da circa 27 ombre a 6, −0,6 ms (S). **Rischio** 2: è la stanza che l'autore conosce meglio. **Prova** cartolina 1 in miniatura grigia: si contano cinque isole. **Tocca** neon e rosse di ottobre, lampione al 40%. **Indietro** `regia_061 = true`.
- **Tolto da me:** i tubi spenti che si accendevano di rosa al suo passaggio. Era il quinto segnale per dire dov'è lei, e `ricerca` ne ha contati tredici. Nel buio della sala il mondo ne dà uno solo, la cupola; uno l'orecchio, il canto; uno addosso, la lanterna.

### 8. La piscina che hai vuotato è piena · M · dopo
- **Vivi.** L'avevi vuotata tu. Ci avevi camminato. Adesso è piena fino all'orlo, nera, e pende con la nave. Ogni dieci secondi una cresta parte dal muro, attraversa il buio e si rompe davanti ai tuoi piedi (`acqua`, 3.5). Ti affacci. Sotto di te, capovolta, c'è la cupola accesa. Respira sopra e respira sotto. Qualcosa passa fra te e il riflesso.
- **Come.** Si riusa `Piscina/AcquaPozza`, nessuna massa d'acqua nuova: 14 × 18 m, livello −0,14, stile scuro. Lo specchio è la cubemap dell'acqua, ricatturata a cupola accesa e con `env_intensity` che segue il respiro, più la sonda corretta dell'intervento 1: niente riflesso planare. Conti fatti (P, `sala/iride/specchio.png`): dalla riva, guardando giù, la cupola prende un terzo dell'acqua, ma a quell'angolo il pelo riflette solo il 2%. Quindi `env_intensity` a 3 durante il respiro, se no resta un'ombra. La pendenza è di `atmosfera` (3.4) e la cresta di `acqua`: a piscina piena ha diciotto metri davanti, non nove. Dopo la fossa `percorri` le fa attraversare la piscina una volta, piano, dalla spiaggia al centro, poi si spegne. La Polaroid 5 non presa la trovi sull'orlo, asciutta, a (1,2; 0,02; −13,6): l'ha ripescata lei.
- **Costo** 0,2 ms (S). **Rischio** 3: chi ci cade cammina sul fondo (`player.gd:502`); serve l'uscita dalla spiaggia e, finché c'è lei, l'acqua è sua. **Prova** cartolina dalla riva: i costoloni si contano nell'acqua; `test_enigma_giocattoli`; varchi. **Tocca** «piscina vuota dopo l'enigma». **Indietro** `piena = false`.

### 9. Tre vetrate · M · la luce nella prima build, il resto dopo
- **Vivi.** Dopo la fossa cammini verso due colori, come in chiesa. Giallo a destra, blu a sinistra, e sul pavimento bagnato due macchie con le onde dentro, che ti arrivano alle scarpe. Contro il giallo, nera e nitida, la testa quadrata di un bambino di spalle. Attacchi la pompa, e la macchia per terra si ritira e ti sale nella tanica.
- **Come.** Oggi il cilindro blu è una tinta piatta, 1 · 45 · 132, e il bambino è nero su nero (M, `ricerca` 1.3): gli manca solo il controluce. `acquario_vivo.gdshader`: colore che si scurisce con lo spessore, tre strati di bolle, una cosa che affonda piano, e la lente del colpo 9 di `regista`. Luce: due spot con la sagoma delle caustiche, (16,9; 4,2; −21) → (14,6; 0; −15,5) e (5,7; 4,2; −21) → (5,2; 0; −15,2), energia legata al livello che resta.
- **Costo** 0,5 ms (S). **Rischio** 2. **Prova** cartolina 6 a tre livelli. **Tocca** niente: colori, dosi e forme restano. **Indietro** i materiali di oggi.

### 10. La dieta: la sala non cresce di un mega · M · prima build

| Esce | Quanto | Chi |
|---|---|---|
| griglia del rimbalzo da 256 a 128, atlante delle sonde da 64 a 16 posti | circa 400 e 360 MB | `tecnica`, 3.1 |
| interni, alla saracinesca | fino a 260 MB di texture (peso nel pacchetto; in memoria da misurare) | `interni`, 9 |
| raccordo e arredo | 2,48 milioni di triangoli, circa 110 MB | `tecnici_tessera` |
| texture doppie della sala (176 immagini, 101 diverse) | almeno 60 MB | `materiali`, 3.11 |
| giocattoli e sdrai rifatti leggeri: paperella da 12.532 a 3.000, sdraio da 14.070 a 5.000, orsacchiotto da 15.896 a 5.000 | da 597 a circa 180 mila triangoli | `sala` |
| luci e ombre | da 67 a 26, da 27 a 6 | `luce`, `sala` |
| **Entra** | 9 mila triangoli di scivoli, 30 mila di palme, sette giocattoli grandi con le mesh leggere, due shader; nessuna texture nuova: meno di 10 MB | `sala`, `jilly_mente` |

- **Bersaglio** (di `tecnica`): da 4.062 a 2.730 MB ad alto, 13 ms, 1.500 disegni, 2,2 milioni di triangoli in vista. **Regola:** ogni aggiunta entra nello stesso commit di quello che toglie. **Come.** Le mesh leggere si sostituiscono a runtime come fa `PosterRovinati`: il GLB della sala lo usa anche lo spot, e non si apre. **Rischio** 2. **Prova** `tests/misura_sala_contenuto.gd` prima e dopo; `test_memoria_morti`. **Tocca** niente di visibile a due metri. **Indietro** una mesh alla volta.

### 11. Il banco delle cartoline · S · prima build, prima di tutto il resto
- Le sei cartoline in `cartoline.json` di `luce`, per cinque stati: viva, lampo, respiro, faro, occhio. Col blackout vero: `Vasca`, `LuciRisveglio`, `RitornoAlBuio` e nebbia in scena, a pezzi entro 22 m come dice CLAUDE.md, `Nave.ferma(t)`. Classi di `luce`: L viva, B al buio. **Costo** 30 scatti, circa nove minuti. **Prova** è lui la prova di tutti gli altri.

**Biglietto d'ingresso** (`ricerca`, 3.2). *Prima ondata,* quella che si incontra entro il minuto 16: 11, 1, 10, 2, 3, 7. Fanno diventare sì le domande 1, 2, 3 e 26 della griglia. *Seconda ondata,* la sala al buio: 4, 5, 6. Parte solo quando la prima ha i suoi sì, e risponde alla 8 (in due secondi, muta: calma, c'è, arriva), alla 12 (prima un gesto gentile) e alla 20 (mai due volte lo stesso spavento). *Dopo:* 8 e 9. Se c'è posto per tre cose sole: 1, 4, 5. Tutto arriva come innesti in `res://innesti/sala/` (`tecnica`, 3.2): da F9 ogni pezzo si spegne e si riaccende da solo.

## 4. L'idea che nessuno si aspetta: la cupola respira. Poi ti guarda

**Respira.** Lei cade nella vasca, e a diciotto metri d'altezza si accende un punto rosa. Scende nei costoloni, trentadue fili di luce, fino al bordo: un secondo e otto. La sala si riempie di rosa, le ombre ti attraversano le mani. Poi la luce si ritira e torna il nero. E ricomincia. Non è un effetto: **è l'unico interruttore della stanza, e ce l'ha lei.**
- **Testa sotto, cupola accesa.** Vedi tutto: la strada, il prossimo riparo. I costoloni dalla sua parte sono più forti degli altri, e ti dicono da che lato uscirà. Cammina piano: ti sente.
- **Mezzo secondo prima che esca, tutto si spegne**, insieme allo specchio dell'acqua. Resta il faro del suo occhio. Stai in ombra.
- Il nascondino di `jilly_mente` si spiega da solo, senza un disegno: la luce della stanza *è* la regola. Quando esce alla fossa la cupola resta accesa a metà e smette di respirare, per tutto il fiato trattenuto del mare. Poi un'ultima espirazione, otto secondi, dal bordo al centro. Buio, e solo temporale.

**Ti guarda.** Quattro minuti dopo hai aperto il portone, le lampadine sono calde, hai finito. La tua ombra compare sul portone. Rosa, enorme. Ti volti. La sala è in ordine, e i giocattoli in fila hanno tutti il naso in su. Guardi dove guardano loro. In alto non c'è più una cupola: c'è un'**iride**. Larga ventisei metri, i costoloni sono le fibre, l'oculo nero è la pupilla. L'avevi sopra la testa dal primo minuto. La pupilla si stringe, si sposta, ti trova. Giù nella piscina la lucina di lei si spegne di colpo: **si è nascosta anche lei**. Poi l'occhio si chiude, piano, come fanno i gatti quando ti vogliono bene. Per ultimo resta uno spicchio, una mezzaluna rosa larga venti metri, la stessa del sorriso dello spot. Nero. Dietro di te, la torre.

- **Perché è giusta.** L'unica cosa che tutti ricordano di lei è l'occhio. Non serve un modello, non serve un salto sulla sedia: serve accorgersene. E si paga da sola, perché quella cupola il giocatore l'ha già guardata venti volte.
- **Di chi è.** Il respiro era di lei. L'occhio, forse no. È l'anello di mezzo di una catena che tre reparti hanno scritto senza saperlo: minuto 9, qualcosa di più largo della cupola ci passa sopra (`apertura`); minuto 85, ci guarda dentro; minuto 102, lei si mette in mezzo (`tunnel_finale`, 4). Stessa iride, un include solo. **Perché regga, gli altri due occhi giganti vanno tolti:** quello nel mare, tre minuti dopo (`torre_inseguimento`, 4), e quello nella lente, un minuto prima (`regista`, colpo 9), che può fermarsi alla sala capovolta col puntino rosa. Quattro occhi in venti minuti sono un'abitudine; due, a diciassette minuti di distanza, sono una scoperta.
- **Come.** Due `ShaderMaterial` al posto dei materiali di `sala_cupola_ferro` e `sala_cupola_vetro`, nessuna mesh nuova: tutto è calcolato dalla posizione nel mondo. **Un vetro solo per tre scene:** `cupola_campana.gdshader` di `apertura` ha già mare, campana e occhio; io ci aggiungo il lato di lei e le palpebre, e il ferro si spegne dentro la pupilla (nella loro prova l'anello dell'oculo si vede ancora). Li muove `scripts/game/campana.gd`, che legge fase, `punto_luce` e `vicinanza` da `Lei` di `jilly_mente` (oggi `AcquaDiLei`). Il motivo nel mondo: le radici di `materiali` (3.5) salgono dalla vasca lungo gli scivoli, e lungo ogni costolone c'è la canalina della condensa. Adesso ci corre la sua acqua.
```glsl
vec2 q = wp.xz - vec2(0.0, -5.0);  float r = length(q) / 13.0;                    // 0 oculo, 1 bordo
float d = abs(fract(atan(q.y, q.x) * 32.0 / TAU + 0.5) - 0.5) / 32.0 * TAU * r * 13.0; // metri dal costolone
float onda = exp(-pow((fract(battito - r * 0.55) - 0.5) * 5.0, 2.0));              // la luce che scende
float verso = pow(max(dot(normalize(q), normalize(punto - centro)), 0.0), 10.0);   // più forte dalla sua parte
EMISSION = rosa * dentro * mix(1.0, 0.18 + 2.6 * verso, attenta) * (0.22 + 0.95 * onda) * costolone * energia;
```
- **L'iride** è lo stesso shader con altri numeri: fibre al posto delle vene, pupilla da 4,4 a 3,2 m di raggio, che si sposta verso di te al massimo di 1,8: così l'oculo ci resta sempre dentro, se no le pupille sono due (è successo in `out2/9_portone__occhio.png`). Le palpebre si chiudono lungo la linea fra te e il centro, se no si chiude storta. **(P) sul modello vero**, da `apertura`: `/tmp/claude-0/s/039842774802/scratchpad/apertura_proto_foglio3.jpg`, campana, occhio, occhio da sotto. **(P) dal portone**, pixel per pixel con la formula: `/tmp/claude-0/s/039842774802/scratchpad/sala/iride/sequenza_portone.png`. Il primo fotogramma è una cupola, il secondo un occhio, il quinto un sorriso. Io lo voglio senza il bianco attorno: tutta la cupola è iride.
- **La luce sul pavimento** è la stessa direzionale della luna, che diventa rosa per la durata del respiro: nessuna luce in più, e la ragnatela è già calcolata. Al portone gira per tre secondi verso est, a 32°: passa dal foro della cupola e arriva proprio lì (M), con la tua ombra (il corpo d'ombra di `luce`). Chi non si volta la vede lo stesso, piccola, nel pavimento bagnato.
- **I tempi.** A riposo un respiro ogni sei battiti, 6,5 s; nel nascondino dura quanto lei sta sotto, 2,4-3,2 s. Mai più di un respiro ogni 2,4 s, mai lampi: va bene anche con «riduci lampi». L'occhio: 0,8 s si apre, 1,2 ti trova, 1,6 si chiude, una volta sola per partita.
- **Il suono.** Vetro strofinato, come un dito sull'orlo di un bicchiere: la prima nota della sigla. All'occhio, niente.
- **Costo** 0,2 ms (S); a preset basso resta tutto, perché è un materiale. **Taglia** M. **Rischio** 3: può sembrare una discoteca. Fibre irregolari, bordo sporco, niente alone, energia mai oltre il rosa pieno; e a tre persone una domanda sola: «che cos'è?». **Prova** (P) la campana dalla serranda, `out2/4_serranda__respiro.png`: mediana 6,6, P95 33, 41% sotto 4, cioè classe B di `luce` tranne la strada; `test_campana.gd`: mai accesa prima del blackout, spenta mezzo secondo prima di ogni uscita, morta dopo l'occhio. **Tocca** niente di approvato: la cupola resta quella, col suo vetro e le lastre rotte. **Indietro** `campana = false`.
- **La frase per Steam:** «Hai guardato in alto tutto il tempo. Qualcosa guardava in basso.»

## 5. Asset nuovi
- **Blender:** `sala_vene.glb` (due scivoli, tiranti, flange, bocche spezzate) dagli script che ci sono; palma leggera e vaso; fiocco e cordone dai paletti di oggi; pila di fogli; paperella, sdraio, pallone, ciambella e orsacchiotto leggeri con le normali cotte da quelli di oggi.
- **Shader:** costoloni e palpebre della cupola (scritti e provati), `acquario_vivo`. Presi dagli altri: `cupola_campana`, `vetroresina`, `pioggia_buco`, `oblo_mare`.
- **Suoni,** sintesi del progetto e Kenney CC0: plastica che flette al passaggio, corpo che striscia, tonfo da tre metri, due note di risata, vetro strofinato, eco della sala, il pesce che muore, colpi dentro il tubo. **Meshy:** niente.

## 6. Cosa mi serve dagli altri reparti
- **apertura:** lo shader della cupola in comune; la traversata parte finiti i sei secondi di silenzio; la statua torna a guardare la porta. La cupola rosa è l'eco della sua: stesso vetro strofinato.
- **luce:** la direzione e il passo della direzionale nella sala; il rosa della sala al buio sale da 15 a circa 30 di media, e resta classe B: il bianco è solo del tunnel. **atmosfera:** la colonna di (−6,8; 3,2) si ferma sul tubo; il fiato trattenuto tiene la cupola a metà.
- **jilly_mente:** gli stati «sotto» e «fuori» del nascondino comandano la cupola; il giro comincia dallo scivolo, a +8,5 s invece di +7. **Due scene per lo stesso minuto alla fossa:** propongo il fiato trattenuto per chi è stato visto, il regalo per chi no.
- **tunnel_finale:** la stessa iride in un include comune, e il minuto 102 come risposta all'85. **torre_inseguimento:** l'anello sul mare senza occhio; la `vetroresina` coi parametri della luce di lei visti da fuori; il mozzicone del rosso a (20; 8,6; −8). **jilly_corpo:** posa «scivolo» per l'ombra, braccia avanti. **bambini_squalo:** la pettinata; le statue voltate verso `punto_luce`.
- **post_camera:** LUT e fuoco. **materiali:** il mazzo di mattonelle bagnate (3.4), foglie sporche, le radici che partono dalla vasca e salgono sugli scivoli. **acqua:** piscina a 14 × 18, scia meno piatta e più scura fra un respiro e l'altro. **interni:** la saracinesca che cade e un grande per lo sdraio.
- **regista:** tredici secondi alla soglia senza eventi; nessun evento sotto il primo respiro e sotto l'occhio; `PosaAlternativa` per i giocattoli col naso in su; il colpo 9 senza occhio. **audio:** eco, vetro strofinato, silenzio all'occhio. **meccaniche:** l'acqua fonda; la lanterna, che nel nero fra due respiri è l'unica luce tua. **mani:** niente braccia davanti all'occhio.
- **tecnica:** interni e raccordo fuori dalla memoria **prima** di aggiungere; gli shader nel `RiscaldamentoShader`. **menu, racconto:** il titolo sotto la cupola resta innocente, l'occhio non si anticipa. **interfaccia:** niente. **zone:** niente.

## 7. Trappole
1. **Alzare l'ambiente o aggiungere luci per far vedere.** Si gira la luna. Se non basta, si gira ancora.
2. **La stanza rosa caramella.** Ci sono cascato io: con la sua luce nel tubo a 11 e la cupola accesa insieme, mediana 21 e 92% dei punti rosa (`out2/5b_ovest__vena.png`), e la paura se ne va. Una luce rosa alla volta: o la cupola, o lei. Al colmo del respiro mediana fra 5 e 8, mai oltre 10.
3. **La cupola sempre accesa.** Vale perché per metà del tempo non c'è. E mai prima del blackout: nel primo atto è solo luna, e nella traversata la luce sta fuori dal vetro.
4. **L'occhio due volte,** o prima, o annunciato da un suono, o spiegato. Una volta, e se non ti volti pazienza.
5. **Lei intera nel tubo.** Solo ombra e luce. Se si conta un dito, è troppo.
6. **Riempire l'aria.** Due tubi, cinque palme, otto colonne: basta. Niente nella striscia x −9…−7, niente davanti a Polaroid 8, D3 e insegna.
7. **Muovere i ripari** mentre il giocatore ci sta dietro. Le cose si spostano solo quando è di sotto, o voltato.
8. **Fidarsi degli scatti «buio» di oggi,** o giudicare la cupola senza lampo e senza faro.
9. **Aprire il GLB della sala:** lo usa lo spot. Tutto da fuori, a runtime.
10. **Riflesso planare e masse d'acqua nuove.** La sala non li regge.
11. **Ripulire anche il primo atto.** L'ordine fa paura solo se prima c'era il disordine.
