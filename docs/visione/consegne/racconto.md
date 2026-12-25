# Racconto

## A. I segni e le notti vere (24 dicembre)
Come si usano: `godot/scripts/racconto/LEGGIMI.md`. Scatti veri: `docs/visione/scatti/racconto/A_segni.jpg`. Test: `tests/squadre/racconto/test_notti_vere.gd`.
- Decisioni: la sesta targhetta ripassata di fresco è il sorriso del cubo, che non ha contrassegno. Treccia e fiocco raschiate con le unghie. Nel disegno
  a colori mancano treccia, fiocco e balena e c'è la testa quadrata: sei.
- Le notti si contano una volta per partita: se passa mezzanotte, muro e riepilogo dicono lo stesso numero. Orologio assurdo: il giorno della build.
- Entrano 5 MB in memoria video, nessuna luce, un disegno per segno. File comuni toccati: nessuno.

## B. La foto nera
`FotoNera` (`scripts/racconto/foto_nera.gd`), montata nella sala da `innesti/sala/50_racconto_foto.tscn`. Cresce con `LuceDiLei.vicinanza` oltre 0,5, col
tetto della tappa (la zona la legge da `LutViva.nome`); chi si nasconde non resta indietro di più di due tappe; si salva coi checkpoint; una partita
nuova riparte dal nero. Immagine resa dal motore con la barca e la stanza vere (`tests/squadre/racconto/rendi_foto.gd`, poi
`assets_src/finale/foto_nera.py`): la gente ai lati è mossa e in ombra, senza visi. Stadi: `B_foto_nera_stadi.jpg`.
**Manca:** la seconda foto (seconda partita) e la foto fra le dita al risveglio (`apertura`: `PrimaInquadratura.nuova()`). **Indietro:** `FotoNera.accesa = false`.

## C. Il finale «Tutti giù per terra»
`scripts/game/finale_culla.gd`, dodici fasi, ognuna si spegne con `FinaleCulla.spente`. Dal portello (`SalaSottomarino.finale_culla`) e da F9 «Finale, passo per
passo». 90 s; chi non si sdraia arriva in fondo in 117 s. Scatti: `C_finale.jpg`.
- Scelte: chi gioca sta a 4,1 m dal portello e non a 3,2 (fino a 3 m la stanza è un corridoio). Durante «giù tutti» gli occhi vanno da soli all'ombra piccola: è l'unica cosa che
  nessuno deve perdere. L'occhio nella luna è l'iride della medusa. Nell'ultimo buio la mano di lei non si vede: si riaccende il segno al polso.
- Finché il coro dei bambini non c'è, i quattro colorati sono il cubo e l'agnellino in prestito, con le pose fatte da codice (`PosaCoro`).
- **Luci:** due omni/spot con ombra insieme al massimo (lanterna, lampada della barca; il flash quando le altre sono spente), una rosa senza ombra. **Memoria:** 9 MB.
- **Indietro:** `finale_culla = false` ridà il finale della 0.6.1.
- File di altri toccati: `sala_sottomarino.gd` (una chiamata e una funzione, da `tunnel`), `menu_prova.gd` (una voce F9), `test_finale_tunnel.gd` (una riga).

## D. Sala e tecnici
- Flotta: `innesti/sala/30_racconto_flotta.tscn`, 112 bianche e una arancione al posto dei fogli. A galla al blackout le mette `sala` (`OrdineSala`, spento finché `OrdineSala.gioco` è falso); da lì l'arancione torna: 40 s, si ferma davanti agli stivali.
- Torta di sale: `TortaDiSale.nuova()`, il posto lo dà `sala`. Muro delle notti: `MuroNotti.nuovo(largo, alto)`, il muro lo dà `tecnici`.
- Orme piccole: risveglio (`apertura`), stazione (`tunnel`), scala di servizio e fondo della torre (`innesti/fiume` e `innesti/torre`, `32_racconto_orme`). **Manca:** rapide.

## Secondo treno (24 dicembre, 22:25)
- Soffitto rifatto: 298 disegni a grappoli, di misure e inclinazioni diverse, uno sopra l'altro. Nella luna c'è l'iride della medusa, scura: si scopre dopo.
- L'ombra piccola ha cinque anni: testa grande e piegata, una mano alzata. Per terra 34 barchette con la prua al vetro tondo. Due bambini si sporgono dentro la barca.
- Prima dei tre colpi le gocce sugli occhi si fermano, e al terzo vengono verso di te; dopo il flash resta l'impronta sul nero (`post-camera`).
- Dieci suoni di sintesi in `audio/finale/`: valgono solo finché il catalogo non ha lo stesso nome.
- `test_finale_portello.gd`: dal portello vero al titolo, coi muri misurati.

# 0.8.0
## Tappa 1
- **I disegni falsi** (`scripts/racconto/falsi/`): otto fogli, uso in `scripts/racconto/LEGGIMI.md`. La cera non si scioglie, la bava sì: bagna un falso e cola; al J3 il foglio
  di sopra si scolla; al J4 l'acqua non dice niente e la risposta te la dà il bambino col cubo. Chi sbaglia non muore: lei cerca a tentoni, e all'incrocio il foglio è
  cambiato, solo se non lo si stava guardando. Li rifà l'agnellino, non lei (è già così nel progetto approvato). La scena la fa `fiume`.
- **Quadro dell'appello** per la stazione. **Sui muri:** a colori sei e due bianchi al fiume e in scala, uno nella torre (`innesti/fiume`, `innesti/torre`).
- **Foto nera nelle schermate:** `FotoNera.riquadro(alto, retro)`.
Scatti: `E_disegni_falsi.jpg`.

## Tappa 2: i buchi, riletti nel codice della 0.7.0
| Buco | Chi non capisce niente | Chi capisce la seconda volta | Chi lo chiude |
|---|---|---|---|
| La foto nera si vede al risveglio e poi solo nel finale | se ne dimentica | la firma del gioco non c'è | `interfaccia`: prima dell'album, e un attimo sopra ogni foto raccolta |
| Le targhette non sono montate | - | manca il primo segno | `interni` |
| Braccioli in cima alla rastrelliera, che poi spariscono: non ci sono | - | quelli del finale arrivano dal nulla | `interni` |
| La fotografia sul comodino dei due grandi | niente falsa pista | non c'è la bugia da scoprire | `interni` |
| Le scarpe in fila | - | il primo posto lasciato da te | `apertura` |
| Torta di sale e muro delle notti senza posto | il numero alla fine non torna da nessuna parte | il conto non si può fare | fatto: tavolino basso in sala, parete della camera delle onde |
| A colori sei: mancavano al fiume | i bianchi non dicono niente senza il confronto | era il cuore della regola | fatto |
| Le due lastre, la riga alta | - | manca chi è cresciuta | `infermeria`, `materiali`, `torre` |
| La stessa fine alla seconda partita | - | la foto dovrebbe essere un'altra | fatto |

- **La torta** (`innesti/sala/31_racconto_torta.tscn`): su un tavolino tondo e basso a (-9, 0, 19), senza sedie. **Il muro delle notti** (`innesti/tecnici/30_racconto_notti.tscn`):
  15 x 1,3 m sulla parete sud della camera delle onde, con una luce radente che lo fa leggere. Una lampada a muro già lì copre qualche tacca.
- Il «no» del cubo al J4 è guardato in uno scatto: fissa il foglio, poi te, poi scuote la testa tre volte.
- Prova: `test_innesti_racconto.gd` (niente dentro altri oggetti, parete piana e libera). Scatti: `F_muro_torta_no.jpg`, fatti fuori dal livello intero, con la luce e le misure vere.
- **La foto della seconda partita** (`seconda.jpg`): chi ricomincia dopo aver visto il finale ha in tasca una foto che si sviluppa uguale fino all'80%; poi la gente ai lati
  non c'è più e nella barca ci sei tu, col guanto contro il flash. Chi continua una partita vecchia tiene la sua. Il ricordo sta in `user://foto_nera.cfg`; il finale
  aperto da F9 non conta. Indietro: `FotoNera.seconda_accesa = false`. Scatto: `H_seconda_foto.jpg`.
- **Gli incroci nel labirinto di fiume** (`innesti/fiume/31_racconto_falsi.tscn`, `IncrociLabirinto`): fogli, buche con la mano, foglio che cambia, il «no».
  Acceso solo con `LabirintoCieli.attivo`. Prova: `test_incroci_labirinto.gd`. Scatti: `G_labirinto.jpg`, fatti senza il fiume attorno e con una luce da scatto.
- **La torta ha un perché:** tovaglia di carta, cinque piattini di cui uno solo sporco. Al buio, a due metri, una candelina si spegne da sola; a ogni ritorno ne manca
  un'altra, cinque in tutto, e si salva. Scatto: `I_torta_candelina.jpg`.
- **Orme:** l'acqua ora ha il pelo in rilievo e prende la luce. Sul cemento scuro senza una lampada vicina restano poco leggibili.
- **I sedici retri** ci sono già: li ha disegnati `interfaccia` (`assets/ui/polaroid/retri.jpg`), coi soggetti di `racconto.md` 12.
- **J1:** chi torna non trova né il falso né i nastri: sembra un posto nuovo. **J3:** sotto il falso c'è lo stesso foglio venuto male, coi colori fuori dai bordi; dopo 2,4 s cade
  da solo e scopre il vero. Scatto: `L_j3_tre_strati.jpg`.
- **Quadro dell'appello:** due classi con lo stesso nome in `ottanta`. Vale quella dei bambini; la nostra è in `scripts/racconto/scartati/`.
- **Orme:** tolta la fila dietro l'angolo della scala, dove non c'è luce radente.
- **La flotta sull'acqua vera:** a terra fino al blackout; al buio, a piscina vuota, non si vede; quando `RicordoSala` l'ha riempita e nessuno la guarda, galleggia. Il livello
  si legge ogni volta da `Piscina/AcquaPozza` (`get_surface_height`), mai un numero fisso. Prova nel livello intero: `test_flotta_a_galla.gd`.
- **Le lastre, le tacche, la riga alta e le orme nelle rapide** le hanno fatte `infermeria`, `materiali` e `rapide`.
- **Giro del labirinto senza fermarsi** (`giro_labirinto.gd`, 17,7 s): coi fogli A3 la freccia si leggeva per 0,2-0,5 s. Ora i fogli sono da 48 cm, la freccia è grossa, stanno
  più in alto: centro a 1,25 m a sinistra e 1,37 m a destra, dove li copriva la lancia, e si leggono per 0,7-1,9 s. Il cubo del J4 è 35 cm a sinistra, fuori dalla lancia.
- **Treccia rossa** (`innesti/torre/33_racconto_treccia.tscn`): dal ferro della lanterna a (25,15, -5,0) fino a quota 10, spessa 19 cm (a 9 cm non si vedeva). Guardata da più
  di 12 m sale di 30 cm, poi sparisce quando non la si guarda più. La vede circa il 40% dei posti di ogni piano fino a -9. Prova: `test_treccia.gd`.
- **Metro delle altezze** per la torre: `Contrassegni.metro()`, 0,62 x 1,50 m, centro a 1,15 m da terra. Le tacche finiscono alle altezze dell'infermeria. Montato sul muro ovest,
  a sinistra di chi entra (`innesti/torre/34_racconto_metro.tscn`).
Scatti: `M_labirinto_treccia_metro.jpg`.
- **Test dal livello vero:** aspettano gli innesti con `tests/squadre/racconto/attesa.gd` e, se manca qualcosa, finiscono in 90 s. Nuovo: `test_targhette.gd`.
