# Suono, musica, voce, silenzio: «La settima nota»

Reparto `audio`, 24 dicembre 2026, sulla 0.6.1. (M) misurato: il vero `audio.gd` fatto girare in Godot 4.7.2 col Master registrato, o i 273 file letti uno per uno; (P) provato con un prototipo; (S) stimato. LUFS è il volume come lo sente l'orecchio, LU la sua differenza. Banco, ricette e provini da ascoltare: `/tmp/claude-0/s/039842774802/scratchpad/audio_banco/` (`*.py`, `prog/`, `gioco/`, `uscita/*.wav`): da copiare subito in `labs/audio/`, lo scratchpad non dura.

## 1. Diagnosi

1. **Non c'è un secondo di silenzio in tutto il gioco.** Fermo, nove metri sotto la sala: −21,1 LUFS. Camminando: −20,8. In cinquanta secondi il livello si muove di 1,2 LU (M). La colpa è di una riga: `_aggiorna_fondi` (`audio.gd:904`) tiene pioggia e vento al massimo finché esiste il nodo `Tempesta`, e `look_sala.gd:339` lo crea nella scena che contiene tutto il capitolo. Piove sulla cupola anche in infermeria, in fondo al pozzo e nel tunnel sotto il mare.
2. **Il silenzio che annuncia lei non esiste.** Luce, canto che muore, mezzo secondo di silenzio, uscita: è la regola del gioco (`acqua_di_lei.gd:77`). Oggi in quel mezzo secondo tace solo il canto: il livello passa da −22,2 a −21,7. La mano che esce è 10 LU sopra il resto (M). Con gli stessi file, e solo un altro missaggio, diventano 44 (P).
3. **Lei è coperta dalla pioggia.** Il canto lontano emerge di 4-5 dB in due o tre bande; senza la pioggia, che lì non ha motivo di esserci, di 17 (M).
4. **Una stanza sola per tutta la nave.** Un riverbero unico (`audio.gd:682`) con 2,8 s di coda (M): lo stesso nello stanzino e nella sala. E i file hanno già il loro cotto dentro. Niente è mai vicino, e nessun muro, porta o vetro cambia un suono.
5. **Il tuono è forte uguale sotto la cupola e in fondo al mare** (`audio.gd:1118`, senza posizione).
6. **La nave è un jukebox.** Un rumore a caso ogni sei secondi (`:952`), quindici file, circa 460 volte in 45 minuti (M), da punti inventati a 6-40 metri: nel muro, nel vuoto. Un gemito che non viene da niente, alla ventesima volta è tappezzeria.
7. **Cammini sempre sul bagnato.** `_bagnato_scena` è vero ovunque (`:1033`, `sala_principale.tscn:258`). Nessun pavimento dice di essere metallo. Quelli «scivolo» sono muti: `_nome_passo` chiede `passo_scivolo`, che nel catalogo non c'è (`:1224`).
8. **Quando i 28 lettori finiscono si spegne il più vecchio** (`:795`): cioè il suo canto, che dura 14 secondi.
9. **Tutto è alto uguale e scuro.** L'80% dei file sta in 11 dB; 214 su 269 hanno quasi tutta l'energia sotto i 4 kHz (M). Manca l'aria, ed è l'aria che fa sentire una bocca accanto all'orecchio.
10. **Difetti di fabbrica** (M): 11 cicli su 31 saltano alla giunta, 18 code sono tagliate, 3 picchi bucano −1 dB. In numpy erano puliti: si rompono con la compressione, e `verifica.py` non la guarda.
11. **Le cose sono mute.** Quattro fischietti, una radio, un cavallo a dondolo, lettini con le ruote. E 552 metri di tunnel quasi neri, dove l'orecchio è l'unico occhio.

**Da tenere, e non è poco:** la voce di lei (`genera_canto_sirena.py`), la sigla, l'urlo, il suono `giusto`, i passi di gomma, il cuore, la pausa asciutta dell'infermeria. La materia è buona. Manca chi la dirige.

## 2. La visione

> A occhi chiusi devi sapere tre cose: dove sei, quanta nave hai sopra la testa, e che lei ha appena smesso di cantare.

La sigla del parco finisce con sette note. Nel gioco ne senti sei: *mi re, re si, sol si*. Dal primo minuto la testa ti chiede la settima, e nessuno te la dà. Quando ci prova lei, sbaglia: mezzo tono troppo su. Poi, la prima volta che esce dall'acqua, capisci che cos'era quel mezzo secondo di silenzio: **il posto della settima nota**. Da lì in poi ogni silenzio della nave ha la sua forma.

Nello show la nota la suoni tu, e la nave, che da cinquanta minuti tratteneva il fiato, espira. Al portello lei canta fino alla sesta e la lascia a te. Poi sei bambini, una mano nella tua, il nero. E nel nero la settima, a bocca chiusa, da dentro la tua testa.

Tutto il resto serve a far sentire questo: un fondo così basso che ti accorgi del tuo respiro, una nave con un polmone solo, un'acqua che cambia voce quando lei c'è, e lei che **più è vicina, più canta piano**.

**Le quattro leggi dell'orecchio, per tutti i reparti.** (1) Ogni suono esce da una cosa che si può andare a vedere. (2) Il forte si paga prima, in silenzio. (3) Da lontano canta, da vicino sussurra: forte e vicina vuol dire che ti ha preso. (4) La settima nota giusta non suona mai prima dello show, in nessun file, nemmeno per sbaglio.

## 3. Interventi

La 12 si fa per prima, in mezza giornata serve già a tutti. Poi 1, 2 e 3 insieme.

### 1. Il silenzio ha un padrone · M · prima build
- **Vivi.** Sei in ginocchio davanti alla grata. Sotto di te qualcuno canta piano. Smette. E in un decimo di secondo smette anche la nave: niente ferro, niente mare, niente. Cade una goccia dalla tua manica. Poi una mano bagnata sbatte sulle sbarre, ed è la cosa più forte che hai sentito in dieci minuti.

| LUFS, stessa scena e stessi file, 62 s nelle pozze | oggi (M) | nuovo (P) |
|---|---|---|
| fermo, solo il fondo | −21,4 | −43,5 |
| i tuoi passi | −20,2 | −28,3 |
| lei che canta lontano | −22,2 | −32,8 |
| il «silenzio» | −21,7 | −52,0 |
| la mano che esce | −11,4 | −7,9 |
| **dal silenzio al colpo** | **10 LU** | **44 LU** |

- **Come.** `addons/audio/missaggio.gd`, figlio di `Audio`. Bus sotto `Mondo`: Fondo, Nave, Stanza (oggi Effetti), Lei, Bimbi, Corpo, Zaino, Musica, più i riverberi; Interfaccia fuori. Ogni bus ha un `AudioEffectAmplify`, **l'unica manopola che si sfuma**: `set_bus_volume_db` a ogni fotogramma, come fa oggi `_applica_volumi` (`:741`), lascia gradini 50 volte più grandi del segnale (M). I *quadri* sono righe di `missaggio.json`, e chi li vuole li chiede per nome: ascolto (l'ATTESA del regista: fondo −6, nave −12 in 1,5 s), silenzio, sorda (5), festa (−12), sott'acqua (600 Hz), fonendoscopio (350 Hz, −18 in 0,25 s), anello sul mare (via i riverberi, 700 Hz), stazione (−40 in 1,2 s), orecchie che fischiano (1,5 s).
```gdscript
Audio.silenzio(secondi, db := -60.0, salvo := [])    # si chiude in 0,12 s, ogni bus per conto suo
Audio.quadro(&"ascolto", 1.5); Audio.lascia(&"ascolto", 4.0)
Audio.viaggia(nome, percorso, metri_al_secondo)       # il gorgoglio che ti supera nel tubo
```
- `silenzio` provato sul codice vero: sotto −60 in 0,11 s, il colpo dopo arriva intero (P). **La goccia dalla manica resta sempre**: dice che il gioco non si è rotto. Nei lettori la priorità batte l'età: Lei, Corpo e Bimbi non si rubano mai, e i lettori diventano 48.
- **Il volume dell'autore.** `ABBASSAMENTO_GENERALE_DB` da −20 a −3 e cursore quadratico, di serie al 70%: −9 in tutto. Il fondo che sente lui scende di 11 dB, i colpi salgono di 14. Opzione «Ascolto»: Cuffie, Casse, Notte (18-24, 12-15 e 8-10 LU fra piano e forte), più «Colpi attenuati». Nessuna domanda al primo avvio: la calibrazione l'ha già bocciata.
- **Costo** 48 lettori e 6 riverberi: 16% di un nucleo a 2,1 GHz (M), GPU zero. **Rischio** 2: sulle casse di un portatile il fondo si perde, per questo c'è «Casse». **Prova** `banco_suono.gd` (12) rosso se il silenzio passa −55 o il salto scende sotto 30 LU. **Tocca** i −20 dB del 18 ottobre. **Indietro** `Missaggio.attivo = false`.

### 2. La settima nota · M · prima build
- **Vivi.** Rapide, minuto 26. Acqua ferma. Cinque note, piano, da sotto. La sesta si spegne a metà. La settima la finisci tu, in testa, e in quel momento la pozza si apre.
- **Come.** `addons/audio/spartito.gd`, un solo posto per tutte le altezze del gioco: `CODA = [88, 86, 86, 83, 79, 83]` e `settima()`, che vale 85 (il do♯ di lei) prima dello show e 84 (il do) dopo, salvato in `GameState`. **L'avviso di 3,5 s diventa una firma**: cinque note da 0,40 s nei due secondi della luce, la sesta che muore in un secondo, mezzo secondo di niente. Provata con la sua voce, due ottave sotto la sigla: ogni nota entro 26 centesimi di semitono, anche negli avvisi da 2,6 e 4,2 s (P). Sei gole diverse, sempre lo stesso disegno, dal minuto 21 alla fine: è la grammatica del pericolo.

| Dove | Le sei | La settima |
|---|---|---|
| Menu | il carillon, tagliato a 32,98 s (`sigla_pulita.ogg`: il do cade a 33,00) | un colpo da sotto, al suo posto; poi lei, do♯ |
| Docce | cinque docce: mi, re, si, sol e la quinta, il do, che cade sulla paperella e stona | togli la paperella, e la nota stonata c'è ancora |
| Sala, pulsante della sua vasca | la sigla, tagliata | do♯, solo se le dai le spalle |
| Pompe | sol, si, re: l'accordo di `giusto`. **Ogni enigma risolto dice già «non ancora»** | da qui lo scafo resta appeso su quell'accordo |
| Ogni sua acqua | la firma | il silenzio |
| Pozze | turchese mi, viola re, arancione si, bianco sol | il rosa è il do, muto: un tonfo vuoto |
| Show | le campane | **il do, tuo.** In 6 s lo scafo si posa su do |
| Torre | sei salti, ogni pedana una nota | la bocca del serpente: silenzio |
| Portello | lei, giuste | la lascia a te |

- **Lo scafo che risolve** è provato: sol-si-re (98, 123,5 e 146,8 Hz) scivola su sol-do-mi con `pitch_scale` a 1,0595 e 1,1225; il do sale di 27 dB, il si scende di 29 (P). Nessuno saprà dire perché si sente meglio.
- Chi cambia per colpa mia: gli interni (le docce suonano la coda e non la prima battuta: cinque altezze uguali, e il do è della paperella) e le pozze (bianco sol, rosa do).
- **Costo** nullo, 1 MB. **Rischio** 2: se la nota giusta scappa una volta, l'idea muore. **Prova** `test_settima.gd`: nessun file con la coda intera prima dello show; altezze entro 30 centesimi. **Tocca** la cadenza della sigla nel titolo e il canto del 15 novembre, che resta quando lei è lontana. **Indietro** `Spartito.attivo = false`.

### 3. Ogni stanza ha una voce, ogni muro pesa · M · prima build
- **Vivi.** Chiudi la porta dello stanzino, e la tempesta diventa un filo sotto la porta. Qui la tua tosse non torna indietro. Fuori passa qualcuno che canticchia: il suono arriva dalla porta, non dal muro. Quando riapri, la sala ti cade addosso.
- **Come.** `addons/audio/stanze.gd` e `stanze.json`: scatole come `ZonaNebbiaViola.contiene()`, con tipo di riverbero, quanta tempesta arriva, varchi. Godot non ha HRTF né convoluzione (M), quindi lo spazio si fa con quattro cose vere:
  - *la stanza della sorgente:* un'`Area3D` per categoria con la stessa forma, su strati di fisica solo dell'audio, che manda al riverbero di quella stanza e lascia il suono diretto sul suo bus;
  - *i muri:* tre raggi per fotogramma, a turno fra le sorgenti vive. Un muro −5 dB e scuro da 1.200 Hz, due −10 da 450, un vetro −7 da 900. Se c'è una porta a meno di 6 metri il suono si sposta sulla porta;
  - *la profondità:* pioggia e tuono hanno un `cielo` da 0 a 1. Sotto coperta il tuono è solo un colpo nello scafo, sotto i 70 Hz, col ritardo che dà `Nave`;
  - *alle spalle:* ciò che sta dietro perde 7 dB sopra i 3.500 Hz e 2 in tutto. Poco, ma basta girarsi per capire.

| Zona | Coda (`room_size`) | Cielo | A occhi chiusi la riconosci da |
|---|---|---|---|
| Menu | 3,9 s (0,92) | 1 | pioggia sul vetro, catene, carillon |
| Corridoio dello scafo | 2,2 (0,80) | 0,25 | la lama d'acqua che viene e torna |
| Cabine | nessuna (−20) | 0 | moquette: il mondo si chiude. Sei porte, *clac* |
| Docce, spogliatoi | 1,1 (0,50) brillante | 0 | cinque gocce; un'anta a ogni rollio |
| Stanzino | nessuna (−24) | 0,1 | la lanterna che gira, il tuo fiato |
| Sala | 4,0 (0,93) | 1 | un passo che torna dopo due decimi |
| Fondo della piscina | 1,1 (0,50) | 0,8 | la pioggia diventa un soffitto |
| Pozzo, onde | 2,0 (0,75) | 0 | il mare dall'altra parte della lamiera |
| Sala pompe | 1,5 (0,65) | 0 | tre note tenute, poi una nave appesa |
| Rapide | 1,7 (0,70) | 0,1 | ogni pozza ha la sua goccia |
| Raccordo, oblò | 1,0 (0,45) | 0 | dita sul vetro |
| Fiume | 1,3 (0,60) scura | 0 | gomma, un carillon che si scarica |
| Disegni falsi | 1,0 (0,40) | 0 | un pastello dietro il muro, che si ferma con te |
| Infermeria | nessuna (−20) | 0 | la lastra che ronza. Qui la nave tace: è il riposo |
| Pozze | 0,9 (0,35) brillante | 0 | quattro note di vetro e un tonfo |
| Scala di servizio | 2,2 (0,80) | 0,1 | un passo in più |
| Camerini | nessuna (−24) | 0 | lampadine, piume, niente |
| Teatro, vasca | 1,1 → 3,5 (0,90) | 0 | tre casse, tre strumenti |
| Magazzino | nessuna (−24) | 0,1 | 240 peluche: la stanza più sorda, senti il tuo cuore |
| Sala al buio | 4,0 (0,93) | 1 | la stessa sala senza la corrente |
| Torre | 4,4 (0,95) | 0,9 | una goccia che non arriva mai in fondo |
| Tubi | 0,6 più un ritorno a 23 ms | 0 | i giunti; lei solo fra 300 e 1.800 Hz |
| Tunnel | 2,4 (0,82) | 0 | due ritmi: i tuoi passi, le sue mani |
| Stazione | nessuna (−26) | 0 | niente |

- **Costo** 0,1 ms CPU (S). **Rischio** 3: varchi sbagliati, suoni che saltano di stanza. **Prova** `test_stanze.gd`: un clic in ogni stanza registrato dal Master, coda entro il 15% dalla tabella; lo stesso clic dietro il muro. **Tocca** il riverbero unico. **Indietro** `Stanze.attive = false`.

### 4. La nave geme con un respiro solo · M · prima build
- **Vivi.** Pende: la lamiera si tira, un lamento basso che sale di tono. In cima, uno schiocco. Poi tutto quello che è appeso si muove, le catene, gli sportelli, una palla che rotola via. Dopo cinque minuti respiri con lei. Al ventesimo la nave pende, la lamiera si tira, e lo schiocco non arriva. Trattiene il fiato. Anche tu.
- **Come.** `addons/audio/respiro_nave.gd` ascolta `Nave.estremo(lato, u)` e legge `Nave.fra(2.2)`, così la tensione comincia 2,2 s prima del fine corsa e il tono segue la velocità (0,94 → 1,04). Un gemito ogni 14-30 s, non a ogni rollio. **Dodici ossa per zona**: punti fissi e visibili (un'ordinata, un tubo, una porta), mai un punto a caso. `trattieni(n)` è del regista, sei volte in tutto. La grande onda: a −1,2 s silenzio, a 0 le catene si allentano, a 0,5 il colpo. Quando la spruzzi, il mare batte sullo scafo due secondi dopo.
- **Costo** nullo. **Rischio** 1. **Prova** `test_respiro_nave.gd`: in 20 minuti nessun gemito fuori dal fine corsa, nessuno da un punto senza oggetto. **Tocca** i rumori a caso (`eventi_casuali = false`). **Indietro** lo stesso interruttore.

### 5. L'acqua dice dove è lei · M · prima build
- **Vivi.** Acqua nera: sciaborda a tempo con la nave. Ti avvicini, e qualcosa non torna. Quell'acqua si muove **fuori tempo**. Dal tubo le gocce hanno cominciato a cadere intonate. Un altro passo, e la tua eco sparisce: i tuoi piedi suonano come dentro un armadio. C'è una cosa grande e morbida, qui, che si mangia i suoni.
- **Come.** `addons/audio/voce_acqua.gd` su ogni `WaterBody`, legge `AcquaDiLei.fase_cambiata`. *Calma:* sciabordio in passo con `Nave`. *C'è:* un labbro d'acqua ogni 2,4 s, lo stesso anello che si vede (jilly_mente), e le gocce di `Gocce.goccia_caduta` prendono le note della coda, una dopo l'altra, sbagliando il tempo (bolla intonata a +13 centesimi, P). *Arriva:* la firma. *Specchio:* niente.
- **La bolla sorda.** Entro 6 metri da lei i riverberi scendono di 18 dB e il fondo di 8, in proporzione alla distanza. Lo impari al minuto 8, davanti alla statua della vasca, quando è ancora «solo una statua»: giri intorno e la sala, che rimbomba dappertutto, lì smette.
- **La tanica.** Con acqua sua sulle spalle, a ogni firma qualcosa canticchia dietro la tua nuca **mezzo secondo prima**. L'acqua sa prima di te. Non è mai una bugia: chi ascolta ha un vantaggio vero.
- **Costo** 8 lettori. **Rischio** 2: non deve sembrare un guasto, quindi la bolla ha 1,5 s di sfumatura. **Prova** nel banco: a 8, 4 e 2 metri la coda cala di 0, 9 e 18 dB. **Tocca** niente. **Indietro** tre interruttori.

### 6. Il tuo corpo · M · prima build
- **Vivi.** Esci dalla vaschetta: *sciac, sciac*, quattordici passi, ognuno un po' meno. Ti fermi, mezzo passo dopo il silenzio ti cade addosso, e ci trovi dentro una persona che respira. Sei tu. Smetti, per ascoltare meglio.
- **Come.** `addons/audio/corpo.gd`. *Passi:* la stessa suola di gomma scelta il 30 ottobre, più il corpo del pavimento (piastrella, lamiera, grata, moquette, legno, vetroresina, gomma, acqua), otto campioni l'uno; meta `superficie` di meccaniche; lo strato bagnato segue `bagnato` di mani e si asciuga in 45 s. `passo_scivolo` e il metallo tornano a suonare. *Fiato:* solo aria, mai voce, i cinque stati di mani, mai due uguali di fila, mai sopra −38 LUFS; emette `fiato(secondi)` per la nuvoletta di atmosfera. *Getto:* sette materiali per tre pressioni, e 60 ms di buco quando prendi il bersaglio. Le mani sulle cose suonano sempre: è metà del «si tocca tutto».
- **Costo** 5 MB. **Rischio** 2: un respiro in ciclo stanca. **Prova** 65 passi su cinque pavimenti, come nella diagnosi: ognuno col suo. **Tocca** i passi di oggi: suola uguale, pavimento nuovo. **Indietro** `corpo = false`.

### 7. Da lontano canta, da vicino sussurra · L · prima build
- **Vivi.** La senti da un'altra stanza, limpida. Ti avvicini e si abbassa. A tre metri è un filo. A un metro non canta più: è fiato, labbra bagnate, dita che accarezzano il vetro, e la tua sigla detta così piano che per sentirla trattieni il respiro. Poi smette di respirare anche lei. È lì che il viso si strappa.
- **Come.** `scripts/creature/jilly_voce.gd`, figlio dell'osso della testa: una bocca sola, un suono alla volta. Ogni frase ha tre file nati dalla stessa esecuzione (nei tubi, nella stanza, all'orecchio), suonati insieme da un `AudioStreamSynchronized`, che li tiene in passo al campione (P): la distanza sposta solo i volumi. **Da 8 metri a uno scende da −26 a −34 LUFS, mentre l'aria fra 5 e 9 kHz sale di 12 dB e il riverbero sparisce.** Sei voci:

| Voce | Suoni |
|---|---|
| Canta | la firma; la sigla; la ninna nanna; dopo lo show, giusta |
| Lavora | tre *mm* piccoli e contenti mentre riordina; oggetti posati dritti; lana pettinata |
| Tocca | mano bagnata, ventose che si staccano, dita sul vetro, tentacolo sulla parete, applauso |
| Imita | la tua pompa rifatta con la bocca, il tuo bussare più uno, il tuo fischietto |
| Sente | niente: solo la palpebra, un clic di vinile. Quando tace di colpo, ti sta ascoltando |
| Si strappa | vinile che cede, 0,35 s, dopo mezzo secondo di niente; poi l'urlo che c'è |

- L'umore sono tre gesti (jilly_mente): tre note in su, contenta; una che cala, delusa; niente, adesso. Le 18 code tagliate si rifanno: ogni suo suono muore in un secondo, mai di netto.
- **Costo** 96 file, 6 MB. **Rischio** 3: il sussurro fatto male diventa sensuale o buffo; niente parole, niente gemiti, frequenza bassa del fiato fuori. **Prova** spettro a 8, 3 e 1 metro; l'autore ascolta tre provini. **Tocca** il volume del canto vicino. **Indietro** si torna alla coppia lontano/vicino di `CantoPrima` (`audio.gd:2051`).

### 8. I momenti chiave, al decimo di secondo · M · prima build

| Scena | Copione |
|---|---|
| **Menu** | 0,0 sott'acqua, 600 Hz, pompa a 54 battiti · 1,9 il pelo si rompe, da 600 a 20.000 Hz in 0,35 s · 6,5 sigla da un altoparlante · 38,0-39,5 la pioggia si abbassa e restano sole le sei note · 40 il colpo da sotto, **al posto della settima** · 42,5 dall'acqua una voce ci prova: do♯ · 53-58 pioggia −12, e ti accorgi che canticchiava già (cap. 4) · «Nuova partita»: crepa, 0,25 s di silenzio vero, acqua |
| **Risveglio** | nero: il ronzio del televisore è già quello del neon, lo stesso file che si sposta · a 3 s, da dentro la testa, qualcuno canticchia sei note a bocca chiusa, e non sai chi è · la tua prima boccata apre il mondo, da 500 a 20.000 Hz in 0,35 s · fischio nelle orecchie, 6 s, a −40 · squalo di gomma e fiato, mai un ruggito · poi 40 s con solo la nave |
| **Sala pompe** | tre anelli a 120 battiti, sol, si, re · leva · 1,0-6,0 la festa da quattro altoparlanti, 3 ms di ritardo ogni metro, dal secondo 28,0 della sigla, **strappata a 32,98** · il cuore rallenta · 12,9-15,9 silenzio e una goccia · 15,9 dal fondo dell'acqua: re, si, sol, si… do♯ · da qui lo scafo ronza su quell'accordo |
| **Show** | il do suona per la prima volta: la campana, poi la sala, poi lei, giusta, poi lo scafo |
| **Torre, tubi** | portone: 6 s senza un suono, poi la pioggia nel vuoto · dieci colpi, dall'alto fin dietro il muro · tre silenzi diversi: il risucchio (l'aria se ne va), l'anello (ovattato, il tuo fiato), l'acqua morta (solo gocce) |
| **Finale** | schianto · lei al portello, sei note, si ferma, aspetta · i bambini zitti, come ha voluto lui: solo sei fiati piccoli · le gocce, la mano, il nero · **la settima, a bocca chiusa: la stessa voce del risveglio.** Eri tu |

- **Come.** `Copione` (una lista di istanti e azioni, agganciata a `fase_finale_cambiata`, ai segnali dei tecnici e del menu), un orologio solo per suono e luce. La voce dentro la testa: niente riverbero, al centro, sotto i 900 Hz, com'è la tua quando canti a orecchie tappate. **Costo** 2 MB. **Rischio** 2. **Prova** il banco registra ogni copione e controlla gli istanti a ±30 ms. **Tocca** il nero muto prima del risveglio e dopo il finale (la voce del nero la decide racconto). **Indietro** uno per uno.

### 9. La caccia: due ritmi, il tuo e il suo · M · dopo la prima build
- **Vivi.** Corri nel nero. I tuoi stivali. Dietro, sulle pareti, mani bagnate: *pam*, *pam*, più lente di te. Poi un colpo cade insieme a un tuo passo. Poi due. Quando ogni tuo passo ha sotto il suo, non serve voltarsi.
- **Come.** `inseguimento_colpo` smette di essere un tamburo e diventa i suoi tentacoli: suoni in 3D, un colpo ogni 2,6 metri che fa lei, i tuoi passi ogni 1,3. Sotto gli 8 metri i suoi colpi scivolano sui tuoi in 3 s. Nessuna musica fino alla spirale della torre, nessuna nel tunnel. Poi la porta della stazione, −40 dB in 1,2 s: sessanta secondi in cui l'unica cosa viva sei tu.
- **Costo** nullo. **Rischio** 3: i `test_tunnel_*` e `test_inseguimento_suoni.gd` restano verdi. **Prova** registrazione: la distanza fra i colpi dà i metri entro il 10%. **Tocca** il ritmo scelto il 28 ottobre, che diventa un posto. **Indietro** `ritmo_mani = false`.

### 10. I bambini e il bagnino · M · dopo la prima build (le tre nocche subito)
- **Vivi.** Tre colpetti su ceramica, da destra: *vieni*. Vai a destra, ed era giusto. Più tardi, dietro un muro, un pastello che gratta. Ti fermi. Si ferma. Un passo. Una riga.
- **Come.** `voce_bimbi.gd`, un corpo sonoro per ciascuno. *Il cubo:* nocche di mattonella, acqua che si sposta nella testa quando la inclina, la voce chiusa in 25 cm d'aria (686 e 1.372 Hz). *L'agnellino:* lana zuppa, punti che tirano, zoccoletti molli. *I quattro:* lo stesso passo nello stesso istante. Le tre nocche dicono sempre il vero, come la firma. Sei risatine sotto il secondo, una ogni sei minuti al massimo, mai prima di un pericolo. *Il bagnino:* gomma stretta, vetroresina che flette, branchie, un fischietto lontano; basso, come l'ha chiesto lui.
- **Costo** 40 file. **Rischio** 2: i bambini non piangono, non gridano, non parlano, mai. **Prova** sei provini. **Tocca** niente. **Indietro** per voce.

### 11. L'orchestra della nave · M · dopo la prima build
- **Vivi.** Un neon ronza. Ronzava anche prima. Però adesso tiene una nota. Un tubo, più in là, ne tiene un'altra, troppo vicina alla prima. Un cavo comincia. Cerchi la musica, e non c'è: è la stanza.
- **Come.** `orchestra_nave.gd` prende al massimo tre oggetti veri entro 15 metri (neon, tubo, cavo, vetro, turbina) e ne fa scivolare il ronzio in 8 s verso una nota della coda. Comanda `Regista.tensione`: 0-2 niente; 3-4 una nota; 5-6 due; 7-8 un grappolo a mezzo tono; 9-10 **tutto smette**. Mai un ciclo, mai una melodia, mai il do prima dello show.
- **Costo** tre lettori. **Rischio** 3: se si riconosce come musica, è troppo forte: mai sopra il fondo. **Prova** tensione da 0 a 10 in due minuti, spettrogramma. **Tocca** gli stinger: ne restano tre in tutto il gioco. **Indietro** `orchestra = false`.

### 12. L'officina: chi non ha orecchie deve avere numeri · M · la prima cosa da fare
- **Vivi.** Lui preme F9, «Suoni», e sente sei provini da venti secondi, uno per scena, prima e dopo. Il resto l'ha già bocciato la macchina.
- **Come.** `assets_src/audio/controllo.py` legge il file **dopo la compressione**. Il prototipo gira su tutta la libreria in pochi minuti (P):

| Controllo | Soglia | Oggi, su 269 |
|---|---|---|
| picco vero, sovracampionato 4 volte | sotto −1,0 dBTP | 3 rossi |
| coda: ultimi 4 ms rispetto al picco | sotto −46 dB | 18 rossi |
| giunta del ciclo: novità dello spettro | sotto 1,25 volte il tipico | 11 rossi su 31 |
| componente continua | sotto 0,002 | 8 rossi |
| volume per famiglia (`livelli.json`) | ±1,5 LU | nessun bersaglio |
| scatti: energia sopra 6 kHz in 5 ms | sotto +20 dB sulla mediana, contata solo sopra −60 dBFS | da fare |
| altezza dei file con nota | ±30 centesimi | da fare |

- **Il banco.** `godot/tests/banco_suono.gd`, senza schermo, registra il Master con `AudioEffectRecord` (funziona, M) in otto scene: sala, pozzo, corridoio, firma, leva, tunnel, stazione, menu. Rosso se il fondo esce da −44 ±4, se il silenzio passa −55, se la sua voce non supera il fondo di 6 dB in almeno tre terzi d'ottava, se due stanze hanno la stessa coda. Quattro minuti di CI (S).
- **Costo** zero nel gioco. **Rischio** 1. **Tocca** niente. **Indietro** non serve.

## 4. L'idea che nessuno si aspetta: canta dal primo secondo

Dalla schermata del titolo, sotto la pioggia, lei canticchia. Sempre. Non la senti, perché **non la puoi sentire**: ogni nota è calcolata per stare un filo sotto quello che la pioggia copre, istante per istante.

Minuto 7, entri in sala, la pioggia tace per sei secondi. Non c'è niente. Minuto 79, la stessa sala, al buio. Lei si affaccia dalla fossa e il mare trattiene il fiato (`atmosfera`, 4): le gocce si fermano a mezz'aria, la pioggia si spegne in quattro decimi di secondo. Un secondo di niente. E sotto c'è una voce, a bocca chiusa, a metà di una frase. **Non comincia: continua.** Mi, re, re, si, sol, si. Al posto della settima il mare ricade tutto insieme, e la copre di nuovo.

Non succede altro. Ma piove da un'ora e mezza. E da adesso, ogni volta che senti piovere, sai che cosa c'è sotto.

- **Come (P).** `AudioStreamSynchronized` con due tracce della stessa lunghezza, pioggia e canto, in passo al campione: il margine calcolato una volta in Python vale per sempre. Canto a −55 LUFS, 31 LU sotto la pioggia. Con la soglia di mascheramento per bande critiche: **a pioggia piena udibile lo 0% del tempo; con la pioggia a −12 dB, come nel menu quando la statua si riempie, il 50%; a −18 l'84%.** Aggiungerlo cambia il volume di cinque millesimi di LU. Il margine cresce col capitolo: −3 dB nel menu, 0 in sala, +3 nella sala al buio, dove qualcuno giurerà di averla sentita.
- **Perché funziona.** Non è uno spavento, è una scoperta all'indietro: rovina due ore già giocate. E chi estrae l'audio del menu e toglie la pioggia la trova davvero. Quel video lo farà qualcun altro per noi.
- **Costo** un file. **Taglia** S. **Rischio** 1. **Prova** `nascosta2.py` in CI: 0% a pioggia piena, almeno l'80% a −18. **Indietro** la traccia a −80.

## 5. Asset nuovi

Circa 280 file, 14 minuti, 10-16 MB (S): Jilly 96, corpo e getto 110, bambini e bagnino 40, nave, acqua e pioggia 34. Tutto con `lib_audio.py`, `gola()`, `voce()`, `carillon()`, `bollicina()`, più i **46 campioni CC0 di Kenney già in `assets_src/audio/sorgenti/kenney/`**. Contare su quelli: oggi la pagina di Kenney non dà più lo zip a uno script (M). Nessuna voce di persone vere, nessun servizio esterno. Suola, stoffa, cerniere e porte partono dai campioni, il resto si sintetizza:

| Suono | Ricetta (P salvo dove scritto) |
|---|---|
| Nocca di mattonella | impulso da 1,2 ms in quattro risonanze 1.870, 3.140, 4.780, 6.900 Hz (50, 34, 22, 14 ms) più un corpo a 235; per la testa del cubo si aggiungono 686 e 1.372 |
| Mano bagnata su ferro | rumore 420-3.800 Hz per 55 ms, tonfo a 88 + 70·e^(−t/18 ms) Hz, ventosa che si stacca da 260 a 720 Hz dopo due decimi, tre gocce |
| Tentacolo sulla parete | tonfo a 52 + 95·e^(−t/22 ms) Hz per 0,24 s, schiaffo 300-2.600, acqua 900-4.200 per 0,6 s |
| Dita sul vetro | strappi a 620 Hz ±35% su 1, 2, 3 e 5 volte la base, Q 9; il vetro a 1.240, 2.730, 4.100 |
| Fiato | rumore in quattro bande: dentro 620, 1.750, 2.900, 4.300 Hz; fuori 480, 1.350, 2.500. Calmo 1,55 + 2,1 s, paura 0,6 + 0,75 con un tremito a 7,2 Hz |
| Goccia intonata | bolla che dura 55 ms e sale del 3%; attacco di 4 ms fra 2.500 e 9.000 |
| Pompa e scafo intonati | armoniche 1, 2, 3, 4, 7, 14 sulla nota |
| Cavo che canta | rumore in quattro risonanze strettissime (Q 140) su f, 2,003 f, 3,011 f, 4,03 f |
| Pastello | rumore 900-5.200 Hz, 3,5 tratti al secondo mai regolari, legno a 240, 415, 780 |
| Bambino a bocca chiusa | la gola di `genera_lei.py` a 290 e 1.050 Hz, niente sopra 1.500; coro di sei a −34 LUFS, per l'alba del menu |
| Sussurro di lei (S) | la stessa `voce()` con aspirazione al 90%, corde quasi zero, bocca a 5-9 kHz, saliva: schiocchi da 3 ms |
| Vinile che si strappa (S) | 40-70 schiocchi al secondo che accelerano, creste a 700 e 2.300 Hz, un colpo finale a 90 |

**Cicli:** sotto gli 8 secondi in WAV coi punti di ciclo; più lunghi, due lettori che si danno il cambio in dissolvenza, come già `AudioLei._respiro`. Mai `bpm` e `beat_count` dell'ogg: la giunta peggiora di sei volte (M).

## 6. Che cosa mi serve dagli altri

- **atmosfera:** `estremo`, `fra()`, `forza`, `lampo` e `tuono` di `Nave`; il mare che trattiene il fiato, con un secondo di niente prima della voce. **regista:** `tensione` e stati; `quadro` e `silenzio` hanno la firma che ha chiesto. **luce:** `lei_battito` è anche il mio cuore.
- **menu:** segnale di voce sfiorata (la gomma sul vetro suona la nota dopo, la settima è muta); colpo a 40 s. **apertura:** 3 s di nero prima degli occhi. **racconto:** sì o no alla voce nella testa, all'inizio e alla fine: è mia, o di lei?
- **interni:** le docce sulla coda. **infermeria_pozze:** bianco sol, rosa do. **show_vasca:** un segnale quando suona il do. **tecnici_tessera:** sol, si, re alle tre pompe. **torre_inseguimento:** sei pedane, `corda` come distanza.
- **meccaniche, materiali:** meta `superficie` su ogni pavimento e muro, anche nelle stanze fatte da codice. **mani:** `bagnato`, stati del fiato, il punto dove tocchi. **jilly_mente:** `vicinanza`, `punto_luce`, umore. **jilly_corpo:** osso della testa, istante dello strappo. **bambini_squalo:** passi dei quattro in fase.
- **acqua:** l'anello ogni 2,4 s, visibile e udibile. **post_camera:** il corpo che si ferma nel silenzio, come proposto. **interfaccia:** «Ascolto», «Colpi attenuati», didascalie a disegno con la direzione. **zone nuove:** scatole, varchi e dodici ossa in `stanze.json`, un'ora per zona.
- **tecnica:** strati di fisica per l'audio, banco in CI, volumi salvati da convertire (versione 3).

## 7. Trappole: cosa non fare

1. **Riempire il silenzio.** Ogni reparto, a zona finita, vorrà «un po' di ambiente». No: chi lo chiede ascolti prima un minuto col quadro `ascolto`.
2. **La settima nota giusta prima dello show**, anche solo in un effetto, in una campanella, nella turbina. Un test la cerca.
3. **Lei forte da vicino.** È l'errore di tutti. Il volume è della mano che sbatte, non della sua bocca.
4. **Sporcare la grammatica.** La firma non cambia mai, non finge mai, non si accorcia sotto i 2,6 s. Le tre nocche nemmeno.
5. **Musica in ciclo, ticchettii regolari, raschi ritmici, bollicine, tremolii.** Li ha già bocciati lui, uno per uno.
6. **Le trappole del motore, tutte misurate.** `area_mask` di un `AudioStreamPlayer3D` vale 0: il riverbero d'area tace senza un errore. `Area3D` col solo `reverb_bus` fa sparire il suono diretto: serve anche `audio_bus_override`. Nel riverbero `damping` è al contrario: alto vuol dire coda brillante. Sotto `room_size` 0 non si va: la coda più corta è 0,6 s, le stanze sorde si fanno abbassando la mandata. `wet` e il taglio dei filtri non si muovono a ogni fotogramma. Il compressore schiaccia circa il doppio di quanto dichiara, e non serve a fare silenzio.
7. **Controllare i WAV.** Le giunte si rompono dopo, nella compressione. Si misura quello che esce nel gioco.
8. **Fidarsi dei numeri e basta.** Dicono che un suono è pulito, mai che fa paura. Per quello ci sono le sue orecchie, e venti secondi alla volta.
