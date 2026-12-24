# Direzione tecnica: motore, prestazioni, memoria, strumenti, produzione

Reparto `tecnica`, 24 dicembre 2026, sulla 0.6.1 e su `lavoro/stupore` delle 20:32. Percorsi relativi a `godot/`. **(M)** misurato oggi in Godot 4.7.2 con Vulkan software: la memoria è esatta, i millisecondi valgono solo come rapporti. **(CI)** letto nei log della build 0.6.1. **(P)** provato con un prototipo. **(S)** stimato. Taglie: S un file, M un modulo, L una squadra intera.
Prove e prototipi in `/tmp/claude-0/s/039842774802/scratchpad/tecnica/`: `metriche.py`, `moduli/`, `banco/`, `retina/`. Da copiare in `labs/tecnica/` il primo giorno: lo scratchpad non dura.

## 1. Diagnosi
1. **Il gioco pesa più della scheda di chi lo gioca.** La scena principale, cioè sala, interni e tecnici insieme, occupa 4.062 MB di memoria video (CI, prova su Vulkan, 640×360); la scheda dell'autore ne ha 4 GB, e i documenti dicono ancora 2,2-2,4 (`docs/report/crash_spavento/LEGGIMI.md:56`).
2. **Una morte costa 645 MB e non li restituisce.** Prima 4.062, dopo la ricarica 4.707 e lì restano; i soli buffer passano da 442 a 765; picco 5.103. Gli oggetti sono gli stessi, 15.399 e 15.469 (CI, una morte sola: se cresce a ogni morte non lo sa nessuno). Capita dove si muore di più, torre e tunnel.
3. **Un terzo di quella memoria è luce che non si vede.** I `VoxelGI` tengono 1.282 MB anche ai preset che li spengono: `addons/grafica/impostazioni_grafiche.gd:462` nasconde il nodo e basta (M). Altri 360 sono posti vuoti nell'atlante delle sonde: 64 di serie, 14 usati (M). Per questo il menu, da solo, ne pesa 669.
4. **Il buio è piatto.** 254 viste misurate a preset alto: 134 fuori soglia, il 53% (M). Tunnel 93%, tecnici 76%, risalita 67% (`sottomarino_03.jpg`, `tecnici_02.jpg`). Lo stesso gioco, quando vuole, sa fare `acquari.jpg`: nero 35%, contrasto 65.
5. **La qualità si decide nella stanza sbagliata.** Al primo avvio si misura il corridoio del risveglio, la stanza più leggera, e si dà per buono per la sala e il fiume (`scripts/ui/menu/caricamento.gd:150`, `qualita_automatica.gd:15`). Dopo, più niente: se il gioco rallenta, rallenta e basta.
6. **Nessuno ha mai misurato una scheda vera.** Ogni millisecondo scritto nei documenti, compresi i miei, è una stima. Sommando quelle dei reparti la sala farebbe circa 16 ms su una RTX 3060 (S). Il tetto è 13.
7. **Si disegna anche quello che sta dietro i muri.** Niente occlusione, nessuna zona nascosta dietro una porta chiusa, nessuna luce che si spegne da lontano: 332 luci e 7.443 nodi nella scena della sala (M).
8. **Il primo avvio compila tutto sul momento.** La cottura degli shader è spenta. E accenderla non basta: la CI esporta con `--headless` (`build.yml:752`), e in quel modo Godot non cuoce niente, senza dirlo (M).
9. **Una fila sola per più di venti squadre.** Una candidata costa 125 minuti in circa 160 passi, uno dopo l'altro; 34 sono la prova su Vulkan, 17 il posizionamento (CI).
10. **Il pacchetto è quasi pieno.** L'exe è a 1.829 MB su 1.950. I reparti ne chiedono circa 720 (S, somma dei loro documenti): il doppio di quello che si può trovare.

**Da tenere:** `AttesaZone`, `AccensioneAPezzi`, il cambio di scena in due tempi, le regole dei thread, `Posa`, il controllo di posizionamento, i 148 file di test. È una base seria: il lavoro è toglierle peso, non rifarla.

## 2. La visione
> Il giocatore non deve vedere mai la macchina. Nessuna rotella, nessuno scatto, nessun nero senza un perché.
> La nave sembra intera, ma esiste solo dove guardi. Una porta ti si chiude alle spalle; dall'oblò vedi il corridoio da cui sei venuto, e le lampade muoiono una alla volta, dalla più lontana. L'acqua sale sul vetro. Qualcosa di rosa ci passa dietro, senza fretta.
> Noi stiamo liberando trecento megabyte. Lui capisce che si può solo andare avanti.
> E la macchina ricorda: ogni passo che hai fatto, ogni volta che le hai dato le spalle. Un'ora dopo, qualcuno te lo fa rivedere.

Seguo tutti i pilastri. Il quinto lo faccio diventare un cancello: **una vista illeggibile non esce, come non esce un oggetto sospeso.**

## 3. Interventi, in ordine di importanza

### 3.1 La dieta · S, la ricottura M · prima build, giorno zero
- **Vivi.** Terza morte nella torre. Oggi lì la memoria è oltre la scheda, il computer sposta texture avanti e indietro, e la fuga più bella del gioco diventa una serie di fotografie (S). Dopo: muori, riapri gli occhi, corri. Non ti accorgi di niente. È il punto.
- **Come.** Quattro tagli.

| Taglio | Dove | Memoria (M) | Si vede? |
|---|---|---|---|
| Sedici posti nell'atlante delle sonde | `project.godot`: `rendering/reflections/reflection_atlas/reflection_count=16`; mai più di 12 sonde accese insieme | −360 MB, menu compreso | no |
| Il rimbalzo si carica solo se il preset lo usa | `_applica_voxel_gi`: `data = null` quando `gi` è 0; per riaverlo, nel thread | −1.282 MB a basso e medio | no |
| Sala da 256 a 128, stanze da 128 a 64 | `look_sala.gd:588`, `look_interni.gd:239`, `look_tecnici.gd:502`, poi `tests/cuoci_gi_*.gd` | −970 MB ad alto e ultra | sala no: scarto medio 0,4 su 255. Stanze quasi: a 64 il rosso buca un tramezzo da 12 cm (`banco/gi_foglio.jpg`) |
| Una texture, un percorso | i 290 doppioni escono dal pacchetto ma si caricano due volte (M): `_customize_scene` in `esporta_senza_doppioni.gd` li fa puntare alla copia che resta | fino a −374 MB in tutto il gioco (S) | no |

- **La regola per tutti.** Il rimbalzo pesa per la griglia, non per la stanza: 526 MB a 256, 126 a 128, 31 a 64. Quindi **64 nelle stanze, 128 in una zona sola per volta**. Le cinque griglie nuove di `luce`, chieste a 128, farebbero 630 MB. I tramezzi sotto i 20 cm si ingrossano solo per la cottura. Si ricuoce **una volta**, coi colori veri di `materiali` (`Superfici.per_cottura()`) e la taratura di `luce`: tre squadre allo stesso tavolo.
- **Una scoperta per `luce`.** In una stanza col rimbalzo acceso la luce d'ambiente arriva per un quarto: da 0,05 a 0,40 l'immagine sale da 30 a 43, senza rimbalzo da 27 a 75; con `interior = true` zero (M). Lo stesso riempimento è molto più chiaro a basso che ad alto: chi ha la scheda migliore vede il gioco più nero. Si tara due volte.
- **La perdita alla morte.** `tests/collaudo/memoria_ripartenza.gd` con tre morti di fila: dopo la terza, memoria video entro 50 MB dalla prima, e la sala intera, non quella ridotta di oggi. Il conto degli oggetti non cambia e i buffer sì: si cercano per primi quelli creati da codice (griglie dell'acqua, particelle, mesh del getto).
- **Risultato.** Scena principale da 4.062 a circa 2.730 MB ad alto, 2.420 a basso e medio, senza togliere un oggetto. **Costo** GPU: meno di oggi. **Rischio 2.** **Prova.** Picco della prova su Vulkan; foglio di sei viste per griglia; `test_dieta.gd` (a `gi` 0 nessun dato caricato). **Tocca** niente di approvato. **Indietro** quattro valori; le cotture vecchie restano in `scartati/`.

### 3.2 Le fondamenta comuni · M · prima di tutto
- **Vivi.** Niente. Più di venti squadre lavorano nella stessa nave senza calpestarsi, e quello che giochi sembra fatto da una mano sola.
- **Come.** Una consegna, la prima che il coordinatore unisce, coi gusci che rispondono valori sicuri finché il padrone non arriva. Chi nel suo documento usa un altro nome si allinea a questi.

| Modulo | Padrone e file | Cosa si chiama |
|---|---|---|
| `Nave` (c'è) | atmosfera, `addons/grafica/nave/nave.gd` | `u`, `gradi`, `giu`, `richiamo`; segnali `lampo`, `tuono`, `onda`, `colpo` |
| `Regista`, `Vista` (ci sono) | regista, `scripts/regia/`, `scripts/game/vista.gd` | `chiedi(chi)`, `fatto(id)`, `progresso(id)`, `silenzio(s)`; `Vista.vede(nodo)`, `Vista.guarda(punto)` |
| `SensoDiLei` (c'è) | meccaniche, `scripts/player/senso_di_lei.gd` | `richiamo()`, `dove()`, `rumore(punto, forza, causa)` |
| `Lei` | jilly-mente, `scripts/creature/mente_lei.gd` | `punto_luce`, `vicinanza`, `vede()`, `segno(specchio, stato)` |
| `LinguaAcqua` | acqua, `addons/acqua/scripts/lingua_acqua.gd` | unica che scrive `water_lei` e `water_lei_stato` |
| `RegiaLuce`, `LuceDiLei` | luce, `scripts/luce/` | `SchedaLuce` per zona e stato; globale `lei_battito` |
| `Superfici` | materiali, `addons/superfici/` | `materiale(nome, zona)`, `per_cottura()` |
| `Lente`, `RegiaCamera` | post-camera | l'unico passaggio a schermo intero (livello 45); l'unica che scrive sulla camera |
| `Zone`, `Innesti`, `Occlusori`, `Bilancio` | tecnica, `scripts/zone/` | 3.3, qui sotto, 3.5, 3.8 |

- **`Innesti`** (P, 10 prove su 10, e 8 su 8 dal pacchetto esportato). Nessuno modifica la scena di un altro. Si lascia un file in `res://innesti/<zona>/<ordine>_<squadra>_<cosa>.tscn`; la zona, in fondo al suo `_ready`, chiama `Innesti.monta(self, &"sala")`. In F9 una riga per innesto: si spegne e si riaccende da lì.
- **Le stesse cartelle per il resto**, trovate da sole: `tests/squadre/<squadra>/test_*.gd`, `riscaldamento/<squadra>/*.tres`, `lingue/<squadra>.csv`, `docs/visione/bilanci/<zona>.json`. Così `build.yml`, `riscaldamento_shader.gd` e `testi.csv` non si toccano più.
- **Strati 3D, uno a testa:** 2 lancia; 11 doppio di lei nell'acqua (acqua); 12 monitor (regista, tecnica); 13 macchina fotografica (interfaccia, torre); 14 fosfene (tecnici); 15-20 già presi. Fisica 10: raggi dell'audio. Livelli a schermo: Lente 45, HUD 60, dissolvenza 120.
- **Costo** nullo. **Rischio 2:** nomi che divergono. **Prova** `test_fondamenta.gd`: rosso se due squadre dichiarano la stessa globale, lo stesso strato o lo stesso ordine di checkpoint. **Tocca** niente. **Indietro** ogni guscio ha il suo interruttore.

### 3.3 Le chiuse: in memoria c'è solo dove sei · L · prima build per le zone che esistono
- **Vivi.** Passi, e la porta si chiude: tonfo, 0,9 s. A 2 s ti volti. Dietro l'oblò il corridoio da cui vieni è acceso. A 2,5 si spegne la lampada in fondo. Poi quella prima. Poi quella prima ancora. A 5 l'acqua tocca l'orlo del vetro e sale. A 7 ci passa il rosa, da destra a sinistra. A 8 non si vede più niente, e sul vetro, dall'altra parte, si posa un palmo. Piano, come per salutare. Quando ti giri, la porta davanti è aperta.
- **Come.** La stanza è la «camera stagna» di `interfaccia` (`scripts/passaggi/camera_stagna.gd`); la macchina è nostra: `Zone`, autoload. `Zone.prepara(&"fiume")` carica nel thread, una zona per volta, e la accende a pezzi da nascosta; `Zone.e_pronta()` lo chiede la porta, che con `AttesaZone` resta chiusa finché non è vero; `Zone.libera(&"interni")` smonta a pezzi, dalle foglie; segnali `pronta`, `entrata`, `liberata(zona, mb)`. **Prima si libera, poi si carica.** Ogni zona ha una scheda: scena, scatola, cosa vede oltre le porte, memoria, tetti, sei punti da fotografare.
- **Nell'ordine.** (1) *Stiva leggera*: `Raccordo` e `ArredoRisalita` fuori da `tecnici.tscn`, 2,48 milioni di triangoli e 110 MB in meno dal primo minuto; `scala_pompe` ai tecnici. (2) Interni liberati quando cade la saracinesca (`interni`, 9), non alla torre come oggi (`scripts/game/sala_principale.gd:1018`). (3) Sala liberata al portone della torre. (4) Con le zone nuove, sala fuori anche durante fiume, infermeria e show: torna mentre sali la scala, **per la stessa strada di «Continua»**, che è già provata. Una chiusa è un «Continua» che nessuno vede.
- **L'oblò che affoga** costa 0,1 ms (S): un quadrato dietro il vetro con `livello` da 0 a 1 (`acqua_oblo.gdshader`), e le lampade spente in ordine di distanza. Una volta sola, alla prima chiusa dopo il blackout. Nelle altre si sente soltanto.
- **Rischio 4:** morti, salvataggi, F9. Ogni ripartenza passa da `Zone.prepara` con l'elenco delle zone vicine. **Prova.** `test_zone.gd`: dieci giri con un disco finto da 1, 8 e 30 s, memoria entro 50 MB dal giro prima; partenza da ogni checkpoint. **Tocca** «la porta resta chiusa finché è pronta» (25 ottobre), che resta. **Indietro** `Zone.libera_davvero = false`.

### 3.4 Zero scatti · M · prima build
- **Vivi.** Minuto 52, il canto muore. Mezzo secondo di silenzio. Lei esce. Quel mezzo secondo è la cosa più preziosa del gioco, e un blocco di 80 ms lo rompe: ti ricorda che hai davanti un computer. Non deve succedere mai, nemmeno la prima volta, nemmeno sul PC di chi l'ha appena scaricato.
- **Come.** `shader_baker/enabled=true` nei preset, ed esportazione **col renderer acceso**: `xvfb-run godot --rendering-driver vulkan --export-release` (Vulkan software basta, e cuoce anche per Windows). Quaranta shader: da 24,2 a 4,1 s di CPU al primo avvio, 0,7 MB l'uno (M); per il gioco circa 70 MB (S). Cuoce quello che trova in un file, quindi i materiali fatti da codice lasciano un campione `.tres` in `riscaldamento/<squadra>/`. `RiscaldamentoShader` resta, perché le pipeline finali le fa la scheda: un campione per fotogramma, 30 ms durante il caricamento, 6 durante lo spot (`menu`).
- **La regola.** A gioco avviato non si accendono né si spengono funzioni di un materiale (emissione, trasparenza, rilievo): si porta il numero a zero. MSAA, rimbalzo e SSR si accendono e si spengono solo dalle opzioni.
- **Costo** da uno a quattro minuti di esportazione in più (S). **Rischio 2.** **Prova.** Nella prova su Vulkan `PIPELINE_COMPILATIONS_DRAW` fermo a zero da quando sparisce il caricamento, zona per zona; i `.vulkan.cache` dentro il pacchetto. **Tocca** niente. **Indietro** un'opzione del preset.

### 3.5 Quello che non vedi non si paga · M · prima build
- **Vivi.** Il portone si alza, e la sala ti si apre davanti intera: cupola, piscina, quaranta metri di pioggia. È la stanza più grande del gioco e scorre come un corridoio. Il tempo risparmiato sui muri è quello che paga il suo occhio.
- **Come.** `rendering/occlusion_culling/use_occlusion_culling=true`, e `Occlusori.da_collisioni(radice)`: legge i muri dalle collisioni che ci sono già e ne fa un occlusore, saltando vetri, grate, reti, acqua. Al banco 607 oggetti diventano 171, e la porta aperta resta aperta (P). Poi: interni e tecnici nascosti dietro le porte chiuse (3-9 ms una volta sola, M); `distance_fade` alle luci, ombra a 16 m e luce a 40; `mesh_lod_threshold` 4 · 2 · 1 · 1; oggetti sotto i 30 cm in dissolvenza oltre i 18 m.
- **Pezzi e pesi giusti.** Arredi uguali in `MultiMesh`, muri e arredi fermi fusi per settore di 8-12 m: mai una stanza intera in un pezzo solo, o l'occlusione non toglie niente. Fino a 40 cm 2.000 triangoli, fino a un metro 6.000, oltre 15.000, chi recita 80.000. Oggi le rocce sono 282 da 40.040, cioè 11,3 milioni, e le lampade a muro 15.218 l'una.
- **Le ombre.** Una luce ferma con ombra, a regime, non costa disegni (M). Una che oscilla ridisegna tutto a ogni fotogramma: sei faretti che dondolano, 1.135 disegni e il 72% di tempo in più (M). **Al massimo due luci mobili con ombra.** `AreaLight3D` senza ombra vale da due a quattro omni: due in vista.
- **Rischio 3:** qualcosa che sparisce mentre lo guardi. **Prova.** `test_occlusione.gd`: 300 camere lungo la strada, con e senza; una differenza visibile è rosso. **Tocca** niente. **Indietro** un interruttore per voce.

### 3.6 Il banco degli scatti e il metro del buio · M · prima build, subito
- **Vivi.** Mai più quattro schermate nere di fila. In ogni punto della strada c'è una cosa da guardare, e un'altra che forse non vuoi guardare.
- **Come.** `tools/scatti <zona> [prima|dopo]`: sei punti dalla scheda della zona, dagli occhi del giocatore, 640×360, preset alto e basso, un foglio solo coi numeri sotto. Dentro ci sono `giro_parti.gd` e `parti_sala.gd`, oggi solo su `lavoro/collaudo-0500`: la sala per parti, più `LuciRisveglio`, mai oltre 12,2 GB; circa 17 s a vista (M). Il metro è uno solo: le classi C, L, B, N di `luce`, più le «sagome» (riquadri che si staccano dal vicino) del mio `metriche.py`; lo legge anche la griglia di `ricerca`.
- **Il cancello.** Ogni zona dichiara la classe dei suoi sei punti; fuori classe la CI è rossa. La N vale solo per una scelta di regia scritta nella scheda. **La strada vera:** il registratore della sezione 4 salva i percorsi delle prove, e si scatta dove passa un giocatore, non dove fa comodo a noi.
- **Costo** nullo. **Rischio 1.** **Prova.** Le 254 viste rifatte: dal 53% fuori soglia a meno del 10. **Tocca** niente. **Indietro** la soglia è un numero per zona.

### 3.7 Il Termostato · M · prima build
- **Vivi.** Hai un portatile. Lei esce, la pioggia si ferma a mezz'aria, il rosa attraversa mille gocce. E scorre. Non sai che dieci secondi prima, al buio, il gioco ha tolto un riflesso che non stavi guardando.
- **Come.** `scripts/game/termostato.gd` legge `viewport_get_measured_render_time_gpu`, media su 90 fotogrammi. Sopra 15 ms per 3 s scende di un gradino: SSIL spento, nebbia da 64 a 48, SSR da 64 a 32 passi, ombre lontane, scala 0,85. Sotto 10 per 60 s risale. Cambia solo quando non si nota: buio, porta, morte, giocatore fermo; mai mentre lei è fuori. I gradini si provano tutti nel riscaldamento, così non compilano niente.
- **Al primo avvio** la prova della qualità si fa dietro il nero su tre cartoline pesanti (sala, fiume, tunnel), non sul risveglio. Il nome della scheda decide la memoria: a 4 GB si parte senza rimbalzo.
- **Costo** 0,02 ms (S). **Rischio 3:** che si veda il gradino. **Prova.** `test_termostato.gd` con tempi finti; scatti gemelli prima e dopo ogni gradino, entro 3 punti. **Tocca** «qualità automatica» (4 novembre, scelta A): la allarga. **Indietro** `Termostato.attivo = false`, e una voce nelle opzioni.

### 3.8 La CI a ventaglio e i cancelli · M · prima build
- **Vivi.** Le correzioni arrivano in giornata, e quello che funzionava ieri funziona ancora.
- **Come.** *Rapida*, a ogni consegna di squadra: importazione pronta (c'è già), test propri e delle zone toccate, posizionamento, metro, bilancio; 15 minuti (S). *Intera*, solo su `lavoro/stupore` due volte al giorno e sulle candidate: sei lavori in parallelo dalla stessa importazione (logica, sala, tunnel, Vulkan, posizionamento, esportazione), da 125 a circa 45 minuti (S). La fila di oggi resta su `main` finché la nuova non ha dato lo stesso esito tre volte.
- **Cancelli.** `Bilancio.misura(zona)` conta luci, ombre, disegni, triangoli, texture e memoria: sopra il tetto di 3.10 è rosso, sopra l'80% giallo. Il limite relativo della prova su Vulkan («il fiume più il 10%») diventa assoluto: 2.800 MB ad alto e 2.400 a basso, a 640×360; a 1080p se ne aggiungono circa 200 (M).
- **Rischio 2.** **Prova** la stessa candidata nelle due file. **Tocca** niente. **Indietro** `build.yml` di oggi.

### 3.9 La borsa dei megabyte · S · prima build
- **Vivi.** Scarichi un file solo, doppio clic, ed è lì. Com'è sempre stato.
- **Come.** Il limite di 1.950 MB è nostro (`build.yml:765`); quello di GitHub è 2.147. Lo porto a **2.100**. Restano 271 MB; meno 70 di shader cotti, più circa 150 recuperati al netto della biblioteca di `materiali` (texture vecchie dei muri, rimbalzo cotto più piccolo, Polaroid da 31 MB a 1024): **350 MB da dividere** (S), la metà di quanto si chiede. Muri e pavimenti vengono dalla biblioteca, gli oggetti stanno a 1024. Chi sfora cede qualcosa di suo.

| fiume e rapide 75 | show, due parti 40 | tecnici e tessera 35 | infermeria e pozze 35 | interni 30 | bambini 25 | torre 25 | menu e apertura 20 | mani 15 |
|---|---|---|---|---|---|---|---|---|
| **audio 14** | **tunnel, stazione 10** | **meccaniche 6** | **Jilly 6** | **luce 5** | **sala 4** | **acqua 3** | **interfaccia 1** | **regista, atmosfera 1** |

- **Provato e scartato: Basis Universal.** Sul disco dimezza, in memoria raddoppia (5,3 MB contro 2,7 per una 2048 opaca) e si carica in 117 ms invece di 4-10 (M). **Tocca** niente. **Indietro** se non basta esce solo lo zip, com'è già previsto.

### 3.10 I tetti (S, finché nessuno misura una scheda vera)

| Per preset, a 1080p | Basso (0,67) | Medio | Alto | Ultra |
|---|---|---|---|---|
| Scheda di riferimento | 1050 Ti, 1650 | 1660 | RTX 3060 | RTX 4070 |
| Memoria video · GPU | 2,4 GB · 14 ms | 2,6 · 14 | 3,0 · 13 | 4,5 · 14 |
| Luci in vista · ombre ferme · mobili | 12 · 1 · 0 | 16 · 4 · 1 | 24 · 8 · 2 | 32 · 12 · 3 |
| Disegni · triangoli in vista | 900 · 1,0 M | 1.200 · 1,5 M | 1.500 · 2,2 M | 2.000 · 3,0 M |
| Particelle vive | 300 | 1.200 | 3.000 | 6.000 |

**I 13 ms dell'alto, divisi:** luce 4,0 (ne chiede 4,5: direzionale, rimbalzo, ombre, nebbia); geometria 2,4; acqua 1,6 (2,1); atmosfera 1,2 (1,8; fino a 2,0 nei nove secondi della grande onda); SSAO e SSIL 1,0; post 0,9; SSR 0,8; personaggi e mani 0,8; riserva 0,3. CPU: 7 ms sul filo principale. RAM: 2,5 GB (la sala oggi 2,2, M).

| Zona, ad alto | GPU ms | Luci · ombre | Disegni | Triangoli | Memoria sua, MB |
|---|---|---|---|---|---|
| Menu, spot | 9 | 14 · 3 | 500 | 0,8 M | 250 |
| Interni | 10 | 14 · 5 | 700 | 0,6 M | 250 |
| Sala, viva e al buio | 13 | 24 · 6 | 1.500 | 2,2 M | 900 |
| Tecnici, sala pompe | 11 | 16 · 5 | 900 | 1,2 M | 300 |
| Raccordo, magazzino, tessera | 12 | 14 · 3 | 900 | 0,9 M | 220 |
| Rapide, fiume, disegni falsi | 12 | 16 · 4 | 900 | 1,0 M | 300, a settori |
| Infermeria, pozze | 11 | 14 · 5 | 700 | 0,7 M | 220 |
| Quinte, show, deposito | 13 | 20 · 4 | 1.000 | 0,9 M | 250 |
| Torre, condotte | 12 | 20 · 6 | 1.200 | 1,5 M | 350 |
| Tunnel, stazione, portello | 11 | 14 · 4 | 900 | 1,0 M | 300 |

## 4. L'idea che nessuno si aspetta: i tuoi primi passi
Minuto 55, corridoio del personale. La corrente non c'è più da mezz'ora, ma sul banco un piccolo monitor in bianco e nero va. La spina è staccata: sta in una pozza, e la pozza è rosa.

È la sala, dall'alto, accesa: com'era la prima volta che ci sei entrato. Uno scatto ogni otto decimi di secondo, come le telecamere dei negozi. In cima all'immagine entra un uomo con la giacca chiara. Si ferma. Guarda a sinistra. Va verso il bar, ci ripensa, torna. E ti riconosci: non dalla giacca. **Sei andato proprio così.** Quei quattro passi a vuoto li hai fatti tu.

Al centro, nella vasca, la bambola. L'uomo le dà le spalle: nello scatto dopo lei ha la testa girata. L'uomo si volta: lei è come prima. Si rigira. Due braccia lunghissime escono dal pelo dell'acqua. Te lo ricordi: eri lì, a guardare il soffitto. Una mano si ferma a un palmo dal tuo cappuccio. Poi, piano, **ti raddrizza la cinghia dello zaino.** L'uomo si volta. Lei è nella vasca, ferma. Neve, e ricomincia. Sul vetro del monitor c'è il segno di un palmo bagnato, sempre nello stesso punto: quello da cui entri. Qualcuno l'ha accarezzato tante volte. È il filmino dei tuoi primi passi. Le mamme li tengono.

- **Perché funziona.** Non è una scena: è una prova. La regola del primo atto è «sta ferma finché la guardi», e per quasi un'ora hai creduto che non fosse successo niente. Il gioco ha i tuoi passi veri e i tuoi sguardi veri, e lei si muove **solo** negli scatti in cui le davi davvero le spalle. Non ti dà la caccia: ti sta adottando. Il monitor in diretta del `regista` (CAM 3) è la semina, questo è il raccolto. La frase da dire a un amico: «il gioco mi aveva registrato, e lei era sempre dietro di me».
- **Come.** `scripts/regia/testimone.gd`: posizione, sguardo, altezza e lancia dieci volte al secondo, dal primo passo in sala alla botola; 14 byte a campione, meno di 100 KB. Sceglie i 40 secondi con più voltate vicino alla vasca. Il nastro si gira **mentre la sala è ancora in memoria**, dietro la botola che si chiude: 48 scatti da 320×180 da una camera fissa, uno ogni tre fotogrammi, col corpo di `mani` sui campioni e una seconda bambola sullo strato 12, che vede solo quella camera. Si accostano sulla scheda con `DrawableTexture2D.blit_rect` (P, nel prototipo della retina: nessuna rilettura) in un foglio 1920×1440, poi un file da circa 300 KB in `user://`.
- **La bassa cadenza è il trucco:** fra uno scatto e l'altro il movimento non si vede, quindi niente animazioni. Bastano otto pose.
- **Onestà.** Chi non le ha mai dato le spalle trova solo neve. Non si spiega, non si obbliga, si passa anche senza guardare. Lei non esce dall'acqua: ne escono le braccia. Se il regista aveva girato un oggetto fuori vista, nel nastro si vede chi è stato.
- **Taglia M. Costo** zero in gioco; 2 ms ogni tre fotogrammi per due secondi e mezzo, a schermo chiuso (S); 11 MB solo mentre lo guardi. **Rischio 3:** che non ci si riconosca; per questo il pezzo scelto comincia sempre dalla porta. **Prova.** `test_nastro.gd`: 500 percorsi a caso, mai una posa cambiata con lei nel cono registrato (`Vista`); foglio dei 48 scatti; tre persone che riconoscono la propria strada. **Tocca** niente. **Indietro** `Testimone.attivo = false`: neve.
- **E serve anche a noi:** lo stesso registratore dà alle squadre percorsi veri da rifare in collaudo, col metro del buio passo per passo.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Otto pose della bambola per il nastro, due con le braccia fuori quattro metri | `jilly_corpo`, sull'armatura che c'è |
| Corpo del giocatore da fuori; banco e monitor | `corpo.tscn` di `mani`, lo stesso di CAM 3; `hq_monitor_crt` dei tecnici con lo shader VHS dello spot, tavolo da Poly Haven |
| Occlusori, schede delle zone, campioni per il riscaldamento | script, dalle collisioni e dalle scene che ci sono |
| Rimbalzo di sala, interni e tecnici ricotto a 128 e 64 | `tests/cuoci_gi_*.gd`. Nessun modello Meshy, nessuna texture nuova |

## 6. Cosa mi serve dagli altri, chi possiede cosa, in che ordine si unisce
- **luce:** griglie a 64, al massimo 28 luci per volume, due tarature del riempimento, 4,0 ms invece di 4,5. **materiali:** biblioteca unica, colori di cottura, texture vecchie fuori dal pacchetto. **interfaccia:** la camera stagna per prima, con un oblò verso dietro. **interni:** la saracinesca che cade. **meccaniche, torre_inseguimento:** la ripartenza sul posto, che toglie la ricarica dopo la morte. **acqua:** le 12 masse più vicine, non le prime 12. **post_camera:** ogni effetto portato a zero, non staccato. **atmosfera:** 1,2 ms.
- **regista:** il posto del nastro nella curva e il silenzio prima. **jilly_corpo, mani:** pose e corpo. **racconto:** il sì al filmino. **audio:** ronzio del monitor, acqua che sale dietro il vetro. **zone, rapide, risalita_fiume, show_vasca:** settori, e una scheda per zona dal primo giorno. **menu, apertura:** 9 ms, la sala nel thread durante lo spot. **jilly_mente, bambini_squalo, infermeria_pozze, tecnici_tessera:** un campione `.tres` per ogni materiale fatto da codice.

| Squadra | È padrona di |
|---|---|
| tecnica | `project.godot`, `export_presets.cfg`, `.github/`, `tools/ci`, `tools/scatti`, `scripts/zone/`, `game.gd`, `attesa_zone`, `accensione_a_pezzi`, `riscaldamento_shader`, `impostazioni_grafiche`, `qualita_automatica`, `strati` |
| luce · atmosfera | `look_*.gd`, `neon`, `luce_emergenza`, `luci_bianche`, `scripts/luce/`, `ambiente_*.tres`, i file cotti `gi/` · `addons/grafica/nave/`, `tempesta`, cielo, vapore, gocce, nebbia viola |
| acqua · materiali · post_camera | `addons/acqua/`, `shaders/water_*` · `addons/superfici/`, `shaders/interni`, `shaders/tecnici`, `godot_vram_textures.py` · Lente, LUT, glitch, `RegiaCamera` |
| jilly_corpo · jilly_mente | `assets/models/medusa/`, `medusa_*.gd`, `morbidezza_lei`, tentacoli · `mente_lei`, `acqua_di_lei`, `lei_*.gd`, `oblo_lei`, `stato_lei` |
| bambini_squalo · regista | `bambino*.gd`, `squalo_*` · `scripts/regia/`, `vista.gd`, checkpoint e salvataggi in `game_state.gd` |
| mani · meccaniche | `scripts/player/corpo`, `lance_rig`, `scripts/interaction/` · `player.gd`, `water_pack`, getto, `scripts/water/`, `enigma_*` |
| audio · interfaccia · menu | `addons/audio/` · HUD, tasti, opzioni, `lingue/`, `scripts/passaggi/` · `scripts/ui/menu/`, spot |
| una per zona | la propria scena e il proprio script; tutto il resto entra da `innesti/` |

**I treni.** Due al giorno, a ore fisse, ordine fisso; sale chi è verde in *rapida*, gli altri aspettano il prossimo. (0) tecnica; (1) materiali, acqua, atmosfera, luce, post_camera; (2) corpo, mente, mani, meccaniche, bambini, audio, regista; (3) menu, apertura, zone che esistono; (4) zone nuove; (5) dieta finale, misure, collaudo. Ogni squadra riprende `lavoro/stupore` dopo ogni treno: due giorni senza unire sono due giorni di conflitti.
**Il mio ordine di lavoro.** I primi due tagli di 3.1 e 3.2; 3.6; 3.8 *rapida*; stiva leggera; 3.4; 3.5; ricottura; resto del 3.3; 3.7; i primi passi.

## 7. Trappole: cosa non fare
- **Aggiungere senza togliere.** Ogni consegna dice quanti MB, luci e disegni entrano e quali escono. **Fidarsi dei millisecondi di llvmpipe**, o dei miei: valgono i rapporti e i conteggi.
- **Cercare nell'albero a ogni fotogramma.** `find_children` e `get_nodes_in_group` mai in `_process` o `_physics_process` (oggi `scripts/mechanisms/fiume_lento.gd:242`): lo controlla la CI con un grep.
- **`SubViewport` accesi**, o con l'atlante d'ombra di serie: anche a 320×180 costa 72 MB (M). `UPDATE_ONCE` o spenti, e `positional_shadow_atlas_size = 0` se non servono ombre. **Decal oltre i 512 px:** l'atlante non è compresso, dodici da 1024 fanno 170 MB, da 2048 fanno 512 (M).
- **Thread furbi.** Uno alla volta, mai aspettarli dal filo principale, niente GDScript senza tipi, niente globali degli shader scritte da lì. **Rompere `sala_principale.gd` in dieci per eleganza:** si svuota con gli innesti, un pezzo per volta, coi test verdi.
- **Di Godot 4.7.2 usiamo** cottura degli shader, occlusori, `distance_fade`, `AreaLight3D` senza ombra, `DrawableTexture2D`, SSR a mezza risoluzione, faretti con `light_projector` (vogliono l'ombra accesa), `MultiMesh` con le globali della nave, `TwoBoneIK3D`, SMAA a 0,02. **Non usiamo** `LightmapGI` (non si cuoce da script), SDFGI (muri sottili, luce che passa), HDR in uscita, VRS, TAA e FSR2 di serie (pioggia e buio lasciano scie), D3D12 di serie.

| Rischio | Come si spegne |
|---|---|
| Memoria oltre i 4 GB | 3.1 prima di ogni modello nuovo; cancello assoluto in CI; tre morti di fila |
| Nessuna misura su una scheda vera | tetti prudenti, Termostato, preset basso sempre fotografato |
| Conflitti fra più di venti squadre | innesti, un padrone per file, due treni al giorno |
| Ripartenze e salvataggi rotti dalle chiuse | la strada di «Continua» per tutto; partenza da ogni checkpoint in *rapida* |
| Exe oltre il limite | la borsa; poi il solo zip |
| La sala che uccide la macchina delle squadre | per parti, sotto 12,2 GB, un processo alla volta dietro `render.lock` |
| La luce diversa dopo la ricottura | una sola, con luce e materiali allo stesso tavolo, sei viste prima e dopo |
| Troppe idee belle insieme | una scena madre per zona; se i tetti non bastano si taglia una scena, non la fluidità |
