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
- **acqua:** la tabella con le 12 masse più vicine in `water_manager.gd`: la zona ne aggiunge 5.
- **meccaniche / mani:** quando ci sarà il nuoto comune, `galleggio_show.gd` si toglie (muove il giocatore da fuori, un passo prima di `player.gd`).
- **jilly-mente:** `morte_show.gd` tiene fermo l'orologio di `DeathSequence` finché la scena dura (3,4 s, poi 1,1), poi la lascia andare: nero,
  palpebre, canto e ripartenza restano i suoi. Se arriva `morte_lei.gd` ci entra da lì.
- **bambini-squalo:** la sagoma del cubo in cabina oggi è un cilindro nero con una sfera; le quattro teste di mascotte in platea non ci sono.

## Prove
`tests/squadre/show-vasca/test_rete_show.gd` (tutti gli stati, più un acrobata che salta 10,3 m e nuota) e `test_show_vasca.gd` (giocatore vero: `salti
acqua acrobata soluzione note spettacolo argano attacco tappe`). Scatti: `tests/show/scatti_show.gd`. Fogli di fotogrammi delle scene giocate:
`tests/show/film_show.gd`.
