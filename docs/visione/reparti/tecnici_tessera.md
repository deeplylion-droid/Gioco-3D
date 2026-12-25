# Tecnici, sala pompe, raccordo, magazzino e la tessera dell'agnellino (reparto `tecnici_tessera`)

Base: 0.6.1. Percorsi relativi a `godot/` (copia letta: `/home/user/lettura/godot`); `docs/` e `assets_src/` dalla radice del progetto. Coordinate **locali del nodo `Tecnici`**; nel mondo: x = −z, y = y − 9,05, z = x + 1,36. La zona nuova è in coordinate del mondo. Taglie in giorni-squadra: S 1-2, M 3-5, L 6-9. Qui il motore non c'è: le misure vengono dagli scatti e dai file, i costi GPU sono stime, le energie delle luci sono punti di partenza da tarare con gli scatti. Scritto dopo aver letto `regista`, `show_vasca`, `meccaniche`, `interni`, `bambini_squalo`, `risalita_fiume`, `infermeria_pozze`: dove ci toccavamo mi sono spostato io, e gli accordi che propongo sono nel capitolo 6.

## 1. Diagnosi

1. **È spento, non buio.** 40 viste della zona nel giro della 0.6.1: in mediana l'87% dei pixel sta sotto 10/255, 18 viste superano il 90%, il 95° percentile è 16/255. Nere del tutto: `g021` n-o, `g023` o-s, `g024` n-o, `g027` e-s, `g032` e-o-s. Il render approvato della stessa sala pompe (`docs/report/render_ambienti2/sala_pompe.jpg`): 8,6% e 86/255. La stanza che l'autore ha approvato nel gioco non è mai arrivata.
2. **Il lampo del risveglio va al 40%.** `scripts/game/luci_bianche.gd:26` tratta da bianca ogni luce con saturazione fino a 0,30; il flash ha 0,08 (`addons/grafica/look_tecnici.gd:38`), quindi 7,0 diventa 2,8. Il momento più luminoso del gioco è stato abbassato insieme ai neon.
3. **Muri mimetici, per un errore di quota.** `shaders/interni/parete.gdshader:61` misura l'altezza dal mondo; i tecnici stanno a −9,05, quindi tutto il muro conta come zoccolo scrostato: chiazze ovunque, soffitto compreso, e nessuna colatura. Sul pavimento `piastrelle.gdshader:71` disegna macchie a leopardo invece di pozze (`g021_s`, `g022_s`, `g026_e` schiariti).
4. **Il risveglio finisce in un secondo e non lascia un'immagine.** Lampo 1,0 s, plastica a 2,4, tonfo a 5,0, a 6,2 una luce rosa attraversa la vasca (`risveglio_sala_pompe.gd:44-57`) quando il giocatore è già alla porta. Nessuno ricorderà dove si è svegliata.
5. **La stanza non ha un centro.** 684 mila triangoli di tubi, tre pompe uguali di tre colori, soffitto piatto a 5,5 m: un locale caldaie.
6. **La sua luce non accende l'acqua.** `WaterManager.register_underwater_light()` (`water_manager.gd:198`) c'è e non la chiama nessuno; la luce di lei è una `OmniLight3D` qualunque (`acqua_di_lei.gd:1035`): il rosa tinge i muri, l'acqua resta nera.
7. **Il raccordo si paga da subito e non racconta niente.** Raccordo e arredo: 2,48 milioni di triangoli e circa 110 MB di texture caricati con la sala dal primo minuto, usati solo dopo le pompe; 23 lampade a muro da 15.218 triangoli l'una.
8. **La tessera è una chiave e basta**, il magazzino dieci metri da attraversare.
9. **Da tenere:** le turbine col getto, colori e forme (sole, goccia, cuore), la leva dietro la grata, la serranda a lamelle, il lettore, la vasca da cui si aspira, il disegno D2 in fondo al corridoio.

## 2. La visione

La nave è un corpo. Il pozzo è la gola, la camera delle onde i polmoni, qui sotto c'è il cuore, i tubi che salgono sono le vene. Tu credi di riparare delle pompe. Stai rianimando qualcuno.

Per cinque secondi la festa torna com'era: le luci, la musica, sei paia di stivaletti in fila davanti al cuore. Poi si spezza, una nota prima della fine. Nel buio, dal fondo dell'acqua, una voce prova a finirla, e la sbaglia. Sul soffitto si apre una mano grande come la stanza. Si chiude sulla luce, e la luce non c'è più. La riapre. Cucù.

Prima della leva la luce cade dall'alto, fredda, ed è della nave. Dopo sale dal basso, rosa, ed è **sua**: la spegne quando vuole, chiudendo il pugno. È il gesto che da lì in poi farai tu sulla tua tanica per sparire. Ed è quello che un'ora dopo farà lei, con le mani sull'occhio, per contare. Perché è questo che volevano tutti, dall'inizio: giocare a nascondino.

**Sui pilastri.** Li seguo, con due eccezioni. (a) «Mai nero piatto»: qui c'è un nero vero, **una volta sola in tutto il gioco**, 3,6 secondi, e non è vuoto (capitolo 4); nei dieci minuti prima nessuno lo usi. (b) «Mai due volte uguali»: questa scena ha un orologio fisso, varia solo dove ti raggiunge. **La nota che manca:** qui viene strappata via per la prima volta con la musica vera; nello show la suoni tu (`show_vasca`, 4); nel deposito è lei a usarla, giusta, per dire «arrivo».

## 3. Interventi, in ordine d'importanza

### 3.0 Il risveglio, secondo per secondo (T = la leva che scatta; i comandi restano sempre al giocatore)

| T | Cosa vedi | Cosa senti |
|---|---|---|
| 0,0 | la leva cade, le pompe salgono di giri | ferro; il resto del mondo scende di 12 dB |
| 0,9 | il chiavistello della porta scatta, come oggi: **si può uscire quando si vuole** | clac |
| 1,0-6,0 | **LA FESTA.** Le lampade tornano a banchi, uno per battito (1,0 · 1,5 · 2,0 · 2,5 · 3,0). Sole, goccia e cuore a piene lampadine, la vasca turchese, sei paia di stivaletti lucidi in fila davanti a te | la sigla a tutto volume, `sigla_pulita.ogg` dal secondo 28,0 |
| 6,0 | taglio. Nero | taglio: il secondo 33,0, un istante prima del Do che chiude |
| 6,4-9,4 | **il fosfene** (capitolo 4) | l'orecchio che fischia, appena |
| 9,6 | 0,25 s di rosso raso terra: gli stivaletti, di spalle, com'erano | tum. La pompa che si ferma |
| 11,0 | 0,25 s: **sono tutti girati verso di te** | tum, più lento |
| 12,9 | 0,25 s: un passo più vicini | tum, insieme allo schianto delle paratie (partite a 8,4, durano 4,5) |
| 12,9-15,9 | dal soffitto scende un rosso spento, solo sull'acqua | tre secondi di silenzio vero |
| 15,9-21,5 | dal fondo della vasca sale il rosa; la rete delle onde cammina sul soffitto | **lei, per la prima volta.** Riprende la canzone dove si è rotta: Re, Si, Sol, Si, lente. Attacca l'ultima, mezzo tono troppo alta |
| 21,5-26,5 | **LA MANO SULLA LUCE.** Sulla nota sbagliata un'ombra si apre sul soffitto: cinque dita troppo lunghe. Crescono, si chiudono. Buio. Si riaprono: sul bordo della vasca c'è una paperella bagnata, messa dritta, rivolta a te. Si chiudono. Si riaprono: gli stivaletti sono in fila accanto alla porta. L'ombra fa ciao, come la mascotte nello spot | gocce. Nel primo buio tre colpetti sul cemento, nel secondo sei passetti di gomma |
| 26,5-28,0 | la luce se ne va nel tubo, un po' di rosa resta nell'acqua: aspiri, e la tanica si accende (`meccaniche`, 2). Le rosse tornano una alla volta, dal cuore alla porta. L'ultimo posto della fila è ancora vuoto | la nave che riprende a gemere. Checkpoint, poi i 25 s muti del regista |

**Chi scappa non la perde: lo raggiunge.** Il corridoio finisce su un muro col disegno D2: la medusa nella vasca, l'omino che le gira alla larga. Se a 21,5 sei lì, il rosa passa dalla porta alle tue spalle e ci disegna la tua ombra. Poi cinque dita entrano nel riquadro, si chiudono attorno alla tua ombra, e si spegne tutto. Se sei già sulle scale, la voce arriva dentro i tubi e la luce ti passa di fianco nelle vene (intervento 5).

### 1. Riaccendere il buio · M
- **Cosa vivi.** Esci dal tunnel e ti fermi. Un fascio freddo cade dal soffitto su una vasca nera; una goccia al secondo lo attraversa. Dietro, in controluce, tre macchine grandi come camion. In fondo a destra una lampada calda su una scrivania. Il resto lo indovini, e ci metti dentro quello che vuoi tu.
- **Come.** `parete.gdshader`: `instance uniform vec4 piani` e altezza misurata dal piano più alto sotto il punto; lo imposta `tecnici.gd:_applica_materiali` con `set_instance_shader_parameter` (−9,05 per camera delle onde e sala pompe; −9,05 · −5,425 · −1,80 · 0 per il raccordo, che è una mesh sola). `piastrelle.gdshader`: via il rumore, pozze vere con `maschera_pozze`, che c'è già. In `look_tecnici.gd:imposta_stato` quattro stati. **A, nave ferma:** uno spot dal cavedio (energia 6, 16°, ombra, volumetrica 2,5), la lampada della scrivania (1,4, portata 4,5), tre luci a terra dietro le pompe (1,5, grigio azzurro). Sono energie finali: sotto 0,30 di saturazione, e per le calde, `luci_bianche.gd` le taglia ancora al 40%, salvo nodi sotto un nome escluso (r. 35). **B, festa:** `fattore` a 1,0 per cinque secondi. **C, lei:** solo rosa, dal basso. **D, la nave che muore:** quattro rosse a 30 cm da terra (1,6, portata 5) e la lampada calda sopra la porta. Le sonde dei riflessi si ricatturano a ogni stato (spostate di 1 mm). Nella camera delle onde una luce dietro ogni pala; in corridoi e scale una sorgente ogni 8 m, sempre in fondo alla vista.
- **Costo.** 5-6 luci insieme, una con ombra. **Rischio** 2: tarare senza scheda video. **Prova.** Gli stessi 40 punti della 0.6.1, stesso strumento, stesso preset: neri ≤ 45% in mediana, 95° percentile ≥ 50, nessuna vista lungo la strada oltre l'80%. **Tocca** le bianche al 40% fisse e «Lasciamo così quei 3» (23 ottobre: la scala del pozzo e il lato sinistro di questa sala). **Indietro:** `piani = 0`, `LookTecnici.piano_061 = true`.

### 2. Il cuore della nave · L
- **Cosa vivi.** Qui i bambini ci venivano in gita. Ogni pompa sta dentro un'insegna di lamiera a lampadine, da giostra: una goccia, un sole e un cuore alto tre metri, che si specchia capovolto nell'acqua nera. Per terra orme dipinte, e sulle orme **sei paia di stivaletti di gomma**, piccoli: turchese, panna, rosso, verde, viola, blu. Davanti alle cabine le scarpe piccole mancavano (`interni`): sono qui. L'ultimo posto della fila ha le orme da grande, ed è vuoto. È da lì che si vede bene la leva: ti ci metti senza pensarci, e diventi quello che accompagna. Avvii la goccia: *tum*. Il sole: *tum, tum*. Il cuore: è un battito.
- **Come.** `insegne_pompe.glb` (Blender: cuore 3,2 × 3,0 m, sole di 3 m con 12 raggi, goccia 2,2 × 3,2), 30 lampadine l'una in MultiMesh con la fase in `INSTANCE_CUSTOM` e `lampadine.gdshader`. `scripts/tecnici/insegna_pompa.gd` ascolta `pompa_avviata(i)` e `sequenza_sbagliata`. Tre anelli sonori della stessa durata, a 120 battiti come la sigla, partiti sullo stesso fotogramma; segnale `battito(bpm)` per il regista. Cavedio di 2,4 × 2,4 × 2,9 m nel soffitto sopra la vasca, fra due travi, chiuso da una griglia. Orme da grande in (43,6; −1,4), fila da (42,8; −1,5) a (39,7; −1,8) verso il cuore: dal posto vuoto, girandosi, si vedono la fila di spalle, il cuore acceso e il suo riflesso.
- **Costo.** 70 mila triangoli, tre luci senza ombra. **Rischio** 2: sembrare un luna park nuovo. Lamiera vera, ruggine, metà lampadine morte. **Prova.** Cartolina da (36,5; 1,6; 3,4) verso nord, cuore e riflesso interi; `tests/controllo_cielo.gd` a zero; posizionamento. **Indietro:** nodo `Visita` spento.

### 3. Il risveglio · L
- **Cosa vivi.** La tabella 3.0. È la scena che si racconta agli amici.
- **Come.** `scripts/tecnici/regia_risveglio.gd` (nuovo): un solo orologio e la tabella come dati; `RisveglioSalaPompe._risveglio()` la chiama e tiene logica, salvataggi e segnali (`lezione_finita` a 26,5, `risveglio_finito` a 28,0 o quando esci). Stivaletti: MultiMesh di 12, spostati solo a luce spenta o fuori inquadratura.
- **La mano.** Il braccio di `AcquaDiLei` in modo `MANO` (`acqua_di_lei.gd:43`), che esce dal tubo in fondo alla vasca, con tre clip nuove (`apre`, `stringe`, `saluta`). Sotto, uno spot rosa verso l'alto a 40 cm dal fondo (y −1,3), con ombra: dal basso riempie tutto il soffitto. La mano scende da 75 a 35 cm dalla luce e la sua ombra cresce da 4 a 9 metri, poi si chiude e tutto va a zero in 0,25 s. Un'Omni rosa senza ombra fa il rimbalzo e segue le dita. Ovunque guardi, è la stanza che si spegne: non serve che il giocatore stia girato dalla parte giusta. Chi è sul bordo la vede davvero: una mano nera nel latte rosa (torbidità su), nient'altro di lei.
- **Nel corridoio** il muro è a x 52,6. La luce sale a y 0,3, sopra il cordolo, e passa dalla porta: un riquadro di 1,6 × 3 m con la tua ombra alta 2 m; la mano è una sagoma solo ombra (`SHADOW_CASTING_SETTING_SHADOWS_ONLY`, come `oblo_lei.gd:491`) a x 43,5, e sul muro viene larga un metro: quanto basta per stringerti tutto. `shadow_caster_mask` lascia fuori tubi e arredo.
- **Costo.** Un'ombra da 2048 per 6 s. **Rischio** 3: chi corre fuori, chi guarda altrove; per questo tre versioni. **Prova.** `tests/test_regia_risveglio.gd`: tempi a ± un fotogramma, stivaletti mossi solo se non visti, nessuna replica dal checkpoint, tre giocatori finti (resta, esce a 2 s, esce a 10 s); con «riduci i lampi» i banchi salgono in 0,4 s invece che di colpo; foglio a 0,5 · 3 · 6,8 · 11 · 14 · 19 · 22 · 27 s. **Tocca** il lampo da un secondo, neve e rosse subito, la lezione della 0.4.0. **Non tocca** la richiesta del 18 ottobre: porta libera in 1-2 secondi. **Indietro:** `regia_nuova = false`.

### 4. Lei accende l'acqua · S (con acqua e jilly_mente; vale per tutto il gioco)
- **Cosa vivi.** Non più una luce rosa sotto il pelo: è l'acqua intera che si accende da dentro, coi granelli sospesi e le tue gambe nere in controluce. E prima ancora dell'acqua vedi la sua rete muoversi sul soffitto.
- **Come.** In `_assicura_lei()`, dopo la riga 1035, `WaterManager.register_underwater_light(_luce, 2.0, 5.0)`, e `unregister_glow` quando si libera. Rete rosa su muri e soffitto: uno spot verso l'alto col `light_projector` della texture delle caustiche, energia legata a quella della luce. **Costo.** Uno dei quattro posti già calcolati. **Rischio** 1. **Prova.** Prima e dopo nella vasca, stessa camera: luminanza rosa dentro l'acqua almeno × 4. **Indietro:** una riga.

### 5. Le vene: ti accompagna · M
- **Cosa vivi.** Il corridoio è nero, la tanica piena della sua acqua ti dà cinque metri di mondo. Dopo dodici passi comincia a battere. Perché? Guardi di lato: i tubi passano dentro manicotti di vetro, e nel vetro, a un metro dalla tua spalla, il rosa sale con te. Ti fermi, si ferma. Corri, corre. Poi la tanica si spegne, e si spegne anche il tubo.
- **Come.** 14 manicotti (45 cm, raggio 6, collari d'ottone) su `G_tubi_r1_*`, scale e C2, 46 m di percorso; `vene.gdshader` con la testa in metri, `scripts/tecnici/vene.gd` insegue il giocatore con 0,4 s di ritardo; una sola Omni rosa (1,2, portata 3) sul manicotto più vicino. È la prima lezione della lanterna, con la causa in vista. Di fianco, mai avanti: la luce che guida è quella del fiume. **Costo** minimo. **Rischio** 2. **Prova.** Test: distanza fra testa e giocatore sotto 2 m a passo, fermo, di corsa; foglio di sei fotogrammi. **Indietro:** nodo `Vene`.

### 6. Passi sopra la testa · S
- **Cosa vivi.** Sei alla goccia, da solo, contento: la prima macchina gira. Il fascio freddo si spezza. Lassù qualcosa di pesante cammina sulla griglia. Quattro passi. Si ferma sopra di te. Un po' di polvere scende nella luce. Riparte.
- **Come.** Una sagoma solo ombra fra il faro e la griglia del cavedio, `squalo_passo`, un soffio di particelle; il momento lo sceglie il regista, una volta sola, prima di CAM 3; se non ci sta, salta. **Costo** nullo. **Rischio** 1. **Prova.** Tre scatti del fascio. **Indietro:** si toglie l'evento.

### 7. I polmoni · M (seconda build, serve il rollio comune)
- **Cosa vivi.** Nella camera delle onde le pale non sono ferme: con la nave vanno e vengono di 4°, e dalle bocchette esce un respiro lungo nove secondi. Il tuo passo ci si mette a tempo.
- **Come.** `PALA_1..3`, `BIELLA_*`, `ALBERO_pale` legati al segnale di rollio dell'atmosfera; lampade che oscillano, `ARIA_bocchetta_*` a impulsi, il pelo delle nicchie che si inclina. **Costo** quasi zero. **Rischio** 2. **Prova.** Sei fotogrammi in un respiro; niente compenetrazioni agli estremi. **Indietro:** ampiezza a 0.

### LA ZONA NUOVA: il deposito dei premi (minuti 72,5-78,5, subito dopo lo show)

Il parco teneva i premi delle giostre sotto il magazzino: migliaia di scatole, e una parete di peluche tutti uguali. Un anello senza ritorni: scendi dallo **scivolo dei pacchi**, risali col **montacarichi**, a due passi dal lettore.

```
 z 20,6 ┌───────────────┬───────────────────────────────┬──────────┐
        │  COVO         │ passerella nord  larga 1,3    │ canyon N │ montacarichi ▲ lettore, serranda
        │  21 tessere   │ ┌─────────────┐               │          │
        │  gabbia+rulli │ │ BOCCAPORTO  │  SALA DEI     ├──────────┤
        │───────────────│ │ 5,6 × 5,0   │  PREMI        │ pile     │   pavimento −5,2
        │ PARETE DEI 240│ │ fondo 4 m   │               ├──────────┤   soffitto  −0,3
        │ (tre buchi)   │ └─────────────┘               │ canyon S │ scivolo ▼ dal magazzino
 z 30,2 └───────────────┴───────────────────────────────┴──────────┘
      x −43,2        −36,8                           −27,0       −18,6
```

**Posto.** Sotto il teatro dello show, che vuole x −46..−19, z 20,5..31 da quota 0 in su: io prendo da −5,2 a −0,3, e a quota 0 solo una striscia di due metri contro il muro del magazzino (x −20,3..−18,3) per bocca e montacarichi. Libero secondo i file; il primo giorno lo si conferma con `tests/collaudo/sonda_spazi.gd`. **Caricamento.** `scenes/risalita/deposito.tscn`, stanza a richiesta di `RisalitaGioco` (`_zone`, `_serve`, `_togli_stanze`) con `AttesaZone`, nel thread durante la galleria dello show, mentre teatro e vasca si scaricano: memoria in pari. **Pavimento.** Bancali: asciutto, muto. Intorno 55 cm d'acqua: lenta, rumorosa, lei ci passa solo come luce. Un solo punto d'uscita per lei: il centro del boccaporto. **Conti.** 900 mila triangoli, 14 luci di cui 3 con ombra, 2 masse d'acqua, 60 MB di texture; tre checkpoint (canyon, premi, covo), tutti di ordine 15 (`game_state.gd:188` accetta l'ordine uguale); partenza F9 «La tessera». Sei minuti la prima volta, due e mezzo per chi sa.

| Tempo | Dove | Cosa vivi | La luce |
|---|---|---|---|
| 0:00 | a 2,2 m dal lettore | un urto alla gamba, un sonaglio, zoccoli. La tessera si strappa dall'angolo dello schermo. Un alone rosa alto quanto il tuo ginocchio si tuffa in una bocca nella parete; il sonaglio scende girando | la spia rossa, la fessura sotto la serranda |
| 0:15 | scivolo dei pacchi | quattro secondi al buio, poi un mucchio di cartone molle | |
| 0:25 | canyon sud | pile alte 4,2 m avvolte nel film. Copri la tanica con la mano, e **i muri si accendono da dentro** | una lampada storta che oscilla con la nave: il film scintilla |
| 1:10 | sala dei premi | 240 agnellini di pezza. Lei passa sotto, e 480 occhi d'ottone si accendono insieme | rosa dal boccaporto, 5 s ogni 12; un filo caldo fra i peluche |
| 3:00 | il buco | 1,6 m fra due pareti di pelo | il caldo in fondo |
| 3:10 | il covo | ventuno tessere come la tua | una ghirlanda |
| 4:10 | la rulliera | un chiasso tremendo. La tessera è tua. La ghirlanda muore, una lampadina alla volta | buio |
| 4:20 | passerella nord, 9,8 m, poi il canyon | conta lei. Nel canyon, a ogni nota, i muri si accendono | la luce è il suo sguardo |
| 5:30 | montacarichi, 8 s | sali piano, con la grata sotto i piedi. Sotto di te lei apre l'occhio e ti cerca nella stanza. Non guarda in su. Poi sì | il rosa che si allontana |
| 5:45 | lettore, serranda | verde. Da sotto **ricomincia a contare.** Davanti a te, sotto la serranda che sale, sei paia di piedi piccoli scappano a nascondersi in sei direzioni (`regista`, colpo 8). Dieci note. Poi niente. Sei l'unico ancora in piedi in mezzo alla stanza | verde, poi la sala nera |

**Prova di tutta la zona:** `tests/test_tessera_agnellino.gd` (furto, traccia, premi, covo, conta, lettore; salva e ricarica a ogni passo; si finisce sempre), varchi, posizionamento in tutti gli stati, `tests/sonda_risalita_memoria.gd`. **Tocca** l'idea approvata della tessera (furto, scatoloni, acqua, pastello ai bivi, grata e bersaglio restano; in più la parete e la conta) e la serranda (più lenta, come la vuole il regista). **Indietro:** `RisalitaGioco.deposito_attivo = false`: niente furto, il lettore torna com'è oggi.

### 8. Il furto e i muri che si accendono · L
- **Cosa vivi.** Non insegui un personaggio: insegui una luce dentro i muri. Piccola, bassa, veloce: è lui. Larga e lenta: è lei, nell'acqua sotto i bancali. Una impari a seguirla, l'altra a lasciarla passare. Con la tanica scoperta il film ti abbaglia e non vedi né l'una né l'altra. Al bivio c'è una manina turchese.
- **Come.** `scripts/risalita/tessera_rubata.gd`, uno stato salvabile (`persist`) che tiene la tessera; `LettoreTessera` spento finché non è stata rubata; lo scivolo si fa come quelli della torre (`sala_torre.gd:518`, `slide_fx.gd`). Pile dalla fabbrica del fiume (`_unita_pila`, `_multimesh_pile`). `film_estensibile.gdshader`: opaco, grinze nella normale, `lumi[3]` (posizione, raggio, colore) che accende le fessure fra le scatole secondo la distanza: nessuna luce vera, nessuna ombra. **Costo.** Pile in 6 chiamate. **Rischio** 3: perderlo di vista; ogni 8 s fermo, un sonaglio dalla parte giusta. **Prova.** Foglio di sei fotogrammi con lui e con lei; `controllo_varchi.gd`. **Tocca** «l'agnellino non si vede mai mentre ostacola»: resta un alone, di spalle.

### 9. 239 ti guardano · L (l'enigma)
- **Cosa vivi.** Una parete di 9,6 × 4,8 m, 30 per 8, tutti uguali. Ti volti verso il boccaporto e torni a guardare: adesso hanno tutti la testa verso di te. Fai un passo. Ti giri. Di nuovo. **La soluzione è l'unico che non ti guarda**: quando il rosa passa, nella costellazione degli occhi manca una coppia. Vai da lui. Per un secondo non succede niente. Poi respira, salta giù e si infila nel muro, e i peluche che cadono aprono il buco.
- **Come.** MultiMesh (90 da 1.500 triangoli, 150 da 500, da `agnello_calmo.glb`), rotazione della testa in `INSTANCE_CUSTOM`, aggiornata solo per chi è fuori dall'inquadratura o al buio. Occhi catarifrangenti: l'emissione dipende dall'angolo fra sguardo e luce, rosa di lei o tanica tua. Uno di tre posti a caso (z 23,4 · 26,0 · 28,6), fra 1,2 e 1,8 m d'altezza. L'aiuto è il gioco di `bambini_squalo`, «acqua, fuochino»: dopo 40 s batte le zampe, piano se sei lontano, svelto se sei vicino; a 90 il suo pelo pulsa. Nessuna punizione, nessun contatto: se gli punti il getto, salta prima. **Costo.** 210 mila triangoli, 6 chiamate. **Rischio** 2. **Prova.** Due scatti con la luce accesa, la coppia mancante trovata da tre persone che non sanno niente; test: nessuna testa si muove dentro l'inquadratura.

### 10. Il covo: ventuno tessere · M
- **Cosa vivi.** Una tana calda, coperte, cose che luccicano. Lungo una parete, a un filo, è appesa una fila di tessere come la tua: ventuno. Su ognuna una faccia a pastello: baffi, occhiali, un ciuffo. Grandi, tutti. **Non sei il primo che scende a cercarli.** Il ventiduesimo gancio è vuoto. Per terra un pastello arancione e otto prove: tu allo spogliatoio, nella sala, davanti al cuore, sulla ciambella. Sempre di spalle. **Non ti ha mai visto in faccia.** La tessera è oltre una gabbia, in una scatola in cima a una rulliera: colpisci la paletta a strisce, la scatola scende da sola in 2,4 s facendo un chiasso tremendo. Da adesso, nell'angolo dello schermo, la tua tessera ha un ovale a pastello senza faccia. La faccia arriva nel finale, quando finalmente vi guardate.
- **Come.** Facce con `assets_src/storia_disegni/pastello.py`, tessere in MultiMesh con un atlante; rulliera con `AnimatableBody3D` e `WaterHitbox` sulla paletta (40 cm); checkpoint con la tessera già in tasca. Accanto all'uscita un foglio del cubo, due vignette: medusa con le mani sull'occhio e omino che cammina; medusa con l'occhio aperto e omino fermo. **Costo.** 6 MB, 60 mila triangoli. **Rischio** 1. **Prova.** Scatto della fila a 1,5 m, letta in tre secondi da chi non sa niente.

### 11. Adesso conta lei · L (con jilly_corpo e jilly_mente)
- **Cosa vivi.** È fuori fino alle spalle, alta tre metri sull'acqua, le mani sull'unico occhio. Conta cantando: dieci note della sigla, un colpo sull'acqua per ciascuna. **Finché conta è buio**, e il rosa le esce a strisce fra le dita: vai. Quando apre, la stanza si accende: fermo. L'ultima è la nota che le hai insegnato tu nello show, ed è giusta: vuol dire «arrivo». La passerella è piena di paperelle di gomma che fischiano: le vedi solo quando c'è luce, cioè quando non puoi muoverti. La prima volta che ti scopre **fa finta di niente**: guarda dall'altra parte, si ricopre, ricomincia. È troppo bello giocare. La seconda ti prende. Se ti volti verso la parete, i 239 adesso guardano lei.
- **Come.** `AcquaDiLei` con un modo `CONTA`; luce rosa con ombra all'altezza dell'occhio, le mani vere davanti fanno le strisce. 10 note in 12 s, poi 8 in 8, poi 6 in 5, mai meno; cerca per 8 s; vede chi si muove sopra 0,15 m/s per 0,35 s, chi spruzza, chi ha la tanica scoperta. Mano a 3,6 m dal centro, passerella a 3,15. Il getto in faccia la manda giù come sempre. Il primo giro lo guardi al sicuro da dietro la grata del covo. Morte: si riparte dal covo, tessera in tasca. **Costo.** Lei più una luce con ombra. **Rischio** 3: due clip nuove, l'equilibrio. **Prova.** `tests/test_conta.gd` con quattro giocatori finti (fermo, a passo, di corsa, con la tanica scoperta); passa chi rispetta la regola, dieci volte su dieci.

**Cosa può andare storto nella zona.** *Morte dopo il furto*: lo stato della tessera è salvato, mai due e mai nessuna. *Lettore usato prima*: si accende solo dopo il furto. *Tornare indietro*: lo scivolo è a senso unico. *`bambino_in_vista()` (`acqua_di_lei.gd:315`) spegne lei se un bambino è inquadrato*: per i soli passaggi di luce serve `ignora_bambini`; peluche fuori dal gruppo `bambini`. *Raggiungere l'agnellino*: corre a 7 m/s e gira sempre dietro una pila, non sparisce mai in vista. *Il buco stretto*: 1,6 m, camera sempre libera. *Computer lento*: `AttesaZone` tiene chiusa la bocca dello scivolo. *Buio troppo buio nella conta*: le strisce fra le dita devono sempre toccare il bordo dei bancali.

### 12. La stiva leggera · M (la fa per prima la squadra tecnica: libera lo spazio per il cuore)
- **Cosa vivi.** Niente. Il gioco parte prima e non inciampa.
- **Come.** `Raccordo` e `ArredoRisalita` fuori da `tecnici.tscn`, stanza caricata nel thread dal checkpoint del pozzo; la serranda, che la sala usa, diventa un file suo (oggi `serranda_magazzino.gd` la ritaglia da `RACCORDO_dettagli`). Lampade a muro da 15.218 a 1.500 triangoli con la normale cotta. **Risultato:** 2,8 milioni di triangoli e circa 110 MB in meno all'avvio. **Rischio** 3: chi carica dai checkpoint 7-9 deve trovarlo pronto. **Prova.** `tests/collaudo/memoria_video.gd` prima e dopo, `test_tecnici.gd`, ripartenza da ogni checkpoint. **Indietro:** `raccordo_a_richiesta = false`.

**Ordine.** Prima build: 12, 1, 4, 2, 3 (col fosfene), 6, 5. Seconda: 8-11 insieme (mezza zona non si può mostrare), poi 7. La zona costa 20-28 giorni-squadra, più dei 9-10 stimati per l'idea approvata: se bisogna tagliare si toglie la conta (11), e la passerella porta dritta al montacarichi; tutto il resto regge da solo.

**Le cartoline.** Il cuore capovolto nell'acqua nera; la mano sul soffitto; i muri accesi da dentro; 480 occhi e una coppia che manca; ventuno facce e un gancio vuoto; lei che conta, con la luce che le esce fra le dita.

## 4. L'idea che nessuno si aspetta: il fosfene

Quando una luce forte si spegne, ti resta negli occhi. Lo sanno tutti; non ricordo un gioco che lo usi per mentire.

T 6,0. La festa si taglia. Nel nero ti rimane la stanza: la stessa, ferma, verdognola, come dopo un flash. Il cuore, il sole, la fila degli stivaletti. **E dentro gli stivaletti ci sono i bambini.** Sei, in fila, fermi. Uno ha la testa quadrata. Prima non c'erano. Giri la testa per non vederli, e vengono con te: non sono nella stanza, sono nei tuoi occhi. Dopo un secondo l'immagine si rovescia, come fa davvero: la stanza affonda nel viola e loro diventano l'unica cosa chiara. Poi si spengono uno alla volta. L'ultimo è l'agnellino. Un istante prima di sparire, si volta.

Chi in quel momento guardava altrove vede solo la stanza vuota, e non saprà mai cosa ha perso. Due amici che hanno giocato la stessa scena litigheranno su cosa c'era. (E rispetta la legge di `bambini_squalo`: i lampi dicono la verità.)

*Come.* `addons/grafica/fosfene.gd` + `fosfene.gdshader`. Sull'ultimo fotogramma acceso, dopo `frame_post_draw` e con l'interfaccia nascosta, `get_viewport().get_texture().get_image()` ridotta a 480 × 270 (lo stesso metodo di `water_env_capture.gd:65`). Nello stesso istante un `SubViewport` 480 × 270 con lo stesso mondo e la stessa camera, `UPDATE_ONCE`, vede solo uno strato riservato (il trucco di `STRATO_PREPARA`, che `player.gd:227` toglie già dalla camera): i sei modelli del girotondo (fuori dal gruppo `bambini`, che spegnerebbe lei), bianchi, in piedi negli stivaletti. È la loro sagoma vera, da qualunque punto si guardi: nessuna immagine da preparare. Al fotogramma dopo una seconda maschera, con l'agnellino voltato verso la camera. Un rettangolo su `CanvasLayer` 49, sotto il post a 50; contando da T 6,4: 0-1,2 s positivo giallo-verde con loro neri, 1,2-1,8 inversione, 1,8-3,0 solo loro, opacità da 0,22 a 0. *Costo:* circa 10 ms una volta sola, sul fotogramma del taglio; poi 0,05 ms. *Taglia* M. *Rischio* 2: se si vede bene è sbagliato, deve lasciare il dubbio. Con «riduci i lampi»: metà opacità, niente inversione. *Prova:* `test_fosfene.gd` (il segno del contrasto fra sagome e fondo si inverte fra 0,5 e 2,0 s; restano ferme sullo schermo girando la camera) e foglio di quattro fotogrammi. *Regola:* una volta sola in tutto il gioco.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Insegne cuore, sole e goccia, lampadine, cavedio con griglia, orme dipinte | Blender, texture che ci sono |
| Stivaletto da bambino (1.200 triangoli, sei tinte) | Meshy, rifinito in Blender |
| Manicotti di vetro, scivolo dei pacchi, montacarichi, rulliera, gabbia, boccaporto, scaffale dei premi, paperella che fischia | Blender; scivoli e `paperella` ci sono già |
| Peluche d'agnellino in due versioni; coperte e cose rubate del covo | da `agnello_calmo.glb`; Kenney, Quaternius |
| Atlante delle ventuno facce, ovale vuoto per l'icona, otto prove di te, foglio con due vignette, manina turchese | `pastello.py` |
| Clip di lei: braccio `apre`, `stringe`, `saluta`; busto `conta`, `scopre`, `fa_finta_di_niente` | Blender, sugli scheletri che ci sono |
| Voci: lei che prova a finire la sigla, le dieci note contate | `assets_src/audio/genera_canto_sigla.py` |
| Suoni: cuore-pompa in tre strati, lampadine a banchi, sonaglio, zoccoli su legno, film che scricchiola, pioggia di peluche, rulliera, montacarichi, paperella pestata, tre colpetti, passetti di gomma | sintesi del gioco, Kenney CC0 |

## 6. Cosa mi serve dagli altri, e gli accordi che propongo

- **luce**: i quattro stati, la festa fuori dal 40%, VoxelGI ricotto senza emissioni. **atmosfera**: un segnale di rollio per tutta la nave. **acqua**: luce immersa rosa, rete sui muri, torbidità che sale a comando. **materiali**: `piani` nello shader dei muri (serve anche al fiume e al tunnel, sotto quota zero), film, cartone fradicio, occhi catarifrangenti. **post_camera**: livello 49 libero, nessun effetto suo fra T 6 e 10. **jilly_corpo**: le sei clip. **jilly_mente**: modo `CONTA`, `ignora_bambini`. **bambini_squalo**: l'agnellino che scappa, respira fra i peluche e si tuffa; i sei in piedi per il fosfene.
- **regista**: modo COPIONE da T 0 a 28 e durante la conta. **audio**: `Audio.silenzio()` con una voce sola fuori, riverbero per stanza, sigla che parte da un secondo preciso. **mani**: ombra del corpo con lancia e zaino. **meccaniche**: tanica che batte vicino alle vene, rumore delle paperelle. **interfaccia**: tessera strappata, ripresa, con l'ovale vuoto. **racconto**: i ventuno grandi scesi prima di te, e la tua faccia nel finale. **zone**: il posto sotto il teatro. **tecnica**: raccordo e deposito a richiesta, soglie del buio nella CI, F9. **menu, apertura**: la sigla mai chiusa.
- **Gli accordi.** (1) Le due ombre restano al teatro (`regista`, colpo 7): le ho tolte da qui, dove c'è la mano. (2) Una sola nota sbagliata in tutto il gioco: il Do finale, mezzo tono sopra (`show_vasca`). (3) Gli stivaletti vuoti qui, i piedi alla serranda: semina e raccolto. Chiedo di togliere le otto ciabattine delle rapide (evento 20 del regista), che bruciano tutti e due. (4) Il monitor lo lascio a CAM 3 (alla seconda pompa) e al girotondo dei bambini (prima); la scena B3 di ottobre ci entra dentro. (5) «Acqua, fuochino» entra nella parete dei 240; le nove casse non servono più. (6) I fogli che ti fanno voltare sono del regista (colpo 5) e dei bambini (capitolo 4): nel covo le otto prove stanno per terra e dicono un'altra cosa. Tengono anche la promessa dell'armadietto di `interni`, e la sua figura arancione senza faccia. (7) La conta porta il magazzino da 6 a 8 nella curva: se il regista non la vuole, resta la voce che ricomincia a contare alla serranda, che da sola vale la scena.

## 7. Trappole

1. **Mai alzare la luce ambientale per vedere.** Tre sorgenti con un motivo valgono più di cento grigi.
2. **Dopo il silenzio non arriva un botto.** Arriva una voce. Chi ci mette uno spavento l'ha rovinata.
3. **Nel risveglio di lei si vede solo una mano**, e solo dal bordo. Niente occhio, niente viso.
4. **Gli stivaletti sono di gomma, colorati, sei, sulle orme della gita.** Mai scarpe di cuoio, mai allineate sul bordo dell'acqua: ricorderebbero un memoriale vero.
5. Niente camera rubata, niente porta che trattiene: l'autore l'ha chiesto a ottobre e aveva ragione.
6. L'ombra della mano deve essere una mano: `shadow_caster_mask`, o tubi e cordolo ne fanno una macchia.
7. L'agnellino non si tocca, non si colpisce, non si vede sparire.
8. Nella sala dei premi nessuna testa si muove in vista: un solo errore e la parete diventa un giocattolo.
9. Niente timer a schermo nella conta: il tempo è la canzone. E buio vuol dire sempre «vai», luce sempre «fermo»: se una volta sola si scambia, il gioco è rotto.
10. Niente di nuovo nella memoria della sala finché il raccordo non è fuori. Il cavedio non deve aprire sul cielo.
11. Insegne, orme, tessere: solo disegni e facce, nessuna lettera, nemmeno sulle scatole dei premi.
