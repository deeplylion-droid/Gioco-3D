# Attese sul thread principale: la regola

**Sul thread principale non si aspetta mai un compito del pool o un caricamento nel thread prima che sia finito. Si aspetta a fotogrammi.**

```gdscript
# così sì: il gioco continua a girare finché il compito non ha finito
while not WorkerThreadPool.is_task_completed(compito):
	await get_tree().process_frame
WorkerThreadPool.wait_for_task_completion(compito)   # ormai è finito: non blocca

# così no: se il compito non ha finito, il thread principale resta fermo qui
WorkerThreadPool.wait_for_task_completion(compito)
```

Vale per `WorkerThreadPool.wait_for_task_completion`, `wait_for_group_task_completion`, `Thread.wait_to_finish`, `Semaphore.wait()` e `ResourceLoader.load_threaded_get`. Per i caricamenti si guarda prima `load_threaded_get_status(...) == THREAD_LOAD_LOADED`.

## Perché

Un compito nel pool che tocca il RenderingServer (per esempio `Mesh.get_faces()`, `create_convex_shape()` o `surface_get_arrays()`, che leggono gli array della mesh) aspetta a sua volta il thread principale. Nel progetto il rendering gira sul thread principale. Se il principale è fermo ad aspettare quel compito, si aspettano a vicenda e il gioco si congela per sempre, senza errori e senza crash.

È successo davvero, dalla 0.3.25 alla 0.4.0:
- `sala_sottomarino.gd`, `aspetta_facce()`, aspettava senza condizioni i compiti «facce di un arredo» (`mesh.get_faces()` nel pool, commit a8d7fc57);
- al primo avvio (profilo nuovo, preset alto, pool occupato dalle compilazioni delle pipeline) i compiti partivano tardi e il gioco restava fermo nella schermata di caricamento.

Lo ha trovato la Prova su Vulkan (`primo_avvio` rosso dal 10 novembre, sempre «tempo scaduto, gioco vivo»). La diagnosi del 17 dicembre, su `lavoro/controllo-vulkan` (run 50059453096), ha mostrato:
- il backtrace di tutti i thread: il principale fermo in `wait_for_task_completion`, l'unico worker occupato fermo dentro il motore;
- la CPU del processo ferma per minuti.

È una corsa: su un PC veloce quasi sempre il compito finisce prima, su uno lento no.

## Il controllo della CI

`tools/ci/controllo_attese.py` (passo «Attese bloccanti sul thread principale» di build.yml, senza Godot, pochi secondi) cerca quelle chiamate in `godot/` (tranne `tests/`). Cade se ne trova una in una funzione che non è in `tools/ci/attese_ammesse.txt`.

Chi aggiunge un'attesa nuova:
1. la scrive a fotogrammi come sopra (poi la `wait` finale non blocca più), oppure si assicura che il compito non abbia bisogno del thread principale (solo conti su array già pronti: niente RenderingServer, niente albero, niente `load`, niente istanze di scene);
2. aggiunge all'elenco una riga `file | funzione | perché non può bloccarsi`, senza numeri di riga.

Le righe dell'elenco che non trovano più niente nel codice si stampano, e si possono togliere.

Il controllo stesso si prova con `python3 tools/ci/controllo_attese.py --prova`: sui file di `tools/ci/prove/attese/` deve trovare tutte e sole le righe segnate `# NON AMMESSA`.

## Casi provati

Due `load_threaded_get` chiamate col caricamento ancora in corso sono state provate a rompere con `tests/thread/prova_attese_forse.gd`. La prova chiede i file da capo, tiene il pool occupato da compiti finti e chiama subito la `load_threaded_get` sul thread principale. Esiti del 17 dicembre, col renderer vero (Vulkan llvmpipe):

- **Il primo suono, `addons/audio/audio.gd` `_prendi`: sicuro.** 20 corse su 20 senza blocchi; il principale aspetta solo che il pool si liberi (3,1 s al massimo). Caricare un ogg non ha bisogno del thread principale. È nell'elenco dei casi ammessi.
- **Le stanze della risalita, `risalita_gioco.gd` `_carica_subito`: si bloccava, raramente; corretta.** È un'attesa delle tre stanze più 330 risorse.
  - Si è bloccata 1 volta su 33 corse. Nel blocco il thread principale era fermo nel ciclo d'attesa di `load_threaded_get`, e l'unico worker occupato era fermo dentro un caricamento ad aspettare il thread principale.
  - Corretta il 17 dicembre (`lavoro/correzione-blocco-risalita`): se il thread sta ancora caricando, `_carica_subito` non fa niente e si riprova al fotogramma dopo; poi ritira solo le richieste `LOADED`. `carica_subito()` (strumenti e test) aspetta a fotogrammi con `await`.
  - Lo stesso modo d'attesa, provato a rompere (`prova_attese_forse.gd risalita_a_fotogrammi`): 100 corse, 0 blocchi.
  - Il test `test_risalita_ripartenza_thread.gd` (CI) controlla che le stanze non arrivino prima che il thread le dia per caricate.

## Seconda regola: un compito che ha bisogno del thread principale non tiene un posto a bassa priorità

Il pool fa girare insieme al più `thread × low_priority_thread_ratio` compiti a bassa priorità: nel progetto il rapporto è quello predefinito, 0,3, quindi con 4 thread **un solo posto**. A bassa priorità ci sono anche i caricamenti nel thread di `ResourceLoader` (`load_threaded_request`, e il `load()` normale di un file già chiesto nel thread).

Un compito che tocca il RenderingServer (gli array delle mesh, come sopra) ha bisogno del thread principale per finire. Se tiene il posto a bassa priorità, tutti i caricamenti nel thread e gli altri compiti a bassa priorità aspettano in fila dietro di lui, e il principale che ne aspetta uno aspetta anche lui.

Quindi questi compiti si mettono **ad alta priorità**:

```gdscript
var id := WorkerThreadPool.add_task(lavoro.esegui, true, "facce di un arredo")   # true: alta priorità
```

Gli altri compiti, quelli che fanno solo conti su array già pronti, possono restare a bassa priorità.

È così dal 17 dicembre (`sala_sottomarino.gd`, `_nuovo_compito`: le facce degli arredi e l'involucro della lampada). Prima i compiti del tunnel erano 6 a bassa priorità, in fila sul posto unico, e un caricamento chiesto mentre giravano aspettava tutta la fila. Lo prova `tests/test_tunnel_posto_bassa.gd`, in CI: i compiti del tunnel vengono ritardati apposta di 500 ms ciascuno, poi il principale fa un caricamento nel thread e lo aspetta subito. Prima aspettava 3 s, ora al più un giro (0,5 s).

## Terza regola: un'attesa a fotogrammi in un ciclo controlla di essere ancora nell'albero

Un nodo che può uscire dalla scena (una zona scaricata, una morte, il ritorno al titolo) e che in un ciclo fa `await get_tree().process_frame` si interrompe con un errore appena è fuori dall'albero: `get_tree()` è nullo («Invalid access to property or key 'process_frame' on a base object of type 'null instance'»). La funzione resta a metà: i compiti nel thread non vengono aspettati, le luci e le viste temporanee non vengono liberate.

Quindi, in ogni ciclo con un'attesa a fotogrammi:

```gdscript
# così sì, se il lavoro si può lasciare: finisce pulito
for i in fotogrammi:
	if not is_inside_tree():
		break        # (o return, se non c'è niente da liberare dopo)
	await get_tree().process_frame

# così sì, se il lavoro va finito comunque (per esempio dei compiti nel thread da aspettare)
while not WorkerThreadPool.is_task_completed(compito):
	await (Engine.get_main_loop() as SceneTree).process_frame
```

È successo il 17 dicembre, nel collaudo della 0.5.0 (test_continua): `SalaTorre._prepara_triangoli_luci` con la torre già scaricata. Con l'oblò tolto a metà del suo giro di preparazione, la luce rosa restava accesa sulla camera del giocatore.

Il controllo `tools/ci/controllo_attese_albero.py` è nel passo di build.yml «Attese a fotogrammi nei cicli fuori dall'albero». Gira senza Godot, in pochi secondi. Cerca ogni `await get_tree()` dentro un `for` o un `while`. Cade se il ciclo più interno non contiene `is_inside_tree()` e non aspetta da `Engine.get_main_loop()`.

Ne restano fuori:
- gli autoload, che sono sempre nell'albero;
- i test, gli strumenti e le prove, che sono la radice della loro scena.

I casi sicuri per altre ragioni vanno in `tools/ci/attese_albero_ammesse.txt`, con la riga «file | funzione | perché». Il test `tests/test_attese_fuori_albero.gd` toglie il nodo dall'albero a metà attesa nei quattro casi corretti. Uno di questi, le pose di lei del tunnel, si prova solo col renderer vero.

## Quarta regola: un compito del pool non chiama mai il RenderingServer per avere dati indietro; dove non si può evitare, uno solo alla volta

L'alta priorità non basta. Un compito che chiede gli array di una mesh (`get_faces()`, `create_convex_shape()`, `surface_get_arrays()`) tiene un thread del pool finché il thread principale non gli risponde. Il renderer, sul principale e dentro il suo mutex, a volte aspetta una compilazione di pipeline nel pool (un disegno o la liberazione di uno shader che ne ha bisogno subito). Se in quel momento tutti i thread del pool sono tenuti da compiti che aspettano il principale, la compilazione non parte mai: fermo per sempre.

È successo sulla candidata 0.5.0 (b69b925a, 17 dicembre): `test_tunnel_posto_pipeline.gd` rosso sul runner. In locale, col pool forzato a 2 thread, si blocca al primo giro; a 3 e a 4 no. I compiti del tunnel erano 6 insieme (4 «facce di un arredo» e 2 «involucro lampada»).

Quindi:
- un compito del pool lavora **solo su dati già pronti**: gli array delle mesh si prendono sul principale e al compito si passano i dati;
- dove non si può ancora evitare, **un solo compito alla volta** che chiama il RenderingServer. Così, con qualunque pool da 2 thread in su, una compilazione in coda trova sempre un thread libero.

Nel tunnel (`sala_sottomarino.gd`, `_avvia_involucri` e la classe `_Fila`) tutti e 6 i lavori stanno in **un compito solo**, uno dopo l'altro. Ogni lavoro segna lo stesso compito, che si aspetta una volta sola: `_aspetta_compito` salta quelli già chiusi, e `compito_finito()` al posto di `is_task_completed` non scrive «Invalid Task ID» su un compito chiuso.

Lo prova `tests/test_tunnel_posto_pipeline.gd`, in CI col pool a 4 thread e a 2 (con 2 giri; `override.cfg` scritto nel passo e poi tolto):
- stampa i processori e i thread del pool;
- stampa il tempo di ogni tappa del giro;
- la guardia scatta su «nessuna tappa nuova da 240 s», così distingue il principale fermo da un giro solo lungo (una tappa sopra i 90 s resta verde ma scrive «tappa lenta»);
- controlla che non ci sia mai più di un compito del tunnel aperto.

Con `PRIMA=1` (compiti a bassa priorità) il test si deve ancora bloccare. La soluzione definitiva, cioè involucri e facce salvati su file e nessun lavoro a gioco avviato, è nella lista della revisione.

## Quinta regola: i caricamenti nel thread non occupano mai tutto il pool

**Si chiede al thread solo con `Game.carica_in_thread`, e lo stato si guarda solo con `Game.stato_thread`.** Mai `ResourceLoader.load_threaded_request` e `load_threaded_get_status` direttamente, se il file può contenere mesh o materiali.

Quando un caricamento nel thread legge una mesh, Godot 4.7.2 prepara subito le pipeline dei suoi materiali e per ogni shader chiede `ShaderRD::version_is_valid`. Se lo shader è ancora da compilare, il primo che lo chiede tiene fermo il suo mutex e aspetta la compilazione, che è un lavoro del pool. Gli altri caricamenti che vogliono lo stesso shader aspettano il mutex. Se i thread del pool sono tutti caricamenti in questa situazione, nessuno resta a compilare: il gioco si ferma per sempre, senza errori, e appena il principale tocca quello shader si ferma anche lui.

I caricamenti sono compiti a bassa priorità, e di serie con 4 thread ne girerebbe uno solo; ma ogni volta che uno aspetta un file che sta già leggendo un altro, il pool ne fa partire un altro ancora. Con centinaia di file chiesti insieme arrivano a occuparlo tutto.

L'ha trovato il collaudo il 25 dicembre 2026 («Continua» sulla 0.8.1; tracce in `docs/griglia/cand_081b_stallo/` sul ramo `lavoro/griglia`). Le prove dello stesso giorno, con 4 thread, llvmpipe e la cache degli shader vuota:
- dal progetto si ferma quasi sempre, nella 0.8.1 come nella 0.8.0;
- dal pacchetto esportato no, perché gli shader sono già cotti (`shader_baker` nei preset, 497 file) e la compilazione non parte. Senza cottura (un'esportazione fatta con `--headless`, un driver diverso da quello del progetto) il rischio torna;
- senza schermo non succede mai: lì gli shader non si compilano.

Quindi `Game.carica_in_thread` dà al thread al più `Game.insieme` file per volta (uno in meno dei posti a bassa priorità: decima regola) e tiene in fila gli altri nell'ordine in cui sono stati chiesti. Finché un file è in fila, `Game.stato_thread` dice «in corso» e il `ResourceLoader` non ne sa niente. Immagini, suoni e dati della GI non passano dalla fila: non hanno shader. Lo prova `tests/test_caricamenti_insieme.gd`.

## Sesta regola: mentre i thread caricano, il thread principale non legge file con `load()`

**Quello che serve a chi gira sul principale si chiede prima con `Game.carica_in_thread` e si aspetta a fotogrammi. `load()` va bene solo per un file già letto e tenuto da qualcuno, che esce dalla memoria e non dal disco.**

`load()` dal principale, se un thread sta leggendo quel file (o uno dei file che usa), resta fermo in un ciclo del motore che non fa altro: non svuota la coda dei messaggi e non risponde al `RenderingServer`. Se quel thread intanto ha bisogno del principale, si aspettano a vicenda e il gioco si ferma per sempre, senza errori. Un thread ha bisogno del principale più spesso di quanto sembra: per esempio quando legge un file che usa uno shader con un `#include`, se quello shader l'aveva chiesto qualcun altro e nessuno l'ha ancora ritirato (`ResourceLoader::_load_complete_inner` manda al principale i collegamenti fra le risorse, e aspetta che li abbia fatti).

L'ha trovato `test_menu` il 31 dicembre 2026: «Nuova partita» premuta appena si vede il titolo e lo spot saltato. La precarica aveva chiesto gli shader del tunnel e poi il file dei campioni che li usa; il riscaldamento apriva lo stesso file con `load()`. Si fermava due volte su tre. Il ciclo di `load_threaded_get` è diverso (lì il principale risponde), ma non se la chiamata parte da un `call_deferred`: a fotogrammi è l'unico modo sempre sicuro.

Quindi:
- i file dei campioni stanno tutti in `RiscaldamentoShader.file_dei_campioni()`: chi li usa li chiede ai thread e li aspetta, e solo dopo chiama le funzioni che li leggono;
- lo spot, la schermata di caricamento, le opzioni e i comandi si aprono dal titolo dopo `PrecaricaSala.aspetta_le_prime()`, o guardando prima `Game.stato_thread`.

Lo prova `tests/squadre/tecnica/test_carica_senza_fermarsi.gd`: fa la strada dal titolo alla sala con una spia fra i lettori del motore, e cade se il principale legge un file da solo mentre i thread sono al lavoro. Per vedere chi li legge e da che riga c'è lo strumento `tests/chi_carica.gd`.

## Settima regola: nel pool non si compila nessuno script

**Le scene e gli script si chiedono sempre con `Game.carica_in_thread`: prima un thread solo, fuori dal pool, compila gli script che servono (`scripts/game/compila_script.gd`), poi il pool legge la scena.**

In Godot 4.7.2 chi compila uno script (`GDScriptCache::get_full_script`) tiene chiuso il lucchetto degli script finché non ha finito. Se lo script precarica una scena che un altro thread sta già leggendo, aspetta in un ciclo che non lo riapre (`ResourceLoader::_run_load_task`); e se dentro quella scena c'è uno script ancora da compilare, l'altro thread aspetta il lucchetto. Nessuno dei due va avanti: il caricamento resta fermo per sempre, senza errori, col gioco che gira.

Non servono due richieste: anche con una sola, il motore mette nel pool ogni scena precaricata e poi la legge lui, e se un altro thread arriva prima di lui si fermano. In un progetto minimo, con 8 thread nel pool:
- una scena con uno script, e uno script che la precarica, chiesti insieme: fermi 6 volte su 6;
- uno script solo che precarica 300 scene con uno script ciascuna: fermo 5 volte su 6, cioè una volta ogni 150-200 scene precaricate.

Succede solo dove il pool fa due caricamenti insieme: i posti a bassa priorità sono il 30% dei thread, quindi da 7 thread in su. **Sulle macchine della CI, con 4 thread, non si vede mai; su quasi tutti i PC di chi gioca sì.** Nella 0.8.2 non poteva succedere, perché gli script si compilavano quasi tutti all'accensione, sul principale (4,7 secondi di attesa prima del titolo).

Con un compilatore solo il lucchetto nel pool non serve più a nessuno: quando una scena ci arriva, i suoi script sono già in memoria.

Lo provano `tests/squadre/tecnica/test_script_nei_thread.gd` (con 12 thread nel pool; con `--come-prima` si ferma) e `test_carica_senza_fermarsi.gd`, che dal titolo alla sala cade se un thread del pool legge anche un solo `.gd`.

La settima regola con tanti processi veri: `tools/ci/robustezza.sh <thread> <nuova|corsa|continua|f9> <quante>` fa partire tante partite di chi ha fretta, ognuna da un processo nuovo e coi thread di chi gioca. Prima di una build che tocca i caricamenti si lancia con 12 e con 16.

## Ottava regola: la sala non nomina le zone lontane

**Torre, condotte, tunnel, fiume, infermeria, pozze, show e deposito si caricano per percorso, mai per nome (`class_name`, `preload` dello script, tipi delle variabili), da nessuno script che si legge con la sala o prima.**

In GDScript chi nomina una classe la compila, con tutte quelle che nomina lei. Il 31 dicembre 2026 la sala, prima di aprirsi, compilava 270 script e 85.000 righe: ne servivano 34.000. Metà dell'attesa dopo «Nuova partita» era questa. Basta una riga: `if st is StazioneTunnel`, in uno script della regia, si portava dietro tutto il tunnel, 16.000 righe.

Quindi:
- una misura o una costante che serve a due zone sta in un file piccolo a parte (`MisureStanze`, `CampioniTorre`, `ZonaVasca.ORDINI`);
- un nodo di una zona lontana si riconosce da un segnale o da un metodo suo (`has_signal`), e la variabile che lo tiene è un `Node3D`;
- gli script delle zone lontane li compila un thread solo, `ZoneLontane` (`scripts/game/zone_lontane.gd`): in una partita nuova appena la sala è entrata, dietro la schermata di caricamento, per chi resta al titolo già lì, e per chi continua o usa F9 dalla sala pompe in poi **prima di entrare**. Lo stato salvato rimette in piedi quelle zone subito, sul thread principale: compilate lì fermerebbero tutto, e col compilatore al lavoro ci si potrebbe fermare per sempre;
- chi carica con `load()` uno script lontano durante il gioco guarda prima `Game.script_pronti([...])`, e se non è pronto riprova al fotogramma dopo.

Lo prova `test_carica_senza_fermarsi.gd`: entrati in sala, nessuna zona lontana è in memoria, e poi arrivano tutte da sole senza che il principale legga niente. Se cade dice chi è tornato.

## Nona regola: il livello non si cambia mai con un caricamento ancora in corso, per quanto lento sia

**Prima di liberare un livello si passa sempre da `Game.aspetta_caricamenti`, che aspetta finché la coda dei thread si muove. Un limite in secondi da quando si è cominciato ad aspettare non va bene: su un PC lento scade.**

Nel pool i caricamenti stanno nella stessa coda, a bassa priorità, delle pipeline che Godot compila in sottofondo, e con 4 thread quella coda ha un posto solo. La prima volta che si vede la torre ne arrivano più di 800 insieme: i file del tunnel, chiesti subito dopo, restano in fondo alla coda anche per minuti. Il gioco intanto gira e non si nota niente.

Nella 0.9.0 una morte in quel momento aspettava 60 secondi e poi ripartiva lo stesso, e il gioco si fermava per sempre. Le tracce (run 52946433009) dicono dove: il principale liberava la sala vecchia, e per liberare un materiale il renderer aspetta le sue pipeline ancora in coda; l'unico posto a bassa priorità ce l'aveva un caricamento, fermo ad aspettare il renderer. Con 8 thread non succede (due posti, e la coda finisce prima); nella prova del collaudo non si era visto perché lì, senza le prime pipeline da compilare, la coda è vuota.

Adesso `aspetta_caricamenti`:
- aspetta finché qualche file avanza, o finché la coda non è arrivata a un compito vuoto messo in fondo (`segno`): prima di allora davanti ai file c'è ancora lavoro;
- conta il limite di chi la chiama (30 o 60 secondi) da quando non si muove più niente, e solo allora si arrende, scrivendo quale file è fermo;
- in tutto non passa mai `ATTESA_ULTIMA` (15 minuti). Dopo un secondo e mezzo a schermo c'è la spia «Caricamento…».

E un file che carica da tanto non cede più il suo posto agli altri: con la coda lenta i posti scadevano uno dopo l'altro e si arrivava a 19 caricamenti insieme.

Lo prova `tests/squadre/tecnica/test_ripartenza_coda_lenta.gd`, che tiene ferma la coda con un tappo. Per vederlo col gioco vero: la «Prova su Vulkan» della CI, o un giro di scatti con la riga `torre | | gioco | --partenza=torre --preset=basso --riscaldamento-base --senza-riscaldamento --muori-dopo=5 --fotogrammi=60 --resta=20` (`tools/ci/scatti.py`): le righe PROVA dicono quali file si stanno caricando, e se il gioco resta fermo tornano le tracce di tutti i thread.

## Decima regola: i caricamenti lasciano sempre un posto alle pipeline

**I posti a bassa priorità del pool sono la metà dei thread (`threading/worker_pool/low_priority_thread_ratio=0.5` in `project.godot`), e i caricamenti ne usano al più uno in meno (`Game.insieme`).**

Il blocco della nona regola non ha bisogno di una morte. Basta che il principale aspetti una pipeline che è in coda (perché libera un materiale o disegna una mesh appena arrivata) mentre tutti i posti a bassa priorità li tengono caricamenti di mesh, che a loro volta aspettano il renderer. Col rapporto di serie, 0,3, fino a 6 thread il posto è uno solo: un caricamento qualunque bastava a occuparlo.

| Thread del pool | Posti con 0,3 | Posti con 0,5 | Caricamenti insieme |
|---|---|---|---|
| 4 | 1 | 2 | 1 |
| 6 | 1 | 3 | 2 |
| 8 | 2 | 4 | 3 |
| 12 | 3 | 6 | 5 |
| 16 | 4 | 8 | 7 |

Con 2 o 3 thread il posto resta uno, e lì il rischio c'è ancora.

`tests/squadre/tecnica/test_ripartenza_coda_lenta.gd` controlla che i posti siano almeno due e che i caricamenti ne lascino uno libero. Chi cambia il rapporto o `Game.insieme` rilancia anche `tools/ci/robustezza.sh` con 4, 12 e 16 thread.
