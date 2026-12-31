# Il mostro-squalo A con lo scheletro nuovo

Da qui nasce `godot/assets/models/mascotte/mostro_squalo_A2.glb`: lo stesso modello approvato (forma, pelle, denti), con 146 ossa, pesi nuovi (fino a 8 ossa
per vertice), la bocca che si apre e si protende e gli occhi che si rovesciano. A riposo la pelle è dov'era: in media 0,04 mm di scarto; 470 vertici su 48.688 si
spostano di 1-4 mm, dove il modello aveva fessure aperte fra un pezzo e l'altro, e la calotta scolpita degli occhi rientra di 6 mm dietro il bulbo vero. Niente
passaggi a mano: si rilancia e viene uguale. Il modello di partenza è `../gioco/mostro_squalo_A.glb`, che non si tocca; il rig vecchio (`../mostro_rig.py`)
resta dov'è.

## Come si lancia

```
cd assets_src/mascotte/squalo2
export SQUALO2_LAVORO=/cartella/temporanea          # roba intermedia (se manca: /tmp/squalo2)
PY=/home/user/tools/blender-venv/bin/python
$PY pesi.py                # taglia la bocca, aggiunge gengiva, cavità, lingua, denti, occhi; calcola i pesi (90 s, poi 8 s: i conti lunghi si ricordano)
$PY controlli.py           # i numeri: volume, sezioni, strappi, pesi, pezzi rigidi
$PY esporta.py --pose      # scrive il GLB del gioco e le labbra per la bava; con --pose anche un GLB di prova con le pose estreme
$PY controlli.py --glb     # rilegge il GLB con conti indipendenti e lo confronta
flock /home/user/tools/render.lock $PY foglio.py scatta 0,1,2 560 30      # gli scatti in Cycles, poche pose per volta (6-7 s a scatto)
$PY foglio.py monta foglio.jpg 560
```

Oppure tutto insieme: `bash tutto.sh` (con `bash tutto.sh foglio` rifà anche il foglio delle pose). Solo `foglio.py scatta` usa Blender; il resto è numpy.

Le animazioni (dopo `pesi.py`):

```
$PY risveglio.py --esporta   # la scena dell'inizio: scrive il GLB del gioco con l'animazione "risveglio", le labbra per la bava e i tempi (mostro_squalo_A2.json). 40 s
$PY vetrina.py --esporta     # venti secondi di squalo da fuori (cammina, annusa, morde, corre): modello e camera in $SQUALO2_LAVORO, non vanno nel gioco
```

Senza `--esporta` cuociono soltanto, in un file `.npz` per le prove.

## Che cosa c'è

| File | Che cosa fa |
|---|---|
| `ossa.py` | le giunture misurate sul modello, le ossa, i loro assi, i gruppi. Si lancia da solo per vedere l'elenco |
| `taglio.py`, `bocca.py` | il coltello (taglia lungo una linea senza spostare niente), i due tagli della bocca, gengiva che si stende, cavità, lingua, file di denti, occhi |
| `carne.py` | le texture della gengiva, della lingua e della cavità, disegnate coi conti; i bordi prendono i colori del modello |
| `ombra.py` | dove la luce che viene da dietro la testa non può arrivare (labbra, denti): va nel modello, UV2 della pelle |
| `voxel.py`, `armonici.py` | il corpo pieno a cubetti e i pesi armonici nel volume |
| `pesi.py` | i pesi: ossa grosse, dita, torsioni, ossa di aiuto, masse molli, muso, branchie, pezzi rigidi, sfumatura |
| `prestiti.json` | scritto da `pesi.py`: da quale carne si fanno portare branchie, gola, guance, scapole e masse molli |
| `posa.py` | la recitazione: dai comandi (bacino, mani, piedi, testa, bocca, protende, rovescia, branchie, respiro...) alle matrici di tutte le ossa |
| `pose.py` | le dieci pose estreme di prova |
| `controlli.py`, `esporta.py`, `foglio.py` | numeri, GLB, foglio delle pose |
| `anima.py` | gli strumenti per animare: piste di chiavi, molle, anticipi, mani e piedi piantati, voli, il corpo che porta la bocca dove serve, le masse molli |
| `risveglio.py` | la recitazione della scena dell'inizio e i tempi per `risveglio_squalo.gd` |
| `vetrina.py` | la camminata, il fiuto, i morsi e la corsa visti da fuori, con le inquadrature |

## Da sapere

- Coordinate del modello in Blender: x verso la sua sinistra (`L`), -y avanti, z in alto. Nel GLB: (x, z, -y).
- Le ossa vecchie ci sono tutte con lo stesso nome. `bocca` e `mento_punta` sono solo segnaposto (niente pelle).
- Le ossa di aiuto (`deltoide`, `gomito`, `polso`, `gluteo`, `ginocchio`, `caviglia`, `*_torce`) e quelle molli non si animano a mano: le calcola `posa.py`.
- La mano destra ha cinque dita, la sinistra tre con l'artiglio e un moncone; il piede sinistro cinque dita, il destro quattro e uno sperone. Così è il modello.
- **Importazione in Godot, quando ci saranno le animazioni**: `animation/fps=60` e l'ottimizzatore spento nel file `.import`, cioè
  `_subresources={"nodes": {"PATH:AnimationPlayer": {"optimizer/enabled": false}}}`. Con le impostazioni di fabbrica (30 fotogrammi, ottimizzatore acceso) le pose
  di prova arrivano sbagliate fino a 22 mm sulle ossa e 11 mm sulla pelle; così, 0,01 mm.
- **La bocca** (`Posa.bocca`, gradi): -24 chiusa del tutto (una riga sottile, il muso di uno squalo vero), -17 denti serrati (con `ringhio=1` si vedono tutti),
  0 com'è scolpita (il ghigno mezzo aperto), 60-62 spalancata. `protende` 0-1 la mascella di sopra, `rovescia` 0-1 gli occhi bianchi, `palpebre` 0-1.
- **I materiali nel gioco** li mette `godot/scripts/creature/materiali_squalo.gd` (`veste(squalo)`, poi `aggiorna(luce)` a ogni fotogramma): stesse texture, ma
  dentro la bocca e sulle labbra passa solo la luce che arriva da dove la bocca si apre. Con i materiali di serie una luce senza ombra dietro la testa accende di
  bianco la gengiva e la lingua. Nel modello, UV2 dice quanto è coperta la pelle (`ombra.py`) e, per i denti, dov'è il dente a riposo.
- **Le texture** che Godot estrae dal GLB vanno importate compresse (`compress/mode=2`, le normali con `compress/normal_map=1`): i file `.import` sono nel
  repository. Colore, normali e rugosità sono le stesse del modello di partenza: l'elenco `texture_comuni.json` le tiene in memoria una volta sola.
- Le mani a terra: `Posa.a_terra = {'L': (quota, quanto affonda)}` e ogni dito gira finché l'artiglio tocca il pavimento.
- La torsione del braccio regge fino a 90 gradi: oltre, la carne si strizza. Il gomito si guida col polo di `Posa.mano(gomito=...)`.

## Le animazioni

Tutte le curve sono scritte a mano in `risveglio.py` e `vetrina.py`: niente catture di movimento, niente roba di altri.

- **Si scrive poco e il resto viene da sé.** Si danno: dove sta il bacino, quando e dove poggiano mani e piedi, dove sta la bocca e dove guarda la testa, la faccia,
  il respiro. `Corpo.guarda` piega schiena e collo finché la bocca è al suo posto senza strappare gli arti da terra. Il peso va sull'arto che regge, ogni appoggio fa
  cedere spalle e bacino, e pancia, cosce, guance, pinne e coda arrivano dopo, con le molle (`dopo`), e sbattono contro i muri di `Scena.muri`. Si cuoce tutto a 60
  fotogrammi al secondo.
- **Gli appoggi non scivolano**: gli artigli e le dita dei piedi restano fermi al decimo di millimetro finché l'appoggio dura; quando la mano si stacca si alza prima il
  polso, poi le dita. Se deve slittare sul bagnato si dice (`slitta`), se deve girare attorno a qualcosa pure (`arco`).
- **La faccia.** La bocca chiusa di questo modello ha gli angoli in su: di fronte, col muso fra -15 (alto) e +35 gradi (basso), sembra un sorriso. Quindi: di fronte il
  muso sta alto (sotto i -18: è un broncio) o tutto giù (oltre 40: la bocca non si vede); di tre quarti la testa pende dalla parte dell'occhio che si vede, e da quella
  parte il labbro scende e scopre i denti di sotto (`Scena.labbro`, `storto`). La camera bassa aiuta. Non si ferma mai a bocca mezza aperta. A bocca chiusa `serio`
  (2,2) tira giù gli angoli, e `palpebre` attorno a 0,3 gli mette lo sguardo cattivo: con gli occhi tondi e gli angoli in su, di profilo, è simpatico.
- **Gambe piegate viste di fronte**: una coscia puntata verso la camera è una palla. `Scena.ginocchio` la fa andare in fuori (nel terzo lampo, la destra).
- **I tempi** (`mostro_squalo_A2.json`), in secondi e nello spazio del nodo della scena (x di lato, y in alto, z verso il giocatore):
  `lampi`, `luce`, `fiuti`, `apre`, `minaccia`, `morsi` (quando, quanto resta chiusa), `pausa`, `richiamo`, `arretra`, `ringhio`, `sbuffo`, `giro`, `esita`, `corsa`, `porta`;
  `passi` e `passi_db` (i colpi delle zampe e quanto forti: nel buio crescono); `colpi` (coda e mano contro i muri, le slittate: quando, dove, che suono, tono, dB);
  `spruzzi` (quando, dove, quanto); `bava` (quando i fili si staccano); `occhio` (quale osso guardare e fra quando e quando).
- **Il modello del gioco** porta solo le chiavi che servono (`esporta.py`: 0,04 mm e 0,02 gradi di scarto al più).
- **I filmati** si girano col motore: `godot/tests/video_risveglio.gd` (la scena, un'immagine per fotogramma), `suono_risveglio.gd` (la traccia dei suoni, al passo della
  scena) e `vetrina_squalo.gd` (la vetrina). Come si lanciano è scritto in testa a ognuno.
