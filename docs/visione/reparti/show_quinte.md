# Lo show di Jilly, parte 1: camerini, quinte, teatro d'ombre, fossa dell'orchestra (reparto `show_quinte`)

Base: 0.6.1. **Coordinate locali** in metri: origine al centro del bordo del palco, y 0 = palco, passerella e camerini; −z verso il telo, +z verso la platea, +x a destra di chi guarda il palco. Nel mondo l'origine è (−53,5; 0; 30), senza girare. Taglie: S un file; M uno script o una clip; L più script con regia; XL una stanza intera. **(P)** = provato oggi: conti in `show_quinte_conti.py`, scatti veri in Godot 4.7.2 in `/tmp/claude-0/s/039842774802/scratchpad/show_quinte_proto/`, con forme semplici al posto dei modelli, che qui mancano. **(S)** = stima.

## 1. Diagnosi
1. **La storia dei bambini non si vede.** È il punto debole 7 dell'analisi del 15 novembre, e vale ancora: sedici Polaroid, una manciata di fogli, niente che si muova. Chi non raccoglie carta arriva in fondo senza sapere chi sono.
2. **Dalle pozze alla serranda ci sono 49 metri e 16 secondi di niente** (`durata_0601.md`). `risalita_01.jpg`: g002_n e g002_o sono muro rosso, g001_s è nero. `tecnici_06.jpg`: dei quattro riquadri del magazzino, due sono neri del tutto.
3. **In tutta la risalita non c'è un posto caldo.** Rosso, verde, nero (`risalita_00`…`03.jpg`). Il giallo che vuol dire «qui respiri» non è mai stato insegnato, quindi non può nemmeno tradire.
4. **Lei guarda solo te.** `acqua_di_lei.gd:485` e `:496`: a ogni fotogramma si gira verso il giocatore. Chi non ha altri interessi non è un personaggio, è una torretta. Non l'abbiamo mai vista voler bene a qualcosa.
5. **La luce non è mai una regola.** Nessuna lampada del capitolo cambia quello che puoi fare.
6. **Tu non ci sei.** `player.tscn`: tutto `cast_shadow = 0`. Mai un'ombra, mai uno specchio. Il mistero su chi sei non ha nemmeno una sagoma.
7. **Il getto non lascia traccia sulla stoffa.** Abbiamo in mano una pompa da pompieri, e in giro ci sono lenzuoli dipinti (`stendardi_inseguimento.gd`) che non si bagnano.

## 2. La visione

> Ogni sera i bambini fanno il teatrino per lei. Non per gioco. Finché c'è un'ombra sul telo, lei resta dietro il telo a tenerle la mano. Quando il telo è vuoto, esce a cercare.
> Stasera il faro si accende alle tue spalle, e l'ombra sul telo è la tua. Un'altra le si avvicina, le appoggia la testa sulla spalla, le accarezza la guancia: cinque dita di stoffa, da dietro. Ti volti. Quell'ombra non ha un corpo.
> Attraversi il teatro tenendo per mano, da lontano, qualcuno che crede che tu sia l'ombra. Poi la luce si spegne.

**Una regola sola: finché la tua ombra è sul telo, lei è dietro il telo con lei. Quando l'ombra sparisce, viene a cercare te.** È il pilastro 1 rovesciato: qui farsi vedere salva.
**Per tutta la zona lei è solo un'ombra.** Il corpo si vede una volta, alla fine, e sei tu che lo scopri (sezione 4).
**Tre cartoline.** (1) Dalla passerella: nero, un ferro di cavallo di lampadine morte, l'acqua che raddoppia tutto, e in fondo due ombre alte quasi tre metri mano nella mano. (2) Il camerino: una campana di medusa accesa come un lampadario, uno specchio con dentro una porta che nella stanza non c'è. (3) Il telo bagnato.

### 2.1 Posto e pianta (P)
Il volume che `regista` 3.7 dava allo show (x −46…−19, z 20,5…31) è lo stesso del deposito di `tecnici_tessera` (x −44…−18,6). Lo lascio a loro. **Il mio è x −62…−17, z 20…49,5, y −3,2…+8**: 9 stanze contro 14 volumi noti (scale, infermeria, pozze, capannone, C2, C3, oblò, deposito, vasca della parte 2), zero urti. Combacia con la tribuna di `show_vasca`, che comincia a (−48; +2,6; 19). Il primo giorno lo conferma `tests/collaudo/sonda_spazi.gd`.

```
   z   1 carattere = 1 m in x (da -62 a -17), 1 riga = 1,9 m in z
 20.0  ........*.>>>>...                               * proiettore    > scala a +2,6, verso la parte 2
 23.8  .................
 25.7  ..~~~~~~~~~~~~~..                               ~ canale 13 x 2,6, comincia 15 cm dietro il telo
 27.6  TTTTTTTTTTTTTTTTT                               T telo 16,8 x 6,2, da muro a muro
 29.5  ~~==~~~~~~~~~==~#   (scala di servizio)         # traliccio caduto: il palco a destra è chiuso
 31.4  ~~==~~~~~~~~~==~:   //////////////              = passerella, 21,5 m, larga 1,6
 33.3  ~~~=~~~~~~~~~=~~:     kkkkkkkk  --              k il gemello dello specchio
 35.2  ~~~~==~~~~~==~~~:     kkkkkkkk  --              - corridoio del terzo oblò, com'è oggi
 37.1  ~~~~~~=====~~~~~:     kkkkkkkk  -----------P--  P porta degli artisti    : corsia asciutta
 39.0  hhhhhhhhhhhhhhhh:     KKKKKKKK            VVV   h 33 seggioline, platea a -0,36
 40.9  hhhhhhhhhhhhhhhh:     KKKKKKKKCCCCCCCCCCCCVVV   C corridoio dei camerini, V vestibolo
 44.7  ........o.......:     KKKKKKKK                  o il faro, a 1,26 m da terra    K camerino
 46.6        BBBBBLLLLLLLGGGGGGGGG                     G guardaroba, L tana, B macchina del sole
```

| Stanza | Misure (m) | Alta | Strada |
|---|---|---|---|
| Vestibolo, corridoio | 3,3 × 3,5; 11,9 × 2,2 | 2,7 | porta degli artisti nel muro sud del corridoio dell'oblò, x −18,6, **dopo** l'oblò; C3 è chiusa dalla grata con la catena |
| Camerino della stella | 7,2 × 6,0 | 3,6 | porta a est; si esce dietro i costumi, muro sud |
| Guardaroba, tana | 8,6 × 2,9; 6,7 × 3,3 | 3,0 | verso ovest, poi la porta della platea a x locale +6,5 |
| Teatro | 17 × 18,1 | 7,6 | platea, corsia a destra, passerella, palco a sinistra, telo |
| Dietro il telo | 17 × 7,4 | 7,6 | due strisce asciutte ai lati del canale, scala, tribuna della parte 2 |

Ferro di cavallo: raggio 5,2 con due bracci dritti da 2,6. Dentro, 53 m² di fossa: pelo a −0,45, fondo −3,2. Canale, fossa e angoli allagati della platea sono **un'acqua sola**, collegata sotto il palco: una `WaterBody` 17 × 17.

### 2.2 La regola dei fari, in numeri

| Cosa | Numero | Che cosa te lo dice |
|---|---|---|
| Faro acceso | 9 s, poi 1,5 s che calano | luce e carillon vengono **dalla stessa manovella**: rallentano insieme |
| Buio fra due segni | almeno 3,2 s; torna appena sei sul segno (raggio 1,1 m) | croce di nastro turchese che brilla sulle assi, quattro lampadine tiepide |
| Lei, da quando si spegne | 0,7 s la mano lascia il telo; 2 il rosa passa sotto il palco e arriva; 1 il canto muore; 0,5 silenzio; 1,6 esce; 1,6 prende: **7,4 s** | è l'avviso di 3,5 s di tutto il gioco, non un altro |
| Tu, da un segno all'altro | 4,0 m = 1,4 s; 3,4 m = 1,2 s; 8,0 m = 2,6 s, a passo | arrivi sempre prima di lei. E poi aspetti, al buio, sul segno giusto |
| Il faro torna | se è sott'acqua torna al telo; se è già fuori scende in un secondo | la mano ricompare sulla stoffa |
| Getto in faccia | la ricaccia; calma 8 s, non 20 | |
| Dove non arriva | corsia, platea, palco (4,4 m dal punto più vicino) | legno asciutto |

**Il terrore non è la corsa, è l'attesa.** Sei nel posto giusto, fermo, e un bambino deve girare una manovella.

### 2.3 Scaletta (circa 10 minuti la prima volta, 3 e mezzo per chi sa)

| Da | T | Che cosa succede |
|---|---|---|
| 0:00 | 2 | **1. La pioggia applaude.** Porta degli artisti, corridoio caldo |
| 1:10 | 2→4 | **2. Lo specchio dice la verità.** Camerino della stella |
| 3:10 | 4→3 | La foresta dei costumi; la tana, il settimo letto, la macchina del sole |
| 4:40 | 3→6 | **3. Il teatro d'ombre**, 92 s |
| 6:15 | 7 | **4. Due ombre**, 20 s |
| 6:40 | 6→8 | **5. Da un segno all'altro**: A dietro la rete, B e C senza |
| 8:00 | 3→9 | **6. La sfilata**, 10 s mano nella mano, poi il tradimento |
| 8:50 | 5→10→3 | **7. Il sipario bagnato**; dietro il telo, i chiodi vuoti e la scala |

**Checkpoint** (ordini per dieci, come chiede `regista`): 151 porta degli artisti, 152 tana, 153 segno A a spettacolo finito, 154 segno C, 155 palco. Lo spettacolo non si rivede mai dopo una morte. Si perdono al più 40 s.
**Come si capisce senza una parola.** Lo spettacolo ti mostra che lei prende per mano le ombre. «Due ombre» ti mostra che prende per mano la tua. Il faro si sposta e lascia il telo vuoto: la grande ombra lo guarda, si volta, e il rosa entra nella fossa. Il faro si ferma sul primo segno e **aspetta**: vieni qui. Il primo tratto al buio è dietro la rete d'ottone dell'orchestra: la sua mano sbatte lì, e hai imparato senza morire. Una volta sola il faro torna indietro a cercarti. Aiuti: a 60 s le lampadine fanno una fila verso il segno, a 120 s il cubo batte tre colpi sul faro.

## 3. Interventi, in ordine d'importanza

### 1. La tua ombra è l'esca (la regola) · L
- **Cosa vivi.** Segno B. Il faro alle spalle, caldo. Sul telo la tua testa alta due metri, e la sua accanto. Il carillon perde un giro, un altro. La luce diventa arancione, poi un filo, poi niente. Le dita nella stoffa restano piegate un attimo, poi si tirano indietro. Tre passi nel nero, il nastro turchese sotto gli stivali. Fermo. Sotto le assi scivola qualcosa di rosa. Il canto cala. Silenzio. A due metri il pelo dell'acqua si gonfia come una guancia. *Trrr.* Luce. Il telo si riempie della tua ombra, l'acqua si sgonfia, e lei torna di corsa da te. Da quell'altro.
- **Come.** `scripts/show/ombra_esca.gd` tiene lo stato (SPETTACOLO, SEGNO, CALA, BUIO, SFILATA, FINE) e comanda `AcquaDiLei` con quello che c'è: `partenza_luce` = un marker nel canale, cinque `punti_uscita` a raggio 2,6, `portata` 3, `acque` = fossa e canale, `chiama()` al buio, `manda_via(0.4)` quando torna il faro (riga 909: spegne la luce se è sotto, la fa scendere se è fuori). Il motore comune non si tocca.
- **Il faro** è `scripts/show/seguipersona.gd`, lo stesso nodo della parte 2: `SpotLight3D` in (0; 0,9; 15,2), cono 9°, ombre accese, sagoma d'iride. **Così basso perché (P)** da un palchetto la tua ombra cadrebbe in acqua; a 1,26 m da terra passa sopra le seggioline e l'ombra sta sempre sul telo: alta 1,95 m al segno A, 2,35 al B, 2,79 al C, 2,94 al centro, e mai fuori (da −6,9 a +8,1; il telo arriva a ±8,4). **Il corpo-ombra** è il `corpo.tscn` di `mani`, tutto `SHADOWS_ONLY`: giacca, zaino, lancia che segue lo sguardo.
- **Costo** (S) 0,7 ms, due sole luci con ombra che si muovono, il tetto di `luce`. **Rischio** 3: deve leggersi al primo giro. **Prova.** `tests/test_show_fossa.gd` col giocatore vero: chi va da segno a segno non è mai preso, chi si ferma a metà sì, a 7,4 s; 200 traversate a semi diversi; `scatti_show_quinte.gd` dai tre segni, luce e buio. **Tocca** l'idea approvata «si passa da un faro all'altro»: è lei, con un perché. **Indietro:** `letale = false` (solo paura), `esca = false` (fari fermi e sempre accesi).

### 2. Il teatro d'ombre · L
- **Cosa vivi.** Una platea di seggioline rosse alte trenta centimetri. In mezzo, in seconda fila, una sedia da grandi. Ti siedi, o le resti vicino due secondi: comincia. Puoi alzarti, girarti, andartene.

| Secondi | Sul telo | Come è mosso | Luce e suono |
|---|---|---|---|
| 0-4 | Una macchia sfocata. L'ombra di una mano piccola, alta quasi due metri, gira una rotella: il bordo diventa netto | sfocatura da 24 a 1,5 px in 1,2 s | *trrr* della manovella, ventola |
| 4-8 | Tre dita, due, una. Dal basso sale una riga d'acqua, sbatte, si calma **storta come la nave** | teglia sulla lavagna luminosa; inclinazione da `nave_moto` | il carillon prende velocità |
| 8-22 | **La festa.** Una nave su una bacchetta, oblò di carta di caramella gialla, rosa, turchese. Quattro grandi e sei piccoli saltano sul ponte. A prua una bambolina con un occhio solo, ferma | cartoni snodati coi fermacampione; i colori sono gelatina | la sigla, giallo |
| 22-34 | **L'onda.** La mano scuote la teglia. Due lampi: un cartoncino davanti alla lampada. Dietro la nave sale una cresta arricciata, alta quattro metri. La nave si piega a metà. Gli oblò si spengono uno a uno | onda su due bacchette, nave con la cerniera | la manovella perde colpi |
| 34-50 | **I soli.** Tutto blu. La mano entra dall'alto, enorme, e porta via i grandi: 36, 39, 42. L'ultimo, a 46, saluta. I sei fanno un passo e si toccano | la stessa mano di prima, col guanto della muta | niente musica: acqua, un colpo di tosse |
| 50-54 | Dal bordo di sotto filtra rosa. **Non è la lampada.** Sale una campana, poi dei capelli | è lei, vera, nel canale | il blu diventa viola |
| 54-68 | **Le mani.** Nessuna bacchetta. I sei alzano la testa. Un nastro per ognuno, una nota per nastro | cartoni nella lastra, nastri veri | Mi Sol Do Si La Sol a 56, 58, 60, 62, 64, 66: la prima battuta della sigla ha **sei** note |
| 68-72 | Scende un settimo nastro. Resta aperto, girato verso la platea | tentacolo lungo | un La che cala. È il tuo |
| 72-80 | (idea di `regista`) L'omino arancione entra; lei lo abbraccia e lo rimette al bordo. Tante volte quante sei morto, al più quattro. Mai morto: aspetta | `GameState.morti_totali` | lo scatto della manovella |
| 80-88 | La mano torna per togliere anche lei, come i grandi. Prende un nastro, tira. La stoffa viene dietro. **Non si stacca.** La mano molla e scappa. La testa si gira verso di te, e nel nero si accende un disco rosa | il telo si gonfia sulle sue dita | silenzio, un ronzio |
| 88-92 | La lampada muore | | la manovella rallenta, cinque note, e si ferma **una prima della fine**; per due secondi la pioggia è un applauso |

- **Come è fatto: vero.** (a) `lastra.gd`: un `SubViewport` 2D 1680 × 620 coi cartoni animati da `AnimationPlayer`, l'acqua (le normali che l'addon ha già) e le gelatine. (b) `shaders/show/telo_ombre.gdshader`: nella funzione `light()` la luce che arriva **da dietro** passa attraverso la stoffa, filtrata dalla lastra e moltiplicata per l'ombra vera. (c) Lei, il modello vero, fra lampada e telo: si sfoca lontana, si affila quando si avvicina. Il telo è di lenzuoli cuciti (catena di `assets_src/stendardi/`), con le pieghe nel vertex shader e tredici «palle» che lo gonfiano dove premono palmo e dita.
- **(P)** `1_le_mani.jpg`: luce vera con ombre dietro il telo, i cartoni della lastra, un corpo 3D e il riflesso nella fossa, tutto insieme. Dalla sedia il telo riempie il 60% della larghezza dello schermo a 62° di campo, il 78% se la camera stringe a 50°.
- **Costo** (S) 0,8 ms, 6 MB; la lastra si aggiorna solo durante lo spettacolo. **Rischio** 2. **Prova.** Foglio di 11 fotogrammi, uno per riga; al preset basso le ombre ci sono ancora (`grafica_priorita_ombra` = 0 sulle due lampade). **Tocca** niente: è l'idea approvata. **Indietro:** `spettacolo = false`, si parte dal segno A. **Da anticipare:** il telo che si gonfia serve già all'evento 45 di `regista`, nelle condotte.

### 3. Due ombre, la sfilata, il tradimento · L
- **Due ombre** (colpo 7 di `regista`, 20 s). *Clac*, alle tue spalle. Sul telo c'è un uomo alto due metri e settanta, con uno zaino. Alzi la lancia, la alza. Da destra ne arriva un'altra: i capelli, la campana. Appoggia la testa sulla sua spalla. Una mano preme la stoffa da dietro, proprio sulla guancia della tua ombra. **La tua ombra è rosa, la sua è d'oro, e dove si toccano è nero**: due lampade una contro l'altra, e ognuna riempie l'ombra dell'altra. **(P)** calcolato a raggi con questa geometria (`show_quinte_ombre.py`, `show_quinte_img/p1_segno_C.jpg`), non ancora visto nel motore: il proiettore deve rendere il doppio del faro, così le due ombre staccano tutte e due circa 2 a 1; alla pari la sua quasi sparisce.
- **La sfilata.** Segno C. Stavolta il faro non si spegne: si muove, piano, a 0,9 m/s, e aspetta che tu lo segua. Le due ombre camminano mano nella mano per dodici metri di lenzuola. Le lampadine si accendono sotto i tuoi piedi. A metà la manovella si inceppa, due secondi e mezzo. Lei tira appena; una piega corre nella stoffa fino alla mano della tua ombra. Tu non la senti. Vorresti sentirla.
- **Il tradimento.** Zoccoletti in cabina, una risatina, *clac*. Nero. Le cinque dita restano nella stoffa 0,7 s, chiuse su niente. Otto metri di passerella, un'asse mancante, e il rosa che parte.
- **Come.** Due clip nuove, `carezza` (3 s) e `per_mano` (4 s in ciclo), in `medusa_show.res`, la libreria della parte 2. Nel canale lei sta un metro dietro il telo, a `(x_ombra ± 1,15) / 1,17`: le mani combaciano sempre. Finché vale la regola è `SHADOWS_ONLY`: nessuno la vede di sbieco. **Contesto una cosa al regista,** che la vuole nella fossa davanti a te. **(P)** `2_due_ombre.jpg`: i tuoi occhi e il faro sono quasi sulla stessa linea, e il suo corpo copre la sua ombra. Dietro il telo l'ombra è libera, e un'ombra senza corpo fa più paura.
- **Costo** zero in più. **Rischio** 3: il passo della sfilata. **Prova.** Test: a passo normale si resta nel cono; dal tradimento al palco almeno 1,5 s di margine; foglio di 8 fotogrammi. **Tocca** «l'agnellino non si vede mentre ostacola» (qui due buchi neri in una macchia rosa, dietro la rete). **Indietro:** `sfilata = false`, un quarto segno fermo.

### 4. Lo specchio dice la verità · L
- **Cosa vivi.** Uno specchio lungo tre metri e sessanta, ventidue lampadine. Colpisci il pulsante: si accendono una a una. Dentro c'è la stanza, uguale. C'è il lampadario, ci sono i costumi. Non ci sei tu. Ti avvicini, il tuo fiato appanna il vetro: ci sei, ma lo specchio non lo dice. Poi guardi meglio. Là dentro, dietro i costumi, **c'è una porta aperta, con la luce calda**. Ti volti. Solo costumi. Torni allo specchio: porta. La nave pende, gli attaccapanni scorrono tutti insieme sul bastone, e per due secondi la porta c'è davvero.
- **Come.** Niente riflesso calcolato: dietro il vetro c'è la stanza gemella, le stesse mesh con `scale.z = −1` attorno al muro, e `specchio_gemello.gd` con la lista delle differenze (costumi aperti, porta, un occhio che non si chiude). **(P)** `6_specchio.jpg` e `6b_stanza_vera.jpg`: Godot gira da solo le facce, luci e ombre tornano. Luci del gemello su uno strato a parte (`Strati`). Fiato: `vetro_sporco.gdshader` esteso, una macchia ogni 4 s sotto gli 80 cm. Nitido a ogni preset, senza `SubViewport`.
- **Costo** (S) 1 ms solo lì, memoria quasi zero. **Rischio** 2. **Prova.** Stanza e specchio dallo stesso punto, spigoli entro l'1%; test: gemello spento fuori dal camerino. Aiuti a 60 s (i costumi si gonfiano: c'è aria) e a 120 s (quattro colpi da dietro). **Tocca** niente; non ripete lo specchio di `interni`, che mostra com'era: questo mostra com'è. **Indietro:** `gemello = false`, porta in vista.

### 5. La sala nera · XL
- **Cosa vivi.** Entri di lato, al buio. Non vedi un teatro: vedi due file di lampadine morte che si incontrano nell'acqua. Leggii che spuntano dal pelo. Una grancassa a galla, che batte contro il muro a ogni rollio. Sopra, un telo pallido, cucito da mani piccole, che respira.
- **Come.** `scenes/show/quinte_show.tscn`, costruita a pezzi da `quinte_show.gd` come `stanza_pozze.gd`, nel thread dalle pozze in poi; alla porta degli artisti si scaricano fiume, disegni, infermeria e pozze (`_togli_stanze()` c'è già), e `AttesaZone` tiene chiusa la porta finché non è pronta. Assi, velluto marcio, ottone, moquette. Acqua con `planar_reflection_on_high` (scritto e mai usato), SSR al medio, cubemap al basso.
- **Costo** (S) tetto 12 ms all'alto (riflesso 1,6, nebbia 1, ombre 0,9), 700 mila triangoli, 130 MB in video, **20 MB nel pacchetto**. **Rischio** 3. **Prova.** Cartolina 1 nei tre preset, `controllo_posizionamento.gd` in cinque stati, test della memoria. **Tocca** la strada: C3 si chiude con la grata verde (quella scelta il 21 ottobre per C2). **Indietro:** `RisalitaGioco.show_attivo = false`: porta degli artisti chiusa, C3 aperta, com'è oggi.

### 6. La pioggia che applaude · M
- **Cosa vivi.** Dopo dieci minuti di rosso, moquette e lampadine gialle. Sei porte basse, sei stelle d'ottone a novanta centimetri da terra, e sotto ogni stella un pastello: un cubo, un agnello, rosso, verde, viola, blu. Davanti a ogni porta un paio di scarpe, punte al muro. Le lampadine si accendono due metri davanti a te e si spengono dietro. Più vai avanti, più la pioggia sullo scafo somiglia a un applauso. Una sala piena. Apri l'ultima porta. È pioggia.
- **Come.** `pioggia_applauso_loop`: gli stessi istanti delle gocce di `pioggia_cupola_loop`, ma ogni goccia è un battito di mani; si incrociano con la distanza, e l'orecchio non trova mai il passaggio. **Costo** 0,3 ms, 1 MB. **Rischio** 1. **Prova.** Scatto dal vestibolo; i due file sovrapposti battono insieme. **Indietro:** solo pioggia.

### 7. I pezzi di ricambio, e le bocche · M
- **Cosa vivi.** Il camerino di una bambola alta quattro metri e mezzo. Appesa a una catena, **la sua campana di ricambio, accesa da dentro**: le nervature girano sui muri col rollio. Nove mani di vinile in ordine di misura. Sei occhi in un portauova gigante, con la palpebra a peso delle bambole: la nave pende e si chiudono tutti insieme, pende di là e si riaprono. Uno è sempre in ritardo. Di spalle li senti: *tic*. Lei non ha bocca, e per lo spettacolo gliene facevano indossare una: su una rastrelliera, con la ventosa dietro, una «o», un bacio, una linguaccia. Il quarto gancio è vuoto. Nella polvere c'è la forma di un sorriso.
- **Come.** Campana, occhi e mani vengono da `medusa.glb` (superficie 2 di `Medusa`, `Medusa_Occhio`, `Medusa_Mani`); `occhi_ricambio.gd` legge `nave_moto`; bocche in Blender, 2 mila triangoli in tutto. **Costo** 0,4 ms, una omni con ombre. **Rischio** 1. **Prova.** Scatto agli estremi del rollio. **Indietro:** oggetti a parte.

### 8. Un nastro non è un nastro · M
- **Cosa vivi.** Otto metri di costumi appesi: tutù di plastica, maniche, centoquaranta nastri magenta bagnati, e in mezzo una corsia di un metro e dieci. Ti sfiorano le spalle e tornano su. A metà, uno a sinistra non torna. Scivola giù dal bastone, senza fretta, e si infila in un tombino. L'acqua si richiude.
- **Come.** Un MultiMesh; `costumi.gdshader` li apre attorno al giocatore (0,6 m) e al getto, con ritardo e rimbalzo. Corsia libera fino a 2,1 m: niente davanti alla faccia. Il nastro vero usa `medusa_tentacoli_bagnata.tres`; il tombino, 45 cm, è acqua della fossa, quindi la regola regge. Non prende mai. **Costo** 0,3 ms. **Rischio** 1. **Prova.** Scatti a metà corsia, controllo dei varchi. **Indietro:** `nastro_vero = false`.

### 9. La tana e la macchina del sole · M
- **Cosa vivi.** Sei lettini di giubbotti di salvataggio. Il settimo è lungo quanto te, rifatto da poco. Sul tavolo un foglio di cartone coi **buchi** della nave, dell'onda, dei sei, dei quattro grandi. Dietro una rete, il sole che si sono costruiti: un telaio di bicicletta, una dinamo, un carillon e un faro, sulla stessa catena. Il filamento è ancora arancione.
- **Come.** Quattro mesh nuove, il resto è riuso; la catena gira davvero quando il faro è acceso, e dalla platea si vede la sagoma quadrata che la muove con le mani. È la stanza della Polaroid 15: lanterna e tessere per terra. **Rischio** 1. **Prova.** Scatto dalla porta. **Tocca** il settimo letto chiesto da `regista` e `luce`: è questo.

### 10. Morire in ombra · M
- **Cosa vivi.** Le braccia arrivano da dietro e ti sollevano, col viso verso il telo. Il faro si riaccende. Sul telo c'è la tua ombra con gli stivali per aria, e la sua che la avvolge. Diventano una cosa sola. La grande cammina fino al bordo, posa giù la piccola, le dà due colpetti in testa. Lì ricominci. 3,2 s la prima volta; poi solo l'abbraccio, 1,1.
- **Come.** Un ramo in `death_sequence.gd` accanto a `camera_morte`; clip `abbraccia` della parte 2. Lei è alle spalle della camera, quindi le due ombre si vedono intere. È «ti rimette a posto» di `regista`, visto succedere. **Rischio** 2. **Prova.** Foglio a 0,4 1,2 2,2 3,0 s. **Tocca** l'urlo e il glitch, solo qui. **Indietro:** la scena di oggi.

### 11. Il suono è la manovella · M
- **Come.** Un solo `carillon_manovella` con `pitch_scale` legato ai giri: rallenta e scende di tono come una manovella vera. La sigla riprende da dove si era fermata, mai da capo e mai in ciclo, e **non arriva mai all'ultima nota**, che è della parte 2. Nel buio parla solo la nave: rollio, grancassa, assi. Canto e silenzio sono quelli di `AcquaDiLei`. **Costo** 1 MB, con `carillon()` di `genera_musica.py`. **Rischio** 1. **Prova.** A faro spento nessuna musica entro 0,2 s; nessun file finisce sul Do.

**Ordine.** (a) Stanza grigia, faro, telo e regola col giocatore vero: se chi non ha letto niente non la capisce in due minuti, si rifà. (b) Shader del telo e lastra, cartolina 1. (c) In parallelo clip, cartoni, suoni. (d) Camerino e gemello. (e) Spettacolo e sipario bagnato. (f) Corridoio, guardaroba, tana, arredo. (g) Morte, partenze F9 «Camerini» e «Passerella», posizionamento, collaudo. **Se si taglia**, in quest'ordine: il nastro vero, la morte in ombra, i secondi 72-80, le scarpe. Mai il telo, la sfilata, il sipario bagnato.

## 4. L'idea che nessuno si aspetta: il sipario bagnato
**La stoffa bagnata diventa trasparente, e il bersaglio da colpire è al centro del telo.**

Sei sul palco, asciutto, salvo. Fra le assi, sotto i tuoi stivali, passa una luce rosa e va **dietro** il telo. Il faro torna, fermo: un disco, la tua ombra a grandezza naturale, e al centro, a un metro e novanta da terra, il nodo che tiene chiuso il sipario, una boa a strisce. I sei cartoni dello spettacolo salgono dal bordo di sotto, ti si mettono accanto, tre per parte, e ti prendono per mano. È il disegno che ti daranno alla fine del capitolo, e non lo sai ancora. Poi abbassano la testa, tutti insieme, e scendono in fretta.

La boa è un bersaglio. È quello che hai fatto cinquanta volte. Spari. L'acqua prende la boa e bagna i lenzuoli attorno. Il cotone scurisce. Poi non è più bianco: è un vetro sporco. Nel vetro c'è del rosa. C'è un cerchio. **C'è un occhio largo mezzo metro, a venti centimetri dalla stoffa, che guarda la tua ombra.** Tu stai ancora sparando. Una colata scende dritta sotto l'occhio e scopre un sorriso. È di plastica. Se l'è messo al contrario.

La pupilla lascia l'ombra e trova te. Due mani si allargano nella stoffa ai lati del viso. Il nodo cede, i due teli scappano di lato. Non c'è nessuno. L'acqua nel canale si richiude, e sopra, che gira piano, c'è il sorriso.

- **Perché è solo di questo gioco.** Lo spavento non arriva: lo scopri tu, con l'unica cosa che sai fare, nel punto preciso in cui stai mirando. Nessun volto salta addosso. E chi rigioca non riesce a non pensarci.
- **Come.** Il telo ha un `WaterHitbox`. Ogni colpo stampa una macchia in una `Image` 692 × 256 a un canale, passata con `ImageTexture.update()` al più 15 volte al secondo (la tecnica di `Lavabile` di `meccaniche`); le colate scendono di un punto per passata. Nello shader il bagnato scurisce la stoffa, la liscia, e porta `ALPHA` da 1 a 0,3. Lei è `LeiOblo` nella posa `schiacciata`, **che c'è già**: si mette il telo al posto del vetro. Mani e viso gonfiano la stoffa leggendo le ossa vere; il sorriso è un `BoneAttachment3D` sulla testa. Prima di questo momento il telo si bagna e scurisce, ma resta opaco.
- **(P)** `5_bagnato.jpg`: macchia, colate, occhio, luce rosa da dietro, in un solo passaggio. **Costo** (S) 0,5 ms, 200 KB. **Taglia** M. **Rischio** 2: chi spara di lato; la macchia allora cola verso il centro, e dopo tre secondi il nodo cede comunque. **Prova.** Foglio a 0, 0,4, 0,9, 1,5, 2,4 s dal primo colpo; nel test, a 1 s l'occhio è entro 6° dal mirino. **Indietro:** `bagnato_trasparente = false` e `sorriso = false`, separati.
- **Dopo.** Dietro il telo la lavagna luminosa è ancora accesa, su un carrello dell'infermeria, con una teglia d'acqua rosa. Al muro, come in officina, ogni cartone ha il suo contorno a pastello e il suo chiodo: la nave, l'onda, i sei, i quattro grandi, l'omino arancione. **Il contorno della medusa non c'è: nessuno l'ha mai ritagliata.** Sei paia di orme bagnate salgono la scala. Di là comincia la parte 2.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Telo di lenzuoli cuciti, cartoni (nave, onda, 6 piccoli, 4 grandi, omino, mano), stelle, croci di nastro | `assets_src/stendardi/teli.py`, `sagome_club/`, `scarabocchi/pastello.py`: niente immagini IA |
| Seggiolina, leggio, grancassa, xilofono, tutù, faro da teatro, telaio con dinamo, lavagna luminosa, scarpe (3 modelli) | Meshy, al più 6 mila triangoli l'uno |
| Passerella, traliccio, porta con stella, rete d'ottone, quattro bocche, portauova, bastone e attaccapanni | Blender e codice |
| Assi, velluto, moquette, ottone, cotone | ambientCG e Poly Haven, 1024 |
| Clip di lei `carezza` e `per_mano` | `tools/blender/medusa_show.py`, con la parte 2 |
| Carillon a manovella, pioggia-applauso, dinamo, stoffa bagnata, nodo che cede, palpebre, attaccapanni | `assets_src/audio/`, Kenney CC0 |

**Riuso, già nel repository.** `medusa.glb` coi materiali bagnati e `medusa_inseguimento.res` (`sale_dall_acqua`, `incombe`, `presa`, `respinta`, `scende`, `oblo_schiacciata`); `LeiOblo`, `AcquaDiLei`, `MorbidezzaLei`; `infermeria/carrello_A`, `lampada_tavolo_B`, `sedia_A`, `orsetto_N`, `trenino_N`; `testa_mascotte.glb` (le nove teste in platea di `bambini_squalo`); `jilly/manifesto_rovinato.glb`; `fiume_lento/salvagente`, `transenna`, `ciabatta`; `dettagli/gltf/cavi`, `catene_corde`, `lampade`; `lampada_gabbia.glb`; `pastello.glb`, `impronta_sx/dx`; la grata con catena; i suoni `faro_acceso`, `faro_ronzio_loop`, `zampette_condotto`, `passo_agnellino`, `lei_insegue_grata`, `nave_gemito`.

## 6. Cosa mi serve dagli altri
- **show_vasca**: `seguipersona.gd` e `medusa_show.res` in comune; ingresso da un varco a (−50; +2,6; 19,8). Io non uso applausi di lei: i vostri valgono di più. Da voi l'agnellino stacca la **musica**, da me la **luce**.
- **zone** e **tecnici_tessera**: il volume di 2.1; C3 chiusa. **regista**: colpo 7 con lei dietro il telo; modo COPIONE per spettacolo, sfilata e sipario; nessun evento suo nella fossa.
- **mani**: `corpo.tscn` come ombra, il gesto che scosta i costumi. **meccaniche**: acqua viva nella fossa: con la lampada scoperta, al buio lei parte 0,7 s prima. **bambini_squalo**: sagoma del cubo alla manovella, risatina, i quattro sotto le teste: tutti fuori dal gruppo `bambini`.
- **jilly_corpo**: due clip lette come sagoma; il viso della posa `schiacciata` da reggere a 1,4 m; petto coperto dai nastri. **jilly_mente**: al buio testa sotto, ti sente: fermo sul segno non ti trova. «La nota» può uscire dal tombino del vestibolo.
- **luce**: due ombre in movimento, mie; giallo caldo comune. **atmosfera**: `nave_moto` per attaccapanni, palpebre, teglia e telo. **acqua**: una massa sola, specchio planare con l'ambiente della zona. **materiali**: cotone asciutto e bagnato, velluto, ottone. **post_camera**: campo da 62 a 50° durante lo spettacolo, con l'opzione per spegnerlo.
- **audio**: `Audio.silenzio()`. **racconto**: i sei più il settimo, il sorriso, i chiodi. **interfaccia**: solo il disegnino «siediti». **tecnica**: ordini per dieci, shader del telo e dei costumi nel riscaldamento, `AttesaZone(&"show_quinte")`, partenze F9. **menu** e **apertura**: far vedere presto Jilly con la bocca di plastica, per esempio nella VHS: qui si paga.

## 7. Trappole
1. **Non farla vedere prima.** Un ciuffo, un riflesso nella fossa, e il telo bagnato non vale più niente. `SHADOWS_ONLY` fino al primo colpo sulla boa.
2. **Non spiegare la regola con un cartello.** Se non si capisce si sistema il faro, non si aggiunge un disegno.
3. **La luce torna sempre, appena sei sul segno.** Se una volta non torna, la fiducia è finita. Il tradimento è uno solo.
4. Niente enigma di peso: il nodo si colpisce, il telo non cade perché è bagnato (l'autore ha già detto no a pesi e livelli).
5. Il telo si disegna fra le cose trasparenti: `cast_shadow` spento, se no si fa ombra da solo, e niente altra trasparenza davanti. Il campione del bagnato vuole `hint_default_black`: senza, nasce tutto bagnato (mi è successo oggi).
6. Le lampade chiare finiscono al 40% (`luci_bianche.gd:35`): faro, proiettore e lampadine sotto un nodo `jilly_luci`.
7. Il gemello non ha collisioni né oggetti da usare, e si spegne fuori dal camerino. Mai uno scheletro dentro: la scala negativa l'ho provata solo su mesh ferme.
8. Cartoni, teste e sagome fuori dal gruppo `bambini`: `bambino_in_vista()` (`acqua_di_lei.gd:315`) la terrebbe ferma.
9. Lo spettacolo non blocca la camera e non si ripete. Chi rigioca tiene premuto «salta» e va agli ultimi dieci secondi.
10. I grandi li porta via una mano, e basta. Nessuno cade in acqua, nessuno affonda.
11. Se qualcuno vuole un urlo quando il sipario si apre: no. Il silenzio dopo il nodo è metà dell'idea.
