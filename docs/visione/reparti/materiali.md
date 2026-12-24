# Superfici, dettagli, degrado, organico

Reparto `materiali`, 24 dicembre 2026, sulla 0.6.1. Percorsi relativi a `godot/`. **(P)** provato oggi in Godot 4.7.2, sul modello vero del corridoio del risveglio; **(M)** misurato su file, codice o scatti; **(S)** stimato. Taglie: S un file, M uno shader o uno strumento, L una squadra per una settimana.
Prove, shader e script in `/tmp/claude-0/s/039842774802/scratchpad/materiali_lab/`, da copiare in `labs/superfici/` il primo giorno. Da guardare subito: `fuori/prova_1_corridoio_prima_dopo.jpg`, `prova_2_pastello_bianco.jpg`, `prova_3_lei_cresce.jpg`.

## 1. Diagnosi

1. **Il 23 ottobre abbiamo tolto la cosa sbagliata.** L'autore chiese meno disegno sui muri («troppo dettagliate», «macchie di ruggine fastidiose»). Col disegno se n'è andato il rilievo: la pendenza media delle normali è scesa da 4,5-4,8 gradi a 0,6-0,7 (M, `Concrete042C`, `Rust004`, `cemento`, confrontati con le copie in `scartati/`). E `lamiera_nrm.jpg`, la normale di tutta la vernice sana degli interni, non supera mai 0,7 gradi: è un foglio piatto. Un muro vero è calmo nel colore e vivo nel riflesso; il nostro è morto in tutti e due (`fasce/interni_00` g000_n e g001_n, `interni_01` g002_n).
2. **Paghiamo caro il niente.** `parete.gdshader` legge le texture da 18 a 21 volte per pixel (M) per disegnare una sfumatura, e carica immagini da 2048 con un contrasto dell'1%.
3. **Le macchie non hanno una causa.** Escono da un rumore: le stesse chiazze mimetiche su muri, pilastri e pavimento (`tecnici_00` g021_s e g022_e, `tecnici_05` g028_s), pois da leopardo in sala pompe (`tecnici_03` g025_s e g026_e). La quota sbagliata trovata da `tecnici_tessera` peggiora tutto. «Ogni oggetto ha un motivo per stare lì»: per le macchie non è mai valso.
4. **Spigoli da cubo.** Infermeria, pozze, risalita e tunnel sono scatole fatte dal codice, senza smussi né usura (`risalita_03` g005_n: una porta verde liscia a tutto schermo; `risalita_02` g003_e). Dei 141 materiali creati negli script del gioco, 58 sono tinte unite opache senza texture (M): casse, corde, ferro, ghisa.
5. **La sala poggia su una lavagna.** Il pavimento è la superficie più grande del gioco ed è un blu uniforme (`sala_accesa_00` g005_n e g007_n, `sala_accesa_04`). Sui muri le fughe sembrano corde (`sala_accesa_03` g015_n: `normale=1.6` in `ambiente_palette.py`).
6. **I giunti sfarfallano.** `nm.xy += dFdx(giunto)`: da lontano ogni giunto è una fila di trattini bianchi e neri (`interni_00` g000_e). È parente della linea a zig-zag che l'autore ha fatto togliere.
7. **La luce rimbalza su muri bianchi.** `VoxelGI` cuoce solo i `BaseMaterial3D`; uno `ShaderMaterial` entra bianco (P). Nei file che sono nel gioco è bianco puro il 75% delle celle del corridoio, il 79% degli spogliatoi, il 76% della sala pompe (M). Il rimbalzo è grigio dove dovrebbe essere crema e petrolio.
8. **Gli oggetti sono ospiti.** I modelli Meshy, puliti e lucidi, stanno in stanze sporche: la riga dell'acqua, la polvere e la ruggine del muro dietro non li toccano.
9. **Lei non lascia niente.** L'unica traccia è un nastro rosa piatto, largo uguale per tutta la sala (`torre_03` g010_e e g010_o). In 45 minuti la nave non cambia mai.

## 2. La visione

> Su questa nave ogni muro è passato per tre mani.
> Il **mare** ci ha messo trent'anni: ruggine, sale, la riga storta dove si è fermato.
> I **bambini** ci hanno passato le dita, al buio, per non perdersi. A ottantacinque centimetri la vernice è lucida come un corrimano, e quella riga porta sempre dalla parte giusta. Dopo la sala pompe ti accorgi che le righe sono due. La seconda è a due metri e trenta.
> La terza mano non sporca. **Cresce.** Esce dagli scarichi, segue i tubi, gira gli angoli, e quando lei è vicina batte.

Tre regole, che valgono più di ogni texture:
- **Calmo da lontano, vivo da vicino.** La storia sta nel riflesso e nel rilievo, non nel colore.
- **Ogni macchia ha una causa, e la causa si vede.** Se segui una colatura con gli occhi, in cima c'è una valvola.
- **I fili spenti sono carne scura.** Si accendono solo quando lei è in quell'acqua: «il rosa non mente mai» (`luce`).

## 3. Interventi

**Un solo shader per i muri di tutti.** In quattro reparti stanno nascendo quattro muri diversi. Si fondono in `addons/superfici/superficie.gdshaderinc`: chi vuole una cosa nuova aggiunge un parametro, non uno shader. Il padrone del file è `materiali`.

| Chi | Chiede | Dove va |
|---|---|---|
| interni | `pelle_nave`, carta da parati | `superficie_morbida.gdshader`: stessi strati, stessi canali dei vertici (carta, muffa, ruggine, gonfiore) |
| tecnici_tessera | quota dal pavimento giusto | `instance uniform vec4 piani` nel file comune |
| infermeria_pozze | `marea_overlay` | parametro `marea`, per muri e oggetti, senza disegnarli due volte |
| atmosfera | `velo()`, muri che piangono | chiamata dal file comune; i rivoli seguono `nave_giu`, il tempo è `nave_moto.w` |
| bambini_squalo, menu | un solo bagnato, smalto bagnato | funzione `bagna()`, da includere |
| torre_inseguimento, show_vasca | vetroresina, plastica, ottone, cartone | strati della biblioteca |
| meccaniche | `superficie` per passi e impatti | campo `passo` della ricetta: il nome del materiale dice anche il suono |

**Ordine di lavoro:** 3.12, poi 3.1 con 3.2 negli interni, 3.11 e 3.4 in sala, 3.7, 3.6, 3.3, 3.5, il pastello bianco. **Se c'è posto per tre cose sole:** la pelle con la memoria (3.1 e 3.2), il mazzo di mattonelle (3.4), il pastello bianco (sezione 4).

### 3.1 La pelle della nave · L · prima build
- **Vivi.** Ti alzi con la faccia a mezzo metro dal muro. Oggi lì non c'è niente. Adesso vedi le passate del rullo, una goccia di vernice secca lasciata da chi aveva fretta, la lamiera bombata fra una costa e l'altra che piega il riflesso rosso. Fai tre passi indietro, ed è un muro calmo.
- **Come.** Una biblioteca sola, due `Texture2DArray` BC7 da 1024, 20 strati: colore + altezza; normale, ruvidità, cavità. Fanno 2,8 MB a strato, **56 MB una volta sola per tutto il gioco**, più 4 di maschere. Si generano da script con `Image.compress(COMPRESS_BPTC)`, ma col renderer acceso (xvfb): in `--headless` il file si salva vuoto (P). Il muro si proietta dal mondo sull'asse dominante (una lettura per mappa); le UV restano solo a tubi e oggetti. Lo stesso strato riletto 4,7 volte più fitto entro 4 metri fa la seconda scala. Ogni pannello pesca un altro pezzo della texture e ha la sua bombatura di 7 mm. Giunti e rivetti hanno l'antialiasing calcolato. `Superfici.materiale(nome, zona)` prende il posto di sei funzioni sparse (tabella in 3.11).
- **Strati.** Vernice navale, ruggine, antiruggine, cemento, intonaco, malta, zinco, ottone, vetroresina, plastica anni '90, gomma a bolli, moquette, legno, roccia finta, carta, cartone, tela, e tre mazzi di mattonelle (12,5 cm lucide, 25 cm antiscivolo, mosaico).
- **Conti.**

| | Oggi | Nuovo |
|---|---|---|
| Letture di texture: muro sano · scrostato · dove cresce lei | 18-21 sempre | 10 · 14 · 18; preset basso 6 (S) |
| Stesso muro a tutto schermo, llvmpipe, misure alternate (P) | 69,7 ms | **57,6 ms** (tinta unita 29,2; triplanare di Godot 39,8) |
| Texture delle superfici in memoria (S) | 173 MB fra interni, tecnici e risalita, più la sala | 56 MB in tutto, più 1-6 MB di volume per zona (3.2) |

- **Parallasse**: 8 passi, solo su fughe, mattonelle mancanti e bordi della vernice staccata, entro 3 metri, preset alto e ultra.
- **Rischio 2.** **Prova** `prova_1`: stesso corridoio, stesse luci, prima e dopo; poi il metro di 3.12. **Tocca** «texture dei muri più calme» (23 ottobre): il colore resta nei numeri approvati quel giorno, torna solo il rilievo, a metà fra il prima e il dopo. **Indietro** `Superfici.NUOVE = false` ridà i materiali di oggi, che restano nel repository.

### 3.2 La memoria della nave · L · prima build per interni e tecnici
- **Vivi.** Una colata scura scende lungo il muro. La segui in su: viene dalla valvola che gocciola. La segui in giù: una pozza, che va verso la griglia. Non te lo dice nessuno, ma da quel momento credi alla nave.
- **Come (P).** Un volume 3D per zona, RGBA8: acqua, ferro, mani, tempo d'arrivo di lei. Lo leggono muri, pavimenti e oggetti con una lettura sola, dalla posizione nel mondo: niente UV, niente decal, niente copie. Il volume dice *dove*; la maschera ad alta risoluzione dà il bordo netto. Il corridoio intero, 23 metri a 10 cm, pesa **0,91 MB**. `tools/superfici/cuoci_memoria`: Godot senza schermo monta la zona come fa il controllo di posizionamento e scrive i triangoli; Python fa cadere l'acqua dalle sorgenti vere (valvole, sprinkler, `emit_goccia_*`, oblò) e segna il ferro dove l'acqua lo tocca.
- **Misure.** Interni 3 MB, tecnici 4, sala 6 (a 25 cm), fiume 4, infermeria e pozze 1 l'una, torre 6. Il tunnel è una curva di 552 metri e non sta in una scatola: lì la memoria va nel colore dei vertici.
- **Decal: chi resta.** Restano segni dei bambini, impronte, crepe d'urto e forme sui colori. Ruggine, colature e macchie spariscono da `MaterialiInterni.metti_decal()`, `tecnici._decal()` e `risalita_gioco._decal()`. Al massimo 24 texture da 512, tutte note all'avvio: aggiungerne una in gioco rifà l'atlante, cioè uno scatto.
- **Rischio 3**: la geometria nasce dal codice, va cotta dalla scena montata. **Prova** `test_memoria_causa.gd`: sopra ogni colonna d'acqua c'è una sorgente entro 40 cm, e nessuna macchia copre più del 15% di una parete. **Tocca** le colature di ruggine già dimezzate. **Indietro** volume vuoto.

### 3.3 Due righe sui muri · M · prima build, con interni e mani
- **Vivi.** Cammini al buio. Una luce radente ti mostra una striscia lucida lungo la parete, all'altezza di un bambino. Sugli stipiti si allarga, svolta dove si svolta. La segui, e avevi ragione. Mezz'ora dopo, nel raccordo, ne vedi un'altra, larga il doppio. È sopra la tua testa. Nell'ultimo corridoio prima del portello le due righe si avvicinano, una scende e l'altra sale, finché si toccano: **camminava con loro, tenendoli per mano.**
- **Come.** Canale *mani* della memoria, cotto dalla linea della strada: 85 cm, larga 17. Cambia quasi solo la ruvidità, da 0,45 a 0,17, e il colore del 10%: si vede in controluce. La seconda è a 2,30 metri, a tratti, dal raccordo in poi. Nessun reparto la spiega.
- **La riga del mare**: un piano solo nello shader (`marea`), uguale per muri e oggetti, coi numeri di interni e infermeria. **Attenzione**: è l'erede della linea che l'autore volle via «ovunque». Dev'essere dritta e morbida, con sotto un cambiamento vero (colore, alghe, lucido), mai un tracciato a denti.
- **Impronte vive** (mani, regista): 24 quadrati di riserva con un atlante solo, asciutti in 40 secondi; niente Decal creati in gioco.
- **Costo** nullo. **Rischio 1.** **Prova** scatto radente e scatto frontale: nel primo la riga si vede, nel secondo quasi no. **Indietro** `forza_mani = 0`.

### 3.4 Il mazzo di mattonelle · M · prima build
- **Vivi.** Il lampo entra dalla cupola e il pavimento della sala si accende a scaglie: ogni mattonella risponde per conto suo, come la pelle di un pesce. Sotto i piedi una scricchiola. Più avanti ne manca una fila, e nel buco c'è acqua ferma.
- **Come (P).** Ogni cella pesca una delle 64 mattonelle della texture, o la sua copia specchiata, con `textureGrad`: nessun disegno si ripete e le fughe restano continue. Ognuna è inclinata di 0,3-1,2 gradi, così i riflessi si spezzano. Il 5% è crepato, il 2% manca e mostra la malta. L'acqua della memoria riempie prima le fughe, poi le mattonelle basse, poi la pozza.
- **Imparato oggi.** Il mazzo va livellato: nelle texture di oggi la luminosità cambia del 29% da una mattonella all'altra (M), e la prima prova era una scacchiera. Livellato, è un pavimento vero.
- **Dove.** Pavimento e pareti della sala, docce, infermeria, pozze, vasche, tunnel. Le fughe della sala tornano da 1,6 a 0,8.
- **Costo** come oggi. **Rischio 2**: le «chiazze a quadretti» corrette il 15 ottobre; scarto massimo fra due mattonelle 8%. **Prova** `test_mazzo.gd`: nell'autocorrelazione dello scatto nessun picco sopra 0,3 al passo della texture. **Indietro** `mazzo = false`.

### 3.5 Lei cresce · L · prima build, fino a presenza 0,5
- **Vivi.** Minuto 5: nella grata della doccia c'è un filo scuro. Potrebbe essere un capello. Minuto 60: sul muro i fili sono radici, passano da un tubo all'altro, evitano con cura i giocattoli in fila. Li guardi e stanno fermi. Ti volti, torni a guardare: sono arrivati alla maniglia. Poi battono, uno dopo l'altro, e capisci che il battito **corre**. Viene da dove sta lei.
- **Come, tre strati.**
  - *Fiumi* (P): da mille punti si torna all'acqua per la via più corta camminando sulle superfici (3,8 secondi di calcolo per il corridoio). Le vie si fondono e fanno i tronchi. Tubi mezzi affondati, un disegno solo, opachi: crescono e si gonfiano con un parametro, senza geometria nuova.
  - *Rete e velo* (P), nello shader dei muri: due orientamenti e due scale. Con uno solo si vedevano stelle ripetute, bocciate.
  - *Corpi*: boccioli (di `meccaniche`), grappoli di uova con dentro una stellina a otto punte, come le meduse vere e mai una forma umana, membrane fra uno spigolo e l'altro, matasse.
- **Battito**: parte da `nave_richiamo` di `atmosfera`. È una bussola: chi impara a leggere il verso sa dov'è lei. Fili spenti, niente luce.
- **Cresce solo quando non guardi** (`vista.gd` del regista), di poco alla volta, per zona: `Superfici.presenza(zona, valore)`.

| Zona | Presenza | Che cosa si vede |
|---|---|---|
| Interni | 0 | un filo solo, scuro, nella grata della doccia |
| Sala accesa | 0,05 | un velo lucido sotto il bordo della vasca centrale |
| Tecnici | 0,1 → 0,3 | fili sul fondo della vasca; dopo la leva battono una volta sola |
| Rapide, fiume, infermeria | 0,2 | escono dagli scoli; girano intorno ai giochi senza toccarli |
| Pozze, show | 0,35 | radici attorno ai bordini, membrane fra gli schienali della platea |
| Sala al buio | 0,5 | la vasca centrale è collegata a tutte le altre da radici larghe una mano |
| Torre, condotte | 0,4-0,6 | gli scarichi ne sono pieni; i cartonati sono avvolti con cura, come regali |
| Tunnel | 0,6 → 1 | negli ultimi 60 metri le mattonelle non ci sono più |
| Approdo | 1 | il muro è diventato la sua pelle: vinile pervinca, tiepido, con la riga dello stampo che ha sulla schiena. Respira. Per terra sei conche morbide, della misura di un bambino, coi cuscini rimboccati |

- **La bava** resta dov'è e al 75%; diventa materia: spessore, bordo che si ritira, fili fra una mattonella e l'altra. Usa lo shader dei fiumi.
- **Costo** (S) 0,4 ms, 30 mila triangoli per zona (la prova ne ha 91 mila, da sfoltire). **Rischio 3**: sembrare l'infezione di un altro gioco. La differenza è che la sua è ordinata e premurosa. **Prova** `prova_3` (nella prova la luce rosa è più forte di come dev'essere, per vedere le forme). **Tocca** «segni sugli scoli: no» (4 novembre). **Indietro** presenza 0.

### 3.6 Gli oggetti smettono di essere ospiti · M · prima build
- **Vivi.** L'estintore, la panca e il muro hanno la stessa riga di sale alla stessa altezza. Sulla radio c'è polvere, tranne dove qualcuno l'ha presa in mano.
- **Come.** `superficie_oggetto.gdshader`: le texture dell'oggetto più memoria, marea, polvere sui piani, bagnato e grana fine da vicino. Lo mette `Superfici.converti()` sui materiali `hq_*` e `meshy_*`, sul modello di `WetSurfaceConverter`. Plastica ingiallita dove prendeva luce, più chiara dove c'era qualcosa appoggiato.
- **Costo** due letture in più per oggetto; con la grana fine altre texture possono scendere a 1024. **Rischio 2**: la testa di Jilly, i bambini e i disegni restano fuori dalla lista. **Prova** foglio di 20 oggetti prima e dopo. **Indietro** per nome.

### 3.7 Spigoli veri · M · prima build
- **Vivi.** Lo stipite dell'infermeria ha il bordo consumato fino al metallo, all'altezza della barella. Prima era un parallelepipedo.
- **Come (P).** In `CUSTOM0` ogni vertice porta la distanza dai lati del triangolo: positiva se lo spigolo è vivo, negativa se è un angolo. È lineare, quindi esatta al millimetro su qualunque mesh, senza texture. Lo shader ne ricava lo smusso finto che prende luce, l'usura fuori e lo sporco dentro. `Superfici.scatola(misure)` al posto di `BoxMesh` in `infermeria_gioco`, `stanza_pozze`, `risalita_gioco` e tunnel; `con_bordi(mesh)` nello script di importazione per i GLB. I 58 materiali a tinta unita prendono uno strato della biblioteca.
- **Costo** 16 byte a vertice e triangoli separati: solo per l'architettura. **Rischio 1.** **Prova** la porta verde di `risalita_03` g005_n, prima e dopo. **Indietro** `usura = 0`.

### 3.8 Vetri e plastica che lascia passare la luce · M · seconda build
Sale agli angoli, graffi in controluce, condensa che si richiude (`Lavabile`), il palmo che resta. Su un oblò del tunnel l'impronta è dalla parte del mare, e non si pulisce. La vetroresina degli scivoli fa passare la luce: un'ombra dietro la plastica si vede prima di chi la fa. `superficie_vetro.gdshader` prende il posto di `vetro_sporco`, `vetro_acquario` e `vetro_cupola`. **Costo** (S) 0,3 ms. **Rischio 2**: trasparenze sovrapposte. **Prova** quattro vetri: asciutto, bagnato, appannato, in controluce. **Indietro** i tre shader di oggi.

### 3.9 Quello che marcisce: carta, moquette, cartone, tela · M · nella prima build solo la carta degli interni
La moquette fradicia che si schiaccia e tiene l'orma chiara per quattro secondi. Il cartone delle pile, molle e gonfio nella fascia bassa, asciutto in alto. La carta da parati che si stacca a strisce, con dietro il ferro. Uno shader solo, con spostamento dei vertici sotto i 3 cm. **Costo** (S) 0,2 ms. **Rischio 1.** **Prova** `test_orme_moquette.gd`. **Indietro** materiali di oggi, per nome.

### 3.10 I kit: pochi pezzi, una grammatica · L · seconda build, con le zone nuove
Ogni 8 metri di parete: **1 pezzo grande, 3 medi, 9 piccoli**, e fra due gruppi almeno 3 metri di vuoto. A terra niente sulla strada. Tutti con `Posa`, in MultiMesh, coi materiali della biblioteca (solo geometria: circa 35 MB in tutto).
- **Bordo** (24): flange, staffe, canaline, bocchette, coibente strappato. **Rotto** (14): mattonelle intere e mezze, schegge, pannelli del soffitto, cavi. **Mare** (10): cirripedi, mitili, cristalli di sale, alghe, cunei di sabbia.
- **Festa** (18): palloncini sgonfi, cappellini, festoni, coriandoli incollati dall'umido, una torta diventata di sale con le candeline intatte. **In ordine** (8): scarpine in fila per misura, giochi divisi per colore. È lei che riordina: questo kit non si mescola mai con «Rotto».
- **Costo** (S) 0,3 ms. **Rischio 2.** **Prova** posizionamento, varchi e un conteggio per zona. **Indietro** un kit per volta.

### 3.11 La sala e il resto, senza sforare la memoria · L · prima build per interni, tecnici e sala
Mettere un materiale sopra quello vecchio **non libera niente**: il GLB si tiene i suoi. Le texture si staccano nello script di importazione, dove il materiale resta solo un nome. Un GLB per volta; ogni passo entra solo se `tests/collaudo/memoria_video.gd` scende.

| Ordine | Zona | Dove si aggancia | Esce (S) | Entra |
|---|---|---|---|---|
| 1 | Interni | `MaterialiInterni.materiale()` | 14 serie, 69 MB | biblioteca, 56 MB una volta sola; volume, 3 MB |
| 2 | Tecnici | `tecnici._applica_materiali()` | 13 serie, 60 MB | volume, 4 MB |
| 3 | Sala | `ambiente_post_import._sistema()`, `WetSurfaceConverter._wet_material_for()` | 110 MB o più | volume, 6 MB |
| 4 | Risalita, infermeria, pozze | `_materiale()`, `_mat()`, `_mat()` | 9 serie, 44 MB | volumi, 6 MB |
| 5 | Torre, condotte, tunnel | `torre_post_import.gd`, `sala_sottomarino._mat()` | da misurare | volume, 6 MB; nel tunnel i vertici |

La sala carica 176 immagini, di cui 101 diverse (M, `gltf_sala/LEGGIMI.md`): i doppioni spariscono da soli. **Bersaglio**: sala almeno 60 MB sotto oggi; exe da 1,83 a circa 1,7 GB, e il limite è 1,95. Meno shader vuol dire anche meno pipeline: è la strada più promettente per tornare a fotografare la sala intera su llvmpipe (S). **Rischio 3.** **Indietro** i GLB coi materiali vecchi, tenuti fuori dal pacchetto.

### 3.12 Il metro, e la luce cotta giusta · S · il primo giorno
- **Metro della calma**, `tests/superfici/metro_muri.gd`: scatta ogni parete senza luci (`DEBUG_DRAW_UNSHADED`) a 4 metri e a 50 cm, e misura.

| | Bocciate dall'autore | Approvate il 23 ottobre | Nuove |
|---|---|---|---|
| Contrasto del colore, dettaglio medio | 0,08-0,10 | 0,01-0,02 | **≤ 0,02** (vernice 0,011, P) |
| Pendenza media del rilievo | 4,5-4,8° | 0,6-0,7° | **1,7-3°** |

- **Cottura**: `Superfici.per_cottura()` mette per un attimo materiali semplici col colore medio della ricetta, si cuoce, e li toglie. Interni e tecnici si scuriranno: va fatto insieme alla nuova taratura di `luce`, mai da solo.
- **Foglio prima e dopo** di ogni zona dagli stessi punti di `scatti/fasce`, e `tests/conta_varianti.gd`: le varianti di shader di una zona possono solo scendere.

## 4. L'idea che nessuno si aspetta: il pastello bianco

In ogni scatola di pastelli ce n'è uno che nessuno usa mai. **I bambini della Jubilee l'hanno usato.** Su una parete bianca non si vede. Ma la cera respinge l'acqua: bagna il muro, e il disegno compare, asciutto, in mezzo al bagnato. È il loro modo di parlarsi da trent'anni sotto l'occhio di lei. Lei vede tutto quello che è disegnato. Quello, no.

- **La prima volta** (minuto 7, lava-piedi). Provi il getto sul pulsante e bagni la parete accanto. Nessun suono: lì il regista ha già il suo primo colpo. Sotto le gocce affiorano quattro figure che si tengono per mano. Quaranta secondi e il muro è asciutto: non c'è mai stato niente. Da lì in poi bagni ogni muro.
- **Quattordici disegni.** Sei aiutano, senza mai servire per forza. Cinque raccontano. Tre sono per te: nella sala al buio ne scopri uno con una figura arancione di spalle, lo zaino, il muro davanti. Dietro di lei c'è una cosa alta. La cera è fresca, si stacca in briciole. Il disegno dopo è lo stesso, con la cosa alta più vicina.
- **La scelta.** Con l'acqua di lei il disegno si vede meglio e brilla. Ma **se leggi con la sua acqua, legge anche lei**: la volta dopo su quel muro ci sono i suoi fili, e il disegno è cancellato. Vedere o tradire i bambini: nessuno te lo dice.
- **Il finale.** Il portello si chiude, il mare trova le fessure e scende su tutte le pareti insieme. E compaiono **tutti**: centinaia di disegni bianchi, dal pavimento a un metro e trenta, trent'anni di messaggi, tutt'intorno. Poi guardi in basso, e uno è ancora da finire.
- **Come (P).** `cera.gdshader` su un quadrato appoggiato al muro: opacità = cera × bagnato. Da asciutto resta un'ombra di lucido, che chi guarda in controluce può trovare. Disegni da `assets_src/scarabocchi/pastello.py`; il bagnato è un `Lavabile` di `meccaniche` che si asciuga. Provato sul corridoio vero con uno scarabocchio già approvato: `prova_2_pastello_bianco.jpg`.
- **Taglia M, GPU 0,1 ms, 3 MB, rischio 2**: che non lo si scopra. Per questo il primo sta dove il getto è obbligatorio. **Prova** `test_cera.gd`: invisibile da asciutto (scarto sotto 3 su 255), leggibile da bagnato, di nuovo invisibile dopo 40 secondi, scelta salvata nei checkpoint. **Tocca** gli scarabocchi colorati del 28 ottobre: restano tutti. **Indietro** `cera = false`.
- **La frase per Steam:** «I bambini scrivono col pastello bianco. Bagna il muro.»

## 5. Asset nuovi

- **Texture** (1024, sorgenti in `assets_src/superfici/`): vernice, antiruggine, ruggine, cemento, colature e rete dei fili sono già fatte per via procedurale (P). Da ambientCG e Poly Haven: moquette, legno, gomma a bolli, cartone, tela, intonaco. I mazzi si ricavano dalle piastrelle di oggi, livellate. Verificare la licenza CC0 di ogni serie.
- **Blender per via procedurale**: kit Bordo, Rotto, Mare, In ordine; uova, membrane, conche. **Meshy**: otto pezzi della festa, la torta per prima.
- **Disegni**: 14 a pastello bianco e un foglio grande ripetibile per il finale. **Suoni**: mattonella che scricchiola, moquette fradicia, fili che si tendono, cera che si sbriciola.

## 6. Che cosa mi serve dagli altri

- **luce:** ricottura di interni e tecnici insieme alla nuova taratura; un controluce radente per la riga delle mani; i fili si accendono solo col vostro rosa. **atmosfera:** `nave_giu`, `nave_moto`, `nave_richiamo`; `velo()` nel file comune.
- **acqua:** `water_receiver.gdshaderinc` resta vostro, il mio shader delle zone d'acqua lo include. **meccaniche:** `Lavabile` che si asciuga, e il tipo d'acqua (chiara o sua) su ogni colpo.
- **interni, tecnici, infermeria:** passare per `Superfici.materiale()` invece di uno shader proprio; la strada di ogni zona come linea di punti. **zone nuove:** nascono già con la biblioteca, mai con `StandardMaterial3D` a tinta unita.
- **regista:** `vista.gd` per la crescita; i tre disegni che ti ritraggono sono eventi vostri. **bambini_squalo:** chi disegna in bianco è il cubo, l'agnellino non lo sa. **jilly_mente:** che cosa fa lei quando ha letto. **racconto:** il sì alla seconda riga e alle conche.
- **mani:** la sinistra che scivola sulla riga. **audio:** suono dal campo `passo`. **post_camera:** ruvidità mai sotto 0,08, come chiesto. **tecnica:** biblioteca generata nella CI nel passo con Vulkan, mai in quello senza schermo; shader nuovi in `RiscaldamentoShader`, `sup_qualita` nei preset.

## 7. Trappole

1. **Rimettere il disegno sui muri.** È la strada più facile per farli sembrare ricchi, e l'autore l'ha già bocciata due volte. Se il metro è rosso, la parete non esce.
2. **La riga di marea a denti.** Dritta e morbida, o niente.
3. **Rosa per bellezza.** Fili accesi senza lei e il segnale più importante del gioco è morto.
4. **Stelle, scacchiere, pois:** ogni motivo che si riconosce si ripete. Lo si cerca a 10 metri, non a uno.
5. **Sommare invece di sostituire.** Materiale nuovo sopra quello vecchio: la sala esplode, e nessuno capisce perché.
6. **Uno shader a testa.** Alla quarta variante del muro tornano gli scatti al primo ingresso.
7. **Cambiare il volume o creare Decal in gioco.** Solo parametri. L'unica maschera che cambia è `Lavabile`.
8. **Uova con dentro qualcosa di umano, carne aperta, sangue.** Mai. Lei è pulita, ordinata, premurosa: è questo che fa paura.
9. **Riempire.** Se ogni parete racconta, nessuna si sente. Il vuoto fra due gruppi fa parte del kit.
10. **Fidarsi della prova di oggi per i colori.** Nel corridoio di prova ho acceso un neon in più, identico nel prima e nel dopo: la taratura vera si fa con le luci nuove.
11. **Il pastello bianco come chiave obbligata.** Diventerebbe un altro enigma da copiare. È un segreto che il giocatore scopre e poi non riesce a smettere di cercare.
