# Lo show di Jilly, parte 1: camerini, quinte, teatro d'ombre, fossa dell'orchestra (reparto `show_quinte`)

Base: 0.6.1. **Coordinate locali** in metri: origine al centro del bordo del palco, y 0 = palco, passerella e camerini; −z verso il telo, +z verso la platea, +x a destra di chi guarda il palco. Nel mondo l'origine è (−53,5; 0; 30), senza girare. Taglie: S un file; M uno script o una clip; L più script con regia; XL una stanza intera. **(P)** = provato oggi: conti in `show_quinte_conti.py`, scatti veri in Godot 4.7.2 in `/tmp/claude-0/s/039842774802/scratchpad/show_quinte_proto/` (forme semplici al posto dei modelli, che qui mancano). **(S)** = stima.

## 1. Diagnosi

1. **La storia dei bambini non si vede.** È il punto debole 7 dell'analisi del 15 novembre, e vale ancora: sedici Polaroid, cinque fogli, niente che si muova. Chi non raccoglie carta arriva in fondo senza sapere chi sono.
2. **Dalle pozze alla serranda ci sono 49 metri e 16 secondi di niente** (`durata_0601.md`, riga Risalita). `risalita_01.jpg`: g001_n, g002_n e g002_o sono muro rosso. `tecnici_06.jpg`: di cinque riquadri del magazzino, tre sono neri.
3. **In tutta la risalita non c'è una luce calda.** Rosso, verde, nero (`risalita_00`…`03.jpg`). Il giallo che vuol dire «qui respiri» non è mai stato insegnato, quindi non può tradire.
4. **Lei guarda solo te.** `acqua_di_lei.gd:485` e `:496`: a ogni fotogramma si gira verso il giocatore. Chi non ha altri interessi non è un personaggio, è una torretta. Non l'abbiamo mai vista voler bene a qualcosa.
5. **La luce non è mai una regola.** Si accende, si spegne, fa atmosfera. Nessuna lampada del capitolo cambia quello che puoi fare.
6. **Tu non ci sei.** `player.tscn`: tutto `cast_shadow = 0`. Mai un'ombra, mai uno specchio. Il mistero su chi sei non ha nemmeno una sagoma.
7. **Il getto non lascia traccia sulla stoffa.** Abbiamo l'arma più bagnata del genere e in giro ci sono lenzuoli dipinti (`stendardi_inseguimento.gd`) che non si bagnano.

## 2. La visione

> Ogni sera i bambini fanno il teatrino per lei. Non per gioco. Finché c'è un'ombra sul telo, lei resta dietro il telo a tenerle la mano. Quando il telo è vuoto, esce a cercare.
> Stasera il faro si accende alle tue spalle, e l'ombra sul telo è la tua. Un'altra ombra le si avvicina, le appoggia la testa sulla spalla, le accarezza la guancia: cinque dita di stoffa, da dietro. Ti volti. Quell'ombra non ha un corpo.
> Attraversi il teatro tenendo per mano, da lontano, qualcuno che crede che tu sia l'ombra. Poi la luce si spegne.

**Una regola sola: finché la tua ombra è sul telo, lei è dietro il telo con lei. Quando l'ombra sparisce, viene a cercare te.** È il pilastro 1 rovesciato: qui farsi vedere salva.
**Per tutta la zona lei è solo un'ombra.** Il corpo si vede una volta, alla fine, e sei tu che lo scopri (sezione 4).
**Tre cartoline.** (1) Dalla passerella: nero, un ferro di cavallo di lampadine morte, l'acqua che raddoppia tutto, e in fondo due ombre alte quasi tre metri mano nella mano. (2) Il camerino: una campana di medusa accesa come un lampadario, uno specchio con dentro una porta che nella stanza non c'è. (3) Il telo bagnato.

### 2.1 Posto e pianta (P)

Il volume che `regista` 3.7 dava allo show (x −46…−19, z 20,5…31) è lo stesso del deposito di `tecnici_tessera` (x −44…−18,6). Lo lascio a loro. **Il mio: x −62…−17, z 20…49,5, y −3,2…+8**: 9 stanze contro 14 volumi noti (scale, infermeria, pozze, capannone, C2, C3, oblò, deposito, vasca della parte 2), zero urti. Combacia con la tribuna di `show_vasca`, che comincia a (−48; +2,6; 19). Il primo giorno lo conferma `tests/collaudo/sonda_spazi.gd`.

```
   z    1 carattere = 1 m in x (da -62 a -17), 1 riga = 1,85 m in z
 20.0   ........*.>>>>...                              * proiettore    > scala, +2,6: parte 2
 23.7   .......~~~~~~~~~.                              ~ canale dietro il telo 13 x 2,2, fondo -3,2
 27.4   TTTTTTTTTTTTTTTTT                              T telo 16,8 x 6,2 da muro a muro
 29.3   A~==~~~~~~~~~==~#   (scala di servizio)        # traliccio caduto: il palco a destra è chiuso
 31.1   ~~==~~~~~~~~~==~:   //////////////             = passerella, 21,5 m, larga 1,6
 33.0   ~~~=~~~~~~~~~=~~:     kkkkkkkk  --             k il gemello dello specchio
 34.8   ~~~==~~~~~~~==~~:     kkkkkkkk  --             - corridoio del terzo oblò, com'è oggi
 36.7   ~~~~~=======~~~~:     kkkkkkkk  --------------  P porta degli artisti
 38.5   ~~~~~~~~~~~~~~~~:     kkkkkkkk  -----------P--  : corsia asciutta
 40.4   hhhhhhhhhhhhhhhh:     KKKKKKKKCCCCCCCCCCCCVVV  C corridoio dei camerini, V vestibolo
 42.2   hhhhhhhhhhhhhhhh:     KKKKKKKK            VVV  h 33 seggioline, platea a -0,36
 44.1   ::::::::o::::::::     KKKKKKKK                 o il faro, a 1,26 m da terra
 45.9         BBBBBLLLLLLLGGGGGGGGG                    K camerino, G guardaroba
 47.8         BBBBBLLLLLLLGGGGGGGGG                    L tana, B macchina del sole
```

| Stanza | Misure (m) | Alta | Strada |
|---|---|---|---|
| Vestibolo, corridoio | 3,3 × 3,5; 11,9 × 2,2 | 2,7 | porta degli artisti nel muro sud del corridoio dell'oblò, x −18,6, **dopo** l'oblò; C3 è chiusa dalla grata con la catena |
| Camerino della stella | 7,2 × 6,0 | 3,6 | porta a est; si esce dietro i costumi, muro sud |
| Guardaroba, tana | 8,6 × 2,9; 6,7 × 3,3 | 3,0 | verso ovest; porta della platea a x locale +6,5 |
| Teatro | 17 × 18,1 | 7,6 | platea, corsia a destra, passerella, palco a sinistra, telo |
| Dietro il telo | 17 × 7,4 | 7,6 | scala a +2,6, tribuna della parte 2 |

Ferro di cavallo: raggio 5,2 con due bracci dritti da 2,6. Dentro, 53 m² di fossa: pelo a −0,45, fondo −3,2. Canale, fossa e angoli allagati della platea sono **una sola acqua**, collegata sotto il palco: una sola `WaterBody` 17 × 17.

### 2.2 La regola dei fari, in numeri

| Cosa | Numero | Che cosa te lo dice |
|---|---|---|
| Faro acceso | 9 s, poi 1,5 s che calano | luce e carillon vengono **dalla stessa manovella**: rallentano insieme |
| Buio fra due segni | almeno 3,2 s; torna appena sei sul segno (raggio 1,1 m) | croce di nastro turchese che brilla sulle assi; quattro lampadine tiepide |
| Lei, da quando si spegne | 0,7 s la mano lascia il telo; 2 il rosa passa sotto il palco e arriva; 1 il canto muore; 0,5 silenzio; 1,6 esce; 1,6 prende: **7,4 s** | è l'avviso di 3,5 s di tutto il gioco, non un altro |
| Tu, da un segno all'altro | 4,0 m = 1,4 s; 3,4 m = 1,2 s; 8,0 m = 2,6 s, a passo | arrivi sempre prima di lei. E poi aspetti, al buio, sul segno giusto |
| Il faro torna | sott'acqua: si ferma e torna al telo; già fuori: scende in un secondo | la mano ricompare sulla stoffa |
| Getto in faccia | la ricaccia; calma 8 s (non 20) | |
| Dove non arriva | corsia, palco (4,4 m dal punto più vicino), platea | legno asciutto |

**Il terrore non è la corsa, è l'attesa.** Sei nel posto giusto, fermo, e un bambino deve girare una manovella.

### 2.3 Scaletta (circa 10 minuti la prima volta, 3 e mezzo per chi sa)

| Da | T | Che cosa succede |
|---|---|---|
| 0:00 | 2 | **1. La pioggia applaude.** Porta degli artisti, corridoio caldo |
| 1:10 | 2→4 | **2. Lo specchio dice la verità.** Camerino della stella |
| 3:10 | 4 | La foresta dei costumi; la tana, il settimo letto, la macchina del sole |
| 4:40 | 3→6 | **3. Il teatro d'ombre**, 92 s |
| 6:15 | 7 | **4. Due ombre**, 20 s |
| 6:40 | 6→8 | **5. Da un segno all'altro**: A dietro la rete, B e C senza |
| 8:00 | 3→9 | **6. La sfilata**, 10 s mano nella mano, poi il tradimento |
| 8:50 | 5→10 | **7. Il sipario bagnato** |
| 9:45 | 3 | Dietro il telo: i chiodi vuoti; la scala |

**Checkpoint** (con gli ordini per dieci chiesti da `regista`): 151 porta degli artisti, 152 tana, 153 segno A a spettacolo finito, 154 segno C, 155 palco. Lo spettacolo non si rivede mai dopo una morte. Si perdono al più 40 s.

### 2.4 Come si capisce tutto senza una parola
Lo spettacolo ti mostra che lei prende per mano le ombre. «Due ombre» ti mostra che prende per mano la tua. Il faro si sposta e lascia il telo vuoto: la grande ombra lo guarda, si volta, e il rosa entra nella fossa. Il faro si ferma sul primo segno e **aspetta**: vieni qui. Il primo tratto al buio è dietro la rete d'ottone dell'orchestra: la sua mano sbatte lì, e hai imparato senza morire. Chi non capisce: a 60 s le lampadine fanno una fila verso il segno, a 120 s il cubo batte tre colpi sul faro.

## 3. Interventi, in ordine d'importanza

### 1. La tua ombra è l'esca (la regola) · L
- **Cosa vivi.** Segno B. Il faro alle spalle, caldo. Sul telo la tua testa alta due metri, e la sua accanto. Il carillon perde un giro, un altro. La luce diventa arancione, poi un filo, poi niente. Le dita nella stoffa restano piegate un attimo, poi si tirano indietro. Tre passi nel nero, il nastro turchese sotto gli stivali. Fermo. Sotto le assi scivola qualcosa di rosa. Il canto cala. Silenzio. Il pelo dell'acqua, a due metri, si gonfia come una guancia. *Trrr.* Luce. Il telo si riempie della tua ombra, l'acqua si sgonfia, e lei torna di corsa da te. Da quell'altro.
- **Come.** `scripts/show/ombra_esca.gd` tiene lo stato (SPETTACOLO, SEGNO, CALA, BUIO, SFILATA, FINE) e comanda `AcquaDiLei` con quello che c'è già: `partenza_luce` = un marker nel canale, cinque `punti_uscita` a raggio 2,6, `portata` 3, `acque` = fossa e canale, `chiama()` al buio e `manda_via(0.4)` quando torna il faro (fa già le due cose: spegne la luce se è sotto, la fa scendere se è fuori). Il motore comune non si tocca.
- **Il faro** è `scripts/show/seguipersona.gd`, lo stesso nodo che serve alla parte 2: `SpotLight3D` in (0; 0,9; 15,2), cono 9°, ombre accese, sagoma d'iride. **Perché così basso: (P)** da lassù la tua ombra cadrebbe in acqua. A 1,26 m da terra passa sopra le seggioline e la tua ombra sta sempre sul telo: alta 1,95 m al segno A, 2,35 al B, 2,79 al C, 2,94 al centro, sempre fra −6,9 e +8,1 di larghezza su un telo che arriva a 8,4.
- **Il corpo-ombra** è il `corpo.tscn` di `mani`, tutto `SHADOWS_ONLY`: giacca, zaino, lancia che segue lo sguardo.
- **Costo** (S) 0,7 ms, due sole luci con ombra (faro e proiettore), come chiede `luce`. **Rischio** 3: deve leggersi al primo giro. **Prova.** `tests/test_show_fossa.gd` col giocatore vero: chi va da segno a segno non viene mai preso; chi si ferma a metà sì, a 7,4 s; 200 traversate a semi diversi; `scatti_show_quinte.gd` dai tre segni, accesi e spenti.
- **Tocca** l'idea approvata «passi da un faro all'altro»: è lei, con un perché. **Indietro:** `letale = false` (solo paura) o `esca = false` (fari fermi, sempre accesi).

### 2. Il teatro d'ombre · L
- **Cosa vivi.** Una platea di seggioline rosse alte trenta centimetri. Nel mezzo, in seconda fila, una sedia da grandi. Ti siedi, o le resti vicino due secondi: comincia. Puoi alzarti, girarti, andartene. Non se ne va nessuno.

| Secondi | Sul telo | Come è mosso | Luce e suono |
|---|---|---|---|
| 0-4 | Una macchia sfocata. L'ombra di una mano piccola, alta quasi due metri, gira una rotella: il bordo diventa netto | sfocatura da 24 a 1,5 px in 1,2 s | *trrr* della manovella, ventola |
| 4-8 | Tre dita, due, una. Dal basso sale una riga d'acqua, sbatte, si calma **storta come la nave** | teglia sulla lavagna luminosa; piano dell'acqua da `nave_moto` | il carillon prende velocità |
| 8-22 | **La festa.** Una nave su una bacchetta, oblò di carta di caramella gialla, rosa, turchese. Quattro grandi e sei piccoli saltano sul ponte. A prua una bambolina con un occhio solo, ferma | cartoni snodati coi fermacampione; colori = gelatina nella lastra | sigla intera, giallo |
| 22-34 | **L'onda.** La mano scuote la teglia. Due lampi: un cartoncino davanti alla lampada. Dietro la nave sale una cresta arricciata, alta quattro metri. La nave si piega a metà. Gli oblò si spengono uno a uno | onda su due bacchette, nave con la cerniera | la manovella perde colpi |
| 34-50 | **I soli.** Tutto blu. La mano entra dall'alto, enorme, e porta via i grandi: 36, 39, 42. L'ultimo, a 46, saluta. I sei fanno un passo e si toccano | la stessa mano di prima, col guanto della muta | niente musica: acqua, un colpo di tosse |
| 50-54 | Dal bordo di sotto filtra rosa. **Non è la lampada.** Sale una campana, poi dei capelli | è lei, vera, nel canale | il blu diventa viola |
| 54-68 | **Le mani.** Nessuna bacchetta, nessuna mano. I sei alzano la testa. Un nastro per ognuno, una nota per nastro | cartoni nella lastra, nastri veri | Mi Sol Do Si La Sol a 56, 58, 60, 62, 64, 66: la prima battuta della sigla ha **sei** note |
| 68-72 | Scende un settimo nastro. Resta aperto, girato verso la platea | tentacolo lungo | un La che cala. È il tuo |
| 72-80 | (idea di `regista`) L'omino arancione entra; lei lo abbraccia e lo rimette al bordo. Tante volte quante sei morto, al più quattro. Mai morto: aspetta | conta di `GameState.morti_totali` | lo scatto della manovella |
| 80-88 | La mano torna per togliere anche lei, come i grandi. Prende un nastro, tira. La stoffa viene dietro. **Non si stacca.** La mano molla e scappa. La testa si gira verso di te, e nel nero si accende un disco rosa | rigonfio del telo sulle sue dita | silenzio, un ronzio |
| 88-92 | La lampada muore. La manovella rallenta, cinque note, si ferma **una prima della fine** | | buio; la pioggia per due secondi è un applauso, poi è pioggia |

- **Come è fatto: vero.** Tre strati. (a) `lastra.gd`: un `SubViewport` 2D da 1680 × 620 coi cartoni animati da `AnimationPlayer`, l'acqua (le normali che l'addon ha già) e le gelatine. (b) `shaders/show/telo_ombre.gdshader` sul telo: nella funzione `light()` la luce che arriva **da dietro** passa attraverso la stoffa, filtrata dalla lastra e moltiplicata per l'ombra vera. (c) Lei, il modello vero, fra lampada e telo: si sfoca lontana, si affila quando si avvicina. Il telo è di lenzuoli cuciti, con la catena di `assets_src/stendardi/`; pieghe nel vertex shader, più tredici «palle» che lo gonfiano da dietro dove premono palmo e dita.
- **(P)** Funziona: `1_le_mani.jpg` è una luce vera con ombre dietro il telo, i cartoni della lastra e un corpo 3D, più il riflesso nella fossa. Dalla sedia il telo riempie il 60% della larghezza dello schermo a 62° di campo, il 78% se la camera stringe a 50° mentre guardi.
- **Costo** (S) 0,8 ms, 6 MB; il `SubViewport` si aggiorna solo durante lo spettacolo. **Rischio** 2. **Prova.** Foglio di 13 fotogrammi, uno per riga; al preset basso l'ombra di lei c'è ancora (`grafica_priorita_ombra` = 0 sulle due lampade). **Tocca** niente: è l'idea approvata. **Indietro:** `spettacolo = false`, si parte dal segno A.

### 3. Due ombre, la sfilata, il tradimento · L
- **Due ombre** (colpo 7 di `regista`, 20 s). *Clac*, alle tue spalle. Sul telo c'è un uomo alto due metri e settanta, con uno zaino. Alzi la lancia, la alza. Da destra ne arriva un'altra: i capelli, la campana. Appoggia la testa sulla sua spalla. Una mano preme la stoffa da dietro, proprio sulla guancia della tua ombra. **La tua ombra è rosa, la sua è d'oro, e dove si toccano è nero**: sono due lampade una contro l'altra, e ognuna riempie l'ombra dell'altra.
- **La sfilata.** Segno C. Stavolta il faro non si spegne: si muove, piano, a 0,9 m/s, e aspetta che tu lo segua. Le due ombre camminano mano nella mano per dodici metri di lenzuola, da destra a sinistra. Le lampadine si accendono sotto i tuoi piedi. A metà la manovella si inceppa: due secondi e mezzo fermi. Lei tira appena; una piega corre nella stoffa fino alla mano della tua ombra. Tu non la senti. Vorresti sentirla.
- **Il tradimento.** Zoccoletti in cabina, una risatina, *clac*. Nero. Le cinque dita restano nella stoffa 0,7 s, chiuse su niente. Otto metri di passerella, un'asse mancante, e il rosa che parte.
- **Come.** Una clip nuova, `per_mano` (4 s in ciclo), e `carezza` (3 s) in `medusa_show.res`, la libreria della parte 2; il resto c'è. Lei nel canale sta a `(x_ombra + 1,15) / 1,36`, quindi le mani combaciano sempre. Finché dura la regola è `SHADOWS_ONLY`: nessuno la vede di sbieco. **Contesto una cosa al regista:** la vuole nella fossa, davanti a te. **(P)** `2_due_ombre.jpg`: i tuoi occhi e il faro sono quasi sulla stessa linea, quindi il suo corpo coprirebbe la sua ombra. Dietro il telo l'ombra è libera, e un'ombra senza corpo fa più paura.
- **Costo** zero in più. **Rischio** 3: il passo della sfilata; se esci dal faro valgono le regole del buio. **Prova.** Test: a passo normale si resta nel cono per tutta la sfilata; dal tradimento al palco margine di almeno 1,5 s; foglio di 8 fotogrammi. **Tocca** «l'agnellino non si vede mentre ostacola»: solo due buchi neri e una macchia rosa dietro la rete. **Indietro:** `sfilata = false`: un quarto segno fermo.

### 4. Lo specchio dice la verità · L
- **Cosa vivi.** Due minuti di stanza chiusa. Uno specchio lungo tre metri e sessanta, ventidue lampadine. Colpisci il pulsante: si accendono una a una, *mi, sol, do*. Dentro c'è la stanza, uguale. C'è il lampadario, ci sono i costumi. Non ci sei tu. Ti avvicini, il tuo fiato appanna il vetro: ci sei, ma lo specchio non lo dice. Poi guardi meglio. Dentro lo specchio, dietro i costumi, **c'è una porta aperta, con la luce calda**. Ti volti. Solo costumi. Torni allo specchio: porta. La nave pende, gli attaccapanni scorrono tutti insieme sul bastone, e per due secondi la porta c'è davvero.
- **Come.** Niente riflesso calcolato: dietro il vetro c'è la stanza gemella, le stesse mesh con `scale.z = −1` attorno al muro, e `specchio_gemello.gd` con la lista delle differenze (costumi aperti, porta, un occhio che non si chiude). **(P)** `6_specchio.jpg` e `6b_stanza_vera.jpg`: Godot gira da solo le facce, luci e ombre tornano. Luci del gemello su uno strato a parte (`Strati`). Fiato: una macchia nello shader del vetro, `vetro_sporco.gdshader` esteso, ogni 4 s sotto gli 80 cm. È vetro appoggiato a uno spazio vuoto: niente `SubViewport`, nitido a ogni preset.
- **Costo** (S) 1 ms solo lì, memoria quasi zero (mesh condivise). **Rischio** 2. **Prova.** Due scatti dallo stesso punto, stanza e specchio: spigoli entro l'1%; test: gemello spento fuori dal camerino. Aiuti a 60 s (i costumi si gonfiano: c'è aria) e a 120 s (quattro colpi da dietro). **Tocca** niente. Non si ripete lo specchio di `interni`: quello mostra com'era, questo com'è. **Indietro:** `gemello = false`, porta in vista.

### 5. La sala nera · XL
- **Cosa vivi.** Entri di lato, al buio. Non vedi un teatro: vedi due file di lampadine morte che si incontrano nell'acqua. Leggii che spuntano dal pelo. Una grancassa a galla, che batte contro il muro a ogni rollio. Sopra, un telo pallido, cucito da mani piccole, che respira.
- **Come.** `scenes/show/quinte_show.tscn`, costruita a pezzi da `quinte_show.gd` come `stanza_pozze.gd`, nel thread dalle pozze in poi; alla porta degli artisti si scaricano fiume, disegni, infermeria e pozze (`_togli_stanze()` c'è già). `AttesaZone` tiene chiusa la porta finché non è pronta. Assi, velluto rosso marcio, ottone, moquette. Acqua: `planar_reflection_on_high = true` (scritto e mai usato), SSR al medio, cubemap al basso. Strumenti da bambini nella fossa: grancassa, xilofono, trombetta, otto leggii.
- **Costo** (S) tetto 12 ms all'alto (riflesso 1,6, nebbia 1, ombre 0,9), 700 mila triangoli, 130 MB in video, **20 MB nel pacchetto**. **Rischio** 3. **Prova.** Cartolina 1 nei tre preset, `controllo_posizionamento.gd` nei cinque stati, test della memoria. **Tocca** la strada: C3 si chiude con la grata verde (la stessa scelta del 21 ottobre). **Indietro:** `RisalitaGioco.show_attivo = false`: porta degli artisti chiusa, C3 aperta, tutto com'è oggi.

### 6. La pioggia che applaude · M
- **Cosa vivi.** Dopo dieci minuti di rosso, moquette e lampadine gialle. Sei porte basse, sei stelle d'ottone a novanta centimetri da terra, e sotto ogni stella un pastello: un cubo, un agnello, rosso, verde, viola, blu. Davanti a ogni porta un paio di scarpe, punte al muro. Le lampadine si accendono due metri davanti a te e si spengono dietro. Più vai avanti, più la pioggia sullo scafo somiglia a un applauso. Una sala piena. Apri l'ultima porta. È pioggia.
- **Come.** `pioggia_applauso_loop`: gli stessi istanti delle gocce di `pioggia_cupola_loop`, ma ogni goccia è un battito di mani; si incrociano con la distanza, quindi l'orecchio non trova mai il passaggio. `FlickerLight` per le lampadine. **Costo** 0,3 ms, 1 MB. **Rischio** 1. **Prova.** Scatto dal vestibolo, spettro dei due file a confronto. **Indietro:** solo pioggia.

### 7. I pezzi di ricambio · M
- **Cosa vivi.** Il camerino di una bambola alta quattro metri e mezzo. Al centro, appesa a una catena, **la sua campana di ricambio, accesa da dentro**: le nervature girano sui muri col rollio. Nove mani di vinile in ordine di misura. Sei occhi di vetro in un portauova gigante, con la palpebra a peso delle bambole: la nave pende e si chiudono tutti insieme, pende di là e si riaprono. Uno è sempre in ritardo. Di spalle, li senti: *tic*.
- **E le bocche.** Lei non ha bocca, e per lo spettacolo gliene facevano indossare una. Su una rastrelliera, con la ventosa dietro: una «o», un bacio, una linguaccia. Il quarto gancio è vuoto. Sotto, sulla polvere, la forma di un sorriso.
- **Come.** Campana, occhi e mani vengono da `medusa.glb` (superficie 2 di `Medusa`, `Medusa_Occhio`, `Medusa_Mani`); `occhi_ricambio.gd` legge `nave_moto`. Bocche: Blender, 2 mila triangoli in tutto. **Costo** 0,4 ms con una omni con ombre. **Rischio** 1. **Prova.** Scatto agli estremi del rollio, sei palpebre. **Tocca** «le lucine sugli oggetti» bocciate il 23 ottobre: il sorriso mancante non è illuminato.

### 8. Un nastro non è un nastro · M
- **Cosa vivi.** Dietro la porta, otto metri di costumi appesi: tutù di plastica, maniche, centoquaranta nastri magenta bagnati. Una corsia di un metro e dieci in mezzo. Ti sfiorano le spalle e tornano su. A metà, uno a sinistra non torna. Scivola giù dal bastone, senza fretta, e si infila in un tombino. Il tombino richiude il pelo.
- **Come.** Un MultiMesh; `costumi.gdshader` li apre attorno al giocatore (0,6 m) e al getto, con ritardo e rimbalzo. Corsia libera fino a 2,1 m: niente davanti alla faccia. Il nastro vero usa `medusa_tentacoli_bagnata.tres`; il tombino, 45 cm, è acqua della fossa, quindi la regola regge. Non prende mai. **Costo** 0,3 ms. **Rischio** 1. **Prova.** Scatti a metà corsia; `varchi` verde. **Indietro:** `nastro_vero = false`.

### 9. La tana e la macchina del sole · M
- **Cosa vivi.** Sei lettini di giubbotti di salvataggio. Il settimo è lungo quanto te, rifatto da poco. Un tavolo coi ritagli: un foglio di cartone coi **buchi** della nave, dell'onda, dei sei, dei quattro grandi. Dietro una rete, il cubo ha costruito il sole: un telaio di bicicletta, una dinamo, un carillon e un faro, tutti sulla stessa catena. Il filamento è ancora arancione.
- **Come.** Arredo e quattro mesh; la catena gira davvero quando il faro è acceso, e dalla platea si vede la sagoma quadrata che pedala con le mani. È la stanza della Polaroid 15: lanterna e tessere sul pavimento. **Costo** poco. **Rischio** 1. **Prova.** Scatto dalla porta. Sagoma fuori dal gruppo `bambini`. **Tocca** il settimo letto chiesto da `regista` e `luce`.

### 10. Morire in ombra · M
- **Cosa vivi.** Le braccia arrivano da dietro e ti sollevano, col viso verso il telo. Il faro si riaccende. Sul telo c'è la tua ombra con gli stivali per aria, e la sua che la avvolge. Diventano una cosa sola. La grande cammina fino al bordo, posa giù la piccola, le dà due colpetti in testa. Lì ricominci. 3,2 s la prima volta; poi solo l'abbraccio, 1,1.
- **Come.** Un ramo in `death_sequence.gd` accanto a `camera_morte`; clip `abbraccia` della parte 2. Lei sta alle spalle della camera, quindi le due ombre si vedono intere. È «ti rimette a posto» del regista, visto succedere. **Rischio** 2. **Prova.** Foglio a 0,4 1,2 2,2 3,0 s. **Tocca** l'urlo e il glitch, solo qui. **Indietro:** scena di oggi.

### 11. Il suono è la manovella · M
- **Come.** Un solo `carillon_manovella` con `pitch_scale` legato ai giri: rallenta e scende di tono come una manovella vera. La sigla riprende sempre da dove si era fermata, mai da capo e mai in ciclo, e **non arriva mai all'ultima nota**, che è della parte 2. Nel buio parla solo la nave: rollio, grancassa, assi. Canto e silenzio sono quelli di `AcquaDiLei`. **Costo** 1 MB, con `carillon()` di `genera_musica.py`. **Rischio** 1. **Prova.** Un test: a faro spento nessuna musica entro 0,2 s; nessun file finisce sul Do.

**Ordine.** (a) Stanza grigia, faro, telo e regola col giocatore vero: se a 20 persone finte e a una vera non è chiara in due minuti, si rifà. (b) Shader del telo e lastra, cartolina 1. (c) In parallelo: clip, cartoni, suoni. (d) Camerino e gemello. (e) Spettacolo e sipario bagnato. (f) Corridoio, guardaroba, tana, arredo. (g) Morte, partenze F9 «Camerini» e «Passerella», posizionamento, collaudo.
**Se si taglia**, in quest'ordine: il nastro vero, la morte in ombra (resta quella comune), le righe 72-80 dello spettacolo, le scarpe. Mai il telo, la sfilata, il sipario bagnato.

## 4. L'idea che nessuno si aspetta: il sipario bagnato

**La stoffa bagnata diventa trasparente, e il bersaglio da colpire è al centro del telo.**

Sei sul palco, asciutto, salvo. Fra le assi, sotto i tuoi stivali, passa una luce rosa e va **dietro** il telo. Il faro torna, fermo: un disco, la tua ombra a grandezza naturale, e al centro, a un metro e novanta da terra, il nodo che tiene chiuso il sipario, una boa a strisce. I sei cartoni dello spettacolo salgono dal bordo di sotto, ti si mettono accanto, tre per parte, e ti prendono per mano. È il disegno che ti daranno alla fine del capitolo, e non lo sai ancora. Poi abbassano la testa, tutti insieme, e scendono in fretta.

La boa è un bersaglio. È quello che hai fatto cinquanta volte. Spari.

L'acqua prende la boa e bagna i lenzuoli attorno. Il cotone scurisce. Poi non è più bianco: è un vetro sporco. Nel vetro c'è del rosa. C'è un cerchio. **C'è un occhio largo mezzo metro, a venti centimetri dalla stoffa, che guarda la tua ombra.** Tu stai ancora sparando. Una colata scende dritta sotto l'occhio e scopre un sorriso. È di plastica. Se l'è messo al contrario.

La pupilla lascia l'ombra e trova te. Due mani si allargano nella stoffa ai lati del viso. Il nodo cede.

I due teli scappano di lato. Non c'è nessuno. L'acqua nel canale si richiude, e sopra, che gira piano, c'è il sorriso.

- **Perché è sua di questo gioco.** Lo spavento non arriva: lo scopri tu, con l'unica cosa che sai fare, nel punto preciso in cui stai mirando. Non è un volto che salta addosso. E la seconda volta che giochi non riesci a non pensarci.
- **Come.** Il telo ha un `WaterHitbox`. Ogni colpo stampa una macchia in una `Image` 692 × 256 a un canale, passata con `ImageTexture.update()` al più 15 volte al secondo, la stessa tecnica di `Lavabile` di `meccaniche`; le colate scendono di un punto per passata. Nello shader il bagnato scurisce la stoffa, la liscia, e porta `ALPHA` da 1 a 0,3. Lei è `LeiOblo` nella posa `schiacciata`, **che c'è già**: si mette il telo al posto del vetro. Mani e viso gonfiano la stoffa leggendo le ossa vere. Il sorriso è un `BoneAttachment3D` sulla testa. Prima di questo momento il telo si bagna e si scurisce, ma resta opaco.
- **(P)** `5_bagnato.jpg`: macchia, colate, occhio, dita nella stoffa, in un solo passaggio. **Costo** (S) 0,5 ms, 200 KB. **Taglia** M. **Rischio** 2: chi spara di lato; la macchia allora cola verso il centro, e dopo tre secondi il nodo cede comunque.
- **Prova.** Foglio a 0, 0,4, 0,9, 1,5, 2,4 s dal primo colpo; nel test l'occhio è entro 6° dal mirino a 1 s; con «riduci lampi» niente cambia, perché non lampeggia niente.
- **Dopo.** Dietro il telo la lavagna luminosa è ancora accesa, su un carrello dell'infermeria, con una teglia d'acqua rosa. Al muro, come in officina, ogni cartone ha il suo contorno a pastello e il suo chiodo: la nave, l'onda, i sei, i quattro grandi. C'è il chiodo dell'omino arancione. **Il contorno della medusa non c'è: nessuno l'ha mai ritagliata.** Sei paia di orme bagnate salgono la scala, a +2,6. Di là comincia la parte 2.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Telo di lenzuoli cuciti, cartoni (nave, onda, 6 piccoli, 4 grandi, omino, mano), stelle, croci di nastro | `assets_src/stendardi/teli.py`, `sagome_club/`, `scarabocchi/pastello.py`: niente immagini IA |
| Seggiolina, leggio, grancassa, xilofono, tutù, faro da teatro, telaio con dinamo, lavagna luminosa, scarpe (3 modelli) | Meshy, al più 6 mila triangoli l'uno |
| Passerella, traliccio, porta con stella, rete d'ottone, rastrelliera con le 4 bocche, portauova, bastone e attaccapanni | Blender e codice |
| Assi, velluto, moquette, ottone, cotone | ambientCG e Poly Haven, 1024 |
| Clip di lei: `carezza`, `per_mano` | `tools/blender/medusa_show.py`, con la parte 2 |
| Suoni: carillon a manovella, pioggia-applauso, dinamo, stoffa bagnata, nodo che cede, palpebre, attaccapanni | `assets_src/audio/`, Kenney CC0 |

**Riuso, già nel repository.** `medusa.glb` coi materiali bagnati e `medusa_inseguimento.res` (`sale_dall_acqua`, `incombe`, `presa`, `respinta`, `scende`, `oblo_schiacciata`); `LeiOblo`, `AcquaDiLei`, `MorbidezzaLei`; `infermeria/carrello_A`, `lampada_tavolo_B`, `sedia_A`, `orsetto_N`, `trenino_N`; `testa_mascotte.glb` (nove teste in platea, idea di `bambini_squalo`); `jilly/manifesto_rovinato.glb`; `fiume_lento/salvagente`, `transenna`, `ciabatta`; `dettagli/gltf/cavi`, `catene_corde`, `lampade`; `lampada_gabbia.glb`; `pastello.glb`, `impronta_sx/dx`; la grata con catena; suoni `faro_acceso`, `faro_ronzio_loop`, `zampette_condotto`, `passo_agnellino`, `lei_insegue_grata`, `nave_gemito`.

## 6. Cosa mi serve dagli altri

- **show_vasca**: `seguipersona.gd` e `medusa_show.res` in comune; l'ingresso da un varco a (−50; +2,6; 19,8). Io non uso applausi di lei: i vostri valgono di più. La spina e la mia luce spenta sono lo stesso scherzo due volte: da voi lui stacca la **musica**, da me la **luce**.
- **zone** e **tecnici_tessera**: il volume di 2.1 al posto di quello del regista; C3 chiusa. **regista**: colpo 7 con lei dietro il telo; modo COPIONE durante spettacolo, sfilata e sipario; nessun evento suo nella fossa.
- **mani**: `corpo.tscn` come ombra, gesto che scosta i costumi, le spalle che si alzano al tradimento. **meccaniche**: gittata del getto fino al telo dal palco; acqua viva nella fossa: con la lampada scoperta al buio lei parte 0,7 s prima. **bambini_squalo**: sagoma del cubo che gira la manovella, i quattro nelle teste, risatina, fuori dal gruppo `bambini`.
- **jilly_corpo**: due clip lette solo come sagoma; il viso della posa `schiacciata` da reggere a 1,4 m; petto coperto dai nastri. **jilly_mente**: al buio testa sotto, ti sente: fermo sul segno non ti trova. «La nota» nel corridoio passa dal tombino del vestibolo.
- **luce**: due ombre in movimento, mie; `grafica_priorita_ombra` 0; giallo caldo comune. **atmosfera**: `nave_moto` per attaccapanni, palpebre, acqua della teglia, telo. **acqua**: una massa sola 17 × 17, specchio planare con l'ambiente della zona. **materiali**: cotone asciutto e bagnato, velluto, ottone. **post_camera**: campo da 62 a 50° mentre guardi lo spettacolo, con l'opzione per spegnerlo.
- **audio**: `pitch_scale` a comando sul carillon, `Audio.silenzio()`. **racconto**: i sei più il settimo, il sorriso, i chiodi. **interfaccia**: solo il disegnino «siediti». **tecnica**: ordini per dieci, shader del telo e dei costumi nel riscaldamento, `AttesaZone(&"show_quinte")`, partenze F9. **menu** e **apertura**: mostrare presto una bocca di plastica che sorride, per esempio nella VHS: qui si paga.

## 7. Trappole

1. **Non farla vedere prima.** Un piede, un ciuffo, un riflesso nella fossa, e il telo bagnato non vale più niente. `SHADOWS_ONLY` fino al primo colpo sulla boa.
2. **Non spiegare la regola con un cartello.** Se non si capisce, si sistema il faro, non si aggiunge un disegno.
3. **Mai accorciare il buio per fare effetto, mai allungarlo.** 3,2 s, e la luce torna appena sei sul segno. Se una volta non torna, la fiducia è finita: il tradimento è uno solo.
4. Niente enigma di peso: il nodo si colpisce, il telo non cade perché è bagnato (l'autore ha già detto no a pesi e livelli).
5. Il telo sta nel passaggio trasparente: `cast_shadow` spento, se no si fa ombra da solo; niente altra superficie trasparente davanti.
6. `sampler2D` del bagnato con `hint_default_black`: senza, il telo nasce tutto bagnato (mi è successo oggi).
7. Le lampade chiare finiscono al 40% (`luci_bianche.gd:35`): faro, proiettore e lampadine sotto un nodo `jilly_luci`.
8. Il gemello non ha collisioni, non ha interattivi e si spegne fuori dal camerino. Mai uno scheletro o una IK dentro: la scala negativa l'ho provata solo su mesh ferme.
9. Cartoni, teste e sagome fuori dal gruppo `bambini`: `bambino_in_vista()` (`acqua_di_lei.gd:315`) la terrebbe ferma.
10. Lo spettacolo non blocca la camera e non si ripete. Chi rigioca tiene premuto «salta» e va agli ultimi dieci secondi.
11. Le figure dei grandi che spariscono: una mano le porta via, e basta. Nessuna cade in acqua, nessuna affonda.
12. Una sola paura grossa per zona. Se qualcuno vuole un urlo quando il sipario si apre: no. Il silenzio dopo il nodo è metà dell'idea.
