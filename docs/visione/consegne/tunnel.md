# tunnel: il mare fuori, le scene di lei, il finale

## Cosa c'è (branch `lavoro/tunnel-mare`)
| Cosa | File | Indietro |
|---|---|---|
| Il mare fuori: cinque vetrate, scafo, raggi, alghe, neve, cose che affondano, riflessi e ombre dei lampi sul bagnato | `scripts/game/mare_fuori.gd`, `shaders/mare/` | `SalaSottomarino.vetrate = []` |
| La prima volta che non ti guarda, e la miccia | `scripts/game/scene_tunnel.gd` | `SceneTunnel.entrata_di_vetro = false` |
| Lei si mette in mezzo (fessura nella galleria a s 425) | `scene_tunnel.gd`, `scripts/game/occhio_mare.gd` | `SceneTunnel.occhio_abisso = false` |
| La partitura del finale | `scripts/game/partitura_finale.gd`, `shaders/finale/` | `SalaSottomarino.finale_050 = true`; una riga sola: `PartituraFinale.accese[&"ombra"] = false` |
| Clip `tunnel/nuota`, `in_mezzo`, `in_mezzo_apre`, `commiato`, `saluta_loro` | `tools/blender/medusa_tunnel.py` → `medusa_tunnel.res` | |
| F9: «L'abisso» e «Il portello»; checkpoint nuovi a s 400 (ordine 625) e s 535 (635) | `menu_prova.gd`, `assets/prova/` | `checkpoint_nuovi = []` |

## Firme per le altre squadre
- `OcchioMare.nuovo(46.0, 23.0)`, `.metti(centro, verso)`, `.apri(quanto, s)`, `.guarda(punto, s)`, `.stringi(pupilla, s)`, `.chiudi(s)`, `await .lampo(0.5)`, `.nel_mare`.
- `PartituraFinale.sostituisci(&"riga", Callable)`, segnale `riga(nome, secondi)`, gruppo `partitura_finale`, `luogo(di lato, dal portello, alto)`.
- `MedusaAffacciata.guarda(punto)` (Vector3.INF: torna a guardare il giocatore), `LeiTunnel.fuori(posa, clip)`, `.sposta_fuori(posa)`, `.clip(nome)`, `.quanta_luce(0..1)`.
- Negli shader del mare: `#include "res://shaders/mare/mare_comune.gdshaderinc"`; globale `lei_mare` (posizione e forza della sua luce fuori dal vetro).

## Le regole che tengo
- Dentro non si alza niente: la luce sta fuori dal vetro. La collisione del tunnel e la forma per i tentacoli sono quelle di prima.
- Il mare non ha pesci. L'occhio non ha suono. Lei non rompe mai un vetro.

## Il banco
`tools/scatto_sicuro.sh res://tests/squadre/tunnel/giro_mare.gd cartella=... viste=v1* stati=calma,lampo` (28 punti; `modo=ieri` per il confronto;
`scena=fuori|occhio tempi=...` per le scene). Il finale: `scatti_partitura.gd tempi=...`. Test: `test_scene_tunnel.gd`, `test_finale_partitura.gd`.
