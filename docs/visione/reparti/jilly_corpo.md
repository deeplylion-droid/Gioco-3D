# Il corpo di Jilly: vinile, luce, occhio, bocca

Reparto `jilly_corpo`, 24 dicembre, sulla 0.6.1. Percorsi relativi a `godot/`. **(P)** provato oggi in Godot 4.7.2 sul modello vero; **(M)** misurato sugli scatti o letto nel codice; **(S)** stima, RTX 3060 a 1080p, preset alto.

**Non è solo carta: il corpo nuovo gira già.** `/tmp/claude-0/s/039842774802/scratchpad/jilly_corpo/consegna/` (19 MB): sette shader e un include, il modello pronto, la trama 3D, gli strumenti, il banco degli scatti e quattordici fogli prima/dopo in `prove/`. **Si copia nel repository il primo giorno, prima che la macchina si spenga.** Forma, scheletro, clip e texture approvate sono identici: al modello ho aggiunto due attributi per vertice.

## 1. Diagnosi: perché oggi non fa paura

La guardi e vedi un giocattolo ben illuminato. Le manca tutto quello che un occhio umano cerca, in mezzo secondo, per decidere se una cosa è viva.

1. **L'occhio è un adesivo.** (M) La pupilla è viola, non nera: luminanza 0,033, contrasto con l'iride 4,4 a 1. E si fa luce da solo (`medusa_occhio.gdshader:18` e `:62`), quindi al buio è un disco uguale da ogni lato. La cornea nel modello c'è, ma con alfa 0,06: riflette il 6% del mondo, cioè niente. `scatti/lei_oblo.jpg`, `scatti/titolo.jpg`, `prove/02`.
2. **È illuminata come in una fototessera.** (M) La «sua» luce è una lampada appesa davanti al petto: `lei_oblo.gd:133`, `lei_tunnel.gd:102`, `acqua_di_lei.gd:761` e `:994`, `sala_inseguimento.gd:757`. Luce frontale: viso piatto, corpo nero, nessuna forma. In quattro rosa diversi.
3. **La bocca non l'ha mai vista nessuno.** (M) Nella presa va da chiusa a spalancata in **0,22 s** (da 0,54 a 0,76), e proprio lì cadono tre raffiche di glitch (`jumpscare_glitch.gd:16`: 0,52 · 0,66 · 0,80) e poi il nero (`death_sequence.gd:89`). Nel tunnel, al contrario, è aperta dal primo fotogramma per quattro minuti: diventa un cappello.
4. **I denti sono una pannocchia.** (M) 485, tutti dello stesso avorio, illuminati da davanti, con la gola scura dietro: si vede la plastica, non il pozzo. `docs/report/controllo_v032/14_presa_di_lato_dopo.jpg`.
5. **I capelli sono un casco.** (M) 44.352 triangoli pesati al 100% su un osso solo. Anche a testa in giù sott'acqua stanno in piega: fette di pancetta attorno a un occhio (`scatti/lei_oblo.jpg`, `prove/10`).
6. **La pelle è plastica appena uscita dallo stampo.** (M) Ruvidità costante 0,1 e vernice a 0,03: puntini bianchi dove dovrebbe esserci una forma. `medusa_ruvidezza_4k` si carica e non la usa nessuno; colore e normali 4K si caricano due volte. Circa 45 MB video buttati.
7. **La campana ha i geroglifici.** (M) I canali escono da una soglia di luminosità (`medusa_campana.gdshader:22` e `:43`) su un atlante a pezzi: macchie gialle, non vene. `docs/proposte/medusa/scheda/2_dettagli.jpg`.
8. **Le mani, che ti toccheranno più di ogni altra cosa, sono le più vuote.** (M) 24.000 triangoli, nessuna UV, un colore per vertice. A 40 cm è gomma (`prove/11`).
9. **Ti guarda come una telecamera di sorveglianza.** (M) `medusa_affacciata.gd:99`: inseguimento liscio in 0,35 s. Nessuno scatto, nessun tremito, mai un battito di ciglia, e le dieci forme della palpebra sono già nel modello.
10. **Sei umori, un vestito.** (M) Calma, affamata e furiosa hanno gli stessi identici materiali, ricopiati a mano in sei posti (`lei_oblo.gd:54`, `lei_tunnel.gd`, `sala_inseguimento.gd`, sala, menu, spot).

**Quello che è già di alto livello e non si tocca:** la sagoma, i tentacoli a nastro, `MorbidezzaLei` (inerzia, urti, lunghezze giuste). **La bussola esiste già:** `docs/concept/medusa_sbircia.jpg`, il concept preferito dell'autore. Pelle scura e bagnata, luce da sotto, pupilla nera, capillari che salgono sulle tempie. Non l'abbiamo ancora mai fatto.

## 2. La visione

> Da lontano è una lanterna. Rosa, bella, lenta: si accende e si spegne come se respirasse.
>
> Più vicino è una bambola, come quella che avevi tu. Ha la riga dello stampo lungo il fianco e le ditate di chi l'ha tenuta in braccio.
>
> Più vicino ancora, la luce non le sta intorno: le sta dentro. Batte. Parte dalla campana e all'occhio ci arriva mezzo secondo dopo. E quelle nel vinile non sono crepe. Sono finestre.
>
> Non ha la bocca: te lo ripeti da un'ora. A un metro vedi che sotto l'occhio la plastica è tesa, e bianca, su una fila di punte. Spingono da dentro.

**Sei leggi del corpo**, per chiunque la metta in scena:
1. La luce viene solo da dentro: campana, crepe, gola. Mai una lampada davanti a lei.
2. La pupilla è il punto più nero dell'immagine, la cornea il più chiaro. A ogni distanza.
3. Il battito viaggia: niente di lei si accende tutto insieme.
4. Quando è ferma è **morta**: due scatti a mezzo secondo, zero punti cambiati. È quello che rende insopportabile l'altra.
5. Il petto è liscio, senza dettagli e senza luce, dietro i nastri o gli avambracci in ogni posa.
6. Dentro di lei c'è luce, non macelleria. Niente sangue, niente carne a pezzi.

**A tre distanze**

| | Oltre 12 m: la lanterna | 4-12 m: la bambola | Sotto i 3 m: la cosa dentro |
|---|---|---|---|
| Si legge | campana che pulsa, anello rosa dove sta l'occhio, capelli neri; acqua accesa dietro | battito che sale, venti canali, riga dello stampo, capelli bagnati | tu riflesso nella cornea, crepe profonde tre dita, gocce, denti che premono |
| Chi lavora | `faro` 0,7, `luce_canali` 1,1, acqua accesa | `battito()`, sottopelle, clearcoat | parallasse, riflesso, caustica, palpebra |
| Si spegne | crepe, gocce, riflesso, dispersione | riflesso oltre 6 m | niente |

**Sei stati, un corpo** (P; battiti nella scala 55-140 di `luce`; fra uno e l'altro 0,6-2 s, la pupilla in 0,3)

| Stato · umore di `jilly_mente` | Battiti | Luce | Crepe | Bagnato | Capillari | Pupilla | Vene | Il segno che la tradisce |
|---|---|---|---|---|---|---|---|---|
| **Statua** · una bambola vera | 0 | 0 | 0,45 | 0 | 0 | 0,9 | 0 | polvere 0,95; occhio opaco (`asciutto` 1) |
| **Finta statua** · Bambola | 0 | 0,06 | 0,45 | 0,18 | 0 | 0,9 | 0 | polvere 0,7; **occhio bagnato** |
| **Curiosa** · Curiosa | 70 | 0,55 | 0,35 | 0,85 | 0,35 | 1,15 | 0 | testa a sinistra |
| **Tenera** · Compagna, Sola | 55 | 0,85 | 0,25 | 0,9 | 0,2 | **1,95** | 0 | la più bella: è quella che fa più paura dopo |
| **Affamata** · Delusa | 100 | 0,9 | 0,65 | 0,95 | 0,85 | 0,72 | 0,5 | `denti_sotto` 0,9; puntini urticanti sui nastri |
| **Furiosa** · Cacciatrice | 140 | 1,3 | 1 | 1 | 1 | **0,5** | 1 | rosa di caccia, `forza` 1,2, bocca |

**Sui pilastri.** Al 5 aggiungo: il nero più nero del gioco è la sua pupilla, e si tiene libero per lei. All'8: prima dello strappo il viso **minaccia** di strapparsi. Per un'ora.

## 3. Interventi, in ordine di importanza

### 1. L'occhio vivo · M · prima build
- **Cosa vivi.** Primo oblò. Si ferma a un metro. L'occhio è bagnato, e dentro c'è il corridoio: la lampada rossa, la porta, e in mezzo una cosa arancione, piccola. Sei tu. Fai un passo a sinistra e la cosa arancione si sposta. L'occhio no. Poi, di scatto, ti guarda le mani. Torna su. Per mezzo secondo guarda qualcosa sopra la tua spalla. Non sbatte mai la palpebra. Quando ti volti per andartene, dietro di te c'è un rumore bagnato. L'ha sbattuta.
- **Come, il bulbo (P, `jilly_occhio.gdshader`).** Il raggio si piega nella cornea (`refract`, indice 1,376) e scende sull'iride, 55 mm più in fondo: `fondo = 0,055·√(1−(r/0,36)²)`. La pupilla sta altri 18 mm sotto, colore (0,0012; 0,0002; 0,0008): un pozzo, non un disegno. Fibre `c^1,7·1,25`, anello scuro al limbo ×0,30, ombra della palpebra. Le vene non sfumano: **crescono** dal bordo (`arrivo = mix(0,75; 0,30; vene)`). In `light()` la caustica raccoglie la luce dal lato opposto (`pow(clamp(−lato·dir·1,6), 2,5)·1,6`), e il fondo dell'occhio ti rimanda la tua (`pow(L·V, 48)·2,2`). Oltre i 5 m l'anello dell'iride si accende da solo. I nomi di oggi restano: `pupilla`, `vene`, `sorriso`, `scurisci`, `venatura`.
- **Come, la cornea (P, `jilly_cornea.gdshader`).** `blend_add`, solo riflessi. `riflesso_lei.gd`: un `SubViewport` 256², campo 100°, sull'osso `occhio`, 10 cm fuori, che guarda te; si legge col raggio riflesso vero, forza `mix(0,30; 1; (1−n·v)³)·0,9`. Dodici volte al secondo sotto i 3 m, mai oltre 6. La tua figura (di `mani`) sta sullo strato 5, che vede solo il suo occhio. In sala lo sfondo è cotto, e di vivo ci sei solo tu.
- **Come, lo sguardo (S, `sguardo_lei.gd`).** Fissa 0,4-1,6 s con tremiti di 0,15-0,4° ogni 0,25-0,6 s; scatta di 2-12° in `(21 ms + 2,2 per grado)·1,6`; la testa parte 120 ms dopo. Guarda i tuoi occhi il 60%, le tue mani il 25, **qualcosa dietro di te il 15**. Palpebra giù 90 ms, chiusa 40, su 180 con `palpebre_1..10`, e solo quando `Vista.vede()` dice che non la guardi. I bersagli li sceglie `jilly_mente`, i muscoli sono miei.
- **Risultato (M).** Pupilla da 0,033 a 0,0013; contrasto da 4,4 a **137 a 1**; dettaglio dell'iride triplicato (0,031 → 0,096). A 40 cm regge (`prove/11`).
- **Costo** 0,1 ms, più 0,3 nel fotogramma in cui il riflesso si aggiorna (S). **Rischio 1.** **Prova** `prove/02`, `03`, `11`; `test_sguardo.gd`: 60 s, mai due scatti sotto 0,2 s, mai palpebra mentre guardi. **Tocca** la pupilla viola dell'occhio di vetro. **Indietro** `pupilla_nera = 0`.

### 2. La luce di dentro, e il battito che viaggia · M · prima build
- **Cosa vivi.** Buio, e in fondo all'acqua una lanterna rosa. Si avvicina. A dieci metri ti accorgi che non si accende tutta insieme: la luce parte in basso e sale, come un sorso al contrario. Campana, vita, collo. L'ultima cosa che si accende, mezzo secondo dopo, è l'occhio. Poi buio. Poi da capo, un po' più in fretta. Sui muri girano le ombre dei nastri. Di lei, nessuna ombra.
- **Come (P).** Una funzione sola nell'include, `battito(metri)`: `p = fract(fase − metri·bpm/180)`, cioè un'onda a 3 m/s; due colpi, `exp(−((p−0,10)/0,05)²) + 0,55·exp(−((p−0,33)/0,07)²)`. Metri dal cuore: campana 0-0,85, bocca 1,55, occhio 1,75, nastri 0,9 + lunghezza. Orologio unico: `lei_battito` di `LuceDiLei`, che chiedo come `vec4` (fase, battiti, forza, tempo): avanzando la **fase**, il ritmo cambia senza salti.
- **La lampada.** Una `OmniLight3D` sull'osso `campana`, 35 cm sotto, energia 3 (fossa 2-2,6) × `(0,35 + 0,65·battito)`, portata 9, `light_size` 0,25. `shadow_caster_mask` senza corpo (strato 3) e bocca (strato 4): le ombre le fanno solo i nastri. Il rosa è quello di `ColoriLuce`.
- **La sagoma.** Dietro di lei l'acqua è accesa: i veli di `ObloLei`, il volume d'acqua, o la nebbia. È metà della paura (`prove/08`): senza, è una bambola scura al buio.
- **Sottopelle.** `exp(−(y−2,66)/0,22)·0,85` che sale dalla vita, `CUSTOM1.x` (sottile = `exp(−spessore/0,06)`, cotto in 10 s da `cuoci.py`), SSS 0,30-0,65, trasmittanza rosa a 9 cm: dita e orlo dell'occhio si accendono in controluce.
- **Costo** pari: in ogni scena una lampada al posto di quella di oggi. **Rischio 2:** sopra 1,2 di emissione AgX la fa bianca. **Prova** `prove/06`, `08`; test: l'occhio segue la campana di 0,5 s, ±1 fotogramma. **Tocca** posto e tinta della sua luce. **Indietro** `luce_dentro = false`.

### 3. Il vinile che cede · M · prima build
- **Cosa vivi.** A tre metri è una bambola vecchia, ingiallita a chiazze, con una manina stampata nello sporco: qualcuno le voleva bene. A un metro le crepe attorno all'occhio sono fessure. Sposti la testa, e dentro vanno **giù**: tre dita di luce rosa, e qualcosa che si muove piano. Al battito si accendono una dopo l'altra, allontanandosi dal cuore.
- **Come (P, `jilly_pelle.gdshader`).** Una sola trama 3D, 64³, **1 MB** (R crepe, G vene, B macchie, A gocce), letta nella posa di riposo che sta in `CUSTOM0`: non scivola quando si muove e non vuole UV. Così anche le mani hanno pelle, per la prima volta.
  - *Dove cede:* orlo dell'occhio, da 0,17 a `0,20 + 0,26·crepe`, e collo a 3,42. `st = crepe·(1,7·sforzo + 0,9·(macchia−0,45))`, larghezza `0,030 + 0,13·st²`.
  - *Dentro:* tre strati a 9, 18 e 27 mm, spostati col raggio vero ricavato dalle derivate. Parallasse, non pittura.
  - *Il bordo* si alza di 1,3 mm e **sbianca**: il vinile teso diventa bianco, non rosso. È quello che lo fa sembrare vinile.
  - *Superficie:* ruvidità 0,34 asciutta e 0,26 bagnata, macchie +0,12, graffi +0,22, ditate +0,20; vernice 0,55 a 0,12 (oggi 1 a 0,03). Gocce da celle 3D alte 1,1 mm, rivoli che scendono a 10 cm al secondo, riga dello stampo sul fianco.
- **Costo** 0,3-0,5 ms a un metro (S; in llvmpipe tutto il corpo costa il 25% in più, con un disegno in meno, M), un decimo a 12 m. Preset basso: uno strato, niente gocce. **Rischio 2.** **Prova** `prove/13`, `11`. **Tocca** niente: il «plasticoso» voluto resta. **Indietro** `corpo_vivo = false`.

### 4. La bocca che si strappa · L · i materiali nella prima build, la sequenza col tunnel
- **Cosa vivi** (la presa di `jilly_mente`, 2,6 s). **0,0** un nastro ti si chiude sul polso e ti gira. **0,5** silenzio: il cuore salta un colpo, lei si spegne tutta, resta il cerchio dell'iride. **0,80** sotto l'occhio la plastica si tende e sbianca in una fila di punti. **0,92** un buco solo, all'angolo dell'occhio: esce un filo di luce. **0,92-1,15** corre lungo la faccia. Non si apre: si **scuce**. Sedici fili di vinile tengono insieme i due bordi, si allungano, si assottigliano. **1,15-1,40** cedono, uno per uno. *Tic. Tic. Tic-tic-tic.* **1,20** l'urlo, e la gola si accende: è lei la lampada. I denti sono neri contro il rosa, fila dietro fila, e vanno giù. Le tue mani diventano rosa. **2,3** il glitch, solo adesso. Buio.
- **Come, i materiali (P, `jilly_bocca.gdshader`).** *Gola:* `fondo = smoothstep(0,15; 0,95; 1−V)`, emissione `rosa·1,1·fondo^1,5·(0,7 + 0,3·sin(V·34 + tempo·5))·(0,35 + 1,1·battito)`: inghiotte. *Denti:* avorio scuro con la gengiva alla radice, mai illuminati da davanti, strato 4 escluso dalla sua lampada: **sagome**. *Dalla gola* una luce 1,2 a portata 1,7 le accende da sotto il suo stesso occhio. `prove/14` è lo scatto più forte del reparto.
- **Come, i denti che premono (P).** Una riga sotto l'occhio, `y = 3,700 + 1,05·x²`, spessa 2 cm, con un dente ogni 26 mm: rilievo 10 mm, bianco sulle punte, luce fra una e l'altra. È il mio attrezzo per tutte le ore in cui la bocca **non** si apre.
- **Come, lo strappo (S, non ancora provato).** Due numeri su `CorpoLei`: `strappo` 0-1 e `origine`. In `CUSTOM1.w`, libero, si cuoce il posto lungo il labbro, 0 all'angolo dell'occhio e 1 dall'altra parte; dove `strappo` non è arrivato il vertex shader richiude il labbro, ruotandolo all'indietro attorno al perno della mascella. I fili riusano `scripts/interni/bava_squalo.gd`: raggio `r₀·√(L₀/L)`, si rompono fra 6 e 22 cm, tornano indietro in 80 ms. La stessa macchina al rovescio la **ricuce** quando si calma: resta una riga.
- **Costo** 0,2 ms. **Rischio 3**, tutto nel labbro; ripiego: bocca aperta dall'osso in 0,35 s, coi fili a nascondere il resto. **Prova** `prove/01`, `07`, `14`; `test_strappo.gd`: 14 scatti ogni 40 ms, ognuno diverso dal prima di almeno il 2%, nessun glitch prima di 2,3. **Tocca** «glitch forte» (17 ottobre): resta, dopo. «Bocca spalancata nel tunnel» (24 ottobre): resta, ma respira. **Indietro** `strappo_lento = false`.

### 5. Capelli fradici, capelli sommersi · S · prima build
- **Cosa vivi.** Esce dalla fossa, e i capelli pesano: neri, incollati al viso. Nella pozza, a testa in giù, si aprono piano come un fiore, un secondo in ritardo su di lei. La testa si ferma. I capelli no.
- **Come (P, `jilly_capelli.gdshader`).** L'osso resta uno, li muove il vertex shader: `(trascina + onda·mix(0,003; 0,050; galleggia) + (fuori·0,13 + su·0,24)·galleggia)·lungo²`; bagnati si stringono di 3 cm. `trascina` è la velocità della testa con una molla (rigidità 30, smorzamento 6, al massimo 12 cm). Colore ×0,42 da bagnati, mazzi incollati, `ANISOTROPY` 0,75 lungo la fibra, punte che prendono il rosa.
- **Costo** zero. **Rischio 2:** punte nelle spalle, da qui il tetto. **Prova** `prove/10`. **Tocca** l'argento-rosa: da asciutti è identico. **Indietro** `galleggia = 0`, `bagnato = 0`.

### 6. La campana che è una campana · M · prima build
- **Cosa vivi.** Di fronte è limpida: attraverso ci vedi la porta da cui sei entrato, piegata, coi bordi che si separano in rosso e azzurro. Di taglio è rosa scuro. Venti fili di luce scendono dalla vita, in fondo si dividono, e si dividono ancora. Al battito si accendono dall'alto in basso.
- **Come (P, `jilly_campana.gdshader`).** Il modello è una medusa vera, *Halitrephes maasi*. Canali in polare, `u = atan(z, x)/TAU·20`; `s` da 0 in vita a 1 all'orlo; bivio `0,23·smoothstep(0,50; 0,95; s)` e un secondo da 0,78; larghezza da 7,5 a 3,2 mm; anello all'orlo; venuzze fra i canali. Assorbimento `exp(−(0,10; 0,95; 0,55)·0,55/n·v)`, rifrazione 0,022, dispersione 0,12. **Giunta:** la vita prende la stessa luce della pelle, e il bordo seghettato del modello sparisce.
- **Costo** come oggi: legge già lo schermo. **Rischio 2.** **Prova** `prove/04`, `09`. **Tocca** i canali gialli: restano in alto, al 35%. **Indietro** `giallo_in_alto = 1`, o il materiale di oggi.

### 7. Un guardaroba solo: `CorpoLei` · M · il primo giorno
- **Cosa vivi.** Non si è ancora mossa, e hai già capito che ha cambiato idea. Il battito è passato da 55 a 100. La pupilla era larga come una moneta, ora è uno spillo. Sulle tempie stanno salendo le vene.
- **Come (S; i valori P, in `vivo.gd`).** `scripts/creature/corpo_lei.gd`, un nodo sotto ogni modello: `stato(nome, secondi)`, `strappo`, `colpita(punto, forza)`, `palpebra(t)`, `bagna(quanto)`. Al posto delle sei liste di materiali. Si vestono da qui anche menu, spot, pupazzi dello show e bambole.
- **Il modello si alleggerisce (P).** `snellisci.py` toglie dal GLB le immagini che stanno già come file: da 34,4 a **15,1 MB**, con i due attributi dentro. Stesso scatto, viso e presa: **zero punti diversi**.
- **Costo** 45 MB video in meno. **Rischio 2:** chi usa `medusa.glb` senza vestirlo la vede senza texture: un test lo vieta. **Prova** `test_corpo_lei.gd`: ogni scena con lei ha il suo nodo, sei stati, nessun errore; due file in `riscaldamento/jilly_corpo/`. **Tocca** niente. **Indietro** un interruttore per tutto, `corpo_vivo`.

### 8. La statua, e poi non più · S · prima build
- **Cosa vivi.** In sala le giri intorno. Ha il sale nelle pieghe, la polvere sulle spalle, l'occhio opaco come un bottone. Ti avvicini a un palmo: è una bambola. Vai alla leva, torni. Stessa posa, stessa polvere. Ma nell'occhio, adesso, c'è il neon.
- **Come (P).** Cambiano quattro numeri: `asciutto` 1 → 0, `bagnato` 0 → 0,18, `luce` 0 → 0,06, `polvere` 0,95 → 0,7, mentre sei di spalle. Un indizio a chi guarda bene, niente a chi corre. **(M) Punti della figura che cambiano in mezzo secondo: statua 0,0%, finta 0,2%, viva 6,4%.** La finta si tradisce di un millimetro, nei capelli.
- **Costo** zero. **Rischio 1.** **Prova** `prove/05`, `12`; `test_bambola_ferma.gd`: la statua sopra lo 0,0% fa rossa la CI. **Tocca** la statua di oggi, stessa posa. **Indietro** `asciutto = 0`.

### 9. Si ammacca, gocciola, lascia la scia · M · dopo la prima build
- **Cosa vivi.** Le spari in faccia. La plastica rientra, come una bottiglia premuta, e resta così. Lei ti guarda, con la fronte ammaccata. Mezzo secondo. *Toc.* Torna in fuori da sola. Dove è passata, nove righe bagnate sul pavimento, e l'acqua che cade dai capelli sempre più piano.
- **Come (S).** `colpi[4]`, punto in posa di riposo e profondità fino a 2,5 cm: `VERTEX −= NORMAL·w·smoothstep(0,12; 0; distanza)`, orlo sbiancato, 0,5 s, ritorno in 40 ms. Gocce da 12 punti (ciocche, dita, gomiti): da 8 a 1 al secondo in 40 s. Scia nel bagnato di `materiali`. La bava rosa di oggi, un nastro piatto (`scatti/occhi_inseguimento.jpg`), diventa fili che si tendono e si spezzano, come quelli della bocca.
- **Costo** 0,2 ms. **Rischio 3.** **Prova** sei scatti; `test_ammaccatura.gd`: dopo 1 s la forma torna identica. **Tocca** la bava. **Indietro** `colpi = 0`.

### 10. Il corpo a strati · L · le prime dieci nella prima build
- **Cosa vivi.** Si volta a guardarti. Prima l'occhio. Poi la testa. Poi, mezzo secondo dopo, tutto il resto, come se il corpo fosse di qualcun altro.
- **Come (S).** Una quindicina di reparti mi chiede **circa 64 clip**. Fatte una per una non finiscono mai, e si vedrebbe. Quindi ventisei **pezzi** (busto, braccio destro, sinistro, mani, nastri) e un `AnimationTree` che li compone, coi filtri per gruppo d'ossa; sguardo e palpebra sempre sopra, dal vivo. Si parte da `tools/blender/medusa_inseguimento.py`, sullo scheletro che c'è.
- **Le prime dieci:** `oblo_fermo`, `oblo_schiacciata` rifatta, `palmo_vetro`, `affiora`, `si_copre`, `cerca`, `due_dita` (0,8 s sotto il mento), `mani_viso`, `rimbocca`, `strappo`. Il resto quando arriva la zona che lo chiede.
- **Con la nave:** nastri, ciocche e gocce seguono `Nave.giu`, la testa mai. Quando tutto pende, lei è dritta.
- **Affacciata alla fossa** ha il busto scoperto, plastica liscia: i nastri salgono a incrociarsi sul petto, come nelle clip di `inseguimento/`. È un vincolo, non un gusto.
- **Costo** zero. **Rischio 3:** mani compenetrate; ogni clip esce col foglio a otto fotogrammi e i raggi di `MorbidezzaLei`. **Tocca** le pose approvate, che restano come basi. **Indietro** la clip vecchia, stesso nome.

### 11. Il banco della faccia · S · il primo giorno
- **Cosa vivi.** Niente. Ma da domani «mi sembra finta» è un numero, e nessuno tocca più Jilly alla cieca.
- **Come (P, `scatta.gd`).** Una lista di righe, un foglio di scatti in due minuti: sei stati × tre distanze (14 · 5 · 1 m) × due luci (rosa da dentro, rossa di lato), più occhio a 40 cm, mano, bocca. Si accorda con `scatti_faccia.gd` di `ricerca`.
- **Si boccia se,** negli stati vivi: pupilla sopra 0,005 di luminanza; contrasto con l'iride sotto 40 a 1; nessun riflesso sopra 90 su 100 nell'iride; meno del 3% dei punti che cambia in mezzo secondo; e sempre: statua sopra lo zero; emissione bianca oltre lo 0,5% della figura; a 14 m, in miniatura, non si dice «è lei».
- **Una correzione al criterio di `ricerca`:** il dettaglio della pelle a tre scale, preso su tutto il viso, misura le ombre e non la pelle (M: oggi 44 · 73 · 60, nuova 36 · 77 · 64). Va misurato sulla fronte, in luce piatta.
- **Costo** zero nel gioco. **Rischio 1.** **Indietro** niente da togliere.

## 4. L'idea che nessuno si aspetta: i pesci rossi

Primo oblò. Sale, si ferma, ti guarda. Dentro la campana accesa nuota una cosa arancione. Un pesce rosso, pensi. È un acquario, certo.

Un'ora dopo sono quattro.

Nella fossa ce l'hai a un metro e mezzo, e uno passa davanti alla luce. Non ha gli occhi. Ha una cucitura. Ha mezzo bottone a pressione. Guardi la tua manica: ne manca un pezzo.

**Ogni volta che ti ha rimesso a posto, un pezzetto se l'è tenuto.** Non è un trofeo: è una scatola dei ricordi. Li fa girare piano, nella luce, come noi guardiamo le foto.

Poi arrivi in fondo, e il riepilogo conta: «Ti ha rimesso a posto», e dodici cerotti in fila (`interfaccia`). Qualcuno farà il conto. Nella campana erano tredici. **Uno c'era già la prima volta, quando non ti aveva mai toccato.**

- **Perché funziona.** Dà un senso alla morte, che oggi è solo un «ricarica». È tenero, ed è orribile. È tuo: due giocatori non hanno mai la stessa Jilly. Chi non muore mai ne vede uno solo, e quello è il peggiore. Non serve una parola, e in un filmato si capisce in tre secondi.
- **Come (P per l'immagine, `prove/09`; S per il resto).** `scripts/creature/pesci_rossi.gd`: una `MultiMesh` sull'osso `campana`, fino a 60 pezzi da 140 triangoli, lunghi 14-24 cm, otto sagome strappate, cucitura e bottone. Quanti: `GameState.morti_totali + 1`, già salvato (`game_state.gd:58`). Girano in tre anelli, raggio 28-46 cm, 15 cm al secondo; li muove il vertex shader, coda compresa. Sono opachi, quindi la campana li piega e ne separa i colori da sola. `BACKLIGHT` arancione (1; 0,35; 0,08): passando davanti al battito si accendono. Nella prova `Medusa_Interno`, la fodera della campana, è nascosta: li velerebbe.
- **La regola del pesce nuovo.** Non compare mai mentre la guardi: c'è già, la prima volta che la rivedi dopo la presa. Nessun suono, nessun avviso, nessun obiettivo che lo dica.
- **Con gli altri.** `mani`: a ogni morte la manica perde un lembo, fino a sei, e sotto c'è un cerotto. `racconto`: i braccioli spariscono dallo stanzino e uno finisce all'agnellino; l'altro può averlo lei, qui dentro, intero, annodato con cura. `tunnel_finale`: al commiato, a un metro e mezzo dal vetro, si contano. `interfaccia`: i cerotti del riepilogo, senza commenti.
- **Costo** un disegno, 0,02 ms. **Taglia S.** **Rischio 2:** che si leggano come pesci veri fino alla fine: per questo cucitura e bottone, e un primo piano obbligato nella fossa. **Prova** due scatti, a 5 e a 1,2 m; `test_pesci.gd`: dopo tre morti sono quattro, dopo «Continua» anche. **Tocca** l'arancione, colore del giocatore: è proprio lui. **Indietro** `pesci = false`.

## 5. Asset nuovi e da dove vengono

| Asset | Da dove | Peso |
|---|---|---|
| Sette shader e un include, 491 righe | fatti, compilano in 4.7.2 | 25 KB |
| `medusa.glb` con posa di riposo e dati cotti | fatto: `cuoci.py`, `attributi.py`, `snellisci.py` | 15,1 MB, oggi 34,4 |
| `jilly_trama_3d.png` (64³, importata come `caustics_3d.png`), `ditate.png` | fatte: `trama3d.py`, `ditate.py`, tutto matematica | 0,8 MB |
| Lembo di giacca in otto sagome, bracciolo sgonfio | Blender, per via procedurale, dalla giacca di `mani` | 0,2 MB |
| Ventisei pezzi di animazione | `medusa_inseguimento.py`, scheletro di oggi | 3 MB |
| Copia di lei da 20.000 triangoli, stesse ossa e clip (la chiede `acqua`; serve anche oltre i 20 m) | Blender, `decimate` per parti | 2 MB |
| Quattordici fogli prima/dopo | fatti, in `prove/` | 1,8 MB |

Niente Meshy: la sua forma è approvata e non la rifà nessuno. Il GLB approvato resta in `assets_src/medusa/`, i materiali di oggi in `scartati/`. **Ordine:** 1° giorno interventi 7 e 11; poi 1, 2, 3 insieme, che si vedono solo insieme; poi 8, 5, 6, i pesci, i materiali della bocca. Gli shader cercano l'include in `res://shaders/`: va corretto col posto nuovo.

## 6. Cosa mi serve dagli altri

- **luce:** `lei_battito` come `vec4` (fase, battiti, forza, tempo); i tre rosa di `ColoriLuce`; mai una lampada davanti a lei. **atmosfera, acqua:** acqua o nebbia accesa **dietro** di lei ovunque emerga; `Nave.giu`.
- **jilly_mente:** quale stato, quale bersaglio per l'occhio, quando chiude la palpebra; la bocca chiusa fino al tunnel, senza eccezioni nuove. **regista:** `Vista.vede()` affidabile: palpebra, statua e pesci cambiano solo di spalle.
- **mani:** la tua figura arancione sullo strato 5, con la lanterna accesa; la manica che perde i lembi. **racconto:** il sì ai pesci, al tredicesimo e al secondo bracciolo.
- **post_camera:** glitch solo da 2,3 s; fuoco sull'iride sotto 1,5 m. **audio:** palpebra bagnata, vinile teso, sedici fili che si spezzano, *toc* dell'ammaccatura, battito in ritardo sulla luce quando è lontana.
- **tecnica:** strati 3, 4 e 5; il passaggio di riscaldamento per SSS e riflesso; un `SubViewport` 256² da 12 Hz nel conto. **ricerca:** un banco solo in due.
- **tunnel_finale, sala:** l'iride gigante usa il mio include. **show_quinte, menu, apertura:** i pupazzi e la mano al vetro si vestono con `CorpoLei`.

## 7. Trappole: cosa NON fare

1. **Più denti, più sangue, più occhi.** Una bambola che si crepa fa paura; un mostro è un mostro. Se un'aggiunta la fa sembrare «cattiva», si toglie.
2. **Alzare la luce perché «non si vede».** Si alza dietro, mai davanti. Da davanti torna un pupazzo in mezzo secondo (`prove/14`, a sinistra).
3. **Emissione oltre 1,2.** AgX la sbianca e il rosa muore. Il bagliore è spento di fabbrica: niente deve averne bisogno.
4. **La bocca a ogni morte.** Quando serve, è già vecchia. Per tutte le altre ci sono i denti che premono.
5. **Muovere la statua «appena un po'».** Zero vuol dire zero. L'ho sbagliato anch'io: nella prima prova i capelli della bambola ondeggiavano di tre millimetri, l'ha trovato il banco.
6. **Dettagli o luce sul petto.** `CUSTOM1.z` li spegne già: non aggirarlo.
7. **Toccare modello, colori 4K, tentacoli.** Si aggiunge sopra; con `bagnato`, `fame` e `forza` a zero i nastri sono quelli di oggi.
8. **Il primo SSS senza riscaldamento.** In 4.7.2 il gioco può bloccarsi (a me 590 secondi): serve il giro di `_attiva_shader_avanzati()`, già nel banco.
9. **Le tre figure riflesse di `menu`.** Restano sue, una volta sola. Nel mio riflesso ci sei tu e basta.
10. **Spiegare i pesci.** Nessuna scritta, nessun trofeo, nessun disegno che li conti.
