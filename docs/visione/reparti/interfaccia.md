# Interfaccia: i momenti in cui il gioco si ferma
Reparto `interfaccia`, 24 dicembre, sulla 0.6.1. (M) = misurato oggi su codice o scatti. (P) = provato oggi: progetto Godot 4.7.2 in `/tmp/claude-0/s/039842774802/scratchpad/interfaccia_prova/` (`shaders/`, scatti in `out/`), da copiare in `labs/interfaccia/` prima che la macchina si spenga. (S) = stima. «Nuovo» = file da creare. Misure in pixel a 1280×720; a 1080p ×1,5; su Steam Deck (1280×800) valgono così. Delle diciannove proposte arrivate stasera ne ho lette otto per intero e delle altre i punti che ci toccano: gli incastri sono scritti dove servono.

## 1. Diagnosi
1. **La paura finisce tra parentesi quadre.** Ogni morte che non sia quella di Jilly mostra «[scena di morte provvisoria]» (`death_sequence.gd:48`). Poi tre secondi di nero prima di **cominciare** a ricaricare (`duration` 5,0, nero da 2,0), poi una lucina rossa con «Caricamento…» (`game.gd:251`). È il momento in cui il giocatore ha più paura, e gli facciamo vedere il cantiere.
2. **Quattro vernici diverse.** Il titolo è curato (`stile_menu.gd`, Oswald e Barlow). Le opzioni hanno un tema «volutamente neutro» (`menu_opzioni.gd:7`). La pausa ha i bottoni di serie di Godot (`game.gd:466-502`). HUD, visore, riepilogo, calibrazione e F9 usano il font del motore, perché `project.godot` non ha la sezione `[gui]` (M).
3. **Il puntino è la cosa più luminosa della nave.** Su 249 riquadri delle fasce è il punto più chiaro di tutto lo schermo in 89 (36%); nei tecnici in 28 su 40 (M). Al buio non guardi la stanza, guardi lui. Nel finale sta appoggiato sull'omino arancione (`docs/proposte/finale_bambini/v3/03_sul_foglio.jpg`).
4. **Il primo minuto libero è un foglio di istruzioni.** Il cartello dei comandi copre il 12% dello schermo, 3,4 volte più chiaro di tutto il resto, per 12 secondi (M: `cartello_comandi_tastiera_1080.jpg`, `sala_principale.gd:373`).
5. **Il tubicino è una barra di plastica.** Tinta piatta (1,4% di variazione), 26 volte più luminosa della scena (M, `docs/proposte/lancia_serbatoio_livelli.jpg`): lo shader taglia a una quota e basta (`liquid_fill.gdshader:22`). Un'acqua che non si muove mai, su una nave in tempesta.
6. **La pausa è l'uscita di sicurezza.** Esc, un velo grigio, sei bottoni, silenzio. Chi ha paura lo sa, e ci si rifugia.
7. **Il caricamento è un manuale.** Nove righe di tasti, consigli come «ricalibra la luminosità dalle opzioni» (`caricamento.gd:25-35`), una percentuale, e Jilly in un angolo nello stesso video di 8 secondi.
8. **Le Polaroid sono allegati.** Immagine piatta su nero al 78%, gioco fermo, «E · Spazio · clic · A · B per continuare» (`photo_viewer.gd:21`, `:35`). Il retro non si vede mai, anche se la texture c'è (1024×1245, M). L'album è una griglia di miniature da 118×143.
9. **Mancano le basi di un gioco in vendita.** Tasti non rimappabili, niente didascalie, nessun traguardo, prima partenza in una finestra 1280×720 (`impostazioni_grafiche.gd:35`), menu muti col joypad (`audio.gd:1095` collega clic e cursori, mai il fuoco), e una Polaroid saltata è persa per sempre, perché non si torna indietro.

**Funziona e non si tocca:** i tasti che seguono il dispositivo (`tasti.gd`), la lingua che cambia al volo, la mano dei pastelli, «Forme sui colori», il salvataggio scritto a parte e poi rinominato, la qualità automatica, la X della finestra che passa da `Game.esci()`.

## 2. La visione
> Un gioco si ferma in quattro momenti: quando metti in pausa, quando muori, quando carica, quando lo chiudi. Sono gli unici in cui abbassi la guardia. Oggi lì trovi un menu. **Domani, qualcuno.**

- **Sullo schermo scrivono in tre.** *La nave* fa le parole, con l'educazione di chi non sa di essere affondato. *I bambini* fanno i disegni: ogni aiuto è un pastello che si traccia da solo davanti a te, come se uno di loro fosse lì. *Lei* non scrive mai: è luce, acqua, un occhio. Quando una mano entra nel foglio di un'altra hai paura senza sapere perché. Succede tre volte in tutto: «RIMANI» (2), la luna rosa (sezione 4), l'ultima pagina dell'album (8).
- **A riposo lo schermo è vuoto.** Né punto, né barre, né parole. Quello che serve sta nel mondo: l'acqua nella tanica, la mano che si apre, un disegno sull'oggetto.
- **L'interfaccia guarda, non colpisce.** In pausa, mentre leggi o scegli un'opzione non si muore e non salta fuori niente. Lei può guardarti. Basta quello.
- **Si rovina insieme alla nave.** Prima del blackout le voci sono oro e crema e l'acqua della pausa è quella chiara di una vasca. Dopo, rosso d'emergenza e acqua nera.

## 3. Interventi, in ordine di importanza
### 1. A occhi chiusi: morte e ripartenza · M · prima build
- **Cosa vivi.** Le sue mani, il morso, l'acqua che si chiude. Nero. Però non è un nero: è caldo, rossastro, ci vedi le vene. **Hai gli occhi chiusi**, e qualcosa ti sta spostando. Una luce rosa ti passa davanti piano, da sinistra a destra. Qualcuno canticchia a bocca chiusa, vicinissimo. Si ferma. *Tic*: un cerotto. Quando apri gli occhi non c'è nessuno, solo una scia bagnata che va via. (La scena è del `regista`, «Ti rimette a posto»: noi facciamo ciò che si vede da dentro.)

| Secondi | La prima volta in quel punto | Dalla seconda |
|---|---|---|
| 0-1,6 | la presa di `post_camera` (3.10), fino all'acqua sulla lente; a 1,1 parte l'attesa dei caricamenti | 0-1,1 |
| poi, almeno | palpebre chiuse 2,2 s; la scena si cambia adesso. Luce **rosa** se ti porta lei, **turchese** se ti riportano i bambini (caduta, squalo) | 0,4 s |
| mondo pronto | la luce si ferma su di te, cerotto; gli occhi si aprono due volte, la prima a metà, 0,9 s; da terra in piedi in 1,2 s | 0,35 s |
| comandi | lo sguardo 0,35 s dopo la prima fessura, i passi appena sei in piedi | tutti dopo 0,35 s |

- **Come.** `dissolvenza.gd` (livello 120) prende un `modo`: NERO, PALPEBRE, ACQUA, con le funzioni di oggi (`scurisci`, `schiarisci`, `schermo_libero`), quindi chi la chiama non cambia. `palpebre.gdshader` è già scritto (P: `out/b_palpebre_1_lei.jpg`, `b_palpebre_2_bambini.jpg`, `b_palpebre_3_apre.jpg`); l'orlo sta in un file comune con la `Lente` di `post_camera`. `GameState.respawn()` si divide in due: l'attesa dei caricamenti sotto la presa, il cambio di scena a occhi chiusi. `Game._mostra_attesa` diventa le palpebre, senza lucina e senza parola.
- **Casi limite.** Durante il cambio di scena il gioco si blocca per un attimo: la luce è un parametro nostro, non `TIME`, e passa prima e dopo, mai durante. Attesa oltre 8 s: ripassa ogni 3,2 s, nessuna scritta. Salta: tasto tenuto 0,4 s, l'anello dello spot compare solo se premi (chiesto da `infermeria_pozze` e `jilly_mente`). «Meno movimento»: solo buio e canto.
- **Costo** 0,1 ms, memoria zero (S). **Rischio 3:** una ricarica lunga; la cura vera è la ripartenza sul posto di `meccaniche` e `torre_inseguimento`. **Prova** `test_morte_breve.gd` aggiornato; `test_palpebre.gd` (nessun testo a schermo in nessuna morte, in due lingue); foglio di cinque fotogrammi. **Tocca** la morte del 4 novembre, la lucina rossa. **Indietro** `palpebre = false`.
### 2. La pausa: l'acqua sale · M · prima build
- **Cosa vivi.** Esc. L'acqua ti copre gli occhi in un terzo di secondo, il mondo diventa ovattato, le voci stanno in fila a sinistra. Qui sei salvo, lo sai. Vai a prendere da bere. Dopo venticinque secondi una luce rosa passa **dietro** le parole e le accende una per una. Dopo quarantacinque c'è un occhio, grande, sfocato, a un palmo dal vetro: segue la voce che hai scelto. Tocchi un tasto e si allontana, senza fretta. Non lo tocchi, e al settantacinquesimo secondo «RIPRENDI» è diventato **«RIMANI»**.

| Fermo da | Prima del blackout | Dopo |
|---|---|---|
| 0 | acqua chiara, raggi che ballano, rollio della nave | acqua nera, stesso rollio |
| 12 s · 25 s | niente | un chiarore rosa lontano · passa dietro le voci in 4 s; canto a bocca chiusa, −30 dB, che si sposta con lei |
| 45 s | niente | l'occhio: raggio 150 px, centro (960, 330), fuori fuoco, la pupilla segue la voce scelta |
| 75 s | niente | «RIPRENDI» → «RIMANI», una lettera alla volta in 1,2 s; **una volta per partita**, e il tasto fa sempre la stessa cosa |

- **Bozzetto.** Voci in Oswald 30, x 96, dalla y 312 alla 572 ogni 52, la stessa colonna del titolo (`menu`): Riprendi, Polaroid, Opzioni, Comandi, Torna al titolo, Esci. La scelta si sposta di 10 px a destra in 110 ms e prende l'oro, dopo il blackout il rosso. Su «Esci» la domanda dice da quanto hai salvato, col fuoco su No. Riprendi: l'acqua cala in 0,28 s, restano gocce per 1,8 s, il gioco riparte solo a schermo libero.
- **Come.** `scripts/ui/menu/pausa.gd` (nuovo; resta un `CanvasLayer` di nome `PauseOverlay` a livello 100, come `Game._overlay`: i test cercano quelli). Sotto, a 99, `acqua_pausa.gdshader` (P: `out/pausa_1_sale.jpg`, `b_pausa_3_passa.jpg`, `b_pausa_5_rimani.jpg`): sfoca il fermo immagine, sale dal basso con l'angolo di `Nave.angolo`, mette lei fra il mondo e le lettere. Sottomenu sulla condensa di `menu`. In pausa al massimo 60 fotogrammi al secondo.
- **Casi limite.** Il conto corre solo con la finestra in primo piano; ogni tasto la fa arretrare di un gradino, la stessa regola del titolo. Joypad staccato: pausa. In torre e nel tunnel i tempi valgono ×0,7. Screen reader: il nome resta «Riprendi». Opzione «Pausa tranquilla»: solo acqua, per chi si ferma perché ne ha bisogno.
- **Costo** 0,5 ms (S). **Rischio 2:** se colpisce, tradisce; mai un suono improvviso, tutto dura almeno 1,5 s. **Prova** `scatti_pausa.gd` a 0 · 0,2 · 12 · 25 · 45 · 75 s; `test_pausa_vetro.gd` (danni zero, funzione della prima voce identica); `test_joypad_giro` verde. **Tocca** il menu di pausa. **Indietro** `pausa_vetro = false`.
### 3. Il pelo s'inclina verso di lei · S · prima build
- **Cosa vivi.** Buio, nella tanica un dito della sua acqua. Cammini, e l'acqua sale contro il vetro di sinistra. Il rollio, pensi. Ti volti, e sale a destra. Non è il rollio: **sta sempre dalla parte di quella porta.** Ti fermi. Poi si raddrizza, di colpo. Non perché se n'è andata: perché si è fermata anche lei.
- **La regola, che nessuno spiega:** chi porta la sua acqua sa dov'è lei, e lei sa dove sei tu. Le gocce sugli occhi di `post_camera` dicono la stessa cosa a chi è bagnato, per 22 secondi; la tanica a chi ha scelto di portarsela. Stessa fonte, e nessuna delle due mente mai.
- **Come.** Tre inclinazioni sommate nello stesso piano: la nave (`Nave.giu`), lo sciabordio (il pendolo a 1,25 Hz di `mani`), lei. Il piano passa dal centro, quindi il livello si legge come prima.

```gdscript
# reservoir_gauge.gd. _tira: 0 oltre 14 m, da 0,32 a 1 fra 14 e 4 m; giù a 0 in 0,2 s quando la lanterna si spegne
var g := Nave.giu * 9.8 - _scossa * 0.6 + _verso_lei() * 9.8 * tan(deg_to_rad(38.0)) * _tira
_su = _molla(_su, -g.normalized(), delta)              # 9 rad/s, smorzamento 0,25
_acqua.set_shader_parameter(&"normale", _su)
_acqua.set_shader_parameter(&"centro", Vector3(global_position.x, quota, global_position.z))
# liquid_fill.gdshader: if (dot(punto - centro, normale) > 0.0) discard;  più menisco chiaro, tinta scura nel folto, bolle
```
- **Provato (P)** nel posto vero della lancia, campo 62, lei in otto direzioni (`out/tubicino_otto_direzioni.jpg`): destra e sinistra al primo sguardo; se è davanti vedi dentro l'acqua, se è dietro vedi solo l'orlo. Sotto i 14° non si legge: si parte da lì. Le bolle, così fitte, sembrano cuciture: più rade.
- **Casi limite.** Dietro un vetro tira lo stesso: è vero anche lì. Con un pigmento degli enigmi nella tanica niente richiamo, solo nave e sciabordio. Nello show, dove lei si vede sempre, spento. L'emissione dell'acqua chiara scende da 0,35 a 0,12: smette di essere una lampada.
- **Costo** nullo. **Rischio 1.** **Prova** `test_tubicino.gd` (lei a destra: alta a destra, a 14 m almeno 14°; nel silenzio zero); foglio delle otto direzioni. **Tocca** il tubicino della 0.6.0: posto, tacca e colore restano. **Indietro** `tira = false`.
### 4. Lo schermo vuoto · M · prima build
- **Cosa vivi.** Ti dimentichi che c'è uno schermo. Arrivi davanti a una maniglia, e sulla maniglia, in un quinto di secondo, si traccia una mano a pastello. La seconda volta anche. La terza non c'è più: sai già.

| Cosa | Dove e quanto | Quando |
|---|---|---|
| Punto | centro, 4 px, crema al 35% di luminanza | solo mentre usi la pompa, più 0,6 s |
| Anello, goccia, corona, orecchio | centro, 40 px | i segni di `meccaniche` e l'orecchio di `infermeria_pozze`; 0,12 s |
| Invito | **sull'oggetto** (`unproject_position`, tenuto fra il 20 e l'80% dello schermo), 96 px, tasto da 50 px sotto | le prime due volte per gesto, poi basta la mano (`mani`) |
| Aiuto | centro, y 576, 120 px, **uno alla volta** | solo se non ci arrivi da solo; si traccia in 0,35 s |
| Salvataggio | in basso a destra, 44 px: la firma turchese del cubo | 1,6 s, mai in caccia |
| Parole | y 620, Barlow 24 | solo guasti veri (joypad, disco pieno) |

- **Quando arriva un aiuto:** 5 s senza guardarti intorno · 4 s senza un passo · 6 s dritto senza mai correre · 2 s davanti a una serranda bassa o a un salto · 3 s con acqua entro 3,5 m e tanica vuota · 4 s davanti a un bersaglio con la tanica piena · la mano sulla lampada · girare una foto · sdraiarsi (`risalita_fiume`) · sedersi (`show_vasca`). Il cartello di oggi resta l'ultimo gradino del `regista`, a 360 s, e nell'opzione «Aiuti: tutti».
- **Come.** `hud.gd` sale a livello 60, sopra la `Lente`. `disegna_icone.py` salva anche in che ordine sono nati i tratti e tre varianti: `pastello.gdshader` li traccia e poi li fa «bollire» a 6 al secondo (P: `out/pastello_si_traccia.jpg`; la prima variante è identica alle icone approvate). «Raccolto…» lo dice la mano, «Polaroid 9 su 16» una riga di tacche sotto la foto.
- **Costo** nullo. **Rischio 2:** chi non capisce che può interagire; in `test_schermo_vuoto.gd` c'è un giocatore finto che non fa niente, e ogni aiuto deve arrivare nei tempi scritti. **Prova** nello stesso test: zero pixel di HUD a riposo, a comandi bloccati e nel finale. **Tocca** cartelli e puntino approvati il 17 dicembre. **Indietro** «Mirino: sempre» e «Aiuti: tutti» rimettono la 0.6.1.
### 5. La foto che si sviluppa: Continua e caricamenti · M · prima build
- **Cosa vivi.** Continua. L'onda copre il vetro del titolo. Poi buio, e davanti una Polaroid tiepida, ancora bianca. Escono prima i neri delle porte, poi il rosso della lampada: è il corridoio dove hai smesso ieri sera. Quando è finita, nel punto più scuro, c'è una lucina rosa. **Quando hai smesso non c'era.** Apri gli occhi.
- **Come.** Lo sviluppo **è** la barra: `sviluppo.gdshader` (P: `out/polaroid_sviluppo.jpg`, all'8, 35, 65 e 100%) con `quanto` legato all'avanzamento vero, almeno 2,8 s, mai all'indietro. Foto da 420 px, storta di 2°, sul nero. Lo scatto si fa a ogni checkpoint: vista a 480×270 letta senza fermare la scheda (`RenderingDevice.texture_get_data_async`: la richiesta costa 0,47 ms, i dati arrivano dopo tre fotogrammi, P), `user://luogo.jpg`, 40 KB. La lucina va nel decimo più scuro dell'immagine, solo dopo il blackout.
- **Titolo e nuova partita.** Sotto «Continua» si legge dove e quando («Infermeria · 41:20», nomi in due lingue: lo chiede `menu`). La sala si carica durante lo spot; se manca qualcosa resta Jilly com'è approvata, più grande, **senza** tasti, consigli e percentuale. Oltre 20 s, in tutte e due, un filo di 2 px dice l'avanzamento vero.
- **Casi limite.** Niente foto (salvataggio vecchio, disco pieno): il retro bianco che si asciuga. Salvataggio rovinato: la copia di riserva (11) e «Ho ripreso da un po' prima».
- **Costo** 0,2 ms, memoria 1 MB. **Rischio 2.** **Prova** `scatti_sviluppo.gd`; `test_caricamento_jilly`, `test_continua` verdi. **Tocca** la schermata di caricamento (7 novembre): il video resta, i testi vanno via. **Indietro** `modo_caricamento = VIDEO`.
### 6. Le tre mani, uno stile solo · M · prima build, si fa per primo

| | La nave | I bambini | Lei |
|---|---|---|---|
| Fa | parole: voci, opzioni, fine | disegni: inviti, aiuti, salvataggio, traguardi | luce, acqua, un occhio |
| Materia | smalto e ottone dietro la condensa di `menu` | cera col bordo scuro, più grana che tinta | acqua |
| Colore | crema `E8DFC8`, scelta oro `C9A55E`, poi rosso `ED2417` | turchese `28AAAF`; tu sei arancio `EC7828` | rosa `FF4DA8` |
| Movimento | 90-140 ms, secco, senza rimbalzi | si traccia in 0,2-0,5 s, poi bolle a 6 al secondo | mai sotto 1,5 s, col rollio |
| Suono | relè e smalto, cinque | cera sulla carta, sei | canto a bocca chiusa |

- **Come.** `StileMenu.tema()` genera `res://ui/tema/tema.tres`; `project.godot` prende `[gui] theme/custom`: in un colpo cambiano HUD, pausa, riepilogo, calibrazione, F9 (con la pagina «Spaventi» del `regista`) e opzioni (`_crea_tema` legge da lì). Oswald solo per voci e titoli (30 e 40), Barlow per il resto (22, minimo **18**). Suono anche quando il fuoco si sposta (`focus_entered` in `_collega_controllo`). Joypad: A conferma, B indietro, LB/RB sezione, Y di serie, Start chiude tutto; tenendo premuto riparte dopo 0,35 s, poi ogni 0,09. Prima partenza a schermo intero senza bordi. Ogni voce ha `accessibility_name`.
- **Costo** nullo. **Rischio 2:** testi che escono dai bordi. **Prova** `test_interfaccia_stile.gd` apre ogni schermata in due lingue, a 16:9, 16:10, 4:3 e 21:9, testo al 100 e al 150%: nessun font del motore, niente sotto i 18 px, niente fuori bordo, nessun «provvisori» né «[». **Tocca** il tema delle opzioni. **Indietro** togliere la riga in `project.godot`.
### 7. Siete stati insieme: la fine del capitolo · M · prima build
- **Cosa vivi.** Il nero del finale. Un secondo. «FINE DEL CAPITOLO 1» si disegna in arancione, storta, con la mano di un bambino. Poi, coi caratteri della nave: **«Siete stati insieme 1:47:12».** «Ti ha rimesso a posto», e dodici cerotti in fila, uno per volta. «Ti hanno aspettato 3 notti». E due ritratti tuoi, uno accanto all'altro: quello che ti ha fatto lei e quello che ti hanno fatto loro.
- **Tempi.** Nero 0-1 s; titolo 1-2,8; le righe a 5,0 (tempo), 5,9 (cerotti del `regista`), 6,8 (Polaroid 9 su 16), 7,7 (notti, se ce ne sono); a 9,5 i ritratti alti 300 px, a sinistra la foto ricordo di `torre_inseguimento`, a destra il foglio di `bambini_squalo` con quello che hai fatto tu; «Salva» li mette in Immagini. A 40 s da solo al titolo, che è all'alba (`menu`).
- **Casi limite.** Zero morti: «Non ti ha mai avuto». Un tasto dopo 4 s passa al pezzo dopo, tenuto 1 s salta tutto. Chi ha ignorato la foto nella torre la vede qui per la prima volta.
- **Titoli di coda.** «Niente crediti alla fine» resta: licenze e grazie stanno in Opzioni, Gioco, «Riconoscimenti». La versione che scorre, 35 s coi disegni di tutta la nave, è pronta dietro `TITOLI_ALLA_FINE = false` per il gioco completo.
- **Costo** nullo. **Rischio 1.** **Prova** `scatti_fine.gd` con 0, 1 e 12 morti, 0 e 3 notti; `test_fine_titolo` verde. **Tocca** il riepilogo della 0.5.0 (`riepilogo_capitolo.gd`): stessi numeri, altre parole. **Indietro** `riepilogo_050 = true`.
### 8. Le Polaroid: retro, luce rosa, album · M nella prima build, L dopo
- **Cosa vivi.** Il gesto è di `mani` (foto a 18 cm, la inclini, la giri, il mondo resta vivo). Noi facciamo la foto. La giri, e dietro c'è un disegno: sedici retri, sedici disegni, nessuna parola. Poi la guardi con la sua acqua nella tanica, e la carta è più onesta: **nastri rosa, sottili, attorno alle caviglie di tutti quelli che sorridono.** Già nel 1997.
- **Come.** `foto_in_mano.gd` (la logica, al posto di `photo_viewer.gd`), `polaroid.glb` che c'è, un secondo strato `Pxx_rosa.png` da 512 moltiplicato per la luce rosa che arriva sulla carta, su otto foto, le più allegre. Mouse o levetta destra inclina di 16°, E o X gira in 0,45 s, Esc o B via.
- **L'album (dopo).** Un oggetto: 24×18 cm, vinile turchese imbottito, fogli che si piegano nel vertex shader (24×16, 0,55 s), pagine in `SubViewport` `UPDATE_ONCE`, al massimo tre vive. Posti vuoti: angolini e carta più chiara, senza dire dove cercare. Adesivi dei traguardi. Le ultime due pagine sono incollate dal sale, e si aprono alla fine coi due ritratti. Si tira fuori con Tab o Select; nella pausa resta la griglia.
- **Costo** 8 MB, 0,3 ms ad album aperto (S). **Rischio 3:** tempo rubato alla paura; aperto, il `regista` è in zona franca. **Prova** `test_foto_in_mano.gd`; foglio con 16 fronti, 16 retri, 8 strati; `test_album_polaroid` verde. **Tocca** visore (8 novembre) e album (4 novembre). **Indietro** `foto_in_mano = false`.
### 9. Opzioni, tasti, didascalie · L · la metà che serve nella prima build
- **Cosa vivi.** Cambi il campo visivo e lo vedi cambiare: il pannello sta sul 62% di sinistra, a destra il gioco è vivo. Ogni voce ha una riga che dice cosa fa, e da una a tre gocce per quanto pesa sulla scheda.

| Sezione | Voci; in grassetto le nuove |
|---|---|
| Immagine | preset, **intero senza bordi** di serie, campo 50-100, luminosità, **buio** (la manopola di `luce`), Avanzate con le schede di oggi |
| Suono | volumi, **ascolto: cuffie · casse · notte** e **colpi attenuati** (`audio`), **mono**, **didascalie: no · pericoli · tutte** |
| Comandi | **ogni tasto rimappabile, tastiera e joypad**; **tieni o scatta** per corsa, abbassarsi, getto, aspira; sensibilità, **zona morta**, vibrazione **0-100** |
| Comodità | **movimento di testa, mani, nave 0-100**, **scia**, **gocce**, **bordi**, **pulci**, riduci i lampi (anche glitch, neon, retina), **mirino: mai · quando serve · sempre**, **testo 100 · 125 · 150**, **contorni**, forme sui colori, **pausa tranquilla**, **avvisi più lunghi** |
| Gioco | **i tre modi del regista**, **aiuti: quando servono · tutti · mai**, lingua, **diretta**, **riconoscimenti** |

- **Tasti.** `InputMap.action_erase_events` e `action_add_event`, salvati in `settings.cfg` come `k:87`, `m:1`, `j:0`; `Tasti` legge già da lì, quindi tutti i disegni si aggiornano da soli. Tasto già preso: si scambiano, e una riga lo dice. Esc e Start fissi. Con un joypad PlayStation (`Input.get_joy_name`) i segni sono i suoi.
- **Didascalie.** Segnale nuovo `Audio.suono_partito(nome, dove)`; `didascalie.gd` traduce una quarantina dei 140 suoni («canto, dietro» · «singing, behind»), due righe al massimo, y 604, 24 px su fondo scuro al 55%, una freccia a pastello in otto direzioni. Al primo avvio, meno movimento e contrasto si leggono dal sistema (`DisplayServer.accessibility_should_reduce_animation()`).
- **Costo** nullo. **Rischio 2:** quantità. Prima build: Comodità, tasti, schermo intero, tieni o scatta; poi il resto. **Prova** `test_rimappa.gd` (scambia, salva, riapre, il disegno è quello giusto), `test_didascalie.gd` (ogni suono di pericolo ha la sua, in due lingue), `test_menu_schede`, `test_lingua`. **Tocca** le schede di oggi (dentro Avanzate). **Indietro** `opzioni_061 = true`.
### 10. La camera stagna: i passaggi · M · con le zone nuove, si costruisce per prima
- **Cosa vivi.** Entri, e la porta ti si chiude alle spalle: 0,9 s, un tonfo. Una stanzetta di ferro, acqua alle ginocchia, una lampada rossa. L'acqua scende dalla grata, gorgogliando. Se lei è stata qui, il rosa scende con l'acqua. Le caviglie. Il ferro nudo. La lampada diventa gialla, e per la prima volta da mezz'ora respiri: **dove è asciutto lei non entra.** Poi il volantino lo giri tu.
- **La barra di caricamento è l'acqua che cala.** Livello = 1 − avanzamento, almeno 6 s; se il disco è lento si ferma a 10 cm e gocciola. E mentre scende, la zona che hai lasciato esce dalla memoria **prima** che la nuova entri: è l'aria che oggi manca al finale.
- **Come.** `scripts/passaggi/camera_stagna.gd` e la sua scena, 2,2 × 3,2 × 2,5 m, due `PortaStagna` che ci sono già, grata, oblò, lampada della lingua dei colori; volantino tenuto 0,9 s (gesto di `mani`). `AttesaZone.avanzamento()` (nuovo), `GameState.parcheggia`, `AccensioneAPezzi.libera`. Al massimo quattro nel capitolo; in una sola, per un istante, l'acqua risale.
- **Costo** meno memoria di oggi. **Rischio 3:** diventare un ascensore; perciò quattro, e ognuna ha una cosa sua (l'oblò, un disegno, il canto oltre il ferro, niente). **Prova** `test_camera_stagna.gd` con un disco finto da 1, 8 e 30 s; picco di memoria prima e dopo; controllo di posizionamento. **Tocca** «porta chiusa col rumore del meccanismo» (25 ottobre), che resta sulle porte di oggi. **Indietro** la porta di oggi.
### 11. Ripartire, traguardi, diretta · M · seconda build
- **Riparti da qui.** Una pagina per zona in `user://pagine/`, con la sua foto: a capitolo finito si riparte da lì per le Polaroid mancate; l'album è l'unione di tutte le partite. Salvataggio con copia di riserva.
- **Traguardi.** Quattordici adesivi a pastello, `traguardi.gd` (nuovo) con un adattatore per Steam. Per esempio Restate a bordo, Tutti i ricordi, Sotto la sua luce, Ninna nanna, Palmo contro palmo, In posa, Non ti ha mai avuto, Rimani, Una luna. Mai un avviso in caccia: aspettano il primo momento calmo.
- **Diretta.** Un angolo libero di 320×180 a scelta (voci, didascalie e salvataggio si spostano), picchi limitati a −6 dB, nessun percorso personale a schermo, e «Torno subito»: la pausa senza voci, a schermo intero, con lei che gira ogni 90-180 s e nessun suono forte. La lasceranno accesa a lungo: è la nostra vetrina.
- **Costo** 3 MB. **Rischio 2.** **Prova** `test_pagine.gd`, `test_traguardi.gd` con l'adattatore finto, scatti coi quattro angoli. **Tocca** niente. **Indietro** interruttori.

- **Testi nuovi, IT/EN** (in `lingue/testi.csv`): Riprendi → Rimani / Resume → Remain · Hai salvato {n} secondi fa. Esci? / Last saved {n} seconds ago. Quit? · Siete stati insieme / You were together for · Ti ha rimesso a posto / She put you back · Non ti ha mai avuto / She never had you · Ti hanno aspettato {n} notti, al singolare «una notte» / They waited {n} nights for you, «one night» · Ho ripreso da un po' prima / Resumed from a little earlier · Joypad scollegato / Controller disconnected · Torno subito / Back soon.
- **Ordine.** Squadra *schermo*: 6, 4, 2, metà della 9. Squadra *attese*: 1, 5, la sezione 4, 7. La 3 è da sola e può partire subito. **Se c'è posto per tre cose sole: 1, 2, 3.** Per una quarta, la luna.

## 4. L'idea che nessuno si aspetta: una luna per ogni notte
Chiudi il gioco martedì sera, in un corridoio dell'infermeria. Vivi. Sabato premi «Continua».

La Polaroid si sviluppa, e il corridoio non è vuoto. **Ci sei tu, per terra, su un fianco, che dormi.** È presa da un metro e cinque di altezza. Qualcuno ti ha fotografato mentre non giocavi.

Apri gli occhi. Tra le ciglia una macchia turchese si stacca dal muro e corre via, sette passi scalzi. Un pastello rotola sul ferro. Sul muro, all'altezza della tua guancia, quattro lune disegnate in fila. **Una per ogni notte vera in cui sei stato via.** L'ultima perde ancora le briciole.

| Notti | La foto | Quando apri gli occhi |
|---|---|---|
| 0 | il posto, vuoto, con la lucina rosa della 5 | niente |
| 1-2 | tu che dormi, da due metri | le lune |
| 3-6 | più vicina; accanto alla testa un cigno d'asciugamano (la mano di lei, in `interni`) | le lune, e il cigno, piegato bene, che è lì davvero |
| 7 o più | rosa, mossa: una mano lunga ti tira su l'asciugamano fino al mento | fra le lune ce n'è una **rosa, il doppio delle altre, al contrario**, fatta con un dito bagnato |
| 30 | la stessa | un cielo; al massimo sessanta |

- **Perché funziona.** Tutto il capitolo dice che qualcuno ti tiene mentre dormi: il segno al polso di `mani`, i cerotti del `regista`, la coperta di `infermeria_pozze`. Qui lo dice della tua vita vera. È tenero, e ti fa venire freddo. La luna rosa è lei che imita i bambini e sbaglia; **se l'acqua è a più di quattro metri, cigno e luna rosa non ci sono:** la regola dell'asciutto vale anche quando non giochi, e i più attenti se ne accorgeranno.
- **Alla fine** torna nel conto: «Ti hanno aspettato 3 notti». La visita «assente da 7 giorni» di `menu` usa lo stesso orologio.
- **Come: le notti.** `Game.esci()` è già l'unica porta d'uscita, anche dalla X: in `GameState.salva_contatori()` si aggiunge `snapshot["visto"]`. `scripts/game/assenza.gd` (nuovo) è una funzione sola; la formula è provata su dodici coppie di date, dodici giuste (oggi in Python, in GDScript è la stessa riga):

```gdscript
static func notti(da: float, a: float) -> int:      # la notte gira alle 5 del mattino, ora di casa
	var s := int(Time.get_time_zone_from_system().bias) * 60 - 5 * 3600
	return clampi(floori((a + s) / 86400.0) - floori((da + s) / 86400.0), 0, 60)
```
- **Come: la foto.** Si scatta uscendo, sotto l'onda che chiude (`menu`), nel posto da cui ripartirai: il corpo di `mani` in posa `dorme`, cappuccio su, mai il viso; `SubViewport` da 640 `UPDATE_ONCE`; il lampo non lo vede nessuno. Tre varianti in una decina di fotogrammi, 200 KB. La tecnica è provata (P: `out/te_3_foto_grezza.jpg`, `te_4_polaroid.jpg`): un corpo che vede solo la macchina fotografica, letto senza fermare niente. È la stessa che serve alla foto ricordo della torre: gliela passiamo.
- **Come: le lune.** Un rettangolo solo da 1,4 × 0,8 m a 3 mm dal muro, `lune.gdshader`, atlante di otto lune da `pastello.py`; un segnaposto messo a mano per checkpoint, dentro il controllo di posizionamento. Restano lì per tutta la partita. A 1,2 m una luna è alta 86 pixel a 1080p, e quella rosa si nota per prima (guardata su un muro dipinto, non ancora nel motore: `out/lune.jpg`).
- **Casi limite.** Orologio spostato indietro: zero. Uscita per crash, o da una zona già scaricata: solo la foto vuota. Chi gioca tutto in una sera: dopo una pausa di dieci minuti riprende, e un pastello che prima non c'era gli rotola fra i piedi. Partenze di prova: niente; in F9 una riga «Notti via: 0 · 1 · 4 · 7 · 30», così l'autore la vede subito. Tutto in locale, niente rete.
- **Taglia M. Rischio 2:** la posa del corpo; senza, restano le lune, che da sole bastano. **Costo** zero mentre giochi. **Prova** `test_notti.gd` con le dodici date (stessa sera, oltre mezzanotte, oltre le 5, 400 giorni, indietro); `scatti_lune.gd` a 1, 4, 7 e 30 in tre posti; foto mai nera (luminanza media almeno 12 su 255). **Tocca** niente. **Indietro** `lune = false`.
- **La frase per Steam:** «Quando non giochi, loro contano le notti.»

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Disegni: guarda, cammina, sdraiati, siediti, abbassati, orecchio, mano sulla lampada, gira la foto; otto lune; quattordici adesivi; «FINE DEL CAPITOLO 1» in due lingue | `pastello.py` e `disegna_icone.py`, con ordine dei tratti e tre varianti; mai immagini generate |
| Sedici retri, otto strati rosa | stessi strumenti, sopra le foto di oggi; soggetti con `racconto` |
| Occhio della pausa e chiarore | tre fotogrammi del modello vero (`registra_jilly.gd`), 512², sfocati |
| Album; asciugamano addosso; camera stagna | album in Blender; `asciugamano.glb` e il cigno di `interni`; `PortaStagna` e i pezzi di risalita |
| Shader `palpebre`, `acqua_pausa`, `sviluppo`, `pastello`, `liquid_fill`; `lune` | i primi cinque scritti e provati (P); l'ultimo nuovo |
| Suoni: relè e smalto × 5, cera × 6, acqua che copre e che cala, foto che esce, pastello che rotola, passi scalzi, canto a bocca chiusa 12 s | sintesi del progetto e Kenney CC0 |

## 6. Cosa mi serve dagli altri reparti
- **regista:** chi mi riporta (lei o loro) a ogni morte; zona franca con foto, album e pausa; un'attesa per la camera stagna lenta. **meccaniche:** quando la lanterna è spenta, i segni del mirino, la ripartenza sul posto. **mani:** posa `dorme` di `corpo.tscn`, mano che tiene la foto, quali gesti hai già imparato, volantino.
- **jilly_mente:** `punto_luce` e `vicinanza` veri dal primo istante: tanica e gocce vivono di quello. **jilly_corpo:** una posa «occhio al vetro» e una mano che rimbocca. **bambini_squalo:** il foglio finale come texture, chi ti riporta dalla caduta e dallo squalo. **atmosfera:** `Nave.giu` e `Nave.angolo` leggibili anche in pausa.
- **post_camera:** l'orlo delle palpebre in comune, la presa che finisce in nero a 1,6 s, la `Lente` ferma sotto la pausa. **menu:** condensa, stessa colonna di voci, l'onda di uscita che copre dieci fotogrammi, l'avviso di fotosensibilità nel rito del primo avvio (lo chiede `post_camera`). **apertura:** le stesse palpebre nel risveglio, e la prima Polaroid che insegna a girarla.
- **luce:** le tinte in un file solo, il giallo della camera stagna. **acqua:** menisco in comune, acqua che cala nella stanza. **materiali:** carta lucida, condensa, cera sul muro. **zone, sala, interni, tecnici_tessera, infermeria_pozze, risalita_fiume, show_vasca, torre_inseguimento:** 1,4 m di muro libero entro 2 m da ogni ripartenza, nicchie per le camere stagne, nomi delle zone in due lingue; dalla torre la foto ricordo come file, da `interni` il cigno.
- **audio:** `suono_partito`, suono del fuoco, canto a bocca chiusa, modo notte. **racconto:** i sedici retri, le frasi della fine, i nomi dei traguardi. **tecnica:** strato riservato al corpo nelle foto, `SubViewport` nel riscaldamento, `AttesaZone.avanzamento()`, quanto dura davvero la ricarica su una scheda vera.

## 7. Trappole
1. **Non colpire mai in pausa.** Un solo spavento a menu aperto, e il giocatore non si fida più del gioco. Lì lei guarda e basta.
2. **Non spendere il suo occhio.** Titolo, pausa, oblò: ognuno al suo momento. Se sta in ogni schermata è una mascotte.
3. **Un pulsante fa quello che faceva.** «RIMANI» riprende la partita, sempre, e subito.
4. **La bussola non mente.** Una sola bugia del pelo o delle gocce, e diventano decorazione tutti e due.
5. **Niente barre, minimappe, numeri o marcatori.** Neanche «solo per i test»: resterebbero.
6. **Niente filtro da videocassetta** su ogni schermata: è l'abito di mille altri giochi.
7. **Mai nascondere un'attesa vera.** Oltre 20 secondi l'avanzamento si vede, o sembra un blocco.
8. **Niente letture sincrone** (`get_image()`) ai checkpoint: sono uno scatto proprio quando hai appena tirato il fiato.
9. **Mai il viso del giocatore,** in nessuna foto. E chi scatta quelle in cui dormi non si dice.
10. **Le parole stanno solo nella nave.** Se un disegno ha bisogno di una scritta, il disegno è sbagliato.
11. **Le lune contano, non rimproverano.** Nessun premio perso, nessun «sei tornato tardi».
12. **Un avviso alla volta.** Se arrivano insieme salvataggio, aiuto e traguardo, vince l'aiuto e gli altri aspettano.
