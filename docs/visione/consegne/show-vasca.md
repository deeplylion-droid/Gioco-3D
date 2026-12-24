# Consegna: la vasca dello show (squadra show-vasca)

Documento di partenza: `docs/visione/reparti/show_vasca.md`. Zona intera, costruita da codice.

## Dove sta e come si apre
- `godot/scenes/show/vasca_show.tscn` (`VascaShow`), nel mondo a (−48; 0; −5), senza girarla. Confermato con `sonda_spazi.gd`.
- Da sola: `godot/scenes/show/livello_show.tscn`, partenza F9 «Vasca dello show».
- Ingresso: varco di 1,2 m in cima alla tribuna, mondo (−48; 2,6; 21,4). Uscita: fondo sud della galleria, mondo (−37,2; −3,2; 4).
- Interruttori su `VascaShow`: `attiva`, `spettacolo`, `con_spina`. `finito` quando la botola si apre.

## I pezzi
| File (`godot/scripts/show/`) | Che cosa fa |
|---|---|
| `rete_show.gd` | la regola senza nodi: rete dell'acqua, sigla, dove sta lei |
| `vasca_show.gd` | mette insieme la zona, tappe e checkpoint, la luce di `AcquaDiLei` |
| `regia_show.gd` | le scene: spettacolo, argano, spina, ultima nota, applauso, galleria, aiuti |
| `lei_show.gd` | il corpo di lei che segue la luce |
| `luci_show.gd` | seguipersona, fari, ribalta, sipario d'acqua |
| `morte_show.gd` | la morte in scena |
| `galleggio_show.gd` | stare a galla e risalire, senza toccare `player.gd` |
| `struttura_show.gd`, `arredo_show.gd`, `pubblico_cartone.gd`, `gommone_show.gd`, `cassa_show.gd`, `grata_show.gd`, `argano_show.gd`, `campane_show.gd`, `suoni_show.gd` | il resto |

## Che cosa è cambiato rispetto al documento, e perché
1. **Con la grata chiusa lei si porta il gommone in braccio fino alle sbarre.** Con la regola scritta il gommone 3 tornava libero e chi correva
   passava senza il disco (trovato dalla prova di tutti gli stati).
2. **A C si prende l'ultimo gommone per ballare e se lo tiene.** Prima C si poteva usare al posto di B. Il pozzo serve solo per l'ultima nota.
3. **Il gommone 3 è alla deriva finché lei non se lo prende.** Se no durante la scena dell'argano si arrivava al palco in quattro secondi.
4. Chi dall'ultimo gommone torna sull'isola ritrova la luce: senza, le casse spente facevano un vicolo cieco.
5. Lo spettacolo comincia più vicino alla tribuna: dalle file alte lei era troppo piccola.

## Prove
`tests/show/test_rete_show.gd` (tutti gli stati, senza grafica) e `tests/show/test_show_vasca.gd` (giocatore vero: `salti acqua soluzione note
spettacolo argano attacco tappe`). Scatti: `tests/show/scatti_show.gd`.
