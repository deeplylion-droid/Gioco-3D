# Consegna: la vasca dello show (squadra show-vasca)

Documento di partenza: `docs/visione/reparti/show_vasca.md`. Zona intera, costruita da codice.

## Stato: 25 dicembre, montata nel gioco (0.8.0)
Si gioca a piedi dalla porta degli artisti al magazzino, senza F9. Interruttore unico: `RisalitaGioco.show_attivo` (quinte, vasca, grata verde in C3 e
corridoio d'uscita). Spento: porta degli artisti chiusa, C3 aperta, com'era.

### Che cosa vive il giocatore
1. Entra nel buio in cima alla tribuna. C'è un posto libero fra i cartoni, con un filo di luce. Lo spettacolo comincia **solo quando si siede**.
2. Il numero: C, B, A, la vasca vuota con la strada fatta, l'applauso. Fra i cartoni quattro sono veri e dondolano a tempo; in cabina il cubo gira la manovella.
3. L'enigma del documento. Dall'isola, la seconda volta che si rigira, la prima fila è in piedi sul bordo, accesa, che lo guarda.
4. L'argano, il gommone che scoppia, il sipario che si apre; la spina.
5. L'ultima nota: campane col getto, il cappellino con la balena vola via, silenzio, lei la canta giusta. Posa il mento sulle mani e lo guarda per 4 secondi. Poi
   la riverenza, e dalla platea vuota un lampo: è la foto dal palco di racconto (`FotoSpeciali.dal_palco`), una volta sola, anche se il numero si salta.
6. Botola, galleria, scala, corridoio, una saracinesca che cala alle spalle. **Lei qui non c'è e non si sente.** Si rientra in C3 oltre la grata.

### Dove
- Zona nel mondo a (−48; 0; −5). Ingresso (−48; 2,6; 21,4). Fine galleria (−37,2; −3,2; 4). Rientro nel muro ovest di C3: x −16,15, z 30,5-31,4, alto 2,1 m;
  l'ultimo tratto è largo 0,92 m. Il vano si taglia nella mesh del raccordo a caricamento avvenuto (`UscitaShow.togli`): il gltf dei tecnici non si tocca.
- Checkpoint 156 tribuna, 157 bordo, 158 isola, 159 palco e uscita.
- `ZonaVasca` la carica nel thread dal checkpoint 154 e la toglie nel corridoio; le quinte si tolgono quando il giocatore è al bordo.

### Scelte che si possono girare
| Scelta | Dove | Perché |
|---|---|---|
| Lei prende a tempo fisso, senza «lei sente» | `acqua.usa_senso` in `vasca_show.gd` | con la tregua di 45 s dopo una presa si attraversava senza musica |
| Niente lei in galleria | `RegiaShow.LEI_IN_GALLERIA` | la quiete prima della tessera |
| In culla si affaccia 4,5 s ogni 26 | `SI_AFFACCIA`, `SI_AFFACCIA_OGNI` | in vista meno di 100 s |
| Muri, isola e palco non sono un appiglio | gruppo `non_ci_si_aggrappa` | l'enigma non si salta a nuoto |

### Misure
- **Lei in vista:** 52 s misurati fra spettacolo (33), argano (16) e attraversata (3). L'ultima nota la prova non la conta bene, perché il giocatore di prova guarda
  solo le campane: a occhio, dal foglio dei fotogrammi, 25-35 s.
- **Costo, renderer software, preset alto:** 0,76-0,92 milioni di triangoli e 230-880 disegni (galleria 0,84; il massimo, 0,92, è la riverenza finale, appena sopra
  il tetto di 0,9). Preset basso 0,17-0,35. Nessuna misura su una scheda vera.
- **File:** circa 10 MB fra `assets/show` e sorgenti usati nel gioco.
- **Costruzione:** il fotogramma più lungo è stato 80 ms il 25 dicembre; coi bambini veri uno senza cache è arrivato a 115.
- **Buio leggibile (classe B, prima dei valori nuovi di luce):** bene cartolina 1, argano, palco, istante, galleria. Fuori: il buio iniziale (voluto), la fila in piedi (troppo azzurra), la riverenza (strada 3,3 su 4).
- **Suoni:** misurati come onda, picco massimo 0,88, nessuno tagliato in coda tranne `gomma_stride`, che finisce di netto sullo scoppio. **Nessuno li ha ascoltati.**

### Non provato o non fatto
- Il film della presa col giocatore: il renderer software finisce la memoria. La presa si è vista solo in scatti con la posa calcolata.
- Lo scatto vero della foto dal palco; la CI; la partita intera a mano; una scheda grafica vera.
- Mancano il giubbotto da bambino nel gommone 1, l'ombra del giocatore sul soffitto, `MorbidezzaLei` accesa sul palco, l'invito dello sguardo di post-camera, le clip nuove
  di jilly-corpo (`gesti/riverenza` e le altre: qui si usano ancora le mie).

### Prove (25 dicembre, 05:53 UTC, dopo l'ultima unione con lavoro/ottanta)
- Verdi: `test_show_vasca` 69/69, `test_show_montato` 24/24, `test_tappa7` 50/50, `test_lingua` 27/27, `controllo_varchi`. `test_rete_show` 39/39 (05:39).
- **Posizionamento: 0 casi nuovi** nella vasca (tre stati) e per `ZonaVasca` nella sala; due «voluti». Attenzione: girando su una scena sola il controllo scrive in
  `build/posizionamento/`, non in `docs/`. I «0 casi» dichiarati nella notte erano letti dal file sbagliato: ce n'erano sette nella vasca e cinque nella sala, corretti.
- Rosse per il deposito: `test_strada` (8) e `test_presa_vera` (gli stessi 8): l'argano non fa scendere il montacarichi. Lì lo show è spento.
- `test_mai_uno_scatto`: 3 rossi di altre zone (`superficie_oggetto`, `bambino_agnello`, `piastrelle`), prima dell'ultima unione.

### Dopo il primo sguardo del collaudo (25 dicembre, 06:40 UTC)
- La porta in cima alla tribuna ha il lume più forte e un sipario rosso. È aperto finché si sta in tribuna e si chiude, solido, appena si scende sul bordo: di là le quinte vengono scaricate e prima, risalendo, si poteva cadere nel vuoto.
- Un filo di luce calda sull'orlo dei dodici gradini del corridoio, senza luci in più.
- I cartoni da dietro: montante, traversa, nastro, metà dei tipi con un angolo piegato, altezze più varie, inclinazioni più forti solo nei più piccoli (gli altri toccherebbero il sedile). Uno è caduto in fondo alla quinta fila.
- Parete est: il filo di lampadine fra le lesene, due salvagenti, un telo arrotolato. La parete ovest ha già la nicchia.
- Prove: `test_show_vasca` 70 su 70, `test_show_montato` 24 su 24, posizionamento di `livello_show` senza casi nuovi.
- Scatti: `dopo_collaudo.jpg`.

### Ritocchi prima del congelo (25 dicembre, 07:20 UTC)
- Riverenza: il faro su di lei è sceso da 7,0 a 4,8; l'iride rosa si legge. Il suo cerchio sull'acqua scende con lui (è la stessa luce). Scatto: `riverenza_tribuna.jpg`.
- Riflesso: quando lei è sott'acqua, o col solo mento sull'isola, lo specchio vedeva da sotto le parti sommerse, enormi e capovolte. Ora non ci entrano. Scatto: `isola_specchio.jpg`.
- Appoggi in alto: le distanze del collaudo erano fra vertici. Misurati sulle superfici, staffe e ganci entrano nel sostegno di 2-5 cm; quelle del sipario passavano sotto la trave: ora un'orecchia verticale ci entra di 4. Prova: `tests/show/appoggi_alti.gd`.
- `test_show_vasca` 70 su 70, `test_show_montato` 24 su 24, posizionamento della vasca senza casi nuovi. Il controllo di `sala_principale` non è arrivato in fondo (fermato dopo 20 minuti).

### Per la 0.8.1 (25 dicembre, 10:10 UTC)
- Parete destra (`parete_destra.gd`): quinte dipinte accatastate coi disegni del fondale, scaletta alla marinara fino al traliccio, corde coi contrappesi e due sacchi, altre quinte in fondo. Una lampada di guardia blu, senza ombre (il giallo qui vuol dire riparo). La banchina era aperta dal capo del bordo: ora c'è la barriera.
- Faro: il disco sul muro era il fondo aperto del cono di foschia. Ora il cono si spegne prima; anche il bordo del cerchio di luce è più sfumato.
- Costo dalla tribuna, preset alto: 1006 chiamate di disegno (prima 1017) e 887 mila triangoli (prima 926 mila), perché il filo della festa ora è un pezzo solo ripetuto.
- Barriere provate col giocatore vero (`test_show_vasca.gd banchina`). Sul filo del muretto, 20 cm davanti alla barriera, si camminava dal bordo al palco senza toccare la vasca, anche nella 0.8.0: chiuso a est e a ovest.
- `test_show_vasca` 99 su 99, `test_show_montato` 24 su 24, `check_scripts` 0 errori, posizionamento della vasca senza casi nuovi. Foglio: `081_prima_dopo.jpg` (le ultime due righe al preset basso).

### Scatti
`docs/visione/scatti/show-vasca/`: `foglio_alto.jpg` (nove momenti; bordo, palco, riverenza e galleria sono di prima dei valori nuovi di luce), `foglio_basso.jpg` (tre al preset basso), `cartolina1.jpg`, `presa.jpg`; i vecchi in `vecchi/`.
Strumenti: `tests/show/scatti_show.gd`, `film_show.gd`, `conti_vasca.gd`.

## I pezzi
| File (`godot/scripts/show/`) | Che cosa fa |
|---|---|
| `rete_show.gd` | la regola senza nodi: rete dell'acqua, sigla, dove sta lei |
| `vasca_show.gd` | mette insieme la zona, tappe e checkpoint, la luce di `AcquaDiLei` |
| `regia_show.gd` | le scene: spettacolo, argano, spina, ultima nota, applauso, galleria, aiuti |
| `lei_show.gd` | il corpo di lei che segue la luce |
| `luci_show.gd` | seguipersona, fari, ribalta, sipario d'acqua |
| `morte_show.gd` | la morte in scena |
| `zona_vasca.gd`, `uscita_show.gd` | il caricatore nella sala; scala, corridoio, saracinesca, vano e grata di C3 |
| `struttura_show.gd`, `arredo_show.gd`, `pubblico_cartone.gd`, `gommone_show.gd`, `cassa_show.gd`, `grata_show.gd`, `argano_show.gd`, `campane_show.gd`, `suoni_vasca.gd` | il resto |

## Come sono andate le regole
La zona segue la versione di `show_vasca.md` arrivata su `lavoro/stupore` il 24 dicembre (due culle, C sull'isola, l'acqua di lei). Prima di leggerla la
prova di tutti gli stati aveva già trovato gli stessi buchi della versione vecchia: chi correva passava senza il disco e senza B.

Aggiunte mie, che il documento non dice:
1. Chi dall'ultimo gommone torna sull'isola ritrova la luce e le casse. Senza, dopo la spina l'isola era un vicolo cieco.
2. Se il giocatore lascia l'isola durante la scena dell'argano, lei molla tutto e viene; i due gommoni si perdono lo stesso e il sipario si apre quattro
   secondi dopo, quando ha ripreso il 3 e il 4.
3. Gli aiuti: a 75 s fermi il faro lascia lei e indugia su quello che serve (A, poi il disco, poi B); a 240 s la grata si alza da sola. Le cinque ditate
   turchesi a 150 s non ci sono: gli aiuti li decide il regista.
4. Il corrimano del castello sta sotto la lente del seguipersona: davanti le tagliava la testa a metà con la sua ombra.

## Che cosa serve dagli altri
- **jilly-mente:** `morte_show.gd` tiene fermo l'orologio di `DeathSequence` finché la scena dura (3,4 s, poi 1,1), poi la lascia andare: nero,
  palpebre, canto e ripartenza restano i suoi.
- **tecnici:** il deposito comincia nel magazzino; il posto caldo e la Polaroid possono stare nel tratto verso est del corridoio.

## Prove
`tests/squadre/show-vasca/test_rete_show.gd` (tutti gli stati, più un acrobata che salta 10,3 m e nuota) e `test_show_vasca.gd` (giocatore vero: `salti
acqua acrobata soluzione note spettacolo argano attacco tappe pubblico`) e `test_show_montato.gd` (nella sala vera, dalle quinte al magazzino). Scatti: `tests/show/scatti_show.gd`. Fogli di fotogrammi delle scene giocate:
`tests/show/film_show.gd`.
