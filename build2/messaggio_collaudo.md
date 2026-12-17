COORDINATORE → COLLAUDO. Si riparte: l'utente il 17 dicembre ha scritto «Riparti con tutto». La macchina è nuova: prepara l'ambiente (bash tools/setup_ambiente.sh), poi leggi questo messaggio fino in fondo prima di cominciare.

COSA COLLAUDI: l'unione della 0.5.0 «La storia», branch lavoro/unione-0500, commit d7bad5089cc7331b760635b910ef68844721f71d. La candidata vera (lavoro/candidata-0500) esce fra poco ed è lo stesso gioco più versione, note e forse un test corretto: ti scrivo il suo SHA appena c'è, e ti dico se cambia qualcosa nel gioco (in quel caso solo la stanza delle pozze). Comincia subito su questo commit. È la 0.4.0 più: lo squalo nel fiume lento, i disegni del bambino col cubo, il bambino agli acquari, l'agnellino (grata, pozze, fischio), il finale coi sei bambini, e tre correzioni tecniche (blocco del tunnel, attesa nella risalita, bambino nascosto che fermava lei). Tu non hai costruito nessuna di queste zone.

REGOLE DI SEMPRE: camera del giocatore, gioco vero, ogni zona cambiata in TUTTI gli stati; uno scatto ravvicinato di ogni oggetto piccolo appeso o appoggiato (anche 1-2 cm di distacco sono un difetto); fogli degli scatti non schiariti su un branch tuo lavoro/collaudo-0500, più i numeri in un file di testo per zona. Un difetto me lo scrivi subito, con lo scatto, senza aspettare la fine. Ogni processo Godot sotto flock /home/user/tools/render.lock; la sala intera su llvmpipe non ci sta: per parti, come sai.

PRIMA DI TUTTO, una correzione al tuo strumento: godot/tests/collaudo/buio_fossa.gd ha ancora la soglia vecchia degli 8 m per «comparsa in vista» (verso la riga 200). La regola del GDD (riga 792) e lei_sbuca.gd dicono 3,4 m. Correggila, così non escono righe «DIFETTO» false.

LE ZONE, in ordine di importanza:

1. FIUME LENTO CON LO SQUALO (F9 «Fiume lento»), dalla ciambella:
   - calmo fino al primo bivio; poi segue: pinna scura e scia di schiuma rotta. Scatti a 3, 6 e 12 m nel tratto più illuminato e nel più buio. La scia deve stare SUL pelo (non sopra, non sotto), in tutti i tratti e nelle curve; la pinna deve uscire dall'acqua, non galleggiare.
   - l'attacco: testa fuori a bocca aperta, senza scia dietro la testa, con un anello di schiuma dove rompe l'acqua. Scatti a 6 e 3 m, al chiaro e al buio. Il getto sul muso lo ricaccia.
   - il morso: nero, ripartenza sulla ciambella all'imbarco con le paratie come lasciate; conta come una morte. Dopo due morsi nello stesso giro solo urti (la ciambella gira 3 s) fino all'approdo.
   - lui e lei mai insieme; niente squalo nel primo tratto né dopo l'approdo.
   - guarda anche il fondo e i bordi: il corpo non si deve vedere attraverso il fondo né uscire dalle sponde.

2. CORRIDOIO DEL FIUME: il disegno DF (foglio coi nastri ai 4 angoli, pastello, impronte bagnate): scatto ravvicinato di ognuno, e dagli occhi. Il vano della porta del capannone, lato ovest (x −6,1; z 65,3-66,7): con la Risalita pronta si deve vedere il capannone; se non è pronta, un fondo nero. MAI cielo. Prova anche tornando indietro da lontano.

3. I DISEGNI D1, D2, D3, D4 (corridoio del risveglio, dopo la sala pompe, in sala a destra della porta della torre, in cima alla scaletta del bacino accanto alla porta di servizio): per ognuno foglio, nastri, pastello e impronte dove ci sono. Scatto ravvicinato e dagli occhi. Misure già note (da ricontrollare): D4 foglio 0,0 cm dal muro, pastello sul grigliato a 0,16 m dal muro; D3 foglio sulle pareti basse, pastello sul pavimento. Il pastello di D4 era sopra un buco del grigliato ed è stato spostato oggi: guardalo bene.

4. SALA, ACQUARI E BAMBINO COL CUBO (F9 «Sala al buio», passare la fossa, non risolvere gli acquari): compare sotto il disegno del cilindro giallo solo quando non lo si guarda; a 6 m gira la testa, dopo circa un secondo scappa dietro il cilindro e lascia il pastello. Quattro momenti più il pastello per terra da vicino (deve appoggiare; sta a 0,63 m dalla Polaroid 14 e non deve coprirla). Mai insieme a lei o alla sua luce.

5. SALA AL BUIO COL FISCHIO (F9 «Sala al buio»): un fischio per attraversamento, poi la luce rosa viene verso il giocatore e lei esce come sempre; mai durante un'uscita, mai dopo la fossa. IMPORTANTE, un difetto corretto oggi: guardando dalla sala al buio verso gli acquari (entro 40 m, senza muri in mezzo) lei deve uscire lo stesso dalle vasche e arrivare alla fossa con l'avviso. Prova apposta questo caso e scrivimi i tempi.

6. STANZA DELLE POZZE CON L'AGNELLINO (F9 «Stanza delle pozze»): dopo il secondo colore tolto, il primo si riempie di nuovo, una volta sola per partita; tracce dell'agnellino da vicino (niente sospeso o compenetrato). Lei nelle pozze come nella 0.4.0.

7. LA GRATA CON CATENA E LUCCHETTO dopo il tuffo nel buco: catena e lucchetto da vicino (appoggi, niente compenetrazioni), da tutti i lati raggiungibili.

8. TUNNEL E FINALE (F9 «Tunnel sottomarino»): il tunnel come nella 0.4.0 (un giro di conferma). Il finale: dopo lo schianto lei si stacca e il canto si spegne, silenzio, la camera si gira; sei bambini (col cubo e agnellino davanti, quattro sagome dietro), mai insieme a lei. Il bambino col cubo ha il foglio basso in mano e lo guarda; dopo un secondo lo porge e alza la testa verso il giocatore; resta 0,8 s; la camera scende sul foglio e lui lo guarda con te; nero. Scatti: girata, fermo, metà gesto, posa finale, metà discesa, sul foglio, ultimo fotogramma. Da vicino: mani e foglio in ogni momento (il foglio è attaccato alle mani: nessun distacco visibile, niente dita dentro il foglio), il cubo che non entra in spalle, braccia e foglio, i piedi dei sei sul pavimento. Anche: morte nell'ultimo tratto e Continua, e il finale una seconda volta.

9. RIPARTENZE: una morte e una ripartenza in ogni zona nuova (fiume, corridoio, pozze, sala al buio, tunnel), più F9 e Continua: niente schermo fermo, niente oggetti rimasti dallo stato di prima.

COSA MI SERVE: un messaggio quando parti con l'ordine e i tempi previsti; poi un messaggio per zona chiusa (difetti: quanti e quali, con lo scatto); alla fine «COLLAUDO SUPERATO» o l'elenco dei difetti. Se una zona non riesci a caricarla, dimmelo subito invece di saltarla.
