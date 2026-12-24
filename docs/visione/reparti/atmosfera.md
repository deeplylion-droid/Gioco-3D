# Atmosfera viva: la nave respira

Reparto `atmosfera`, 24 dicembre, sulla 0.6.1. (P) = provato in un prototipo con Godot 4.7.2 e i modelli veri della sala; (M) = misurato sui file del repository; (S) = stimato, da misurare in gioco. Prototipo, shader e scatti: `/tmp/claude-0/s/039842774802/scratchpad/atmosfera_prova/` (`nave/*.gdshader`, `scatti/*.jpg`): da copiare subito nel ramo, lo scratchpad non dura.

## 1. Diagnosi
- **La nave non si muove.** In tutto il codice la parola «rollio» c'è una volta sola, per un gommone (`sala_sottomarino.gd:3498`). Lampade, acqua, tende, catene e porte stanno ferme per 45 minuti dentro una tempesta. L'acqua ha onde di 5-6 mm (`water_body.gd:226`).
- **Tre lampi che non si conoscono.** `Tempesta` vive solo nella sala e nel menu (`look_sala.gd:339`). Nella torre il lampo è una lampadina che si accende mezzo secondo in una stanza senza finestre e senza tuono (`sala_torre.gd:815`). Al risveglio ce n'è un terzo (`risveglio_squalo.gd:551`). Interni, tecnici, Risalita, condotte e tunnel della tempesta non sanno niente.
- **Quarantuno oblò ciechi.** La sala ne ha 22 a ovest e 19 a est, 21 all'altezza degli occhi (M, mesh `sala_obloi`): dischi neri in ogni scatto (`sala_accesa_05` g034 e g036, `sala_accesa_02` g011_o). Nel tunnel, che sta sotto il mare, gli oblò sono pastiglie azzurre a tinta unita (`sala_sottomarino.gd:2119`, `sottomarino_01`).
- **La cupola è rotta e non ci piove.** Il modello ha otto lastre rotte e le schegge a terra sotto, «lì piove dentro» (`tools/blender/ambiente_sala.py:114`). In gioco cadono quattro gocce, in altri punti (`look_sala.gd:663`).
- **Non c'è aria.** La polvere è in una stanza sola (`look_sala.gd:658`). Interni, Risalita, condotte e tunnel: né polvere, né vapore, né foschia. Per questo il rosso è una parete piatta (`interni_01` g002, `risalita_00` g001) e il buio è nero (`tecnici_00`).
- **Il cielo finisce all'orizzonte.** `cielo_tempesta.gdshader:30` blocca l'altezza a zero: sotto non c'è il mare, c'è una tenda di strisce (`torre_00` g000_o, `tecnici_05` g029).
- **Il fulmine arriva al 40%.** `luci_bianche.gd:172` lo conta fra le luci bianche (saturazione 0,26, la soglia è 0,30): 7,0 diventa 2,8.
- **Tutto è già appeso, e fermo:** catena di lampade della torre (`sala_torre.gd:1657`), teli e festone della sala, secchio gigante sul suo perno, stendardi, tenda, flebo e cavallo a dondolo in infermeria, salvagenti, l'anta dell'armadietto, le pale della camera delle onde.

## 2. La visione
La stanza mente: dritta, ferma, bullonata. La gravità no. Tutto quello che non è avvitato la segue, e la segue insieme: lampade, acqua, tende, pioggia, porte, il mare dietro il vetro. Vanno a sinistra, si fermano, tornano. Dopo dieci minuti non lo vedi più, ma il tuo corpo sì.

Poi, in fondo al corridoio, una lampada sola pende dalla parte sbagliata.

**L'unisono è la nave. Lo sfasamento è lei.** È la grammatica di tutto il reparto: nessun mostro, nessun suono, una cosa sola fuori tempo. E la tempesta non è il tempo che fa: è il suo umore. Quando la spruzzi, due secondi dopo il mare colpisce la nave. Quando canta, si calma. Alla fine, quando è contenta, smette.

## 3. Interventi
### 3.0 L'arco della tempesta
`forza` va da 0 a 1 e la comanda la curva del regista; qui i valori di partenza. Il rollio vero è `0,35 + 3,15·forza^1,25` gradi.

| Zona | forza | L'aria | Il segno della nave |
|---|---|---|---|
| Menu | 0,35, con un colpo a 14 s | pioggia sul vetro | pende tutto, lei resta a piombo |
| Risveglio, interni | 0,25 | polvere secca, il tuo fiato | una lampada che pende, il primo oblò che va sotto, le porte |
| Sala | 0,35 | nebbiolina sotto gli otto buchi | 34 oblò aperti, colonne di pioggia, ombre della cupola che camminano |
| Tecnici, pompe | 0,30 · alla leva 1,0 per 9 s | vapore a respiri dalle grate | catene, pale; la prima grande onda è il suo risveglio |
| Rapide, fiume, infermeria | 0,45 | spore, foschia a mezza gamba | lampade a gabbia, tenda, flebo, cavallo a dondolo |
| Show, magazzino | 0,50 | polvere nei fari, film che scintilla | sipario, fari appesi, bancali |
| Sala al buio | 0,65 | pioggia fitta, granelli rosa | **il mare trattiene il fiato** (sezione 4) |
| Torre, condotte | 0,80 → 0,85 | pioggia nel vuoto, spruzzi sospesi | la catena in risonanza, gli stendardi |
| Tunnel | 0,60, periodo più lungo | plancton, neve marina | scafo che scricchiola, alghe negli oblò |
| Finale | 1,0 → 0 in un secondo | niente | tutto a piombo, di colpo |

### 3.1 `Nave`: un respiro solo per tutto il gioco · L · prima build
- **Vivi.** Primi trenta secondi, a terra. La lampada sopra di te pende a sinistra, resta tre secondi, torna. Un rivolo d'acqua sul pavimento fa lo stesso. Nessuno te lo spiega: sai che sei su una nave, e che va male.
- **Come.** `addons/grafica/nave/nave.gd`, autoload dopo `WaterManager`, `process_priority` −950. Un orologio, un angolo, un vettore: `giu`, la verticale vera nello spazio della nave. Il livello non si muove mai: né collisioni, né gravità, né giocatore. Il moto è una funzione del tempo, senza caso: `u(t) = (0,72 + 0,28·sin(2πt/53)) · (0,74·sin(2πt/10,7) + 0,26·sin(2πt/7,3 + 1,3))`. Due ore simulate (P): mai oltre 1, un fine corsa ogni 6,2 s in media, mai due respiri uguali. `ZonaNave` (Area3D copiata da `ZonaNebbiaViola`, `controlla_subito()` compreso) dà forza e aria della stanza. Sei parametri globali degli shader (3.12).
- **Costo** CPU 0,05 ms (S). **Rischio** 2. **Prova** `test_nave.gd`: stesso `t`, stesso angolo; limiti rispettati in due ore; `Nave.ferma(t)` fissa la nave per scatti e controlli, come `ferma_gommoni()`. **Tocca** niente. **Indietro** `Nave.attiva = false`.

### 3.2 Tutto pende insieme, e una cosa no · M · prima build
- **Vivi.** Corridoio di servizio, cinque lampade a gabbia. Vanno e vengono, e le ombre dei tubi con loro. La terza è ferma. Ci passi sotto con gli occhi in su. Dopo tre metri, alle tue spalle, ricomincia a oscillare. Nient'altro. In infermeria il cavallo a dondolo va piano, a tempo con la nave; accendi la lastra e lo senti al doppio. Ti giri: va ancora, da solo, e rallenta.
- **Come.** `Appeso` (RefCounted, tutti in un ciclo dentro `Nave`): nodo, perno, lunghezza, guadagno 2,5, limite 9°, molla smorzata. Si aggiornano solo entro 30 m, al più 40 alla volta. Cavi, teli, alghe e corde li muove il vertex shader (`nave_appeso()`), senza script. `Nave.sfasa(appeso, &"ferma" | &"contro" | &"verso", secondi)` è lo strumento del regista: al più due volte per zona, mai a caso.
- **La catena della torre** è lunga 28,2 m (M): per natura oscilla in 10,6 s, quasi come la nave. Nella simulazione va in risonanza da sola: 2,7° di nave diventano 6,2° di catena, con due secondi e mezzo di ritardo (P). Il vuoto intorno è di almeno 2,38 m (M, su 401.000 triangoli), quindi si ferma a 4,5°: tre grappoli di lampade che spazzano più di quattro metri di pozzo, e le ombre degli scivoli ti girano addosso mentre salti.
- **Costo** 0,2 ms di CPU; al massimo 2 luci in movimento con le ombre (limite del reparto luce), le altre `BAKE_DISABLED` e senza ombra (S 0,6 ms). **Rischio** 2: compenetrazioni agli estremi. **Prova** due stati nuovi in `controllo_posizionamento.gd`, `nave_sinistra` e `nave_destra`; foglio di tre scatti per zona (−1, 0, +1). **Tocca** le lampade fisse di oggi: energia e colore restano quelli. **Indietro** guadagno 0.

### 3.3 Trentaquattro finestre sul mare · M · prima build
- **Vivi.** Sala, lato ovest. Undici oblò in fila all'altezza degli occhi. L'orizzonte è storto e si raddrizza. Poi il mare sale, tutto insieme, vetro dopo vetro: verde, bolle, buio. Due secondi. Nell'ultimo oblò, prima che l'acqua scenda, qualcosa di chiaro si stacca dal vetro.
- **Come (P).** `oblo_mare.gdshader` sulla superficie `M_amb_vetro_oblo` di `sala_obloi`: un materiale, una chiamata di disegno. Il raggio della camera passa dal vetro e incontra un mare calcolato (14 passi, solo sui pixel del vetro), orizzontale secondo `giu`. Onde, schiuma, cielo, lampi, rivoli, e la linea dell'acqua che sbatte sul vetro. È la tecnica di `oblo_abisso.gdshader`, già approvata. I sette oblò a est che danno sulla torre (z fra −26 e −4) restano ciechi e appannati. Lo stesso shader va negli oblò degli interni e, in versione profonda (neve marina, alghe, ogni tanto la sua luce lontana), al posto di `_mat_oblo()` nel tunnel, con la stessa luce media di oggi.
- **Un vetro nuovo ovunque.** `Oblo.metti(padre, centro, normale, raggio)`: flangia e disco a filo del muro, nessun buco da fare. Una stanza cieca diventa una stanza di nave in una riga.
- **Costo** 0,15 ms (S), nessuna texture nuova. **Rischio** 1. **Prova** tre scatti a −3°, 0 e +3° (P, `scatti/oblo_*.jpg`); luce media nel tunnel uguale a oggi ±5%. **Tocca** i vetri neri della sala; gli oblò con lei (`ObloLei`) no. **Indietro** si toglie l'override del materiale.

### 3.4 L'acqua pende · S · prima build
- **Vivi.** La vasca d'arrivo si inclina. L'acqua sale di un palmo sul lato verso di te, bagna una fascia di piastrelle, torna via, e la fascia resta lucida e scura. Alla dodicesima volta sulla fascia bagnata c'è l'impronta di una mano.
- **Come (P).** Nel prototipo bastano sei righe. In `water_common.gdshaderinc:65` il livello diventa `a.x + nave_pendenza_acqua(punto − centro)`, e così caustiche, bordo bagnato e colore sott'acqua seguono da soli; in `water_surface.gdshader` lo stesso termine nel vertex, nella normale e nel livello dei riflessi. Lo stesso va in `WaterBody.get_surface_height()` per giocattoli e galleggianti, e in `liquid_fill.gdshader` per la tanica delle `mani`. Guadagno 0,4: a tempesta piena ±8,5 cm in una vasca di 7 m, ±17 nella piscina (P), sempre 3 cm sotto il bordo tranne nella grande onda. Livelli di gioco, guado e nuoto restano quelli di oggi.
- **Costo** zero. **Rischio** 2: soglie di gioco lette sulla quota ferma, da controllare con `test_enigma_giocattoli` e `test_pozze`. **Prova** `scatti/vasca_a.jpg` e `vasca_b.jpg` (P). **Tocca** l'acqua ferma. **Indietro** guadagno 0.

### 3.5 Otto colonne di pioggia · M · prima build
- **Vivi.** Entri in sala e senti che piove dentro. Dal buio, a diciotto metri, scendono otto colonne d'acqua: cinque nella piscina, una sul passaggio davanti alla vasca di lei, una sulla spiaggia, una accanto alla vasca d'arrivo. Quando la nave pende, le colonne pendono. Lampo: diventano d'argento, tutte insieme, e per un istante vedi quanto è alta la cupola.
- **Come (P).** Le posizioni vengono dal modello (M): (6,9; 15,7; −10,7) (1,0; 14,5; −15,6) (−3,2; 17,3; −9,0) (−4,0; 17,3; −8,2) (−12,2; 13,2; −3,8) (−6,8; 14,5; 3,2) (1,0; 14,5; 5,6) (2,0; 17,7; −2,6). Una `MultiMesh` da 260 strisce per buco, mossa solo dal vertex shader lungo `giu`; un `FogVolume` a cilindro che segue la colonna; i cerchi dove arriva (nelle vasche con `add_impulse`). Le strisce non scendono mai sotto 1,1 pixel: niente «puntini bianchi», il difetto della v0.3.2. Sotto la colonna del passaggio il getto si ricarica un filo e lo zaino tamburella.
- **Costo** 2.080 strisce, 0,2 ms; nebbia 0,2 (S). **Rischio** 1. **Prova** `scatti/ingresso_lampo.jpg` e `buco_lampo.jpg` (P): sono già due cartoline. **Tocca** le quattro gocce di `look_sala.gd:663`, che restano. **Indietro** `Nave.pioggia_dentro = false`.

### 3.6 Un fulmine solo, e quello che svela · M · prima build, insieme alla luce
- **Vivi.** Il lampo non viene sempre dall'alto. Uno su tre è radente, da ovest: undici dischi di luce attraversano gli oblò e si stampano sul pavimento della sala per un decimo di secondo. Uno dei dischi non è vuoto. Ti volti verso il vetro: solo mare.
- **Come.** `Nave` decide quando, da dove e quanto lontano; il reparto luce lo disegna con la sua direzionale unica. Radente vuol dire elevazione 21° invece di 48-72° (`tempesta.gd:97`) e `cast_shadow` spento su `sala_obloi`: i muri hanno già i fori veri, e i dischi escono da soli, senza luci in più **(P, `scatti/ovest_lampo.jpg`)**. Nelle stanze chiuse il lampo entra dalle fessure: striscia emissiva e `OmniLight3D` da 2 m sotto porte, grate e serrande, una decina di punti in tutto. `Nave.svela(nodo, secondi := 0.12)` mostra una cosa solo nel primo impulso.
- **L'ombra sulla cupola, una volta sola per partita.** Un lampo dall'alto stampa sul fondo della piscina la gabbia dei costoloni, come oggi. Ma fra i costoloni ci sono nove nastri larghi un metro, che abbracciano tutta la cupola. Alzi la testa: buio. Al lampo dopo, niente. È una mesh da 700 triangoli appoggiata fuori dal vetro, `SHADOWS_ONLY`. La bambola è alta due metri; quello che la indossa no.
- **Regole.** Mai più di tre impulsi al secondo, `riduci_lampi` vale per tutti, tuono a 2,9 s per km. La luce del fulmine esce dal 40% con una meta letta da `VarianteLuci._esclusa()`; nel menu si abbassa a mano l'energia, così resta come l'ha approvato l'autore il 23 ottobre.
- **Costo** zero in più. **Rischio** 2. **Prova** `conca_lampo.jpg` e `conca_ombra.jpg`; stesso lampo in tutte le zone caricate. **Tocca** `lampo()` della torre, che diventa un lampo di `Nave` col suo tuono. **Indietro** `Nave.radenti = 0`.

### 3.7 L'aria di ogni stanza · M · prima build
- **Vivi.** Il corridoio rosso non è più un muro rosso: è un cono di polvere rossa in cui entri. Il tuo fiato si vede. Ti fermi, trattieni il respiro, e davanti all'angolo buio una nuvoletta di fiato c'è lo stesso.
- **Come.** Quattro pezzi, tarati per zona dalla tabella 3.0.
  - `AriaVicina`: 220 granelli in una scatola di 5×3×5 m che gira attorno alla camera (posizione a modulo nel vertex shader, luci per vertice). Sempre presente, mai un punto d'inizio. Cade lungo `giu`, e quando lei è vicina scorre verso `nave_richiamo`: l'aria la indica prima della luce. Sostituisce `Pulviscolo` in sala.
  - `Fiato`: 10 sbuffi ogni 3,5 s nelle zone fredde, a tempo col fiato dell'audio. `Fiato.di_altri(punto)` per il regista.
  - `Fascio`: cono di luce finto (mesh additiva, bordo morbido, rumore, sfuma vicino alla camera) su lampade e fessure. È l'unica aria del preset basso, dove la nebbia volumetrica è spenta.
  - `Vapore`, che c'è già, legato al fine corsa: le grate espirano quando la nave scende dalla loro parte, gli scarichi inspirano dall'altra.
- **Costo** 0,3 ms alto, 0,1 basso (S). **Rischio** 2: la nebbia che schiarisce i neri è la lamentela del 30 ottobre; qui ogni granello prende solo la luce che c'è. **Prova** `impronta_luce.gd` della luce: neri invariati entro 3 punti. **Tocca** la nebbia viola B, che resta com'è. **Indietro** `aria = 0` per zona.

### 3.8 La grande onda · L · prima build (due usi scritti, poi al regista)
- **Vivi.** −3,0 s: la nave pende e non torna. Le lampade restano storte, la pioggia si allontana. −1,2 s: silenzio. 0: il pavimento manca, le catene si allentano, la polvere sale. 0,5 s: il colpo. Tutto cade dall'altra parte: palloni, sdrai che strisciano di un palmo, un secchio. L'onda copre la cupola e per quattro secondi la sala è verde, sott'acqua. Dal bordo alto della piscina una lama d'acqua corre sul pavimento verso di te, sei metri, ti bagna i piedi e si ritira. Nella lama che torna c'era una mano.
- **Come.** `Nave.grande_onda(lato)` è l'unico caso in cui `u(t)` lascia la formula: curva scritta di 9 s, poi rientro in fase. Segnale `onda(fase, tra)` con &"annuncio", &"vuoto", &"colpo", &"coda": chi ascolta sa quando. Copertura: uniform `onda` in `vetro_cupola.gdshader` e direzionale verde (evento 14 del regista). Lama: striscia di 40×12 quadrati con `water_flow.gdshader`, bordo di schiuma, lascia `nave_acqua.y` più alto per un minuto. Le due scritte: alla leva della sala pompe e all'uscita dalla sala al buio.
- **Non uccide mai**, non parte se `AcquaDiLei` non è LONTANA o CALMA, né su scale, scivoli e gommoni; almeno 6 minuti fra due.
- **Costo** 0,4 ms per 9 s (S). **Rischio** 3. **Prova** foglio di otto fotogrammi; `test_grande_onda.gd`: mai durante un avviso, tutto torna al posto di prima (gli oggetti si muovono su un tratto fisso, non con la fisica). **Tocca** «l'asciutto è sicuro»: la lama è spavento, non pericolo. **Indietro** `Nave.onde_grandi = false`.

### 3.9 Il vetro appannato · M
- **Vivi.** Un oblò opaco. Passi il palmo e vedi fuori. Più avanti, un altro: mentre lo guardi, un dito disegna un cerchio, due occhi, una bocca. Il disegno è al rovescio: il dito è dall'altra parte, dove c'è il mare.
- **Come (P).** La condensa è già in `oblo_mare.gdshader`, e il viso si traccia con un parametro da 0 a 1. La pulizia è una maschera da 128² per il vetro più vicino, dipinta con `Image.blend_rect` dalla mano (gesto 16 di `mani`) o dal getto (`WaterHitbox`): un `Lavabile` di `meccaniche`. Si richiude in 40 s.
- **Costo** 16 KB per vetro. **Rischio** 1. **Prova** `scatti/oblo_dito.jpg`. **Tocca** niente. **Indietro** `condensa = 0`.

### 3.10 Muri che piangono · M (con materiali e acqua)
- **Vivi.** Minuto 5: una colatura su un muro. Minuto 60: tutto un corridoio che scorre. Le gocce sul soffitto si radunano dove la nave pende, tremano, cadono.
- **Come.** Una funzione `velo(wp, normale)` accanto a `water_wet_band()`: rivoli in colonne che scendono lungo `giu`, solo sulle pareti, guidati dal globale `nave_acqua.y`. La leggono `wet_surface.gdshader`, `parete.gdshader` e `pelle_nave.gdshader`. Le gocce restano quelle di `WaterDripEmitter`, che ora cade lungo `giu`.
- **Costo** 0,2 ms (S). **Rischio** 2: scintillio da lontano, si spegne sotto i 3 pixel come i rivoli della cupola. **Prova** quattro scatti a 0, 0,3, 0,6 e 1. **Tocca** i muri dei tecnici. **Indietro** valore 0.

### 3.11 Le pulci di mare · M
- **Vivi.** Sotto le lampade, bestioline grigie da un centimetro. Scappano dai tuoi piedi. Le ignori. Poi, nel corridoio del fiume, corrono tutte dalla stessa parte: verso l'acqua. Un secondo dopo si accende il rosa.
- **Come.** `PulciDiMare`: una `MultiMesh` da 60 per zona bagnata, zampe nel vertex shader, direzione aggiornata 20 volte al secondo. Fuggono dal giocatore, vanno verso `nave_richiamo`. **Dove ci sono non mentono mai**: anticipano la luce di 0,8 s, sempre. È un aiuto per chi guarda in basso, non cambia i 3,5 s dell'avviso.
- **Costo** 0,1 ms (S). **Rischio** 2: chi non sopporta gli insetti; un'opzione le toglie. **Prova** `test_pulci.gd` su 200 arrivi. **Tocca** niente. **Indietro** opzione.

### 3.12 Architettura, dati e API
Nome unico: **`Nave`** (chi ha scritto `Mare.angolo(t)` usi `Nave.angolo(t)`). Ogni reparto prende `u`, da −1 a 1, e ci mette il suo guadagno; i gradi veri restano qui.
```gdscript
signal estremo(lato: int, u: float)          # fine corsa: qui gemono i metalli, si muovono porte e grate
signal onda(fase: StringName, tra: float)    # la grande onda
signal lampo(forza: float, dir: Vector3)     # e tuono(forza, km), come Tempesta oggi
var forza: float; var u: float; var giu: Vector3
func angolo(t := adesso) -> float            # deterministico; fra(0.5) = la nave tra mezzo secondo (i bambini la anticipano)
func imposta_forza(v: float, secondi := 20.0); func spinta(gradi: float, secondi: float)
func appendi(nodo: Node3D, perno: Vector3, lungo: float, limite := 9.0) -> Appeso
func sfasa(a: Appeso, come: StringName, secondi: float); func indica(punto: Vector3)   # 75 s di smarrimento: lampada e lampo verso la meta
func fulmine(forza: float, km: float, radente := false); func svela(nodo: Node3D, secondi := 0.12)
func grande_onda(lato := 0) -> bool; func trattieni(secondi: float); func ferma(t: float)
```
Globali degli shader, registrati come in `water_manager.gd:78`: `nave_giu` (vec4, w = forza), `nave_moto` (rollio, beccheggio, sussulto, **tempo della nave**), `nave_lampo`, `nave_lampo_dir` (nomi del reparto luce), `nave_acqua` (pioggia, bagnato), `nave_richiamo` (dove tira lei: `AcquaDiLei.punto_luce` e `vicinanza`, letti dal gruppo `lei_nell_acqua`). Funzioni in `nave_comune.gdshaderinc` (P). Tutto il mondo legge lo stesso orologio: da qui viene la sezione 4.
**L'umore del mare.** `respinta` di `AcquaDiLei` e `lei_respinta` del tunnel: colpo sullo scafo dopo 1,2-2 s e `forza` +0,15 per 20 s. Canto: −0,1. Sono due righe, e il mare diventa suo.

### 3.13 Come si inclina una nave che non si inclina, in ordine di resa
| # | Trucco | Guadagno sul vero | Costo |
|---|---|---|---|
| 1 | L'orizzonte e il livello del mare negli oblò | 1,6 | quasi zero |
| 2 | Lampade e catene che pendono, e le ombre che portano con sé | 2,5 | 0,8 ms |
| 3 | L'ombra della cupola che cammina sul pavimento (la direzionale segue `giu`): circa 2 m a tempesta media | 2 | zero |
| 4 | L'acqua delle vasche e il velo sui pavimenti | 0,4 | zero |
| 5 | Le colonne di pioggia e ogni goccia | 1 | zero |
| 6 | Il suono: gemiti solo al fine corsa, l'acqua nei tubi che passa da un orecchio all'altro | | zero |
| 7 | Porte, ante, un pallone che attraversa la sala da solo | | zero |
| 8 | L'acqua nella tua tanica e la manica che pende | 1 | zero |
| 9 | Polvere, vapore, fiato | 1 | zero |
| 10 | La camera | **0** | |

**Il mal di mare.** La camera non pende mai: 0° sempre, 0,8° solo nella grande onda (deciso insieme a `mani`). Muri, pavimento, mirino e scritte restano l'ancora ferma: più di tre quarti dell'immagine non si muove. Periodo lungo, oltre dieci secondi, movimenti morbidi, mai rollio e beccheggio insieme, mai un secondo effetto di camera nello stesso momento. Su scale, scivoli, gommoni e nella mira niente di nuovo. Opzione «Movimento della nave» 0-100% (scheda Controlli): a zero si fermano camera, torsioni e lama; lampade e oblò scendono a un terzo, così la regola dello sfasamento si legge ancora.

**Bilancio** (S, 1080p, RTX 3060): alto 1,8 ms di regola e 2,3 nella grande onda; medio 1,0; basso 0,3 (niente ombre mobili, metà granelli, fasci finti al posto della nebbia; oblò, acqua che pende e pioggia restano, costano quasi niente). CPU 0,4 ms. Memoria: meno di 8 MB. Nel pacchetto: meno di 2 MB, sotto il limite di 1,95 GB dell'exe unico.

**Ordine di lavoro.** 3.1, poi 3.4, 3.3 e 3.5 insieme (gli shader ci sono), poi 3.2, 3.7, 3.6 con la luce, 3.8, sezione 4. Dopo: 3.9, 3.10, 3.11.

## 4. L'idea che nessuno si aspetta: il mare trattiene il fiato
Sala al buio. Lei si affaccia dalla fossa e ti guarda. E tutto si ferma.

Non tu: il mare. In quattro decimi di secondo le otto colonne di pioggia rallentano e restano appese a mezz'aria, migliaia di gocce tonde, immobili. Le onde si bloccano contro gli oblò. Le lampade restano storte, a metà corsa. L'acqua diventa vetro. Nessun suono, per la prima volta in un'ora e mezza: solo il tuo cuore. Lei gira piano la testa, e il suo rosa passa di goccia in goccia, per tutta la sala. Puoi camminare. Le gocce ti si rompono addosso, *tic*, *tic*, e per terra dietro di te resta il disegno asciutto di dove sei passato. Sei secondi. Poi lei china la testa, e il mare ricade tutto insieme.

- **Perché funziona.** Per un'ora la tempesta è stata l'unica cosa che non dipendeva da lei. È la cartolina di Steam, ed è una cosa che si racconta a un amico con una frase.
- **Come.** Tutti leggono `nave_moto.w`: fermare quel numero ferma pioggia, onde, oblò, granelli, appesi. `WaterManager.time_running = false` esiste già (`water_manager.gd:34`), le particelle vanno a `speed_scale` 0, `Audio.silenzio(6.0, -60.0)`. In `pioggia_buco.gdshader` il parametro `ferma` accorcia la striscia fino a farne una perla con il suo riflesso e il rosa di `nave_richiamo` **(P)**; 5.000 perle in più attorno alla camera, solo per quei secondi. Quelle a meno di 40 cm scoppiano.
- **Quando.** Una volta sola, qui. Torna rovesciata nel finale: il bambino ti porge il disegno, lei è contenta, e la tempesta smette. Tutte le lampade della nave a piombo, di colpo. È la cosa più brutta che possa succedere.
- **Costo** 0,2 ms (S). **Rischio** 2: lei deve muoversi mentre il resto è fermo (`LeiSbuca` non legge l'orologio della nave). **Prova** `scatti/fiato.jpg`; `test_fiato.gd`: dopo, ogni orologio riparte da dov'era. **Tocca** la prima affacciata nella fossa: tempi e regole della 0.4.0 restano, il fermo sta dentro i 3 s in cui già non può prenderti, allungati a 6. **Indietro** `Nave.fiato = false`.

## 5. Asset nuovi
| Cosa | Da dove |
|---|---|
| Lampada a gabbia appesa (12-14 in tutto) | `lampada_gabbia.glb` più cavo e gancio procedurali, montati con `Posa.fissa_al_soffitto` |
| Shader: `oblo_mare`, `pioggia_buco`, `cerchi_pioggia`, `nave_comune` | fatti (P); da fare `aria_vicina`, `fascio`, `appeso`, variante profonda |
| La cosa sulla cupola: nove nastri, solo ombra | da codice (P) |
| Pulce di mare, 60 triangoli, una texture 128² | Blender |
| Alghe a nastro per vasche e oblò | da codice, come `ribbon_arrays.gd` |
| Suoni: pioggia su piastrelle e su acqua, catena lunga, mare contro lo scafo (3 forze), lama che arriva e si ritira, grata che espira, dito sul vetro bagnato, gocce che si rompono addosso, la ricaduta | sintesi del gioco e Kenney CC0; gemiti, scricchiolii, vento e tuoni ci sono |

## 6. Cosa mi serve dagli altri
- **luce:** disegna luna, respiro e lampo leggendo `Nave.giu`, `nave_lampo` e `nave_lampo_dir`; due posti nel conto delle luci mobili con ombra; la meta che esclude il fulmine dal 40%.
- **acqua:** le sei righe del 3.4 nell'addon, il termine in `get_surface_height()`, `velo()`; la lama della grande onda.
- **regista:** la curva comanda `forza`; `sfasa`, `indica`, `svela` e `fiato.di_altri` sono suoi. **audio:** gemiti solo su `estremo`, pioggia e vento da `forza`, ovattati per zona; il tuono da `Nave`.
- **post_camera e mani:** la camera a 0°, 0,8° nella grande onda; `giu` nella tanica. **materiali:** `velo()` nei muri. **interfaccia:** le due opzioni, movimento della nave e pulci.
- **zone (interni, tecnici, risalita, show, torre):** tre-sei cose appese per stanza, dove si vede l'oblò, dove il lampo filtra; la torre tiene libero il cilindro di 2,4 m attorno alla catena. **menu:** la bambola a piombo mentre il resto pende.
- **jilly_corpo:** lei non è della nave, è del mare: resta sempre a piombo su `giu`, quindi nella stanza sembra appena inclinata. **bambini:** si inclinano mezzo secondo prima della nave, tutti insieme.
- **racconto:** il sì all'ombra sulla cupola. **tecnica:** autoload, globali e shader nuovi in `RiscaldamentoShader.materiali()` ed `effetti_campione()`.

## 7. Trappole
- **Inclinare il livello, la gravità o il giocatore.** Rompe collisioni, enigmi e 60 test. Si muove solo quello che è appeso, liquido o dipinto.
- **Un secondo orologio.** Chi usa `TIME`, `randf()` o un seno suo per far dondolare qualcosa rompe l'unisono, e con lui la paura. Solo `nave_moto.w` e `Nave.u`.
- **Sfasare per bellezza.** Una lampada fuori tempo senza motivo è una bugia: dopo tre, la regola è morta.
- **Lampade mobili dentro il VoxelGI:** ogni spostamento lo ricalcola. Sempre `BAKE_DISABLED`. E mai cambiare gli strati di una luce già in scena senza `Strati`.
- **Shader non riscaldati:** il primo lampo farebbe lo scatto che la 0.3.14 ha tolto.
- **Riferimenti ai nodi morti.** A ogni morte la sala si ricarica: `Nave` tiene gli appesi per id e li dimentica, o `test_memoria_morti` diventa rosso.
- **Nebbia come cerotto.** Alzare la densità schiarisce i neri e fa tornare la protesta del 30 ottobre: l'aria si fa coi granelli e coi fasci, non col grigio.
- **Controlli con la nave in moto.** Posizionamento, varchi e scatti girano sempre con `Nave.ferma()`.
- **Troppo.** Al minuto 7 la nave si deve sentire appena. Se il giocatore dice «bello il rollio», è già sbagliato.
