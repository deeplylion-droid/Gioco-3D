# Lo show di Jilly, parte 2: la vasca dello spettacolo (reparto `show_vasca`)

Base: 0.6.1. Coordinate **locali** in metri: origine al centro dell'isola, Y 0 = bordo della vasca, +Z verso la tribuna, −Z verso il palco, +X a destra di chi guarda il palco. Taglie: S un file; M uno script o una clip; L più script o clip con regia; XL una stanza intera. I costi GPU sono stime. **(P)** = provato oggi con uno script Python (pianta, salti con la fisica del giocatore, gittata del getto, tempi, tutti gli stati dell'enigma), non nel gioco.

## 1. Diagnosi

1. **La star dello spettacolo non fa mai spettacolo.** Lo spot la annuncia così (`scenes/spot/spot_inquadrature.json:89`), il manifesto in sala promette «LIVE SHOW» ogni giorno. Nel gioco lei ha nove stati, tutti di caccia (`acqua_di_lei.gd:39`). Il saluto con la mano esiste (`jilly_spot.gd:80`) e si vede solo nella VHS.
2. **Su di lei non si decide niente.** Il getto le dice solo «vai via». L'unica volta che qualcuno la chiama è il fischio, ed è automatico (`lei_sala_al_buio.gd:205`).
3. **Il seme della regola c'è e nessuno lo coltiva.** Il pulsante dei bambini sul bordo della sua vasca fa partire la sigla, e la campana le pulsa a tempo (`sala_principale.gd:26` e `:394`). Dopo il blackout è morto (`ritorno_al_buio.gd:76`).
4. **Alla sigla manca già la fine.** Nello spot il nastro si taglia a 32,4 s: il do che chiude la melodia cadrebbe a 33,3 (`genera_musica.py`, battuta 16). La versione rovinata muore a metà frase. Solo il menu la finisce. È un caso, ed è oro.
5. **O rosso, o nero.** `risalita_02.jpg`: g003_n, g003_o, g003_s neri, g003_e rosso e basta; `tecnici_04.jpg`: tre riquadri su sei neri. Le immagini migliori di oggi sono luci colorate che si specchiano (`sala_risolta_buio_02.jpg`, g008_n). E lei, accesa solo dalla sua lampada a 6 (`acqua_di_lei.gd:51`), è una macchia magenta (`docs/proposte/bersagli_luna_park/vasca1_lei_su_2.jpg`): pelle pervinca e campana trasparente spariscono.
6. **Strumenti pronti e spenti.** Il riflesso planare è scritto (`water_planar_reflection.gd`) e nessuna vasca del gioco lo usa; `light_projector` non compare in nessun file; il giocatore non ha ombra (`player.tscn`: ogni mesh `cast_shadow = 0`); nell'acqua fonda si cammina sul fondo (`player.gd:502` conosce solo il guado).

## 2. La visione

> Ogni giorno, alle undici e alle quattro, lei fa lo spettacolo. Saluta, piroetta, si inchina prendendo la campana fra due dita come un tutù. Davanti ha settantasette bambini di cartone. Poi apre le braccia e aspetta. Nel buio, due mani piccole battono.
> Il nastro si rompe sempre nello stesso punto, una nota prima della fine. Dalla notte del naufragio lo spettacolo non è mai finito.
> Per passare devi rubarle la canzone. Lei ci va, ma prima rimette a posto i due canotti che stava cullando: è così che ti apre la strada. Poi ne abbraccia uno, e abbraccia troppo forte.
> Alla fine la luce si gira. Sul suo piedistallo ci sei tu, il pubblico si è voltato, e l'ultima nota tocca a te.

**Tema: la tenerezza che rompe.** Una vasca sola, tre sguardi: il suo **pubblico** (la tribuna), il suo **palco** (il controcampo, coi fari in faccia), il suo **mare** (la galleria sott'acqua da cui esci).
**Tre cartoline.** (1) Dall'alto della tribuna: teste di cartone col cappellino in controluce, lei che fa la riverenza in un cerchio bianco, tutta intera anche nello specchio nero, dietro un sipario d'acqua turchese. (2) Dal palco: cinque campane d'ottone, il faro negli occhi, lei che sale fra te e il pubblico. (3) Dalla galleria: un nido di altoparlanti sul fondo.
**Pilastri.** Li seguo tutti; sul 3 sto col regista: la grammatica del pericolo non cambia mai. L'acqua-lanterna non tocca l'enigma: finché suona la sigla, la musica vince su tutto.

### 2.1 Pianta quotata (1 carattere = 1 m)

```
z -21.0          ...................  gg    A B C  altoparlanti (a 2,4 m; C a 3,4, appeso sull'isola)
  -19.4          .........q....H....  gg    1-4 c  canotti, raggio 1,47, all'anello; c = in culla
  -17.2          ......~~~~~~.......  gg    I      isola a gradoni, r 2,0; cima r 1,1 a +0,33
  -15.5          ......~~~~~~.......  gg    ~      acqua, pelo -0,40, fondo -6,0
  -13.5          .....!.!.!.!.!.....  gg    |      grata a ghigliottina 2,6 x 3,0
  -12.4          ~~~~~~~~~~~~~~~~~~~  gg    D      disco a strisce che la muove
   -9.8          D~~~~~~~~~~444~~~~~# gg    =      grigliato: sotto passa il canale di A
   -8.0    ~~~~~ ~~~~~~~~~~~~~~~~~~~  gg    !      le cinque campane, a 3,2 m
   -6.0    ~~~~~~|~~~~~~~~~~~~~~~~~~  gg    q      dove suoni tu
   -5.0    ~~~~~~~~~~~~~~~333~~~~~~~# gg    H      botola
   -2.6         B~~~~~~~~~~~~~~~~~~~  gg    t P    78 sedili in 6 file; P il posto vuoto
    0.0          ~~~ccc~IICII~ccc~~~# gg    # g    finestre e galleria, pavimento -3,2
    5.1          ~~~~~~~~~222~~~~~~~# gg
    9.8   A~~~~~ ~~~~~~~111~~~~~~~~~  gg    sala alta 11,5; tralicci dei fari a 8,4
   12.0    ~~~~~ ~~~~~~~~~~~~~~~~~~~  gg    palco a +0,30; bordo a 0
   14.6  ,,,==========,,,,,,,,,,,,,,  gg    ingresso in cima alla tribuna (+2,6)
   18.0           ttttttttPtttttttt   gg
   24.0           ,,,,,,,,,,,,,,,,,   gg
```
- **Salti (P):** 1,70 · 2,17 · 1,70 · isola · 1,70 · 2,37 · 1,70, più o meno 0,3 col rollio (di passo si arriva a 3,2, di corsa a 5,4).
- **Il blocco (P):** con lei in vasca i due canotti della tua strada stanno in culla, ai lati dell'isola, e restano 11 m d'acqua. Il salto più lungo del gioco, di corsa e **con la spinta del getto verso il basso**, arriva a 10,3 nel caso peggiore: con un canotto solo in meno si passava, con due no. Isola e palco restano fuori dal gruppo `appiglio` di `mani`, che porterebbe a 11,6. Da una culla non si va da nessuna parte (palco a 11,9 m).
- **Getto (P):** A si prende solo dal grigliato (10,6 m); C dal bordo (13,2) e dall'isola; B (10,7) e il disco (12,9) solo dall'isola. L'enigma regge anche col getto da 18 m che chiede `meccaniche`.
- **Dove:** centro nel mondo (−48; 0; −5), senza girare, a ovest della sala; la tribuna tocca a sud il teatro della parte 1 (posto proposto dal regista) e la galleria riporta al magazzino oltre la parete di scatoloni. Da confermare con `tests/collaudo/sonda_spazi.gd`. Se `zone` lo sposta, cambiano solo ingresso e uscita.

### 2.2 La rete dell'acqua e la regola della sigla

| Tratto | Collegato alla vasca grande | Come si legge |
|---|---|---|
| C, sopra l'isola | **è la vasca stessa** | lei resta e ci balla sotto |
| Canale (largo 2 m) e bacino di A | sempre, sotto il grigliato | l'onda della vasca ci arriva |
| Bacino di B | solo con la grata alta | acqua morta: una pellicola di polvere (`scum_amount` 0,6) che si strappa quando la grata sale |
| Pozzo del palco | sempre, da sotto il proscenio | respira con la vasca |

| Cosa | Numero | Che cosa te lo dice |
|---|---|---|
| Durata | 4 battiti d'intro e 6 battute a 96 BPM = **17,5 s** | 8 lampadine attorno al cono: se ne spegne una ogni 3 battiti, 1,875 s |
| Sente | 0,8 s | la luce rosa si ferma, la campana batte due volte |
| Riordina | 3,0 s, **solo se la musica la porta fuori dalla vasca**: un canotto è largo 2,94 m e dalle bocche (2,6 e 2,0) non passa | li spinge verso i loro anelli, un colpetto a testa. Se non li posa, non è la strada giusta |
| Va | 4,5 m/s, 3,6 nei canali, per la strada d'acqua aperta più corta | scia a V, luce sotto il pelo, il seguipersona che non la molla |
| Grata chiusa in mezzo | si ferma alle sbarre 4 s, poi torna alle culle | dita fra le sbarre; l'altoparlante suona per nessuno |
| Finita la musica | 0,5 s, poi torna a 7 m/s (5,5 nei canali) e si riprende i canotti vuoti | silenzio, la testa che si inclina, la scia verso di te |
| Ti prende | avviso 3,5 s, poi 3,2 s fino alla presa, portata 3 m: **come in tutto il gioco** | il gommone pende di 6°, tre tentacoli sul bordo. Il canotto dove stai tu non te lo porta via, e una riva è sempre a 1,70 m |
| In acqua, con lei in vasca | 3 s, **anche con la musica**: l'acqua è sua | la luce che sale dal fondo |
| Chiusa dentro B | la grata regge **12 s**, 24 colpi, poi resta piegata e aperta | le sbarre si gonfiano a ogni colpo |
| Dove non ti tocca | tribuna, grigliato, cima dell'isola, palco oltre 3 m dal pozzo | luce calda |

**Soluzione:** A, isola, argano, disco (apri), B, disco (la chiudi dentro), palco, ultima nota. **(P)** 115 stati raggiungibili, nessun vicolo cieco; senza A, argano, disco o B non si esce, e coi canotti in culla non si parte da nessuna riva. C non fa passare: fa capire. Prima dell'argano il disco è spento.
**Quando ti senti furbo:** vedi che posa i canotti solo quando esce, e allora la fai uscire; aspetti che ti sia passata sotto e solo allora corri; vedi che la grata che ti ostacolava è la tua porta; la musica finisce, sei a metà, spari a C e lei torna a ballare; capisci perché la campana di mezzo è quella impolverata.

### 2.3 La scaletta (circa 9 minuti la prima volta, 2-3 per chi sa)

| Da | T | Che cosa succede |
|---|---|---|
| 0:00 | 2→5 | **Lo spettacolo delle quattro**, 72 s, senza mai toglierti i comandi |
| 1:15 | 4 | Il bordo: due culle attorno a un piedistallo vuoto; il foglio del bambino col cubo; C, che non basta; A |
| 3:00 | 7 | Ti passa sotto i piedi; prima traversata. Chi esita 1,6 s a ogni salto arriva con 9 s di margine (P) |
| 3:50 | 8→3 | L'isola: argano, la canzone rubata, il canotto che scoppia, il sipario d'acqua che si apre; poi riposo |
| 4:50 | 4→6 | Pensi dal suo piedistallo, fra le sue due culle: B, la grata |
| 6:50 | 9 | La spina: a metà della seconda traversata tutto si spegne |
| 7:30 | 9→10 | **L'ultima nota** (sezione 4) |
| 8:15 | 10→2 | L'applauso, le luci che muoiono, la galleria sott'acqua |

## 3. Interventi, in ordine d'importanza

### 1. La canzone la porta dove l'acqua arriva (regola, enigma, test) · L
- **Cosa vivi.** Colpisci il pulsante: è lo stesso della vasca in sala, grande il triplo. Il nastro prende velocità, le otto lampadine si accendono, la sigla parte. Sotto il pelo il rosa si ferma, batte due volte, va. Dove trova una grata infila le dita fra le sbarre e ascolta da lì. Una lampadina muore ogni tre battiti. Nessuno ti ha detto niente e sai già tutto.
- **Come.** `scripts/show/rete_show.gd` (`ReteShow`, RefCounted puro: `passo(dt)`, `suona(cassa)`, `colpisci_disco()`, `strada()`), senza nodi. `vasca_show.gd` lo collega a `AcquaDiLei.percorri()` (`:610`) con `acque` = i volumi veri, così la luce non attraversa mai un muro. `cassa_show.gd` = `WaterButton` più `altoparlante.glb` (c'è, `assets/fiume_lento/`) più lampadine. Grata e disco: logica di `paratia_fiume.gd`, stesse strisce e stesso gong, così il giocatore li conosce. Tutto nel gruppo `persist`.
- **Costo** GPU nullo. **Rischio** 3. **Prova.** `test_rete_show.gd`: gli stati e le proprietà di 2.2, meno di 2 s; `test_show_vasca.gd` col giocatore vero (`camminatore.gd`): soluzione, C, B a grata chiusa, attesa sul bordo, **un acrobata** che corre, salta con la spinta e nuota, Continua a ogni checkpoint; nessun punto della strada di lei fuori dall'acqua o oltre una grata chiusa.
- **Tocca** niente di approvato, realizza la scelta del 24 dicembre. **Indietro:** `VascaShow.attiva = false` e dal magazzino si va dritti alla serranda come oggi. Aiuti a 75, 150 e 240 s: il faro indugia sul disco; cinque ditate turchesi; il bambino col cubo alza la grata.

### 2. La sala e lo specchio nero · XL
- **Cosa vivi.** Fra due teli c'è un varco. Dall'altra parte il buio è alto undici metri. L'acqua non si vede: si vede un soffitto capovolto, con le catene che oscillano tutte insieme, anche sotto.
- **Come.** `scenes/show/vasca_show.tscn`, costruita a pezzi e caricata nel thread dalle pozze in poi, mentre fiume e infermeria si scaricano. Vasca grande: `WaterBody` 18 × 26 con `planar_reflection_on_high = true`, nebbia spenta nel riflesso, `ripple_wave_speed` 1,6: con cella di 5 cm la scia si apre di 21°, quasi quella vera (19,5°); un impulso ogni 0,12 s sulla strada di lei. Materiali del gioco: piastrelle, cemento, grigliato; di nuovo solo i sedili anni '90, assi del palco, ottone.
- **Costo.** Tetto 13 ms all'alto (riflesso 2, nebbia 1,2, ombre 0,8), 900 mila triangoli con lei, **25 MB nel pacchetto**: l'exe è a 1,83 GB e sopra 1,95 la CI non lo pubblica. Medio: SSR al posto dello specchio; basso: cubemap. **Rischio** 4. **Prova.** `scatti_show.gd`, cartolina 1 in tre preset; posizionamento negli stati inizio, isola, palco, fine; test della memoria.

### 3. Lo spettacolo delle quattro (e insegna l'enigma) · L
- **Cosa vivi.** Sei secondi di buio con delle teste sedute davanti. *Clac*: un faro si scalda dal viola al bianco e cade dritto nell'acqua. La sigla parte **da C**, sopra l'isola; una cupola d'acqua si alza, prima i capelli, poi lei, di spalle, la campana fuori come una gonna di vetro. Si gira sul battere, saluta le file: è **il gesto dello spot**. Riverenza, la campana sollevata fra due dita. La musica salta **a B**: la luce si ferma alle sbarre, le accarezza. Salta **ad A**: lei posa i due canotti ai loro anelli, sparisce sotto il grigliato, e per dieci secondi la vasca è vuota, con la strada fatta. Il nastro si strappa una nota prima della fine. Lei riemerge al centro, a braccia aperte. Tre secondi. Da destra, nel buio, due manine battono; poi cinque paia. La campana le si illumina tutta. Poi cerca la canzone, dà due colpetti all'acqua, si riprende i canotti e ricomincia a cullare.
- **Come.** `tools/blender/medusa_show.py` sulla macchina di `medusa_spot.py` (le due zampe sempre incrociate sul petto): `entra` 3,2 s, `riverenza` 2,6, `giravolta` 3, `aspetta_applauso`, `ascolta`, `dirige`, `culla`, `abbraccia`, `mento`, `applaude`, in `medusa_show.res`. Il tutù senza toccare `medusa.glb`: `campana_schiaccia` a 0,6 la allarga fino alle dita. Il salto è `TuffoLei` più `SchizzoTuffo`. `regia_show.gd` legge `show_scaletta.json`, tempi in battiti. Le due figure di mezzo le sceglie il regista fra quattro.
- La si può interrompere: un getto o il bordo a meno di 6 m, e lei si volta. Mentre suona A no: chi ha capito corre, e passa. Dopo una morte non si rivede. **Costo** 0,2 ms. **Rischio** 3. **Prova.** Foglio di 8 fotogrammi dalla tribuna; il busto mai scoperto in nessuno. **Indietro:** `spettacolo = false`.

### 4. Rimette a posto, e non ti guarda · L
- **Cosa vivi.** Al bordo i canotti non ci sono. Li ha lei, uno per lato dell'isola, e li dondola piano a tempo di ninna nanna; in mezzo c'è un piedistallo vuoto. Suoni C: lei balla, le culle restano sue. Suoni A. Si ferma, spinge il primo verso il suo anello, poi il secondo, un colpetto a testa. Poi si stende sul dorso e passa **sotto il grigliato, a novanta centimetri dalle tue scarpe**: capelli, occhio, mani, tutta. Nel labirinto dei cieli ti fissava. Qui non ti vede nemmeno. È così che impari che la musica vale più di te. Nel canotto 1, sotto i tuoi piedi, c'è un giubbotto da bambino, allacciato.
- **Come.** Gommoni da `sala_sottomarino.gd:3306` (corpo, collisione, corde, dondolio), con due pose, «all'anello» e «in culla» (±5,2; 0,4), e una scivolata di 4 s che gira attorno all'isola. Tre tentacoli avvolti: nastri con `medusa_tentacoli.tres` e un parametro che li srotola. Clip `supina` in comune col fiume; sopra di te rallenta a 1,2 m/s per 2 s. `MorbidezzaLei.aggiungi_mobile()` per la gomma.
- **Costo** 0,1 ms. **Rischio** 3 (tentacoli nella gomma). **Prova.** Scatto guardando in giù dal grigliato; test: con lei in vasca nessun salto riesce, di passo, di corsa, con la spinta, né finendo a nuoto.

### 5. Abbraccia troppo forte (l'isola) · L
- **Cosa vivi.** Giri l'argano, tre secondi. Una catena corre a scatti sul soffitto, verso il palco. A sinistra lei stacca A dal palo, se lo stringe al petto, il cavo salta, vanno sotto insieme. La sigla continua **sott'acqua**: ti passa accanto, fa due giri attorno all'isola, si affoga. Risale coi canotti 1 e 2, uno per braccio. Ci posa la guancia. Stringe. La gomma stride, sale, sale. **BANG.** Un secondo e mezzo di orecchie che fischiano; l'altro le scappa e si sgonfia via sull'acqua. Lei tiene su la pelle gialla, prova a farla stare in piedi, la posa e la liscia. Poi va a prendere gli ultimi due, **stavolta con la punta delle dita**, e te li mette ai lati. L'ultimo strattone della catena: il sipario d'acqua si apre dal centro, il fruscio che c'era sempre smette. Lei posa il mento sulle mani e ti guarda. Adesso in mezzo ci sei tu.
- **Sul piedistallo non ti tocca**: è un palco, e lei il palco lo rispetta. Lì pensi quanto vuoi, al centro del suo faro, al suo posto. Dopo 20 s batte le mani due volte, piano. Se suoni C ti balla intorno: un carillon, e la figurina ferma nel mezzo sei tu.
- **Come.** `BoneAttachment3D` sulla mano; `AudioStreamPlayer3D` figlio della cassa col passa-basso sott'acqua (c'è in `audio.gd`); canotto sgonfio con un parametro nel vertex shader; posa da `affacciata`, su un anello basso 3 cm sopra il pelo, solo dal lato del palco, così l'acqua copre il busto come in sala. **Ordine obbligato:** il sipario finisce di aprirsi solo quando lei ha ripreso i canotti 3 e 4, e finché ha la canzone in braccio le altre casse non la chiamano; se no chi corre subito salta mezzo enigma. Persi 1 e 2, indietro non si torna.
- **Rischio** 2. **Prova.** Foglio di 6 fotogrammi; test: sulla cima 60 s, zero prese. «Riduci lampi» e volume del botto rispettati.

### 6. Luci di scena vere · L
- **Cosa vivi.** Un fascio bianco che pesa, con la polvere dentro, e lei per la prima volta coi suoi colori. Quando il faro la perde, hai paura.
- **Come.** `seguipersona.gd`: `SpotLight3D` in cabina (2,4; 7; 24), 4-7°, portata 48, ombre accese (`light_projector` funziona solo così), sagoma d'iride 512; insegue con 0,35 s di ritardo. Lo muove il **bambino col cubo**, sagoma nera dietro la lente: è il suo aiuto, la luce ti dice sempre dov'è lei. Con lei nel fascio la sua lampada scende da 6 a 1,2. Ribalta: una `AreaLight3D` di 10 m (come in `neon.gd:154`) dietro 15 conchiglie calde. Dodici fari colorati in un MultiMesh, solo quattro luci vere senza ombre; coni con `fascio_luce.gdshader`. `sipario_acqua.gdshader`: velo 12 × 5,6 m da `water_flow`, con l'apertura dal centro: butta in acqua chi ci salta dentro, e ai lati due quinte dipinte chiudono fino al muro.
- **Costo** 2 ms. **Rischio** 2. **Prova.** Lei nello stesso posto col faro e senza: tinta della pelle fra 215° e 250°; cono leggibile al preset basso. **Indietro:** nodo a parte.

### 7. Settantasette bambini di cartone · M
- **Cosa vivi.** Le teste davanti a te sono sagome dipinte a pastello, col cappellino di carta, le scarpe vere allineate sotto. Guardano il palco. In prima fila un posto è vuoto. Quattro, con la testa di gommapiuma di una mascotte, dondolano a tempo con la sigla: quelle non sono di cartone (`bambini_squalo`). Dall'isola ti volti: guardano **te**. Ti rivolti un attimo dopo: la prima fila è in piedi sul bordo dell'acqua.
- **Come.** `pubblico_cartone.gd`: un MultiMesh, 8 figure per 3 età dalla catena di `assets_src/sagome_club/` (niente disegni IA), un atlante 2048. Si girano solo fuori vista da 0,5 s, col `vista.gd` comune del regista. Sei sedili ribaltabili tornano su da soli quando li guardi: qualcuno era seduto.
- **Costo** 2 chiamate, 5 MB. **Rischio** 1. **Prova.** Test: nessuna rotazione dentro l'inquadratura; due scatti dall'isola. **Indietro:** `si_girano = false`.

### 8. La spina, e la tua ombra sul soffitto · M
- **Cosa vivi.** Atterri sull'ultimo canotto. *Clac.* La musica cala e muore, il faro si spegne. Zoccoletti di corsa in cabina, una risatina. Un secondo e sei decimi: solo la luce calda della botola. Poi il faro si riaccende **su di te**, e sul fondale c'è la tua ombra, da sola. Dopo il teatrino ne aspetti un'altra accanto. Non arriva. La tua invece scivola in su, sale sul soffitto, enorme, col cerchio del gommone intorno: la luce adesso viene **da sotto**.
- **Se l'avevi chiusa in B** l'ombra resta dov'è, e a sinistra le sbarre cominciano a suonare. Dodici secondi. Poi un braccio fuori, il palmo in su.
- **Come.** Una volta sola, quando tocchi il canotto 4, o il palco se l'hai saltato con la spinta. Ombra del giocatore: una mesh `SHADOWS_ONLY` con zaino e lancia, accesa solo qui. La sua lampada con le ombre sotto il gommone. **(P)** Con la grata aperta chi atterra e si blocca ha ancora 7 s per saltare; con la grata chiusa 19. **Rischio** 2. **Prova.** Il test conta le due finestre; scatto al soffitto. **Tocca** «l'agnellino si sente soltanto»: resta così, più un riflesso rosa sul vetro della cabina. **Indietro:** `spina = false`.

### 9. Finisce lo spettacolo: l'applauso e la galleria · L
- **Cosa vivi.** Dopo l'ultima nota (sezione 4) lei fa la riverenza più profonda, al pubblico. Le luci muoiono una per battito, dalla tribuna verso di te: *clac*, *clac*. Resta lei. Si volta, unisce le mani, e **applaude te**. Lenta, bagnata, l'occhio a mezzaluna. Nelle pozze applaudiva i tuoi sbagli. Questa volta è vero. Scendi, la botola cala, e sopra la lamiera continua: *ciac, ciac*.
- Sotto, una galleria di 26 m corre lungo la vasca, con quattro finestre sott'acqua. I fari che si spengono sono colonne che muoiono nel verde. Lei nuota accanto a te, al tuo passo. Sul fondo c'è **un nido**: una trentina di altoparlanti presi a tutta la nave, in fila per grandezza, coi fili pettinati. Ecco perché qui non suona più niente. All'ultimo vetro posa il palmo e canta la fine della sigla. Giusta.
- **Come.** Vista da dietro il vetro: uno shader che assorbe con la profondità, sulla vasca vera; `altoparlante.glb` in MultiMesh. **Costo** 1 ms. **Rischio** 3. **Prova.** Cartolina 3; test: usciti dalla botola lei non prende più. **Indietro:** la galleria senza finestre.

### 10. Morire in scena · M
- **La presa, «il bis».** Ti solleva nel cono di luce e ti gira verso la platea, come si presenta un ospite. Settantasette facce, tutte per te. La guancia fredda contro la tua, mezzo schermo d'occhio. Stringe. E senti **stridere la gomma**: è lo stesso suono del canotto, e tu sai come finisce. Nero un attimo prima. 3,4 s la prima volta, 1,1 poi. Niente fauce, niente sangue: qui il viso non si strappa, ti ama e basta.
- **Se cadi:** a galla, 2 m/s; in 0,8 s risali sui canotti, dalla scaletta del bordo o da quella dietro l'isola, mai al palco. Se lei è fuori hai tempo; se è in vasca la vedi salire dal fondo in 3 s e c'è il viso sott'acqua (la morte approvata il 24 dicembre). Salto lungo più nuoto ne chiede 3,8 **(P)**.
- **Checkpoint:** tribuna, bordo, isola (dopo l'argano), palco. Si perde al massimo un minuto, mai lo spettacolo. **Come.** Un ramo in `death_sequence.gd` accanto a `camera_morte`. **Rischio** 2. **Prova.** Foglio a 0,5 1,2 2,2 3,2 s; il centro dell'inquadratura resta sulla platea fra 1 e 2 s. **Tocca** l'urlo a tutto volume, solo in questa zona.

### 11. La canzone senza fine, in tre voci · M
- **Cosa vivi.** C, sull'isola, è il carillon coi denti rotti; A la banda di bordo, B l'organetto: a occhi chiusi sai dove sta. La frase si ferma sempre sospesa. Lei ci canta sopra e chiude mezzo tono troppo alta. Per due ore la tua testa vuole quell'ultima nota.
- **Come.** Tre file da 17,5 s con gli strumenti che ci sono già in `genera_musica.py`, cadenza tolta; `genera_canto_sigla.py` per la frase di lei. **In tutto il gioco** la sigla non si chiude mai prima di qui: basta tagliare la cadenza nel giro del menu, perché spot e versione rovinata sono già così. Dopo lo show lei la canta giusta: nelle condotte e nel tunnel ti insegue **con la nota che le hai insegnato tu**. **Costo** 1 MB. **Rischio** 1. **Prova.** Un test sull'ultima nota di ogni file prima e dopo lo show.

**Ordine.** (a) `ReteShow` col suo test, niente grafica. (b) Sala grigia col giocatore vero: salti, getti, rete, acrobata, spina, `test_show_vasca` verde. (c) In parallelo le clip di lei e i tre suoni. (d) Specchio, faro, cartolina 1: se quella non stupisce ci si ferma lì e si rifà. (e) Le scene 4, 5, 8, l'ultima nota, 9. (f) Cartone, arredo, morti. (g) Partenza F9 «Vasca dello show», posizionamento, collaudo.
**Se si deve tagliare**, in quest'ordine: la prima fila in piedi, le finestre della galleria (resta il corridoio), i dodici fari colorati. Mai lo specchio, le due culle, l'ultima nota.

## 4. L'idea che nessuno si aspetta: l'ultima nota la suoni tu

Sei sul palco: vedi quello che lei vede ogni giorno. Il faro negli occhi, file di teste nere. Appese al proscenio cinque campane tubolari d'ottone, sol, si, **do**, re, mi. Quattro lucide. Quella di mezzo, la più grande, ha la polvere e un cappellino di carta infilato sopra; dal suo gancio parte un cavo che scende fino al fermo della botola. Ogni sera, all'ultima nota, la botola si apriva e la bambola usciva di scena. Il nastro si è fermato una nota prima. La botola non si è più aperta.

Il nastro è morto, la spina è staccata. Lei affiora dal pozzo, solo la testa. Canta due note e indica due campane. **Le colpisci col getto.** L'ottone suona, lei trema di gioia, sale coi gomiti. Altre due: il busto. Altre due: è a un metro e mezzo dalla tua faccia, e tu devi continuare a sparare **accanto al suo occhio**. Ogni nota giusta la avvicina; ogni silenzio la sveglia: 8 s senza suonare, il canto si spegne, e l'avviso è quello di sempre. Poi arriva alla fine. Canta, sbaglia. Il dito resta a mezz'aria, fra la terza e la quarta campana, dove non c'è niente. Riprova. Sbaglia. Guarda te.

Ne è rimasta una che nessuno ha toccato. Spari sopra la sua testa. **Do.** Il cappellino vola via. Silenzio. E lei la ripete, giusta, per la prima volta. Il cavo scatta, la botola si apre, tutta la sala risuona. Hai finito lo spettacolo.

- **Non è copiare un disegno né un gioco d'orecchio.** Si risolve in tre modi: a orecchio, perché la canzone la sai da due ore; a occhio, perché è l'unica impolverata; con la testa, seguendo il cavo. Se sbagli lei fa una smorfia e ripete la coppia.
- **Chi va dritto alla campana di mezzo** apre lo stesso la botola: lei resta col numero a metà e urla, senza applauso. È la strada di chi sa.
- **Come.** `campane_show.gd`: cinque `WaterHitbox`, sequenza mi re, re si, sol si, do: sono proprio le note che lo spot taglia; suoni dal `resonator_bank` di `lib_audio.py`. Quattro altezze di lei nel pozzo (testa, gomiti, busto, incombe), clip `dirige` col braccio puntato in IK (c'è in `tuffo_lei.gd`). Getto in faccia per sbaglio: respinta e si riprende dalla coppia. **Taglia** L. **Costo** quasi nullo. **Rischio** 3: deve leggersi al primo sguardo.
- **Prova.** Il test suona giusto, sbaglia, tace per 9 s, va dritto al do; dal posto `q` il getto passa ad almeno 40 cm dalla cima della testa di lei; tre persone che non hanno letto niente ci arrivano entro 90 s. **Indietro:** un secondo argano al posto delle campane (il «secondo tempo» approvato resta).

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Sedile ribaltabile, faro teatrale, seguipersona, argano, conchiglia della ribalta, sostegno delle campane | Meshy o Blender, al più 8 mila triangoli l'uno |
| Cinque campane tubolari, canotto sgonfio, catena, cavo con pulegge | Blender e codice |
| 8 bambini di cartone per 3 età, cappellini, foglio del cubo (omino sul gommone, medusa lontana che ascolta un altoparlante) | `assets_src/sagome_club/`, `scarabocchi/pastello.py` |
| Fondale: la nave allegra su lenzuola cucite | catena di `assets_src/stendardi/` |
| Assi del palco, ottone, plastica sbiadita | ambientCG, Poly Haven, 1024 |
| 10 clip di lei; tentacoli avvolti; ombra del giocatore | `tools/blender/medusa_show.py`, codice |
| Suoni: sigla in tre voci, frase di lei, 5 campane, applauso piccolo e bagnato, gomma che stride e scoppia, relè, nastro che si strappa | `assets_src/audio/`, più Kenney CC0 |
| **Riuso:** altoparlante, gommoni e corde, disco e gong, grata, `TuffoLei`, `SchizzoTuffo`, `MorbidezzaLei`, scarpe e giubbotti del fiume | già nel progetto |

## 6. Cosa mi serve dagli altri

- **Parte 1 (teatrino)**: finite sul palco dietro il telo; l'uscita dà sulla mia tribuna. Le due ombre restano vostre: io uso l'attesa che lasciano.
- **racconto**: conferma che lo spettacolo si è fermato quella notte a una nota dalla fine; Polaroid in prima fila per chi si siede al posto vuoto e guarda tutto il numero (vista dal palco, otto bambini veri che applaudono). **menu**, **apertura**: sigla mai chiusa; il saluto della VHS ben visibile, qui si paga.
- **audio**: una nota sbagliata sola per tutto il gioco (io propongo il do finale, mezzo tono sopra); `Audio.silenzio()`; sigla che vince sul canto. **jilly_corpo**: riverenza e mani che reggono il primo piano; se le date una gorgiera di scena, meglio. **jilly_mente**: la sigla come richiamo massimo, sopra rumore e lanterna.
- **meccaniche**: le casse dello show suonano 17,5 s senza riposo, non 8 come le altre esche (in 8 s lei non arriva nemmeno ad A: ce ne mette 11,6); il salto più lungo, con la lancia nuova, resti sotto 10,5 m, o ditemelo e allungo la vasca; stare a galla e risalire (oggi manca); `RispostaBersaglio` sulle campane. **mani**: argano, risalita dai canotti e dalle scalette ma niente appiglio su isola e palco, la mano sugli occhi quando il faro ti abbaglia. **post_camera**: abbaglio, orecchie che fischiano.
- **acqua**: la tabella tenga **le 12 masse più vicine**, non le prime 12 registrate (`water_manager.gd:158`): sala, tecnici e interni ne occupano già 7. **luce**: fari esclusi dal 40% delle luci bianche. **atmosfera**: rollio unico, foschia 0,028. **materiali**: ottone, plastica, cartone bagnato.
- **bambini_squalo**: sagoma del cubo in cabina, zoccoletti, risatina, le quattro teste che dondolano (qui tutti fuori dal gruppo `bambini`, se no lei non viene). **regista**: modo COPIONE per le scene scritte, due figure su quattro, nessun evento suo qui. **interfaccia**: nessuna scritta; il disegnino «siediti».
- **zone**: conferma del posto e della parete di scatoloni. **tecnica**: ordini dei checkpoint per dieci (14, 15 e 16 sono pieni), caricamento a richiesta, shader nuovi nel riscaldamento, F9.

## 7. Trappole

1. **Mai la camera bloccata.** Lo spettacolo si guarda perché è bello. Chi se ne va, passa.
2. **Lei non si teletrasporta.** La luce fa tutta la strada, sempre. Se una volta sola compare senza essere arrivata, l'enigma è morto.
3. Le sagome dei bambini **fuori dal gruppo `bambini`**: con un bambino in vista lei non viene (`acqua_di_lei.gd:315`) e la zona si ferma.
4. `VarianteLuci` porta al 40% ogni luce poco satura: i fari stanno sotto un nodo col nome `jilly_luci`, che è fra gli esclusi (`luci_bianche.gd:35`).
5. Un solo faro con ombre, più la lampada di lei: non dodici. Il disegno di `light_projector` si vede sulle superfici; nella nebbia va dato per assente (il fascio lo fa il cono): uno scatto prima di contarci.
6. Il MultiMesh del pubblico lascia il meta `trasformazioni`, se no il controllo di posizionamento non lo vede. Il telo d'ingresso ha un varco di 1,2 m: niente davanti alla faccia.
7. La riflessione planare prende il **primo** `WorldEnvironment` che trova (`water_planar_reflection.gd:52`), cioè quello della sala: va passato quello della zona.
8. La riverenza è un inchino da bambola, non una posa: busto coperto, inquadratura larga, mai dal basso.
9. La sigla non va in ciclo: 17,5 s a richiesta, poi silenzio. L'autore ha già bocciato le musichette che girano.
10. Un botto solo in tutta la zona, il canotto. Se ne aggiungiamo un altro perde senso quello, e la morte.
11. **La spinta del getto porta un salto di corsa a 9 m**, 10,3 nel caso peggiore (`water_pack.gd:493`; calcolato con la fisica del codice). Ogni vuoto che non si deve passare si misura con quella, qui e nelle altre zone.
12. Non spiegare: né perché il cartone si gira, né chi ha cucito il fondale, né che cosa canta.
