# tunnel: il mare fuori, le scene di lei, il finale

## Cosa c'è (branch `lavoro/tunnel-mare`)
| Cosa | File | Indietro |
|---|---|---|
| Il mare fuori: cinque vetrate, scafo, raggi, alghe, neve, cose che affondano, riflessi e ombre dei lampi sul bagnato | `scripts/game/mare_fuori.gd`, `shaders/mare/` | `SalaSottomarino.vetrate = []` |
| La prima volta che non ti guarda, e la miccia | `scripts/game/scene_tunnel.gd` | `SceneTunnel.entrata_di_vetro = false` |
| Lei si mette in mezzo (fessura nella galleria a s 425) | `scene_tunnel.gd`, `scripts/game/occhio_mare.gd` | `SceneTunnel.occhio_abisso = false` |
| **La stazione** (0.8.0), al posto della prima galleria bassa: campana di vetro, grata, 28 barchette (una per anno, `NottiVere.anni()`) e l'arancione nella vasca, quadro dell'appello (`QuadroAppello` di bambini-squalo; il mio con `quadro_mio = true`), disegno sul vetro, porta stagna, paratia nel canale | `scripts/game/stazione_tunnel.gd`, `shaders/mare/alghe_vetro.gdshader`, `assets_src/scarabocchi/stazione.py` | `StazioneTunnel.attiva = false` |
| **La volta che ti supera e ti aspetta davanti** (una a partita, dove la strada è libera e la si vede) e **la seconda fuga senza canto**: l'avviso della carica sono le mani che tacciono e le lampade che si spengono fino a te | `scripts/game/mosse_tunnel.gd` | `MosseTunnel.attive = false`, `MosseTunnel.senza_canto = false` |
| Le lampade che muoiono al passaggio di lei | `sala_sottomarino.gd` | `SalaSottomarino.lampade_muoiono = false` |
| La partitura del finale | `scripts/game/partitura_finale.gd`, `shaders/finale/` | `SalaSottomarino.finale_050 = true`; una riga sola: `PartituraFinale.accese[&"ombra"] = false` |
| Clip `tunnel/nuota`, `in_mezzo`, `in_mezzo_apre`, `commiato`, `saluta_loro` | `tools/blender/medusa_tunnel.py` → `medusa_tunnel.res` | |
| F9: «La stazione», «L'abisso» e «Il portello»; checkpoint nuovi a s 211 (613, dentro la stazione), 224 (616), 400 (625) e 535 (635) | `menu_prova.gd`, `assets/prova/` | `checkpoint_nuovi = []` |

## Nella 0.7.0 e nella 0.8.0
- **Accesi:** le vetrate e il mare, l'abisso, il portello coi tre giri, il commiato, lo specchio; poi `FinaleCulla.parti()` (racconto).
- **Accesi nella 0.8.0:** la stazione, `SceneTunnel.entrata_di_vetro`, l'àncora e il mare che entra (`MareEntra`, a s 498-501), le lampade che muoiono al passaggio di lei (`SalaSottomarino.lampade_muoiono`), le mani sul volantino e il corpo nello specchio (mani).
- **Prima erano spenti:** `MareEntra.ancora_c_e` e `MareEntra.mare_entra` (scritti, mai visti né provati).
- La stanza che avevo fatto io resta dietro `PartituraFinale.stanza_mia` (scartata: la fa racconto).
- `test_finale_tunnel` e `test_finale_gioco` provano il finale del 15 novembre (`finale_050 = true`); quello nuovo sta in `test_finale_partitura` e `test_finale_culla`.

## Da fare per la 0.8.0
- **I 4,5 m/s, risolti.** In curva la posizione proiettata sulla strada (una spezzata di 2 m) si ferma sugli spigoli e poi salta; il taglio a 12 m/s per fotogramma buttava via i salti, e chi correva a 5,8 m/s ne segnava 4,5. Ora i salti contano interi. `test_tunnel_carica` è tornato a 25 s.
- Stazione, dal disegno di `tunnel_finale.md` (5) mancano: le tre bocchette da aspirare, il periscopio, il cubo a secco sulla panca, «ripeti il ritmo», il cerchio nell'acqua. Il volantino della grata è automatico (cala da sola).
- Acqua: `acqua_canale.tres` nel canale (`segue_uv`, `uv_metri` = (larghezza, 5)), `miccia` in metri al posto della mia striscia, `acqua_onde()` per far coincidere i riflessi.
- Meccaniche: `LanternaViva.almeno(3.0)` quando si chiude il portello. Post-camera: il tremito ai morsi con `RegiaCamera.colpo`, `bordi_max = 0`.
- `test_sottomarino_gioco` e `test_effetti_inseguimento`, fuori dalla CI, sono ancora da guardare.

## Firme per le altre squadre
- `StazioneTunnel`: segnali `chiusa_dentro`, `appello`, `disegno_finito`, `cancellato`; `fase`; `SILENZIO` (50 s fra la grata e lei). Durante il silenzio l'audio è nel quadro «stazione»: niente suoni.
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
