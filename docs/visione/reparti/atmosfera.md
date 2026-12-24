# Atmosfera viva: la nave respira

Reparto `atmosfera`, 24 dicembre, sulla 0.6.1. Riallineato la sera a `DECISIONI.md`, che vince, e ai reparti arrivati dopo. **(P)** provato in un prototipo con Godot 4.7.2 e i modelli veri della sala; **(M)** misurato sui file o calcolato; **(S)** stimato, da misurare in gioco. Taglie: S un file, M uno shader o uno strumento, L un sistema intero.
Prototipo, shader e scatti: `labs/visione/atmosfera/atmosfera_prova/` su `lavoro/stupore` (`nave/*.gdshader`, `prova.gd`, `scatti/*.jpg`). L'autoload `Nave` c'è già, tappa A, in `godot/addons/grafica/nave/`: al 3.11 c'è che cosa gli manca. Da guardare subito: `ingresso_lampo.jpg`, `ovest_lampo.jpg`, e `vasca_a.jpg` accanto a `vasca_b.jpg`.

## 1. Diagnosi
1. **La nave non si muove.** Nella 0.6.1 la parola «rollio» c'è una volta sola, per un gommone (`sala_sottomarino.gd:3498`). Lampade, acqua, tende, catene e porte stanno ferme per 45 minuti dentro una tempesta. L'acqua ha onde di 5-6 mm (`water_body.gd:226`).
2. **Tre lampi che non si conoscono.** `Tempesta` vive solo nella sala e nel menu (`look_sala.gd:338`). Nella torre il lampo è una lampadina che scatta in una stanza senza finestre, senza tuono (`sala_torre.gd:815`). Al risveglio ce n'è un terzo (`risveglio_squalo.gd:551`). Le altre zone della tempesta non sanno niente.
3. **Quarantuno oblò ciechi.** La sala ne ha 22 a ovest e 19 a est, 21 all'altezza degli occhi (M, mesh `sala_obloi`): dischi neri in ogni scatto (`sala_accesa_05` g034 e g036, `sala_accesa_02` g011_o). Nel tunnel, che sta sotto il mare, sono pastiglie azzurre a tinta unita (`sala_sottomarino.gd:2119`, `sottomarino_01`).
4. **La cupola è rotta e non ci piove.** Il modello ha otto lastre rotte con le schegge a terra, «lì piove dentro» (`tools/blender/ambiente_sala.py:114`). In gioco cadono quattro gocce, in altri punti (`look_sala.gd:663`).
5. **Non c'è aria.** La polvere è in una stanza sola (`look_sala.gd:658`). In interni, Risalita, condotte e tunnel né polvere, né vapore, né foschia: il rosso è una parete piatta (`interni_01` g002, `risalita_00` g001), il buio è nero (`tecnici_00`).
6. **Il cielo finisce all'orizzonte.** `cielo_tempesta.gdshader:30` blocca l'altezza a zero: sotto non c'è il mare, c'è una tenda di strisce (`torre_00` g000_o, `tecnici_05` g029).
7. **Il fulmine arriva al 40%.** `luci_bianche.gd:176` lo conta fra le luci bianche (saturazione 0,26, la soglia è 0,30): 7,0 diventa 2,8. E può fare quattro lampi in meno di mezzo secondo (`tempesta.gd:100`): troppi per chi è fotosensibile.
8. **È già tutto appeso, e fermo:** catena di lampade della torre (`sala_torre.gd:1657`), teli e festone della sala, secchio gigante sul suo perno, stendardi, tenda e flebo dell'infermeria, salvagenti, l'anta dell'armadietto, le pale della camera delle onde.

## 2. La visione
La stanza mente: dritta, ferma, bullonata. La gravità no. Tutto quello che non è avvitato la segue, e la segue insieme: lampade, acqua, tende, pioggia, porte, il mare dietro il vetro. Vanno a sinistra, si fermano, tornano. Dopo dieci minuti non lo vedi più. Il tuo corpo sì.

Poi, in fondo al corridoio, una lampada sola è rimasta dritta.

**L'unisono è la nave. Quello che va fuori tempo è lei.** È la grammatica di tutto il reparto: nessun mostro, nessun suono, una cosa sola che non segue le altre. E la tempesta non è il tempo che fa: è il suo umore. Quando la spruzzi, due secondi dopo il mare colpisce la nave. Quando canta, si calma. Alla fine, quando ti sdrai dove voleva lei, smette. Non era una tempesta: era qualcuno che cullava (canone 34).

## 3. Interventi
### 3.0 L'arco della tempesta
`forza` va da 0 a 1 e la comanda la curva del `regista`: questi sono i valori di partenza, sui suoi minuti. Rollio vero in gradi = `0,35 + 3,15·forza^1,25` (0,25 fa 0,9°; 0,5 fa 1,7°; 1 fa 3,5°). Fulmini da uno ogni 28 s a 5 km fino a uno ogni 7 s a 300 m (numeri di `luce`).

| Minuti | Zona | forza | L'aria | Il segno della nave |
|---|---|---|---|---|
| | Menu | 0,35, un colpo a 14 s; 0 all'alba | pioggia sul vetro | pende tutto, lei no |
| 0-9 | Risveglio, interni | 0,25 | polvere secca, il tuo fiato | la lampada, il primo oblò che va sotto, le porte |
| 9-18 | Sala, piscina, onde | 0,35; al minuto 9 la prima grande onda | nebbiolina sotto gli otto buchi | 34 finestre, colonne di pioggia, l'ombra della cupola che cammina |
| 18-21,5 | Sala pompe | 0,30; 0,05 per i 28 s del risveglio; poi 0,45 | vapore a respiri dalle grate | catene e pale; da qui la tempesta è sua |
| 21,5-55 | Rapide, fiume, disegni, pozze | 0,45 | spore, foschia a mezza gamba | lampade a gabbia, tende, barche, il sole finto |
| 44,5-49,5 | Infermeria | 0,05 per due minuti, poi 0,45 | vapore fermo | niente si muove: è il riposo del `regista` |
| 55-78,5 | Quinte, show, deposito | 0,50 | polvere nei fari, film che scintilla | sipario, fari appesi, bancali |
| 78,5-81,5 | Sala al buio | 0,65 | piove dappertutto | **il mare trattiene il fiato** (sezione 4) |
| 81,5-85,5 | Acquari, portone | 0,20 | verde degli acquari, aria ferma | il mare si è sfogato, e lei non c'è |
| 85,5-96 | Torre, condotte | 0,80, poi 0,85 | pioggia nel vuoto | la catena in risonanza, gli stendardi |
| 96-108 | Tunnel, stazione | 0,60, fino a 1,0 verso l'àncora; stazione 0,05 | neve marina | scafo che scricchiola; il mare di fuori è di `tunnel_finale` |
| 108-111 | Finale | 0,60, un colpo al secondo 34, zero quando ti sdrai | niente | tutto a piombo, per la prima volta in due ore |

### 3.1 `Nave`: un respiro solo per tutto il gioco · L · prima build (tappa A fatta)
- **Vivi.** Primi trenta secondi, a terra. La lampada sopra di te pende a sinistra, resta, torna. L'acqua sul pavimento fa lo stesso, e ti arriva alla mano. Nessuno te lo spiega: sai che sei su una nave, e che va male.
- **Come.** Un orologio, un angolo, un vettore: `giu`, la verticale vera nello spazio della nave. Il livello non si muove mai: né collisioni, né gravità, né giocatore, né camera. Il moto è una funzione del tempo, senza caso: `u(t) = (0,72 + 0,28·sin(2πt/53)) · (0,74·sin(2πt/10,7) + 0,26·sin(2πt/7,3 + 1,3))`. Due ore calcolate (M): mai oltre 1, un fine corsa ogni 5,3 s; quelli forti, oltre 0,75, uno ogni 24 s e mai più di 65 s di vuoto: è il passo dei gemiti che chiede il `regista`. `ZonaNave` dà a ogni stanza forza, aria, pioggia e muri bagnati.
- **Costo** CPU 0,05 ms (S). **Rischio** 2. **Prova** `test_nave.gd`; `Nave.ferma_a(-1.0 | 0.0 | 1.0)` per i tre scatti di ogni zona. **Tocca** niente. **Indietro** `Nave.attiva = false`.

### 3.2 Tutto pende insieme, e una cosa no · M · prima build
- **Vivi.** Lei si è appena svegliata. Esci dalla sala pompe, venticinque secondi senza un suono. Nel corridoio cinque lampade a gabbia vanno e vengono, e le ombre dei tubi con loro. La terza è ferma. Ci passi sotto con gli occhi in su. Dopo tre metri, alle tue spalle, ricomincia.
- **Come.** `Appeso`: un pendolo smorzato per ogni cosa, tutti in un ciclo dentro `Nave`; solo entro 30 m, al più 40 alla volta, limite 9°. Cavi, teli, alghe e corde li muove il vertex shader (`nave_appeso()` in `nave_comune.gdshaderinc`), senza script. Si comincia dagli otto oggetti della diagnosi, che ci sono già.
- **Una volta sola.** Il canone vuole ogni segnale in un posto solo: la lampada ferma è qui, nei 25 secondi muti, e in nessun'altra zona. Porte e ante fuori tempo restano degli `interni`, due in tutto.
- **La catena della torre** è lunga 28,2 m (M): per natura oscilla in 10,6 s, quasi come la nave, e va in risonanza da sola. Con 2,7° di nave arriverebbe a 6,2° di catena, con due secondi e mezzo di ritardo (M, simulata). Il vuoto intorno è di almeno 2,38 m (M), quindi si ferma a 4,5°: tre grappoli di lampade che spazzano più di quattro metri di pozzo, e le ombre degli scivoli ti girano addosso mentre salti.
- **Costo** 0,2 ms di CPU, 0,3 di GPU: una luce mobile con l'ombra per zona, le altre senza, tutte `BAKE_DISABLED`. **Rischio** 2: compenetrazioni agli estremi. **Prova** due stati nuovi in `controllo_posizionamento.gd`, `nave_sinistra` e `nave_destra`; foglio di tre scatti per zona. **Tocca** le lampade ferme di oggi: energia e colore restano quelli. **Indietro** guadagno 0.

### 3.3 Trentaquattro finestre sul mare · M · prima build
- **Vivi.** Sala, lato ovest. Undici oblò in fila all'altezza degli occhi. L'orizzonte è storto e si raddrizza. Poi il mare sale, tutto insieme, vetro dopo vetro: verde, bolle, buio. Due secondi. Poi scola, e fuori c'è solo pioggia.
- **Come (P).** `oblo_mare.gdshader` sulla superficie `M_amb_vetro_oblo` di `sala_obloi`: un materiale, una chiamata di disegno. Il raggio della camera passa dal vetro e incontra un mare calcolato (14 passi, solo sui pixel del vetro), orizzontale secondo `giu`: onde, schiuma, cielo, lampi, rivoli, la linea dell'acqua che sbatte sul vetro. È la tecnica di `oblo_abisso.gdshader`, già approvata. I sette oblò a est che danno sulla torre (z fra −26 e −4) restano ciechi e appannati. Nel tunnel il mare di fuori è di `tunnel_finale` (`mare_comune.gdshaderinc`): il mio si ferma al pelo dell'acqua. Lo stesso mare va sotto l'orizzonte in `cielo_tempesta.gdshader`: via la tenda di strisce.
- **Un vetro nuovo ovunque.** `Oblo.metti(padre, centro, normale, raggio)`: flangia e disco a filo del muro, nessun buco da fare. Una stanza cieca diventa una stanza di nave in una riga (gli interni ne vogliono già tre).
- **Costo** 0,15 ms (S), nessuna texture nuova. **Rischio** 1. **Prova** `ovest_prima.jpg`, `ovest_dopo.jpg`, `ovest_giu.jpg` (P). **Tocca** i vetri neri della sala; gli oblò con lei (`ObloLei`) no. **Indietro** si toglie l'override del materiale.

### 3.4 L'acqua pende · S · prima build, dentro l'addon di `acqua`
- **Vivi.** La vasca d'arrivo si inclina. L'acqua sale di un palmo dalla tua parte, bagna una fascia di piastrelle, se ne va, e la fascia resta lucida e scura. Dopo un po' conti i secondi senza accorgertene.
- **Come (P).** Bastano sei righe. In `water_common.gdshaderinc:65` il livello diventa `a.x + nave_pendenza_acqua(punto − centro)`, e caustiche, bordo bagnato e colore sott'acqua seguono da soli; in `water_surface.gdshader` lo stesso termine nel vertex, nella normale e nel livello dei riflessi. Lo stesso in `WaterBody.get_surface_height()` per giocattoli e galleggianti, e nella tanica (`mani`, `interfaccia`). Guadagno 0,4: a tempesta piena ±8,6 cm in una vasca di 7 m, ±17 in una di 14 (M), sempre 3 cm sotto il bordo tranne nelle grandi onde. Livelli di gioco, guado e nuoto restano quelli di oggi.
- **Costo** zero. **Rischio** 2: le soglie di gioco si leggono sulla quota ferma. **Prova** `vasca_a.jpg` e `vasca_b.jpg` (P); `test_enigma_giocattoli` e `test_pozze` verdi. **Tocca** l'acqua ferma. **Indietro** guadagno 0.

### 3.5 Otto colonne di pioggia · M · prima build
- **Vivi.** Entri in sala e senti che piove dentro. Dal buio, a diciotto metri, scendono otto colonne d'acqua: quattro nella piscina, una sullo scivolo rosso, che suona come un tamburo, una dietro la testa di lei, una sulla spiaggia, una a due metri dalla fossa. Quando la nave pende, pendono. Lampo: diventano d'argento, tutte insieme, e per un istante vedi quanto è alta la cupola. Un'ora dopo, al buio, quella accanto alla fossa diventa rosa.
- **Come (P).** I buchi sono nel modello (M): (6,9; 15,7; −10,7) (1,0; 14,5; −15,6) (−3,2; 17,3; −9,0) (−4,0; 17,3; −8,2) (−12,2; 13,2; −3,8) (−6,8; 14,5; 3,2) (1,0; 14,5; 5,6) (2,0; 17,7; −2,6). Una `MultiMesh` da 260 strisce per buco, mossa solo dal vertex shader lungo `giu`; un `FogVolume` a cilindro che segue la colonna; i cerchi dove arriva (nelle vasche con `add_impulse`). Le strisce non scendono mai sotto 1 pixel a 1080p: niente «puntini bianchi», il difetto della v0.3.2. Dopo la Traversata la cupola cede ancora: al ritorno al buio piove piano in tutta la sala (`AriaVicina` in modo pioggia, 1.500 strisce attorno alla camera).
- **Costo** 0,15 ms le strisce, 0,15 la nebbia (S). **Rischio** 1. **Prova** `ingresso_lampo.jpg` e `buco_lampo.jpg` (P): sono già due cartoline. **Tocca** le quattro gocce di `look_sala.gd:663`, che restano. **Indietro** `Nave.pioggia_dentro = false`.

### 3.6 Un fulmine solo, e quello che svela · M · prima build, insieme alla luce
- **Vivi.** Il lampo non viene sempre dall'alto. Uno su tre è radente, da ovest: undici dischi di luce attraversano gli oblò e si stampano sul pavimento della sala. Un decimo di secondo. In uno c'è un'ombra in piedi, piccola, con la testa quadrata. Ti volti: fra te e il vetro non c'è nessuno.
- **Come.** `Nave` decide quando, da dove e quanto lontano; `luce` lo disegna con la sua direzionale unica. Radente vuol dire elevazione 21° invece di 48-72° (`tempesta.gd:97`) e `cast_shadow` spento su `sala_obloi`: i muri hanno già i fori veri, e i dischi escono da soli, senza luci in più **(P, `ovest_lampo.jpg`)**. L'ombra è il bambino col cubo in `SHADOWS_ONLY`, acceso per quel lampo e basta con `Nave.svela(nodo)`: una volta, la sceglie il regista (ombre e lampi dicono la verità sui bambini). Nelle stanze chiuse il lampo entra dalle fessure: striscia emissiva e `OmniLight3D` da 2 m sotto porte, grate e serrande, una decina di punti in tutto.
- **La cosa sopra la cupola** è diventata la Traversata di `apertura`: la mia mesh dei nove nastri (770 triangoli, in `prova.gd`) passa a loro. `racconto`, `sala` e `apertura` dicono sì a rivederne l'ombra una volta, in un lampo, sul fondo della piscina dopo il minuto 13; il canone dice «mai citata». È pronta e spenta: decide il coordinatore, io la metterei.
- **Regole.** Al massimo tre lampi al secondo, per tutti; `riduci_lampi` vale ovunque; tuono a 2,9 s per km. Il fulmine esce dal 40% con una meta letta da `VarianteLuci._esclusa()` (`luci_bianche.gd:297`); nel menu si abbassa a mano l'energia, così resta come l'ha approvato l'autore il 23 ottobre.
- **Costo** zero in più. **Rischio** 2. **Prova** stesso lampo in tutte le zone caricate; foglio di quattro lampi, alti e radenti. **Tocca** `lampo()` della torre, che diventa un lampo di `Nave` col suo tuono. **Indietro** `Nave.radenti = 0`.

### 3.7 L'aria di ogni stanza · M · prima build
- **Vivi.** Il corridoio rosso non è più un muro rosso: è un cono di polvere in cui entri. Ti fermi. Il tuo fiato esce, una nuvoletta ogni tre secondi e mezzo. Nell'angolo buio, a quattro metri, ne esce un'altra, a metà fra le tue.
- **Come.** Quattro pezzi, tarati per zona dalla tabella 3.0.
  - `AriaVicina`: 220 granelli in una scatola di 5×3×5 m che gira attorno alla camera (posizione a modulo nel vertex shader, luci per vertice). Sempre presente, mai un punto d'inizio. Scende lungo `giu`. In sala prende il posto di `Pulviscolo`. Una volta sola va altrove: nei tre secondi di silenzio del risveglio (12,9-15,9 di `tecnici_tessera`), nel rosso, tutta la polvere si mette in cammino verso la vasca. Poi sale il rosa.
  - `Fiato`: 10 sbuffi a respiro nelle zone fredde, sul segnale `fiato(secondi)` di `audio`; con `respiro.gd` di `meccaniche`, se lo trattieni non esce. `Fiato.di_altri(punto)` per il regista, una volta sola.
  - `Fascio`: cono di luce finto (mesh additiva, bordo morbido, rumore, sfuma vicino alla camera) su lampade, fessure, sole delle rapide e occhio-faro di `jilly_mente`. È l'unica aria del preset basso, dove la nebbia volumetrica è spenta.
  - `Vapore`, che c'è già, legato al fine corsa: le grate espirano quando la nave scende dalla loro parte, gli scarichi inspirano dall'altra.
- **Costo** 0,25 ms alto, 0,1 basso (S). **Rischio** 2: la nebbia che schiarisce i neri è la protesta del 30 ottobre; qui ogni granello prende solo la luce che c'è. **Prova** `impronta_luce.gd` di `luce`: neri invariati entro 3 punti. **Tocca** la nebbia viola B, che resta com'è. **Indietro** `aria = 0` per zona.

### 3.8 La grande onda · M (la curva c'è) · prima build, al servizio della Traversata
- **Vivi.** −3,0 s: la nave pende e non torna. Le lampade restano storte, le gocce si diradano. −1,2 s: silenzio. 0: il pavimento manca, le catene si allentano, la polvere sale. 0,5 s: il colpo. Tutto cade dall'altra parte: palloni, sdrai che strisciano di un palmo, un secchio. L'acqua copre i vetri. Dal bordo della piscina una lama corre sul pavimento verso di te, sei metri, ti bagna i piedi e si ritira.
- **Come.** È l'unico caso in cui `u(t)` lascia la formula: curva scritta, poi rientro in fase. Il segnale `onda(fase, tra)` dice a tutti &"annuncio", &"vuoto", &"colpo", &"coda". Lama: striscia di 40×12 quadrati con `water_flow.gdshader` e bordo di schiuma, una sola per `apertura`, `acqua` e me; dove passa resta bagnato un minuto. Gli oggetti si muovono su un tratto fisso, non con la fisica.
- **Due in tutto il gioco,** e la camera di `mani` e `post_camera` ne conta due: la Traversata al minuto 9 (la monta `apertura`, con la cupola coperta 13 s) e la ricaduta dopo il fiato (sezione 4). Alla leva della sala pompe no: lì c'è il risveglio di `tecnici_tessera`, e alla nave basta tacere. Le onde piccole (minuti 2 e 7) sono `spinta()`. Non uccide mai, non parte durante un avviso, né su scale, scivoli e gommoni (`vieta_onda`).
- **Costo** 0,8 ms per 9 s (S). **Rischio** 3. **Prova** foglio di otto fotogrammi; `test_grande_onda.gd`: mai durante un avviso, tutto torna al posto di prima. **Tocca** «l'asciutto è sicuro»: la lama è spavento, non pericolo. **Indietro** `Nave.onde_grandi = false`.

### 3.9 La finestra che manca · S · prima build, nel mazzo del `regista` al posto dell'evento 14
- **Vivi.** Sala, se ti attardi. Un colpo di mare, un *clac* nel quadro, e si spegne tutto. Sei secondi. Restano gli oblò: undici dischi pallidi in fila, che vanno su e giù. Li conti senza volerlo. Il settimo è nero. Torna chiaro, e si fa nero l'ottavo. Il nono. Viene verso di te. Le luci si riaccendono in tre colpi. La bambola è nella vasca, ferma dov'era. Quello che passava là fuori, no.
- **Come.** `Nave.buio(radice, 6.0)`: energie ed emissioni a zero in 0,12 s e ritorno in tre gradini; le emissioni le raccoglie già `LookSala._raccogli_emissioni()`. La fase di gioco non cambia. La macchia è un uniform di `oblo_mare.gdshader` (centro lungo il muro e larghezza) che corre a 2,5 m/s: gli oblò sono ogni 4 m (M), ne spegne uno ogni 1,6 s. È un nastro che si richiude attorno allo scafo (`racconto`, 7): non si vede e non si dice.
- **Quando.** Solo per chi quattro minuti dopo la Traversata è ancora in giro per la sala: è la «versione piccola» che il canone vuole per i lenti. Chi va dritto alla piscina non la vede, e lì il silenzio resta silenzio. Una volta sola.
- **Costo** zero. **Rischio** 1. **Prova** foglio di sei fotogrammi; `test_buio.gd`: energie identiche prima e dopo. **Tocca** niente. **Indietro** la carta esce dal mazzo.

### 3.10 Vetro appannato e muri che piangono · M · seconda build, con `materiali`
- **Vivi.** Un oblò opaco. Passi il palmo e vedi fuori. Più avanti, un altro: mentre lo guardi un dito disegna un cerchio, due occhi, una bocca. Il disegno è al rovescio: il dito è dall'altra parte, dove c'è il mare. Intanto la nave peggiora: al minuto 5 una colatura su un muro, al minuto 60 tutto un corridoio che scorre.
- **Come (P).** Condensa e viso sono già in `oblo_mare.gdshader`, il viso si traccia con un parametro da 0 a 1. La pulizia è una maschera da 128² per il vetro più vicino, dipinta dalla mano o dal getto: un `Lavabile` di `meccaniche`, che si richiude in 40 s. Muri: una funzione `velo(wp, normale)` in `nave_comune.gdshaderinc`, chiamata dal file comune di `materiali`: rivoli che scendono lungo `giu`, solo sulle pareti, guidati da `nave_acqua.y`. Le gocce di `WaterDripEmitter` cadono lungo `giu`; nel corridoio del fiume niente gocce, l'autore ha detto no.
- **Costo** 0,1 ms (S). **Rischio** 2: scintillio da lontano, si spegne sotto i 3 pixel. **Prova** `oblo_disegno.jpg` (P, da contrastare di più); quattro scatti dei muri a 0, 0,3, 0,6 e 1. **Tocca** i muri dei tecnici. **Indietro** `condensa = 0`, `bagnato = 0`.

### 3.11 Architettura, dati e API
Ogni reparto prende `u`, da −1 a 1, e ci mette il suo guadagno; i gradi veri restano qui. Quello che c'è (tappa A):
```gdscript
u  gradi  giu  tempo  ritmo  forza  richiamo  zona           # lo stato; ritmo è 0 mentre il mare trattiene il fiato
estremo(lato, u)  onda(fase, tra)  lampo(forza, dir)  tuono(forza, km)  colpo(forza)  fiato_mare(trattenuto)   # segnali
angolo(t)  fra(0.5)  imposta_forza(v, s)  umore(quanto, s)  spinta(gradi, s)  respinta()
appendi(nodo, perno, lungo, limite) -> Appeso  stacca(a)  sfasa(a, &"ferma" | &"contro" | &"verso" | &"doppio", s)
fulmine(forza, km, radente, azimut)  svela(nodo, s)  indica(punto)
grande_onda(lato) -> bool  vieta_onda(chi, si)  trattieni(s)  lascia_andare()
ferma(t)  ferma_a(-1.0)  riparti()                           # scatti e controlli
```
**Quello che manca, quasi tutto chiesto dagli altri:**
1. `avvisa(secondi)`: le tre avvisaglie, sempre uguali (lampade che non tornano, gocce che tacciono, un gemito). `apertura`, minuti 2, 7 e 9.
2. `grande_onda(lato, copertura := 4.0, dal_vuoto := false)`: 13 s per la Traversata; dal vuoto per la ricaduta, dove l'annuncio è il fiato.
3. L'elevazione in `fulmine()`: la soglia di `sala` vuole un lampo da nord a 47°, a 0,4 km.
4. `BUCHI`: gli otto buchi della cupola in una costante sola (apertura, sala, acqua, audio li copiano a mano).
5. `QUOTA_MARE := -0.55`, col pavimento della sala a zero: una sola per oblò, cielo, torre e tunnel.
6. `buio(radice, secondi)`, per il 3.9 e per chi spegne una stanza intera.
7. `Lei.punto_luce` e `Lei.vicinanza` appena `Lei` c'è. Oggi `_guarda_intorno()` chiama `get_nodes_in_group` quattro volte al secondo dentro `_process`: le regole di `tecnica` lo vietano, basta un registro.
8. **`culla(quanto)`**, per la legge 34. La ninna nanna di `racconto` dura 10,70 s, ma con la formula intera il giro della nave va da 9,7 a 11,8 s: a fine strofa la voce è fuori passo di 0,77 s in media, 1,14 al massimo (M). Mentre lei canta la seconda onda, quella da 7,3 s, si spegne in 5 s: resta un dondolio puro, e lo scarto scende a un centesimo (M). Si sente anche senza saperlo: quando canta, la tempesta diventa una culla.

Globali degli shader: `nave_giu` (w = forza), `nave_moto` (rollio, beccheggio, sussulto, **tempo della nave**), `nave_lampo`, `nave_lampo_dir`, `nave_acqua` (pioggia, muri bagnati, vento, fiato trattenuto), `nave_richiamo`, `nave_onda`. File nelle cartelle di `tecnica`: `tests/squadre/atmosfera/`, `riscaldamento/atmosfera/`, `innesti/<zona>/`.

### 3.12 Come si inclina una nave che non si inclina, in ordine di resa
| # | Trucco | Guadagno | Costo |
|---|---|---|---|
| 1 | L'orizzonte e il livello del mare negli oblò | 1,6 | quasi zero |
| 2 | Lampade e catene che pendono, e le ombre che portano con sé | 2,5 | 0,3 ms |
| 3 | L'ombra della cupola che cammina sul pavimento (la direzionale segue `giu`): 1,4 m nella sala accesa, 2,5 al buio (M) | 2 | zero |
| 4 | L'acqua delle vasche e il velo sui pavimenti | 0,4 | zero |
| 5 | Le colonne di pioggia e ogni goccia | 1 | zero |
| 6 | Il suono: gemiti solo al fine corsa, l'acqua nei tubi che passa da un orecchio all'altro | | zero |
| 7 | Porte, ante, un pallone che attraversa la sala da solo | | zero |
| 8 | L'acqua nella tua tanica, la manica, polvere, vapore, fiato | 1 | zero |
| 9 | La camera | **0** | |

**Il mal di mare.** La camera non pende: 0° sempre, 0,8° solo nelle due grandi onde (`mani`, confermato da `post_camera`). Muri, pavimento, mirino e HUD sono l'ancora: fra un estremo e l'altro cambia il 3% dell'immagine davanti agli oblò, il 15% col naso su una vasca (P). Periodo lungo, oltre dieci secondi, il beccheggio quasi niente, mai due effetti di camera insieme. Su scale, scivoli, gommoni e nella mira niente di nuovo. Opzione «Movimento della nave» 0-100%: a zero si fermano camera, torsioni e lama; lampade e oblò scendono a un terzo, così la regola si legge ancora.
**Bilancio** (S, 1080p, RTX 3060), dentro gli 1,2 ms che dà `tecnica`: oblò 0,15, pioggia 0,3, lampade 0,3, aria 0,25, grate e fessure 0,1; 2,0 nei nove secondi della grande onda. Medio 0,7. Basso 0,3: niente ombre mobili, metà granelli, fasci finti al posto della nebbia; oblò, acqua che pende e pioggia restano. CPU 0,4 ms. Memoria meno di 8 MB; nel pacchetto mezzo mega (la borsa ne dà uno in due col `regista`), i suoni stanno in quella di `audio`.
**Ordine di lavoro.** Prima build: 3.4, 3.3 e 3.5 insieme (gli shader ci sono), i punti 1-4 del 3.11 per `apertura` e `sala`, 3.2, 3.7, 3.6 con la luce, 3.8, `culla`; 3.9 è gratis dopo il 3.3. Seconda: sezione 4 e 3.10. **Se c'è posto per tre cose sole:** le finestre, le lampade all'unisono, la pioggia che si ferma.

## 4. L'idea che nessuno si aspetta: il mare trattiene il fiato
Sala al buio, minuto 80, la fossa. Piove dentro, dappertutto. Lei è sul bordo e alza lo sguardo. E tutto si ferma.

Non tu: il mare. In quattro decimi di secondo la pioggia rallenta e resta appesa a mezz'aria, migliaia di gocce tonde, immobili. Le onde si bloccano contro gli oblò. Le lampade restano storte, a metà corsa. L'acqua diventa vetro. Un secondo di niente. E sotto la pioggia che non c'è più senti una voce, a bocca chiusa. Non comincia: continua. Cantava dal primo minuto. Lei gira piano la testa, e il suo rosa passa di goccia in goccia per tutta la sala. Fai un passo. Le gocce ti si rompono addosso, *tic*, *tic*. Ti volti: nella pioggia ferma, dietro di te, è rimasto scavato un corridoio della tua forma. Lo sta guardando anche lei. Lo segue con l'occhio, dall'inizio alla fine. Fino a te. Poi abbassa la palpebra, e il mare ricade tutto insieme.

- **Perché funziona.** Per ottanta minuti la tempesta è stata l'unica cosa che non dipendeva da lei. È la cartolina di Steam, e si racconta a un amico in una frase: «la pioggia si ferma, e lei vede il buco che hai lasciato».
- **Per tutti, non solo per chi è stato visto.** `sala` e `jilly_mente` oggi lo danno solo a chi lei ha trovato. Ma nelle loro prove l'86% dei giocatori normali non viene mai visto: la scena più bella del gioco non la vedrebbe quasi nessuno. Stesso fermo, due sensi. A chi è stato trovato toglie il fiato. A chi è stato bravo lei spinge la Polaroid sul bordo, nella pioggia ferma, e il fiato lo trattiene lei: per non spaventarti, come si fa coi gatti.
- **Come.** Tutti leggono `nave_moto.w`: fermare quel numero ferma pioggia, onde, oblò, granelli e appesi; `Nave.trattieni(6.0)` c'è già, con l'acqua (`WaterManager.time_running`). Le particelle vanno a `speed_scale` 0, `Audio.silenzio(6.0, -60.0)`, la voce è di `audio`, la cupola a metà di `sala`. In `pioggia_buco.gdshader` il parametro `ferma` accorcia la striscia fino a farne una perla da 1,3 cm col suo riflesso e il rosa di `nave_richiamo` (scritto; lo scatto `fiato` è ancora da fare). Il corridoio: 24 posizioni del giocatore, una ogni 25 cm, in un uniform; le gocce a meno di 45 cm da quella linea spariscono.
- **Regole.** In quei sei secondi lei non prende. La ricaduta è la seconda grande onda e parte dal vuoto: il fermo è stato il suo annuncio. Per chi è stato trovato, dopo valgono le regole di oggi (1,6 s prima che possa prendere) e si passa col getto.
- **Quando.** Una volta per partita. Torna rovesciata nel finale: ti sdrai nella barca, *tum*, e la tempesta smette. Tutto a piombo, di colpo. Lì il mare aveva trattenuto il fiato; qui ha finito di cullare. È la cosa più dolce del gioco, ed è la più brutta.
- **Costo** 0,3 ms (S). **Rischio** 2: lei deve muoversi mentre il resto è fermo, quindi non legge l'orologio della nave. **Prova** scatti `fiato` e `corridoio`; `test_fiato.gd`: dopo, ogni orologio riparte da dov'era. **Tocca** i tempi della fossa (15 novembre), solo in più. **Indietro** `Nave.fiato = false`.

## 5. Asset nuovi
| Cosa | Da dove |
|---|---|
| Lampada a gabbia appesa (12-14 in tutto) | `lampada_gabbia.glb` più cavo e gancio procedurali, montati con `Posa.fissa_al_soffitto` |
| Shader `oblo_mare`, `pioggia_buco`, `cerchi_pioggia`, `nave_comune` | fatti (P); da fare `aria_vicina`, `fascio`, `appeso` |
| Alghe a nastro nelle vasche della sala | da codice, come `ribbon_arrays.gd` |
| Suoni: pioggia su piastrelle, su acqua e sullo scivolo, catena lunga, mare contro lo scafo (3 forze), lama che arriva e si ritira, grata che espira, dito sul vetro, gocce che si rompono addosso, la ricaduta | sintesi del gioco e Kenney CC0; gemiti, scricchiolii, vento e tuoni ci sono |

## 6. Cosa mi serve dagli altri
- **torre_inseguimento:** una quota sola del mare. La mia è −0,55 dal pavimento della sala: il fondo della torre a −20 e il tunnel a −30 sono sotto il pelo. L'anello «quarantasei metri sopra l'oceano» la contraddice. Propongo 12 m, con le creste che arrivano al vetro: più vicino, fa anche più paura. E il cilindro di 2,4 m attorno alla catena resta libero.
- **jilly_mente, sala:** il fermo per tutti e due i finali della fossa (sezione 4). **jilly_corpo, menu:** nastri e gocce di lei seguono `giu`, la testa mai: quando tutto pende lei resta dritta, nel menu come nel gioco.
- **luce:** disegna luna, respiro e lampo leggendo `Nave.giu`, `nave_lampo` e `nave_lampo_dir`; una luce mobile con ombra per zona nel conto; la meta che toglie il fulmine dal 40%. **acqua:** le sei righe del 3.4, il termine in `get_surface_height()`, la lama unica. **materiali:** la chiamata a `velo()`.
- **regista:** la curva comanda `forza`; `sfasa`, `indica`, `svela` e `Fiato.di_altri` sono suoi. **audio:** gemiti solo su `estremo`, pioggia e vento da `forza`, tuono da `Nave`, `fiato(secondi)`, `silenzio()`. **mani, meccaniche:** `giu` nella tanica, `respiro.gd`, `Lavabile`. **interfaccia:** l'opzione «Movimento della nave».
- **racconto:** la nanna parte dallo zero di `Nave.angolo` e accende `culla`; nel finale `spinta(2.0, 1.0)` al secondo 34 e `imposta_forza(0.0, 0.4)` quando ti sdrai (`tunnel_finale` la voleva ferma già al foglio: vince il canone).
- **zone:** tre-sei cose appese per stanza, dove si vede l'oblò, dove filtra il lampo, una `ZonaNave` per stanza. **tecnici_tessera:** la lampada ferma nel corridoio dei 25 secondi, la polvere fra 12,9 e 15,9. **tecnica:** shader nel riscaldamento, globali in `test_fondamenta.gd`.

## 7. Trappole
1. **Inclinare il livello, la gravità o il giocatore.** Rompe collisioni, enigmi e test. Si muove solo quello che è appeso, liquido o dipinto.
2. **Un secondo orologio.** Chi usa `TIME`, `randf()` o un seno suo per far dondolare qualcosa rompe l'unisono, e con lui la paura. Solo `nave_moto.w` e `Nave.u`.
3. **Sfasare per bellezza.** Una lampada fuori tempo senza motivo è una bugia. Una in tutto il gioco, ed è di lei.
4. **Il quarto segnale.** Il canone ne ammette tre alla volta per dire dov'è lei. Per questo ho tolto le pulci di mare, la polvere che corre sempre verso di lei, le lampade che la indicano in ogni zona: belle una per una, insieme rumore.
5. **Lampade mobili dentro il VoxelGI:** ogni spostamento lo ricalcola. Sempre `BAKE_DISABLED`. Gli strati di una luce già in scena si cambiano solo con `Strati`.
6. **Shader non riscaldati:** il primo lampo farebbe il blocco che la v0.3.14 ha tolto.
7. **Nebbia come cerotto.** Alzare la densità schiarisce i neri e riporta la protesta del 30 ottobre: l'aria si fa coi granelli e coi fasci, non col grigio.
8. **Controlli con la nave in moto.** Posizionamento, varchi e scatti girano sempre con `Nave.ferma()`.
9. **Rovinare l'avviso.** Quando il canto muore non succede nient'altro: niente onda, niente lampo, niente tuono in ritardo. Quei 3,5 secondi sono di lei.
10. **Troppo.** Al minuto 9 la nave si deve sentire appena. Se il giocatore dice «bello il rollio», è già sbagliato.
