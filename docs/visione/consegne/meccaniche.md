# Meccaniche: che cosa c'è, come si usa, come si torna indietro

Squadra meccaniche, 24 dicembre 2026, branch `lavoro/meccaniche`. L'uso di ogni modulo è scritto in testa al suo file.

## Che cosa vive il giocatore

- **La lancia risponde.** Premi e l'acqua esce entro due tick. Col manometro in alto (1,6 s di riposo, poi un tic) parte il colpo: 2,7 litri in 0,18 s.
  Tenendo premuto esce il filo. Vicino a una vasca si versa piano, così le dosi si fanno a mano.
- **Colpisci dove guardi**, anche camminando di lato: un disco di 10 cm da 3 a 17,5 m. I litri arrivano dove arriva l'acqua che vedi.
- **Ogni materia risponde a modo suo:** lamiera, grata, vetro, piastrella, gomma, stoffa, la pelle di lei. Suono e ventaglio.
- **La sua acqua è la tua luce.** Si beve dove lei è passata negli ultimi 40 s, dalla bava, dalle medusine. Le caustiche corrono sui muri. Batte, accelera con lei,
  si spegne 1,5 s prima che esca. F (LB) la copre. Sparata, resta 15 s dove cade e la chiama.
- **Tre risposte.** Tre litri di chiara la respingono (calma 20 s). Tre litri dei suoi: chiude l'occhio e beve tre secondi, poi calma 40 s; se resti lì ti prende.
  Fermo e al buio: ti cerca al più quattro secondi e se ne va.
- **Il fiato** si trattiene da solo, accovacciato e fermo con lei entro 6 m: 7 s, 4 se hai corso.
- **Q o R3:** un tocco è mezzo giro; tenuto, corri avanti e guardi (e spari) dietro.
- **Mirino:** punto, anello, goccia, corona che si chiude col progresso.
- **La tanica bussa** (finale): `LanternaViva.attuale.bussa(n, ogni)`, `comanda(forza, battiti)`, `lascia()`, `LanternaViva.almeno(3.0)`; posata sul gancio,
  `WaterPack.copia_appesa()` con `batti`, `bussa`, `muori`. Non l'ho ancora vista appesa in scena.
- **Per la 0.8.0, spenta:** all'oblò del personale lei rifà i tuoi primi otto secondi con lo zaino.

## Numeri che valgono per tutti

| Cosa | Valore | Dove |
|---|---|---|
| Colpo / sputo / filo | 15 l/s per 0,18 s a 34 m/s · 6 l/s per 0,10 s a 20 · 3→6 l/s in 0,35 s a 27 | `water_pack.gd` |
| Bersagli: tocco, tenuta, sforzo | 0,5 · 3 · 8 litri, perdita 1 l/s | `water_hitbox.gd` |
| Luce viva | energia 2,8·√(l/20), portata 2,2 + 4·√(l/20) m, muore 0,10 l/s | `lanterna_viva.gd` |
| Richiamo | tabella dei segni, soglie 0,2 e 0,5 | `senso_di_lei.gd` |
| Risposte | 3 litri, beve 3 s, calma 20 e 40 s | `tre_risposte.gd` |
| Tregua fra due prese | 45 s | `AcquaDiLei.TREGUA` |

## Scelte approvate cambiate, e come si torna indietro

| Prima | Adesso | Interruttore |
|---|---|---|
| Carica di 0,35 s prima del getto (16 e 18 ottobre) | la pressione si accumula a riposo | `WaterPack.carica_vecchia = true` |
| Niente torcia (23 ottobre) | la tanica viva: niente fascio, non è gratis, ti tradisce | `LanternaViva.acqua_viva = false` |
| Mezzo secondo di getto la respinge; a portata ti prende (15 novembre) | contano i litri, che acqua è, e se ti sente o ti vede | `AcquaDiLei.senso_acceso = false` |
| «Serbatoio vuoto / pieno» a parole (17 dicembre) | la lancia tossisce, l'ago fa tic | `Hud.messaggi_zaino = true` |
| Oblò del personale: sbircia | come prima; «lei ti rifà» è pronta ma **spenta** fino alla 0.8.0 | si accende con `LeiTiRifa.acceso = true` |

## File di altri toccati

`player.gd` (sguardo, passo, tre nodi figli), `hud.gd` (mirino, frasi sul serbatoio), `acqua_di_lei.gd` (fase `BEVE` in fondo, `_ti_cerca`, `_su_getto` a litri,
tregua), `mente_lei.gd` (una parola: `BEVE` fra le fasi «fuori»), `liquid_fill.gdshader` (unito a quello di interfaccia), `medusine.gd` (una riga), `project.godot`
(azioni `copri` e `guarda_dietro`), `catalogo.gd` (rigenerato), `leva_grande.gd` e `sala_inseguimento.gd` (RispostaBersaglio su leva e paratie).

## 0.8.0: nuoto, tubi, lucidatura, difesa

**Nuoto** (`Player.nuoto`, `nuoto.gd`): cadi dove non tocchi, torni su, resti a galla con gli occhi un palmo sopra il pelo. 2 m/s, 2,7 di corsa; si parte
piano e si scivola ancora dopo aver smesso, con la tanica piena si va più piano e più bassi. Contro un bordo (da 35 cm sotto a 75 sopra il pelo) ci si aggrappa e
si risale. Si accende con `nuotabile = true` su un `WaterVolume` o un `WaterTank`; `non_ci_si_aggrappa` è il gruppo dei bordi vietati, `volume.scalette`
sono i marker da cui si sale sempre, `corrente` e `metti_risucchio` tirano.

**Tubi** (`Travaso`): due `WaterTank` e una valvola. I litri passano davvero, col loro colore, fino a pareggiare i peli; la bocca aperta tira chi nuota.
Capienze delle vasche ricontrollate col getto nuovo: tornano, nessuna cambiata.

**Lucidatura** (`tests/banco_attriti.gd`: ogni cosa provata da tutti i posti con un errore di mira di 2 gradi per E e 1,5 per il getto; `tests/banco_fermo.gd`:
da quanti punti si vede qualcosa da usare). Prese al primo colpo:

| Cosa | Prima | Adesso |
|---|---|---|
| Peluche della sala d'attesa (cinque) | 7-14% | 51-73% |
| Cassetti dell'infermeria, il peggiore | 52% | 68% |
| Rotelle della cassaforte | 60-63% | 65-77% |
| Interruttore dell'infermeria | 73% | 77% |

Le cause erano comuni: il corpo solido davanti al bersaglio fermava l'acqua (`WaterHitbox.sotto_la_pelle`); la mano prendeva la prima cosa incontrata e non la più
vicina al mirino; E premuto un attimo prima o dopo andava perso (adesso si ricorda 0,15 s); un clic più corto di un tick non contava. Il resto degli errori è mira
vera su cose piccole e vicine: si prende la cosa accanto, e il mirino lo dice. Sala pompe: 98-100%, un invito in vista dal 90-92% dei punti, mai a più di 0,7 s.
Il banco non è una persona: i secondi in cui uno resta fermo a pensare vanno visti giocando.

**Difesa**: prima non si capiva, lei non reagiva fino al terzo litro. Adesso dalla prima goccia: con la chiara si tira indietro a occhio strizzato, con la sua si sporge
con la pupilla larga, e beve china su di te a occhio chiuso (`TreRisposte.verso`, `AcquaDiLei._piegala`; scatto `scatti/meccaniche/difesa_gesti.jpg`).

## Per chi costruisce le zone

- Una fonte di luce viva: `SciaViva.lascia(punto_a_pelo_d_acqua, litri, durata)`. Dopo il blackout serve ogni 90 s di cammino.
- Un'uscita di lei fuori da `AcquaDiLei` (fossa, tunnel): `LanternaViva.annuncia(1.5)` un secondo e mezzo prima.
- Un rumore: `SensoDiLei.rumore(punto, forza, &"causa", durata)`.
- Un bersaglio: `WaterHitbox` con una `classe` e un `RispostaBersaglio` sotto. Chi ha già il suo conto chiama `dichiara(k)`.
- Le materie si riconoscono dal nome del materiale (`Materie`): basta che il nome dica che cos'è. Per forzarla: meta `superficie` sul corpo.

## Che cosa manca

- `test_enigma_giocattoli` è tornato verde nella 0.8.0 (94 su 94): il pallone non scavalca più il cerchio in (0; 2,02).
- `test_mai_uno_scatto`: manca il campione di `pulci.gdshader` (atmosfera); i miei ci sono.
- Boccioli ed esche (lamiere, campane, boe): servono modelli e posti nelle zone.
- Interventi 7, 8, 9, 12 e il resto di 11: sono per la build delle zone nuove.
- Nessuno ha ascoltato i suoni nuovi: sono sintesi controllata solo nei livelli.
- Costo su una scheda video vera non misurato. La lanterna è una luce mobile con ombra e conta nel tetto delle due.
- L'opzione per chi soffre il mal di movimento (dissolvenza al posto del giro) non c'è ancora.

## 0.8.1: ripartire senza fermarsi

«Continua» e la rinascita dopo la presa mettevano in scena la sala tutta in un fotogramma. Ora entra a pezzi (`CodaSala`), a schermo nero
e in pausa, come già faceva la partita nuova; lo stato salvato torna in fondo alla fila, a sala finita.

Misure senza schermo, in ms (`tests/misura_ripartenze.gd`; `SENZA_CODA=1` è com'era). Su una scheda vera i numeri sono altri: da rifare lì.

| Partenza | | Nero prima | Nero ora | Fermo più lungo prima | ora | A schermo acceso prima | ora |
|---|---|---|---|---|---|---|---|
| Sala al buio | Continua | 4739 | 4556 | 1777 | 306 | 134 | 12 |
| | morte | 1634 | 1453 | 1505 | 278 | 103 | 87 |
| Torre | Continua | 4607 | 4404 | 1947 | 249 | 70 | 55 |
| | morte | 1508 | 1403 | 1331 | 210 | 90 | 43 |
| Deposito | Continua | 4129 | 4104 | 1472 | 302 | 66 | 10 |
| | morte | 1639 | 1583 | 1532 | 250 | 90 | 75 |
| Fiume (due giri, media) | Continua | 6806 | 7062 | circa 4000 | fino a 349 | 78 | 12 |
| | morte | 4041 | 3750 | circa 4000 | fino a 349 | 95 | fino a 83 |
| Tunnel | Continua | 6771 | 6798 | 4103 | 1277 | 71 | 18 |
| | morte | 3030 | 3008 | 2919 | 200 | 110 | 66 |

(«morte» è la seconda di fila: alla prima, se un caricamento nel thread è finito da meno di un secondo, il gioco aspetta quel secondo
apposta.) «Continua» conta anche la dissolvenza e i trenta fotogrammi di assestamento.

- **Come:** `CodaSala.in_testa` (i passi di torre, condotte e tunnel nell'ordine di prima), `in_testa_lunga` (fiume, infermeria e pozze,
  che sanno già costruirsi a pezzi), `dopo` al posto di `call_deferred` per chi aspetta la sala finita, `finita` al posto di un `await`
  di un fotogramma. Ogni voce ha il posto che avrebbe avuto entrando tutta insieme.
- **Non si rifà più:** interni e tecnici ripartendo oltre il portone (si costruivano per buttarli via); i file della sala fra una e
  l'altra restano in memoria; le copie d'ombra si uniscono una volta sola.
- **Regola per chi aggiunge cose alla sala:** nel `_ready` niente `call_deferred` né `await process_frame` per aspettare lo stato
  salvato: `CodaSala.dopo(self, cosa)` e `await CodaSala.finita(get_tree())`.
- **Lo stato è lo stesso:** `tests/test_ripartenza_identica.gd` confronta ogni nodo e ogni oggetto salvato in 14 partenze, con «Continua»
  e dopo una morte. Le voci lasciate fuori sono scritte lì col motivo.
- **Disegni vivi:** `DisegnoPastello.pronto(nome)` li chiede al thread; l'invito compare quando ci sono, mai vuoto.
- **Resta:** la prima volta nel tunnel con «Continua», 1,3 s fermi al buio (le forme per i tentacoli: a pezzi il nero cresceva di oltre un
  secondo). Nel fiume con «Continua» il nero è più lungo di circa il 4 %; dopo una morte è più corto del 7 %, perché infermeria e pozze
  aspettano il fotogramma solo quando il pezzo è durato abbastanza.
- **Il getto torna alla lancia:** `PreparaEffetti` rimetteva le goccioline nel posto del mondo che avevano prima che il giocatore andasse
  al checkpoint: ripartendo potevano restare a decine di metri dalla lancia. Ora tiene il posto rispetto al genitore.
- **Quello che si disegna una volta sola** (riscaldamenti di lei, dello squalo, degli oblò, dei bambini e dei giocattoli, effetti dello
  zaino, cubemap dell'acqua): a fila in corso passava con la sala a metà e le luci di prima del risveglio. Ora aspetta che lo stato
  salvato sia tornato (`await CodaSala.stato_tornato(get_tree())`), e le sonde dei riflessi si rifanno a fila finita. Da guardare su una
  scheda vera: senza schermo queste cose non si disegnano.
- **Indietro:** `CodaSala.anche_ripartenze = false`.
