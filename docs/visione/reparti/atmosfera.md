# Atmosfera viva: la nave respira

Reparto `atmosfera`, 24 dicembre, sulla 0.6.1. **(P)** provato in un prototipo con Godot 4.7.2 e i modelli veri della sala; **(M)** misurato sui file o calcolato; **(S)** stimato, da misurare in gioco. Taglie: S un file, M uno shader o uno strumento, L un sistema intero.
Prototipo, shader e scatti in `/tmp/claude-0/s/039842774802/scratchpad/atmosfera_prova/` (`nave/*.gdshader`, `prova.gd`, `scatti/*.jpg`): da copiare in `labs/nave/` il primo giorno, lo scratchpad non dura. Da guardare subito: `ingresso_lampo.jpg`, `ovest_lampo.jpg`, e `vasca_a.jpg` accanto a `vasca_b.jpg`.

## 1. Diagnosi
1. **La nave non si muove.** In tutto il codice la parola «rollio» c'è una volta sola, per un gommone (`sala_sottomarino.gd:3498`). Lampade, acqua, tende, catene e porte stanno ferme per 45 minuti dentro una tempesta. L'acqua ha onde di 5-6 mm (`water_body.gd:226`).
2. **Tre lampi che non si conoscono.** `Tempesta` vive solo nella sala e nel menu (`look_sala.gd:338`). Nella torre il lampo è una lampadina che scatta in una stanza senza finestre, senza tuono (`sala_torre.gd:815`). Al risveglio ce n'è un terzo (`risveglio_squalo.gd:551`). Le altre zone della tempesta non sanno niente.
3. **Quarantuno oblò ciechi.** La sala ne ha 22 a ovest e 19 a est, 21 all'altezza degli occhi (M, mesh `sala_obloi`): dischi neri in ogni scatto (`sala_accesa_05` g034 e g036, `sala_accesa_02` g011_o). Nel tunnel, che sta sotto il mare, sono pastiglie azzurre a tinta unita (`sala_sottomarino.gd:2119`, `sottomarino_01`).
4. **La cupola è rotta e non ci piove.** Il modello ha otto lastre rotte con le schegge a terra, «lì piove dentro» (`tools/blender/ambiente_sala.py:114`). In gioco cadono quattro gocce, in altri punti (`look_sala.gd:663`).
5. **Non c'è aria.** La polvere è in una stanza sola (`look_sala.gd:658`). In interni, Risalita, condotte e tunnel né polvere, né vapore, né foschia: il rosso è una parete piatta (`interni_01` g002, `risalita_00` g001), il buio è nero (`tecnici_00`).
6. **Il cielo finisce all'orizzonte.** `cielo_tempesta.gdshader:30` blocca l'altezza a zero: sotto non c'è il mare, c'è una tenda di strisce (`torre_00` g000_o, `tecnici_05` g029).
7. **Il fulmine arriva al 40%.** `luci_bianche.gd:176` lo conta fra le luci bianche (saturazione 0,26, la soglia è 0,30): 7,0 diventa 2,8. E può fare quattro lampi in meno di mezzo secondo (`tempesta.gd:100`): troppi per chi è fotosensibile.
8. **È già tutto appeso, e fermo:** catena di lampade della torre (`sala_torre.gd:1657`), teli e festone della sala, secchio gigante sul suo perno, stendardi, tenda e flebo dell'infermeria, salvagenti, l'anta dell'armadietto, le pale della camera delle onde.

## 2. La visione
La stanza mente: dritta, ferma, bullonata. La gravità no. Tutto quello che non è avvitato la segue, e la segue insieme: lampade, acqua, tende, pioggia, porte, il mare dietro il vetro. Vanno a sinistra, si fermano, tornano. Dopo dieci minuti non lo vedi più. Il tuo corpo sì.

Poi, in fondo al corridoio, una lampada sola pende dalla parte sbagliata.

**L'unisono è la nave. Quello che va fuori tempo è lei.** È la grammatica di tutto il reparto: nessun mostro, nessun suono, una cosa sola che non segue le altre. E la tempesta non è il tempo che fa: è il suo umore. Quando la spruzzi, due secondi dopo il mare colpisce la nave. Quando canta, si calma. Alla fine, quando ha avuto quello che voleva, smette.

## 3. Interventi
### 3.0 L'arco della tempesta
`forza` va da 0 a 1 e la comanda la curva del `regista`: questi sono i valori di partenza, sui suoi minuti. Rollio vero in gradi = `0,35 + 3,15·forza^1,25` (0,25 fa 0,9°; 0,5 fa 1,7°; 1 fa 3,5°). Fulmini da uno ogni 28 s a 5 km fino a uno ogni 7 s a 300 m (numeri di `luce`).

| Minuti | Zona | forza | L'aria | Il segno della nave |
|---|---|---|---|---|
| | Menu | 0,35, un colpo a 14 s; 0 all'alba | pioggia sul vetro | pende tutto, lei no |
| 0-7 | Risveglio, interni | 0,25 | polvere secca, il tuo fiato | la lampada, il primo oblò che va sotto, le porte |
| 7-18 | Sala, piscina, onde | 0,35 | nebbiolina sotto gli otto buchi | 34 finestre, colonne di pioggia, l'ombra della cupola che cammina |
| 18-21,5 | Sala pompe | 0,30, poi 1,0 per 9 s alla leva | vapore a respiri dalle grate | catene e pale; la prima grande onda è il suo risveglio |
| 21,5-55 | Rapide, fiume, disegni, pozze | 0,45 | spore, foschia a mezza gamba | lampade a gabbia, tende, barche |
| 44,5-49,5 | Infermeria | 0,05 per due minuti, poi 0,45 | vapore fermo | niente si muove: è il riposo del `regista` |
| 55-78,5 | Show, magazzino | 0,50 | polvere nei fari, film che scintilla | sipario, fari appesi, bancali |
| 78,5-81,5 | Sala al buio | 0,65 | piove dappertutto | **il mare trattiene il fiato** (sezione 4) |
| 81,5-85,5 | Acquari, portone | 0,20 | verde degli acquari, aria ferma | il mare si è sfogato: quasi fermo, e lei non c'è |
| 85,5-96 | Torre, condotte | 0,80, poi 0,85 | pioggia nel vuoto | la catena in risonanza, gli stendardi |
| 96-108 | Tunnel, stazione | 0,60 più lento; stazione 0,05 | neve marina | scafo che scricchiola, alghe negli oblò |
| 108-110 | Finale | da 1,0 a 0 in un secondo | niente | tutto a piombo, di colpo |

### 3.1 `Nave`: un respiro solo per tutto il gioco · L · prima build
- **Vivi.** Primi trenta secondi, a terra. La lampada sopra di te pende a sinistra, resta, torna. L'acqua sul pavimento fa lo stesso, e ti arriva alla mano. Nessuno te lo spiega: sai che sei su una nave, e che va male.
- **Come.** `addons/grafica/nave/nave.gd`, autoload dopo `WaterManager`, `process_priority` −950. Un orologio, un angolo, un vettore: `giu`, la verticale vera nello spazio della nave. Il livello non si muove mai: né collisioni, né gravità, né giocatore. Il moto è una funzione del tempo, senza caso: `u(t) = (0,72 + 0,28·sin(2πt/53)) · (0,74·sin(2πt/10,7) + 0,26·sin(2πt/7,3 + 1,3))`. Due ore calcolate (M): mai oltre 1, un fine corsa ogni 5,3 s; quelli forti, dove geme il metallo, uno ogni 24 s e mai più di 65 s di vuoto: è il passo che chiede il `regista`. `ZonaNave` (Area3D copiata da `ZonaNebbiaViola`, `controlla_subito()` compreso) dà a ogni stanza forza e aria.
- **Costo** CPU 0,05 ms (S). **Rischio** 2. **Prova** `test_nave.gd`: stesso `t`, stesso angolo; limiti rispettati in due ore; `Nave.ferma(t)` blocca la nave per scatti e controlli, come `ferma_gommoni()`. **Tocca** niente. **Indietro** `Nave.attiva = false`.

### 3.2 Tutto pende insieme, e una cosa no · M · prima build
- **Vivi.** Corridoio di servizio, cinque lampade a gabbia. Vanno e vengono, e le ombre dei tubi con loro. La terza è ferma. Ci passi sotto con gli occhi in su. Dopo tre metri, alle tue spalle, ricomincia. Nient'altro.
- **Come.** `Appeso` (RefCounted, tutti in un ciclo dentro `Nave`): nodo, perno, lunghezza, guadagno 2,5, limite 9°, molla smorzata. Solo entro 30 m, al più 40 alla volta. Cavi, teli, alghe e corde li muove il vertex shader (`nave_appeso()` in `nave_comune.gdshaderinc`), senza script. `Nave.sfasa(appeso, &"ferma" | &"contro" | &"verso", secondi)` è lo strumento del regista: al più due volte per zona, mai a caso. Si comincia dagli otto oggetti della diagnosi, che ci sono già.
- **La catena della torre** è lunga 28,2 m (M): per natura oscilla in 10,6 s, quasi come la nave, e va in risonanza da sola. Con 2,7° di nave arriverebbe a 6,2° di catena, con due secondi e mezzo di ritardo (M, simulata). Il vuoto intorno è di almeno 2,38 m (M), quindi si ferma a 4,5°: tre grappoli di lampade che spazzano più di quattro metri di pozzo, e le ombre degli scivoli ti girano addosso mentre salti.
- **Costo** 0,2 ms di CPU, 0,6 di GPU: al massimo due luci in movimento con le ombre (limite di `luce`), le altre `BAKE_DISABLED` e senza ombra. **Rischio** 2: compenetrazioni agli estremi. **Prova** due stati nuovi in `controllo_posizionamento.gd`, `nave_sinistra` e `nave_destra`; foglio di tre scatti per zona (−1, 0, +1). **Tocca** le lampade ferme di oggi: energia e colore restano quelli. **Indietro** guadagno 0.

### 3.3 Trentaquattro finestre sul mare · M · prima build
- **Vivi.** Sala, lato ovest. Undici oblò in fila all'altezza degli occhi. L'orizzonte è storto e si raddrizza. Poi il mare sale, tutto insieme, vetro dopo vetro: verde, bolle, buio. Due secondi. Nell'ultimo oblò, prima che l'acqua scenda, un palmo chiaro si stacca dal vetro.
- **Come (P).** `oblo_mare.gdshader` sulla superficie `M_amb_vetro_oblo` di `sala_obloi`: un materiale, una chiamata di disegno. Il raggio della camera passa dal vetro e incontra un mare calcolato (14 passi, solo sui pixel del vetro), orizzontale secondo `giu`: onde, schiuma, cielo, lampi, rivoli, la linea dell'acqua che sbatte sul vetro. È la tecnica di `oblo_abisso.gdshader`, già approvata. I sette oblò a est che danno sulla torre (z fra −26 e −4) restano ciechi e appannati. Variante profonda per il tunnel al posto di `_mat_oblo()` (neve marina, alghe, a volte la sua luce lontana), con la stessa luce media di oggi. Il mare sotto l'orizzonte va anche in `cielo_tempesta.gdshader`: via la tenda di strisce.
- **Un vetro nuovo ovunque.** `Oblo.metti(padre, centro, normale, raggio)`: flangia e disco a filo del muro, nessun buco da fare. Una stanza cieca diventa una stanza di nave in una riga (gli interni ne vogliono già tre).
- **Costo** 0,15 ms (S), nessuna texture nuova. **Rischio** 1. **Prova** `ovest_prima.jpg`, `ovest_dopo.jpg`, `ovest_giu.jpg` (P); luce media nel tunnel uguale a oggi ±5%. **Tocca** i vetri neri della sala; gli oblò con lei (`ObloLei`) no. **Indietro** si toglie l'override del materiale.

### 3.4 L'acqua pende · S · prima build
- **Vivi.** La vasca d'arrivo si inclina. L'acqua sale di un palmo dalla tua parte, bagna una fascia di piastrelle, se ne va, e la fascia resta lucida e scura. Alla dodicesima volta, sulla fascia bagnata, c'è l'impronta di una mano.
- **Come (P).** Bastano sei righe. In `water_common.gdshaderinc:65` il livello diventa `a.x + nave_pendenza_acqua(punto − centro)`, e caustiche, bordo bagnato e colore sott'acqua seguono da soli; in `water_surface.gdshader` lo stesso termine nel vertex, nella normale e nel livello dei riflessi. Lo stesso in `WaterBody.get_surface_height()` per giocattoli e galleggianti, e in `liquid_fill.gdshader` per la tanica di `mani`. Guadagno 0,4: a tempesta piena ±8,6 cm in una vasca di 7 m, ±17 in una di 14 (M), sempre 3 cm sotto il bordo tranne nella grande onda. Livelli di gioco, guado e nuoto restano quelli di oggi. L'impronta è un quad sul muro, lo accende il regista mentre guardi altrove.
- **Costo** zero. **Rischio** 2: le soglie di gioco si leggono sulla quota ferma. **Prova** `vasca_a.jpg` e `vasca_b.jpg` (P); `test_enigma_giocattoli` e `test_pozze` verdi. **Tocca** l'acqua ferma. **Indietro** guadagno 0.

### 3.5 Otto colonne di pioggia · M · prima build
- **Vivi.** Entri in sala e senti che piove dentro. Dal buio, a diciotto metri, scendono otto colonne d'acqua: cinque nella piscina, una sul passaggio davanti alla vasca di lei, una sulla spiaggia, una a due metri dalla fossa. Quando la nave pende, pendono. Lampo: diventano d'argento, tutte insieme, e per un istante vedi quanto è alta la cupola. Un'ora dopo, al buio, quella accanto alla fossa diventa rosa.
- **Come (P).** I buchi sono nel modello (M): (6,9; 15,7; −10,7) (1,0; 14,5; −15,6) (−3,2; 17,3; −9,0) (−4,0; 17,3; −8,2) (−12,2; 13,2; −3,8) (−6,8; 14,5; 3,2) (1,0; 14,5; 5,6) (2,0; 17,7; −2,6). Una `MultiMesh` da 260 strisce per buco, mossa solo dal vertex shader lungo `giu`; un `FogVolume` a cilindro che segue la colonna; i cerchi dove arriva (nelle vasche con `add_impulse`). Le strisce non scendono mai sotto 1 pixel a 1080p: niente «puntini bianchi», il difetto della v0.3.2. Alla prima grande onda la cupola cede ancora: al ritorno al buio piove piano in tutta la sala (`AriaVicina` in modo pioggia, 1.500 strisce attorno alla camera).
- **Costo** 0,2 ms le strisce, 0,2 la nebbia (S). **Rischio** 1. **Prova** `ingresso_lampo.jpg` e `buco_lampo.jpg` (P): sono già due cartoline. **Tocca** le quattro gocce di `look_sala.gd:663`, che restano. **Indietro** `Nave.pioggia_dentro = false`.

### 3.6 Un fulmine solo, e quello che svela · M · prima build, insieme alla luce
- **Vivi.** Il lampo non viene sempre dall'alto. Uno su tre è radente, da ovest: undici dischi di luce attraversano gli oblò e si stampano sul pavimento della sala. Un decimo di secondo. In uno c'è una testa. Ti volti verso il vetro: solo mare.
- **Come.** `Nave` decide quando, da dove e quanto lontano; `luce` lo disegna con la sua direzionale unica. Radente vuol dire elevazione 21° invece di 48-72° (`tempesta.gd:97`) e `cast_shadow` spento su `sala_obloi`: i muri hanno già i fori veri, e i dischi escono da soli, senza luci in più **(P, `ovest_lampo.jpg`)**. La testa è un piano `SHADOWS_ONLY` fuori dal vetro, acceso per quel lampo e basta: `Nave.svela(nodo, secondi)`. Nelle stanze chiuse il lampo entra dalle fessure: striscia emissiva e `OmniLight3D` da 2 m sotto porte, grate e serrande, una decina di punti in tutto.
- **L'ombra sulla cupola, una volta per partita, se `racconto` la vuole.** Un lampo dall'alto stampa sul fondo della piscina la gabbia dei costoloni, come sempre (P, `buco_buio.jpg`). Ma di traverso, sopra tutta la cupola, ci sono nove strisce che non sono ferro. Alzi la testa: buio. Al lampo dopo, niente. È una mesh da 770 triangoli appoggiata fuori dal vetro, `SHADOWS_ONLY` (P nel codice; dal bordo non si legge, va vista dalla conca). Se si mostra una cosa grande sola, vince l'occhio nel mare di `torre_inseguimento` e questa resta spenta.
- **Regole.** Al massimo tre lampi al secondo, per tutti; `riduci_lampi` vale ovunque; tuono a 2,9 s per km. Il fulmine esce dal 40% con una meta letta da `VarianteLuci._esclusa()` (`luci_bianche.gd:297`); nel menu si abbassa a mano l'energia, così resta come l'ha approvato l'autore il 23 ottobre.
- **Costo** zero in più. **Rischio** 2. **Prova** stesso lampo in tutte le zone caricate; scatti `conca_lampo` e `conca_ombra`. **Tocca** `lampo()` della torre, che diventa un lampo di `Nave` col suo tuono. **Indietro** `Nave.radenti = 0`.

### 3.7 L'aria di ogni stanza · M · prima build
- **Vivi.** Il corridoio rosso non è più un muro rosso: è un cono di polvere in cui entri. Ti fermi. Il tuo fiato esce, una nuvoletta ogni tre secondi e mezzo. Nell'angolo buio, a quattro metri, ne esce un'altra, a metà fra le tue.
- **Come.** Quattro pezzi, tarati per zona dalla tabella 3.0.
  - `AriaVicina`: 220 granelli in una scatola di 5×3×5 m che gira attorno alla camera (posizione a modulo nel vertex shader, luci per vertice). Sempre presente, mai un punto d'inizio. Scende lungo `giu`, e quando lei è vicina scorre verso `nave_richiamo`: l'aria la indica prima della luce. In sala prende il posto di `Pulviscolo`.
  - `Fiato`: 10 sbuffi a respiro nelle zone fredde, legge `respiro.gd` di `meccaniche` (se trattieni il fiato non esce). `Fiato.di_altri(punto)` per il regista.
  - `Fascio`: cono di luce finto (mesh additiva, bordo morbido, rumore, sfuma vicino alla camera) su lampade, fessure e sull'occhio-faro di `jilly_mente`. È l'unica aria del preset basso, dove la nebbia volumetrica è spenta.
  - `Vapore`, che c'è già, legato al fine corsa: le grate espirano quando la nave scende dalla loro parte, gli scarichi inspirano dall'altra.
- **Costo** 0,3 ms alto, 0,1 basso (S). **Rischio** 2: la nebbia che schiarisce i neri è la protesta del 30 ottobre; qui ogni granello prende solo la luce che c'è. **Prova** `impronta_luce.gd` di `luce`: neri invariati entro 3 punti. **Tocca** la nebbia viola B, che resta com'è. **Indietro** `aria = 0` per zona.

### 3.8 La grande onda · L · prima build
- **Vivi.** −3,0 s: la nave pende e non torna. Le lampade restano storte, la pioggia si allontana. −1,2 s: silenzio. 0: il pavimento manca, le catene si allentano, la polvere sale. 0,5 s: il colpo. Tutto cade dall'altra parte: palloni, sdrai che strisciano di un palmo, un secchio. L'onda copre la cupola, e per quattro secondi la sala è verde, sott'acqua. Dal bordo della piscina una lama d'acqua corre sul pavimento verso di te, sei metri, ti bagna i piedi e si ritira. Nella lama che torna c'era una mano.
- **Come.** `Nave.grande_onda(lato)` è l'unico caso in cui `u(t)` lascia la formula: curva scritta di 9 s, poi rientro in fase. Il segnale `onda(fase, tra)` dice a tutti &"annuncio", &"vuoto", &"colpo", &"coda". Copertura: uniform `onda` in `vetro_cupola.gdshader` e direzionale verde (evento 14 del regista). Lama: striscia di 40×12 quadrati con `water_flow.gdshader` e bordo di schiuma; dove passa resta bagnato un minuto. Gli oggetti si muovono su un tratto fisso, non con la fisica.
- **Quando.** Due sole: alla leva della sala pompe, e nella sala al buio appena lei sparisce nella fossa, più forte se l'hai spruzzata. Non uccide mai, non parte se `AcquaDiLei` non è LONTANA o CALMA, né su scale, scivoli e gommoni.
- **Costo** 0,4 ms per 9 s (S). **Rischio** 3. **Prova** foglio di otto fotogrammi; `test_grande_onda.gd`: mai durante un avviso, tutto torna al posto di prima. **Tocca** «l'asciutto è sicuro»: la lama è spavento, non pericolo. **Indietro** `Nave.onde_grandi = false`.

### 3.9 La finestra che manca · S · prima build
- **Vivi.** Sala accesa, minuto 12. Un colpo di mare, un *clac* nel quadro, e si spegne tutto. Sei secondi. Restano gli oblò: undici dischi pallidi in fila, che vanno su e giù. Li conti senza volerlo. Il settimo è nero. Torna chiaro, e si fa nero l'ottavo. Il nono. Viene verso di te. Le luci si riaccendono in tre colpi. Ti volti verso la vasca al centro: lei è lì, dove l'avevi lasciata. Non era lei.
- **Come.** `Nave.buio(radice, 6.0)`: energie ed emissioni a zero in 0,12 s e ritorno in tre gradini; le emissioni le raccoglie già `LookSala._raccogli_emissioni()`. La fase di gioco non cambia. La macchia è un uniform di `oblo_mare.gdshader` (centro lungo il muro e larghezza) che corre a 2,5 m/s: gli oblò sono ogni 4 m (M), quindi ne spegne uno ogni 1,6 s. Una volta sola, col giocatore che guarda il muro ovest da più di 8 m. Che cosa passa là fuori lo decide `racconto`, e non lo dice nessuno.
- **Costo** zero. **Rischio** 1. **Prova** foglio di sei fotogrammi; `test_buio.gd`: energie identiche prima e dopo. **Tocca** niente. **Indietro** `Nave.buio_sala = false`.

### 3.10 Il vetro appannato · M
- **Vivi.** Un oblò opaco. Passi il palmo e vedi fuori. Più avanti, un altro: mentre lo guardi un dito disegna un cerchio, due occhi, una bocca. Il disegno è al rovescio: il dito è dall'altra parte, dove c'è il mare.
- **Come (P).** Condensa e viso sono già in `oblo_mare.gdshader`, il viso si traccia con un parametro da 0 a 1. La pulizia è una maschera da 128² per il vetro più vicino, dipinta dalla mano (`mani`) o dal getto (`WaterHitbox`): un `Lavabile` di `meccaniche`. Si richiude in 40 s. Il vetro sporco davanti è `superficie_vetro` di `materiali`.
- **Costo** 16 KB per vetro. **Rischio** 1. **Prova** `oblo_disegno.jpg` (P, da contrastare di più). **Tocca** niente. **Indietro** `condensa = 0`.

### 3.11 Muri che piangono · M
- **Vivi.** Minuto 5: una colatura su un muro. Minuto 60: tutto un corridoio che scorre. Le gocce sul soffitto si radunano dove la nave pende, tremano, cadono.
- **Come.** Una funzione `velo(wp, normale)` in `nave_comune.gdshaderinc`, chiamata dal file comune dei muri di `materiali` (`superficie.gdshaderinc`): rivoli in colonne che scendono lungo `giu`, solo sulle pareti, guidati dal globale `nave_acqua.y`. Le gocce restano quelle di `WaterDripEmitter`, che ora cadono lungo `giu`. Nel corridoio del fiume niente gocce dal soffitto: l'autore ha detto no.
- **Costo** 0,2 ms (S). **Rischio** 2: scintillio da lontano, si spegne sotto i 3 pixel. **Prova** quattro scatti a 0, 0,3, 0,6 e 1. **Tocca** i muri dei tecnici. **Indietro** valore 0.

### 3.12 Le pulci di mare · M
- **Vivi.** Sotto le lampade, bestioline grigie da un centimetro. Scappano dai tuoi piedi. Le ignori. Poi, un giorno, corrono tutte dalla stessa parte: verso l'acqua. Un secondo dopo si accende il rosa.
- **Come.** `PulciDiMare`: una `MultiMesh` da 60 per zona bagnata, zampe nel vertex shader, direzione aggiornata 20 volte al secondo. Fuggono dal giocatore, vanno verso `nave_richiamo`. **Non mentono mai**: anticipano la luce di 0,8 s, sempre. È un aiuto per chi guarda in basso, non cambia i 3,5 s dell'avviso.
- **Costo** 0,1 ms (S). **Rischio** 2: chi non sopporta gli insetti; un'opzione le toglie. **Prova** `test_pulci.gd` su 200 arrivi. **Tocca** niente. **Indietro** opzione.

### 3.13 Architettura, dati e API
Nome unico **`Nave`** (chi ha scritto `Mare.angolo(t)` usi `Nave.angolo(t)`). Ogni reparto prende `u`, da −1 a 1, e ci mette il suo guadagno; i gradi veri restano qui.
```gdscript
signal estremo(lato: int, u: float)          # fine corsa: gemiti (oltre 0,75), porte, grate
signal onda(fase: StringName, tra: float)    # la grande onda
signal lampo(forza: float, dir: Vector3)     # e tuono(forza, km), come Tempesta oggi
var forza: float; var u: float; var giu: Vector3
const QUOTA_MARE := -0.55                    # il pavimento della sala è a zero: una quota sola per tutti
func angolo(t := adesso) -> float            # deterministico; fra(0.5) = la nave tra mezzo secondo, per i bambini
func imposta_forza(v: float, secondi := 20.0); func spinta(gradi: float, secondi: float)
func appendi(nodo: Node3D, perno: Vector3, lungo: float, limite := 9.0) -> Appeso
func sfasa(a: Appeso, come: StringName, secondi: float); func indica(punto: Vector3)   # smarrito da 75 s: lampada e lampo verso la meta
func fulmine(forza: float, km: float, radente := false); func svela(nodo: Node3D, secondi := 0.12)
func grande_onda(lato := 0) -> bool; func buio(radice: Node, secondi: float)
func trattieni(secondi: float); func ferma(t: float)
```
Globali degli shader, registrati come in `water_manager.gd:74`: `nave_giu` (w = forza), `nave_moto` (rollio, beccheggio, sussulto, **tempo della nave**), `nave_lampo` e `nave_lampo_dir` (nomi di `luce`), `nave_acqua` (pioggia, bagnato), `nave_richiamo` (dove tira lei: `Lei.punto_luce` e `Lei.vicinanza`; finché `Lei` non c'è, `AcquaDiLei` dal gruppo `lei_nell_acqua`). Nel prototipo lampo e pioggia stanno ancora insieme in `nave_cielo`: da dividere.
**L'umore del mare.** `respinta` di `AcquaDiLei` e `lei_respinta` del tunnel: colpo sullo scafo dopo 1,2-2 s e `forza` +0,15 per 20 s. Canto: −0,1. Sono due righe, e il mare diventa suo.

### 3.14 Come si inclina una nave che non si inclina, in ordine di resa
| # | Trucco | Guadagno | Costo |
|---|---|---|---|
| 1 | L'orizzonte e il livello del mare negli oblò | 1,6 | quasi zero |
| 2 | Lampade e catene che pendono, e le ombre che portano con sé | 2,5 | 0,8 ms |
| 3 | L'ombra della cupola che cammina sul pavimento (la direzionale segue `giu`): 1,4 m nella sala accesa, 2,6 al buio (M) | 2 | zero |
| 4 | L'acqua delle vasche e il velo sui pavimenti | 0,4 | zero |
| 5 | Le colonne di pioggia e ogni goccia | 1 | zero |
| 6 | Il suono: gemiti solo al fine corsa, l'acqua nei tubi che passa da un orecchio all'altro | | zero |
| 7 | Porte, ante, un pallone che attraversa la sala da solo | | zero |
| 8 | L'acqua nella tua tanica, la manica, polvere, vapore, fiato | 1 | zero |
| 9 | La camera | **0** | |

**Il mal di mare.** La camera non pende mai: 0° sempre, 0,8° solo nelle due grandi onde (numero di `mani`; se `post_camera` vuole zero, zero). Muri, pavimento, mirino e HUD sono l'ancora: fra un estremo e l'altro cambia il 3% dell'immagine davanti agli oblò, il 15% col naso su una vasca (P). Periodo lungo, oltre dieci secondi, mai due assi insieme, mai due effetti di camera nello stesso momento. Su scale, scivoli, gommoni e nella mira niente di nuovo. Opzione «Movimento della nave» 0-100% (scheda Controlli): a zero si fermano camera, torsioni e lama; lampade e oblò scendono a un terzo, così la regola si legge ancora.
**Bilancio** (S, 1080p, RTX 3060): alto 1,8 ms, 2,3 nella grande onda; medio 1,0; basso 0,3 (niente ombre mobili, metà granelli, fasci finti al posto della nebbia; oblò, acqua che pende e pioggia restano, costano quasi niente). CPU 0,4 ms. Memoria meno di 8 MB, pacchetto meno di 2 MB.
**Ordine di lavoro.** 3.1; poi 3.4, 3.3 e 3.5 insieme (gli shader ci sono); 3.9, che è gratis dopo il 3.3; 3.2, 3.7; 3.6 con la luce; 3.8; sezione 4. Dopo: 3.10, 3.11, 3.12. **Se c'è posto per tre cose sole:** le finestre, le lampade all'unisono, la pioggia che si ferma.

## 4. L'idea che nessuno si aspetta: il mare trattiene il fiato
Sala al buio, minuto 79. Piove dentro, dappertutto. Il suo occhio si apre per la prima volta e si accende. E tutto si ferma.

Non tu: il mare. In quattro decimi di secondo la pioggia rallenta e resta appesa a mezz'aria, migliaia di gocce tonde, immobili. Le onde si bloccano contro gli oblò. Le lampade restano storte, a metà corsa. L'acqua diventa vetro. Non c'è più un suono, nemmeno il mare: solo il tuo cuore. Lei gira piano la testa, e il suo rosa passa di goccia in goccia per tutta la sala. Fai un passo. Le gocce ti si rompono addosso, *tic*, *tic*. Ti volti: nella pioggia ferma, dietro di te, è rimasto scavato un corridoio della tua forma. Lo sta guardando anche lei. Lo segue con l'occhio, dall'inizio alla fine. Fino a te. Poi abbassa la palpebra, e il mare ricade tutto insieme.

- **Perché funziona.** Per un'ora e venti la tempesta è stata l'unica cosa che non dipendeva da lei. È la cartolina di Steam, e si racconta a un amico in una frase: «la pioggia si ferma, e lei vede il buco che hai lasciato».
- **Come.** Tutti leggono `nave_moto.w`: fermare quel numero ferma pioggia, onde, oblò, granelli e appesi. `WaterManager.time_running = false` esiste già (`water_manager.gd:34`), le particelle vanno a `speed_scale` 0, `Audio.silenzio(6.0, -60.0)`. In `pioggia_buco.gdshader` il parametro `ferma` accorcia la striscia fino a farne una perla da 1,3 cm, col suo riflesso e il rosa di `nave_richiamo` (scritto, scatto `fiato` in coda). Il corridoio: 24 posizioni del giocatore, una ogni 25 cm, in un uniform; le gocce a meno di 45 cm da quella linea spariscono.
- **Regole.** In quei sei secondi lei non prende e non cerca. Se ti sei mosso, la sua prima uscita dopo sarà dal lato dove finisce il corridoio; se sei rimasto fermo, no. È la lezione di «Ti cerca» (`jilly_mente`) senza una parola. Se quel gioco resta spento, succede quando lei sbuca dalla fossa: gli 1,6 s in cui oggi non prende diventano 6. È il suo «Specchio» di mezzo secondo, allargato una volta sola a tutto il mare.
- **Quando.** Una volta per partita. Torna rovesciata nel finale: il bambino ti porge il disegno, ci sei tu, e la tempesta smette. Tutte le lampade a piombo, di colpo. Ha avuto quello che voleva. È la cosa più brutta che possa succedere.
- **Costo** 0,3 ms (S). **Rischio** 2: lei deve muoversi mentre il resto è fermo, quindi non legge l'orologio della nave. **Prova** scatto `fiato`; `test_fiato.gd`: dopo, ogni orologio riparte da dov'era. **Tocca** i tempi della fossa (15 novembre), solo in più. **Indietro** `Nave.fiato = false`.

## 5. Asset nuovi
| Cosa | Da dove |
|---|---|
| Lampada a gabbia appesa (12-14 in tutto) | `lampada_gabbia.glb` più cavo e gancio procedurali, montati con `Posa.fissa_al_soffitto` |
| Shader `oblo_mare`, `pioggia_buco`, `cerchi_pioggia`, `nave_comune` | fatti (P); da fare `aria_vicina`, `fascio`, `appeso`, la variante profonda |
| L'ombra sulla cupola, la testa nel disco | da codice (la prima è in `prova.gd`), solo ombra |
| Pulce di mare, 60 triangoli, una texture 128² | Blender |
| Alghe a nastro per vasche e oblò | da codice, come `ribbon_arrays.gd` |
| Suoni: pioggia su piastrelle e su acqua, catena lunga, mare contro lo scafo (3 forze), lama che arriva e si ritira, grata che espira, dito sul vetro, gocce che si rompono addosso, la ricaduta | sintesi del gioco e Kenney CC0; gemiti, scricchiolii, vento e tuoni ci sono |

## 6. Cosa mi serve dagli altri
- **luce:** disegna luna, respiro e lampo leggendo `Nave.giu`, `nave_lampo` e `nave_lampo_dir`; due posti nel conto delle luci mobili con ombra; la meta che toglie il fulmine dal 40%. **acqua:** le sei righe del 3.4 nell'addon, il termine in `get_surface_height()`, la lama. **materiali:** la chiamata a `velo()`.
- **regista:** la curva comanda `forza`; `sfasa`, `indica`, `svela`, `buio` e `Fiato.di_altri` sono suoi. **audio:** gemiti solo su `estremo`, pioggia e vento da `forza`, ovattati per zona, tuono da `Nave`, `Audio.silenzio()`.
- **torre_inseguimento:** una quota sola del mare. La mia è −0,55 dal pavimento della sala (il fondo della torre a −20 e il tunnel a −30 sono sotto il pelo); l'anello «quarantasei metri sopra l'oceano» la contraddice. Propongo 12 m, con le creste che arrivano al vetro. E il cilindro di 2,4 m attorno alla catena resta libero.
- **jilly_corpo, menu:** nastri e gocce di lei seguono `giu`, la testa mai: quando tutto pende lei resta dritta, nel menu come nel gioco. **jilly_mente:** `Lei.vicinanza` e `Lei.punto_luce` veri anche da lontano; il primo sguardo della sala al buio per la sezione 4. **bambini_squalo:** `fra(0.5)`, tutti insieme.
- **mani, post_camera:** la camera a 0°, `giu` nella tanica. **meccaniche:** `respiro.gd`, `Lavabile`. **interfaccia:** le opzioni «Movimento della nave» e pulci. **zone:** tre-sei cose appese per stanza, dove si vede l'oblò, dove filtra il lampo.
- **racconto:** il sì all'ombra sulla cupola e a quello che passa davanti agli oblò. **tecnica:** autoload, globali e shader nuovi in `RiscaldamentoShader.materiali()` ed `effetti_campione()`.

## 7. Trappole
1. **Inclinare il livello, la gravità o il giocatore.** Rompe collisioni, enigmi e test. Si muove solo quello che è appeso, liquido o dipinto.
2. **Un secondo orologio.** Chi usa `TIME`, `randf()` o un seno suo per far dondolare qualcosa rompe l'unisono, e con lui la paura. Solo `nave_moto.w` e `Nave.u`.
3. **Sfasare per bellezza.** Una lampada fuori tempo senza motivo è una bugia: dopo tre, la regola è morta.
4. **Lampade mobili dentro il VoxelGI:** ogni spostamento lo ricalcola. Sempre `BAKE_DISABLED`. Gli strati di una luce già in scena si cambiano solo con `Strati`.
5. **Shader non riscaldati:** il primo lampo farebbe il blocco che la v0.3.14 ha tolto.
6. **Riferimenti ai nodi morti.** A ogni morte la sala si ricarica: `Nave` tiene gli appesi per id e li dimentica, o `test_memoria_morti` diventa rosso.
7. **Nebbia come cerotto.** Alzare la densità schiarisce i neri e riporta la protesta del 30 ottobre: l'aria si fa coi granelli e coi fasci, non col grigio.
8. **Controlli con la nave in moto.** Posizionamento, varchi e scatti girano sempre con `Nave.ferma()`.
9. **Rovinare l'avviso.** Quando il canto muore non succede nient'altro: niente onda, niente lampo, niente lampada fuori tempo. Quei 3,5 secondi sono di lei.
10. **Troppo.** Al minuto 7 la nave si deve sentire appena. Se il giocatore dice «bello il rollio», è già sbagliato.
