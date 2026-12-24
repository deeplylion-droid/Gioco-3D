# Le mani: il corpo del giocatore

Reparto `mani`, 24 dicembre, sulla 0.6.1. (M) = misurato oggi sul codice, sugli scatti o con una prova vera in Godot 4.7.2 e Blender. (S) = stima. «Nuovo» = file da creare. Ho letto le bozze degli altri reparti pronte stasera (regista, meccaniche, interni, luce, risalita_fiume, infermeria_pozze, bambini_squalo, show_vasca, tecnici_tessera, torre_inseguimento): dove ci incastriamo è scritto.

## 1. Diagnosi

1. **Non c'è nessuno, lì dentro.** L'unica mano del gioco è un guanto fermo, fuso sull'impugnatura, e per scelta del 7 novembre «il guanto non si vede»: sta sotto il bordo dello schermo (`lancia_c1.tscn:9`). Da vicino finisce in un polsino mozzo, senza braccio (`docs/proposte/guanto/dopo/guanto_da_vicino_in_tutte_le_pose.jpg`). Nei riquadri neri di `interni_02`, `tecnici_02` e `risalita_01` non resta niente da guardare, nemmeno te stesso.
2. **Prendi le cose col pensiero.** Da 2,3 m (`interactor.gd:7`), e spariscono nello stesso fotogramma (`pickup.gd:41`, `collectible.gd:38`). Il cassetto esce di 40 cm in un fotogramma (`cassetto_schedario.gd:114`), la rotella salta di 36° (`cassaforte_rotelle.gd:272`), la lastra si teletrasporta sul negatoscopio.
3. **Il gesto più drammatico del capitolo non lo fa nessuno.** Il volantino del portello, con lei che arriva, gira da solo per 1,3 s (`sala_sottomarino.gd:1583`).
4. **Le Polaroid escono dal mondo.** Immagine piatta su un nero al 78%, gioco in pausa (`photo_viewer.gd:21` e `:42`). Per 16 volte la storia si ferma e diventa un menu.
5. **Sali le scale a pioli con la lancia puntata** e nessuna mano: `water_pack.gd:354` spegne solo il getto. I passi suonano ogni 45 cm su pioli messi ogni 30 (`player.gd:144`, `ladder.gd:17`).
6. **Sono due fucili diversi.** Sulla rastrelliera c'è una pistola giocattolo turchese e viola (`interni.tscn:17`, `docs/proposte/finiture_schermo/finali/zaino_tastiera_1080.jpg`), in mano ti compare una lancia da pompiere rossa. E lo zaino, una volta preso, non si vede più.
7. **Venti litri non pesano.** `WaterPack._process` non legge mai `tank_amount`: piena o vuota la lancia oscilla uguale, nello stesso punto dello schermo, per 45 minuti.
8. **La paura non ha un posto dove stare.** Il tremolio della camera nella scena dello squalo l'autore l'ha fatto togliere perché «non fa nessun effetto» (7 novembre), e aveva ragione. Il giocatore non respira: nel catalogo dei suoni c'è il suo cuore, nessun suo fiato.
9. **Nessuno si aggrappa mai a niente.** Lei ti prende e la camera va via da sola; le altre morti sono la camera che si rovescia, con la scritta «[scena di morte provvisoria]» (`death_sequence.gd:48`).
10. **L'acqua non ti resta addosso.** Esci da una vasca, le gocce sull'obiettivo si asciugano da sole in 2,2 s (`underwater_effect.gd:15`), e sei asciutto.

## 2. La visione

> **Una mano di cartone, una mano vera.** La destra ha il guanto bianco degli animatori del parco e tiene la lancia. La sinistra è nuda, livida, coi polpastrelli grinzosi di chi è rimasto in acqua troppo a lungo. Intorno al polso gira tre volte una frustata di puntini rosa, e al buio fa luce. Manca un guanto. La prima cosa che vedi nel gioco è quella luce che ti lascia le dita e scivola via nel buio: **mentre dormivi, qualcuno ti teneva per mano.**

- **La destra racconta la festa, la sinistra racconta lei.** Sulla destra il regista mette i cerotti (come ti curano), sulla sinistra c'è il segno (chi ti tiene). Quando lei arriva, la tua mano lo sa prima di te.
- **La risposta è già nel gioco.** Nel disegno finale approvato (`docs/proposte/finale_bambini/v7_guarda_con_te/05_prima_del_nero.jpg`) l'omino arancione ha **la mano sinistra alzata, stretta in un nastro rosa**, come tutti i bambini intorno. Per due ore hai avuto la spiegazione al polso.
- **Chi sei.** Non parla mai: respira. Giacca cerata di bordo arancione (è l'omino arancione dei disegni) e guanti da animatore. Mai detto. Alla lingua dei colori si aggiunge: **arancione = tu e le scialuppe**.
- **La paura sta nelle mani, l'orizzonte sta fermo.** Le mani tremano, si bagnano, si aggrappano, sbagliano la presa. La camera no: è più spaventoso, e non dà la nausea.
- **Contesto il pilastro 6.** «Si tocca tutto» promette cento interazioni mediocri. Propongo **ventidue gesti perfetti**, con un peso e un tempo, che fanno da vocabolario: le quattordici cose da toccare di interni si dicono con questi, senza un'animazione in più. Il resto risponde all'acqua.

Prove di oggi, in Blender (servono a noi, all'autore solo scatti del motore): `/tmp/claude-0/s/039842774802/scratchpad/mani_render_due.jpg` (le due mani, con la lancia vera) e `/tmp/claude-0/s/039842774802/scratchpad/mani_render_vetro.jpg` (la sezione 4).

## 3. Interventi, in ordine di importanza

### 1. Le due mani e il loro motore (L, prima build)
- **Cosa vivi.** Cammini: in basso a destra una manica arancione, il guanto sull'impugnatura, la tanica che dondola. Ti fermi. Dopo dodici secondi la sinistra sale da sola, si gira, il pollice sfrega il polso dove c'è il segno. Non è un'arma che galleggia: è qualcuno.
- **I modelli, senza inventare un dito.** Dal pacchetto libero «Human Base Meshes» di Blender Studio, che dal sandbox si scarica (M): `https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip`, 50 MB, licenza CC0 scritta nel file. `Hand  - Realistic` è una mano scansionata (820 facce) con mezzo avambraccio; `Hand - Stylized ` ha dita grosse e polsino: è il guanto da cartone che l'autore ha chiesto, ma di stoffa.
- **Lo scheletro si legge dal modello.** Gli insiemi di facce segnano già le falangi (scansione: pollice 23-22-21, indice 19-16-3, medio 18-15-4, anulare 17-14-5, mignolo 13-12-11, palmo 24, unghie 10): le articolazioni sono i bordi fra un insieme e l'altro. Provato (M): pesi automatici, nessun vertice scoperto, al più 4 influenze, 17 ossa, 6.596 e 6.996 triangoli, GLB da 231 e 254 KB che entrano in Godot. Gli script stanno nello scratchpad (`mani_rig.py`, `mani_scena.py`, `mani_esporta.py`): copiarli in `assets_src/corpo/` prima che la macchina si spenga.
- **Il braccio.** `TwoBoneIK3D`, che la 4.7.2 ha: creato da codice arriva sul bersaglio con errore 0,0 mm e gira senza schermo (M), quindi si prova in CI. Braccio 28 cm e avambraccio 25,5: arriva a **53,5 cm**, non a 2,3 m. Perciò ogni gesto comincia con mezzo passo verso l'oggetto (al più 90 cm in 0,25 s, con `test_move`).
- **Le dita.** Niente clip: una posa sono 21 numeri (`PosaMano`, Resource). `chiudi_dita.py` in Blender piega ogni falange finché tocca l'oggetto vero e salva la posa: niente dita dentro le cose. In gioco le pose si fondono, con ritardi diversi di 20-40 ms da dito a dito: è quello che le fa sembrare vive.
- **Come.** `scenes/player/corpo/braccia.tscn`, figlia di `Head/Camera3D`; `scripts/player/corpo/`: `corpo.gd` (stati e pose), `gesto.gd`, `presa_mano.gd` (Marker3D da mettere sugli oggetti), `molla.gd`. Comanda la lancia, il polso destro la segue. Materiali con `z_clip_scale` 0,35 (non bucano più i muri, la ritirata di 1,05 m si riduce) e `fov_override` 62: le braccia non si deformano né a 90 né coi 76 gradi chiesti da torre_inseguimento. Per far partire l'acqua dal punto giusto, x e y della punta si moltiplicano per tan(fov/2)/tan(31°).
- **Costo** (S) GPU 0,25 ms, CPU sotto 0,15 ms (posare le 17 ossa di una mano: da 4 a 16 µs, M), 30 MB; al preset basso texture da 1024, niente luce del segno, carne non trasparente, 4 impronte. **Rischio 3:** la mano vicina non perdona. **Prova.** `test_mani_ik.gd` senza schermo: ogni presa del capitolo entro 3 mm e mai oltre 50 cm dalla spalla; `scatti_mani.gd`, da `scatti_guanto.gd` che c'è già: ogni posa dagli occhi e con la camera a 25 cm, a campo 50, 62 e 90; caso 7 di `test_riscaldamento_pipeline`. **Tocca** «il guanto non si vede», «via il braccio sinistro», «bianco pulito» (7 novembre). **Indietro:** `Corpo.attivo = false` rimette la lancia di oggi.

### 2. Il segno (M, prima build)
- **Cosa vivi.** Al buio pesto c'è una cosa sola: il tuo polso. Tre giri di puntini in fila, come le frustate a scaletta che una medusa lascia davvero sulla pelle. Di solito dormono. Quando lei è vicina battono, piano, insieme alla tanica. Nel secondo e mezzo in cui la tanica si spegne perché lei sta per uscire (regola di meccaniche), il segno resta: vedi la tua mano, e nient'altro.
- **Sette momenti scritti, e basta.** (1) Il risveglio. (2) Il richiamo che manda via lo squalo: lampeggia con la voce di lei. (3) Il blackout: si riaccende 0,8 s **prima** della vasca. (4) L'oblò, sezione 4. (5) L'infermeria: la lastra dell'agnello si accende, e i puntini sono i tuoi. Se appoggi la sinistra al negatoscopio la carne diventa rossa, e dentro le ossa ce ne sono altri. (6) Il tunnel: lei è dietro, la tua mano illumina il muro davanti a ogni bracciata. (7) Il finale.
- **Come.** `pelle_viva.gdshader` con una texture a quattro canali cotta in Blender: puntini, posizione lungo il nastro, spessore della carne, ossa. Misure provate nel render: passo dei giri 4,4 cm, nastro largo 2,4, puntini ogni 12,5 mm su due file. `segno_forza` 0,04 a riposo, al più 1,2; il battito corre dal polso alle dita in 0,5 s, letto da `AcquaDiLei.distanza_lei`, che c'è già. Una `OmniLight3D` da 1,1 m, energia al più 0,6, senza ombra, spenta sotto 0,1. Luce `LeiTunnel.ROSA`, ma emissione più satura (1,0 0,10 0,34) e mai oltre 1,2-1,4: a 4, nella prima prova, il rosa usciva bianco.
- **Non è un indicatore.** Al massimo un quarto della lanterna di meccaniche, stessa fase. Quando copri la tanica la manica scivola giù e copre anche lui: sei spento.
- **Costo** GPU 0,1 ms. **Rischio 2:** abituarsi; per questo dorme. **Prova.** Scatti a forza 0,04, 0,3 e 1,2 nel buio di `interni_02`, col glow spento (è così di serie). **Tocca** «luce rosa solo dentro l'acqua» (15 novembre). **Indietro:** `segno = false`.

### 3. La lancia pesa, ed è una sola (M, prima build)
- **Cosa vivi.** Dopo 1,2 s senza sparare la lancia scende e si gira: vedi il guanto, la manica, l'ago. Corri e te la stringi in diagonale sul petto. Con venti litri ogni cambio di direzione arriva in ritardo, e quando ti fermi l'acqua ti dà una spinta sulla schiena un terzo di secondo dopo.
- **Cinque posizioni.** *Mira*: quella di oggi, identica. *Riposo*: impugnatura a (0,205, −0,175, −0,45) dalla camera, girata di 24° a sinistra, 26° in giù, 20° sul fianco. *Corsa*. *Una mano*: bassa a destra mentre agisce la sinistra. *Appesa*: al gancio dello zaino, mani libere, per scale, ciambella, portello, finale. Da riposo a mira 0,08 s, nascosti nel rinculo; se nell'acqua vicina c'è lei si resta in mira, così il colpo a ritardo zero di meccaniche non perde niente.
- **Le molle.** Vuota: 3,2 Hz, smorzamento 0,62. Piena: 1,9 Hz, 0,50, e 1,8 cm più bassa. Sciabordio: pendolo a 1,25 Hz che inclina il pelo nel tubicino fino a 22° (in `liquid_fill.gdshader` oggi c'è solo la quota `level_y`: si aggiunge la normale del piano) e torce la lancia di 1,5°. Con lo stesso piano **il rollio della nave si legge nella tua tanica**, non nella camera.
- **Il tubo** diventa morbido: quattro punti di controllo in un vertex shader (`tubo_lancia.gdshader`). Quello di oggi è rigido, e nella posa di riposo attraversa lo schermo: l'ho visto nella prova.
- **Un solo oggetto.** Sulla rastrelliera va la C1 col suo tubo, al posto della pistola giocattolo: si tolgono quelle facce da `zaino_opzione2` in Blender.
- **Costo** nullo. **Rischio 2.** **Prova.** `test_lancia_pose.gd`: da ogni posizione la punta torna in mira entro 5 tick; copertura dello schermo sotto il 22% a riposo; scatto rastrelliera e mano affiancate. **Tocca** «il fucile resta dov'è» (7 novembre): in mira sì. **Indietro:** `lancia_a_riposo = false`.

### 4. Prendere: ventidue gesti (L; i primi quattordici nella prima build)
- **Cosa vivi.** Il cassetto. Metti due dita nella maniglia, tiri, si ferma a metà. Guardi la porta. Secondo strappo: esce tutto insieme, e fa rumore.

| | Gesto | Come diventa | Secondi (contatto) |
|---|---|---|---|
| 1 | Raccogliere da terra | un ginocchio, vista giù di 45 cm, due dita sotto il bordo | 0,9 (0,35) |
| 2 | Guardare la Polaroid | a 18 cm dagli occhi col campo a 50°, due terzi dello schermo; la inclini, la giri; luce vera, mondo vivo | quanto vuoi |
| 3 | Staccarne una dal muro | lo scotch tira, resta l'alone | 0,7 (0,25) |
| 4 | Lo zaino | vedi 5 | 6 |
| 5 | Cassetto | due strappi | 1,1 (0,25) |
| 6 | Rotelle | pollice e indice, il dente si sente | 0,14 a cifra |
| 7 | Lastra sul negatoscopio | due mani, la molla in alto, un colpetto col dito | 1,4 (0,8) |
| 8 | La mano sul negatoscopio | facoltativo: vedi 2 | 4 |
| 9 | Tessera | una strisciata; se è rosso la ripassi più piano | 1,1 (0,55) |
| 10 | Maniglione | due mani e la spalla, 0,3 s di resistenza; se è bloccato il colpo torna nei polsi | 1,4 (0,35) |
| 11 | Scala a pioli | lancia appesa, mani alternate sui pioli veri; nel pozzo un piolo solo è viscido: 12 cm nel vuoto, e la presa | continuo |
| 12 | Scavalcare la cima | palmo, gomito, ginocchio | 0,8 |
| 13 | **Volantino finale** | tieni E: tre tirate a mani incrociate, e lei è a 8 m, a 4, sul vetro; se molli torna indietro di un quarto; a 6 s si chiude comunque | 3 × 0,6 |
| 14 | Coprire la tanica | la mano nuda sul vetro: il rosa passa nella carne e si vedono le ossa | 0,22 |
| 15 | Ciambella | le maniglie, con risalita_fiume | 1,8 |
| 16 | Pulire un vetro appannato (specchio degli spogliatoi, oblò) | una passata ad arco, il palmo stride | 0,8 |
| 17 | Staccare un foglio falso | l'unghia sotto il nastro | 0,8 (0,5) |
| 18 | Tirare giù una grata | due mani, tutto il peso | 0,9 (0,3) |
| 19 | Argano dello show | manovella, mani alternate | 3 |
| 20 | Ripararsi gli occhi | da sola, quando il faro ti prende | 0,25 |
| 21 | Fonendoscopio | la piastra contro il metallo freddo | 2,5 |
| 22 | Il foglio, e la mano nel buio | il finale di bambini_squalo | scena |

- **Come.** `Interactable` prende `gesto: Gesto` e i suoi `PresaMano`; `Interactor` chiama `Corpo.esegui()`, e `interact()` parte **al contatto**: la logica degli enigmi, i salvataggi e i test che chiamano `interact()` non cambiano. Durante il gesto lo sguardo resta libero di ±25° e si cammina al 40%; S o il getto interrompono fino al contatto. Con lei fuori dall'acqua tutto va 1,6 volte più svelto, ma una volta su cinque le dita mancano la presa: 0,2 s, mai sul volantino. Alla terza volta in un minuto il gesto dura la metà.
- **La mano è l'invito.** Entro 1,2 m da una cosa che si prende la sinistra sale di qualche centimetro e si apre: dopo due volte il disegnino a schermo non serve più.
- **Le Polaroid nel mondo** sono zona franca per il Regista, ma se lei sta già arrivando la foto non sale. L'album della pausa resta com'è.
- **Costo** nullo. **Rischio 3:** la lentezza; per questo i tempi sono scritti. **Prova.** `test_gesti.gd`: ogni `Interactable` del capitolo ha un gesto, `interact()` parte una volta sola al tick previsto, un gesto interrotto non lascia tracce; fogli di 4 fotogrammi per gesto. **Tocca** il visore delle Polaroid (8 novembre) e «mentre il portello si chiude lei non può prendere» (resta vero). **Indietro:** `gesti = false`.

### 5. I primi novanta secondi, visti dalle mani (M, prima build, con apertura e bambini_squalo)
I tempi sono quelli veri di `mostro_squalo_A_rig.json`: la scena approvata non si allunga.

| Secondi | Le mani |
|---|---|
| 0-1,6 | Buio, la guancia a terra. Davanti agli occhi una mano aperta, la tua, illuminata di rosa da un nastro d'acqua stretto al polso. Il nastro si allenta, lascia un dito alla volta, scivola via sulle piastrelle. Il segno resta |
| 0,55 · 1,3 · 2,0 | I tre lampi. Lui è più vicino; la mano, piano, si chiude |
| 2,4-5,0 | La luce resta. Ti tiri su sulle mani; la sinistra è alzata, una difesa da niente. Lui annusa da sinistra a destra e a 3,55 **si ferma sul segno**. Un fiuto lungo. Sa di lei. Per questo non ti mangia |
| 5,85 · 6,25 · 7,6 | I morsi. Le mani si ritirano di 10 cm, il polsino bianco gli resta a due dita dai denti. Se passa la rianimazione di bambini_squalo, a ogni spinta gli stringi il polso |
| 8,4 | Jilly chiama. Il segno risponde, un lampo solo. Lui lo guarda, e obbedisce |
| 15,8-17,2 | Ti alzi: la sinistra sul muro, che lascia l'impronta. Ti asciughi la bava dalla faccia, e la goccia sullo schermo va via **con la mano** |

- **Lo zaino, 6 s** (comandi già a 3,5; con interni, che lo fa trovare incartato). La sinistra tira il fiocco, 1,2 s, il telo scivola giù. La destra prende la lancia dal gancio, la sinistra infila la spallina; il peso arriva: la vista scende di 5 cm e torna. Clac della fibbia. Due strette a vuoto al grilletto, *tk tk*: è l'unico momento di gioia dei primi dieci minuti.
- **Costo** nullo. **Rischio 3:** mani e squalo a 24 cm dalla camera, da provare fotogramma per fotogramma con `_pelle_vicina()`, che c'è già. **Prova.** Foglio di 12 scatti ai tempi della tabella; nessuna punta di dito dentro la pelle di lui. **Tocca** la scena dello squalo: tempi, camera e animazione restano. **Indietro:** `mani_nel_risveglio = false`.

### 6. Quando ti prende (L; le prime tre righe nella prima build, con regista e infermeria_pozze)

| Dove | Cosa fanno le mani |
|---|---|
| Fossa, sala al buio | La sinistra le si apre contro il petto e affonda di due dita nel vinile. La destra molla la lancia, che cade e spruzza da sola per mezzo secondo. Le sue mani arrivano ai lati del tuo viso, piano, come si tiene un bambino. Poi il viso si strappa: il morso resta a 1 s |
| Torre, caduta | Via la scritta. Le mani cercano il bordo, lo sfiorano, 1,1 s di vuoto, acqua |
| **Ti riporta** (l'idea del regista) | La prima cosa che vedi riaprendo gli occhi: un nastro ti sta lasciando la sinistra, piano. Il segno è fresco, e ha **un giro in più** verso il gomito (al massimo tre) |
| Pozze | Sei steso, le dita infilate nel grigliato. Lei tira. Si aprono una alla volta, il mignolo per primo, una ogni 0,12 s. Il guanto gratta il metallo |
| Tunnel | Da dietro un nastro ti si chiude tre volte sul polso, **sopra il segno, preciso: ci sta**. Poi ti gira, senza fretta |
| Squalo nel fiume | Le due mani sulle maniglie, la gomma che stride, la ciambella strappata da sotto |

- **Come.** Un solo aggancio in `death_sequence.gd`, `Corpo.presa(tipo, lei)`; le prese sono `Gesto` coi bersagli sulle ossa di lei. Le camere restano quelle di oggi (`camera_morte`). Dalla seconda morte allo stesso punto vale la durata breve, 1,1 s.
- **Niente gore:** né sangue né unghie, solo dita che non ce la fanno. **Costo** nullo. **Rischio 3:** compenetrazioni a 60 cm da lei. **Prova.** Cinque scatti per presa, `test_morte_breve.gd` verde, distanza dita-pelle fra 0 e 8 mm. **Tocca** il jumpscare del 17 ottobre: volto, urlo e tempi restano. **Indietro:** `mani_nella_presa = false`.

### 7. La strada resta addosso (M, prima build)
- **Cosa vivi.** Il corridoio è nero. Cammini piano, e la sinistra va da sola sul muro: palmo, mezzo metro di strisciata, si stacca, si riposa più avanti. Negli interni striscia appena sopra la riga scura che ci hanno lasciato in anni le mani dei bambini. Dietro restano le impronte, e quando il segno è sveglio per sei secondi sono rosa. Una volta sola in tutto il capitolo, accanto a una vasca, ti giri e fra le tue ce n'è una più grande (un evento del regista).
- **Il muro.** Sotto 1,8 m/s, parete entro 62 cm a sinistra, niente getto: un raggio per fotogramma e cinque (uno per dito) quando il palmo si posa. La mano resta piantata nel mondo per 45 cm di cammino, poi fa il suo «passo». Accovacciato a uno spigolo, le dita girano intorno al bordo. Mai sopra metà schermo.
- **Bagnato.** Un valore solo, `bagnato` 0-1: le mani immerse lo portano a 1, il getto e l'aspirazione lo alzano, si asciuga in 45 s, più in fretta vicino a una lampada calda. La stoffa scurisce e si incolla, dai polpastrelli cadono gocce (`gocce.gd`), sull'acciaio il palmo suona bagnato.
- **La faccia.** Niente visiera: gli occhi sono i tuoi. Riemergi, e la sinistra passa sulla faccia in 0,7 s e **porta via lei le gocce**: in `underwater_post.gdshader`, `lens_wet` si azzera dietro la mano invece che col tempo. Vale anche per la bava dello squalo e per gli schizzi da vicino.
- **Otto tracce.** Grinze del cloro (piscina), grasso (sala pompe), alghe (fiume), pastello (disegni), tintura (pozze e acquari, del colore che hai aspirato), brillantini (camerini), graffi (grigliato), sale (tunnel). Due texture 1024 a quattro canali, otto numeri che `GameState` salva. **Quando alla fine tieni il foglio, il capitolo è scritto sulle tue mani**, e non sono le mani di nessun altro.
- **Costo** GPU 0,1 ms, 12 decal a rotazione. **Rischio 2:** la mano che va sul muro quando non serve; ferma se c'è un oggetto da usare a meno di un metro. **Prova.** `test_mano_al_muro.gd` sulla strada di `strada_tempi.gd`: mai dentro un muro, mai più di un appoggio al secondo; foglio delle mani a cinque punti del capitolo. **Tocca** niente. **Indietro:** `appoggio`, `tracce`.

### 8. Passi e fiato (M, prima build, con audio e meccaniche)
- **Cosa vivi.** Esci dalla vasca lava-piedi e per quattordici passi le suole fanno *sciac*, ognuno un po' meno. Ti fermi: mezzo passo in più, quello che dà il peso. E nel silenzio del Regista senti l'unica cosa che ti sei portato da casa: il tuo respiro.
- **I passi.** Il materiale sotto i piedi lo mette meccaniche (`superficie` dal nome del materiale): oggi nessun pavimento è metallo e quei suoni non partono mai. Io aggiungo scarpe bagnate che si asciugano, serbatoio pieno (un tono più basso, la fibbia che batte), il mezzo passo d'arresto, i piedi che girano sul posto, l'eco che segue la stanza.
- **Il fiato.** Cinque stati: calmo (0,25 Hz, si sente solo quando tutto tace), corsa (dopo 4 s, si riprende in 6), paura (corto, dal naso, sul valore P del Regista), trattenuto (lo decide `respiro.gd` di meccaniche), rilascio. A ogni fiato le braccia salgono di 6 mm e la camera di 2,5. Al freddo si vede; sul vetro lascia l'alone. Una voce sola, senza parole, né uomo né donna.
- **Costo** 28 file, 3 MB. **Rischio 2:** un respiro che gira in loop stanca; mai due uguali di fila, muto quando la tensione è bassa. **Prova.** `test_fiato_stati.gd` e un ascolto di 60 s per stato. **Tocca** i passi del 31 ottobre (restano, si aggiungono). **Indietro:** `fiato = false`.

### 9. La camera: l'orizzonte sta fermo (S, prima build, con post_camera)

| Momento | Oggi | Proposta |
|---|---|---|
| Passo | 3,5 × 2,2 cm | uguale, è approvato; braccia e lancia 2,5 volte tanto |
| Partenza, arresto | niente | beccheggio 0,8° in 0,25 s |
| Passo di lato | niente | rollio 0,7° |
| Atterraggio | molla, 8 cm | uguale; sopra 4 m/s la sinistra tocca terra e lascia l'impronta |
| Spavento | niente | **zero camera**: le mani scattano al petto in 0,18 s, il fiato si spezza, poi tremano 4 mm a 9 Hz per 6-20 s |
| Rollio della nave | niente | 0°, lo dicono tanica, tubo, manica e lampade; 0,8° solo nelle due onde grandi |

- **Opzioni.** «Movimento della testa» 0-100% (oggi è un sì o no, `oscillazione_camera`), «Movimento delle mani» 0-100%, «Movimento ridotto»: i gesti non spostano la vista, le prese diventano una dissolvenza con le sole mani. Mai rollio e beccheggio insieme, mai il campo visivo che pulsa di più di 4°, il puntino sempre al centro.
- **Rischio 1.** **Prova.** `test_camera_ferma.gd`: velocità angolare non chiesta dal giocatore sotto 12°/s fuori dalle scene. **Tocca** niente. **Indietro:** i cursori.

### 10. L'ombra e le gambe (M; l'ombra nella prima build)
- **Cosa vivi.** Una lampada rossa alle spalle, e il corridoio davanti lo occupi tu: giacca, zaino, la lancia. Alzi la mano, la alza. Da lì in poi conti le ombre. Negli scivoli vedi i tuoi stivali davanti, che aprono l'acqua.
- **Come.** Un corpo solo per tutti: serve a CAM 3 e al teatro (regista), a tecnici_tessera, alla foto e all'ombra nei tubi (torre_inseguimento), alle gambe del fiume (risalita_fiume). `corpo.tscn` da `realistic_body_male` dello stesso pacchetto CC0, giacca arancione e zaino, 4-6 mila triangoli, `SHADOWS_ONLY` come già fa `oblo_lei.gd:491`; passo, corsa, accovacciato e mira calcolati da `_step_phase`. Le gambe si **vedono** solo da seduto o sdraiato: scivoli, ciambella, risveglio. In piedi no: piedi che pattinano sono peggio di nessun piede.
- **Costo** 0,05 ms per lampada con ombra, al massimo due. **Rischio 2.** **Prova.** Scatto con la lampada dietro in ogni zona; nessuna ombra tua quando la lampada è davanti. **Tocca** niente. **Indietro:** `ombra_corpo = false`.

### 11. Bordi, acqua alta, risalite (L, con le zone nuove)
- **Cosa vivi.** Salti sullo scoglio e lo manchi di venti centimetri. Le mani no: prendono il bordo. Sei appeso, le gambe nell'acqua fino al ginocchio, e il rosa sta girando verso di te. Mezzo secondo per salire. Non è lungo. Lo sembra.
- **Come.** Stato `appiglio` accanto a `ladder` in `player.gd`: in caduta, bordo fra 0,5 e 1,9 m sopra i piedi, piano di almeno 35 cm e posto per stare in piedi (`test_move`); 0,30 s appeso, 0,55 di salita. Dall'acqua a un canotto o a una scaletta 0,8 s, il numero chiesto da show_vasca. A galla le due mani davanti, una bracciata ogni 0,9 s che muove l'acqua con `add_impulse`; la spinta e il galleggiare sono di meccaniche.
- **Costo** nullo. **Rischio 3:** aggrapparsi dove non si deve; i bordi buoni si segnano (gruppo `appiglio`), non si indovinano. **Prova.** `test_appiglio.gd`: 200 salti attorno a ogni scoglio, nessuno resta incastrato. **Tocca** niente. **Indietro:** si toglie il gruppo.

**Ordine di lavoro.** Due squadre. *Corpo*: 1, 3, 2, 9, 4, 8. *Scene*, appena la 1 sta in piedi: 5, il palmo (sezione 4), 6, 7, 10. La 11 con le rapide e lo show. Se il tempo stringe: 1, 2, 3, 5 e il palmo. Con questi cinque il gioco è già un altro.

**File nostri.** `scripts/player/corpo/`, `scenes/player/corpo/`, `shaders/corpo/`, `assets/models/corpo/`, `assets_src/corpo/`, `lance_rig.gd`, `lancia_c1.tscn`, `scripts/interaction/`; `interactor.gd` a metà con meccaniche. Negli altri (`player.tscn`, `death_sequence.gd`, `risveglio_squalo.gd`, `oblo_lei.gd`, `underwater_post.gdshader`) un aggancio di poche righe, concordato col padrone del file.

## 4. L'idea che nessuno si aspetta: palmo contro palmo

Minuto 30, il primo oblò, nel corridoio del fiume. È la coda della scena di meccaniche: hai lavato le alghe col getto, e dall'altra parte un palmo ti ha seguito. Adesso il vetro è pulito e quel palmo è rimasto lì, una sagoma nera contro l'acqua nera. Aspetta. Sul vetro il mirino diventa un anello. **Lo decidi tu.**

| Secondi | |
|---|---|
| 0-0,4 | La sinistra sale e si posa sul vetro freddo, un dito dopo l'altro. Intorno si appanna |
| 1,2 | Niente. Poi il segno si accende, dal polso alle dita, e la sua luce passa il vetro |
| 1,9 | Adesso la vedi. È lunga mezzo metro: la tua, davanti, sembra quella di un bambino. **Ha addosso il tuo guanto.** Scoppiato nelle cuciture, le dita viola che escono dalle punte. Le tre cuciture nere, che stanno sul dorso, le ha sul palmo: se l'è infilato alla rovescia |
| 2,8 | *Toc.* Dalla sua parte del vetro mette ogni dito sul tuo, uno per volta: indice, medio, anulare. Come si insegna a contare |
| 4,2 | Dietro la mano si apre l'occhio. Non guarda te: guarda le mani |
| poi | Vai via quando vuoi. Lei la tiene lì. Se ti sposti, il palmo segue. Se ti volti, due colpetti |

Sul vetro restano due impronte, una dentro l'altra. Nessuno spiega niente: chi si ricorda del guanto che manca capisce da solo **chi c'era, mentre dormivi**. Se non premi E lei se ne va come oggi, e il guanto te lo ritrovi alle pozze, stretto alla caviglia.

- **E da lì in poi il guanto è suo.** La mano che esce dalle pozze è già la destra (`acqua_di_lei.gd:1094`): bianca, al buio si legge al primo sguardo, che è quello che infermeria_pozze chiede. In SB1, nel tunnel, contro il portello: sempre lei, col tuo guanto. Prima no: in vasca fa la statua, e sa che la tradirebbe; nelle rapide la mano è nuda.
- **Costa poco.** La posa c'è: `sbircia`, mezzo viso e un palmo solo a 13 cm dal centro del vetro (`medusa_inseguimento.py:1604`), dal lato in cui il palmo è `mano.R`. Servono il guanto strappato (la mano stilizzata allargata, pesata su `mano.R` e sulle prime falangi), un'eccezione alla riga che la fa staccare quando ti avvicini (`ObloLei`, `d < vicino`), le dita che si allineano, il vetro che si appanna. Taglia M, rischio 2, GPU nulla.
- **Prova.** Foglio di sei scatti ai tempi della tabella; il palmo di lei entro 1 cm dal vetro e mai oltre; senza E, `test_oblo_lei.gd` di oggi resta verde. **Tocca** «quando ti avvicini si stacca» (24 ottobre), solo a questo oblò. **Indietro:** `palmo = false`.
- **L'ultimo fotogramma del capitolo.** Nel finale di bambini_squalo la lanterna si spegne e una manina di lana prende la tua: sia la **sinistra**. Un secondo di nero. Il canto è spento, lei se n'è andata. Poi il segno si riaccende, da solo, e nella sua luce vedi che le mani che ti tengono sono due. Nero. È l'unica volta che il rosa entra nel finale, e la regola lo rende terribile: rosa vuol dire che lei è qui.

## 5. Asset nuovi

- **Modelli.** Mano scansionata, mano stilizzata e corpo maschile: Blender Studio, CC0, un solo file da 50 MB che resta fuori dal repository (dentro vanno i pezzi usati, sotto 1 MB). Maniche cerate, giacca, guanto strappato di lei, tubo: Blender, per via procedurale.
- **Texture.** Pelle 2048 (colore, normali, ORM, canali del segno): tinta a mano su base procedurale, grinze e pori cotti in Blender, perché la scansione della mano ha un livello solo di dettaglio. Cotone e cerata 1024 da ambientCG. Due maschere delle tracce 1024. Atlante dei cerotti: del regista.
- **Suoni** (sintesi del progetto più Kenney CC0): palmo su metallo, vetro e piastrella; stoffa asciutta e bagnata; cerata; fibbia; grilletto a vuoto; scotch, carta, plastica della foto; pioli, volantino a tre tirate, dita che scivolano sul grigliato; 28 fiati; il nastro d'acqua che lascia la pelle; il *toc* sul vetro.
- **Scarti che restano:** `guanto_destro.glb`, `mano_impugnatura`, `mano_tubo` in `scartati/`.

## 6. Cosa mi serve dagli altri reparti

- **apertura:** i secondi 0-1,6 a filo di pavimento, con la mano al centro. E un seme nello spot: per dodici fotogrammi due guanti bianchi tengono per mano due bambini. **menu:** sull'oblò del titolo, un'impronta che ieri non c'era.
- **bambini_squalo:** lo squalo che si ferma sul segno a 3,55 s; nel finale lo zoccolo nella sinistra. **jilly_corpo:** guanto su `mano.R`, dita che si allineano, le due mani ai lati del viso, il nastro che gira tre volte sul polso. **jilly_mente:** l'eccezione all'oblò.
- **meccaniche:** la mano sulla tanica **nuda**, non un guanto sinistro: solo la carne lascia passare il rosa. Gli stati mira e riposo esposti da `WaterPack`. **regista:** il valore P, la zona franca delle Polaroid, i cerotti (otto posti sul dorso del guanto, visibili a riposo), «ti riporta» insieme.
- **infermeria_pozze:** l'ultima lastra, dopo la keycard: meglio la **sinistra** nuda coi puntini, come quelli dell'agnello. **interni:** le vostre cose da toccare coi miei gesti, e la quota della riga dei bambini (85 cm). **risalita_fiume, show_vasca, tecnici_tessera, torre_inseguimento:** ciambella, argano, tessera, piedi nei tubi, guanto alzato per la foto: datemi quote e tempi.
- **acqua:** la passata che pulisce `lens_wet`, le onde delle mani. **materiali:** vetro che si appanna e tiene l'impronta (maschera 256²), 12 decal di palmi. **luce:** il guanto chiaro dice quanta luce c'è, come chiedete; in cambio un filo di controluce che stacchi la manica dal fondo: fra 25 e 60 su 255.
- **post_camera:** un padrone solo per la camera, con la tabella del 9; la profondità di campo non tocca le mani. **atmosfera:** il vettore del rollio per la tanica. **audio:** palmi, stoffa, fiato.
- **interfaccia:** il disegnino del gesto sparisce dopo due usi. **racconto:** il guanto da animatore e la giacca restano indizi, mai spiegati. **zone:** ogni cosa da prendere fra 0,7 e 1,5 m, o a terra con 40 cm liberi davanti, col suo `PresaMano`. **tecnica:** braccia e guanto nel riscaldamento, tre test senza schermo in CI.

## 7. Trappole

- **Leggere la posa nel momento sbagliato.** Fuori dal segnale `modification_processed`, `get_bone_global_pose` dà il braccio **senza** IK: nella prova sbagliava di 23 cm (M). Le cose in mano si attaccano con `BoneAttachment3D`.
- **Bersagli lontani.** Oltre 53,5 cm il braccio si stende e la mano resta corta: a 76 ne mancano 22 (M). Prima il passo, poi la mano.
- **Specchiare con scala negativa** (`right_hand_mirror` di `LanceRig`): con ossa e IK nessuno l'ha provato. Le due mani si cuociono in Blender, ognuna col suo scheletro.
- **La pipeline a gioco avviato.** Il primo guanto saltò la 0.3.22 per questo. Quattro materiali nuovi, tutti in `RiscaldamentoShader`, in ogni posa e sotto la luce di lei.
- **Il segno come lampada, o come barra.** Dorme quasi sempre. E deve sembrare luce senza glow, che di serie è spento.
- **Ventose da polpo.** Lei è una medusa: puntini a scaletta.
- **Il guanto bianco che brucia.** Albedo al massimo 0,72, se no al neon è l'unica cosa che si vede.
- **Mani dappertutto.** Ventidue gesti. Il ventitreesimo entra solo se ne esce un altro.
- **Coprire lo schermo.** Mai nel cerchio centrale (12% dello schermo) se non per ciò che stai guardando; mai oltre il 35% in un gesto; mai sopra metà altezza camminando.
- **Far tremare la camera.** È già stato provato e bocciato. Tremano le mani.
- **Togliere i comandi.** Fuori dalle scene mai più di mezzo secondo: chi ha paura deve poter mollare tutto e scappare.
