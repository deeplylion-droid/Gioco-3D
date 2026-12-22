# Quanto dura oggi il capitolo 1 (v0.6.1): stima del collaudo, 22 dicembre

M = misurato, S = stimato.

Le misure vengono da due copie dei test del gioco, girate senza schermo a 60 fotogrammi fissi su aa45fca9:
- `tests/collaudo/strada_tempi.gd`: test_strada col tempo e i metri di ogni tratto. Il giocatore vero cammina col tasto avanti; gli enigmi sono messi risolti con le scorciatoie del test.
- `tests/collaudo/torre_tempi.gd`: la discesa di test_torre, cronometrata.
- `tests/collaudo/tunnel_lung.gd`: la lunghezza del tunnel.

Ritmo della camminata nei tratti: 9,8 m in 3,0 s, cioè circa 3,3 m/s (walk_speed 3,4). Il codice dice run_speed 5,8; il coordinatore dà 2,59 e 5,14 come velocità misurate. I tratti sono linee spezzate ideali: chi gioca davvero fa più strada.

## Chi sa già le soluzioni e non muore

| Zona | Dati | Totale |
|---|---|---|
| Risveglio e interni | scena iniziale: il cartello dei comandi compare a 82 s dalla Nuova partita (M); cammino minimo 41 m in 12,5 s (M); zaino, tornello col getto, turbina della saracinesca circa 40 s (S) | ~2:30 (S) |
| Sala (piscina a onde, pozzo) | giocattoli sui cerchi circa 50 s (S); svuotare la piscina circa 30 s, 4 zainate (valore del GDD); pulsante della botola; scala del pozzo 3,5 s (M) | ~2:00 (S) |
| Tecnici | camera delle onde e sala pompe 46 m in 15 s (M); pompe, leva e lampo circa 55 s (S); la porta del ponte aspetta le stanze: 21 s senza schermo (M; su un PC vero meno); raccordo e C2 38 m in 13 s (M) | ~1:45 (S) |
| Risalita | scala e capannone fino all'imbarco 64 m in 19 s (M); fiume, giro giusto con le paratie già girate e senza squalo, 64 s (M; il GDD dice 80 s), con dischi e squalo circa 1:30 (S); approdo e infermeria 19 m in 6 s (M); enigma dell'infermeria circa 1:00 (S: interruttore, cassetto, negatoscopio, 12 scatti delle rotelle 4-1-7); pozze: passerella 4 s (M), tre colori circa 45 s (S: 2 litri aspirati e gorgo di 3,5 s per colore); scala di servizio, C3 e magazzino 49 m in 16 s (M); keycard 5 s | ~4:15 (S) |
| Sala al buio e acquari | serranda e area bimbi 22 m in 7 s (M); lei nella fossa col getto circa 20 s (S); acquari circa 1:15 (S); spiaggia e portone 44 m in 13 s (M), più l'apertura del portone | ~2:15 (S) |
| Torre | discesa senza errori 26 s (M: sei scivoli 14,5 s, a piedi fra le pedane 11,5 s); con l'ingresso, la mira dei due salti col getto e la Polaroid | ~1:00 (S) |
| Inseguimento | 125 m di tubi (dato della proposta); la proposta stima 5:40 senza errori e le note «circa sei minuti» (S); per chi sa tutto, confrontato coi 15 minuti dell'utente, più probabile 2:30-3:30 | ~3:00 (S) |
| Tunnel e finale | tunnel lungo 552 m (M), cioè 1:47 di corsa pura a 5,14 m/s; più cinque attraversamenti, due gallerie basse, guado e pontile, cariche da respingere: circa 3:00 (S; le note dicevano «circa 4 minuti»); SB1 4 s; portello, bambini, disegno e scritta finale circa 1:00 (S) | ~4:00 (S) |
| **Totale** | | **~21 min dal conto per zone; 17-18 min dalla taratura** |

**La taratura.** L'utente ha misurato 15 minuti sulla 0.3.17 (31 ottobre). Dopo sono arrivati:
- la stanza delle pozze (circa +1:00);
- lo squalo del fiume (circa +0:20);
- le cariche nel tunnel (circa +0:20);
- i bambini del finale (circa +0:45).

Quindi oggi siamo sui 17-18 minuti. Il conto per zone dà di più perché le stime di inseguimento e tunnel (della proposta e delle note) sono larghe. **Valore consigliato: circa 18 minuti** (S, da 17 a 21).

## Chi gioca la prima volta (S)

| Zona | Minuti | Perché |
|---|---|---|
| Risveglio e interni | 3-5 | trovare lo zaino, capire getto e turbina |
| Sala | 4-7 | disegno dei giocattoli, piscina, pulsante della botola |
| Tecnici | 3-5 | pompe e leva, prima volta di lei |
| Risalita | 11-17 | fiume 4-6 e infermeria 3-5 (dal GDD), pozze 2-4 con un errore, il resto circa 2 |
| Sala al buio e acquari | 4-7 | lei nella fossa, il miscuglio degli acquari, qualche morte sul bordo |
| Torre | 2-4 | qualche salto sbagliato: vasca di raccolta e scaletta |
| Inseguimento | 4-7 | una paratia sbagliata costa circa 1:20 (proposta: con un errore circa 7 minuti) |
| Tunnel e finale | 5-8 | una o due prese: si riparte dal checkpoint |
| **Totale** | **36-60** | **più probabile 45 minuti** |

Per arrivare a due ore per chi gioca la prima volta mancano circa 75 minuti; per chi sa le soluzioni, da 18 a circa 50 minuti.
