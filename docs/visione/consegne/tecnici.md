# Consegna della squadra tecnici, prima parte (build 0.7.0)

Ramo `lavoro/tecnici`. Interventi 12, 1, 4, 2, 3 col fosfene, 6 e 5 di `docs/visione/reparti/tecnici_tessera.md`.
Il deposito dei premi (8-11) è la seconda parte, per la build delle zone nuove.

## Cosa cambia per chi gioca
- **Prima della leva.** Un fascio freddo cade da un cavedio con la griglia su una vasca nera; tre luci a terra dietro le pompe, una
  lampada calda sulla scrivania, una luce dietro ogni pala nella camera delle onde.
- **Il cuore della nave.** Attorno alle turbine tre insegne a lampadine: la goccia, il sole, il cuore. Si accendono con le pompe e battono
  a 120 al minuto, come la sigla. Il cuore si specchia capovolto. Davanti, sei paia di stivaletti sulle orme dipinte e un posto da grande, vuoto.
- **Passi sopra la testa**, una volta, poco dopo la prima pompa.
- **Il risveglio**, 28 secondi: la festa, il taglio una nota prima della fine, il fosfene coi sei bambini, tre colpi di rosso raso terra (gli
  stivaletti si girano, si avvicinano), il silenzio, il rosa dal fondo, lei che sbaglia l'ultima nota, la mano che si chiude sulla luce.
  Una paperella sul bordo, gli stivaletti accanto alla porta. La porta si apre sempre a 0,9 s.
- **Chi scappa** vede sul muro del corridoio la propria ombra e una mano più grande di lui che la prende.
- **Dopo:** chi resta a guardare la neve del monitor vede una mano premersi da dentro; nel corridoio il rosa sale nei tubi accanto a lui.
- **La luce di lei accende l'acqua intera**, in tutte le zone dove passa.

## Numeri
| | Prima | Dopo |
|---|---|---|
| Memoria video all'avvio (stima di `memoria_video.gd`, zona sala) | 1096 MB | 1020 MB |
| Triangoli del raccordo e dell'arredo all'avvio | 2,48 milioni | 0 |
| Fotogramma più lungo mentre il raccordo si costruisce (senza scheda video) | - | 44 ms |
| Pixel sotto 10/255, mediana di 40 viste | 87% (0.6.1, strumento di allora) | 37% |
| 95° percentile, mediana | 16 | 74 |
| Viste oltre l'80% di nero | 18 oltre il 90% | 5, tutte contro un muro |

Le 40 viste non sono le stesse della 0.6.1: quell'elenco non era nel progetto, quindi ho rifatto dieci punti per quattro direzioni
(`scatti.gd ... giro`). Il prima e dopo in senso stretto sono gli scatti del foglio, con la stessa inquadratura.
Il risparmio di memoria è 76 MB, non i 110 stimati. Le lampade a muro da 15 mila triangoli non le ho rifatte: sono già istanze di una
mesh sola e hanno i livelli di dettaglio. Nessuna misura su una scheda video vera: i costi in millisecondi restano da provare.

## Scelte cambiate rispetto al documento
- La fila degli stivaletti è in diagonale verso il cuore, non dritta: dal posto da grande i sei si coprivano.
- Il sole è un sole che sorge: i raggi sotto toccavano il pavimento. La forma blu sul basamento è 60 cm a sinistra (la copriva la goccia).
- Dopo il risveglio le pompe tacciono: il cuore si è fermato.
- Il cavedio ha due cunicoli laterali, da cui entra ed esce chi cammina sulla griglia.
- Le chiazze a leopardo erano dipinte nella texture del pavimento, non nello shader: c'è una texture pulita, la vecchia resta.
- La mano nel monitor non era nel documento: l'ho aggiunta su richiesta del direttore, interpretandola.

## Come si torna indietro
`LookTecnici.piano_061 = true` (luci), `Tecnici.cuore_della_nave = false`, `Tecnici.vene_nel_raccordo = false`,
`Tecnici.raccordo_a_richiesta = false`, `RisveglioSalaPompe.regia_nuova = false`, `PassiSullaGriglia.da_solo = false`,
`riflesso_in_emissione = 0`.

## File di altri, toccati il meno possibile
- `shaders/interni/parete.gdshader`, `piastrelle.gdshader` (materiali): `piani` e `chiazze_rumore`, di serie com'era. Commit 143eab0a.
- `addons/acqua/shaders/water_surface.gdshader` (acqua): `riflesso_in_emissione`, di serie 0. Dentro un VoxelGI Godot cancella il
  riflesso che l'acqua si calcola da sola.
- La luce di lei che accende l'acqua: vale la versione già arrivata in `lavoro/stupore` (`_brilla`), la mia non serve più.
- `scripts/game/sala_principale.gd`: `lavori_in_corso()` aspetta anche il raccordo. `tools/build_sala_principale.gd`: via una riga.
- `addons/audio/catalogo.gd`, `audio/LICENZE.md`, `assets_src/audio/registro.json`: 14 suoni nuovi (`genera_risveglio.py`).
- `tools/ci/elenco/tecnici.toml` e `tests/squadre/tecnici/`: quattro test nuovi. `tools/ci/attese_ammesse.txt`: una riga. `tests/test_tappe56.gd`: prova la strada di riserva.

## Per le altre squadre
- **Regista:** `RegiaRisveglio.passato(nome, t)` a ogni riga della tabella; `Tecnici.passi.avvia()` per scegliere il momento dei passi
  (e `da_solo = false`); `CuorePompe.battito(pompe, bpm)`; `MonitorCrt.mostra_ripresa(texture)` per CAM 3.
- **Audio:** se `Audio` avrà `silenzio(db, secondi)`, la regia la chiama già alla leva.
- **Mani:** `sagoma_giocatore.glb` è provvisoria, solo per l'ombra nel corridoio: si cambia in `RegiaRisveglio._scena_della_porta`.
- **Meccaniche:** `Vene.si_accende` e `se_ne_va` per la tanica che batte. L'acqua che si aspira dalla vasca non è ancora rosa.
- **Bambini:** le quattro sagome (rosso, verde, viola, blu) sono fatte da me per il fosfene; coi modelli veri si cambiano in `Fosfene`.

## Il deposito dei premi (8-11): i primi tre passi
Non iniziato: nel gioco non c'è ancora niente. Il piano è in `docs/visione/reparti/tecnici_tessera.md`, «LA ZONA NUOVA».
Fermo per decisione del coordinatore, si riprende dal 30 dicembre.

1. **Confermare lo spazio.** La sonda (`tests/collaudo/sonda_spazi.gd`) sul box x −43,2..−18,6, y −5,2..−0,3, z 20,6..30,2 ha dato zero mesh
   e un file di forme senza ostacoli letti. **Non è ancora una conferma:** non ho verificato che la sonda avesse caricato la Risalita. Prima va provata su
   un box dove si sa che c'è qualcosa (il magazzino), poi ripetuta sul nostro, col teatro dello show montato. Da guardare: il confine a
   z 30,2 con la stanza delle pozze, che comincia verso z 30,5, e la striscia a quota 0 (x −20,3..−18,3) per scivolo e montacarichi.
2. **La stanza vuota ma percorribile.** `scenes/risalita/deposito.tscn` con muri, bancali, acqua e boccaporto semplici, caricata a richiesta come
   il raccordo (`raccordo_a_richiesta.gd`, `AttesaZone`), scivolo in discesa e montacarichi in salita, tre checkpoint di ordine 15 nella
   scala di prima (da riportare a quella nuova, ordini per 10), interruttore `RisalitaGioco.deposito_attivo` spento di serie. Prova: si scende, si gira e si risale,
   anche dopo salva e ricarica, e `tests/sonda_risalita_memoria.gd` resta in pari.
3. **Il furto della tessera (8).** `scripts/risalita/tessera_rubata.gd` con lo stato salvato (mai due tessere, mai nessuna), il lettore spento
   finché non è stata rubata, poi le pile col film che si accende da dentro. Prova: la prima parte di `tests/test_tessera_agnellino.gd`.

Solo dopo: i peluche (9), il covo (10), la conta (11), che è un **nascondino coi ripari** (`DECISIONI.md`): il testo del reparto, col «fermo» quando
apre l'occhio, su questo punto è superato e i ripari vanno disegnati nella pianta già al passo 2.

## Il deposito dei premi, tappa 1 (0.8.0)
Lo spazio è confermato: la sonda, provata su un box più largo (1130 mesh lette), non trova niente nel volume del deposito né sotto il boccaporto.

**Cosa vede il giocatore.** A due passi dal lettore qualcosa gli urta la gamba e la tessera non c'è più: un alone caldo corre lungo il muro e
si tuffa nella bocca dello scivolo (in fondo al magazzino, a sinistra entrando). Meno di tre secondi al buio, poi il canyon sud: pile alte quattro
metri avvolte nel film, che si accendono da dentro quando l'alone ci passa dietro (caldo, piccolo, basso) o quando passa lei (rosa, largo). La
sala col boccaporto, da cui il rosa sale ogni dodici secondi e disegna le ombre dei sei ripari. Il buco nel muro, il covo, la tessera su una cassa.
La passerella nord, il canyon nord, il montacarichi che sale in otto secondi fino a due passi dal lettore.

**Com'è fatto.** `scripts/risalita/deposito/`: `deposito_a_richiesta` (caricamento, vani nel muro del magazzino), `deposito_premi` (la stanza),
`scivolo_pacchi` (sul `BinarioTubo` della torre), `montacarichi`, `tessera_rubata` (furto e stato), `taglia_muro`. Il film è
`shaders/risalita/film_estensibile.gdshader`. Tutto da codice: nessuna texture, nessun modello, nessun suono nuovo. Checkpoint 162, 164 e 166 (dopo lo show, 159); la serranda passa da 160 a 169.

**Diverso dal documento.** La bocca è a z 28,8 e non accanto al lettore, così i due canyon fanno davvero zigzag. L'alone dell'agnellino è caldo e non
rosa: il rosa è solo di lei, e si impara prima quale seguire. Dal magazzino spariscono due scaffali e tre mucchi, che stavano davanti alle due bocche.

**Indietro:** `RisalitaGioco.deposito_attivo = false`.

## Il deposito dei premi, tappa 2
Sei scatti: `docs/visione/scatti/tecnici/deposito.jpg`.

**La sala dei premi.** Un paradiso: in faccia a chi entra 40 agnellini grandi, lui fra loro (`ParetePeluche`, di bambini-squalo), scaffali di peluche piccoli
in otto colori fino al soffitto, la macchinetta con la pinza che pesca da sola, i palloni nella rete, tre file di lampadine calde. Lei è solo il rosa che
sale dal boccaporto. Trovato lui, i peluche davanti al buco cadono ai lati e l'agnellino corre nel covo. **Il covo.** Ventuno tessere con una faccia a
pastello, il ventiduesimo gancio vuoto, otto prove di te sempre di spalle, il foglio con le due regole della conta. Un getto sulla paletta e la tua
tessera scende dalla rulliera; prenderla è un checkpoint (167). **La conta** (`ContaLei`, `ContaDeposito`, di jilly-mente). Le file di luci si spengono una
alla volta. Il montacarichi è in alto: lo chiama l'argano sulla passerella, fa rumore (lei lo sente) e va girato undici secondi, con le sue
lampadine da festa. Una volta sola, mentre cerca, i peluche vicini a te guardano dove sei nascosto. Passata la tessera, da sotto il pavimento
ricomincia a contare.

**Diverso dal progetto.** I ripari veri sono due, sulla passerella; sul lato sud ci sono due pile basse, perché quelle alte coprivano la parete a chi entra.
Tessere grandi il doppio del vero, per leggere le facce. La mia prima versione di conta e parete, mai entrata nel gioco, sta in
`scartati/tecnici_deposito/`.

**File.** `scripts/risalita/deposito/`: `sala_premi`, `scaffali_peluche`, `covo_deposito`, `argano_montacarichi`. `shaders/risalita/peluche.gdshader`,
`tools/blender/tecnici_peluche.py`, `assets_src/tecnici/deposito/genera_covo.py`. 2,6 MB importati. Tetti in `docs/visione/bilanci/deposito.json`.

## Tappa 3: la sala pompe e le otto scatole
Scatti: `docs/visione/scatti/tecnici/tappa3.jpg` (gli stivaletti al preset basso; il fosfene da solo, senza la stanza: con `tests/tecnici/prova_fosfene.gd`).
- **Stivaletti:** un controluce basso dietro la testa della fila, verso il posto da grande. Spento nella fase di lei, perché lì cambiano posto e non si
  devono muovere alla luce.
- **Fosfene:** visti di sbieco gli ultimi tre si coprivano. Ora ognuno si sposta di lato finché c'è posto e ha il suo contorno. Gli ultimi
  non stanno più esattamente nei loro stivaletti. Il tubicino celeste della lancia è spento finché dura.
- **Le otto scatole** (racconto), nel covo: cinque aperte e vuote, due mai aperte, l'ottava non c'è.
- Tetto delle luci della sala pompe da 32 a 33, da confermare; `terra_3` non fa più ombra.

## Dopo la tappa 3: la serranda, l'argano, la parete
Scatti: `docs/visione/scatti/tecnici/parete_peluche.jpg` (sopra intera, sotto aperta).
- **Nessuno resta chiuso davanti alla serranda** (`tests/squadre/tecnici/test_serranda_mai_chiusa.gd`): salvataggi 0.6.1 e 0.7.0, partenze con F9,
  deposito che non arriva (dopo 25 s il lettore prende la tessera e basta). Oltre la porta dell'infermeria, se la tessera manca, si rimette.
- **L'argano si gira**: un E, e gira finché gli si resta accanto. Undici secondi in tutto, un rumore ogni mezzo secondo. Andando a nascondersi la cabina
  aspetta dov'è. Di solito non basta una conta.
- **Lei prende davvero**: riemerge dal lato del boccaporto più vicino al giocatore. Prima restava al centro e non ci arrivava mai. Si riparte dal covo con la tessera.
- **La parete** ha le regole nuove di bambini-squalo: occhi spenti dopo che ci si volta; se ci si allontana, lui se ne va da solo e il buco è già aperto.
  In tutti e due i casi il covo si apre (`SalaPremi._apri`). Caselle da 64 x 106 cm: in quelle di prima (52 x 80) teste e orecchie entravano nei ripiani.
- **Raccordo**: la lampada rossa accanto alla porta delle rapide è 45 cm più alta, la porta le passava dentro.
- **Posizionamento**: i fasci di luce (senza ombra, additivi, non illuminati) non contano come oggetti.
