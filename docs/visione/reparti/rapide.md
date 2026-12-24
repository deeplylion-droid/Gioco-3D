# Le rapide: il tramonto finto (zona nuova A, minuti 21,5-30)

Reparto `rapide`, 24 dicembre 2026, sulla 0.6.1. Percorsi relativi a `godot/`. **(P)** provato oggi con script sulla pianta e una bozza dei volumi vista ad altezza d'occhio; **(M)** misurato sugli scatti o letto nel codice; **(S)** stima, RTX 3060 a 1080p, preset alto. Taglie: S 1-2 giorni-squadra, M 3-5, L 6-9, XL 10 o più.
In `/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/`, da copiare in `labs/rapide/` il primo giorno: `pianta.py`, `viste2.py`, `torce.py`, `giro.py` (distanze, viste, riflessi, canale), `bozza.py` con `b_foglio3.jpg` (pedana, traghetto, sei fenicotteri, balcone: solo inquadrature, non è il motore), `proto/` (cielo, pozze, roccia, lava in Godot: il primo lancio si è fermato su un errore di tipi, corretto; non è ancora girato, la coda dei render era piena. Da lanciare per prima cosa con `lancia.sh`).
Coordinate **R** in metri: x est, z sud, y su, origine sulla soglia della porta nuova. Mondo = (9,4 + x; −5,425 + y; 52,96 + z).

## 1. Diagnosi

1. **Lei si sveglia, e poi non succede niente.** Dalla sala pompe al fiume ci sono 102 metri di scale e corridoi, 32 secondi (M, `scatti/durata_0601.md`): nessun rischio, nessun incontro. È il momento in cui il giocatore ha più paura, e gli facciamo fare le scale.
2. **Nero, o rosso.** (M) In `fasce/tecnici_04-06` e `risalita_00-02` il 79 e il 68% dei pixel sta sotto 4, e il 5% più chiaro a 8 e 12. Da venti minuti non c'è un colore da ricordare.
3. **Un acquapark senza un'attrazione.** Il fiume approvato era roccia ocra e luce calda (`docs/proposte/fiume_aspetto/fiume_A_bivio.jpg`); nel gioco è nero. Le rapide provate a ottobre (`docs/proposte/inseguimento/inseguimento_B_1_partenza.jpg`) erano massi lisci su fondo scuro, con un'insegna scritta: si rifanno.
4. **La regola si impara morendo.** La mano arriva a 1,2 m (`scripts/creature/acqua_di_lei.gd:86`) e niente nel mondo lo fa vedere. La si incontra nelle pozze, al minuto 50, già mortale.
5. **Oggi l'agnellino non può chiamarla.** `bambino_in_vista()` (`acqua_di_lei.gd:315`) ferma lei se un bambino è inquadrato: l'idea approvata, lui in vista che ti attira mentre lei arriva, adesso è impossibile.
6. **L'acqua non ha niente da riflettere.** `water_flow.gdshader:96` restituisce un numero fisso. `acqua` ha trovato il segnale migliore del gioco (le lampade riflesse, a pezzi o intere): manca il posto dove impararlo.
7. **Da tenere:** l'avviso di 3,5 s, il gommone a sei posti (`sala_sottomarino.gd:3306`), i modelli della giungla finta già pagati dal fiume.

## 2. La visione

> Tre ponti sotto il mare, in cima a una rampa nera, da sotto una porta esce una riga d'oro. La apri, e c'è un tramonto.
> È finto. Qui è finto tutto: il cielo è tela, la roccia è vetroresina, i fenicotteri sono di plastica, il fuoco è seta, il sole è una lampada di cinque metri appesa a una catena. **Di vero c'è solo l'acqua.**
> A ogni passo avanti il sole scende di uno scatto. Quando un lampo passa dietro la tela, per un decimo di secondo la tela è trasparente, e vedi chi lo tiene su: un bambino, attaccato alla catena con tutto il suo peso. Non ce la fa più.
> Nel tramonto l'acqua è arancione: sembra lava. Ci sono gli scogli, c'è un vulcano. Nessuno ti spiega niente, perché da piccolo ci hai giocato: **il pavimento è lava.** Poi il sole cala, l'arancione se ne va, e sotto era rosa.
> Poi viene notte, e le rapide ripartono. E lei, che fino a qui è stata soltanto una mano, **ti allaccia la cintura**.

- **Che cosa succede davvero** (si suggerisce, non si dice). Per lei è ancora un parco e tu sei quello che non ha mai fatto il giro: te lo offre. L'agnellino vuole che tu resti, e la chiama. Il cubo ti dà il tempo di andartene.
- **Una scena madre, una cartolina, un riposo** (canone): il giro (sezione 4), il tramonto, la pedana. Traghetto, agnellino e fenicottero sono incontri da dieci secondi, uno per ogni cosa che nel gioco dice la verità: il lampo mostra il cubo, l'ombra mostra l'agnellino, il riflesso mostra le dita.
- **Il sole è tre cose.** *L'orologio:* scende quando avanzi, mai da solo. *Il prezzo:* finché c'è luce porti acqua chiara e ti difendi; più cala, più ti serve quella di lei, che illumina e ti tradisce. È «o vedi, o ti difendi» di `meccaniche`, insegnato da una lampada. *Un aiuto:* chi lo tiene su è dalla tua parte.
- **Sui pilastri.** Li seguo. Al primo aggiungo: **nel tramonto il rosa non c'è**, zero pixel fra 300° e 350° di tinta, e lo controlla un test. Quando compare, non viene dal cielo. Il giallo qui non tradisce: muore.

### La pianta
Un anello in senso orario attorno a un vulcano: si entra dal pianerottolo L1, si esce sul pianerottolo T, tre metri e mezzo più su, senza ripassare da nessuna parte. A piedi 79 m, in giostra 79, sul nastro 24 (P). Un carattere = 1 m, una riga = 2 m.
```
 -9   bbbbb<<<<<<<<<<<<<<<<<<<<<<<            E entrata (L1)      U uscita (T)   b balcone dietro la tela, y +3,6
 -7  Ubbbbb                           ###     P pedana, y +0,6    . strada       - traghetto
 -5                 ===       ======    ###   F bivio, y −0,5
 -3                ==A== ...====B====     ###     t cengia turchese, y +0,3…+1,0, tre salti
 -1         PPPPP    =....   =======F       ##    r spiaggia rosa, piana, y −0,8
  1  E..#   PPPPP....               trrrr     #   + bocca della gola, y −0,9
  3    #....PPPPP       ^^^^^^^     t    rr    #  = A B 1 2 pozze fonde    o pozze da 1 m
  5   ##             ^^^^^~~~^^^^^  t  === r   ##
  7   #             ^^^~~~~~~~~~~^^^ tt==1=rr  @ #   @ l'agnellino
  9   #            ^^^~~~~~~~~~~~^^^ t   rr     O    O il sole (43,4; 9,1), raggio 2,5
 11   #            ^^~~~~~~~~~~~~~^^ tt  r==2== #    # il cielo: cupola di tela, raggio 21,5, alta 13
 13   #            ^^^~~~~~~~~~~~^^^  tt r ===  #
 15   #             ^^^~~~~~~~~~~^^^    ttr      #   ^ vulcano: centro (22; 11), raggio 8,7, alto 6,3
 17   ##             ^^^^^~~~^^^^^      t+     ##    ~ vuoto dentro: raggio 6,2, il gorgo
 19    #                ^^^^^^^         o.     #
 21     #                             o.      #
 23      ##                         ...     ##       gola: larga 3,2, scende da −0,9 a −2,7
 25       ###         G..       ..o..     ###        G gommone (17,4; 25,2), y −2,9
 27         ###         ......o..       ###          < nastro: 24 m, 23°, da −5,8 a +3,6
      0         10        20        30        40  x
```
Strada larga almeno 1,2 m; 22 scogli dalla cima piana di 1,8-2,8 m, vuoti ≤ 1,4 m, dislivelli ≤ 0,8 (il salto è lungo 3,1 a passo e alto 1,0). Il **canale grande**, quello del giro, si vede vuoto dal primo minuto, dietro un corrimano di bambù: esce da una cascata secca accanto alla cengia, passa sotto i tuoi salti e sotto un ponte di corda, e finisce dove finisce il cielo. È il fucile appeso alla parete. Asse: G · (14,2; 21,6) · (13,4; 18,2) · (14,6; 14,2) · gorgo, raggio 4,2, 500° · (26,4; 8,0) · (29,4; 4,9) · (32,2; 2,4) · (34,3; −0,6) · (34,6; −4,2) · (33,0; −7,4) · nastro. Largo 3,4, acqua a −2,8, pareti di almeno 0,9 m verso B e D1 (P). Chi ci cade da asciutto risale da una scaletta.

| Specchio (`specchi.json`) | Centro x; z | Misura | Pelo | Che cosa fa lei | Tubo verso (m) |
|---|---|---|---|---|---|
| A | 16,0; −3,1 | 4,8 × 4,2 | −0,95 | mano | B 11,3 |
| B | 27,4; −2,6 | 8,8 × 6,2 | −1,15 | mano, traghetto | A 11,3 · D1 11,6 |
| D1 | 34,8; 6,4 | ⌀ 4,2 | −1,45 | mano | B 11,6 · D2 6,4 |
| D2 | 38,9; 11,3 | ⌀ 4,2 | −1,55 | mano, fenicotteri | D1 6,4 · S1 8,5 |
| S1 · S2 · S3 · S4 | 35,3; 19,0 · 33,0; 21,8 · 28,7; 25,5 · 25,3; 26,7 | 1 × 1 × 0,7 | −1,4…−2,6 | mano; si svuotano, 2 l | in fila: 3,6 · 5,7 · 3,6 |
| W, il gorgo | 22; 11 | ⌀ 12,4 | −2,6 | **intera**, solo nel giro | tutte, dopo l'onda |

### I sei momenti (8:20 la prima volta, 3 minuti per chi sa)

| Tempo | Momento | Cosa vivi | Cosa impari | Sole a | Paura |
|---|---|---|---|---|---|
| 0:00 | **1 · La riga d'oro** | la rampa è chiusa, si accende una riga sotto una porta. Galleria di roccia finta, uccelli su un nastro stanco. La pedana: sei secondi di silenzio | che si può restare a bocca aperta | 5,0 → 4,2 | 2 |
| 1:20 | **2 · L'ultimo centimetro** | una mano tiene bagnata un'orma piccola. La seconda è troppo lontana, e si asciuga | fin dove arriva lei | 3,2 | 5 |
| 2:40 | **3 · Il traghetto** | ti spinge il gommone. Ci sali. Sotto la gomma si accende l'ombra di una mano | che può essere gentile, ed è peggio | 3,2 | 6 |
| 3:20 | **4 · Il sole ha due orecchie** | l'agnellino nel disco; la strada illuminata è la sua, quella buia è sicura; i fenicotteri erano cinque | di chi fidarsi | 1,8 → 1,3 | 7 |
| 5:00 | **5 · Quattro porte** | le chiudi aspirando; dietro di te qualcuno riapre | che l'acqua si toglie, e che c'è chi la rimette | 0,6 → 0,1 | 7 |
| 6:20 | **6 · La notte, e il giro** | cade il sole; tre secondi di niente; il vulcano, l'onda, lei intera, la cintura; il nastro; il balcone | (sezione 4) | caduto | 8 → 3 |

### Le regole, e chi te le dice (nuova davvero è solo la prima, le altre la confermano)

| Regola | Chi la dice, senza una parola |
|---|---|
| Fin dove arriva | Attorno a ogni pozza la roccia è scura e bagnata, poi c'è una riga di sale, poi è chiara. Le sue dita si fermano sulla riga |
| Dov'è | Il rosa sta in una pozza sola. Fra l'una e l'altra corre in tubi verniciati da bambù, che gorgogliano e ti superano. I fenicotteri scoloriti diventano rosa quando ci passa sotto |
| Quando esce | Nell'acqua le fiammelle sono in venti pezzi. Quando ne vedi una intera, sta per uscire (`acqua`, 3.1) |
| Che cosa la chiama | Il tonfo di un salto, la corsa sul bagnato, lo zoccolo dell'agnellino: la luce va lì, ogni volta |
| Quali pozze si chiudono | Quelle larghe un metro, con la grata di scolo in vista. Le altre non hanno fondo |
| Dove andare | Quadratino turchese con la faccia: scoglio sicuro. Zoccolo rosa: lo dice lui. All'ingresso un foglio del cubo: l'omino che salta di sasso in sasso, il pavimento scarabocchiato di rosso; poi in barca, e la medusa che spinge |

## 3. Interventi, in ordine di importanza

### 1. Il guscio, la strada, il caricamento · XL
- **Vivi.** Sali la rampa con la tanica che batte. Al pianerottolo la seconda rampa è murata da una paratia. Buio. Poi, a destra, sotto una porta che nessuno guarda, si accende una riga d'oro. Metti la mano sulla maniglia: è tiepida.
- **Come.** `scenes/risalita/rapide.tscn` e `scripts/risalita/rapide_gioco.gd`, a pezzi e nel thread come `risalita_gioco.gd` (`_costruisci_stanze`), con le chiuse di `tecnica`: `Zone.prepara(&"rapide")` alla leva, e **la riga d'oro si accende quando `Zone.e_pronta`**: chi aspetta non sa di aspettare. La porta della sala pompe non aspetta più la risalita (`scripts/tecnici/risveglio_sala_pompe.gd:103`). Il fiume si prepara dalla gola in poi, con la sala già fuori dalla memoria (`tecnica`, 3.3): giro, nastro e balcone sono un minuto che lavora per noi. Dopo C2 le rapide se ne vanno. Porta nuova nel muro est di L1 (1,2 × 2,2 m), uscita (0; 3,625; −7,08) nel muro est di T, a tre metri dal punto che fa comparire l'agnellino sulla scala: quella scena resta com'è, solo che adesso è fradicio. La bocca della rampa F2 (2,6 m, z mondo 51,96) la chiude `scripts/tecnici/paratia.gd`, calata col blackout. Rocce da `tools/blender/rapide_roccia.py` (nuovo) con lo strato «roccia finta» di `materiali`, collisioni convesse.
- **Costo** (S) 900 mila triangoli, 12 luci di cui 2 con ombra per volta, 10 masse d'acqua, 11 ms: dentro i tetti di `tecnica` per la zona (1,0 M, 16, 12 ms). Pacchetto +20 MB, dentro i 75 di fiume e rapide: le texture sono le stesse. **Rischio 3.**
- **Prova.** `tests/collaudo/sonda_spazi.gd` sul volume x 9,4-55, z 42,4-86, y −12…+8 (libero secondo le costanti degli script); varchi; posizionamento in cinque stati (sole alto, sole basso, notte, allagata, dopo); `tests/squadre/rapide/test_strada.gd`: un giocatore finto percorre le due vie.
- **Tocca** la rampa F2 del raccordo (16 ottobre), chiusa e non tolta. **Indietro** `RAPIDE = false`: paratia su, porte murate, la sala pompe aspetta di nuovo la risalita.

### 2. Il sole appeso a una catena · L
- **Vivi.** Il cielo prende fuoco da un muro all'altro e ti si chiude sopra la testa. Quattro passi sulla pedana e il sole esce da dietro il vulcano, un pezzo alla volta (P). Largo cinque metri, basso, arancione. Le ombre delle palme sono lunghe venti metri e vanno piano a destra e a sinistra, tutte insieme: è appeso, e la nave lo dondola. Sotto il disco la tela è strappata di traverso, come una bocca sotto un occhio. Sei secondi. Poi *clac*: una catena, lontanissima. Tutte le ombre della giungla si allungano nello stesso istante. **Una arriva dopo.**
- **Il lampo.** Tre in tutta la zona, 0,12 s l'uno. Al primo vedi le centine e una catena tesa di traverso. Al secondo, dalla cengia, capisci che alla catena c'è un bambino con la testa quadrata, e che tira. Al terzo, nella notte, è in piedi con la catena rotta in mano. Non cade lui: cade il sole.
- **Come.** Una funzione sola, `cielo_rapide.gdshaderinc`: petrolio e viola in alto (0,13 · 0,12 · 0,26), arancio (0,85 · 0,40 · 0,14), paglia attorno al disco (1,0 · 0,76 · 0,40), pennellate, centine ogni 7,2°, strappo (9 m × 0,7: più alto, dietro al sole basso, sembrano due ali, P). La leggono in tre: la tela (cupola 21,5 × 13 m, 256 × 40 quadrati, `tela_rapide.gdshader`), il riflesso delle pozze (raggio riflesso, incrocio con la cupola, stessa funzione: specchio esatto anche al preset basso, senza SSR; il disco emette 7-9, perché l'acqua ne rende il 6%) e la luce ambiente (`shader_type sky`, lo schema di `luce`). Quello che vedi, che si specchia e che illumina non possono litigare. **Provato con la bozza dei volumi (P):** con una tela dritta, dalla pedana il cielo era un ritaglio e il vulcano mangiava metà quadro; a cupola, col vulcano alto 6,3 m e i fianchi ripidi, è tutto tramonto.
  `sole_finto.gd`: `SpotLight3D` con ombra al centro del disco (62°, portata 48 m, energia da 9 a 3, colore da 1,0 · 0,66 · 0,32 a 1,0 · 0,38 · 0,14), appeso con `Nave.appendi` (limite 1,5°). Scatti da 0,12 s, solo col progresso: 5,0 · 4,2 pedana · 3,2 passata A · 1,8 bivio · 1,3 agnellino · 0,6 gola · 0,1 seconda pozza · cade. Il nodo si chiama `jilly_sole`, così resta fuori dal taglio al 40% (`scripts/game/luci_bianche.gd:35`). La sagoma: tre maschere 512² ricavate dal modello vero del cubo, accese da `nave_lampo` e `Nave.svela`.
  **Undici torce finte**, fiamme di seta con un ventilatore sotto, solo emissione: servono all'acqua, che vuole due lampade riflesse per ogni pozza da cui lei esce. Le due a nord si vedono dentro A da tre quarti della strada, quelle del bivio dentro B sempre (P). Quando il sole cade si fermano i ventilatori, e **il fuoco si affloscia** come un fazzoletto.
  *Le dodici luci e il loro perché:* il sole; quattro lampade di ribalta basse dietro le rocce, lungo la tela, che muoiono con lui; l'azzurro del boccaporto dietro la tela, solo nei lampi e di notte; la lampada d'emergenza della galleria; il cratere; la lampadina calda sopra l'uscita; l'agnellino; lei; la tua tanica.
- **Costo** (S) 1,4 ms; 0,5 al basso (ombra 1024 ogni quattro fotogrammi). Le ombre che si muovono restano due, sole e lei: finché c'è il sole la lanterna non ne fa. **Rischio 3:** sembrare un poster. Le centine stanno 1,2 m dietro la tela e scorrono quando cammini, in basso la pittura si stacca, l'aria ha il fascio di `atmosfera`; quando il sole è basso le ombre delle palme salgono sul cielo di fronte, e il trucco si vede: è bellissimo lo stesso.
- **Prova** cartolina 1 da (11,2; 2,2; 0,0) verso (30; 2,2; 5,4), campo 64: classe L, P95 ≥ 45, zero pixel rosa. `test_sole_finto.gd`: scende solo col progresso, si salva col checkpoint; a lampo spento la sagoma non si trova (scarto sotto 2 su 255). **Tocca** la riga «Rapide» della tavola di `luce` (azzurro, classe B): diventa L, poi B, poi N per 3 s, poi B; il loro azzurro resta, dietro la tela. **Indietro** `tramonto = false`.

### 3. Il bagnato non mente · L (l'anello da solo S: vale per tutto il gioco, prima build)
- **Vivi.** Secondo scoglio. Nell'acqua due fiammelle a pezzi. La roccia ha un bordo scuro, una riga di sale, poi è asciutta. Sul terzo, davanti a te, dal pelo escono due orme di piede nudo, piccole, che vanno dove vai tu. *1 s:* un gorgoglio corre nel tubo di bambù lungo la parete, ti supera, scende. La pozza si accende; cinque note, da sotto, e la sesta muore a metà. *3:* le fiammelle sono due, intere, ferme. *3,5:* esce una mano sola, nuda, bianchissima. Non ti cerca. Con un polpastrello **ripassa la prima orma**, piano, perché non si asciughi. *6:* cerca la seconda. È sull'asciutto. Le dita si allungano fino all'ultimo centimetro di bagnato e **si fermano come contro un vetro**. L'orma è quattro dita più in là, e svanisce. *9:* restano cinque aloni, che si asciugano anche loro. La mano si gira, come per guardarsi il palmo. Va giù. Il rosa se ne va nel tubo.
- In dieci secondi hai visto lei subire la regola: l'asciutto è tuo (`ricerca`, 3.4). E hai visto che cosa vuole tenere (`racconto`, 4: l'orma si paga in stazione). Adesso tocca a te: 4,6 m di strada stanno dentro il bagnato di A (P), e ogni salto fa rumore.
- **Come.** Una lista sola dei bordi, in `rapide_gioco.gd`. Da lì nascono i punti d'uscita di `AcquaDiLei` (modo `MANO`, `portata_mano` 1,2) e una texture R8 512² sulla pianta con la distanza dal bordo più vicino (9 cm a punto), che lo shader della roccia legge come «bagnato» fino a 1,35 m, col sale sul confine. **Il disegno e la presa sono lo stesso numero.** Pozze grandi con `vasca_inesauribile.gd`; `AcquaDiLei.acque` accende la luce solo dentro l'acqua vera; fra una pozza e l'altra solo `Audio.viaggia`, a 6 m/s nel tubo. Decide `Lei` (`jilly_mente`): qui niente copione, solo la mappa. Clip `ripassa_orma` e poi `asciutto_tasta`; orme `impronta_sx` e `impronta_dx` a 19 cm, la seconda svanisce in 3 s con un parametro. Una volta sola per partita, prima che tu possa passare.
- **Costo** (S) 0,4 ms. **Rischio 3.** **Prova** `test_rapide_bagnato.gd`: nessun punto asciutto a meno di 1,2 m da un'uscita, nessun punto bagnato oltre 1,4; `sonda_ingombro_acqua_di_lei.gd` in ogni punto; pozza A in quattro stati, fiammelle contate a pezzi (calma ≥ 8, fiato ≤ 2). **Tocca** niente. **Indietro** `anello = false`, `Lei.guida[&"rapide"] = false`.

### 4. Il traghetto · M (è il colpo 4 del regista)
- **Vivi.** Il gommone è di là, legato sotto lo scoglio. Otto metri d'acqua. Rosa, silenzio: alzi la lancia. L'acqua si apre senza uno schizzo. Due dita si posano sul tubolare e lo spingono fino a te, quattro secondi, finché la gomma tocca la roccia: *toc*. Resta il palmo, in su. Quattro secondi. Va giù. Sali, perché altro non c'è. Il fondo è di gomma gialla, tesa, e da sotto **si accende di rosa con dentro l'ombra di una mano aperta**, grande quanto il gommone, giusta sotto i tuoi stivali. Si parte. A metà un dito spinge in su il fondo: un bozzo corre lungo la suola e si ferma sotto il tallone. Otto secondi. *Toc.*
- **Come.** `scripts/risalita/traghetto_rapide.gd`; `_gommone()` esce da `sala_sottomarino.gd` in `scripts/props/gommone.gd`, comune con tunnel e show. `AcquaDiLei.annuncia(punto, poi)` dà l'avviso, poi comanda la scena. Fondo `gomma_tesa.gdshader`: emissione rosa per una maschera 256² della sua mano vera, più un bozzo gaussiano di 3,5 cm; niente ombre vere, quindi è identico a ogni preset. Qui non prende mai. Se spari: buio 3 s, poi riprende. Se non sali entro 40 s: due colpetti sul tubolare. Chi salta con la spinta del getto (8,2 m, si può) arriva da solo: lei spinge il gommone vuoto e resta col palmo in su.
- **Costo** (S) 0,1 ms. **Rischio 2.** **Prova** `test_traghetto.gd`: a bordo da 20 punti a caso, mai lasciato indietro; sei fotogrammi. **Tocca** niente. **Indietro** gommone già accostato.

### 5. Il sole ha due orecchie, e il bivio · L
- **Vivi.** Sali sullo scoglio. Il sole è davanti, enorme, e in mezzo c'è una cosa piccola con due orecchie, orlata d'oro. Fa ciao con lo zoccolo. Guardi giù: la sua ombra attraversa tutta la spiaggia e **finisce sui tuoi stivali**. La testa dell'ombra è larga quasi tre metri (P), è aperta come un fiore, e non sta salutando: ti guarda. *Clac.* Il sole scende di mezzo metro e l'ombra ti sale addosso, ginocchia, petto, e ti passa oltre. Lui batte le zampe e corre via lungo le pozze.
- **Due strade, tutte e due avanti (P).** *La spiaggia*, 21,7 m: piana, illuminata, larga due metri e mezzo, coi boccioli da bere; 7,4 m stanno dentro il bagnato, e lui corre due pozze più avanti e pesta l'acqua per chiamarla. *La cengia*, 18,5 m: buia, tre salti, un quadratino turchese; zero metri a portata. Lei ti segue da sotto, di pozza in pozza. È il primo posto del gioco dove **la strada illuminata è quella sbagliata**.
- **Come.** `agnellino_rapide.gd` sulla scena `bambino_agnello.tscn`: si vede il modello calmo; quello rivelato è `SHADOW_CASTING_SETTING_SHADOWS_ONLY`, solo nella luce del sole, con un'animazione sua (`bambini_squalo`). Lui a 2,5 m dal disco: col sole a 1,8 l'ombra arriva a 14,4 m, cioè ai tuoi piedi; a 1,3 ti supera (P). `bambino_in_vista()` salta chi ha `tiene_lontana_lei = false`: solo lui. Non è una scena scritta: lo zoccolo è un rumore da 0,6 e lei lo sente. Sempre a 7 m da te; se lo insegui passa dietro il vulcano e resta la risatina. Se lo bagni beve, si gonfia e brilla il doppio per 8 s.
- **Costo** (S) 0,3 ms. **Rischio 3.** **Prova** due scatti da (31,5; 1,1; −0,1), sole a 1,8 e a 1,3; test: lei esce con lui in vista, col cubo no. **Tocca** «un bambino in vista la tiene lontana» (15 novembre), solo per l'agnellino. **Indietro** `agnellino = false`.

### 6. Il fenicottero del colore giusto · M
- **Vivi.** Nella pozza in fondo alla spiaggia ci sono cinque fenicotteri di plastica, sbiancati dal sale come ossa. Quando lei ci passa sotto diventano rosa, uno dopo l'altro, poi di nuovo bianchi. Un minuto dopo li rivedi dalla cengia, in controluce, col sole che si specchia fra le loro zampe. Sono sei. Cinque sono sagome nere. Il sesto, da sotto, è rosa. **È l'unico del colore giusto.** Ti fermi. La sua testa si gira, di poco. Fai due passi: ti segue. Abbassa il becco nell'acqua, come fanno quelli veri, e lo rialza. Fa finta. Allora guardi il riflesso: cinque fenicotteri, e una mano. Poi il becco si apre, e sono dita.
- **Perché.** È nascondino. Ha visto cinque uccelli e ha fatto il sesto, col braccio, come le ombre cinesi sul muro. È la cosa più buffa che le vedi fare, e da quel momento non ti fidi più di una palma.
- **Come.** Braccio nudo di lei al centro di D2, clip nuova `fenicottero` (avambraccio dritto, 95 cm sopra il pelo, polso piegato a 110°, dita unite), più `becca` e `apre`; il polso segue il giocatore a 25°/s. La sua luce resta accesa piano sotto quello solo: la regola «senza la sua luce non esce» vale anche qui, e chi l'ha imparata lo trova subito. Si mette in posa fuori vista (`vista.gd`), in uno di tre posti a caso. Sta a 3,3 m dalla spiaggia e a 4,6 dalla cengia: da lì non può prenderti, per farlo deve scendere e dare i suoi 3,5 s. Il riflesso è la sezione 4 di `acqua` in piccolo: `WaterPlanarReflection` 480×270 accesa solo qui, col solo braccio, tre secondi avanti. Se lo spruzzi le dita si aprono come un fiore, e se ne va.
- **Costo** (S) 0,3 ms. **Rischio 2:** non accorgersene. Il sole riflesso resta dentro D2 per 5,9 m di cengia, in pieno centro dal quarto scoglio (P): si guarda lì per forza. **Prova** scatto da (32,8; 2,1; 12,1), campo 46: sei sagome, pixel rosa in una sola (nella bozza si legge al primo sguardo, P); foglio di sei fotogrammi. **Tocca** niente. **Indietro** `sesto = false`.

### 7. Quattro porte · M
- **Vivi.** La spiaggia si stringe in una gola. L'ultimo raggio ci entra dritto e ci passa per intero (P: gola a −50,6°, sole a −50,7°): una lama d'oro sul pavimento, che si assottiglia. Quattro pozze larghe un metro. Nella prima c'è già il rosa. Aspiri: due litri, un gorgo, la grata tossisce, il rosa scappa giù. **Le hai chiuso una porta in faccia.** Ne chiudi un'altra. Alle tue spalle, un cigolio. Nella prima l'acqua sta tornando su. Dietro le sbarre due zoccoli girano una ruota rossa, e ridono.
- **Come.** Quattro `WaterTank` `suckable`, addossate a un lato e all'altro, passaggio 1,9 m; `AcquaDiLei.punti_uscita` tiene solo quelle piene oltre un quinto. Gorgo 3,5 s con `shaders/vortex.gdshader`. L'agnellino riempie in 6 s quella dietro a quella che chiudi (S1, poi S2; mai S3 e S4), quindi si va solo avanti. Tanica piena: si spara via, oppure si passa di corsa. Ruota da `valvola_rossa.glb`.
- **Costo** nullo. **Rischio 2.** **Prova** `test_gola.gd`: lento, normale e svelto arrivano tutti; nessuna presa senza 3,5 s; scatto della lama di luce. **Tocca** «niente enigmi di livello dell'acqua»: rispettato, non si regola niente, si chiude una porta. **Indietro** pozze vuote.

### 8. La notte · L
- **Vivi.** Chiudi la quarta. Il gorgoglio scende, scende, troppo a lungo. *0 s:* la catena, e non è un *clac*, è una corsa. Il sole cade in mezzo secondo: le ombre di tutta la giungla ti passano addosso e corrono su per il cielo. Entra nello strappo e ci resta, storto, spogliato: un telaio di ferro con quaranta lampadine. L'occhio è finito nella bocca. Le fiamme di seta si afflosciano. *1,4-4,4:* niente. Tre secondi neri. In fondo un altoparlante si accende da solo: tamburi. *4,4:* il cratere, rosso da sotto, lapilli di gommapiuma, la roccia che trema. *5,2:* dalla gola, dietro di te, un rombo con dentro il rosa. Le hai chiuso quattro porte, ha aperto quella grande. **La lava arriva davvero, ed è rosa.** Il gommone giallo è a otto metri, nella luce della lava: l'onda ci mette 4,2 s, tu di corsa 1,4 (P). Chi resta fermo viene sollevato e messo a sedere, per lo zaino, come un gattino.
- **Come.** `notte` da 0 a 1 nella funzione del cielo; `RegiaLuce.spegni_fila`; `lava_rapide.gdshader` e una Omni rossa con ombra (1,0 · 0,28 · 0,08, energia 6, 22 m) che nasce quando il sole muore; 120 lapilli. `onda_rapide.gd`: nastro 3,2 × 60 m lungo la gola con `acqua_corrente`, fronte alto 1,1 m a 5,5 m/s, schiuma sull'orlo, la luce di lei dentro; dietro il fronte le vasche salgono di 0,9 m. Nessuna collisione: un'area segue il fronte e spinge.
- **Costo** (S) 0,6 ms per otto secondi. **Rischio 3.** **Prova** otto fotogrammi; test: giocatore immobile nel gommone entro 9 s; con «riduci i lampi» il disco si spegne in dissolvenza. **Tocca** niente. **Indietro** `onda = false`: si sale dalla scaletta di servizio del nastro.

### 9. La giungla di plastica · M
- **Vivi.** Cammini su pezzi di cielo: scaglie di tela grandi come piatti, arancioni da un lato e grezze dall'altro, che scrocchiano. La scimmia alza il cappello da trent'anni e a metà gesto si inceppa. La cascata è una barba di calcare alta quattro metri. I canotti in secca strusciano quando la nave pende. I fiori finti sono l'unica cosa non scolorita. Li tocchi: sono bagnati. Qualcuno li lava.
- **Come.** Tutti modelli del fiume, in MultiMesh e ridotti; 400 scaglie che prendono il colore dalla stessa funzione del cielo, nel punto da cui sono cadute: il buco nella tela è lì sopra. Sei cose appese alla nave (il sole, due altoparlanti, due gruppi di liane, la scimmia). Alla notte tornano tutti in funzione, insieme. I fili di `materiali` («lei cresce», 0,2) girano attorno ai fiori senza toccarli.
- **Costo** (S) 1 ms, 350 mila triangoli dei 900. **Rischio 1.** **Prova** posizionamento, niente sotto i 2,2 m sopra la strada; ogni pezzo grande visibile da almeno due scogli. **Tocca** niente. **Indietro** per gruppo.

### 10. Il nastro degli uccelli · M
- **Vivi.** Una cassetta di uccelli tropicali che gira da trent'anni. A ogni scatto del sole rallenta di un soffio. All'inizio sono pappagalli. Alla fine sono uomini che si lamentano. Quando il sole cade si ferma a metà di una parola.
- **Come.** Ciclo di 12 s sintetizzato, da 1,0 a 0,62 di velocità seguendo il sole; riverbero 1,7 s; ogni pozza la sua goccia; la catena sempre dallo stesso punto dietro il disco; al secondo lampo, il fiato corto di un bambino. Nel nero `Audio.silenzio(3.0)`. **La sigla qui non si sente mai**: è della sala pompe e dello show. **Costo** 3 MB. **Rischio 1.** **Prova** curva del volume lungo la strada finta: più bassa nel nero, più alta nel giro. **Indietro** velocità fissa.

### 11. Morire, ripartire, essere aiutati · S
- **Vivi.** La prima volta che ti tocca non muori: è «Ce l'hai» di `jilly_mente`. La seconda ti porta sotto, e vedi il tramonto dal fondo: un tondo d'oro sempre più piccolo, e sull'orlo due orecchie che si sporgono a guardare. Poi lei ti rimette a posto (canone, 4): l'ultimo scoglio asciutto, un cerotto, il sole dov'era.
- **Come.** Quell'immagine dura 0,9 s, prima delle palpebre di `interfaccia`. Sette ripartenze, tutte di ordine 8 (`scripts/game/game_state.gd:188` accetta l'ordine uguale; col ×10 del regista, 81-87): L1 · pedana · quinto scoglio · bivio · gola · gommone · balcone; si salvano altezza del sole, pozze chiuse, primo tocco. Traghetto, onda, giro e nastro non uccidono mai. Fermo da 75 s: un pastello turchese rotola fino allo scoglio giusto (evento 22). **Rischio 1.** **Prova** `test_rapide_ripartenze.gd` da ognuna.

**Ordine di lavoro** (S, 50 giorni-squadra, due squadre). (1) Guscio grigio col giocatore vero, `AcquaDiLei` in A, strada finta verde. (2) Cielo, sole, una pozza, la roccia: cartolina 1. **Se non lascia a bocca aperta ci si ferma lì e si rifà.** (3) Bagnato, tubi, traghetto. (4) Agnellino, bivio, fenicottero. (5) Gola, notte, onda. (6) Giro, nastro, balcone. (7) Giungla, suono, morti, collaudo. **Se il tempo stringe** si taglia, nell'ordine: le dita sul nastro, la scimmia, S3 e S4, il traghetto (il gommone è già accostato). **Mai:** il sole, l'orma, il fenicottero, la cintura.

## 4. L'idea che nessuno si aspetta: il giro te lo offre lei

| s | Cosa vivi |
|---|---|
| 0 | L'onda solleva il gommone e tu sei già seduto. Sei posti, da bambino. Ci stai appena |
| 3,5 | Una maschera di pietra alta cinque metri apre la bocca. Dentro il vulcano è vuoto, rosso, e c'è un gorgo. **In mezzo, ferma, lei**: intera, per la prima volta da quando si è svegliata. Tu le giri intorno e lei gira su sé stessa alla stessa velocità. Il mondo corre, la sua faccia non si muove. Testa a sinistra. I nastri aperti nell'acqua come i raggi di una ruota |
| 10,5 | Appoggia un dito sul bordo. Il gommone si ferma. Il gorgo no |
| 11 | Prende la cintura del tuo posto. È da bambino: non ti arriva. La guarda. Prende quella del posto accanto e **le aggancia insieme**. Te le passa sul petto. *Clic.* Tira, per sentire se tiene. Due colpetti sul ginocchio |
| 14,5 | Ti spinge via con un dito, come una barchetta di carta |
| 17 | Esci attraverso la cascata, e **tutta l'attrazione è accesa**: la scimmia saluta, il pappagallo canta, l'acqua cade da ogni parte. Funziona ancora. È bellissima |
| 21 | Il canale finisce dove finisce il cielo: la tela è arrotolata su un palo, e dietro non c'è niente. Tre metri, otto decimi di secondo. Poi buio, schiuma, silenzio. Galleggi |
| 25 | *Clac, clac, clac.* Un nastro ti aggancia e ti porta su. Sul bordo ci sono quattro dita. Se le spruzzi, se ne va. Se stai fermo si staccano una alla volta, e l'ultima fa ciao |
| 42 | In cima. La cintura la slacci tu: due clic. Adesso sei dietro il cielo, fra corde e centine. Da un lembo di tela sollevato rivedi tutto: le rapide piene, rosa da sotto, coi cinque fenicotteri del colore giusto. E dall'altra parte, *clac*, uno scatto alla volta, **qualcuno sta tirando su il sole** |

- **Perché.** Per otto minuti hai imparato a temere quella mano. È la prima cosa gentile che qualcuno fa per te in tutto il capitolo, la fa bene, e non puoi scendere. Quando slacci la cintura ti accorgi che ti aveva tenuto davvero. Sulla porta un foglio: due omini attaccati alla stessa catena. Uno ha la testa quadrata, l'altro è arancione.
- **Come.** `scripts/risalita/giro_rapide.gd`: `Path3D` e corsa presi da `fiume_lento.gd`, `Player.siedi()` di `risalita_fiume`, sguardo libero di ±70°, orizzonte sempre dritto (`post_camera`). Un giro e quattro decimi, raggio 4,2, 3,8 m/s, 52° al secondo: chi soffre ha lei ferma al centro, e con «riduci movimento» i giri sono 0,7 e il salto è uno scivolo. Gorgo: imbuto di 64 × 12 quadrati, profondo 0,9, `acqua_corrente` con la corrente tangente. Lei: la `MedusaAffacciata` di sempre, **immersa fino al petto**, su un perno legato all'angolo del gommone; faro dell'occhio di `jilly_mente` spento. Cinture: due nastri con un parametro da 0 a 1; passano a 12 cm dal petto, nel quarto basso dello schermo, le sue mani mai a meno di 35 cm dagli occhi. Le dita sul bordo solo nei primi 4 m di nastro, dove l'acqua arriva ancora: dall'acqua non esce mai. La risalita del sole è lo stesso `sole_finto.gd`, al contrario.
- **Costo** (S) 1,6 ms per 25 s. **Taglia** L. **Rischio 4:** nausea, mani vicino al corpo, due luci con ombra (cratere e lei). **Prova** foglio di dodici fotogrammi; `test_giro.gd`: tempi, sempre seduto da tre partenze diverse, mai oltre 55° al secondo, busto coperto in ogni fotogramma (maschera di materiale), nessuna compenetrazione con la cintura. **Tocca** niente di approvato. **Indietro** `giro = false`: l'onda passa e si sale dalla scaletta.
- **La frase per Steam:** «Ti allaccia la cintura. Poi ti spinge.»

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| 22 scogli, gola, vulcano cavo con maschera e cascata, canale, nastro, balcone (500 mila triangoli) | `tools/blender/rapide_roccia.py`, dalla roccia di `roccia_parete.glb`: strati, cavità, giunti di stampo, mai massi lisci; fianchi del vulcano concavi, cratere sbrecciato |
| Tela, sole, onda, gorgo, fiamme di seta, scaglie | codice (`SurfaceTool`) e cinque shader: `tela_rapide`, `lava_rapide`, `gomma_tesa`, `seta`, più il file comune del cielo |
| Fenicottero di plastica scolorita, 1,05 m, 6 mila triangoli | Meshy, un modello solo; cinque pose della testa |
| Sagoma del cubo alla catena (tre pose, 512²); mano aperta (256²) | ripresa ortografica dei modelli veri |
| Undici clip di lei: `ripassa_orma` (di `racconto`), `asciutto_tasta` (di `ricerca`), `spinge_canotto`, `palmo_su`, `fenicottero`, `becca`, `apre`, `ferma_gommone`, `allaccia`, `spinge_via`, `dita_ciao` | `tools/blender/medusa_inseguimento.py`, sullo scheletro che c'è; `medusa.glb` non cambia |
| Agnellino `gira_ruota` (le altre sono di `bambini_squalo`) | `tools/blender/bambini_animazioni.py` |
| Cinture da bambino, ruota, tubi da bambù; due fogli a pastello | Blender; `assets_src/scarabocchi/pastello.py` |
| Uccelli su nastro, catena, seta, rombo dell'onda, tamburi, gomma, scaglia che si rompe, fibbia | sintesi del progetto, Kenney CC0 |
| **Riuso:** palma, liane, fiori, totem, maschera, scimmia, pappagallo, tartaruga, capanna, tettoia, corrimano di bambù, ponte di corda, transenne, altoparlante, lampade, griglia di scolo, scaletta, corallo | `assets/fiume_lento/`; `mat_roccia_ocra.tres`, `texture/linea_calcare.png`; `enigma_acquari/valvola_rossa.glb`; gommone del tunnel |

## 6. Cosa mi serve dagli altri

- **luce:** la riga nuova della tavola, il cratere e il sole nel conto delle ombre (mai accesi insieme), quattro `cartoline.json`: pedana, agnellino nel sole, sei fenicotteri, balcone di notte. **atmosfera:** `Nave.appendi`, `svela`, `estremo`; nessuna grande onda qui. **acqua:** la mia funzione del cielo come riserva del riflesso; `quiete` e anelli nelle pozze; il riflesso in anticipo sul solo braccio. **materiali:** roccia finta, e «bagnato» letto dalla mia texture.
- **post_camera:** un grado «tramonto» e uno «notte»; nel giro niente scia e niente gocce: lei è già davanti. **mani:** la mano di lei è nuda; clic e slaccio della cintura; appiglio sugli scogli. **meccaniche:** boccioli sulla spiaggia, lo zoccolo nella tabella dei rumori, `appiglio` escluso dalla riva del traghetto.
- **jilly_corpo:** undici clip, un braccio che regga la controluce a sei metri. **jilly_mente:** «Ce l'hai», gli specchi, avviso annullato durante i salti; **la nanna** la metterei in A, vista dalla pedana (8 m): premia chi si ferma a guardare il tramonto. **bambini_squalo:** l'ombra vera, l'esenzione solo per lui, le apparizioni contate come una sola, lui fradicio in C2; le tre pose del cubo.
- **regista:** la zona in modo COPIONE per traghetto, notte e giro; lampade sacrificabili le torce 4, 6 e 9; punti: pedana, terzo scoglio, bivio, cengia, gomito della gola, balcone; riposo: la pedana. Chiedo di togliere le ciabattine (evento 20, d'accordo con `tecnici_tessera`); il 21 è dentro il traghetto.
- **tecnici_tessera:** porta in L1, porta in T, paratia su F2, le vene che entrano nel mio muro. **risalita_fiume:** `Player.siedi()`; lì si va piano e si dorme, qui si corre: le stelle restano vostre, il mio cielo di notte è nero. **show_vasca:** il gommone comune. **zone vicine:** nessun altro tramonto con un sole.
- **audio:** `silenzio`, `viaggia`, il nastro legato al sole. **interfaccia:** «riduci movimento» vale per il giro; nessun aiuto a parole. **racconto:** il sì è arrivato (il bambino che tiene il sole, i due omini, i sei posti); l'orma ripassata è diventata la lezione della zona. **tecnica:** la scheda in `docs/visione/bilanci/rapide.json`, i campioni in `riscaldamento/rapide/`, F9 «Le rapide» con sette partenze. **ricerca:** le domande che qui diventano sì sono 1, 2, 3, 7, 8, 12, 19 e 20; la cartolina da Steam è **sei fenicotteri neri nel sole specchiato**, oro, l'unica calda delle vostre. **menu, apertura:** niente tramonto prima di qui; l'alba del titolo resta la risposta a questo.

## 7. Trappole

1. **Illuminare meglio il sole perché «non si vede».** Se la giungla è grigia si sposta una palma, non si alza la lampada. Le ombre lunghe sono metà della bellezza.
2. **Una sfumatura rosa nel cielo.** È la prima cosa che verrà in mente a chiunque dipinga un tramonto. Un pixel, e il segnale più importante del gioco è morto.
3. **Il sole come timer.** Chi si ferma a guardare non viene mai punito.
4. **Spiegare il fenicottero:** niente inquadratura, niente suono, niente nota nella build. Chi non lo vede lo sentirà raccontare.
5. **Farla vedere intera prima del gorgo.** Una mano, un braccio, e basta. (Chi tace può vedere la nanna: è il suo premio.)
6. **Il bagnato disegnato a mano.** Se il disegno e la presa vengono da due numeri diversi, uno dei due mentirà.
7. **Rallentare il giro per far vedere lei.** Quattro secondi fermi bastano. E mai la camera che si gira da sola: lei sta già al centro.
8. **Il bambino che cade, piange o si fa male.** Fatica, e poi ce la fa. Lo si vede in piedi al terzo lampo, sempre.
9. **Rocce a palla, prato verde, scritte sull'insegna.** Era la prova di ottobre. Vetroresina vuol dire giunti di stampo, buchi con la rete metallica dentro, vernice a macchie.
10. **La mano che cerca il corpo.** Zaino, ginocchio, cintura. Mai altro, mai lenta per piacere: ha la cura di chi allaccia un seggiolino.
11. **Due barche uguali in dieci minuti.** Se questo giro diventa contemplativo si mangia il fiume. Venticinque secondi, e fuori.
12. **Accendere sole, cratere, faro dell'occhio e lei insieme.** Due ombre in movimento, sempre: una delle quali è la sua.
