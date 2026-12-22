# Pezzi staccati dentro i modelli generati

Il controllo è `tools/blender/controllo_isole.py`. L'ha chiesto il coordinatore il 18 dicembre, nella revisione dei difetti. Il lucchetto sospeso della grata era sfuggito al controllo di posizionamento, perché i dettagli erano fusi in una mesh sola.

Il controllo separa le isole di ogni mesh, cioè le parti connesse, dopo aver unito i vertici doppi dell'esportazione. Poi segnala ogni gruppo di isole che non tocca, entro 2 mm, né il corpo del modello né il pavimento né l'acqua.

## Come si lancia

```
flock /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/controllo_isole.py \
    --json /tmp/isole.json > /tmp/isole.log
```

- Il giro completo dura circa 4 minuti.
- Con dei file dopo il comando controlla solo quelli.
- Con `--elenco` stampa i modelli controllati.
- Con `--ambiente` tratta i file dati come un ambiente intero: serve per provare una copia vecchia.

Prova che il controllo vede il difetto: il raccordo di `d02b8987`, cioè prima di `5d1b5bdc`, dà i due lucchetti staccati di 48 e 50 mm, a (44.77, 10.05, 5.85) e (43.42, 8.25, -8.02). Quello di adesso non li dà.

## Cosa copre

- **55 modelli usciti da Blender coi nostri script:**
  - sala, torre, inseguimento;
  - ambienti tecnici: camera delle onde, raccordo, arredo della risalita, sala pompe, stanza delle pozze, corridoio del fiume;
  - ambienti interni: corridoio, spogliatoi, stanzino;
  - kit dei dettagli: tubi, cavi, lampade, cartelli, elettrico, catene e corde, detriti, organico;
  - angoli della sala, cilindri degli acquari, insegne e targhe di Jilly, Polaroid, guanto e mani, monumento dello spot.
- **Lasciati fuori:**
  - i GLB di Meshy: tutti gli oggetti col solo materiale `Material_0`, quindi infermeria, fiume lento, tessera, giocattoli, valvola, telai delle vasche;
  - personaggi e mostri;
  - proposte e scartati;
  - forme di collisione.
- **Ambienti interi:** tutte le isole di tutti gli oggetti si guardano insieme, così un dettaglio fuso in un oggetto può poggiare sul muro di un altro. I gruppi di file messi insieme sono questi:
  - sala;
  - torre;
  - inseguimento;
  - tecnici, con gli spostamenti di `scenes/tecnici/tecnici.tscn`.
- **Kit e arredi:** ogni oggetto, cioè ogni nodo radice, si guarda per conto suo.

## Come leggere l'elenco

L'elenco del 18 dicembre, su `2071c189`, è in `elenco_2071c189.txt`. Ha due parti:
- distacco sopra i 5 mm, o niente entro 50 cm;
- distacco fra 2 e 5 mm.

Le righe vanno dal più visibile: i pezzi più grandi e più staccati per primi. I pezzi uguali dello stesso oggetto, come le piastrelle di un bordo, stanno in una riga sola col numero davanti (`x2`). Il punto è in coordinate del modello, come in Godot. Per gli ambienti tecnici è già nella posizione della scena.

## Casi che possono essere voluti o falsi

Li decide il coordinatore caso per caso.

- **Il sostegno è fuori dal modello.** Per esempio un pezzo costruito in GDScript nella scena, o il pavimento di un altro file per le collezioni di oggetti. Lì il distacco è «>500 mm» o verso un vicino lontano. Sono da guardare nel gioco, non per forza difetti.
- **Decalcomanie sollevate apposta.** Pozzanghere a 3 mm dal pavimento, colature a 12 mm dal muro. Servono contro lo z-fighting.
- **Piastrelle coi giunti.** I bordi della piscina e dell'arrivo sono a 5 mm l'una dall'altra.
- **Le briciole di 1 o 2 triangoli si contano soltanto.**

## Nel gioco montato (passo A della revisione, 18 dicembre)

Le righe sopra i 5 mm si guardano nella zona come la costruisce il gioco, con le parti fatte in GDScript, le stanze della Risalita, i kit copiati da DettagliSala e le collisioni:

```
S=/tmp/isole; mkdir -p $S
/home/user/tools/blender-venv/bin/python tools/blender/controllo_isole.py --json $S/isole.json > $S/isole.log
for z in sala/torre/sala_torre sala_principale; do
  godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- \
      res://tests/strumenti/geometria_zona.gd res://scenes/$z.tscn $S/geo_$(basename $z)
done
/home/user/tools/blender-venv/bin/python tools/ci/isole_nel_gioco.py $S/isole.json $S/geo_sala_torre \
    $S/geo_sala_principale --uscita $S/esiti.json --rapporto docs/tecnico/isole/nel_gioco_<sha>.md
```

Ogni comando Godot o Blender passa da `flock /home/user/tools/render.lock`. La sala pesa circa 3 GB senza schermo, e l'analisi dura circa 15 minuti.

`geometria_zona.gd` scrive tutti i triangoli della zona in coordinate di mondo, insieme alle istanze dei modelli: file e trasformazione, anche per i pezzi dei kit, riconosciuti dalla Mesh. Mette anche le mesh nascoste, perché le stanze della Risalita restano nascoste col giocatore lontano.

`isole_nel_gioco.py` porta ogni pezzo nel mondo con ogni sua istanza e cerca un'altra mesh o collisione entro 2 mm. Non contano il pezzo stesso né le collisioni dello stesso modello. Gli esiti sono:
- STACCATO: in ogni istanza non c'è niente entro 2 mm;
- APPOGGIATO: il sostegno è fuori dal modello, quindi era un falso;
- NON SO: modello non usato nel gioco, pezzo che nel gioco non c'è, oppure istanze con esiti diversi.

L'elenco è diviso per proprietario e riporta la distanza dal checkpoint più vicino.

Con `--appoggiate tools/ci/isole_appoggiate.txt` scrive anche l'elenco degli appoggiati che legge la CI. Come dato si può passare anche l'`--uscita` di un giro prima, senza le zone: rifà solo il rapporto e l'elenco.

Le coppie ammesse col vicino (le righe di `isole_ammesse.txt` con 5 campi) valgono anche nel gioco. Nel modello della torre gli scivoli, i canali e le grate sono collisioni (`-col`), fuori dal controllo: il sostegno intagliato risulta lontano da tutto. Nel gioco si vede il vicino vero; se è fra quelli della riga ed è entro i suoi mm in ogni istanza, il pezzo va fra gli appoggiati con la riga come motivo.

Anche l'acqua è un appoggio: i nodi `acqua_…` e i segnaposto `…_acqua` della sala (la ciambella e le paperelle galleggiano su `sala_vasca_centrale_acqua`). Regge solo chi galleggia: un gruppo con l'acqua è a posto se il fondo degli altri suoi pezzi sta al pelo dell'acqua (entro 2 mm) o sotto. Una cosa che tocca l'acqua solo di lato o da sopra, col fondo più in alto, resta segnalata; una cosa vicina all'acqua ma a più di 2 mm non è nemmeno nel gruppo.

Sull'unione `lavoro/revisione-0601` (18 dicembre) il passo A dà 0 staccati e 0 «non so», con 103 appoggiati: `nel_gioco_revisione_0601.md`.

## Il gioco dell'intaglio della torre: 4 mm, ammessi (decisione del 18 dicembre)

Pedane, sostegni, grigliati e travi della torre sono intagliati attorno agli scivoli con un booleano: lo scivolo gonfiato di `GIOCO_INTAGLIO` = 4 mm (`tools/blender/torre_a.py`). I collari dei tubi hanno 5 mm di gioco. Restano 3-4 mm fra scivolo e sostegno, ammessi in `tools/ci/isole_ammesse.txt` solo per quelle coppie: 4,5 mm per l'intaglio, 5,5 mm per i collari. Un sostegno a 6 mm o più non è ammesso e si corregge.

Sull'unione del 18 dicembre c'erano sostegni a 6,3-6,7 mm. Il tubo pieno che intaglia travi e sostegni (il vuoto dentro i tubi chiusi) era il cerchio circoscritto più il gioco, e attorno ai tubi da 18 lati sporgeva fino a 6,7 mm. Ora arriva solo alla parete, 1 mm dentro i lati del tubo vero: il fuori lo dà lo scivolo gonfiato. Gli anelli dei tiranti sulle colonne avevano 12 lati contro i 16 della colonna, ed entravano 1 cm nella colonna; ora hanno 16 lati e stanno a 0,5 mm.

Restavano poi 8 piastre di circa 30 cm a 3-4 mm dalla grata: erano le culle dei tubi chiusi sulle pedane, messe dove il fondo del tubo era già dentro la pedana, quindi nel buco intagliato della grata. Lì la culla non si fa più. Regola del coordinatore (18 dicembre): un avanzo del taglio sotto i 5 cm si toglie, un tratto vero di sostegno fra scivolo e grata si allunga fino a entrare 1 mm nella grata; niente righe ammesse per questi casi.
Il tirante al muro sopra i gradini della bocca finiva sul braccetto senza toccarlo (2,4 mm): ora ha un manicotto sul capo, attorno al braccetto.

Non si stringe, provato il 18 dicembre: con l'intaglio a -1 mm il posizionamento vede 41 compenetrazioni nuove degli scivoli, a 0,5 mm ne vede 11, coi collari a 0,5 mm ne vede 3. La prova f), «scivoli che entrano in pedane, travi o sostegni», misura il tratto di spigolo nel pieno, e sotto i 4 mm uno spigolo che striscia conta per centimetri.

## Il controllo della CI (tools/ci/controllo_isole.py)

Fa lo stesso lavoro dello strumento con Blender, senza Blender (numpy e scipy), un'unità per processore. Le unità con l'impronta in `tools/ci/isole_impronte.json` (i byte dei file, gli spostamenti e il codice del controllo) non si rifanno. Senza la tabella dura circa 9 minuti su 4 processori; con la tabella, solo il tempo dei modelli cambiati. Dopo un cambio dei modelli si aggiorna la tabella:

```
python3 tools/ci/controllo_isole.py --aggiorna_impronte
```

Con `--da_capo` ignora la tabella.

Dove i due strumenti danno risultati diversi ha ragione questo. Esempio, verificato il 18 dicembre: 105 bulloni delle travi della sala stanno a 1,0 mm sotto la trave. Lo strumento con Blender li dava a 3,5 mm: find_nearest di mathutils sbaglia sui triangoli lunghi e sottili della trave (40 m per 26 cm). Il calcolo punto-triangolo diretto, fatto su tutti i triangoli, dà 1,0 mm.
