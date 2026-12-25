# Meccaniche: zaino-pompa, enigmi, movimento, comandi

(M) = misurato il 24 dicembre sul codice vero con Godot 4.7.2, o sugli scatti. (S) = stima. «Nuovo» = file da creare; i test nominati sono nuovi, salvo dove è scritto «di oggi».

## 1. Diagnosi

La base regge e non si tocca: il corpo del giocatore (gradini, bordi, scale), i litri che si conservano, `WaterMix`, la regola «l'acqua è sua», i salvataggi a istantanea. Il problema è la mano: la pompa risponde tardi, non colpisce dove guardi, di notte non si vede e ha un gesto solo.

1. **Il mirino mente.** Il getto incrocia lo sguardo a 6 m e poi cade: a 13,5 m passa a 67 cm dal mirino (M; `water_pack.gd:83`, `getto_potente.gd:34`). Oltre 10,7 m chi mira al centro del disco del fiume (raggio 40 cm) lo manca. Il test lo sa e alza la mira con una formula (`test_fiume_gioco.gd:220`); il giocatore no.
2. **Premi e per 0,35 s non esce niente** (`getto_potente.gd:40`, `water_pack.gd:357-365`). Un tocco breve fa tremare la lancia e basta. Respingere lei da 8 m costa 1,15 s di solo attrezzo: 0,35 di carica, 0,30 di volo, 0,50 in faccia.
3. **Col joypad la carica del tunnel è quasi persa in partenza.** Girarsi di 180° a 150°/s prende 1,2 s (`player.gd:67`), più 0,8-1,15 di getto: su una finestra di 2,5 s (`sala_sottomarino.gd:2193`) ne restano fra 0,15 e 0,5 per accorgersene. E il quarto disegno dei bambini mostra l'omino che corre e spruzza all'indietro: oggi non si può, voltandosi si va a passo (`player.gd:497`). La pompa non fa vibrare niente (`vibrazione.gd:29`).
4. **Quello che vedi non è quello che conta.** I litri vanno dove punta la mira adesso (`water_pack.gd:390`), l'acqua disegnata è un'altra simulazione (`water_stream.gd`), e in più eredita l'80% della tua velocità (`water_pack.gd:89`): camminando di lato, a 8 m la vedi passare a 70 cm da dove arrivano i litri (S: 2,7 m/s per 0,25 s di volo). Con 34 vasche caricate (le pozze da sole sono 25) il solo nastro costa 1,83 ms a tick, contro 0,16 con una (M).
5. **Di notte l'arma sparisce.** In `docs/proposte/lancia_serbatoio_livelli.jpg` la cosa più luminosa dello schermo è il tubicino del serbatoio, che non illumina nemmeno la lancia; il getto sono quattro fili blu. Intanto sono quasi neri (oltre il 90% dei punti sotto 12 su 255) 32 riquadri su 40 nel tunnel, 20 su 40 nei tecnici, 9 su 24 nella risalita (M sulle fasce). La luce che manca ce l'ha in mano il giocatore, spenta.
6. **Un telecomando.** Tredici bersagli obbligati, tutti «colpisci e si apre», con soglie da 0,08 a 1,5 s che non si distinguono. Il pulsante non si muove prima della soglia (`water_button.gd:91`); la paratia, con lei alle spalle, per 1,5 s non dà un segno (`sala_inseguimento.gd:542-547`). Un suono d'impatto solo per tutto quello che non è acqua (`audio.gd:1519`).
7. **I materiali sono muti.** Negli script e nelle scene la meta `superficie` sta solo su scivoli e gommoni: nessun collisore del gioco è «metallo», quindi il passo sulla grata, approvato il 30 ottobre, in gioco non suona mai. Il test passa perché manda un segnale finto (`test_audio.gd:185`).
8. **Lei è un metronomo.** Avviso di 3,5 s, uscita nel punto più vicino, presa entro 3 m: non dipende da quello che fai, e un passo indietro la batte. L'occhio segue sempre la tua testa, anche al buio (`medusa_affacciata.gd:153`): nascondersi non esiste.
9. **Faccende.** Vuotare la piscina sono 23 s di sola pompa in quattro giri identici; la cassaforte gira solo in avanti (`cassaforte_rotelle.gd:239`), passato il 7 servono altri nove clic.
10. **Da chiudere subito.** Chi cade nella torre legge «[scena di morte provvisoria]» e la prima volta aspetta 5 s (`death_sequence.gd:48` e `:15`). Niente tasti rimappabili; l'accovacciato a scatto esiste nel codice (`player.gd:117`) ma non nelle opzioni.

## 2. La visione

> Venti litri, due acque. Quella chiara è l'arma. Quella rosa è il suo sangue: è l'unica luce che hai, batte come un cuore, accelera quando lei si avvicina. E un respiro prima che esca, si spegne da sola.

Una tanica sola: **o vedi, o ti difendi.** Per sparire metti la mano sul vetro e il rosa filtra fra le dita. Contro di lei non si vince, si sceglie: la **respingi** con l'acqua chiara, le **restituisci** la sua, oppure **sparisci**. Ogni scelta costa e ogni scelta la cambia.

Un pilastro lo stringo, il 3: il Regista decide quando e dove, mai le regole. L'avviso non si accorcia mai. Una promessa mantenuta fa più paura di un tiro mancino, perché il giocatore sa di avere avuto il tempo.

## 3. Interventi, in ordine di importanza

### 1. La lancia: ritardo zero, un colpo, dove guardi (L)
- **Cosa vivi.** Premi: il grilletto scatta nello stesso fotogramma e a 33 ms l'acqua è già fuori, tutta insieme. Quasi tre litri in meno di due decimi, la lancia sale di 3°, la lamiera a 12 m fa *gong* e cola. Tieni premuto: filo pieno, lo senti nel polso. Rilasci: la coda d'acqua cade, l'ago del manometro (è già sulla canna, dipinto fermo) risale in 1,6 s e fa *tic*. Dopo quel tic sai di avere un colpo pronto.
- **Come si fa: la carica si sposta prima della pressione.** In `water_pack.gd` una `pressione` 0-1 che si ricarica a riposo; `carica` a 0 in `getto_potente.gd`; il resto dello stile B resta.

| Fase | l/s | m/s | Durata |
|---|---|---|---|
| Sputo minimo, anche con un tocco | 6 | 20 | 0,10 s garantiti |
| Colpo (pressione piena, almeno 3 l nel serbatoio) | 15 | 34 | 0,18 s, cioè 2,7 l |
| Filo | 6 | 27 | finché tieni; senza pressione sale da 3 l/s in 0,35 s |

- **Mira vera.** Un raggio dagli occhi (fino a 18 m) dà il punto guardato, la canna tira lì con l'arco basso. Provata: errore sotto 3 mm da 1,5 a 20 m e da -80 a +60 gradi (M). In gioco vale solo con altre due correzioni: il passo esatto in `water_stream.gd:80` (`var b := a + _vel[i] * delta + 0.5 * g * delta * delta`; quello di oggi, a 60 Hz, a 18 m cade 5 cm in più, S) e `inherit_player_velocity` a 0, se no a 5,2 m/s un colpo di fianco manca di un metro a 8 m.
```gdscript
static func mira_balistica(punta: Vector3, punto: Vector3, v: float, g: float) -> Vector3:
	var d := punto - punta
	var x := Vector2(d.x, d.z).length()
	var disc := v * v * v * v - g * (g * x * x + 2.0 * d.y * v * v)
	if x < 0.05 or disc < 0.0:
		return d.normalized()
	return (Vector3(d.x, 0.0, d.z) / x + Vector3.UP * (v * v - sqrt(disc)) / (g * x)).normalized()
```
- **Un'acqua sola.** Litri e miscuglio viaggiano nei pezzetti di `WaterStream` e si consegnano dove il pezzetto arriva davvero. `_trace` resta solo per il mirino, 20 volte al secondo. Le vasche si filtrano una volta a tick col loro riquadro.
- **Impatti per materiale.** Una tabella sola, `ImpattiGetto` (nuovo): metallo (gong, ventaglio largo), vetro (lastra che cola), piastrella (schiocco), gomma (squittio), tessuto e carta (si inzuppano), pelle di lei (sfrigola, gocce rosa). La meta `superficie` si mette in un passo solo dal nome del materiale, in `ambiente_post_import.gd` e nelle stanze costruite da codice: ripara anche i passi.
- **Al buio.** Il parametro `bagliore`, che c'è già in `water_droplet.gdshader`, anche in `getto_nucleo`, `goccia_chiara` e `colonna_aspirata`: 0,06 per l'acqua chiara, 1,2 per la sua.
- **Costo** CPU circa -1,6 ms nella stanza delle pozze, GPU +0,2 ms, +6 MB di suoni (S). **Rischio** medio: vanno ritarati i salti della torre e le finestre di lei. **Prova** `test_lancia_tatto.gd` (nuovo): primo pezzetto entro 2 tick, un tocco di 3 tick dà almeno 0,5 l, un disco di 10 cm colpito al centro da 3 a 18 m, da fermo e camminando di lato, litri usciti uguali ai litri arrivati contro un muro, lei respinta da 3 m entro 0,40 s dal tasto, tick sotto 0,4 ms con 34 vasche; scatti di `screenshots_zaino.gd` (di oggi) al buio.
- **Tocca** il getto B con la carica (16 ottobre) e «nei salti della torre resta la carica» (18 ottobre). Si torna indietro con `carica_vecchia = true`.

### 2. Acqua viva: la lanterna che batte (L)
- **Cosa vivi.** Tiri la leva. Un secondo di luce piena, poi nero. Nella vasca sotto di te passa il rosa, canta, se ne va, e stavolta un po' ne resta. La porta si apre su un corridoio dove non si vede niente (`risalita_01`). Aspiri un secondo e la tanica si accende: adesso vedi cinque metri di mondo. Dopo dodici passi comincia a battere. Più in fretta. Poi si spegne da sola, e impari che cosa vuol dire.
- **Le regole, tutte qui.** Luce: energia `1,6·√(l/20)`, portata `2,2 + 4·√(l/20)` m. **Batte** da 55 a 140 colpi al minuto con `AcquaDiLei.vicinanza`. **Si spegne** nelle fasi SPEGNE e SILENZIO, 1,5 s prima dell'uscita, poi un lampo quando esce. **Muore** fuori dal suo corpo: 0,10 l/s tornano acqua chiara, così perdendo la luce ritrovi l'arma. **Si copre** con la mano (F, o LB): resta il 10%, rosa fra le dita, in 0,22 s; per usare un oggetto con E la mano si toglie per 0,6 s. **Si lancia**: macchie luminose per 15 s, e lei ci va. Senza lampada si leggono le sagome (pilastro 5), con la lampada si leggono le cose.
- **Dove si prende.** Dove lei è passata negli ultimi 40 s; dalla sua bava a terra, che si ritira mentre la bevi (1 l al metro, `BavaRosa` c'è già); dai **boccioli**, polipi da cui nascono le micro medusine: 2 l l'uno; se corri entro 2,5 m si chiudono e cantano la nota sbagliata, e un getto chiaro li spegne per 20 s. Le medusine della piscina danno la prima luce a colori, prima ancora che lei si svegli.
- **Come si fa.** `WaterMix.VIVA` (il miscuglio si salva già coi checkpoint); `LanternaViva` (nuovo) figlia di `Indicatore`, una `OmniLight3D` con ombra a doppio paraboloide solo da Alto in su; mano sinistra con `left_hand_scene` e `left_hand_mirror`, che `lance_rig.gd` ha già; macchie come `Decal` con `texture_emission`, al massimo 24, più 3 luci senza ombra a rotazione.
- **Costo** circa 0,8 ms ad Alto, 0,2 a Basso, +20 MB (S). **Rischio** medio: il rosa può falsare gli enigmi di colore, quindi nella stanza delle pozze la lampada scende al 30% e gli acquari scartano anche l'acqua viva (oggi il miscuglio diventerebbe torbido, `enigma_acquari.gd:_valuta`).
- **Prova** `test_lanterna.gd`: curve, spegnimento 1,5 s prima dell'uscita, mano, salvataggio. Scatti di `risalita_01`, `tecnici_06`, `sottomarino_02` prima e dopo con 10 l: a 3 m il pavimento sta fra 35 e 60 su 255, a 7 m resta nero.
- **Tocca** «niente torcia» (23 ottobre: questa non ha fascio, non è gratis e ti tradisce) e «via il braccio sinistro» (7 novembre: ora è un guanto vero, e solo quando serve). Interruttore `acqua_viva = false`: le sorgenti danno acqua chiara.

### 3. Lei sente: respingere, restituire, sparire (L)
- **Cosa vivi.** Esce a tre metri. Spari quello che hai: è acqua sua. Lei non si ritrae. Chiude la palpebra, inclina la testa, beve la luce, e canticchia. Hai tre secondi, sei al buio, e lei adesso ti vuole bene. Vattene.
- **Tre risposte.** 3 l di acqua **chiara** in faccia: torna sotto, calma 20 s come oggi. 3 l di acqua **sua**: si ferma 3 s (`chiudi_occhio(3.0)` c'è già), poi se ne va per 40 s, ma se resti a portata ti prende. **Niente**: se il tuo richiamo è basso ti cerca e ti perde. Con la tanica mista contano i litri di ciascuna acqua: vince quella che arriva prima a tre.
- **Il richiamo**, da 0 a 1, vale il più forte dei segni (`SensoDiLei`, nuovo, statico; ascolta segnali che ci sono: `footstep`, `landed`, `jet_hit`, `suck_started`):

| Cosa fai | Vale | Cosa fai | Vale |
|---|---|---|---|
| Fermo, al buio | 0 | Atterri da un salto | 0,6 |
| Accovacciato, in moto | 0,05 | Aspiri | 0,35 |
| Cammini (sul bagnato) | 0,15 (0,3) | Spari | 0,5; 0,9 dove colpisci metallo |
| Corri (sul bagnato) | 0,45 (0,7) | Lampada scoperta | 0,25 + 0,6·l/20; coperta un decimo |

- **L'occhio è l'interfaccia.** In `medusa_affacciata.gd:153` il bersaglio dell'occhio diventa il richiamo più forte, non la tua testa. Ti fissa: ti sente. Vaga con la pupilla larga (`pupilla` esiste già nello shader): ti ha perso. Sotto 0,2 ti perde, in mezzo si incuriosisce e gira l'occhio, sopra 0,5 viene.
- **Esche.** Lamiere, campane di bordo, boe, giocattoli di gomma e le casse dello show: un litro d'acqua e suonano, lei ci va per 8 s, solo attraverso acqua collegata, poi l'oggetto riposa 12 s.
- **Le promesse, che nessun reparto tocca.** Avviso di 3,5 s; portata 3 m (2,4 alla fossa, 1,2 la mano); solo dall'acqua; grate e vetri la fermano; mai due prese in 45 s; dopo ogni presa, nell'iride vedi che cosa ti ha tradito.
- **Come si fa.** In `acqua_di_lei.gd`: `_scegli_punto` verso il richiamo, fasi nuove CERCA (2,5-4 s) e BEVE; `WaterHitbox` porta anche il miscuglio. **Costo** nullo in GPU. **Rischio** alto: tocca pozze, sala, fossa, condotte e tunnel insieme. **Prova** `test_lei_sente.gd`, con i test di oggi che girano a `usa_senso = false` e restano verdi: è anche il modo di tornare indietro. **Tocca** «se resti a portata ti prende» e «mezzo secondo di getto la respinge» (15 novembre), e l'occhio che segue sempre il giocatore (24 ottobre).

### 4. Fermo e giù: il fiato (M)
- **Cosa vivi.** Sala al buio. Hai corso, la tanica si spegne, sei a due metri dal bordo. Ti abbassi dietro il lettino, mano sulla lampada. Esce. Il mondo si chiude: restano il cuore e l'acqua che le cola dai capelli. Passa un dito sullo schienale. Raddrizza una ciabatta. Canticchia, sbaglia la nota. Al quarto secondo il fiato ti scappa, e l'occhio si gira di scatto.
- **Come si fa.** Nessun tasto: accovacciato, sotto 0,15 m/s, con lei fuori entro 6 m, il fiato si trattiene da solo (`respiro.gd`, nuovo, figlio del giocatore). Dura 7 s, 4 se hai corso negli ultimi 3 s; finito, il respiro vale 0,6 di richiamo; si riprende in 3 s. Passa-basso sul bus degli effetti da 20 kHz a 900 Hz in 0,4 s.
- **Costo** minimo. **Rischio** basso: esce in 1,5 s e cerca al massimo per 4, quindi chi non ha corso si salva sempre. **Prova** `test_fiato.gd`: fermo a portata per 20 uscite, nessuna presa; dopo una corsa il respiro la fa voltare, e un colpo sparato entro 0,9 s la respinge ancora. Con `usa_senso = false` non parte.

### 5. Correre guardando indietro, e il joypad alla pari (M)
- **Cosa vivi.** Tunnel. Il canto si ferma. Tieni premuto: in un quarto di secondo guardi dietro, e le gambe corrono ancora avanti. Lei è a otto metri. Un colpo in faccia, scivola via. Lasci: sei girato, e il gommone è a due metri.
- **Come si fa.** Azione `guarda_dietro` (Q; R3): tocco sotto 0,18 s = mezzo giro in 0,24 s; tenuta = sguardo a 180° (mira libera di ±60°) mentre il passo resta sull'asse del corpo (`yaw_corpo` nuovo, usato in `player.gd:470`) a 5,2 m/s. Vale anche sulla ciambella, con lo squalo dietro.
- **Joypad.** La levetta in fondo sale da 150 a 260°/s dopo 0,2 s; vicino a un bersaglio (5°, 20 m) lo sguardo rallenta del 45% e segue il 30% del suo moto. Vibrazione (motore leggero/pesante): colpo 0,35/0,8 per 90 ms, filo 0,16 a impulsi, bersaglio preso 0,5/0,2 per 50 ms, vuoto tre colpi di tosse. Se il joypad ha la barra luminosa (`Input.has_joy_light`, `set_joy_light`) è la tua lanterna: rosa, batte, si spegne con lei.
- **Mani più tolleranti.** Se il raggio di `interactor.gd` non trova niente, una sfera di 12 cm lungo lo stesso raggio: le Polaroid al buio si prendono al primo colpo. I cartelli «vietato correre» del parco diventano una regola vera: sul bagnato la corsa la chiama.
- **Costo** nullo. **Rischio** basso: per chi soffre il mal di movimento il giro diventa una dissolvenza di 80 ms. **Prova** `test_guarda_dietro.gd`, e `test_tunnel_carica.gd` di oggi rifatto a velocità di levetta: almeno 1,5 s di margine invece di 0,15-0,5. **Tocca** poco: le finestre restano 4 e 2,5 s finché il banco (12) non dice altro.

### 6. Una sola lingua per i bersagli, un mirino che parla (M)
- **Cosa vivi.** Lei sale alle tue spalle e tu tieni il getto sul sole di pastello. Dal primo litro trema, la nota sale, la corona del mirino si chiude, il sole comincia a sorridere. Sessanta millisecondi di silenzio. *Clac.*
- **Come si fa.** In `WaterHitbox` tre classi in litri: **tocco** 0,5 (pulsanti, dischi), **tenuta** 3 (valvola, leva, muso, viso), **sforzo** 8 (paratie, turbine), perdita 1 l/s, segnale `progresso(k)`. Un componente solo, `RispostaBersaglio` (nuovo), fa tremito, tono, luce e scatto per tutti.
- **Mirino a quattro segni**, distinti per forma: punto; anello (si usa); goccia (si aspira, entro 3,5 m); corona (si colpisce, entro 18 m) che si riempie. In `hud.gd` via le frasi «Serbatoio vuoto» e «Serbatoio pieno»: lo dicono la lancia che tossisce e l'ago a zero.
- **Costo** nullo. **Rischio** basso. **Prova** `test_bersagli.gd`: ogni `WaterHitbox` del capitolo ha una classe e risponde entro 2 tick. **Tocca** i messaggi a parole (17 dicembre): `messaggi_zaino = true` li riporta.

### 7. Lavare via (M)
- **Cosa vivi.** Un vetro nero di alghe. Lo apri a strisce, col getto: prima una luce, poi un corridoio, poi, dove hai appena pulito, un occhio.
- **Come si fa.** `Lavabile` (nuovo) e `lavabile.gdshader`: maschera 256×192 dipinta su `Image` e passata con `ImageTexture.update()` al massimo 15 volte al secondo; ogni passo i bordi scendono di un punto, quindi cola. Al 90% il resto si stacca da solo in 1,5 s. Nel checkpoint va una maschera 32×24.
- **Dove.** Oblò di alghe, porte sigillate dalla sua bava, disegni sotto la muffa, carta falsa che si scolla (I disegni falsi), le tre bocchette della stazione. Mai più di uno ogni dieci minuti.
- **Costo** 200 KB a pannello; 0,27 ms a passata e 0,2 per contare la percentuale, da fare quattro volte al secondo (M, senza scheda video). **Rischio** basso. **Prova** `test_lavabile.gd`: 1 m² pulito al 70% in 3 s, stesso stato dopo un checkpoint; scatti a 0, 40 e 90%. **Tocca** niente di approvato.

### 8. Enigma per enigma (L)

| Enigma | Oggi | Ritocco | Traguardo, prima volta |
|---|---|---|---|
| Tornello e turbina | si impara da un cartello | nella vaschetta c'è una sola medusina accesa: la vuoi, la aspiri, hai imparato; la serranda sale col tono della turbina | 60 s |
| Piscina | quattro zainate uguali | restano quattro, ma ognuna cambia la stanza: le medusine ti accendono le mani; affiora una fila di scarpine; i giocattoli si sono girati verso di te; il gorgo e il rollio grosso | 90 s |
| Giocattoli | l'indizio è lontano, aggancio a 42 cm | strillano se colpiti; lasciati entro 1,5 m dal cerchio giusto si girano verso di lui mentre non guardi; aggancio 55 cm | 60 s |
| Tre turbine | un errore azzera tutto | ognuna tiene una nota della sigla; quella sbagliata stona e si ferma solo lei | 45 s |
| Fiume | il disco si manca, e non dice quanto manca | mira vera, corona, gong; lo squalo segue la luce: 8 m se è scoperta, 14 se la copri | 3 min |
| Infermeria | rotelle solo in avanti | rotella del mouse o croce, su e giù; E tenuto fa 4 cifre al secondo. Con la lampada viva i puntini rosa si accendono anche a schermo spento: premio per chi osserva | 2,5 min |
| Pozze | sbagli: 5,5 s fermo | 0,8 + 2,5 s, e la pozza sbagliata gorgoglia per prima | 2 min |
| Acquari | le dosi si indovinano | tre tacche di pastello sul vetro, che canta quando la tinta è giusta; tolleranza da 0,08 a 0,10 | 2,5 min |
| Torre | la carica cade a metà salto | colpo per saltare, filo per planare | 2 min |
| Condotte | 1,5 s senza un segno | il sole che sorride, vedi 6 | 8 s a vasca |

- **Costo** di gioco nullo. **Rischio** medio: ogni enigma ha già il suo test, si aggiorna insieme al ritocco. **Prova** i test di oggi più i traguardi letti dal banco (12). **Tocca** i tempi delle pozze (31 ottobre), la tolleranza degli acquari (18 ottobre) e l'azzeramento delle tre pompe: parametri esportati, si rimettono in un attimo.

### 9. L'aiuto muto, a tre gradini (M)
- **Cosa vivi.** Sei fermo da due minuti davanti alla cassaforte. Alle tue spalle rotola qualcosa. Un pastello turchese, contro il muro, sotto la radiografia. Sul vetro adesso ci sono quattro piccole impronte di dita, una per puntino. Prima non c'erano.
- **Come si fa.** `AiutoMuto` (nuovo) su ogni enigma, orologio che riparte a ogni progresso. **75 s**: il mondo indica (un lampo, una lampada, un suono dalla cosa giusta). **150 s**: i bambini indicano in turchese, solo fuori dalla vista (`_visto` c'è già in `enigma_giocattoli.gd`). **240 s**: il bambino col cubo fa un passo per te, senza farsi vedere; le scorciatoie esistono già per i test (`metti_al_posto_uno`, `ParatiaFiume.gira`, `CassaforteRotelle.gira`, `apri_paratia`).
- **Costo** minimo: pastelli, impronte e passi ci sono già. **Rischio** basso. **Prova** `test_aiuto_muto.gd`: con un giocatore che non fa niente, ogni enigma si sblocca entro 12 minuti. Opzione «Aiuto dei bambini»: sì, poco, no.

### 10. L'arco delle due ore (S, guida per le zone)
Una cosa nuova ogni 8-10 minuti, e ogni verbo torna tre volte: al sicuro, con lei vicina, scelto da te.

| Minuti | Posto | Verbo nuovo | Sotto pressione |
|---|---|---|---|
| 0-5 | risveglio, interni | mani vuote; poi aspira, sputa, tieni | nessuna |
| 5-20 | sala, piscina | il colpo che spinge; la prima luce | la tempesta |
| 20-28 | sala pompe | bere la sua luce | la tanica si spegne per la prima volta |
| 28-38 | le rapide in secca | passi e rumore; sparire | la prima presa possibile |
| 38-50 | lo show di Jilly | le esche; restituire | due richiami a tempo |
| 50-57 | corridoio dell'oblò, fiume lento | lavare via; sparare all'indietro | lo squalo segue la luce |
| 57-64 | i disegni falsi | capire di chi fidarsi, scollare la carta | boccaporti aperti, vietato correre |
| 64-75 | infermeria, pozze | la luce che rivela; toglierle le porte d'acqua | la mano alla caviglia |
| 75-82 | la tessera dell'agnellino | seguire chiazze con la luce coperta | acqua sul pavimento |
| 82-97 | sala al buio, acquari | le tre risposte, a scelta tua | il fischio |
| 97-106 | torre | salto col colpo, planata col filo | gli scarichi sono suoi |
| 106-120 | condotte, tunnel, stazione | correre guardando indietro | le cariche |
| fine | portello | posi la lancia | l'ultima luce che resta è la sua |

- I posti li decidono le zone, l'ordine dei verbi no. **Prova**: il banco (12) misura la mappa della noia, mai più di 25 s senza niente di nuovo da vedere, sentire o decidere.

### 11. Comandi, accessibilità, morti e ripartenze (M)
- **Subito, taglia S**: via la scritta provvisoria; la caduta passa da 5 a 1,2 s.
- **Comandi.** Tasti rimappabili (`InputMap.action_erase_events`, `action_add_event`), tieni o scatta per corsa, accovacciato e mano, mirino e tasti per mancini, zona morta, scosse della camera da 0 a 100%, mira col giroscopio dei joypad che ce l'hanno (la 4.7 lo legge: `get_joy_gyroscope`).
- **Accessibilità.** Didascalie dei suoni con la direzione («canto, a sinistra»): lo spegnersi della tanica è già l'avviso visivo per chi non sente, la vibrazione quello per chi non vede il rosa. Tre difficoltà che toccano solo richiamo e finestre: Storia ×0,6, Normale, Incubo ×1,3.
- **Ripartenza sul posto** entro 1,5 s in pozze, fiume e tunnel, applicando l'istantanea senza ricaricare la sala, come fa già il morso dello squalo (`fiume_lento.gd:_su_morso`). Tre salvataggi a rotazione.
- **Rischio** medio per la ripartenza: resta il ricaricamento di oggi come riserva. **Prova** coi test di oggi: `test_joypad.gd` con i tasti cambiati, `test_continua.gd`, 20 morti di fila con `test_memoria_morti.gd`.

### 12. Il banco di prova (M)
- **Il novizio** (`bot_novizio.gd`, nuovo, sul `camminatore.gd` che c'è): un giocatore finto coi limiti veri, reazione 0,35 s, errore di mira 1,5°, velocità della levetta, nessuna soluzione in tasca. Gira senza schermo con 20 semi e scrive un CSV.
- **Traguardi di taratura.** Cariche respinte alla prima fra il 60 e il 75%, 90% dopo tre; al massimo due prese a zona; nessun enigma oltre il doppio del suo traguardo; almeno una sorgente di luce viva ogni 90 s di cammino dopo il blackout.
- **Ordine di lavoro.** Nella prima build: lo scheletro del 12, poi 1, poi 5 e 6 insieme, poi 2, 3 e 4; in più il «subito» di 11 e, della sezione 4, il registro e la scena all'oblò del personale, che c'è già. Prima delle zone nuove: 7, 9 e il resto di 8 e 11.

## 4. L'idea che nessuno si aspetta: lei ti imita coi tuoi gesti veri

Il gioco registra come ti muovi **tu**: le esitazioni, il doppio colpo nervoso, lo sguardo al soffitto. E lei li rifà.
- **Minuto 50, il primo oblò.** Lavi le alghe dal vetro. Dall'altra parte un palmo segue il tuo getto, con quattro decimi di ritardo. Pulite in due.
- **Minuto 64, l'oblò del personale.** È di spalle, un braccio teso, una lancia che non c'è. Alza la mira, la abbassa, due spruzzi corti, guarda in alto. Con la bocca chiusa fa il verso della pompa. Ci metti qualche secondo a capire: sono i tuoi primi otto secondi con lo zaino. Poi finisce, si gira e aspetta che tu applauda.
- **Minuto 110, il tunnel.** Prima di caricare fa la tua girata, quella che hai appena fatto per spararle.
- **Come si fa.** `RegistroGesti` (nuovo): 30 campioni al secondo per 12 s di imbardata, beccheggio, altezza degli occhi, getto, aspirazione, velocità; 10 KB a clip, 12 nel salvataggio (M), al massimo tre clip. `ImitaGesti extends SkeletonModifier3D` muove testa, busto e `braccio`, `avambraccio`, `mano`: l'IK a due ossa c'è già in `tuffo_lei.gd`. Ampiezza 0,85, ritardo 0,15 s, e un gesto finale che non è tuo. Fra le registrazioni sceglie la più mossa; se sono tutte ferme, la scena non c'è.
- **Taglia M, costo di gioco zero, rischio basso.** Prova: la mano di lei segue la traccia registrata con correlazione sopra 0,95; fotogrammi affiancati, tu e lei.
- Non si spiega mai, nemmeno nelle note della build. Chi se ne accorge lo racconta agli altri.

## 5. Asset nuovi

- **Modelli.** Guanto sinistro (specchio di `guanto_destro.glb`, tre pose in Blender: copre, tocca, a riposo); ago del manometro (procedurale); boccioli, tre varianti sotto i 6.000 triangoli (Meshy, poi Blender); campana di bordo, boa, lamiera appesa, cassa dello show (Poly Haven o Quaternius se ci sono, se no Meshy); barattolo di acqua viva sulla scrivania del medico (Blender).
- **Texture.** Maschere di alghe, muffa e bava (ambientCG, poi procedurali); quattro segni del mirino a pastello con `disegna_icone.py`.
- **Suoni**, sintesi del progetto più Kenney: grilletto, sputo, colpo, filo in tre pressioni, manometro, tosse, sette materiali (attacco e coda), battito nel vetro, respiri, boccioli stonati, cinque esche, la pompa imitata dalla sua voce.

## 6. Cosa mi serve dagli altri reparti

- **jilly_mente**: usa `SensoDiLei` e rispetta le promesse. **jilly_corpo**: pose cerca (4 s), beve (3 s), palmo sul vetro, braccio teso.
- **regista**: decide quando e dove leggendo il richiamo; mi lascia 30 s di quiete dopo ogni verbo nuovo.
- **acqua**: stile di acqua viva, scia rosa per 40 s, bave che si ritirano. **luce**: esposizioni tarate perché 10 l illuminino cinque metri. **atmosfera**: nebbia che prende la lanterna.
- **materiali**: nomi puliti, uno per materia, e strati lavabili. **post_camera**: curve del colpo e del fiato, niente tremolio continuo.
- **mani**: la mano sul vetro è la vostra scena madre. **audio**: gli impatti prima di tutto, poi il battito e il silenzio di 60 ms.
- **bambini_squalo**: tre gesti d'aiuto e lo squalo che segue la luce. **racconto**: perché il medico teneva un barattolo di luce, e perché alla fine si posa la lancia.
- **zone**: dopo il blackout una sorgente ogni 90 s, un'esca a ogni attraversamento, l'asciutto sempre leggibile. **apertura**: quattro minuti a mani vuote e un gesto di 6 s per prendere lo zaino.
- **interfaccia** e **menu**: mirino, pagina dei comandi, didascalie, difficoltà. **tecnica**: ripartenza sul posto, pipeline dei materiali nuovi nel riscaldamento, banco nella CI.

## 7. Trappole

- La lanterna non diventa una torcia: niente fascio, niente batterie da raccogliere, niente zone che senza non si finiscono.
- Mai accorciare l'avviso per fare più paura. Mai una presa senza una causa che si possa raccontare in una frase.
- La pompa non fa male a lei e non nasce una barra della vita: respinta non vuol dire sconfitta.
- Niente barre, numeri o frasi sullo schermo per luce, fiato e richiamo: li dicono la tanica, il suono e il suo occhio.
- Niente rallentamenti con `Engine.time_scale` per il colpo: rompono audio e fisica. Bastano 60 ms di silenzio e la posa della lancia.
- Le maschere lavabili si contano sulla CPU, mai rileggendo la scheda video.
- La mano sulla luce resta sotto il 55% dell'altezza dello schermo: davanti alla faccia non passa niente.
- Boccioli ed esche si mettono con Posa e passano dal controllo di posizionamento, come ogni oggetto.
- Tutto insieme alla prima ora confonde: i verbi arrivano nell'ordine della tabella 10, uno alla volta.
