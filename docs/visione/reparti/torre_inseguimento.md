# Torre del temporale e Serpentone: la torre, gli scarichi, l'inseguimento nei tubi

Segni usati: (M) misurato sui dati veri della 0.6.1, (P) provato oggi nello scratchpad, nel motore 4.7.2 o con una simulazione, (S) stimato. Coordinate del gioco.
**Prove già fatte, da guardare prima di leggere:** `/tmp/claude-0/s/039842774802/scratchpad/torre_inseguimento/prova_torre_gola.jpg` (nove scatti). Codice accanto, in `proto/` (cinque shader che compilano: `gola_vetroresina`, `acrilico`, `mare`, `iride`, `pioggia_vuoto`; le linee dei tubi in `gola.json`) e in `gola_rotta.py`, `distanza.py`. Copiarli subito in `labs/serpentone/`: sono il punto di partenza, non un disegno. Le figure di lei lì dentro sono sagome provvisorie.

## 1. Diagnosi

1. **L'inseguimento nei tubi dura 17,5 secondi (M).** I quattro tubi giusti sono lunghi 13,9 + 15,7 + 19,9 + 46,3 = 95,8 m, a 5,5 m/s di media, 29 km/h di punta (simulati con `inseguimento_gioco.json` e gli attriti di `player.gd:99`). È il finale scritto nella scaletta del 14 ottobre, «inseguimento dentro gli scivoli».
2. **Lei non insegue.** Nei tubi non esiste (`sala_inseguimento.gd:18`: «lì non entra»). Nella prima vasca arriva dopo 20 secondi (`:60`), quindi chi colpisce il sole in quattro non la vede nemmeno.
3. **La torre «mastodontica» si gioca su 24,9 m di scivolo (M):** nove pezzetti da 2,4 a 3,5 m, 7,5 secondi in tutto. I trenta scivoli veri sono scenografia: guardi un parco e giochi su uno scivolo da giardino.
4. **La velocità non si sente.** Il campo visivo non cambia mai in gioco; la camera si inclina al più di 9 gradi (`player.gd:112`); bordi scuri, tremito e luce rosa (`effetti_inseguimento.gd`) li crea solo il tunnel. Un solo suono, che cresce fino a 12 m/s: qui non ci si arriva mai.
5. **Tre bivi, la stessa domanda.** Verde acceso contro pesce spento, tre volte (`inseguimento_00.jpg`, g000_e; `inseguimento_01.jpg`, g001_s), 1,5 s di getto fermo senza un segno.
6. **La tempesta non c'è.** 34 metri di pozzo sotto una scatola chiusa: né un vetro, né una goccia, né un filo di vento. Delle 20 viste della torre 4 sono nere per almeno il 60% (`torre_00` g002_n, `torre_01` g002_o e g002_s) e altre 3 sono solo muro (`torre_02` g006_o, g006_s, g008_n) (M). La luce di lei che sale dal pozzo, scritta nel codice, negli scatti è una macchiolina viola (`torre_03`, g008_s).
7. **Il vuoto non fa paura.** Niente cade, niente si muove, niente ti dice quanto è profondo.
8. **La fine è una porta che sbatte.** Tre colpi alla grata e via (`:1186`). Poi SB1, bellissima, che arriva senza un perché.
Da tenere: lo sguardo dal portone (`torre_00`, g000_e), stendardi, sagome e bersagli a pastello, la spirale arancione, l'oblò con l'occhio, SB1.

## 2. La visione

> Da bambino, in fondo allo scivolo, c'era sempre qualcuno a braccia aperte.
> Qui c'è ancora.

Per lei non è una caccia, è **acchiapparella**. Conta fino a dieci e ti dà vantaggio. Ti lascia scappare come fanno le madri. Ti corre dietro nei tubi, felice, con la sigla cantata finalmente giusta. In fondo ti aspetta per prenderti al volo. E quando la grata le si chiude in faccia, non urla: indica in alto, verso la cima dello scivolo. *Ancora?*
La torre insegna la vertigine: temporale sopra, il suo rosa sotto, tu in mezzo coi piedi bagnati. Poi il tubo ti inghiotte: due minuti senza un fotogramma fermo, con tre silenzi dentro, uno diverso dall'altro.

**Sul pilastro 1 aggiungo una cosa:** nei tubi il rosa è anche il metro della paura. Non serve voltarsi per sapere quanto è vicina: basta guardare quanto rosa c'è sulle pareti e quanto è lunga la tua ombra.

## 3. Interventi

### La partitura (tempi simulati col binario dell'intervento 1; 0:00 è il decimo colpo)

| Tempo | Tratto | Cosa vivi | m/s | Lei | Decidi |
|---|---|---|---|---|---|
| -0:12 | La conta | dieci colpi; il buio scende un piano a ogni colpo | | conta | entrare |
| 0:00 | Bocca, sipario | strisce di gomma in faccia, uno schiaffo d'acqua | 3 | | |
| 0:03 | Risucchio | l'acqua sotto di te **torna indietro, in salita**; la plastica resta asciutta; 0,6 s di niente | 3 | entra | |
| 0:07 | Primo salto | 36 gradi per 22 m, lo stomaco in gola | 8→15 | 40 m | |
| 0:10 | Anelli | avorio e turchese; il rosa gira la curva prima di lei | 15 | 20→16 | piegarti |
| 0:17 | Dritto | la tua ombra davanti a te; poi, accanto, una mano | 13 | 14 | bivio di corpo |
| 0:24 | Vasca 1 | sbuchi nella sala grande; il tubo da cui sei uscito **si gonfia** e viene verso di te | | 9 s | sole o pesce |
| 0:36 | Curvone | il primo sguardo indietro: un occhio in controluce | 13 | 11 | voltarti o no |
| 0:43 | Affiancata | la sua luce passa nel tubo accanto; l'ombra delle mani corre sulla tua parete, poi si ferma un occhio | 13 | a 1 m | |
| 0:48 | **Anello sul mare** | il tubo diventa vetro. Silenzio. Sotto, l'oceano | 12→10 | sparita | |
| 0:57 | Rientro | un flash bianco caldo. Non era un lampo | 12 | 22 | |
| 1:02 | Vasca 2 | acqua ferma, luci morte: secondo silenzio | | dov'è? | ascoltare |
| 1:11 | Tuffo, cuscino | un gonfiabile incastrato scoppia e ti gira | 14 | 9 | |
| 1:15 | **Di spalle** | scivoli all'indietro e la guardi arrivare | 14→11 | 8→5,5 | tre affondi |
| 1:25 | Caduta | il tubo finisce: 9 m di schiena, e lei che esplode fuori sopra di te | | | |
| 1:26 | Vasca 3 | lei scende lenta come un ombrello acceso | | 4 s | il sole, adesso |
| 1:31 | Spirale | arancione e rosso, 57 km/h: il tratto più veloce | 16 | 6 | |
| 1:39 | L'acqua muore | luci, corrente, suono: via una alla volta | 5 | 12 | |
| 1:41 | Nero | 5,6 s di buio. Terzo silenzio | 4 | niente | |
| 1:46 | **A braccia aperte** | in fondo, un cerchio rosa, e dentro lei | 4 | davanti | aspettare, sparare |
| 1:55 | Botola, bacino | cadi di lato, la grata cala | 8 | dietro | |

In tutto 841 m di tubo e 85,5 s di scivolata, contro 95,8 m e 17,5 s di oggi. Punta 57 km/h invece di 29. Una decisione ogni 14 secondi.

### 1. Il Serpentone: il binario, i tubi, i sipari · L · prima build
- **Cosa vivi.** In fondo alla torre, dove oggi c'è un buco nel muro, c'è la testa di un serpente di mare di vetroresina alta tre metri, sorridente, senza un occhio. Il tubo è la sua gola. Accanto, il metro delle altezze: tacche a pastello di sei colori che salgono di anno in anno, e una rosa a quattro metri e mezzo.
- **Come.** Niente fisica nei tubi: a 15 m/s un `CharacterBody3D` fa 25 cm a passo su un trimesh, e sobbalzi e blocchi sono in agguato. Si scivola su un binario, come lei nel tunnel (`SalaSottomarino.punto`, `direzione`). Un ramo in `Player._physics_process`: `elif binario: binario.passo(self, delta)`, con `is_sliding` vero (audio e `SlideFx` continuano a funzionare).
```gdscript
# BinarioTubo.passo: s metri lungo il tubo, v m/s, th quanto sei salito sulla parete (rad), kap curvatura (1/m)
v += (9.8 * pendenza(s) - attrito(s) * (v - corrente(s)) + spinta_getto) * dt
om += ((v * v * kap * cos(th) - 9.8 * sin(th)) / 0.45 - 4.5 * om + sterzo * 14.0) * dt
th = clampf(th + om * dt, -1.6, 1.6)
p.global_position = punto(s) + telaio(s) * Vector3(sin(th), -cos(th), 0.0) * 0.78
p.yaw += giro_del_tubo          # guardare avanti resta guardare avanti, anche in curva
```
- **I sipari.** Le condotte approvate restano dove sono: i tubi nuovi stanno in un posto a parte (400 m più in là e sopra quota zero: sotto -60 `fall_death_height` uccide), e ci si arriva dopo i primi 6 m di ogni tubo di oggi. Una tenda a strisce di gomma, uno schiaffo d'acqua, 0,12 s di nero: lì il giocatore si sposta di una pura traslazione. Così c'è dislivello per salti veri (36,7 m solo nel primo tubo) senza toccare torre, sala e tunnel. Si può fare perché nessun preset usa il TAA; chi lo accende a mano ha al più un fotogramma sporco, sotto il nero. In più ogni bocca può portare dove vogliamo: il sole cambia lato da una partita all'altra.
- **La pelle dei tubi.** `vetroresina.gdshader` (P): giunti con bulloni ogni 2,4 m, graffi lunghi, linea del calcare, velo d'acqua che corre più svelto di te, gocce che scappano sul soffitto, una pozza di luce calda o rossa ogni 13 m vista **attraverso** la plastica, il lampo che accende il tubo intero. Il risucchio è `v_acqua` che cambia segno mentre il velo si ritira. Avorio e turchese finché lei è lontana, perché lì il rosa resta rosa (P); arancione e rosso solo nella spirale, dove diventa sangue.
- **Costo.** 168 mila triangoli in 70 pezzi, visibili 8 alla volta; mesh cotte da uno script, caricate nel thread con la torre. Dentro un tubo chiuso non si disegna altro: 3-4 ms in tutto (S), 20 MB. **Rischio 3.**
- **Prova.** `test_serpentone_tempi.gd` (senza schermo: ogni riga della tabella entro l'8%, mai fermo, mai fuori), `test_sipari.gd` (stesso fotogramma prima e dopo, differenza sotto l'1%), `scatti_serpentone.gd` (24 fotogrammi su un foglio, circa 4 s l'uno su llvmpipe).
- **Tocca** la scivolata fisica nelle condotte (22 ottobre). **Indietro:** `serpentone = false`, tornano i tubi di oggi.

### 2. Lei nel tubo: la luce, l'ombra, la gola che si gonfia · L · prima build
- **Cosa vivi.** La curva dietro diventa rosa. Non lei: la sua luce. Poi la tua ombra si allunga davanti a te sull'acqua, testa, braccia, lancia. Poi, accanto alla tua, ne cresce un'altra: cinque dita. Se ti volti, il fondo del tubo è chiuso da un occhio nero su un disco rosa.
- **Come entra.** È una medusa: si strizza. `StrozzaTubo` (`SkeletonModifier3D`, dopo la posa): ogni osso si sposta lungo la linea del tubo e la distanza dall'asse si comprime verso 0,70 m. La campana diventa un tappo di gelatina dietro la testa (osso a 0,42 di largo, 1,9 di lungo) che spinge l'acqua: per questo, quando è vicina, vai più forte. Otto nastri strisciano avanti sulle pareti, gli altri si nascondono. `MorbidezzaLei` spenta nei tubi.
- **La luce.** Uno `SpotLight3D` con l'ombra, **30 cm sopra l'asse**: messo sull'asse l'ombra non si legge, sopra sì (P). È la stessa ombra che `luce` propone per il tunnel: qui la impari, là ti salva. Fanno ombra solo il corpo d'ombra del giocatore (`SHADOWS_ONLY`: busto, zaino, lancia) e le mani di lei (`shadow_caster_mask`). Nello shader `lei_s` accende le pareti davanti a lei e le gonfia dove passa, 9 cm visto da dentro, 16 da fuori (P). Nella sala è il conto alla rovescia: il rigonfiamento arriva alla bocca, e lei esce.
```glsl
VERTEX += NORMAL * gonfia * exp(-pow(vs - lei_s, 2.0) / 0.9);                 // vs = UV.y = metri lungo il tubo
float d = vs - lei_s, r = d > 0.0 ? exp(-d / 7.0) : exp(d / 2.5);              // il rosa corre davanti a lei
EMISSION += rosa * mix(vec3(1.0), base * 1.6, 0.35) * r * r * forza * 0.30;    // tinto dal tubo solo per un terzo
```
- **L'affiancata** non chiede un secondo tubo: due parametri accendono da fuori la tua parete sinistra e ci fanno correre sopra tre sagome, la testa e le mani, come un teatro d'ombre.
- **La corda.** La distanza è la vita; la tabella dà quella voluta, tu la sposti.
```gdscript
corda += clampf((voluta(s) - corda) * 0.8, -6.0, 3.0) * dt    # lei recupera al più 6 m/s, molla 3
# getto in faccia +5 m, affondo subito -4,5, bivio sbagliato -7, ostacolo -4; sotto 1,2 m ti prende
```
Con 300 partite finte per tipo (P): chi non sbaglia non scende sotto 6 m; chi manca un colpo su tre viene preso il 13% delle volte; chi ne manca due su tre il 49%; chi non spara mai sempre, al terzo affondo.
- **Costo** 0,5 ms GPU, 0,4 ms CPU (S). **Rischio 4:** nastri che bucano la plastica; il compressore li tiene sempre dentro. **Prova.** `test_corda.gd` coi quattro giocatori finti; foglio a 14, 7, 4 e 2,4 m; un test sulla pelle: nessun vertice oltre 0,76 m dall'asse.
- **Tocca** «lei nei tubi non entra» (19 ottobre) e le salite nelle vasche 1 e 3 (6 novembre). **Indietro:** `lei_nei_tubi = false`.

### 3. In fondo allo scivolo, a braccia aperte · M · prima build
- **Cosa vivi.** L'acqua si ferma, le luci muoiono, sei al buio e scivoli piano. Cinque secondi. Poi un puntino rosa. È lontano, ed è una figura: china in avanti, le braccia spalancate, la testa piegata. Ti chiama con le dita, come si fa coi piccoli. Canta la sigla intera, con l'ultima nota giusta. La corrente ti porta da lei a passo d'uomo, e non puoi frenare. Il sole di pastello è sopra la bocca, ma il getto ci arriva solo negli ultimi 16 metri: devi **lasciarti portare vicino**. Spari. La botola si apre di lato, le mani si chiudono sul vuoto a un metro e mezzo da te.
- **Se non spari** ti prende davvero in braccio. Niente urlo: le braccia, il rosa, la nota tenuta (la «presa dolce» del regista).
- **Dopo la grata.** Cala dietro di te come oggi, lei arriva dal pozzetto e la colpisce **una volta sola**. Poi infila le braccia fra le sbarre e abbraccia l'aria per due secondi. Le ritira. Bussa due volte sul tubo, unisce le mani, e col dito indica in alto, la cima dello scivolo. *Ancora?* Aspetta. Poi va sotto, piano.
- **Come.** Dritto di 36 m a 4,2 m/s: 8,4 s. Il campo visivo si stringe da 74 a 44 gradi mentre rallenti, così lei cresce più in fretta di quanto ti avvicini (P). In fondo solo nero, acqua e la sua luce, che si stende sul velo d'acqua fino a te (`fine_s`, `fine_forza`). Bersaglio di classe «tenuta», 3 litri. Quattro clip in `medusa_inseguimento.py`: `braccia_aperte`, `abbraccio_grata`, `ancora`, `chiama_dita`.
- **Costo** 0,3 ms. **Rischio 2.** **Prova.** Scatti a 27, 14 e 5 m: la figura si riconosce a 14 m anche in bianco e nero; bot: chi spara fra 16 e 5 m passa sempre, chi non spara mai.
- **Tocca** i tre colpi alla grata (22 ottobre). La grata che cala e SB1 restano. **Indietro:** `finale_abbraccio = false`.

### 4. L'anello sul mare · L · prima build
- **Cosa vivi.** Il tubo buca la fiancata ed è di vetro. Il rumore si spegne come se ti avessero messo sott'acqua. Sei quarantasei metri sopra l'oceano, in un anello che gira fuori dalla nave: la fiancata nera da una parte, onde come palazzi dall'altra. Pioggia che ticchetta. Il tuo fiato. Ti volti: dietro non c'è nessuno. A 3 secondi un lampo, e capisci quanto sei in alto. A 7 un altro. Sotto di te, per mezzo secondo, il mare **apre un occhio** di settanta metri. Rosa. Ti guarda. Buio. Rientri, e un flash bianco ti scoppia in faccia.
- **Nessuno lo spiega, mai.** Metà dei giocatori guarderà dall'altra parte e lo scoprirà nel video di un altro.
- **Come.** 96 m di tubo, arco di 150 gradi con raggio 23, 9,2 s. `acrilico.gdshader`, `mare_notte.gdshader` (cinque onde di Gerstner, schiuma sulle creste, l'occhio come disegno sotto il pelo mosso dalle onde, la palpebra sola che si alza come la sua), cielo e lampi di `Tempesta` (P: si legge benissimo, e basta un piano). Fiancata con file di oblò, due accesi. Audio: fuori tutti i riverberi, passa-basso a 700 Hz, cuore che rallenta.
- **Semina.** Lo spot VHS mostra lo stesso anello a mezzogiorno: mare blu, un bambino che ride.
- **Costo** 4-5 ms in tutto (S), 8 MB, niente nebbia volumetrica. **Rischio 2.** **Prova.** Scatti buio, lampo e occhio dagli occhi; test: l'occhio si apre una volta sola per partita, entro 60 gradi dallo sguardo (se guardi indietro aspetta il lampo dopo).
- **Tocca** niente di approvato. **Indietro:** il tratto resta di vetroresina chiusa.

### 5. Di spalle, e l'ombrello · M · prima build
- **Cosa vivi.** Un cigno gonfiabile incastrato, *bang*, e sei girato: scivoli all'indietro e lei è a otto metri. Una mano a destra, una a sinistra, si tira avanti sulle pareti canticchiando. Poi smette di canticchiare. Un attimo. Scatta. Se la colpisci chiude l'occhio e cede cinque metri, e il rinculo ti lancia. Tre volte. Poi la plastica sotto di te finisce: cadi di schiena, nove metri, e guardi il tubo rotto che si allontana e lei che ne esplode fuori e si apre tutta, enorme, contro il lampo. Finisci in acqua. Lei non cade: scende dentro la cascata, lenta, la campana spalancata come un ombrello acceso. Quattro secondi. Dov'è il sole?
- **Come.** Lo stesso alfabeto dell'acqua, più svelto: canto che muore, 0,5 s di silenzio, attacco. Finestra 1,8 s (2,6 la prima volta). Il conto col getto di oggi: 0,35 di reazione, 0,35 di carica, 0,4 di volo, 0,1 di contatto = 1,2 s; col «colpo» delle meccaniche ne avanza. Il getto spinge: `accelera = -mira · tangente * 6` mentre `is_sliding`, come sulla ciambella del fiume. Nell'acqua del tubo la tanica si riempie da sola, 2,5 l/s. Il moncone sopra la vasca 3 esce dal muro est a -19, con due catene.
- **Costo** una clip di 4 s (`ombrello`), un moncone di 7 m. **Rischio 3:** il posto libero sopra la vasca 3 va misurato (portali delle paratie, stendardo 3). **Prova.** `test_corda.gd` sugli affondi; quattro scatti della caduta. **Tocca** l'arrampicata col bordo nella vasca 3, che resta di riserva. **Indietro:** `spalle = false`.

### 6. La tempesta entra nella torre · L · prima build
- **Cosa vivi.** Il portone scorre. Sei secondi senza un suono. Sopra di te non c'è più un tetto: c'è una lanterna di vetro grande come la stanza, e oltre il vetro il temporale. Lampo: le ombre di quattro torri e trenta scivoli spazzano i muri. Buio. La pioggia entra dai vetri rotti e cade nel vuoto in mezzo, trentaquattro metri, bianca in alto e **rosa in fondo**. Una paperella scivola giù da una pedana. Conti. Uno. Due. *Ciac.* Più sotto un vetro da due metri e mezzo cede con uno schiocco e ti passa accanto girando, nel vuoto, a due metri e mezzo da te, e ogni lampo lo accende.
- **Come.** `TempestaTorre` (nuovo, figlio di `SalaTorre`). (a) Si tolgono una volta i triangoli del soffitto di `torre_A`, con uno strumento come `tests/aggiorna_toppe_torre.gd`. (b) Lanterna: 8 × 9 vetri in MultiMesh con `vetro_cupola.gdshader`, travi di ferro. (c) La `DirectionalLight3D` dei lampi, che c'è già, adesso entra: le ombre dei tralicci sono gratis. (d) `pioggia_vuoto.gdshader` (P): una sola mesh da 2.600 strisce mossa dal vertex shader, niente particelle. (e) Tre vetri che cedono, a -6, a -12 e in fondo: dopo ognuno più pioggia, più vento, bandierine e catena più tese. (f) Fuori 6 dei 10 fari con ombra: sembravano un cantiere, e pagano la pioggia.
- **Costo** 0,3 ms fermo, 2-3 ms per mezzo secondo a ogni lampo, sei ombre in meno (S). **Rischio 2:** il controllo del cielo deve sapere che la lanterna è voluta. **Prova.** `scatti_torre_tempesta.gd` dai sei checkpoint, su e giù, buio e lampo: nessuna vista nera per oltre il 60%. **Tocca** «soffitto chiuso e buio» (7 novembre) e «la luce resta com'è» (18 ottobre). **Indietro:** `lanterna = false`.

### 7. Il corpo e la velocità · M · prima build
- **Cosa vivi.** A 4 m/s conti i giunti. A 15 diventano una mitraglia, il mondo si apre, le gocce corrono verso i bordi del vetro. In curva sali sulla parete e il collo resiste.
- **Come.** `Corsa` (nuovo, sul giocatore) legge v e th. Campo visivo +14 gradi fra 4 e 16 m/s (sale in 0,35 s, scende in 0,8), scritto dopo `Grafica._applica_fov`: è l'eccezione al limite di 4 gradi di `mani`, vale solo nei tubi e non pulsa mai. Occhio a 0,62 m invece di 0,92: sei sdraiato, e davanti hai i tuoi stivali che aprono l'acqua (`corpo.tscn` di `mani`). Inclinazione 0,55 × th. A ogni giunto un *tac* e 6 mm di scossa: 6 al secondo a 15 m/s, 1,7 a 4. Sfocatura radiale di 8 campioni solo oltre il 60% del raggio, in `post_processing.gdshader`. Gocce sulla lente da `goccia_schermo.gdshader`. `EffettiInseguimento` smette di dipendere dal tunnel: legge una distanza qualunque.
- **Suono.** Vento e tubo a strati con v, risonanza che sale in curva, un soffio per ogni pozza di luce. Il ritmo lo fanno i giunti: **niente musica fino alla spirale**.
- **Costo** 0,4 ms (S). **Rischio 2:** nausea. Opzioni «Effetti di velocità» 0-100% e «Riduci movimento» (campo fisso, niente inclinazione, il cuscino diventa una dissolvenza). **Prova.** Lo stesso punto a 4 e a 16 m/s, fianco a fianco. **Tocca** poco: il tremito che l'autore tolse allo squalo qui è un colpo secco per giunto. **Indietro:** l'opzione a zero.

### 8. La conta · S · prima build
- **Cosa vivi.** L'occhio si è appena staccato dall'oblò. Silenzio. *Bong*, sullo scafo. Trenta metri sopra di te si spegne un piano di luci. *Bong.* Un altro. Il buio scende verso di te un piano per colpo, e capisci: sta contando. Come nel magazzino. Al nono restano accese solo la bocca del serpente e il pozzo. Al decimo, solo il pozzo.
- **Come.** Dieci fasce di 3,2 m, da +12 a -20: le luci di `SalaTorre/Luci` si spengono per quota (l'energia, non `visible`). Colpi da 1,25 a 0,95 s con `nave_colpo_lontano` abbassati, dall'alto fin dietro il muro. Se al decimo sei ancora lì, lei esce dalla vasca del fondo col suo avviso intero. È la stessa conta della zona della tessera, ma regge anche da sola.
- **Costo** zero. **Rischio 1.** **Prova.** Dieci scatti in fila; test: dal terzo colpo si arriva sempre in tempo a passo normale. **Tocca** «le luci della torre restano accese». **Indietro:** `conta = false`.

### 9. La torre con le vene · XL · con le zone nuove (idea approvata: gli scarichi)
- **Cosa vivi.** Lungo i quattro tralicci corrono scarichi grossi come botti, con manicotti di vetro. Dentro sale un battito rosa. Si ferma alla vasca **sotto il tuo prossimo salto**. Aspetti. Riparte. Salti. Se sbagli sei in 68 cm d'acqua, e hai cinque secondi: luce sotto i piedi, canto che muore, silenzio, una mano. Se non cadi, la mano sta appoggiata al bordo e tamburella la sigla. Quando passi, saluta.
- **La regola in più.** L'acqua che spari in una vasca **la chiama lì**: 5 m/s nei tubi, si vede arrivare. Il salto col getto usa acqua: ti salva e la chiama.
- **La discesa.** Tre scivoli veri al posto di nove pezzetti: rosso 42 m, blu 46, giallo 48 che gira attorno al pozzo. Sette-otto secondi l'uno, 34 km/h (M sulla fisica di oggi), ognuno col vuoto in mezzo: i sei salti restano. Mentre riprendi fiato in fondo, qualcuno scende nello scivolo dopo di te. Dalla bocca esce solo acqua.
- **Come.** Si rigenera da `tools/blender/torre_a.py`: gli scarichi **fuori** dai tralicci, sul lato dei muri, perché dentro la sonda di ambienti-2 non trovava posto; anello di raccolta a -19. Rosa con lo stesso `vene.gdshader` dei tecnici. `AcquaDiLei` modo MANO, `avviso` 4 s, la mano afferra a 5, un punto per vasca. Si parte da `lavoro/torre-vasche-lei` (c1923c73).
- **Costo** +12 MB, 0,2 ms. **Rischio 4:** è la torre collaudata; si rifanno `test_torre.gd`, posizionamento e toppe. **Prova.** Bot che cade in ogni vasca: chi risale subito esce sempre, chi aspetta sei secondi no. **Tocca** la forma della discesa (18-22 ottobre): restano salti, led verdi, cancelli rossi, vasche. **Indietro:** i GLB di oggi in `scartati/`.

### 10. Tre vasche, tre domande · M · con le zone nuove
- **Prima: guarda.** Il sole o il pesce, come oggi, ma col tubo che si gonfia alle tue spalle. **Seconda: ascolta.** Luci morte, due pannelli uguali. Dietro uno qualcuno canticchia, piano. Dietro l'altro tre colpetti svelti, e da sotto la lamiera spuntano quattro dita piccole, turchesi. Un secondo. **Terza: adesso.** L'ombrello che scende.
- **Il bivio di corpo.** Nel dritto, quindici metri di manine turchesi su una parete sola: a 13 m/s sono una striscia, si legge con la coda dell'occhio. Ti pieghi da quella parte. Il ramo sbagliato è 30 m più lungo e costa sette metri di corda: mai la morte. La giunzione non chiede booleani: ogni tubo scarta i frammenti che cadono dentro l'altro.
- **Costo** zero. **Rischio 2.** **Prova.** Cinque persone nuove, 1,5 s di video: almeno quattro vanno dalla parte giusta. Per chi non sente, i colpetti fanno saltare polvere e anelli nell'acqua. **Tocca** il no alle strisce nei tubi (4 novembre): qui sono impronte dei bambini. **Indietro:** un interruttore per ognuna.

### 11. La partitura come dato, e ripartire in corsa · M · prima build
- **Cosa vivi.** Muori, un secondo e mezzo, e stai già scivolando.
- **Come.** `partitura.json`: una riga per tratto (metri, corrente, attrito, corda, luci, suoni, evento). Il regista cambia lato dei soli, ordine dei lampi e gomiti con l'ombra; la lingua del pericolo mai. Sei checkpoint, mai più di 26 s da rifare. Oggi una morte ricarica tutta la sala (`game_state.gd:357`): qui `riparti(k)` rimette binario, corda e serbatoio senza toccare la scena, con la ricarica come riserva. F9: «Serpentone», «Anello», «Di spalle», «Braccia aperte».
- **Costo** zero. **Rischio 2.** **Prova.** Venti morti di fila: tempo sotto 1,5 s, memoria ferma.

**Ordine.** 11 (scheletro) e 1, poi 7 e 2, poi 8 e 3, poi 4, 5. La 6 è indipendente: parte subito, con un'altra squadra. Se ne restano solo tre: 1 con 2, 3, 6.

## 4. L'idea che nessuno si aspetta: la foto ricordo

Ogni acquapark ha una macchina che ti fotografa nel punto più spaventoso, e all'uscita te la vende. Anche questo.

Il flash alla fine dell'anello era quello. Non ci pensi più. In fondo al bacino, dopo che lei se n'è andata, vicino alla scaletta ronza un baracchino con un televisore storto. Fa *clac*. Sputa una Polaroid bagnata. La prendi, la guardi.
**Sei tu, in quel secondo della tua partita.** La testa girata da che parte guardavi davvero, la lancia dove la tenevi, l'acqua della tua tanica col suo colore. Una mano alzata contro il flash, quella col segno rosa al polso, ti copre la faccia. E lei è lì. Non dietro, a venti metri, dove credevi di averla lasciata. Ha la guancia contro la tua tempia, una mano sulla tua spalla, l'occhio a mezzaluna. Guarda l'obiettivo. **È in posa.** Tu non hai sentito niente.
Abbassi la foto. È a tre metri, affacciata al pozzo, con la testa piegata allo stesso modo. È la SB1 approvata, identica: adesso però ha un perché.

- **Come.** Al flash si salvano angolo, sguardo, tanica e distanza. Un `SubViewport` 768×768 con `own_world_3d` e `UPDATE_ONCE` (il progetto lo fa già in `Grafica._attiva_shader_avanzati`) contiene sei metri di tubo, il corpo del giocatore con giacca e zaino (lo stesso `corpo.tscn` che fa ombra), lei nella posa `foto`, un faro da flash: un fotogramma solo, coperto dal bianco. L'immagine va su una `PolaroidPhoto` a trama libera e nel visore che c'è già (`photo_viewer.gd`, proprietà `texture`). Quando il visore si chiude (`tree_exited`) parte `inizia_sb1()`.
- **Chi la ignora** trova SB1 come oggi, e la foto lo aspetta nel riepilogo. Fuori conto: le Polaroid restano 16. Si salva in `user://foto_ricordo/`, e quella è l'immagine che la gente pubblicherà.
- **La semina.** All'ingresso della torre la bacheca delle foto vecchie: famiglie che urlano felici, sempre in quella curva. Nell'ultima fila gli stessi sei bambini, soli, ogni anno più grandi. In tutte, in fondo al tubo, un puntino rosa.
- **Nel riepilogo, due ritratti tuoi:** a sinistra quello che ti ha fatto lei, a destra il disegno dei bambini. Ti vogliono tutti e due.
- **Taglia M, rischio 2.** Prova: `test_foto_ricordo.gd` inventa 24 partite e salva 24 foto da guardare; la faccia del giocatore mai visibile. Si fa appena ci sono anello e posa.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Testa del serpente (3,2 m, vetroresina crepata), baracchino della foto, bacheca | Meshy, rifiniti in Blender |
| Mesh dei tubi, tenda a strisce, moncone, lanterna, vetri, fiancata con oblò | per codice o Blender; texture che ci sono |
| Shader: `vetroresina`, `acrilico`, `mare_notte`, `pioggia_vuoto` | versione provata in `proto/` |
| Atlante di manine, metro delle altezze, graffi (2048) | `pastello.py`; graffi da ambientCG |
| Corpo del giocatore (ombra, stivali, foto) | uno solo per tutto il gioco: `corpo.tscn` di `mani` |
| Nove clip di lei | `tools/blender/medusa_inseguimento.py` |
| Gonfiabile a cigno, paperella che cade | i gonfiabili di oggi |
| Suoni: conta, risucchio, giunti a due velocità, tenda di gomma, pioggia sul vetro da dentro, vetro che cede, flash col condensatore, stampa, canticchio nel tubo | sintesi del gioco, Kenney CC0; `nave_colpo_lontano`, `gonfiabile_colpito`, `vento_loop` ci sono |

## 6. Cosa mi serve dagli altri

- **jilly_corpo:** `StrozzaTubo` e le nove clip (`tubo_tira`, `tubo_scatto`, `tubo_respinta`, `ombrello`, `braccia_aperte`, `chiama_dita`, `abbraccio_grata`, `ancora`, `foto`). **jilly_mente:** la stessa conta del magazzino; felice, mai arrabbiata, fino al tunnel.
- **meccaniche:** guarda dietro anche sul binario; «colpo» e classi dei bersagli; spinta del getto negli scivoli. **mani:** gambe sdraiate, la posa con la mano alzata per la foto, una lancia che non si deforma quando il campo visivo arriva a 76 gradi (le pipeline fino a 110 sono già scaldate).
- **atmosfera:** un solo lampo e un solo rollio (`nave_lampo`, `Mare.angolo(t)`), che valgano anche nella torre e sull'anello. **luce:** la tempesta entra dalla lanterna e non dagli oblò alti; i quattro fari che restano; nessuna luce vera nei tubi oltre alla sua. **acqua:** schizzo dell'arrivo in vasca, cascata dal moncone, scia dietro il giocatore. **materiali:** la vetroresina degli scivoli della torre uguale a quella dei tubi.
- **post_camera:** sfocatura radiale e gocce nel passaggio finale; nessun altro effetto mentre corri. **audio:** bus del tubo (riverbero corto, banda 300-1800 Hz per lei), i tre silenzi, la sigla con l'ultima nota.
- **bambini_squalo:** mano turchese sotto la paratia; i quattro in fila in cima a uno scivolo chiuso, a un lampo, come se aspettassero il turno. **regista:** 6 s di silenzio al portone, mano libera zero durante la corsa. **zone:** la stazione subito dopo resta il riposo lungo.
- **apertura:** l'anello al sole e la foto ricordo nello spot. **menu:** finito il capitolo, nella schermata dell'alba, la foto bagnata appiccicata al vetro. **interfaccia:** riepilogo coi due ritratti, due opzioni di movimento. **racconto:** il metro delle altezze, la bacheca.
- **tecnica:** col portone chiuso escono dalla memoria solo interni e tecnici (`sala_principale.gd:1018`): liberare anche la sala darebbe respiro a tutto il finale.

## 7. Trappole

1. **Non farne un filmato.** Sguardo, peso e getto restano sempre tuoi. L'unica camera mossa da noi è il cuscino: 0,45 s.
2. **Non farla vedere troppo.** Il viso intero nei tubi al massimo 14 secondi su 85. Il resto è luce, ombra, dita, gonfiore.
3. **L'occhio nel mare: mezzo secondo, una volta, mai nominato.** Se qualcuno propone di farlo tornare, no.
4. **Epilessia.** A 15 m/s gli anelli passano sei volte al secondo: due anelli vicini cambiano tinta, non luminosità (meno del 15% di scarto). «Riduci lampi» li fa di un colore solo.
5. **Niente musica d'azione.** Giunti, fiato, il suo canticchiare. La prima musica entra nella spirale e muore con l'acqua.
6. **Il ramo sbagliato non uccide.** Lo disse l'autore il 19 ottobre: le vie sbagliate devono avere un senso.
7. **Un sipario si passa solo chiuso**, con lo stesso orientamento e spostando insieme particelle e suoni. Mai in vista di una curva.
8. **La corda non bara mai verso il giocatore bravo.** Lei recupera al massimo 6 m/s, e lo si vede.
9. **Non riempire i tubi.** Un gonfiabile, tre ostacoli in tutto. La paura è la velocità con niente a cui aggrapparsi.
10. **SB1 non si allunga e non si urla.** Dopo due minuti di corsa, cinque secondi in cui non succede niente sono la cosa più forte che abbiamo.
