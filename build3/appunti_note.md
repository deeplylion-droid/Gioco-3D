# Appunti per le note della 0.6.0 e per il GDD (dalle squadre, 18 dicembre)

## Forme sui colori (enigmi, 04:11 UTC)
- Opzione: scheda «Immagine» delle opzioni, ultima voce, «Forme sui colori» («Shapes on colours»). Spenta all'inizio, si salva come le altre, cambia subito anche a partita in corso e dal menu di pausa.
- Accesa: accanto a ogni colore degli enigmi compare la sua forma, a pastello, dalla mano del bambino col cubo, con bordo bianco crema e un filo di luce propria (si legge al buio e in scala di grigi). Stesso colore, stessa forma in tutto il gioco. Spenta: gioco identico a prima.
- Colore → forma: giallo sole; blu goccia; rosso cuore; verde foglia; arancione stella; rosa fiore; viola luna; turchese pesce; bianco latte nuvola; acqua torbida (miscuglio sbagliato) triangolo.
- Dove: stanza delle pozze (sulla passerella davanti a ogni pozza di fuori, 20 forme; nei tre quadratini del cartello delle pozze nel corridoio del personale: luna, stella, pesce); acquari (base dei due acquari colorati: sole, goccia; foglio dei bambini sul vetro: sole sui secchielli gialli, goccia sul blu, foglia sulla vasca verde); miscuglio (sulla base bassa: foglia se verde, triangolo se torbido); giocattoli (al centro di ogni cerchio del mosaico: sole, cuore, goccia, sotto il giocattolo al suo posto; i cerchi tengono i loro colori; anche nel disegno guida sulla struttura di gioco); sala pompe (basamento sotto ogni turbina: sole, cuore, goccia; schema delle pompe sul muro); spia della piscina (sole quando è gialla, foglia quando è verde).
- Senza forme, come approvato: paratie e dischi del fiume, cancelli dell'inseguimento, lettore della tessera e porta stagna, luce rosa di lei.

## Schermo: mirino, icone, cartelli (ambienti-1, 04:12 UTC, ramo b05d6771)
- ICONE D'AZIONE: sotto il mirino solo quando guardi una cosa che si può usare. Disegnino a pastello nella mano dei disegni del bambino, bordo scuro e macchia scura morbida dietro. Accanto il tasto: quadratino con la lettera sulla tastiera (E), tondino col joypad (X); cambia appena cambi dispositivo (Tasti). Circa 75 px a 720p, scalano con l'altezza dello schermo.
  - prendere: mano aperta che scende su una scatolina (tutti i «Raccogli…»: Polaroid, keycard, radiografia, oggetti, zaino-pompa);
  - aprire: porta spalancata con freccia in fuori (porta col maniglione, cassetto dello schedario);
  - chiudere: porta quasi accostata con freccia verso lo stipite (i due comandi della sala del sottomarino);
  - salire: omino che sale su una ciambella con freccia in su (ciambella del fiume lento);
  - girare (rotella): rotella con freccia e un agnellino con in rosa la parte di quella rotella (testa, corpo, coda) (le tre rotelle della cassaforte dell'infermeria);
  - tessera: keycard che entra nel lettore (se hai la keycard);
  - manca tessera: keycard grigia barrata in rosso, SENZA tasto (lettore senza keycard);
  - appoggiare: lastra sul negatoscopio (se hai la radiografia; senza, niente).
  Se non c'è niente da fare non compare niente.
- MIRINO: puntino bianco col filo scuro; sopra una cosa usabile diventa un anello bianco a pastello.
- CARTELLI DEGLI AIUTI, stile cartelli del parco: lastra chiara arrugginita in basso a sinistra, pittogrammi neri a omino, sotto ognuno il tasto del dispositivo in uso (si aggiornano se cambi dispositivo).
  - Comandi: all'inizio, nella sala, appena riprendi i comandi dopo il risveglio. Sei disegni: cammina (W/A/S/D o levetta sinistra), corri (Maiusc / L3), abbassati (Ctrl / B), salta (Spazio / A), usa (E / X), pausa (Esc / Start). 12 s, sfuma nell'ultimo secondo.
  - Zaino: quando prendi lo zaino-pompa. Due disegni: aspira e spruzza; col mouse il mouse disegnato col tasto destro o sinistro pieno; col joypad LT e RT. 10 s, poi sfuma.
- A PAROLE RESTANO: messaggi brevi in basso al centro («Raccolto: …», «Polaroid: N su 16», «Serbatoio pieno», «Serbatoio vuoto: aspira con il tasto destro / con LT»); «FINE DEL CAPITOLO 1»; menu, opzioni, scritte sotto le Polaroid. Tolte le due vecchie righe di aiuto («WASD muoviti · …», «Tasto destro: aspira l'acqua · …»), anche da testi.csv.
- Nessuna opzione per spegnerli (c'è solo show_controls_hint nella scena della sala). DECISO: per la 0.6.0 no; possibile aggiunta «Aiuti a schermo», la decide l'utente.
