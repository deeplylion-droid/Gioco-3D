# Suono, musica, voce, silenzio: «La settima nota»

Reparto `audio`, 24 dicembre 2026, sulla 0.6.1. (M) misurato: il vero `audio.gd` fatto girare in Godot 4.7.2 col Master registrato, o i 273 file letti uno per uno; (P) provato con un prototipo; (S) stimato. LUFS è il volume come lo sente l'orecchio, LU la sua differenza. Banco, ricette e provini da ascoltare: `/tmp/claude-0/s/039842774802/scratchpad/audio_banco/` (`*.py`, `prog/`, `gioco/`, `uscita/*.wav`): da copiare subito in `labs/audio/`, lo scratchpad non dura. «Canone» è `DECISIONI.md`: se qui e là si litiga, vince lui.

## 1. Diagnosi

1. **In tutto il gioco non c'è un secondo di silenzio.** Fermo, nove metri sotto la sala: −21,1 LUFS. Camminando: −20,8. In cinquanta secondi il livello si muove di 1,2 LU (M). La colpa è di una riga: `_aggiorna_fondi` (`audio.gd:904`) tiene pioggia e vento al massimo finché esiste il nodo `Tempesta`, e `look_sala.gd:339` lo crea nella scena che contiene tutto il capitolo. Piove sulla cupola anche in infermeria, in fondo al pozzo e nel tunnel sotto il mare.
2. **Il silenzio che annuncia lei non esiste.** Luce, canto che muore, mezzo secondo di silenzio, uscita: è la regola del gioco (`acqua_di_lei.gd:77`). Oggi in quel mezzo secondo tace solo il canto: il livello passa da −22,2 a −21,7, e la mano che esce è 10 LU sopra il resto (M). Con gli stessi file, e solo un altro missaggio, diventano 44 (P).
3. **Lei è coperta dalla pioggia.** Il canto lontano emerge di 4-5 dB in due o tre bande; senza la pioggia, che lì non ha motivo di esserci, di 17 (M).
4. **Una stanza sola per tutta la nave.** Un riverbero unico (`audio.gd:682`) con 2,8 s di coda (M): lo stesso nello stanzino e nella sala, sopra a quello già cotto nei file. Niente è mai vicino. Nessun muro, porta o vetro cambia un suono, e il tuono è forte uguale sotto la cupola e in fondo al mare (`:1118`).
5. **La nave è un jukebox.** Un rumore a caso ogni sei secondi (`:952`), quindici file, circa 460 volte in 45 minuti, da punti inventati a 6-40 metri: nel muro, nel vuoto. Un gemito che non viene da niente, alla ventesima volta è tappezzeria.
6. **Cammini sempre sul bagnato.** `_bagnato_scena` è vero ovunque (`:1033`, `sala_principale.tscn:258`). Nessun pavimento dice di essere metallo, e quelli «scivolo» sono muti: `_nome_passo` chiede `passo_scivolo`, che nel catalogo non c'è (`:1224`).
7. **Quando i 28 lettori finiscono si spegne il suono più vecchio** (`:795`): cioè il suo canto, che dura 14 secondi.
8. **Tutto è alto uguale, e scuro.** L'80% dei file sta in 11 dB; 214 su 269 hanno quasi tutta l'energia sotto i 4 kHz (M). Manca l'aria, ed è l'aria che fa sentire una bocca accanto all'orecchio.
9. **Difetti di fabbrica** (M): 11 cicli su 31 saltano alla giunta, 18 code sono tagliate, 3 picchi bucano −1 dB. In numpy erano puliti: si rompono con la compressione, e `verifica.py` non la guarda.
10. **Le cose sono mute.** Quattro fischietti, una radio, un cavallo a dondolo, lettini con le ruote. E 552 metri di tunnel quasi neri, dove l'orecchio è l'unico occhio.

**Da tenere, e non è poco:** la voce di lei (`genera_canto_sirena.py`), la sigla, l'urlo, il suono `giusto`, i passi di gomma, il cuore, la pausa asciutta dell'infermeria. La materia è buona. Manca chi la dirige.

## 2. La visione

> A occhi chiusi devi sapere tre cose: dove sei, quanta nave hai sopra la testa, e che lei ha appena smesso di cantare.

La sigla del parco finisce con sette note. Nel gioco ne senti sei: *mi re, re si, sol si*. Dal primo minuto la testa ti chiede la settima, e nessuno te la dà. Quando ci prova lei, sbaglia: mezzo tono troppo su. Poi, la prima volta che esce dall'acqua, capisci che cos'era quel mezzo secondo di silenzio: **il posto della settima nota**. Da lì in poi ogni silenzio della nave ha la sua forma.

Nello show la nota la suoni tu, e la nave, che da cinquanta minuti tratteneva il fiato, espira. Al portello lei canta fino alla sesta e la lascia a te. Poi sei bambini, una mano nella tua, il nero. E nel nero la settima, a bocca chiusa, da dentro la tua testa.

Tutto il resto serve a far sentire questo: un fondo così basso che ti accorgi del tuo respiro, una nave con un polmone solo, un'acqua che cambia voce quando lei c'è, e lei che **più è vicina, più canta piano**.

**Le quattro leggi dell'orecchio, per tutti i reparti.** (1) Ogni suono esce da una cosa che si può andare a vedere. (2) Il forte si paga prima, in silenzio. (3) Da lontano canta, da vicino sussurra: forte e vicina vuol dire che ti ha preso. (4) La coda della sigla non si chiude mai prima dello show, in nessun file, nemmeno per sbaglio.

## 3. Interventi

La 12 si fa per prima: serve a tutti. Poi 1, 2 e 3 insieme. Nella 0.7.0 vanno curati i primi ventun minuti (canone); nel resto del gioco bastano subito la pioggia spenta, il silenzio vero e la firma. I test stanno in `tests/squadre/audio/`, e nelle scene degli altri non si entra: le aree le crea `Stanze` da codice.

### 1. Il silenzio ha un padrone · M · prima build
- **Vivi.** Sei in ginocchio davanti alla grata. Sotto di te qualcuno canta piano. Smette. E in un decimo di secondo smette anche la nave: niente ferro, niente mare, niente. Cade una goccia dalla tua manica. Poi una mano bagnata sbatte sulle sbarre, ed è la cosa più forte che hai sentito in dieci minuti.

| LUFS, stessa scena e stessi file, 62 s nelle pozze | fermo | i tuoi passi | lei, lontana | «silenzio» | la mano | **dal silenzio al colpo** |
|---|---|---|---|---|---|---|
| oggi (M) | −21,4 | −20,2 | −22,2 | −21,7 | −11,4 | **10 LU** |
| nuovo (P) | −43,5 | −28,3 | −32,8 | −52,0 | −7,9 | **44 LU** |

- **Come.** `addons/audio/missaggio.gd`, figlio di `Audio`. Bus sotto `Mondo`: Fondo, Nave, Stanza (oggi Effetti), Lei, Bimbi, Corpo, Zaino, Musica, più i riverberi; Interfaccia fuori. Ogni bus ha un `AudioEffectAmplify`, **l'unica manopola che si sfuma**: `set_bus_volume_db` a ogni fotogramma, come fa oggi `_applica_volumi` (`:741`), lascia scatti 50 volte sopra il normale (M).
- **I quadri** sono righe di `missaggio.json`, e chi li vuole li chiede per nome, `Audio.quadro(&"ascolto", 1.5)`: ascolto (l'ATTESA del regista: fondo −6, nave −12), sorda (intervento 5), festa (−12), sott'acqua (600 Hz), fonendoscopio (350 Hz, −18 in 0,25 s), anello sul mare (via i riverberi, 700 Hz), stazione (−40 in 1,2 s), orecchie che fischiano.
- **`Audio.silenzio(secondi, db := -60.0, salvo := [])`** chiude ogni bus in 0,12 s. Provato sul codice vero: sotto −60 in 0,11 s, e il colpo dopo arriva intero (P). La goccia dalla manica resta sempre: dice che il gioco non si è rotto. I lettori diventano 48 e la priorità batte l'età: Lei, Corpo e Bimbi non si rubano mai. A ogni suono parte `suono_partito(nome, dove)`, per le didascalie di `interfaccia`.
- **Il volume dell'autore.** `ABBASSAMENTO_GENERALE_DB` da −20 a −3 e cursore quadratico, di serie al 70%: −9 in tutto. Il fondo che sente lui scende di 11 dB, i colpi salgono di 14; il limitatore sul Master c'è già, da −0,5 passa a −1. Opzione «Ascolto»: Cuffie, Casse, Notte (18-24, 12-15 e 8-10 LU fra piano e forte), più «Mono» e «Colpi attenuati». Nessuna domanda al primo avvio: la calibrazione l'ha già bocciata.
- **Costo** 48 lettori e 6 riverberi, 16% di un nucleo a 2,1 GHz (M); GPU zero. **Rischio** 2: sulle casse di un portatile il fondo si perde, per questo c'è «Casse». **Prova** `test_banco_suono.gd` (intervento 12), rosso se il silenzio passa −55 o il salto scende sotto 30 LU. **Tocca** i −20 dB del 18 ottobre. **Indietro** `Missaggio.attivo = false`.

### 2. La settima nota · M · prima build
- **Vivi.** Rapide, minuto 26. Acqua ferma. Cinque note, piano, da sotto. La sesta si spegne a metà. La settima la finisci tu, in testa, e in quel momento la pozza si apre.
- **Come.** `addons/audio/spartito.gd`, un posto solo per tutte le altezze del gioco: `CODA = [88, 86, 86, 83, 79, 83]` e `settima()`, 85 (il do♯ di lei) prima dello show e 84 (il do) dopo, salvata in `GameState`. **L'avviso di 3,5 s diventa una firma**: cinque note da 0,40 s nei due secondi della luce, la sesta che muore in un secondo, mezzo secondo di niente. Provata con la sua voce, due ottave sotto la sigla: ogni nota entro 26 centesimi di semitono, anche negli avvisi da 2,6 e 4,2 s (P). Sei gole diverse, sempre lo stesso disegno, fino alla fine: è la grammatica del pericolo.

| Dove | Le sei | La settima |
|---|---|---|
| Menu | il carillon, tagliato a 32,98 s (`sigla_pulita.ogg`: il do cade a 33,00) | un colpo da sotto, al suo posto; poi lei, do♯ |
| Docce | mi, re, si, sol; la quinta doccia è il do, e cade sulla paperella che stona | togli la paperella, e la nota stonata c'è ancora |
| Sala, pulsante della sua vasca | la sigla, tagliata | do♯, solo se le dai le spalle |
| **Traversata**, minuto 9 (`apertura`, 3.1) | lei passa sul mare sopra la cupola, e il vetro le suona grandi come una piazza | mezzo secondo di niente, poi esce: la regola la impari qui, dove non può farti male |
| Pompe | sol, si, re: l'accordo di `giusto`. **Ogni enigma risolto dice già «non ancora»** | da qui lo scafo resta appeso su quell'accordo |
| Ogni sua acqua | la firma | il silenzio |
| Pozze | turchese mi, viola re, arancione si, bianco sol | il rosa è il do, muto: un tonfo vuoto |
| Show | le campane | **il do, tuo**, e lo scafo in 6 s si posa su do |
| Torre | sei salti, ogni pedana una nota | la bocca del serpente: silenzio |
| Portello, finale | lei; poi il girotondo, un passo per nota | la lascia a te; nel nero la canticchi tu |

- **Lo scafo che risolve:** sol-si-re (98, 123,5 e 146,8 Hz) scivola su sol-do-mi con `pitch_scale` a 1,0595 e 1,1225; il do sale di 27 dB, il si scende di 29 (P). Nessuno saprà dire perché si sente meglio. `giusto` invece resta sospeso fino all'ultimo: si chiude una volta sola, col do sotto, quando ti sdrai nel finale.
- **Chi cambia per colpa mia:** le docce degli interni suonano la coda e non la prima battuta, così la frase la impari dall'acqua, con calma, prima che lei la suoni sopra la cupola; nelle pozze bianco sol e rosa do.
- **Costo** 1 MB. **Rischio** 2: se la coda si chiude una volta prima del tempo, l'idea muore. **Prova** `test_settima.gd`: nessun file con la coda chiusa prima dello show, altezze entro 30 centesimi. **Tocca** la cadenza della sigla nel titolo; il canto del 15 novembre resta, quando lei è lontana. **Indietro** `Spartito.attivo = false`.

### 3. Ogni stanza ha una voce, ogni muro pesa · M · prima build
- **Vivi.** Chiudi la porta dello stanzino, e la tempesta diventa un filo sotto la porta. Qui la tua tosse non torna indietro. Fuori passa qualcuno che canticchia: il suono arriva dalla porta, non dal muro. Quando riapri, la sala ti cade addosso.
- **Come.** `addons/audio/stanze.gd` e `stanze.json`: scatole come `ZonaNebbiaViola.contiene()`, con riverbero, `cielo` (quanta tempesta arriva, da 0 a 1) e varchi. Godot non ha HRTF né convoluzione (M): lo spazio si fa con tre cose vere.
  - *La stanza di chi suona:* un'`Area3D` per categoria con la stessa scatola, ognuna su uno strato di fisica suo, col bus della categoria (`audio_bus_override`) e il riverbero della stanza (`reverb_bus`). Il suono diretto resta sul suo bus, la coda è quella di dove sta lui (P).
  - *I muri:* tre raggi per fotogramma, a turno. Il filtro è della singola sorgente, senza bus in più: `emission_angle_degrees = 0.1`, poi `attenuation_filter_cutoff_hz` ed `emission_angle_filter_attenuation_db`. Un muro 1.200 Hz e −12, due 450 e −18, un vetro 900 e −14, chi ti sta alle spalle 3.500 e −3,5; di volume −5, −10, −7, −2. Si muove a suono acceso senza uno scatto (P). Con un varco entro 6 metri il suono si sposta sul varco.
  - *La profondità:* sotto coperta la pioggia è un fruscio sotto i 500 Hz e il tuono solo un colpo nello scafo, col ritardo di `Nave`.

| Zona | Coda (`room_size`) | Cielo | A occhi chiusi la riconosci da |
|---|---|---|---|
| Menu | 3,9 s (0,92) | 1 | pioggia sul vetro, catene, carillon |
| Corridoio dello scafo · scala di servizio | 2,2 (0,80) | 0,25 · 0,1 | la lama d'acqua che viene e torna · un passo in più |
| Cabine | nessuna (−20) | 0 | moquette, il mondo si chiude; sei porte, *clac* |
| Docce, spogliatoi | 1,1 (0,50) brillante | 0 | cinque gocce; un'anta a ogni rollio |
| Stanzino · camerini | nessuna (−24) | 0,1 · 0 | la lanterna che gira, il tuo fiato · lampadine |
| Sala, viva e al buio | 4,0 (0,93) | 1 | un passo che torna dopo 0,25 s · la stessa sala senza la corrente |
| Fondo della piscina · pozzo e onde | 1,1 (0,50) · 2,0 (0,75) | 0,8 · 0 | la pioggia diventa un soffitto · il mare dall'altra parte della lamiera |
| Sala pompe | 1,5 (0,65) | 0 | tre note tenute, poi una nave appesa |
| Rapide · fiume | 1,7 (0,70) · 1,3 (0,60) scura | 0,1 · 0 | ogni pozza ha la sua goccia · gomma, un carillon che si scarica |
| Raccordo e oblò · disegni falsi | 1,0 (0,45) | 0 | dita sul vetro · un pastello dietro il muro, che si ferma con te |
| Infermeria | nessuna (−20) | 0 | la lastra che ronza: qui la nave tace, è il riposo |
| Pozze | 0,9 (0,35) brillante | 0 | quattro note di vetro e un tonfo |
| Teatro → vasca dello show | 1,1 → 3,5 (0,90) | 0 | tre casse, tre strumenti |
| Magazzino | nessuna (−24) | 0,1 | 240 peluche: la stanza più sorda, senti il tuo cuore |
| Torre | 4,4 (0,95) | 0,9 | una goccia che non arriva mai in fondo |
| Tubi · tunnel | 0,6 più un ritorno a 23 ms · 2,4 (0,82) | 0 | i giunti, lei solo fra 300 e 1.800 Hz · due ritmi: i tuoi passi, le sue mani |
| Stazione | nessuna (−26) | 0 | niente |

- **Costo** 0,1 ms di CPU (S). **Rischio** 3: varchi sbagliati, suoni che saltano di stanza. **Prova** `test_stanze.gd`: un clic in ogni stanza registrato dal Master, coda entro il 15% dalla tabella; lo stesso clic dietro il muro. **Tocca** il riverbero unico. **Indietro** `Stanze.attive = false`.

### 4. La nave geme con un respiro solo · M · prima build
- **Vivi.** Pende: la lamiera si tira, un lamento basso che sale di tono. In cima, uno schiocco. Poi si muove tutto quello che è appeso, catene, sportelli, una palla che rotola via. Dopo cinque minuti respiri con lei. Al ventesimo la nave pende, la lamiera si tira, e lo schiocco non arriva. Trattiene il fiato. Anche tu.
- **Come.** `addons/audio/respiro_nave.gd` ascolta `Nave.estremo(lato, u)` e legge `Nave.fra(2.2)`: la tensione comincia 2,2 s prima del fine corsa e il tono segue la velocità (0,94 → 1,04). Un gemito ogni 14-30 s, non a ogni rollio. **Dodici ossa per zona**, punti fissi e visibili (un'ordinata, un tubo, una porta), mai un punto a caso. `trattieni(n)` è del regista, sei volte in tutto. **La nave è una culla** (canone, 34): ninna nanna e canto lontano vanno a 89,7 battiti e partono quando `Nave.angolo` passa da zero. Quattro battute fanno un rollio, e lo schiocco, spostato al più di un terzo di secondo, cade sempre su un battito (P, due ore simulate): il ferro tiene il tempo della culla, e nessuno se ne accorge finché non smette. Grande onda: a −1,2 s silenzio, a 0 le catene si allentano, a 0,5 il colpo. Se la spruzzi, due secondi dopo il mare batte sullo scafo. Ogni luce che nasce o muore ha il suo relè.
- **Costo** nullo. **Rischio** 1. **Prova** `test_respiro_nave.gd`: in 20 minuti nessun gemito lontano dal fine corsa, nessuno da un punto senza oggetto. **Tocca** i rumori a caso (`eventi_casuali = false`). **Indietro** lo stesso interruttore.

### 5. L'acqua dice dove è lei · M · prima build
- **Vivi.** Sala, minuto 9. Ogni tuo passo torna dal fondo, un quarto di secondo dopo. Ti avvicini alla statua, e l'eco sparisce: i tuoi piedi suonano come dentro un armadio. C'è una cosa grande e morbida, qui, che si mangia i suoni. Un passo indietro, e la sala torna. Settanta minuti dopo, al buio, la sala smette di rimbombare. Davanti a te non c'è nessuna statua.
- **Come.** `addons/audio/voce_acqua.gd` legge `AcquaDiLei.fase_cambiata`. *Calma:* sciabordio in passo con `Nave`. *C'è:* il canto. *Arriva:* la firma. *Trattiene il fiato:* niente. Vale ovunque, e nell'orecchio non c'è altro (canone: tre segnali alla volta).
- **Tre segni in più, un posto ciascuno.** *La bolla sorda*, in sala: entro 6 metri da lei i riverberi scendono di 18 dB e il fondo di 8, in proporzione, con 1,5 s di sfumatura. *Le gocce che si intonano*, alle pozze: `Gocce.goccia_caduta` prende le note della coda, una alla volta, sbagliando il tempo (+13 centesimi, P). *La goccia al contrario*, ai boccaporti dei disegni falsi: una ogni 2,4 s, il suono dell'anello che si chiude di `acqua`.
- **La tanica.** Con acqua sua sulle spalle, a ogni firma qualcosa canticchia dietro la tua nuca **mezzo secondo prima**. L'acqua sa prima di te. Non mente mai: chi ascolta ha un vantaggio vero.
- **Costo** 8 lettori. **Rischio** 2: la bolla non deve sembrare un guasto. **Prova** nel banco: a 8, 4 e 2 metri la coda cala di 0, 6 e 12 dB. **Tocca** niente. **Indietro** tre interruttori.

### 6. Il tuo corpo · M · prima build
- **Vivi.** Esci dalla vaschetta: *sciac, sciac*, quattordici passi, ognuno un po' meno. Ti fermi, mezzo passo dopo il silenzio ti cade addosso, e ci trovi dentro una persona che respira. Sei tu. Smetti, per ascoltare meglio.
- **Come.** `addons/audio/corpo.gd`. *Passi:* la stessa suola scelta il 30 ottobre più il corpo del pavimento (piastrella, lamiera, grata, moquette, legno, vetroresina, gomma, acqua), otto campioni l'uno, scelti dal campo `passo` di materiali; lo strato bagnato segue `bagnato` di mani e si asciuga in 45 s. *Fiato:* solo aria, mai voce; i cinque stati di mani, mai due uguali di fila, mai sopra −38 LUFS; emette `fiato(secondi)` per la nuvoletta di atmosfera. *Getto:* sette materiali per tre pressioni, e 60 ms di buco quando prendi il bersaglio.
- **Costo** 2 MB. **Rischio** 2: un respiro in ciclo stanca. **Prova** 65 passi su cinque pavimenti, come nella diagnosi: ognuno col suo. **Tocca** i passi di oggi: suola uguale, pavimento nuovo. **Indietro** `corpo = false`.

### 7. Da lontano canta, da vicino sussurra · L · prima build
- **Vivi.** La senti da un'altra stanza, limpida. Ti avvicini e si abbassa. A tre metri è un filo. A un metro non canta più: è aria, plastica che si scolla, dita che scivolano sul vetro, e la sigla detta così piano che per sentirla trattieni il respiro. Poi smette di respirare anche lei. È lì che il viso si strappa.
- **Come.** `scripts/creature/jilly_voce.gd`, figlio dell'osso della testa: una bocca sola, un suono alla volta. Ogni frase ha tre file nati dalla stessa esecuzione (nei tubi, nella stanza, all'orecchio), suonati insieme da un `AudioStreamSynchronized` che li tiene in passo al campione (P): la distanza sposta solo i volumi. **Da 8 metri a uno scende da −26 a −34 LUFS, il riverbero sparisce, e arriva l'aria fra 5 e 9 kHz, che oggi nella sua voce non esiste: 49 dB in più (P).** Da ascoltare: `uscita/lei_stanza.wav`, `lei_orecchio.wav`, `lei_avvicinamento.wav`.
- **Sei voci.** *Canta:* firma, sigla, ninna nanna. *Lavora:* tre *mm* piccoli e contenti mentre riordina, oggetti posati dritti. *Tocca:* mano bagnata, ventose che si staccano, dita sul vetro, tentacolo sulla parete, applauso. *Imita:* la tua pompa rifatta con la bocca, il tuo bussare più uno, il tuo fischietto. *Ascolta:* niente, solo la palpebra, un clic di vinile; se tace di colpo ti sta ascoltando. *Si strappa:* vinile che cede in 0,35 s, dopo mezzo secondo di niente; poi l'urlo che c'è. L'umore sono tre gesti (`jilly_mente`): tre note in su, contenta; una che cala, delusa; niente, adesso.
- Le 18 code tagliate si rifanno: ogni suo suono muore in un secondo, mai di netto. E quando il rumore corre in un tubo sopra di te, corre davvero: `Audio.viaggia(nome, percorso, metri_al_secondo)`.
- **Costo** 96 file, 4 MB. **Rischio** 3: il sussurro fatto male diventa sensuale o buffo; niente parole, niente gemiti, niente bassi nel fiato. **Prova** spettro a 8, 3 e 1 metro; tre provini all'autore. **Tocca** il volume del canto vicino. **Indietro** la coppia lontano/vicino di `CantoPrima` (`audio.gd:2051`).

### 8. I momenti chiave, al decimo di secondo · M · prima build

| Scena | Copione |
|---|---|
| **Menu** | 0,0 sott'acqua, 600 Hz, pompa a 54 battiti · 1,9 il pelo si rompe, da 600 a 20.000 Hz in 0,35 s · 6,5 sigla da un altoparlante · 38,0-39,5 la pioggia si abbassa e restano sole le sei note · 40 il colpo da sotto, **al posto della settima** · 42,5 dall'acqua una voce ci prova: do♯ · 53-58 pioggia −12, e ti accorgi che canticchiava già (cap. 4) · «Nuova partita»: crepa, 0,25 s di silenzio vero, acqua |
| **Risveglio** | il ronzio del televisore è già quello del neon, lo stesso file che si sposta · tre secondi di nero: dentro la testa qualcuno canticchia sei note a bocca chiusa, e non sai chi è · la prima boccata apre il mondo, da 500 a 20.000 Hz in 0,35 s · fischio nelle orecchie, 6 s, a −40 · squalo di gomma e fiato, mai un ruggito · poi 40 s con solo la nave |
| **Sala** (`sala`, `apertura`) | la serranda cade · 0,25 s, il muro in fondo risponde: è lì che capisci quanto è grande · il tuono fa suonare seicento metri quadri di vetro · sei secondi di niente · poi la traversata: da 20.000 a 420 Hz in 1,2 s, le sei note a 12,0-15,6, il vuoto, lei |
| **Sala pompe** | tre anelli a 120 battiti, sol, si, re · leva · 1,0-6,0 la festa da quattro altoparlanti, 3 ms di ritardo ogni metro, dal secondo 28,0 della sigla, **strappata a 32,98** · il cuore rallenta · 12,9-15,9 silenzio e una goccia · 15,9 dal fondo dell'acqua: re, si, sol, si… do♯ · da qui lo scafo ronza su quell'accordo |
| **Show** | il do suona per la prima volta: la campana, poi la sala, poi lei, giusta, poi lo scafo |
| **Torre e tubi** | portone: 6 s senza un suono, poi la pioggia nel vuoto · dieci colpi, dall'alto fin dietro il muro · tre silenzi diversi: il risucchio (l'aria se ne va), l'anello (ovattato, il tuo fiato), l'acqua morta (solo gocce) |
| **Finale** (canone) | schianto · lei morde, poi più piano · sei note, si ferma, aspetta · silenzio, *clic* · il girotondo: piedini sul ferro, un passo per nota, nessuna voce · ti sdrai: *tum*, poi `giusto`, **e sotto c'è il do**; la tempesta smette di colpo, per la prima volta in due ore · *toc, toc, toc* dalla tanica, accanto all'orecchio · flash, nero, un motorino · **la settima, a bocca chiusa.** È la voce del risveglio. È la tua, di quando avevi cinque anni |

- **Come.** `Copione`, una lista di istanti e azioni agganciata a `fase_finale_cambiata` e ai segnali di menu e tecnici: un orologio solo per suono e luce. La voce nella testa è una gola di bambino nella stessa ottava di lei, senza riverbero, al centro, sotto i 900 Hz: com'è la tua quando canti a orecchie tappate. **Costo** 2 MB. **Rischio** 2. **Prova** il banco registra ogni copione e controlla gli istanti a ±30 ms. **Tocca** il nero muto prima del risveglio e dopo il finale. **Indietro** uno per uno.

### 9. La caccia: due ritmi, il tuo e il suo · M · dopo la prima build
- **Vivi.** Corri nel nero. I tuoi stivali. Dietro, sulle pareti, mani bagnate: *pam*, *pam*, più lente di te. Poi un colpo cade insieme a un tuo passo. Poi due. Quando ogni tuo passo ha sotto il suo, non serve voltarsi.
- **Come.** `inseguimento_colpo` smette di essere un tamburo e diventa i suoi tentacoli, in 3D: un colpo ogni 2,6 metri che fa lei, i tuoi passi ogni 1,3. Sotto gli 8 metri i suoi scivolano sui tuoi in 3 s. Nessuna musica fino alla spirale della torre, nessuna nel tunnel. Poi la porta della stazione, −40 dB in 1,2 s: sessanta secondi in cui l'unica cosa viva sei tu.
- **Costo** nullo. **Rischio** 3: `test_tunnel_*` e `test_inseguimento_suoni.gd` restano verdi. **Prova** dalla registrazione la distanza fra i colpi dà i metri entro il 10%. **Tocca** il ritmo scelto il 28 ottobre, che diventa un posto. **Indietro** `ritmo_mani = false`.

### 10. I bambini e il bagnino · M · dopo la prima build (le tre nocche subito)
- **Vivi.** Tre colpetti su ceramica, da destra: *vieni*. Vai a destra, ed era giusto. Più tardi, dietro un muro, un pastello che gratta. Ti fermi. Si ferma. Un passo. Una riga.
- **Come.** `voce_bimbi.gd`, un corpo sonoro per ciascuno. *Il cubo:* nocche di mattonella, acqua che si sposta quando inclina la testa, la voce chiusa in 25 cm d'aria (686 e 1.372 Hz). *L'agnellino:* lana zuppa, punti che tirano. *I quattro:* lo stesso passo nello stesso istante. Lei bussa di palmo, loro di mattonella: non si confondono mai, e le tre nocche dicono sempre il vero. Sei risatine sotto il secondo, una ogni sei minuti al massimo. *Il bagnino:* gomma stretta, vetroresina che flette, branchie, un fischietto; basso, come l'ha chiesto lui.
- **Costo** 40 file. **Rischio** 2: i bambini non piangono, non gridano, non parlano, mai. **Prova** sei provini. **Tocca** niente. **Indietro** per voce.

### 11. L'orchestra della nave · M · dopo la prima build
- **Vivi.** Un neon ronza. Ronzava anche prima. Però adesso tiene una nota. Un tubo, più in là, ne tiene un'altra, troppo vicina alla prima. Un cavo comincia. Cerchi la musica, e non c'è: è la stanza.
- **Come.** `orchestra_nave.gd` prende al massimo tre oggetti veri entro 15 metri (neon, tubo, cavo, vetro, turbina) e ne fa scivolare il ronzio in 8 s verso una nota della coda. Comanda `Regista.tensione`: 0-2 niente; 3-4 una nota; 5-6 due; 7-8 un grappolo a mezzo tono; 9-10 **tutto smette**. Mai un ciclo, mai una melodia.
- **Costo** tre lettori. **Rischio** 3: se si riconosce come musica è troppo forte, mai sopra il fondo. **Prova** tensione da 0 a 10 in due minuti, spettrogramma. **Tocca** gli stinger: ne restano tre in tutto il gioco. **Indietro** `orchestra = false`.

### 12. L'officina: chi non ha orecchie deve avere numeri · M · la prima cosa da fare
- **Vivi.** Lui apre F9, «Suoni», e sente sei provini da venti secondi, prima e dopo. Tutto il resto l'ha già bocciato la macchina.
- **Come.** `assets_src/audio/controllo.py` legge ogni file **dopo la compressione**. Su 269 di oggi (P): picco vero sotto −1,0 dBTP, 3 rossi · ultimi 4 ms sotto −46 dB dal picco, 18 rossi · novità dello spettro alla giunta sotto 1,25 volte il tipico, 11 rossi su 31 · componente continua sotto 0,002, 8 rossi. Da aggiungere: cinque varianti per ogni suono che torna e mai lo stesso file in 20 s (`ricerca`, 18), volume per famiglia ±1,5 LU (`livelli.json`), altezze ±30 centesimi, scatti sopra 6 kHz in finestre di 5 ms (contati solo sopra −60 dBFS, se no il silenzio dà falsi allarmi).
- **Il banco.** `test_banco_suono.gd`, senza schermo, registra il Master con `AudioEffectRecord` (funziona, M) in otto scene: sala, pozzo, corridoio, firma, leva, tunnel, stazione, menu. Rosso se il fondo esce da −44 ±4, se il silenzio passa −55, se la sua voce non supera il fondo di 6 dB in almeno tre terzi d'ottava, se due stanze hanno la stessa coda. Quattro minuti di CI (S). **Costo** zero nel gioco. **Rischio** 1. **Tocca** niente.

## 4. L'idea che nessuno si aspetta: canta dal primo secondo

Dalla schermata del titolo, sotto la pioggia, lei canticchia. Sempre. Non la senti, perché **non la puoi sentire**: ogni nota è calcolata per stare un filo sotto quello che la pioggia copre, istante per istante.

Minuto 9, entri in sala, la pioggia tace per sei secondi. Non c'è niente: ti sta ascoltando entrare. Minuto 79, la stessa sala, al buio. Lei si affaccia dalla fossa e il mare trattiene il fiato (`atmosfera`, 4): le gocce si fermano a mezz'aria, la pioggia si spegne in quattro decimi di secondo. Un secondo di niente. E sotto c'è una voce, a bocca chiusa, a metà di una frase. **Non comincia: continua.** Al posto della settima il mare ricade tutto insieme, e la copre di nuovo.

Non succede altro. Ma piove da più di un'ora. E da adesso, ogni volta che senti piovere, sai che cosa c'è sotto.

- **Come (P).** `AudioStreamSynchronized` con due tracce della stessa lunghezza, pioggia e canto, in passo al campione: il margine calcolato una volta in Python vale per sempre. Canto a −55 LUFS, 31 LU sotto la pioggia. Con la soglia di mascheramento per bande critiche: **a pioggia piena udibile lo 0% del tempo; con la pioggia a −12 dB, come nel menu quando la statua si riempie, il 50%; a −18 l'84%.** Il margine cresce col capitolo: −3 dB nel menu, 0 in sala, +3 nella sala al buio, dove qualcuno giurerà di averla sentita.
- **Perché funziona.** Non è uno spavento, è una scoperta all'indietro: rovina un'ora già giocata. E chi apre l'audio del menu e toglie la pioggia la trova davvero. Quel video lo farà qualcun altro per noi.
- **Costo** un file. **Taglia** S. **Rischio** 1. **Prova** `nascosta2.py` in CI: 0% a pioggia piena, almeno l'80% a −18. **Indietro** la traccia a −80.

## 5. Asset nuovi

Circa 280 file, 14 minuti, 13 MB (S), sotto i 14 che ci dà `tecnica`: Jilly 96, corpo e getto 110, bambini e bagnino 40, nave, acqua e pioggia 34. Tutto con `lib_audio.py`, `gola()`, `voce()`, `carillon()`, `bollicina()`, più i **46 campioni CC0 di Kenney già in `assets_src/audio/sorgenti/kenney/`**: contare su quelli, perché oggi la pagina di Kenney non dà più lo zip a uno script (M). Nessuna voce di persone vere, nessun servizio esterno.

| Suono | Ricetta: (P) se non è scritto altro |
|---|---|
| Nocca di mattonella | impulso da 1,2 ms in quattro risonanze a 1.870, 3.140, 4.780, 6.900 Hz (50, 34, 22, 14 ms) più un corpo a 235; per la testa del cubo anche 686 e 1.372 |
| Mano bagnata sul ferro | rumore 420-3.800 Hz per 55 ms, tonfo a 88 + 70·e^(−t/18 ms) Hz, ventosa che si stacca da 260 a 720 Hz dopo due decimi, tre gocce |
| Tentacolo sulla parete | tonfo a 52 + 95·e^(−t/22 ms) Hz per 0,24 s, schiaffo 300-2.600, acqua 900-4.200 per 0,6 s |
| Dita sul vetro | strappi a 620 Hz ±35% su 1, 2, 3 e 5 volte la base, Q 9; il vetro a 1.240, 2.730, 4.100 |
| Fiato | rumore in bande: dentro 620, 1.750, 2.900, 4.300 Hz; fuori 480, 1.350, 2.500. Calmo 1,55 + 2,1 s, paura 0,6 + 0,75 con un tremito a 7,2 Hz |
| Goccia intonata | bolla da 55 ms che sale del 3%, attacco di 4 ms fra 2.500 e 9.000 Hz; girata al contrario è l'anello che si chiude (S) |
| Scafo e cavo intonati | armoniche 1, 2, 3, 4, 7, 14 sulla nota; il cavo è rumore in risonanze strettissime (Q 140) a f, 2,003 f, 3,011 f, 4,03 f |
| Pastello | rumore 900-5.200 Hz, 3,5 tratti al secondo mai regolari, legno a 240, 415, 780 |
| Bambino a bocca chiusa | la gola di `genera_lei.py` a 290 e 1.050 Hz, niente sopra 1.500; coro di sei a −34 LUFS, per l'alba del menu |
| Sussurro di lei | rumore nelle tre formanti della vocale alzate del 12%, più una risonanza strettissima (Q 26) sulla quarta armonica: **la melodia resta nel fiato, sei note su sei entro 10 centesimi**; aria 5-9 kHz pari alla voce, niente sotto i 260 Hz, due schiocchi da 3 ms quando il vinile della bocca si scolla |
| Vinile che si strappa (S) | 40-70 schiocchi al secondo che accelerano, creste a 700 e 2.300 Hz, un colpo finale a 90 |

**Cicli:** sotto gli 8 secondi in WAV coi punti di ciclo; più lunghi, due lettori che si danno il cambio in dissolvenza, come già `AudioLei._respiro`. Mai `bpm` e `beat_count` dell'ogg: la giunta peggiora di sei volte (M).

## 6. Che cosa mi serve dagli altri

- **atmosfera:** `estremo`, `fra()`, `forza`, `lampo` e `tuono` di `Nave`; nel fiato del mare, un secondo di niente prima della voce. **regista:** `tensione` e stati. **luce:** `lei_battito` è anche il mio cuore. **acqua:** gli stati di `lingua_acqua.gd`.
- **racconto:** gli istanti del finale (`finale_culla.gd`): *tum*, tempesta che smette, tre *toc*, nero. **apertura:** 3 s di nero prima degli occhi. **menu:** segnale di voce sfiorata (la gomma sul vetro suona la nota dopo, la settima è muta).
- **interni:** le docce sulla coda. **infermeria_pozze:** bianco sol, rosa do. **show_vasca:** un segnale quando suona il do. **tecnici_tessera:** sol, si, re alle tre pompe. **torre_inseguimento:** sei pedane, `corda` come distanza.
- **materiali, meccaniche:** campo `passo` su ogni pavimento e muro, anche nelle stanze fatte da codice. **mani:** `bagnato`, stati del fiato, il punto dove tocchi. **jilly_mente, jilly_corpo:** `vicinanza`, `punto_luce`, umore, osso della testa, istante dello strappo.
- **interfaccia:** «Ascolto», «Colpi attenuati», didascalie a disegno con la direzione. **zone nuove:** scatole, varchi e dodici ossa in `stanze.json`. **tecnica:** quattro strati di fisica oltre al 10 dei raggi, banco in CI, volumi salvati da convertire.

## 7. Trappole: cosa non fare

1. **Riempire il silenzio.** Ogni reparto, a zona finita, vorrà «un po' di ambiente». No: chi lo chiede ascolti prima un minuto col quadro `ascolto`.
2. **Chiudere la coda prima dello show**, anche in un effetto, in una campanella, nella turbina. Un test la cerca.
3. **Lei forte da vicino.** È l'errore di tutti. Il volume è della mano che sbatte, non della sua bocca.
4. **Sporcare la grammatica.** La firma non cambia mai, non finge mai, dura 3,5 s e non si accorcia (2,6 solo nel modo «Da solo» del regista). Le tre nocche nemmeno.
5. **Musica in ciclo, ticchettii regolari, raschi ritmici, bollicine, tremolii.** Li ha già bocciati lui, uno per uno.
6. **Le trappole del motore, tutte misurate.** `area_mask` di un `AudioStreamPlayer3D` di serie vale 0: il riverbero d'area tace senza un errore. `Area3D` col solo `reverb_bus` fa sparire il suono diretto: serve anche `audio_bus_override`. I decibel dei filtri di `AudioStreamPlayer3D` valgono doppio: −12 scritti sono −24 veri. Nel riverbero `damping` è al contrario: alto vuol dire coda brillante. Sotto 0,6 s di coda non si va: le stanze sorde si fanno abbassando la mandata. `wet` e i filtri dei bus non si muovono a ogni fotogramma. Il compressore schiaccia circa il doppio di quanto dichiara, e non serve a fare silenzio.
7. **Fidarsi dei numeri e basta.** Dicono che un suono è pulito, mai che fa paura. Per quello ci sono le sue orecchie, venti secondi alla volta.
