# Il tunnel di vetro, la stazione, il finale

Reparto `tunnel_finale`, 24 dicembre, sulla 0.6.1. **(M)** misurato oggi sul codice, sugli scatti o sul tracciato vero. **(C)** immagine calcolata in numpy con le quote vere e le formule degli shader: non è uno scatto. **(S)** stima. `s` = metri di strada dalla presa, come in `sala_sottomarino.gd`. Ho letto le bozze degli altri 24 reparti pronte stasera: dove ci incastriamo è scritto, e dove eravamo in troppi ho scelto.
Prove: `/tmp/claude-0/s/039842774802/scratchpad/tunnel_finale_num/` (`mare.py`, `v1_calma.jpg`, `v1_lampo.jpg`, `occhio_foglio.jpg`) e `tunnel_finale_proto/` (shader e scena per Godot 4.7.2, in coda sul blocco comune). Da copiare in `labs/tunnel/` prima che la macchina si spenga.

## 1. Diagnosi

1. **Un viaggio sottomarino senza il mare.** In 552 metri sotto la nave l'acqua di fuori non si vede mai. Gli oblò sono dischi azzurri a tinta unita (`_mat_oblo()`, `sala_sottomarino.gd:2119`; `sottomarino_01` g006_e): da vicino sono adesivi. Quelli veri, nell'abisso, sono sei.
2. **È nero, non buio.** In 31 riquadri su 40 più del 90% dei punti sta sotto 12 su 255, e la mediana tipica è 2 (M). L'autore lo ha voluto buio tre volte e ha ragione. Non manca una lampada davanti: manca qualcosa *dietro* il buio.
3. **Otto ambienti, una sola immagine:** piastrelle, lampadina, piastrelle (`sottomarino_00`-`_06`). Relitto, palombaro, coralli, pesci e tartaruga ci sono, ma nel nero non li distingue nessuno.
4. **Quello che succede a 70 metri potrebbe succedere a 500.** Una mossa sola di lei (lo dicono anche `regista` e `jilly_mente`) in una scenografia sola.
5. **Il gesto più importante non lo fai tu.** Premi E e il volantino gira da solo (`chiudi_portello()`, `:1546`). Poi lei sbatte, ed è una bella immagine (`docs/tecnico/sottomarino/34_schianto_dalla_camera.jpg`), ma non ti dice niente.
6. **La stanza del finale è un buco.** Due bambini in un cono, gli altri quattro invisibili (`docs/proposte/finale_bambini/v7_guarda_con_te/02b_posa_finale.jpg`).
7. **Lo scopo del gioco non arriva mai.** Per due ore i disegni indicano le scialuppe. Nessuna inquadratura le mostra, nemmeno alla fine.
8. **Troppe ultime immagini.** Stasera undici reparti hanno messo qualcosa nel finale: ombra, manina, polso, gocce, lumino, settima nota, disegni sui muri, tempesta che smette, cerchio nell'acqua, sigla interrotta, ritratti. Sono quasi tutte belle, e tutte insieme si annullano.

**Da tenere, e non si tocca:** il tracciato (i rami corrono paralleli a 30 m: fra il secondo e il terzo, a s 211, ci sono 26 m di mare libero, M), gli 8-18 metri di distanza, i gommoni, SB1, lo schianto, il silenzio, il foglio DZ e il gesto con cui te lo porgono.

## 2. La visione

> Per due ore fra te e il mare c'è stato un muro. Adesso c'è un vetro. Fuori c'è la pancia della nave, lunga quanto il buio, e qualcosa di rosa che ti nuota accanto come se fosse la cosa più bella del mondo. È la prima volta che non ti guarda.
> Corri in una vena di vetro appesa sotto la chiglia. Ti chiudi una grata alle spalle, e per cinque minuti lei ti chiede una cosa sola, con un dito, su un vetro sporco. Tu dici di no. Poi si apre qualcosa di molto più grande di lei, e lei si mette in mezzo.
> Chiudi la porta con le tue mani. Sei salvo, sei asciutto. E qualcosa bussa, tre volte. Da dentro il tuo zaino.

**Il viaggio in scene** (i minuti sono quelli del `regista`; T = tensione)

| Min | s | Scena | T | Il mare fuori |
|---|---|---|---|---|
| 96,0 | 2-33 | Piastrelle nere, i tuoi passi, nessuno dietro | 8→4 | si sente soltanto |
| 96,3 | 33-69 | **Il vetro.** Lei fuori, e non ti guarda (2) | 3 | la nave da sotto, la tempesta dall'alto |
| 97,0 | 62-204 | **La miccia**, prima fuga (3) | 9 | dal vetro a 168 il ramo già corso, con le lampade morte |
| 99,5 | 204-218 | **La stazione** (5) | 9→1→6 | 26 metri di mare, e lei ci sta dentro |
| 104,5 | 219-390 | Seconda fuga: non canta più, testa dritta (3) | 8 | sotto la nave: il tratto più buio |
| 106 | 393-468 | **L'abisso:** si mette in mezzo (sezione 4) | 9→2→9 | niente, e poi troppo |
| 107 | 470-552 | **L'àncora.** Il mare entra (4) | 10 | dentro |
| 108 | | Il portello (6), la stanza (7), le scialuppe (8) | 10→0→? | fermo |

**Sui pilastri.** Li seguo. Al 4 aggiungo un confine: il mare fuori non è l'acqua *di lei*. È qualcosa che anche lei teme.

## 3. Interventi, in ordine di importanza

### 1. Il mare fuori · L · prima build
- **Vivi.** Trenta metri di piastrelle nere. Poi le piastrelle finiscono, e con loro il soffitto: sei in un tubo di vetro. Sopra, a otto metri, passa la pancia della Jubilee: lamiere, chiodi, alghe lunghe come persone, e in alto, sul fianco, qualche oblò ancora acceso. In uno c'è una testa quadrata. Un gemito, e tutto il fuori si sposta: tu no. Una sdraio affonda accanto a te a gambe in su, piano, come se qualcuno si fosse appena alzato. Lampo: il mare diventa verde fino in fondo, e per un decimo di secondo le ombre delle costole ti corrono sotto i piedi.
- **Dove.** Cinque vetrate, 186 m su 552: s 33-69, 168-201, 222-240, 393-468, 486-507. Il resto resta mosaico: il vetro toglie il fiato solo se prima eri chiuso.
- **Come.** Il tunnel è fatto da codice, quindi è un cambio di materiale, non un tunnel nuovo. In `_profilo()` (`:636`) i pezzi `volta` e `muro` sopra un parapetto di 0,8 m vanno in una terza `SurfaceTool`, `vetro`, senza la faccia dietro; la collisione non cambia, e con lei `FormeTunnel` e i test. Costole d'acciaio ogni 3 m: le lampade di oggi stanno a s = 3, 12, 21… (`_luci()`, `:1990`), tutte multiple di 3, quindi ogni lampada trova la sua. Negli altri tratti la faccia esterna passa al materiale `guscio`: ora si vede da fuori.
- **`MareFuori`** (nuovo, figlio di `SalaSottomarino`, acceso solo entro 25 m da una vetrata): una cupola che segue la camera, lo scafo (mezza superellisse larga 50 m, fondo a quota −14, 3.000 triangoli) con la colonna d'acciaio che contiene torre e condotte, i pilastri che reggono il tunnel, i gusci degli altri rami, neve marina. Una cosa che affonda ogni 20-40 s, mai due insieme: sdraio, ciabatta, ciambella, pallone, modelli che abbiamo. Una volta sola, la paperella sale.
- **Una formula sola per tutto il fuori**, `mare_comune.gdshaderinc`: `mare_fondo(sguardo)` dà il colore del mare in quella direzione, `mare_vela(colore, distanza)` ce lo fa annegare. La usano cupola, scafo, gusci, àncora, vetro. Tutto `unshaded, fog_disabled`: nessuna luce in più, la nebbia viola non lo tocca. Lampo da `nave_lampo`, moto da `Nave.u` (`atmosfera`).
- **I numeri, provati (C).** I primi davano un acquario di giorno, mediana 59: proprio il «troppo luminoso» dell'autore. Con mare a (0,0005; 0,003; 0,005) all'orizzonte, il triplo in alto e **la nave che fa ombra al mare** (−93% sotto lo scafo), dentro la mediana passa da 7 a 10 e fuori sta a 12; nel lampo 43. La regola: **dentro non si alza niente, la luce sta fuori.** Un filo d'azzurro entra da una `ReflectionProbe` per vetrata (`interior`, `AMBIENT_COLOR`, energia 0,03), che dà anche il riflesso sul bagnato.
- **Costo** (S) 1,2 ms ad alto, 0,4 a basso; 5 MB. Il tetto di `tecnica` per la zona è 11 ms. **Rischio 2.** **Prova** `giro_mare.gd` (9), più `test_tunnel_attraversamenti` e `test_morbidezza_tunnel` verdi senza toccarli. **Tocca** «come luce ci siamo» (25 ottobre) e il mosaico del fiume B. **Indietro** `vetrate = []`.

### 2. La prima volta che non ti guarda · M · prima build
- **Vivi.** Una luce rosa viene da sotto la chiglia. È lei, fuori, nell'acqua vera. La campana si chiude, si apre, e a ogni battito scivola avanti tre metri senza fatica. Per due ore l'hai vista arrampicarsi, sporgersi, schiacciarsi. Qui è a casa, ed è bellissima. Ti affianca a un metro e mezzo dal vetro, di profilo, i capelli davanti al viso. Se ti fermi, si ferma. Se corri, tiene il passo. Non ti guarda mai. Poi sale, ti passa sopra, e i nastri scorrono sul tetto uno per uno, con un rumore di dita bagnate. Il canto si ferma prima dell'ultima nota. Due secondi. Sessanta metri dietro di te, sotto il pelo del canale, si accende un punto rosa. Corre verso di te come una miccia. A diciotto metri l'acqua si gonfia.
- **Come.** `LeiTunnel` prende lo stato `FUORI`: stesso modello, stesso `vai()`, clip `nuota` (2,2 s: contrazione, spinta, scivolata, la velocità segue la campana). Asse a 8 m dal centro del tunnel e busto a quota +2,5: più lontano o più basso diventa un puntino dietro il parapetto (C). `MorbidezzaLei` con `acqua_pelo` altissimo: i nastri galleggiano.
- **La miccia.** La striscia d'acqua porta già i metri nelle UV (`Vector2(0, s / 5.0)`, `:921`): un parametro `miccia` accende la fascia giusta, 12 m/s, più la luce di lei che la segue. Poi `insegui_da(s − 18)`, che c'è già. È lo stesso alfabeto delle vasche: luce, silenzio, uscita.
- **Costo** nullo: lei è una sola. **Rischio 2.** **Prova** otto fotogrammi dalla banchina, fermo e di corsa; `test_tunnel_entrata.gd`: compare alla prima curva anche se non guardi, e dopo una morte niente scena, come oggi. **Tocca** «dalla porta la vedi riemergere» (24 ottobre): succede 60 m dopo. La fauce la vedi quando ti volti (`jilly_mente`, 8). **Indietro** `entrata_di_vetro = false`.

### 3. La fuga: cambia il mondo, non la regola · M · seconda build
- **Vivi.** Corri. La lampada che hai appena passato muore. Poi quella prima. A 168 si apre il vetro, e oltre l'acqua c'è il ramo dove correvi un minuto fa: nero, tutto. In fondo a quel nero, una luce rosa gira la curva.
- **Come.** Distanze, carica, getto, passaggi obbligati: i numeri di oggi. Le quattro mosse sono del `regista` (3.8), chi le sceglie è `jilly_mente` (8), l'ombra davanti è di `luce` (7), i due ritmi di `audio` (9). Miei sono i luoghi: le lampade tenute in un elenco con la loro `s`, spente in 0,25 s col relè quando ci passa sotto **lei**, mai davanti a te; e dopo la stazione lei non canta fino a s 260.
- **Costo** meno di oggi. **Rischio 2.** **Prova** `test_tunnel_carica.gd` verde; scatto a s 172 col ramo morto. **Tocca** niente. **Indietro** `lampade_muoiono = false`.

### 4. L'àncora, e il mare che entra · L · seconda build
- **Vivi.** L'hai sentita dal primo vetro: un gemito di catena ogni cinque secondi, a tempo con la nave. L'hai vista da s 393, lontana: un'àncora alta come una stanza che dondola fra i due rami. Ogni volta arriva un po' più in là. Adesso il corridoio è di vetro, lei è dietro, e l'àncora viene verso la tua spalla. Si ferma a un metro. Torna indietro. Corri. Dietro di te il mondo fa *bong*. Una stella nel vetro. Mezzo secondo in cui non succede niente. Poi il mare entra di traverso, bianco, e chiude il tunnel come una tenda. Dalla tenda esce lei. L'acqua ti supera le caviglie, e dove passa si accende: rosa, poi più chiara, finché non c'è più un angolo buio e davanti resta una cosa nera sola, il portello.
- **Perché così.** I vetri fermano lei. Non fermano la nave. La regola resta intera, e il finale bianco di `luce` ha una causa: l'acqua è sua, e adesso l'acqua è dappertutto.
- **Come.** Catena di 20 m dal fianco (x −42, quota −7, z 77): in acqua oscilla in circa 10,5 s, quasi come il rollio di `Nave` (10,7), quindi va in risonanza da sola (S). Da 2 m di ampiezza a s 393 fino a 7 m; i due gusci sono a 14 m (M). La fase si corregge di nascosto del 12% al massimo, perché il colpo cada quando sei a s ≥ 503: il vetro rotto è a s 492-498, mai a meno di 5 m da te. Pannello intero, incrinato, assente: tre mesh. L'acqua è una striscia che sale di 60 cm in 14 s (18 sopra le banchine: sotto il ginocchio, **non rallenta**) con una cresta di schiuma a 6,5 m/s che ti spinge di 0,4. La scala del portello, 3 m più su, resta asciutta.
- **Costo** (S) 0,8 ms per venti secondi. **Rischio 3.** **Prova** `test_ancora.gd`: 200 corse a passi diversi, mai a meno di 5 m, mai due colpi; otto fotogrammi. **Tocca** l'approdo tranquillo. **Indietro** `mare_entra = false`: l'àncora sfiora e basta.

### 5. La stazione a metà tunnel · XL · con le zone nuove
- **L'immagine.** Dalla vetrata a s 168 la vedi già: una campana di luce gialla nel mare nero. È dove i bambini aspettavano il sottomarino.
- **Pianta.** Campana di vetro larga 8,8 m, centro (−8,6; −30; 60), dieci costole, parapetto 0,8 m, vetro fino a 5,2 m: restano 12 m di mare fino al terzo ramo. Si entra dalla bocca della galleria di oggi (s 204), si esce dalla sua seconda bocca (s 218): niente ritorni. Nel canale, a s 209, una paratia di sicurezza è calata fino in fondo: tu devi passare di qui, **lei deve fare il giro da fuori**. Oltre la paratia il canale è sfondato e profondo: di lì rientrerà.
```text
   mare aperto, 12 m fino al terzo ramo ·············· lei gira qui
        ╭──── vetro ────── vetro con le alghe (il disegno) ──╮
  vetro │  periscopio, alto 1,05 m            [1] i capelli  ╞══ collo basso ══ grata ══ bocca s 204
        │              ( grata: pozzetto d'acqua ferma )     │
  vetro │  panca dei bambini, lanterna gialla, il cubo       │   quadro con tre lampade
        │  [2] le scatolette        [3] dietro i giubbotti   ╞══ porta stagna ════════ bocca s 218
        ╰──────────────────── vetro ─────────────────────────╯
```
- **Regia, cinque minuti.**

| Tempo | Che cosa vivi |
|---|---|
| 0:00 | Tre metri carponi, ti alzi, tre giri di volantino: la grata scende. Dall'altra parte una mano la scuote una volta sola, piano, come si prova una maniglia. Poi i suoni muoiono: −40 dB in 1,2 s |
| 0:15-1:15 | **Sessanta secondi in cui non succede niente**, ed è vero (`regista`, colpo 10). Tre cose da scoprire in silenzio: i lumini accesi lungo il tunnel che hai corso (`luce`); nel pozzetto, sotto la grata, il cerchio dei sei col tuo posto occupato (`acqua`, sezione 4); il periscopio |
| 1:15 | **I capelli.** Sembrano alghe. Tiri: argento e rosa, un metro, due, con un fermaglio a stella. Ti restano attaccati alla punta della lancia. Fuori, al vetro, lei si tocca la testa. Bussa col ritmo della tua pompa, più un colpo |
| 2:10 | **Le scatolette.** Una, poi dieci, poi tutte: ventisei scatole di tonno aperte con cura, lavate, un cucchiaino piccolo. Con quello li ha cresciuti. L'acqua che esce bagna il cubo sulla panca: è la sua scena (`bambini_squalo`, 11). Quando si alza, traccia col pastello la riga turchese che porta alla terza |
| 3:10 | **Il salvagente** da bambino, di traverso. Tiri e non viene. Poi viene tutto insieme: dall'altra parte qualcuno spingeva. Un dito viola si ritira nel tubo |
| 3:40 | La porta stagna si apre. Lei gratta via le alghe col dito: sei testoline in fila, poi una più grande. Ci mette due occhi. Indica il disegno. Indica te (`jilly_mente`, 8) |
| poi | Aspetta. Aggiunge una barca, un sole. Dalla porta aperta entrano due dita d'acqua: è l'unica volta che un riparo ti tradisce (`ricerca`, 3.4) |
| la soglia | Ci metti un piede. Lei guarda il disegno, e **col pollice cancella te**. La lanterna si spegne. Da qui non canta più |

- **Il periscopio** è alto un metro e cinque: per guardarci ti chini. Mare nero, le lampade del tunnel. Lo giri. Dopo quattro secondi gira *contro* la tua mano, piano: qualcuno, fuori, l'ha preso per la testa e lo volta. Passa il vuoto, una costola, una luce gialla. Si ferma. Inquadra la stazione, e dentro un uomo con la giacca arancione, di spalle, chino su un periscopio. Poi un dito grande pulisce la lente. Con cura.
  *Come:* nessuna vista in più, la camera del giocatore si sposta davvero là fuori; il corpo di spalle è quello di `mani` e della foto della torre.
- **Le bocchette.** `Intasamento` (nuovo) nel gruppo `water_sources`, coi metodi che `find_suction_source()` chiama già (`suction_hit_fraction`, `can_give_water`, `take_water`, `suction_visual_point`): dà poca acqua, sua, e accumula strappo. Due secondi e mezzo di aspirazione tenuta; se molli torna indietro del 40% al secondo. I nastri si stirano verso la lancia nel vertex shader; poi l'oggetto vola all'ugello, ci resta 0,8 s, cade e si posa con `Posa`. Il disegno è un `Lavabile` di `meccaniche` dalla parte del mare.
- **Costo** (S) 9 ms, 40 MB: torre e condotte sono già fuori dalla memoria (`_libera_torre`). **Rischio 3:** troppe cose; se si taglia, nell'ordine: barca e sole, pozzetto, scena del cubo. Mai il silenzio, il periscopio, il pollice. **Prova** `test_stazione.gd` (si finisce sempre; salva e ricarica a ogni bocchetta; nessun suono fra 0:15 e 1:15), posizionamento in quattro stati, dodici scatti. **Tocca** l'idea approvata il 24 dicembre: grata, oblò, tre bocchette, traccia di pastello, porta stagna e carica da 18 m restano. **Indietro** `stazione_attiva = false`: torna la galleria bassa di oggi.

### 6. Il portello, e lo specchio · M · prima build
- **Vivi.** Tre tirate, a mani tue. A ogni giro lei è più vicina nell'oblò: otto metri, quattro, niente luce. *Bong*: lo schianto di oggi, la fauce sul vetro. Morde. Morde più piano. La pelle si richiude, la testa torna a pendere a sinistra, un palmo si posa accanto al viso. Canta quello che le hai insegnato tu, e ti guarda. Alla quarta nota l'occhio ti lascia. Passa sopra la tua spalla, più in basso, si addolcisce. Saluta con quattro dita. *Non te.* Se ne va una nota prima della fine. Il vetro nero adesso è uno specchio: c'è la tua giacca arancione. E dietro, in fila, sei sagome.
- **Come.** Volantino: gesto 13 di `mani`; a 6 s si chiude comunque, e lei non può prendere (regola di oggi). Sguardo: `MedusaAffacciata` punta `_bersaglio` sulla camera a ogni fotogramma (`:_process`); serve un `guarda(punto)` che lo sostituisca, e la forma `sorriso` che l'occhio ha già. Specchio: `SubViewport` 384×384 con la camera riflessa nel piano dell'oblò, acceso 8 s, mescolato al vetro quando la luce di lei si spegne. I bambini sono al loro posto vero, e solo dopo che lei è `VIA`.
- **Costo** 0,5 ms per 8 s. **Rischio 2.** **Prova** sei scatti dalla camera; nello specchio si contano sei teste. **Tocca** il finale A del 24 ottobre: lo schianto resta intero, viene un dopo. **Indietro** `specchio = false`, `commiato = false`.

### 7. La stanza: una partitura sola · L · prima build
**La regola:** una cosa per volta, e tutte dicono la stessa. Ogni riga è una fase a sé di `_dopo_lo_schianto()` col suo interruttore: se un reparto non consegna, la riga salta e le altre non se ne accorgono.

| s | Si vede | Si sente | Chi |
|---|---|---|---|
| 0-14 | il portello, il commiato, lo specchio (6) | sei note, poi sei fiati piccoli | |
| 14-19 | lo sguardo è tuo: ti volti quando hai il coraggio, a 5 s ti volti comunque | il tuo fiato | `post_camera` |
| 19-24 | *clic*, la lanterna: sei bambini. Il mare filtra dalle fessure, scende sui muri, e sui muri bagnati escono centinaia di disegni bianchi | acqua che cola | `bambini_squalo`, `materiali` |
| 24-36 | il foglio: gesto e tempi approvati, ma ti inginocchi. Al terzo secondo la nave si raddrizza: lanterna a piombo, l'acqua sui muri ferma | il mare smette | `atmosfera` |
| 36-44 | rialzi gli occhi: si tengono per mano, e il cerchio è aperto verso di te. Lo zoccolo di lana aspetta la tua sinistra. La prendi tu (E); a 6 s la prende lui | lana bagnata | `bambini_squalo`, `mani` |
| 44-47 | le gocce sui tuoi occhi si fermano. Cerchi dov'è lei. Vengono tutte verso il centro | niente | `post_camera` |
| 47 | **Toc.** Dietro la tua nuca, su un vetro. Sei teste si alzano insieme e guardano appena sopra la tua spalla | toc | io |
| 49 | **Toc.** Dal tuo zaino sale il rosa. Sul muro in fondo, sopra di loro, la tua ombra. Dalle tue spalle si aprono due braccia che non sono tue, e scendono sei nastri, uno per bambino. È il foglio | toc | io, `luce`, `jilly_corpo` |
| 52 | **Toc.** La luce si spegne: come sempre, un attimo prima che lei esca. Un secondo e mezzo | toc, poi silenzio | `meccaniche` |
| 54 | Nero. Il segno al polso si riaccende: le mani che ti tengono sono due, e una sola è di lana. Nero | **la settima nota, a bocca chiusa, con la tua voce** | `mani`, `audio` |

- **Perché dallo zaino.** «L'acqua è sua, tu hai la pompa»: per un'ora e mezza è stata la tua difesa. Per scappare hai riempito la tanica nel suo canale. Hai chiuso fuori lei e ti sei portato dentro il suo mare. Il giocatore conosce già ogni segno: i tre colpi sul vetro del menu, la luce che muore prima dell'uscita. Aspetta l'attacco, e arriva una carezza.
- **Che cosa ho tolto o spostato:** la conta (magazzino e torre bastano); il cerchio nell'acqua (è nel pozzetto della stazione); il lumino (è l'ultima cosa delle scialuppe); la settima ombra non è più senza corpo: è la tua.
- **Come l'ombra.** Il muro è a 9,5 m dal portello e il soffitto a 2,75 (`stanza_fondo`, `CAMERA_ALTA`). Due corpi veri farebbero ombre di nove metri. Quindi due burattini da 30 cm, i nostri modelli in scala 0,15, `SHADOWS_ONLY`, a 1 m da uno `SpotLight3D` rosa a 30 cm dal portello: sul muro diventano alti 2,7. `shadow_caster_mask` solo su di loro; i bambini non coprono niente, perché dall'altezza dei tuoi occhi le loro teste arrivano a mezzo metro da terra sul muro in fondo (conti sulle quote, da vedere in uno scatto).
- **Il foglio** è DZ com'è, con una cosa sola in più: sulla schiena dell'omino uno scarabocchio rosa, premuto così forte che la carta si è strappata (`prepara_fogli.py`). Chi lo nota, sa.
- **Costo** 3 ms, solo qui. **Rischio 3:** dieci padroni; ne serve uno. **Prova** `test_finale_partitura.gd`: istanti a ±0,1 s, ogni riga spenta da sola, nessun bambino visibile finché lei è visibile; dodici fotogrammi. **Tocca** il finale del 15 novembre: gesto, silenzio e foglio restano; dopo il foglio non viene subito il nero, e «nessun rosa sui bambini» si rompe una volta sola, apposta. **Indietro** `finale_050 = true`.

### 8. Le scialuppe: l'ultima immagine · M · seconda build
- **Vivi.** Dopo «FINE DEL CAPITOLO 1» e il riepilogo di `interfaccia`. Buio. Aria aperta, per la prima volta in due ore. Un ponte esterno, il mare piatto come olio, nemmeno un filo di vento. Le scialuppe arancioni, quelle di tutti i disegni. **Ci sono ancora tutte.** La camera le costeggia piano. Dentro la prima ci sono delle persone sedute: giacche da sera, un berretto da ufficiale, una borsetta sulle ginocchia. Teste di stoffa, sorrisi a pastello, un nastro rosa al polso di ognuno. Ventuno, tutti rivolti al mare. In fondo c'è un posto libero: un giubbotto arancione piegato come un pigiama, e un lumino a forma di medusa. *Clic.* Turchese. Poi, piano, rosa. In quella luce, dal posto accanto al tuo, esce una nuvoletta di fiato. Nero.
- **Che cosa raccoglie.** Le ventuno tessere e il gancio vuoto (`tecnici_tessera`, 10), i grandi di stoffa e la figura arancione che stanno facendo di te (`interni`, 4), il lumino (`luce`, 4). Il capitolo 2 comincia da una domanda sola: sono vivi?
- **Come.** `scenes/finale/scialuppe.tscn`, caricata nel thread durante il riepilogo: una scialuppa sola ripetuta tre volte, gru e ponte da codice, ventuno grandi in `MultiMesh` (quattro varianti), mare piano, luna. Carrellata di 14 m in 12 s, 16 in tutto; un tasto la salta. Poi il titolo all'alba di `menu`.
- **Titoli di coda.** L'autore ha detto no due volte (25 ottobre, 15 novembre): restano spenti, le licenze stanno in «Riconoscimenti» (`interfaccia`). Se li vorrà, vanno qui: nomi piccoli in basso, e la carrellata dura 35 s invece di 12.
- **Costo** 4 ms, 30 MB, scena a parte. **Rischio 2:** è storia nuova; la conferma `racconto`. **Prova** quattro scatti, e un test che da qui si arriva sempre al titolo. **Tocca** «l'immagine del capitolo 2 non si fa ora» (15 novembre): non dice dove si va, dice solo che la via d'uscita è occupata. **Indietro** `ultima_immagine = false`.

### 9. Il banco del tunnel · S · prima build
- **Vive.** L'autore apre F9 e parte da «Il vetro», «La stazione», «L'abisso», «Il portello».
- **Come.** `giro_mare.gd`: 28 punti dagli occhi, quattro stati (calma, lampo, lei fuori, allagato), alto e basso. Due maschere, dentro e fuori dal vetro: **dentro** mediana al più 3 punti sopra la 0.6.1; **fuori** fra 8 e 20, e costola, mare e scafo separati di almeno 1,5 a 1. `test_tunnel_*` girano con tutti gli interruttori accesi e spenti. Tetti di `tecnica`: 11 ms, 14 luci, 900 disegni, un milione di triangoli.
- **Costo** zero nel gioco. **Rischio 1.** **Tocca** niente. **Indietro** si tolgono le voci.

**Ordine.** 9 vuoto, poi 1 con lo scatto a s 40: se quella cartolina non stupisce ci si ferma lì e si rifà. Poi 7 e 6 insieme, 2. Seconda build: sezione 4, 4, 3, 8. La 5 con le zone nuove. **Se c'è posto per tre cose sole:** 1, 7, 6.

## 4. L'idea che nessuno si aspetta: lei si mette in mezzo

S 425, la galleria bassa. Dodici metri carponi, e da una parte, all'altezza degli occhi, una fessura di vetro lunga quanto la galleria. Fuori è nero: un nero con le pieghe. Il canto si è spento da solo, e non è una carica. Quarto metro. Il nero si apre.

È largo quarantasei metri ed è un occhio, rosa, uguale al suo. La pupilla è grande come una casa. Si stringe: ti ha trovato. Non c'è un suono, né mare, né nave, né il tuo cuore. Poi qualcosa di piccolo passa davanti al vetro, da fuori. È lei. Ti dà le spalle. Si mette fra te e quello, e apre le braccia.

Resta così cinque secondi: una bambola di quattro metri davanti a un occhio di quarantasei. L'occhio guarda lei. Guarda te. Si chiude. Le braccia le tremano ancora un momento. Poi si volta verso di te, e la fauce è di nuovo aperta.

- **Perché.** Per cento minuti hai creduto che volesse portarti via. Forse voleva tenerti lontano da quello che c'è fuori. Nessuno lo spiega, e nessuno te lo ripete: ma da qui in poi non sai più da chi scappi. È anche la risposta che manca al titolo di ogni disegno: perché i bambini le vogliono bene.
- **Non la decide il giocatore se guardarla.** Qui si passa per forza, piano, abbassati, col viso alla fessura; chi va a guado la vede intera dal vetro sopra. E qui lei non può prendere già oggi (`_passaggio_obbligato()`, `:2508`).
- **Come (C, `occhio_foglio.jpg`).** Calotta di 900 triangoli, 46 × 23 m a 26 m: è la misura in cui le palpebre stanno dentro la fessura (57 cm a 72 cm dal viso); più grande sembra solo luce rosa. Lei a 13,5 m, **davanti all'iride e non alla pupilla**: sul nero le braccia spariscono. Fessura in `_galleria()` (`:2780`), sul muro esterno; uno spot rosa in tutto. Clip `in_mezzo`, dalle `braccia_aperte` che `torre_inseguimento` fa già.
- **D'accordo con gli altri.** L'occhio nel mare esiste già nell'anello delle condotte (`torre_inseguimento`, 4): là è un lampo di mezzo secondo, dall'alto, e metà dei giocatori lo perde. È la semina. Questa è la raccolta: stesso shader, stessa iride, e basta così in tutto il gioco.
- **Taglia M. Costo** 0,5 ms per dieci secondi. **Rischio 2:** con troppa luce diventa un cartone animato; dentro la galleria la mediana non passa 30. **Prova** sei scatti dalla fessura e uno dal canale; `test_abisso.gd`: parte una volta a partita, mai mentre lei carica. **Tocca** gli oblò grandi dell'abisso (24 ottobre), che diventano vetrata. **Indietro** `occhio_abisso = false`: resta la fessura sul nero.
- **La frase per Steam:** «Non è lei la cosa più grande là fuori. E lei lo sa.»

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| Vetrate, costole, paratia, campana della stazione, periscopio, gru delle scialuppe | da codice, con `acciaio`, `mat_ottone`, `mat_graniglia` e la libreria `Superfici` |
| Scafo, colonna, pilastri, gusci, calotta dell'occhio | da codice, meno di 8.000 triangoli in tutto |
| Àncora e catena | `ancora.glb` che c'è, `_catena()` di `sottomarino_arredi_a1.gd` |
| Scialuppa anni '90 | Meshy, poi Blender: 12.000 triangoli, una texture 2048 |
| Capelli col fermaglio, scatolette, salvagente da bambino sgonfio, giubbotti piccoli | Blender e nastri da codice; Quaternius per le lattine |
| Clip di lei: `nuota`, `passa_sopra`, `in_mezzo`, `si_tocca_i_capelli`, `cancella`, `commiato`, `saluta_loro` | `tools/blender/medusa_inseguimento.py`, scheletro di oggi |
| Shader: `mare_comune` (include), `mare_cupola`, `mare_solido`, `vetro_tunnel`, `occhio_mare` | scritti stasera nel prototipo |
| Foglio DZ con lo scarabocchio rosa | `prepara_fogli.py` |
| Suoni: sciabordio ovattato dietro il vetro, nastri sul tetto, catena lunga, colpo sull'acciaio, vetro che si incrina, mare che entra, tre *toc* da dentro una tanica, capelli tirati, ventisei scatolette, dito sulle alghe, ponte senza vento | sintesi del progetto e Kenney CC0 |

## 6. Che cosa mi serve dagli altri

- **acqua:** in `acqua_corrente` i parametri `miccia` (s, forza) e `accesa` (quanto il canale è suo, da 0 a 1), e la cresta di schiuma. **atmosfera:** `Nave.u` che cresce fino a 1 da s 470 e va a 0 al terzo secondo del foglio; neve marina. **luce:** la fila di lampade per `s`, il finale bianco legato all'acqua che entra, uno spot per i burattini.
- **jilly_corpo:** le sette clip, e lei bella da ferma a un metro e mezzo dal vetro: qui è in luce sua, senza scuse. **jilly_mente:** `guarda(punto)` al posto della camera; il disegno sulle alghe è suo, il pollice glielo aggiungo io; dopo la cancellatura niente canto fino a s 260.
- **bambini_squalo:** i sei, la lanterna, lo zoccolo, il cubo a secco; e teste che guardano un punto sopra la spalla. **mani:** volantino, sinistra, segno, corpo di spalle per il periscopio. **materiali:** i disegni di cera nella stanza del finale. **post_camera:** le tre `Ripresa` e le gocce. **meccaniche:** la tanica che batte e muore a comando; `Lavabile`; nella tanica restano sempre almeno 3 litri.
- **torre_inseguimento:** l'occhio come shader comune, un lampo solo da voi. **regista:** COPIONE dal portello al titolo; nessun colpo suo fra s 393 e s 440. **audio:** il quadro «stazione», i tre toc nello stesso vetro del menu, la settima nota.
- **interni, tecnici_tessera:** i grandi di stoffa e i ventuno, con lo stesso conto ovunque. **interfaccia:** un gancio fra riepilogo e titolo. **menu:** i tre colpi identici ai miei. **racconto:** sì o no a tre cose, che sono storia nuova: i ventuno nelle scialuppe, lei che ti difende, lei nel tuo zaino.
- **tecnica:** ordini dei checkpoint per dieci, con tre nuovi (stazione entrata e uscita, s 470); shader nuovi nel riscaldamento; la zona delle scialuppe.
- **A tutti:** il settimo posto stasera è in otto documenti. Propongo tre semi (il lettino dei camerini, il cerchio nel pozzetto, il cerchio del finale) e una raccolta sola, nelle scialuppe. Oltre, diventa un tic.

## 7. Trappole

1. **Schiarire il tunnel.** L'autore l'ha bocciato tre volte. La luce sta fuori dal vetro; se la mediana di dentro sale di più di 3 punti, si torna indietro.
2. **Vetro ovunque.** Con 552 metri di vetro al secondo minuto è un corridoio. Un terzo, e mai due vetrate di fila.
3. **Lei che rompe un vetro.** Mai. Grate e vetri la fermano fino all'ultimo secondo: il vetro lo rompe la nave.
4. **Pesci.** Il mare fuori è vuoto. Un banco di pesci e siamo in un acquario; il vuoto dice che qualcosa li ha fatti scappare.
5. **L'occhio due volte da vicino.** Una sola, dieci secondi. Mai una bocca, mai un corpo, mai un verso.
6. **Riempire il silenzio della stazione.** Sessanta secondi veri. Se qualcuno ci mette «solo un gocciolio», è finito.
7. **Un urlo nel finale.** Il giocatore lo aspetta dal terzo toc. Non arriva, ed è peggio.
8. **Spiegare lo zaino.** Nessuna frase, nessun primo piano della tanica. Il toc viene da dietro: basta l'orecchio.
9. **Oggetti che affondano davanti alla faccia:** stanno oltre il vetro, almeno a 1,5 m, e nel controllo di posizionamento si segnano «voluti».
10. **Mettere insieme il finale all'ultimo.** La partitura si monta vuota, coi tempi e i cubi grigi, il primo giorno; i reparti riempiono le righe.
