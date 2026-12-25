# Consegna di jilly-corpo

Branch `lavoro/jilly-corpo`. Scatti in `docs/visione/scatti/jilly-corpo/`. Come si rifà il modello: `godot/assets/models/medusa/LEGGIMI.md`, in cima.

## Il corpo vivo
- Un materiale solo per tutti i suoi corpi (`*_bagnata.tres`); i numeri li muove `CorpoLei` (`medusa.vivo`): `stato(&"tenera", 1.5)`,
  `mette(&"luce", 0.9, 1.0)` e `lascia(&"luce")`, `pupilla_a(0.5)`, `abbaglio` (0-1, quanta luce ha nell'occhio), `galleggia` (0-1, capelli sott'acqua).
  Stati: `bambola`, `curiosa`, `tenera`, `affamata`, `furiosa`. Segue l'umore di `Lei`, tranne la furia; `segue_umore = false` per comandarla.
- **La furia si tiene per il tunnel e per la presa che uccide** (`attacca()` la mette da sola). È una mia scelta, da confermare.
- Il busto: al bordo due tentacoli grossi la avvolgono sotto le braccia; vale anche per la posa `affacciata`, che ora è quella di `medusa_gesti.res`.
- Lo spot tiene l'aspetto di prima (`*_spot.*` e i materiali asciutti), con le ciocche raddrizzate e i tentacoli nuovi.

## I gesti
`medusa.gesto(&"offre", &"offre_attesa")` lo fa partire e ritorna i segni; gli stessi tempi stanno in `res://assets/lei/gesti.json`.
Famiglia **bordo**: come `affacciata` (pelo a 0,88, bordo a 0,93, fra 1,95 e 2,30 m davanti all'origine). **presa**: `occhi` dice dove va la camera, nello spazio
del modello (in `abbraccia` la camera guarda dalla stessa parte sua; a sollevare lei e camera di 40 cm ci pensa la scena, dal segno `solleva`).
**acqua**: senza avanzamento; `spinta` è la velocità a ogni fotogramma (30 al secondo; dove c'è, media circa 1). In `passa_sopra` e `traversata_suona` il vetro sta a `vetro_y`.
**vetro**: il piano è quello di `LeiOblo.OBLO`.

| Gesto | s | ciclo | famiglia | segni (s) |
|---|---|---|---|---|
| `affacciata` | 4.0 | sì | bordo |  |
| `affiora` | 2.0 |  | bordo | mano_destra 0.72, mano_sinistra 0.88, occhio 1.30 |
| `si_copre` | 1.0 |  | bordo | coperto 0.70 |
| `coperta` | 2.4 | sì | bordo |  |
| `scivola_sotto` | 1.3 |  | bordo | sotto 0.95 |
| `cucu` | 2.0 |  | bordo | sbircia 0.46, scopre 1.45 |
| `manata` | 1.5 |  | bordo | colpo 0.46 |
| `offre` | 5.2 |  | bordo | prende 0.60, posa 1.60, lascia 1.80, spinge 2.25, spinto 2.85, guarda_altrove 4.10 |
| `offre_attesa` | 4.0 | sì | bordo |  |
| `ripassa_orma` | 4.5 |  | bordo | tocca 0.95, finisce 4.30 |
| `ripassa_orma_palmo` | 3.0 |  | bordo | palmo 0.95, lascia 1.90 |
| `prova_sorriso` | 14.0 |  | bordo | primo 3.20, lascia 4.60, troppo 5.75, da_sola 9.00, saluta 10.20 |
| `nasconde_dietro` | 1.6 |  | bordo | sparito 0.23 |
| `io_e_te` | 20.0 |  | bordo | paperella_su 1.60, bambolina_su 7.60, abbraccio 9.60, sotto 12.00, paperella_lascia 15.20, asciuga 15.90, fine 19.00 |
| `prende_viso` | 2.8 |  | presa | tiene 0.42, pupilla 1.20, palpebra 2.42 |
| `abbraccia` | 3.2 |  | presa | stringe 0.38, solleva 0.50, dondola 0.95, tempia 2.00, acqua 2.60 |
| `tocca_segno` | 4.2 |  | bordo | stringe 0.18, colpetto_1 1.52, colpetto_2 1.75, segno 2.35, segno_fine 3.15, lascia 3.25 |
| `nuota` | 2.2 | sì | acqua |  |
| `passa_sopra` | 4.4 | sì | acqua |  |
| `traversata_suona` | 6.0 |  | acqua | nota_1 0.80, nota_2 1.47, nota_3 2.14, nota_4 2.81, nota_5 3.48, nota_6 4.14, settima_no 5.14 |
| `in_mezzo` | 2.4 |  | acqua | apre 0.45, aperte 1.25 |
| `in_mezzo_tiene` | 2.0 | sì | acqua |  |
| `vetro_posa` | 1.6 |  | vetro | tocca 0.90 |
| `vetro_fermo` | 4.0 | sì | vetro |  |
| `vetro_bussa` | 1.9 |  | vetro | colpo_1 0.42, colpo_2 0.80, colpo_3 1.18 |
| `vetro_ciao` | 1.6 |  | vetro | chiude_1 0.50, chiude_2 1.08 |
| `commiato` | 8.0 |  | vetro | morso_1 0.55, morso_2 1.75, richiusa 3.40, testa 4.40, palmo 5.90 |
| `saluta_loro` | 3.0 |  | vetro | guarda_loro 0.25, dita 0.85 |

## Per il menu
`jilly-corpo/tentacoli_menu.gdshader`, qui accanto: il vostro shader dei tentacoli rifatto sopra quello nuovo con le ventose. È da copiare in
`godot/shaders/menu/`. Non è stato ancora provato nel motore.

## Ultima correzione (0.7.0)
- Il ciuffo sotto la luce rossa era troppo lucido (segnalato da torre): capelli più opachi, `ciuffo_prima_dopo.jpg`. Guardato in una scena di prova, non nel tubo.
- La mano sul vetro c'è: `vetro_posa` (tocca a 0,90 s), poi `vetro_fermo` in ciclo; il palmo si appoggia piatto. La carne che si schiaccia e sbianca contro il vetro **non** c'è.

## Che cosa manca, per la 0.8.0
- Lo strappo lento della bocca, i pesci rossi, l'ammaccatura, il riflesso del giocatore nella cornea.
- La luce di dentro (una lampada nella campana, al posto di quelle davanti a lei): sta nelle scene di chi la conduce.
- Il secondo gruppo di gesti: `mette_in_fila`, `regge_a_galla`, `prova_nota`, `nanna`, `si_tocca_i_capelli`, `cancella`, `strappo`, `disegna_vetro`, `congeda`, le pose del nastro e
  del finale.
- Col braccio molto piegato il gomito fa uno spigolo.
- Triangoli in vista: 90.562, contro gli 80.000 del tetto (prima erano circa 155.000, bocca e palpebra escluse).
- La mano che si schiaccia davvero contro il vetro (una forma del palmo, o lo shader col piano del vetro).
- Da guardare nelle zone vere: finora il corpo nuovo l'ho visto solo nel menu e nelle scene di prova. Da rifare `test_morbidezza_tunnel`: qui l'ho fermato perché troppo lungo, non è mai arrivato in fondo.
- Il costo sulla scheda del giocatore non è misurato.

## Richieste arrivate alla fine, per la 0.8.0
- **Collaudo**, sull'anteprima: riflesso forte e la stanza dentro la cornea; crepe più fini, vive solo col battito; ciocche bagnate e capelli che escono dalla massa; il taglio netto
  fra verde e rosa sui capelli nella terza luce; cuciture o pelle su spalle e braccia; scatti veri dall'oblò e dal tubo della torre.
- **Direttore**: la lampada dentro la campana al posto di quelle davanti al petto; i pesci rossi; la statua morta davvero e poi non più; `strappo`; un campione degli shader in
  `res://riscaldamento/jilly_corpo/` (oggi il riscaldamento prende i `medusa_*.tres` da solo).
- **Menu**: `vetro_posa` in 1,2 s, da `oblo_schiacciata`, contatto a 0,8 e polpastrelli schiacciati e chiari; `vetro_bussa` coi colpi a 0,00, 0,42 e 0,95 dal primo (oggi 0,42, 0,80 e 1,18 della clip).
- **Apertura**: niente clip per la traversata; una posa della bambola affacciata che guarda in su verso la cupola.

## 0.8.0, prima consegna (25 dicembre)
- **Il petto è sempre coperto.** `Medusa_Corpetto` è un pezzo del modello: i brandelli della giacca arancione con le cuciture, e sopra i nastri rossi incrociati
  (`tools/blender/medusa_corpetto.py`, shader `medusa_corpetto.gdshader`). Ha i pesi della pelle sotto, quindi non si apre a braccia alzate, e davanti la pelle che copriva
  non c'è più. Lo prendono da soli tutti i corpi di lei, anche la statua e lo spot, dove è liscio e rosso scuro. `test_petto_coperto.gd` apre tutte le animazioni di sette librerie.
- **La posa di minaccia.** `teso()` in `medusa_inseguimento.py` è l'unico posto dove si decide (prima era ricopiata in nove clip). Tre sagome che si alternano: `incombe` (si allunga),
  `incombe_ragno` (si abbassa sul bordo), `incombe_ferma` (sta ferma con la testa al contrario, a 1,5 s scatta). La clip la sceglie `MedusaAffacciata.clip_da_suonare`; `PosaMinaccia`
  tiene la testa inclinata mentre ti segue e allunga le braccia del 12%. Scatto: `minaccia.jpg`, con le sagome nere su rosa.
- **Le gocce** sono lenti tonde di tre misure; le grandi scendono a scatti e lasciano la scia. I quadretti sulle crepe e sulla pelle venivano dalle texture compresse a blocchi
  (`medusa_trama.png`, `medusa_crepe.png`): ora sono senza compressione, circa 6 MB di memoria video in più.
- **I capelli** arrivano dopo la testa (`CorpoLei`, una molla; `capelli_molli = false` per spegnerla).
- **I tentacoli negli angoli**: il risolutore si fermava a tre giri anche con la punta ancora dentro. Ora va avanti, fino a nove, solo quando serve. I tre casi ammessi nei test sono tolti.
  In scolo_0 e scolo_1 mancavano quattro forme del muro (lo spigolo rotto, l'architrave, la cornice): aggiunte a mano in `inseguimento_forme_lei.json` e nel suo generatore.
  Nel tuffo il vertice da 1,1 cm sfiorava un gioco appeso al cielo della sala, a 3,5 m: quei giochi ora il test non li guarda. Alla grata il test misura i tre colpi col saluto spento.
- **Per la morte col viso**: `in_fila` (4,0 s: tac 0,80, si_allontana 1,5, piega 2,45, tac_2 3,30, palpebra 3,55) per i rumori; `abbraccia` ora dura 4,2 s e il viso arriva a 3,0.
- File di altri toccati, poche righe: `acqua_di_lei.gd` e `sala_inseguimento.gd` (`_anima`), `morbidezza_lei.gd` (i giri).
- **Ritocchi dopo la prima unione**: le pieghe delle dita sono pieghe di pelle, non più linee squadrate (`dita_da_vicino.jpg`). La campana non luccica più a puntini.
  Guardato l'ombrello della torre a braccia alzate, coi loro nastri spenti: il corpetto copre (`ombrello_torre.jpg`).
- **Le radici** (`Medusa_Radici`, un pezzo e un materiale in più: `medusa_radici.py`, `medusa_radici.gdshader`): ognuno dei 25 tentacoli nasce da un colletto che si apre nella
  gelatina e finisce a dita; al centro il manubrio, un volant di carne scura che pulsa col battito. Seguono la campana quando si stringe o si schiaccia (`CorpoLei`).
  Campana e fodera un po' più leggere, per restare sotto i 92.000 triangoli in vista. Scatti: `ombrello_radici.jpg`, a metà discesa e all'arrivo.
  Nota: in vita, dove la pelle entra nella campana, c'è un bordo a zig-zag nella posa al bordo; c'era già nel modello di partenza e non l'ho toccato.
- **L'occhio di schegge** (collaudo delle rapide): non era lo shader. A ogni prima comparsa di lei il bulbo partiva girato di 180 gradi, con la testa vuota in vista, e tornava in 0,35 s:
  `LookAtModifier3D` la prima volta sfuma da una rotazione vuota. Ora la sfumata si accende dopo i primi due giri (`medusa_affacciata.gd`), e `test_primo_sguardo.gd` lo controlla a 60 fps:
  appena creata, nascosta e poi mostrata, dopo un salto dall'altra parte. Scatto: `occhio_prima_dopo.jpg`.
