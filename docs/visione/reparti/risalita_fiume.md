# Risalita, fiume lento con lo squalo, «i disegni falsi» (reparto `risalita_fiume`)

Base: 0.6.1. Coordinate **locali del nodo `Fiume`** (testa di `scripts/risalita/fiume_gioco.gd`): x est, z sud, banchina 0, pelo −0,22, fondo −0,9. Nel mondo: (−35 − z, −5,4, 92 + x). Taglie in giorni-squadra: S 1-2, M 3-5, L 6-9, XL 10+. I costi GPU sono stime da misurare su una scheda vera.

## 1. Diagnosi

1. **Non è buio: è spento.** Misura sul giro in ciambella (`docs/collaudo/riga_fiume/sette_tratti.jpg`, 66 inquadrature ogni 12 m, le «dopo»): l'81% dei pixel sta sotto 10/255, 39 inquadrature su 66 sono nere per più dell'80%, luminanza media 5,9/255. Nella 0.6.1 è lo stesso: 14 dei primi 18 riquadri di `fasce/risalita_00-02.jpg` superano l'80% di nero. Le 16 lampade a gabbia dell'anello, al 20% (`LAMPADE_TONDE`, r. 64), costano e non illuminano.
2. **Sei in piedi su un salvagente.** `FiumeLento.sali()` spegne la fisica del giocatore (`fiume_lento.gd` r. 152) e lo incolla 5 cm sopra la ciambella (r. 259): gli occhi restano a 1,6 m, cioè 1,53 m sull'acqua. Niente gambe, niente peso, niente rollio: una telecamera su un binario.
3. **L'acqua non riflette niente.** `water_flow.gdshader` r. 96 scrive `RADIANCE` con un colore fisso (0,02): il fiume è una lastra nera con le scintille. Nella proposta approvata (`fiume_A_bivio.jpg`) era il pezzo più bello.
4. **Lo squalo è una bocca in un foglio strappato** (`docs/proposte/storia_fiume/squalo_fermo/scia_rotta/fermo_buio_attacco_3m.jpg`): visto dall'alto è alto mezzo metro, e la schiuma `unshaded` a luce fissa nel nero sembra cartoncino. Arriva sempre da dietro mentre si guarda avanti, tre volte uguali per giro (`squalo_fiume.gd` r. 68).
5. **Il viaggio dura 64 secondi e non racconta niente**: 140 m di un solo pannello di roccia ripetuto 282 volte (167 + 115 doppi, log della CI). Chi sbaglia rivede lo stesso nero.
6. **Si paga quello che non si vede**: 282 × 40.040 = 11,3 milioni di triangoli di roccia. E lo spazio c'è già, vuoto: tre angoli del capannone profondi 7-14 m dietro la sponda di fuori e, a ovest del muro dell'approdo, due ali da 10,35 × 23 m dietro le pile. **Tutto quello che segue sta dentro le mura di oggi**: infermeria e pozze non si spostano.
7. **I corridoi sono rosso e basta** (`g001`-`g004`): un solo colore, fermo, senza un punto dove guardare.
8. **Da tenere**: la ciambella verde in fondo alla fila di scatole colorate (l'immagine più bella della zona), i dischi col gong, le chiuse, i cartelli verdi, i sei bambini del disegno finale DZ.

## 2. La visione

Una giostra per bambini che ha continuato a girare. I sei che sono cresciuti qui l'hanno rifatta a modo loro, coi giubbotti dei naufraghi e i secchielli da spiaggia, e raccontano la loro giornata: la colazione, il bagnetto, la festa, la nanna. Ogni scena ha sette posti. Il settimo è da adulto, ed è vuoto. Tu passi seduto, a pelo d'acqua, dietro una lucina che corre avanti nel buio, e a ogni curva capisci un po' meglio che non stai scappando: ti stanno portando a letto. Poi la corrente si ferma, l'acqua diventa uno specchio pieno di stelle, sotto di te si accende il rosa. E l'unica cosa giusta da fare è chiudere gli occhi e non muoverti.

**Sui pilastri.** Li seguo, con due correzioni. (a) Manca il **verde fosforo = la via di casa**: ciambella, cartelli d'uscita e nastro della scala sono già verdi, va messo nella lingua dei colori. (b) **Il giallo caldo = riparo** diventa forte se una volta sola tradisce: qui, alla Festa.

## 3. Interventi, in ordine d'importanza

### 3.0 Il giro al secondo (giusto, prima volta: 2:54 invece di 1:04; con gli errori 6-8 minuti)

| Tempo | Dove (tratto, m) | Cosa vedi | Cosa senti | L'acqua | Paura |
|---|---|---|---|---|---|
| 0:00 | imbarco | ti cali; in cabina si accende una lampadina e la leva si abbassa da sola, tirata da un filo che sale nel buio | clac di relè, catena che affonda | ferma, poi tira | 1 |
| 0:05 | Imbarco 0-24 | il verde della ciambella; la **lucina** corre avanti sul filo e sparisce dietro la curva | tic tic tic, gocce, la nave | corrente 1,4-2 m/s | 2 |
| 0:24 | **Colazione** 31-39, ferma 8 s | un sole di cartone sale tirato da un filo; sei pupazzi girano la testa insieme; la settima tazza fuma | clac, legno che cigola, carillon | specchia l'ambra | 2 |
| 0:38 | disco 1, bivio 1 | la chiusa si alza | gong, applauso registrato dagli altoparlanti | | 1 |
| 0:46 | Giusto1 0-14 | i fari sotto il pelo si **spengono uno dopo l'altro, da dietro verso di te**; poi sotto di te; poi davanti; dietro si riaccendono | niente: è il primo silenzio vero | ti alza di 6 cm e ti posa | 4 |
| 0:54 | **Bagnetto** 14-22, ferma 10 s | a sinistra la Jilly d'ombrelli versa acqua in testa a un pupazzo; l'orizzonte si piega a destra: **una mano è salita sul bordo** | annaffiatoio, poi unghie sul vinile | trabocca dal lato basso | 5 |
| 1:10 | disco 2, già giusto | niente da colpire: chi spara per abitudine sbaglia | applauso | | 1 |
| 1:18 | Giusto2 0-15 | la lucina corre **all'indietro**, verso di te: è alle spalle | il gonfiarsi dell'onda | una gobba, senza schiuma | 5 |
| 1:26 | **Festa** 15-22, ferma 9 s | sette cappellini in controluce, uno troppo in alto; clac, buio; clac, sei; il settimo galleggia verso di te | carillon che si ferma, una goccia | | 4 |
| 1:41 | disco 3 (dietro la colonna, a destra), 22-38 | la lucina va avanti e per un lampo illumina **lui, in piedi in mezzo al canale**; tre volte, più vicino | i tic che si fermano a metà | si apre intorno alle sue ginocchia | 5 |
| 1:48 | bivio 3 | la chiusa gli cade davanti alla faccia; quattro unghie sul bordo; tu giri a sinistra | schianto, due colpi, poi una sola coppia di mani bagnate applaude nel buio | onda in faccia | 5 |
| 1:54 | **Galleria** 7-24 | luce nera, stelle fosforescenti sul soffitto; sei letti, sei secchielli con gli occhi chiusi | ninna nanna di carillon che si scarica | sempre più lenta | 2 |
| 2:11 | Galleria 24, ferma 22 s | sopra e sotto solo stelle; poi il rosa (capitolo 4) | la corrente si ferma, lei canta | specchio | 5 |
| 2:33 | Galleria 24-51 | l'altra fiancata dei letti: qualcuno ha girato i secchielli, i sei hanno gli **occhi aperti**. Facevano finta anche loro. In fondo la lampada calda dell'approdo | gocce, la nave che geme | riparte | 3 |

### 1. Seduto, non in piedi · M
- **Cosa vivi.** E: in 1,8 s ti cali, il vinile stride, la ciambella affonda di 5 cm e pende dalla tua parte. Gli occhi scendono a 75 cm dall'acqua: le rocce diventano alte, le banchine ti arrivano al petto, fra gli stivali c'è il pelo nero. Da qui in poi ogni onda e ogni peso li leggi nell'orizzonte.
- **Come.** `Player.siedi(occhi, secondi)` e `alzati()` in `player.gd` (oggi `_eye_height` cambia solo con la fisica accesa, r. 836); occhi a 0,82 dal nodo. In `FiumeLento` un'inclinazione a molla (rigidezza 14, smorzamento 5): rinculo 1,5°, onda 4°, mano 9°, culla ±4° a 0,35 Hz. Alla camera solo rollio (sommato a `_roll` in `_update_head`, r. 403) e spostamento; il beccheggio lo mostrano ciambella e gambe, se no il mirino si stacca dal getto. Gambe e mano sulla maniglia figlie di `Ciambella`. La corrente ha un profilo: `velocita_corrente(s)` e le **fermate di scena** (una catena coi galleggianti a pelo d'acqua che ti trattiene e poi affonda).
- **Costo.** GPU quasi zero, 25 mila triangoli di gambe. **Rischio** 2: nausea; con «oscillazione della camera» spenta il rollio scende al 25%.
- **Prova.** `test_seduto.gd`: occhi a 0,75 ± 0,03 m dal pelo per tutto il giro, rollio mai oltre 10°, di nuovo 1,6 m all'approdo; scatto guardando in giù. **Tocca** i 2,2 m/s fissi del 18 ottobre. **Indietro:** `seduto = false`, profilo costante.

### 2. La lucina che corre (la luce del fiume) · M
- **Cosa vivi.** Una fila di lampadine da festa segue il canale. Se ne accende una alla volta: un punto caldo parte dalla ciambella, corre avanti a 9 m/s lungo la roccia, tira fuori dal nero una scimmia, un totem, un remo, e si spegne in fondo. Tic tic tic. È il tuo respiro. Impari tre cose senza che nessuno le dica: avanti = si va di qua (corre nel ramo dove porta adesso la corrente, giusto o sbagliato); **all'indietro = girati**; si ferma a metà = lì c'è qualcosa.
- **Come.** `filo_lampadine.gd`: MultiMesh di circa 300 lampadine (una ogni 0,6 m, sulla sponda di fuori, a 2,4 m dalla banchina), posizione sul filo in `INSTANCE_CUSTOM`, shader `lucina.gdshader` con `testa` e coda di 1,2 m; tre `OmniLight3D` che la seguono (energia 1,4, raggio 6,5 m, ombra su una sola, dal preset medio). Al bivio 3 il cartello verde si spegne con la lucina e si riaccende al gong. Via la luce alle lampade a gabbia dell'anello: il modello resta, spento. I fari sott'acqua (`_faro_subacqueo`, r. 1072) diventano la base: bianco latte sporco, energia 2,2, raggio 5, disco acceso. **Settori**: sui binari si sa sempre dove sei, quindi si disegna solo quello che sta entro 70° davanti e dietro (lungo la curva la vista arriva a 68°); conche e tetto sempre. Rocce: tre pannelli diversi da 5 mila triangoli col rilievo cotto nella normale, da 11,3 a 1,4 milioni.
- **Costo.** Al massimo 14 luci per settore contro la sessantina di oggi: si guadagna. **Rischio** 2.
- **Prova.** Le 66 inquadrature rifatte (`scatti_riga_fiume.gd`): nero fra 35 e 65%, mai oltre 80; `test_settori_fiume.gd`: nessun settore cambia dentro l'inquadratura. **Tocca** «niente luci nuove» (23 ottobre) e «lampade al 20%» (31 ottobre). **Indietro:** `LUCI_GIOSTRA = false`.

### 3. L'acqua che si legge · L (col reparto acqua)
- **Cosa vivi.** Quattro stati, sempre quelli. **Corrente**: scorre e riflette rocce e lampade. **Gonfia**: una gobba liscia di 9 cm che viene verso di te, senza schiuma: è lui. **Occhi che si chiudono**: i fari sommersi si spengono in fila: è lui, sotto. **Specchio**: le onde muoiono in 2 s, il pelo diventa vetro: è lei.
- **Come.** `acqua_fiume.gdshader`, da `water_flow`: riflessi con la marcia già scritta in `water_surface.gdshader`, spostata in un `.gdshaderinc` (8-20 passi) al posto del colore fisso; `corpi[4]` (posizione, raggio, forza) per gobba e scia a V calcolate, con lo spostamento dei vertici; `calma` 0-1; `rosa` con `water_glow_inscatter`. Nastro suddiviso: 8 di traverso, uno ogni 0,25 m (15 mila triangoli). Le stelle della Galleria si riflettono **per calcolo**: raggio riflesso, piano del soffitto, stessa texture della mappa di stelle: specchio perfetto anche al preset basso, senza rendere due volte la scena.
- **Costo.** 0,8-1,2 ms all'alto, 0,3 al basso (solo stelle calcolate e colore di riserva). **Rischio** 3. **Prova.** Quattro scatti, uno per stato; test: cambiando velocità la fase non salta. **Tocca** poco: la proposta A approvata rifletteva più di oggi. **Indietro:** il vecchio `acqua_fiume.tres` resta.

### 4. I sette posti (tre teatrini) · XL (cominciare dalla Festa)
- **Cosa vivi.** Clac. Si accendono le luci di ribalta (barattoli con la lampadina), i fili si tendono, la scena parte. I sei sono giubbotti di salvataggio da bambino imbottiti, su un manico di scopa, con un **secchiello da spiaggia capovolto per testa**, il manico sotto il mento e il viso a pastello: occhi aperti da un lato, chiusi dall'altro. Sono i sei del foglio DZ, ognuno del suo colore: rosso, verde, viola, blu, uno bianco con due orecchie di spugna, uno turchese che al posto del secchiello ha una scatola. Il settimo secchio è di zinco, da adulto, e non ha ancora la faccia. *Colazione*: tavola bassa, la scimmia di vetroresina col grembiule che annuisce, sei tazze; la settima, davanti alla sedia grande vuota, **fuma**. *Bagnetto*: Jilly fatta dai bambini, cupola d'ombrello trasparente, tentacoli di tubi di gomma rosa, un occhio di pallone; versa acqua sulla testa di un pupazzo, tre colpetti, poi gli tira su l'asciugamano: è il gesto che lei farà a te. *Festa*: solo sagome nere col cappellino su una pedana che gira; il carillon si ferma, si fermano. Chi alza gli occhi una volta vede da dove vengono i fili: due stivaletti che dondolano da una trave.
- **Come.** Angoli a 33-51°, 124-142°, 215-233°, proscenio largo circa 8 m. `ScenaGiostra` (`scripts/risalita/scena_giostra.gd`): `s_da`, `s_ferma`, `durata`, `variante(giri)`; un GLB per scena (70 mila triangoli, un atlante 2048) coi perni mossi da codice; 4-5 luci, una con ombra; relè in anticipo di 6 m. Teste da `secchiello.glb`, che c'è già; visi col pastello del gioco (`assets_src/scarabocchi/pastello.py`), niente immagini IA.
- **Costo.** 1,5 ms solo nel settore acceso, 60 MB in tutto, liberati passata la chiusa del bivio 3 (da lì non si torna). **Rischio** 3: il cappellino sullo squalo fa ridere se si illumina: **solo controluce**. **Prova.** Scatto dalla fermata per scena e per giro; conteggio delle sagome (7, poi 6). **Tocca** l'aspetto A «giungla finta»: resta sotto, i bambini l'hanno rivestita. **Indietro:** interruttore per scena, al suo posto torna la roccia.

### 5. Lo squalo arriva in quattro modi · L
- **Cosa vivi.** *Sotto*: passa e basta, è la presentazione. *La mano*: nessun ringhio, solo il peso; ti giri e quattro unghie sono sul bordo, a 40 cm dal tuo ginocchio. *Dietro*: lucina al contrario, gobba, bocca a 3 m. *Davanti*: in piedi, 1,5 m fuori dall'acqua, 80 cm sopra i tuoi occhi. Il getto è anche il motore: contro chi ti sta davanti freni (1,2 m/s), contro chi ti sta dietro scappi (3,2): c'è già (`spinta`, `fiume_lento.gd` r. 35), nessuno lo ha mai usato per fare paura. Se ti artiglia, la ciambella **perde aria**: fischia, si abbassa di 4 cm, hai l'acqua più vicina alla faccia. Due volte; alla terza morde. Resta la regola B: dopo due morsi urta soltanto.
- **Come.** `SqualoFiume` con `enum Arrivo {SOTTO, MANO, DIETRO, DAVANTI}`; al primo giro in quest'ordine, poi sceglie il regista. Eclissi: l'energia di ogni faro cala al 5% quando il suo metro dista meno di 0,8 m da lui: niente ombre vere, si prova coi numeri. Bersaglio `WaterHitbox` sulla mano. Via i baffi bianchi: la schiuma la fa lo shader, illuminata. Pose nuove: mano sul bordo, in piedi di spalle, in piedi di fronte, braccia aperte, unghie sulla chiusa.
- **Costo.** Quasi zero (il modello c'è, 75 mila triangoli). **Rischio** 3. **Prova.** `test_squalo_arrivi.gd`: tempi, mai due arrivi uguali di fila, si respinge con 0,5 s di getto reagendo in 0,6; scatti a 6, 3 e 1 m **dagli occhi da seduto**. **Tocca** pinna e scia chiara (17 dicembre) e il morso diretto (15 novembre: ora dopo due artigliate). **Indietro:** `arrivi = [DIETRO]`, `scia_vecchia`.

### 6. La paratia in faccia (bivio 3) · M
- **Cosa vivi.** Esci dalla Festa. Quando sei a 15 m dal bivio la lucina corre avanti, illumina una schiena alta in mezzo alla conca e muore. Riparte, sei a 10 m: adesso ti guarda. Riparte, sei a 6: è nella bocca del ramo destro, a braccia aperte, ed è lì che ti porta la corrente. Il disco è alle tue spalle. Sparare indietro gira la chiusa ma ti spinge verso di lui: 7,8 s diventano 4,9. Gong. Due metri e mezzo di lamiera cadono fra la sua faccia e la tua; tu pieghi a sinistra con le unghie che cercano sopra il bordo. Lo hai chiuso fuori tu.
- **Come.** Tre pose, spostate solo a lucina spenta (nessuna camminata da animare). Lui a 4,6 m dal centro della conca, 1,4 m oltre la chiusa. In `_aggiorna_chiuse` (r. 1596) la chiusa che scende va in caduta libera (0,7 s; oggi circa 1,7), schizzo, due colpi, quattro unghie sul bordo a 1,71 m. Se manchi il disco finisci da lui: mezzo secondo di getto e passi, ma nel ramo sbagliato.
- **Costo.** Zero. **Rischio** 2. **Prova.** Test al caso peggiore (3,2 m/s, disco preso all'ultimo metro): chiusa in fondo in 0,7 s, ciambella mai a meno di 2,5 m; foglio dei tre lampi. **Tocca** il tempo e il suono delle chiuse (4 novembre), solo per questa. **Indietro:** `squalo_al_bivio = false`.

### 7. Ogni giro è peggiore · S
- **Cosa vivi.** Sbagli, torni all'imbarco: non è lo stesso posto. Secondo giro: niente fermate; sulla settima sedia adesso è seduto un giubbotto da adulto, col secchio di zinco senza faccia. Terzo: il secchio ha due occhi, e i pupazzi sono in piedi sulla sponda, un metro più vicini. Quarto: le scene sono già accese quando arrivi e nessuno si gira: ti stanno già guardando.
- **Come.** `giri` esiste già; `variante(giri)` si applica a settore spento. Dopo un morso si riparte **dall'ultima scena passata**, non dall'imbarco (`_su_morso`, r. 401: `_ripresa_tratto`, `_ripresa_s`). **Costo.** Zero. **Rischio** 1. **Prova.** Scatti giri 0-3; test della ripresa. **Tocca** «si riparte dall'imbarco» (15 novembre). Nei rami sbagliati continua a non esserci niente. È l'unico ritorno sui propri passi del capitolo, già approvato: per questo non può mai essere uguale.

### 8. La Galleria della nanna · XL (canale L, scena con lei M: capitolo 4)
- **Cosa vivi.** Dopo lo schianto, un tunnel basso dipinto di blu. Clac: una lampada di Wood sfarfalla e si accendono, a onda, seicento stelline fosforescenti da cameretta. Su un'isola in mezzo, sei ciambelle col materasso, sei copertine, sei secchielli girati dal lato degli occhi chiusi. Il settimo letto è quello su cui sei seduto.
- **Come.** Il ramo d'uscita non arriva più dritto: varco nel muro x −30,5 allargato fino a z 2,1, corsia a sud (x −33,1), curva a z 22,9, corsia a nord (x −38,2), approdo in (−38,2, 4): 50,7 m invece di 9,4, solo punti nuovi in `percorsi()` e una striscia in `_tracciato()`. Volta a 3,4 m, mappa di stelle 2048 (la stessa per soffitto e acqua). Un foglio nuovo (`DisegnoBambino`) all'imbarco: l'omino sulla ciambella con gli occhi chiusi e la medusa che gli rimbocca la coperta.
- **Costo.** Settore chiuso, il più leggero del giro: 5 luci, 80 mila triangoli, 30 MB. **Rischio** 4: serve il lavoro di quattro reparti (acqua, Jilly, camera, audio) nello stesso momento. **Prova.** Scatto da sdraiato a metro 24; `lati_storti()` a 0; controllo di posizionamento. **Tocca** «niente segni fosforescenti nel fiume» (4 novembre) e il posto della Polaroid 16. **Indietro:** `percorsi()` con l'uscita vecchia.

### 9. La fila: «alto così» · M
- **Cosa vivi.** Le scatole restano, il buio resta. La lucina parte da te e corre 25 m fino al verde: ti invita. A metà, il cartonato di Jilly col braccio teso: «alto così per salire». Sul palo le tacche a pastello dei sei, anno dopo anno, ognuna con la sua faccina. Salgono, salgono. Poi si fermano tutte alla stessa altezza, una sopra l'altra, decine di volte, finché il cartone è bucato. Hanno smesso di crescere.
- **Come.** Un ramo del filo di lampadine; cartonato come `SagomeClub`; nella cabina (`tornello_imbarco`) un pupazzo col filo alla leva. **Costo.** Due luci in meno di oggi. **Rischio** 1. **Prova.** Gli stessi 15 punti di `foglio2_avanti.jpg`. **Tocca** «il corridoio resta più buio» (23 ottobre): resta buio, passa un punto di luce; e «niente sagoma di lei» (6 novembre, detto per le vasche). **Indietro:** nodi a parte, si spengono.

### 10. Il labirinto dei cieli dipinti (dove si è: «i disegni falsi») · L
- **Cosa vivi.** Scendi all'approdo. La porta col lume caldo è a due metri, dietro una grata con la catena. La strada è l'altra: il retro della giostra, corridoi di quinte alte 2,7 m con dipinti sopra cieli d'alba, di mezzogiorno, di tramonto, di notte. Sotto i piedi una griglia, e sotto la griglia la stessa acqua del fiume. Il rosa nuota lì sotto: la griglia diventa una rete di luce che scorre sulle nuvole dipinte. La nave pende, e in fondo l'acqua sale dieci centimetri sopra le barre e torna giù.
- **Come.** Ala nord (x −41..−30,65, z −5,5..−28,6), 4 × 9 celle da 2,58 × 2,57 m, scena a parte `labirinto_cieli.tscn` caricata nel thread e montata a pezzi da 8 ms **mentre sei in ciambella** (tre minuti sui binari: il caricamento migliore che ci sia). Quinte in MultiMesh per dipinto (≤ 10 chiamate), griglie vere (50 mila triangoli); la luce di `AcquaDiLei` con le ombre accese solo qui; piano d'acqua inclinato di ±1,6° in 9 s (±32 cm ai capi). Le quinte sono su rotaia: scorrono alle tue spalle, mai in vista.

```
     A    B    C    D       nord in alto; cella 2,58 x 2,57 m
 9  [v]<-[<]<-[<]   .       cieli di notte
 8  [v]  lui  J4 <-[<]      # boccaporto aperto (rosa)
 7  [v]   .   [#]->[^]      strada giusta 58 m, anelli 10 m
 6  [v]   .   [ ]<- J3      sbagliare non e' un vicolo: e' un
 5  [v]   .   [#]->[^]      anello che passa sul bordo della
 4  [v]  [ ]<- J2 ->[^]     buca e ti rimette allo stesso
 3  [v]  [#]->[^]   .       incrocio, dove un foglio e' cambiato
 2  [v]   .    J1 ->[ ]
 1  [v]   .   [^]<-[#]      si entra da C1, si esce in fondo ad A
   PORTA|grata| approdo
```
- **Corridoio finale** (26 m, notte). Non ti insegue. Ma se guardi giù lei nuota **a pancia in su, a trenta centimetri dai tuoi stivali**, al tuo passo, con l'occhio che ti segue; e quando la nave pende l'onda le appoggia il viso alle barre. Il labirinto dura 5-6 minuti la prima volta, uno per chi sa.
- **Costo.** 1,2 ms con l'ombra a cubo; 50 MB. **Rischio** 3. **Prova.** `controllo_varchi` cella per cella, posizionamento, scatto D1 dal lato D2, test della memoria. **Tocca** «corridoi di servizio con l'acqua al ginocchio»: al suo posto la griglia, che tiene la regola (le grate la fermano). **Indietro:** togliere grata e scena: la porta torna accanto all'approdo.

### 11. L'acqua dice la verità (i quattro incroci) · L
- **La regola, da capire da soli.** Il pastello a cera non si scioglie. L'agnellino non ha pastelli: disegna con la bava rosa. **Bagna un foglio falso e il sorriso cola.** Ma l'acqua cade dalla griglia, e lei va dove gocciola: la verità costa che lei sappia dove sei.
- **J1, la bugia** (giusto N). Per un'ora i disegni hanno sempre detto il vero. Il falso è grande, in luce, all'altezza degli occhi; il vero, firmato, è mezzo coperto da un costume. Quasi tutti seguono il falso. Il boccaporto, la mano che sbatte sulla griglia a 3 m e cerca a tentoni, non ti prende (`prima_volta_dimostrativa`), una risatina sotto i piedi. Torni a J1: il falso non c'è più, restano i quattro nastri.
- **J2, la firma** (giusto E). Uguali, ma uno ha il quadratino col sorriso, l'altro l'impronta di uno zoccolo.
- **J3, quello sotto** (giusto N). Un foglio solo, firmato: ma il sorriso è al contrario, e sotto l'angolo spunta la cera turchese. Mezzo secondo di getto, si scolla in 1,5 s, sotto c'è il vero che indica l'altra parte. Il rosa arriva in 3,5 s e ti resta sotto.
- **J4, il no** (giusto N). Due fogli identici, firma identica, cera tutti e due: ha rubato il pastello caduto nel corridoio del fiume. L'acqua non dice niente. Dietro una grata c'è il bambino col cubo. Guarda il foglio dell'alba, con la sua firma sopra, guarda te, e **scuote la testa: no, no, no**, con le mattonelle che raschiano. È la prima volta che qualcuno, qui, ti risponde. Chi non si fida di un mostro ha un altro indizio: dopo il tramonto viene la notte, come sulla giostra. L'altra strada torna all'alba.
- **Come.** `FoglioBagnabile` (da `DisegnoBambino` + `WaterHitbox`), `foglio_bagnato.gdshader` con `colata` e `stacco` (griglia 12 × 16); litri caduti → `AcquaDiLei.chiama()` in modo MANO sul boccaporto più vicino; il «no» si fa spostando `_bersaglio` dello sguardo a destra e a sinistra (`bambino.gd` r. 236): nessuna animazione nuova. L'agnellino si sente soltanto: risatina, zoccoli sotto la griglia, nastro strappato.
- **Costo.** Quasi zero. **Rischio** 3: J4 deve leggersi: lui sta in un filo di luce turchese, lei è lontana (il motore non la fa uscire con un bambino in vista). **Prova.** `test_disegni_falsi.gd`: ogni foglio sbagliato riporta al suo incrocio, un vero bagnato resta uguale (differenza sotto il 2%), un falso cambia. **Tocca** l'idea approvata: i fogli sono 8, firma e figure restano, l'acqua si aggiunge. **Indietro:** `costo_verita = 0` e fogli normali.

### 12. Il rosso che passa (scala e corridoi della risalita) · S
- **Cosa vivi.** Il rosso fermo diventa un giro: ogni 3 s passa sul muro, poi un secondo e mezzo di quasi buio in cui resta solo il rosa dell'oblò. Al primo giro il fondo del corridoio è vuoto. Al secondo c'è lui, col cubo.
- **Come.** `LuceEmergenza` in modo `ROTANTE` al posto della luce di `_lampada_rossa` (`risalita_gioco.gd` r. 331) nel corridoio verso il fiume e nella scala di servizio (non in quello del personale: lì si leggono i colori del cartello delle pozze); `BambinoSfuggita` con `compare_al_buio`. **Costo.** Zero. **Rischio** 2: con «riduci lampi» pulsa piano invece di girare. **Prova.** Foglio di 6 fotogrammi in un giro. **Tocca** «luce di adesso» (30 ottobre). **Indietro:** modo `FISSA`.

### Riepilogo, ordine e cartoline

| N. | Intervento | Taglia | Stupore | Paura | Rischio | Quando |
|---|---|---|---|---|---|---|
| 1 | Seduto, non in piedi | M | 3 | 3 | 2 | prima build |
| 2 | La lucina che corre | M | 5 | 4 | 2 | prima build |
| 3 | L'acqua che si legge | L | 5 | 4 | 3 | prima build |
| 12, 9 | Il rosso che passa; «alto così» | S, M | 3, 4 | 4, 4 | 2, 1 | prima build |
| 5, 6 | Lo squalo in quattro modi; la paratia in faccia | L, M | 4, 5 | 5, 5 | 3, 2 | prima build |
| 8 | Galleria della nanna e «fai finta di dormire» | XL | 5 | 5 | 4 | prima build, per ultima: è la scena che vende la zona, e non dipende dal labirinto |
| 4, 7 | I sette posti (dalla Festa); ogni giro è peggiore | XL, S | 5, 4 | 4, 4 | 3, 1 | seconda |
| 10, 11 | Labirinto dei cieli; l'acqua dice la verità | L, L | 5, 4 | 5, 5 | 3, 3 | seconda, insieme |

Se il tempo è poco: 1, 2, 5 e 6 cambiano il fiume; l'8 da solo lo fa ricordare; la Festa, da sola, vale la prima build se avanza una squadra (4 giorni). Durata, la prima volta: fiume da 4-6 a 6-8 minuti, labirinto +5-6.

**Cartoline** (occhi → verso, locali; uno script solo, `scatti_cartoline_fiume.gd`): *Fila* (−24,9, 1,6, −26,4) → (−2,9, 0,1, −2,9), lucina a metà corsa; *Festa* (−16,6, 0,53, 17,3) → (−22,9, 1,2, 23,8), sette sagome doppiate nell'acqua; *Lui* (−21,9, 0,53, 9,7) → (−24, 0,9, 0), secondo lampo; *Stelle* (−33, 0,16, 16,8), 38° in su verso sud, la mano che entra; *Griglia* (−32, 1,6, −9,3) → (−32, 0, −6,8), boccaporto e nuvole a rete rosa.

## 4. L'idea che nessuno si aspetta: «Fai finta di dormire»

I bambini conoscono una regola che gli adulti hanno dimenticato: se quando arriva dormi, non ti succede niente.

Metro 24 della Galleria. Il carillon si scarica. La corrente si ferma e per due secondi va all'indietro. Il pelo muore: sotto di te le stesse stelle che hai sopra, galleggi nel cielo. Poi il rosa, lontano, sotto le stelle, che viene. Canta la sigla con la nota sbagliata. Un disegnino: l'omino sdraiato, il tasto per abbassarsi. **Ti sdrai**: occhi a 38 cm dall'acqua, soffitto di stelle, i riflessi rosa che camminano sulla volta. **Se tieni fermo il mouse le palpebre si abbassano da sole** e la vedi fra le ciglia. Gronda acqua: una mano lunga mezzo metro entra da destra, ti passa sulla fronte, la ciambella dondola come una culla. Tre colpetti. Ti tira su l'asciugamano fino al mento.

Se muovi lo sguardo, lei se ne accorge. Non attacca: smette, e **ricomincia la ninna nanna da capo, con pazienza, un tono più bassa e un po' più vicina**. Due volte. Alla terza la pelle sotto l'occhio si strappa. L'arma più potente del gioco qui è la cosa sbagliata; la mossa giusta è la mano del giocatore, quella vera, che non deve tremare. Due segni dell'acqua, due risposte opposte: **ombra grigia, spara; luce rosa, dormi**.

Quando se ne va, la coperta ti resta addosso. Passi dall'altra parte dei letti: i sei secchielli sono stati girati, gli occhi sono aperti. Facevano finta anche loro. E lo zaino, che nel fiume si riempie da solo, è diventato rosa mentre ti teneva: scendi all'approdo con la sua lanterna sulla schiena, ed entri nel labirinto che ci vedi, ma lei sente dove sei.

*Come.* `veglia` da 0 a 1: sale di (gradi al secondo dello sguardo − 8) / 220 e di 0,6 se spruzzi, scende di 0,12 al secondo; a 0,35 la pupilla ti cerca, a 0,7 ricomincia. Sdraiarsi e tempi in `FiumeLento` (la fisica del giocatore è già spenta); arrivo con `AcquaDiLei.annuncia()`, che porta luce, canto e silenzio e poi chiama la scena; una clip nuova della mano; asciugamano con due forme cotte in Blender; `palpebre.gdshader` a schermo. Chi non tocca niente passa: è giusto così. La presa riparte dalla Galleria con un nero, senza ricaricare. *Prova:* `test_ninna_nanna.gd` con quattro giocatori finti (fermo, che si guarda intorno, che spara, che trema con la levetta) e foglio di 8 fotogrammi. *Taglia* M oltre al canale. *Rischio* 3: il disegnino e la prima ripetizione devono bastare a capire. *Tocca* «nel fiume solo lo squalo» (15 novembre) e «niente altri spaventi con lei»: questo non è uno spavento, è il contrario. *Indietro:* `ninna_nanna = false`, la Galleria resta un tunnel di stelle.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Pupazzi (6 + 1 adulto): giubbotto imbottito, manico di scopa, secchiello; 7 visi × 3 (aperti, chiusi, ti guarda) | giubbotto Meshy, `secchiello.glb` che c'è, resto Blender, visi `pastello.py` |
| Jilly d'ombrelli, tavola, tazze, piscinetta, pedana, cappellini, sole di cartone, barattoli-luce | Meshy + Blender |
| Filo di lampadine, catena coi galleggianti, letti-ciambella, copertine, stelline, volta | Blender, `ciambella.glb` che c'è |
| 3 pannelli di roccia da 5 mila triangoli | decimati da `roccia_parete` + un Meshy nuovo |
| Quinte: telaio e 8 cieli dipinti | cieli Poly Haven CC0 passati a pennellate in Python |
| 8 fogli del labirinto + il foglio «dormi» | `pastello.py` (veri), lo stesso tratto col rosa della bava (falsi) |
| Gambe sedute, asciugamano, mano sulla maniglia | col reparto mani |
| Suoni: relè, tic delle lampadine, carillon che si scarica, vinile che stride e perde aria, unghie, chiusa che cade, applauso anni '90 e una coppia di mani bagnate, rotaie, foglio che si scolla, acqua sotto griglia, mattonelle che raschiano | sintesi del gioco e Kenney CC0 |

## 6. Cosa mi serve dagli altri

- **acqua**: `acqua_fiume.gdshader` (corpi, calma, rosa, riflessi in un file comune); **luce**: verde fosforo nella lingua dei colori, bilancio di 14 luci per settore; **atmosfera**: un solo segnale di rollio per tutta la nave, foschia bassa per settore; **materiali**: roccia, tela dipinta, cartone bagnato.
- **jilly_corpo**: clip `rimbocca` (12 s) e `supina`; **jilly_mente**: la pazienza a tre ninne nanne; **bambini_squalo**: cinque pose dello squalo, stivaletti sulla trave, il «no»; **regista**: ordine degli arrivi dal secondo giro, venti secondi vuoti dopo la Galleria.
- **audio**: silenzi veri a 0:46 e 2:11, l'applauso; **mani**: gambe e coperta; **meccaniche**: la lanterna rosa, con un pigmento suo (`lei`, non `rosa`: quello è un colore dell'enigma delle pozze); **interfaccia**: disegnino «sdraiati»; **post_camera**: palpebre.
- **racconto**: i sei posti sono i sei di DZ; la giraffa-metro dell'infermeria abbia le stesse tacche, ferme alla stessa altezza; il teatro d'ombre dello Show racconta come è cominciata, la giostra come vivono: non si ripetano. **zone**: il labirinto sta nel capannone, l'infermeria non si muove. **tecnica**: settori, al massimo 150 MB in più nello stesso momento, `risorse_stanze.json` rifatto, partenze F9 «Galleria» e «Labirinto», e `_aggiorna_paratie` (`fiume_lento.gd` r. 242) che oggi cerca i tratti nell'albero a ogni passo di fisica.

## 7. Trappole

1. `flow_speed` moltiplica il tempo: cambiarlo in corsa fa saltare le onde di metri. Allo shader si passano i **metri integrati**.
2. `_rocce_buchi` (r. 1121) riscrive `_zone_libere` tenendo solo tre zone e l'ultima: senza aggiungerci le scene, le mura di roccia.
3. Il capannone usa il generatore comune (`seed(1021)`, `_tiri`): ogni `_randf` in più sposta tutta la giungla. Scene e labirinto col loro generatore.
4. I checkpoint 10-16 sono tutti occupati: niente numeri nuovi, nel fiume ripartenze morbide come il morso, nel labirinto vale l'11.
5. Niente tende o frange da attraversare col viso: archi e fili sopra i 2 m dalla banchina, catena a pelo d'acqua.
6. I pupazzi non devono mai sembrare corpi: si vedono scopa, gommapiuma e spago, e nessuno finisce in acqua. Niente facce di carta o maschere: sono già di altri giochi.
7. `VarianteLuci` (`luci_bianche.gd`) porta di nascosto al **40%** ogni luce bianca o calda e i materiali delle lampade: lucina e ribalta si tarano sullo schermo, non sul numero scritto. E non illuminare «per far vedere»: se una scena è bella a luci piene, è sbagliata. Un solo punto di luce che si muove vale più di sedici fermi.
8. Un solo attacco per volta, e almeno otto secondi vuoti prima del successivo. Nelle fermate arriva il peso, mai il botto.
9. Lei e lo squalo mai nello stesso tratto: la chiusa del bivio 3 è il confine.
10. Dopo il primo giro niente fermate: chi sbaglia non deve riguardare lo spettacolo.
