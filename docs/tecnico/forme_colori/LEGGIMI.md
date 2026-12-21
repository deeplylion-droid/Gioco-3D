# Forme sui colori (build 0.6.0, «Le finiture»)

L'aiuto per chi confonde i colori del GDD («un'opzione spenta all'inizio; i cerchi dei giocattoli tengono i loro colori»). Il coordinatore ha approvato la proposta il 17 dicembre (immagini in `docs/proposte/forme_colori/proposta/`).

## L'opzione

- «Forme sui colori», l'ultima voce della scheda **Immagine** delle opzioni (`addons/grafica/menu_opzioni.gd`), tradotta in `lingue/testi.csv` («Shapes on colours»).
- Spenta all'inizio (`"forme_colori": false` in `PREDEFINITI` di `addons/grafica/impostazioni_grafiche.gd`), si salva come le altre e cambia subito anche a partita in corso (`FormeColori.aggiorna`).

## Le forme

Ogni colore degli enigmi ha una forma, sempre la stessa dappertutto (`FormeColori.FORME`, `godot/scripts/ui/forme_colori.gd`):

| colore | forma | dove |
|---|---|---|
| giallo | sole | acquario giallo, secchielli del foglio, cerchio giallo, turbina gialla, schema, spia gialla |
| blu | goccia | acquario blu, secchiello blu, cerchio blu, turbina blu, schema |
| rosso | cuore | cerchio rosso, turbina rossa, schema |
| verde | foglia | miscuglio giusto, vasca verde del foglio, spia verde |
| torbida | triangolo | miscuglio sbagliato |
| arancione | stella | pozze, cartello |
| rosa | fiore | pozze |
| viola | luna | pozze, cartello |
| turchese | pesce | pozze, cartello |
| bianco_latte | nuvola | pozze |

Le texture le fa `assets_src/forme_colori/genera_forme.py` (pastello della mano del bambino col cubo, bordo crema): `forma_<colore>.png` e, per le forme sotto i 15 cm, `forma_<colore>_netta.png`, col bordo bianco largo e pieno (richiesta del coordinatore del 17 dicembre per il cartello: «fai il contorno bianco più spesso e più netto»). Il foglio `assets_src/forme_colori/anteprima.png` le mostra tutte, a colori e in grigi.

## Come si mette una forma

Sempre un `Decal` su una superficie vera, con un filo di luce propria (0,35), nel gruppo `forme_colori`:

- `FormeColori.metti(padre, trasformazione, colore, misura, spessore, strati)`: la trasformazione locale al padre; l'asse Y del Decal esce dalla superficie, la cima della forma va verso −Z. `FormeColori.girata(fuori, su)` dà la rotazione giusta per una superficie che guarda verso `fuori`.
- `FormeColori.metti_su_uv(mesh, uv, colore, misura)`: sul punto `uv` della texture di una mesh (un disegno, lo schema, il mosaico). La mesh prende lo strato `FormeColori.STRATO` (1 << 11) e la forma proietta solo su di lei: non finisce sul vetro, sull'acqua o sul giocattolo sopra.
- Le forme che dipendono dall'enigma (miscuglio, spia) si accendono e spengono con `FormeColori.mostra(forma, si)`: si vedono se ci sono e l'opzione è accesa.

| elemento | script | posto |
|---|---|---|
| pozze | `scripts/risalita/stanza_pozze.gd` (`_forme`) | 20 forme sulla passerella, a 30 cm dal bordino delle 16 pozze di fuori, 42 cm |
| cartello delle pozze | `scripts/risalita/cartello_pozze.gd` | dentro i tre quadratini, 5 cm (netta), solo sullo strato del cartello |
| acquari | `scripts/game/enigma_acquari.gd` (`_forme`) | base dei due alti a 17° verso il miscuglio, 1,22 m, 32 cm; nel foglio sopra i tre secchielli (8 cm) e nella vasca verde (16 cm), tutte nella versione netta |
| miscuglio | `scripts/game/enigma_acquari.gd` | base bassa verso la scala della pedana, 35 cm: foglia se risolto, triangolo se torbido, niente prima e nel gorgo |
| giocattoli | `scripts/game/enigma_giocattoli.gd` | al centro del mosaico di ogni cerchio, 40 cm (scende col piatto); nel disegno guida accanto a ogni cerchio, 8 cm |
| turbine | `scripts/tecnici/tecnici.gd` (`_forme`) | sul fronte del basamento sotto ogni turbina (alto 30 cm), 28 cm; sotto la gialla 55 cm a sinistra del centro, lontano dal tubo di gomma che sale sul basamento |
| schema delle pompe | `scripts/tecnici/tecnici.gd` | sotto ogni pompa disegnata, nella fascia libera sotto i puntini, 22 cm |
| spia della piscina | `scripts/game/piscina_onde.gd` (`_forme_spia`) | sul muro a sinistra del lampeggiante, 20 cm: sole quando lampeggia giallo, foglia quando è verde |

Restano senza forma, come approvato: paratie e dischi del fiume, cancelli dell'inseguimento, lettore della tessera e porta stagna, la luce rosa di lei.

## Controlli

- `godot/tests/test_forme_colori.gd` (nella CI): spenta all'inizio e nessuna forma si vede; accesa, ogni elemento ha la forma giusta (45 in tutto), stesso colore stessa forma; ogni forma poggia su una superficie che prende; miscuglio e spia secondo l'enigma; spenta e riaccesa a partita in corso.
- Controllo di posizionamento: lo stato `forme_accese` e la prova g) (vedi `docs/tecnico/posizionamento/LEGGIMI.md`).
- Scatti dagli occhi: `godot/tests/collaudo/scatti_forme.gd` (modi `risalita`, `sala`, `tecnici`); quelli della consegna sono in `docs/proposte/forme_colori/`.
