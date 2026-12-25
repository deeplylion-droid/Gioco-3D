# La scaletta della 0.8.0

Tutta la partita, minuto per minuto: la prima volta, circa 110 minuti. **I minuti sono una stima** (dalla curva e dalle scalette delle squadre), nessuno ha
ancora giocato la 0.8.0 dall'inizio alla fine. Lo stato «c'è» vuol dire unito in `lavoro/ottanta` e acceso secondo le note di consegna, non provato da me dal vivo.
Gli eventi piccoli del Regista (uno ogni 60-170 s, a caso) stanno in mezzo a queste righe e non sono contati qui.

## In breve
Aggiornata il 25 dicembre, 02:45 UTC. «Guardato»: visto da me in uno scatto del motore (il ricordo dell'acqua in quello di acqua). «C'è»: acceso, non ancora guardato da me.
- 99 momenti: 31 spaventi, 28 attese, 18 meraviglie, 15 sollievi, 7 tenerezze. **9 guardati, 74 accesi e da guardare, 10 scritti ma spenti o non provati, 6 mancano.**
- **Dove il ritmo si ferma, coi soli momenti accesi:**

| Da - a | Vuoto | Che cosa lo riempie | Chi |
|---|---|---|---|
| 36:48 - 44:42 | 8 min | I disegni falsi. Alle 07:00 UTC, se non sono percorribili e illuminati, il fiume va dritto in infermeria e il vuoto sparisce | fiume, racconto |
| 72:12 - 79:36 | 7 min e mezzo | Il deposito dei premi. La quiete prima della tessera (73:00 - 75:24) è voluta: lì nessuno spavento | tecnici, bambini-squalo |
| 103:00 - 106:00 | 3 min | **È quello che manca di più.** La seconda fuga: senza canto, le lampade che muoiono dietro, il tamburo che tace | tunnel, ci lavora adesso |
| 97:00 - 99:30 | 2 min e mezzo | È la prima fuga: ora cambia ritmo da sola. Il vuoto è solo sulla carta | fatto |

- **Troppo fitto:** più niente. Il bambino in fondo al corridoio del fiume è diventato un'attesa, senza colpo sonoro.
- **Dove si lavora e va bene così.** Rapide 25:00-28:00, vasca dello show 67:00-71:00, acquari 82:36-84:00: sono enigmi, sopra i 75 s fra un momento e l'altro. Il Regista
  ci mette al massimo un evento piccolo. Non aggiungerei altro.

## Quanto si vede lei (decisioni del coordinatore, misure di jilly-mente)
Il grafico della tensione è `docs/visione/scatti/jilly-mente/tensione.svg` su `lavoro/jilly-mente`; i secondi in vista sono stime.
- Nello show al massimo 100 s di lei in vista.
- Fra lo show e il deposito 4-5 minuti senza di lei: dalle 72:12 alla fine del deposito (78:00) qui non c'è mai. Nel deposito la caccia è all'agnellino.
- Fra il deposito e la torre almeno 3 minuti. **Qui la scaletta non ci sta:** in mezzo ci sono la sala al buio e la fossa, dove lei è la regola. Leggo il vincolo così:
  3 minuti senza lei prima della torre, cioè dalla fossa (81:00) alla conta (89:36). Se vuol dire altro, va deciso.

## Gli eventi piccoli: quanti sono davvero
Il test della mente dice 17 eventi a partita (14-20), ma nel catalogo ce ne sono 19 mai costruiti: non danno errori, semplicemente non succedono. Contando solo quelli veri
sono **circa 11 a partita (8-14)**, più i sei delle quinte, che esistono ma non sono nel catalogo. Deciso dal coordinatore: per la 0.8.0 resta così. Dopo i riscontri
dell'autore: spegnere nel catalogo quelli non costruiti, aggiungere le quinte, rifare il limite del test sui numeri veri.
Mai costruiti: disegni 3, deposito 3, infermeria 2 (sedia, negatoscopio), camerini 2, sala al buio 2, torre 2, e uno ciascuno in sala, raccordo, vasca dello show, condotte e
stazione.

## Le meraviglie
Regola del coordinatore: mai due nella stessa stanza a meno di 3 minuti. La fa rispettare il codice: chi vuole una meraviglia chiede `Regista.chiedi_meraviglia(&"nome")`.
- Prima del blackout, in sala: l'entrata (7:00) e la traversata (9:00) distano 2 minuti. È l'unica eccezione, perché l'entrata è la stanza stessa. L'ombra sulla cupola viene dopo, verso
  il minuto 15, dal fondo della piscina. Non può sovrapporsi a «Si è girata»: quando l'acqua sta per finire il Regista non concede più meraviglie.
- **Dopo il blackout l'ordine è: prima il ricordo, poi la grande onda.** Il ricordo vuole una sala appena lasciata da lei; l'onda, che dà un colpo, non deve cadere nei suoi 15 s
  di niente. Quindi: fossa 81:00, ricordo 82:00, gli acquari, l'occhio nella lente 84:00 (due minuti dopo, quando il ricordo è quasi dimenticato), e l'onda quando si apre
  il portone, 85:12: è la nave che ti butta fuori. **Atmosfera la prevedeva 14 s dopo la fossa: lì si mangerebbe il ricordo.**
- La torre si apre 48 s dopo l'onda. Con `OTTO` acceso il temporale nella lanterna deve arrivare a poco a poco, dal secondo piano in giù.

- **La piscina, a quel punto, è vuota:** l'ha svuotata il giocatore per scendere, e un'acqua vuota non ricorda. Quindi dopo la fossa torna piena da sola, solo mentre non la si
  guarda (`RicordoSala`). Nessuno lo spiega. Si spegne con `RicordoSala.acceso = false`: la piscina resta vuota e il ricordo non passa.

## I silenzi (con audio)
| Dove | Quanto | Come |
|---|---|---|
| Dopo il risveglio | 40 s | vuoto |
| Stanzino | 60 s | niente gemiti, resta la pioggia sotto la porta |
| Ingresso in sala | 6 s | `Audio.copione(&"sala")` |
| Dopo ogni colpo | 20 s | `Audio.quadro(&"ascolto")`: non è il silenzio vero, quello vuol dire «esce adesso» |
| Via dalla sala pompe | 25 s | vuoto |
| Prima e dopo il ricordo dell'acqua | 2 s, poi 15 s | vuoto |
| Stazione | 60 s | vuoto, il più lungo del gioco |
| Abisso (s 393-440) | finché ci sei | `Audio.quadro(&"vuoto")`, nessun evento |
| Dal tonfo del portello al titolo | tutto | il Regista tace |

## «Ti sei addormentato»
Non ha un minuto: succede a chi lascia il gioco fermo per più di un minuto in un posto sicuro, una volta sola. Può cadere ovunque nell'atto I e non sposta nulla.

## La tabella
| Min | Zona | Evento | Sente | Stato |
|---|---|---|---|---|
| 0:00 | Risveglio | La mano con la Polaroid nera, il bagnino che ti rianima, lo squalo | **spavento** | c'è |
| 1:30 | Risveglio | 40 s in cui non succede niente: il primo silenzio | sollievo | c'è |
| 2:24 | Spogliatoi | Le orme piccole vanno dove andrai tu; una doccia si chiude | attesa | c'è |
| 3:18 | Spogliatoi | L'armadietto sbatte, dentro non c'è nessuno (finta) | **spavento** | c'è |
| 4:12 | Stanzino | Lo zaino: 60 s intoccabili, pioggia sotto la porta | sollievo | c'è |
| 5:36 | Lava-piedi | Colpo 1: le orme dentro le tue | **spavento** | **guardato** |
| 7:00 | Sala | Si entra: cupola, vasca, lei. 6 s senza un suono | **meraviglia** | c'è |
| 9:00 | Sala | La traversata: il mare copre la cupola, lei suona il vetro, la bambola si volta | **meraviglia** | c'è |
| 10:12 | Sala | La nave si calma; il pallone è altrove, la paperella ti guarda | attesa | c'è |
| 11:00 | Sala | La bambola alle spalle: ti volti e guarda dalla tua parte (jilly-mente) | **spavento** | scritto, spento o non provato |
| 11:48 | Sala | La sigla riparte da sola, lenta, e muore | attesa | c'è |
| 13:12 | Piscina a onde | I giocattoli ai loro posti: si lavora, lei dà la nuca | sollievo | c'è |
| 14:12 | Piscina a onde | Il palmo rosa dietro il vetro mentre l'acqua scende | attesa | c'è |
| 14:48 | Piscina a onde | L'ombra sulla cupola, se dal fondo alza gli occhi da fermo | **meraviglia** | scritto, spento o non provato |
| 15:36 | Piscina a onde | Colpo 2: si è girata | **spavento** | **guardato** |
| 16:18 | Camera delle onde | Qualcosa corre nel tubo sopra di te e si ferma alla porta | attesa | c'è |
| 17:24 | Camera delle onde | Scala del pozzo: solo gocce | sollievo | c'è |
| 18:18 | Sala pompe | Il cuore della nave: tre insegne, si batte a 120 | **meraviglia** | c'è |
| 19:12 | Sala pompe | Colpo 3: CAM 3, l'omino sei tu | **spavento** | **guardato** |
| 20:12 | Sala pompe | La leva, la festa, il fosfene, tre colpi di rosso, lei | **spavento** | c'è |
| 21:12 | Sala pompe | 25 s senza un suono mentre te ne vai | sollievo | c'è |
| 21:48 | Rapide | La riga d'oro: il tramonto finto | **meraviglia** | c'è |
| 23:00 | Rapide | L'ultimo centimetro: la mano tiene bagnata un'orma | attesa | c'è |
| 24:18 | Rapide | Colpo 4: il traghetto, è lei che ti spinge il gommone | **spavento** | c'è |
| 25:00 | Rapide | Il sole ha due orecchie; i fenicotteri erano cinque | attesa | c'è |
| 26:42 | Rapide | Quattro porte da chiudere, dietro qualcuno riapre | attesa | c'è |
| 28:00 | Rapide | Cade il sole, tre secondi di niente, il vulcano, la cintura | **spavento** | c'è |
| 29:12 | Rapide | Il nastro e il balcone: ti aveva tenuto il braccio | sollievo | c'è |
| 30:18 | Raccordo | L'agnellino nel muro | attesa | c'è |
| 31:36 | Raccordo | Primo oblò; il bambino col cubo in fondo al corridoio, da lontano e senza un suono | attesa | c'è |
| 32:36 | Fiume | Ti cali nella ciambella, la lucina corre avanti | **meraviglia** | c'è |
| 33:12 | Fiume | Colazione: sei pupazzi girano la testa | attesa | c'è |
| 33:54 | Fiume | I fari si spengono da dietro verso di te; una mano sul bordo | **spavento** | c'è |
| 34:36 | Fiume | Festa: sette cappellini; lui in piedi nel canale, la chiusa | **spavento** | c'è |
| 35:36 | Fiume | Galleria della nanna: fai finta di dormire | **meraviglia** | c'è |
| 36:48 | Fiume | L'approdo caldo; il cartello delle pozze | sollievo | c'è |
| 38:12 | Disegni falsi | Il retro della giostra: cieli dipinti sopra, acqua sotto la griglia | **meraviglia** | manca |
| 39:30 | Disegni falsi | Primo incrocio: un foglio è cambiato | attesa | manca |
| 41:00 | Disegni falsi | Nello specchio l'agnellino ha ancora il nastro in mano | attesa | manca |
| 42:18 | Disegni falsi | Colpo 5: i fogli che ti raggiungono | **spavento** | manca |
| 43:42 | Disegni falsi | Lei a pancia in su sotto i tuoi stivali, al tuo passo | attesa | manca |
| 44:42 | Infermeria | La sala d'attesa: i pazienti si voltano se non li guardi | attesa | **guardato** |
| 45:54 | Infermeria | La cassaforte e le lastre; la giostrina fa quattro note | sollievo | c'è |
| 47:12 | Infermeria | La tenda respira, quattro volte, sempre più piano. Dietro c'è l'orsetto, con un cerotto che non aveva (finta) | **spavento** | **guardato** |
| 48:24 | Infermeria | Il foglio dei cerotti: ne mancano quanti ne hai | tenerezza | **guardato** |
| 49:36 | Pozze | 25 colori; tolto uno, la stanza perde la sua luce | **meraviglia** | c'è |
| 51:00 | Pozze | I cerchi partono dal centro, da soli | attesa | c'è |
| 52:12 | Pozze | La mano e i tentacoli | **spavento** | c'è |
| 53:36 | Scala di servizio | Colpo 6: un passo in più | **spavento** | c'è |
| 54:24 | Scala di servizio | L'oblò: lei a testa in giù guarda oltre la tua spalla | attesa | c'è |
| 55:06 | Camerini | La pioggia applaude; corridoio caldo | sollievo | c'è |
| 56:18 | Camerini | Lo specchio dice la verità | **spavento** | c'è |
| 57:36 | Camerini | La foresta dei costumi | attesa | c'è |
| 58:36 | Camerini | La tana: due corde tagliate e un pavimento pulito | tenerezza | c'è |
| 59:48 | Teatro | Il teatro d'ombre, 92 s | **meraviglia** | c'è |
| 61:30 | Teatro | Colpo 7: due ombre | **spavento** | c'è |
| 62:12 | Teatro | Da un segno all'altro, la tua ombra è l'esca | attesa | c'è |
| 63:42 | Teatro | La sfilata mano nella mano, poi il tradimento | **spavento** | c'è |
| 64:42 | Teatro | Il sipario bagnato; dietro, i chiodi vuoti | sollievo | c'è |
| 65:36 | Vasca dello show | Lo spettacolo delle quattro, 72 s | **meraviglia** | c'è |
| 67:00 | Vasca dello show | Comandi tu: lei va dove suona la cassa | attesa | c'è |
| 68:36 | Vasca dello show | Ti passa sotto i piedi mentre attraversi | **spavento** | c'è |
| 69:30 | Vasca dello show | L'isola: la canzone rubata, il sipario d'acqua | sollievo | c'è |
| 71:00 | Vasca dello show | La spina: a metà traversata si spegne tutto; l'ultima nota | **spavento** | c'è |
| 72:12 | Vasca dello show | L'applauso, la galleria sott'acqua | tenerezza | c'è |
| 73:00 | Deposito dei premi | Lo scivolo dei pacchi: 45 s di bancali e silenzio | sollievo | scritto, spento o non provato |
| 74:12 | Deposito dei premi | La parete dei 240 peluche: tre buchi | **meraviglia** | scritto, spento o non provato |
| 75:24 | Deposito dei premi | La caccia al contrario: insegui tu chi ha la tessera | attesa | scritto, spento o non provato |
| 77:00 | Deposito dei premi | Il covo, le ventun tessere | tenerezza | scritto, spento o non provato |
| 78:00 | Deposito dei premi | Il montacarichi: sale, e basta | sollievo | scritto, spento o non provato |
| 78:48 | Serranda | Colpo 8: sei paia di piedi | **spavento** | **guardato** |
| 79:36 | Sala al buio | Il giro del faro: ti cerca, il fischio | attesa | c'è |
| 81:00 | Sala al buio | La fossa: esce, la spruzzi, se ne va | **spavento** | c'è |
| 82:00 | Sala morta | La piscina è di nuovo piena. L'acqua ricorda: un'onda, la sala d'oro, un posto vuoto | **meraviglia** | **guardato** |
| 82:36 | Sala morta | Gli acquari: si lavora in pace | sollievo | c'è |
| 84:00 | Sala morta | Colpo 9: l'occhio nella lente | **spavento** | **guardato** |
| 85:12 | Sala morta | Il portone si apre e la nave pende: la grande onda | **meraviglia** | scritto, spento o non provato |
| 86:00 | Torre | La lanterna di vetro col temporale; piove nel vuoto | **meraviglia** | c'è |
| 87:12 | Torre | Un pallone cade da sopra di te, il tonfo arriva dopo | attesa | c'è |
| 88:24 | Torre | Cedono tre vetri; il lampo sulla balconata | **spavento** | c'è |
| 89:36 | Torre | La conta: dieci colpi, dieci piani di buio | attesa | c'è |
| 90:30 | Serpentone | Il risucchio, il primo salto, il rosa dietro la curva | **spavento** | c'è |
| 91:18 | Serpentone | L'anello di vetro: silenzio, sotto l'oceano | **meraviglia** | c'è |
| 91:48 | Serpentone | Di spalle, tre affondi; la caduta e l'ombrello | **spavento** | c'è |
| 92:30 | Serpentone | Buio e silenzio; in fondo lei a braccia aperte | attesa | c'è |
| 93:00 | Bacino | La foto ricordo si stampa da sola | tenerezza | c'è |
| 94:00 | SB1 | Sei secondi in cui ti guarda e basta | attesa | c'è |
| 95:00 | SB1 | Il lenzuolo; una porta che non si apre più | attesa | manca |
| 96:00 | Tunnel | Il vetro: lei è fuori, e non ti guarda | **meraviglia** | c'è |
| 97:00 | Tunnel | La prima fuga: carica, doppia, veglia | **spavento** | c'è |
| 99:30 | Stazione | La grata cala. 60 s senza un suono | sollievo | c'è |
| 100:36 | Stazione | Le ventotto barchette, il quadro dell'appello | tenerezza | c'è |
| 101:48 | Stazione | Colpo 10: bussa col tuo ritmo. Risponde dopo due secondi, poi dopo uno, poi prima che tu finisca | attesa | provato, da ascoltare |
| 103:00 | Stazione | La quarta la comincia lei, dalla porta asciutta alle spalle | **spavento** | provato, da ascoltare |
| 104:30 | Tunnel | La seconda fuga: non canta più, le lampade muoiono dietro | **spavento** | scritto, spento o non provato |
| 106:00 | L'abisso | Il fuori si spegne; lei si mette in mezzo | **meraviglia** | c'è |
| 107:00 | Tunnel | L'àncora: il mare entra | **spavento** | scritto, spento o non provato |
| 108:00 | Portello | I tre giri, lo schianto | **spavento** | c'è |
| 108:36 | La stanza | Tutti giù per terra: i bambini, il commiato, la foto | tenerezza | c'è |

## Deciso dal coordinatore (25 dicembre)
I disegni falsi entrano se alle 07:00 UTC sono percorribili e illuminati. La grande onda è al portone. La piscina torna piena, senza spiegazione. `Serpentone.OTTO` è acceso.
`OrdineSala` si accende con `piena = false`: l'acqua della piscina è quella del ricordo. Il bambino del corridoio è un'attesa.
Rimandati a dopo i riscontri dell'autore: il colpo 5, la mossa «sotto» del tunnel, ripartire sul posto dopo una morte. La quiete prima della tessera la difende il Regista.
