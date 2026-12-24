# jilly-mente: decisioni e consegne

Branch `lavoro/jilly-mente`. Quello che è cambiato, come si spegne, che cosa manca.

| Pezzo | File | Come si torna indietro |
|---|---|---|
| L'acqua non mente (7) | `acqua_di_lei.gd` (`Bagliore`, `fai_brillare`) | `AcquaDiLei.acqua_brilla = false` |
| La mente e l'API (2) | `cervello_lei.gd`, `mente_lei.gd` (autoload `Lei`), `assets/lei/*.json` | `Lei.guida[zona] = false`; `Lei.attiva = false` |
| Il banco (9) | `tests/test_mente_lei.gd`, `user://diario_lei.csv` | |
| Il faro (1) | `luce_occhio.gd`, `assets/lei/iride_faro.png` | `LuceOcchio.faro = false` |
| Fuori bambola, dentro viva (3) | `pausa_bambola.gd`, `volto_lei.gd` | `MedusaAffacciata.bambola = 0` |
| Ti cerca (4) | `ti_cerca.gd`, `lei_sala_al_buio.gd`, il regalo in `lei_sbuca.gd` | `TiCerca.gioco = false`, `LeiSbuca.fa_regali = false` |
| Quando crede di essere sola (sez. 4) | `scena_sola.gd`, `assets/lei/scene_sole.json` | `Lei.cervello.scene_sole = false` |
| Le prese (5) | `ui/morte_lei.gd`, `death_sequence.gd` | `MorteLei.prese_nuove = false` |
| I ricordi (6) | `stato_lei.gd` | `ricordi_accesi[&"nome"] = false` |

`TiCerca` e `MorteLei` sono accesi nel gioco e spenti nei test e negli scatti, come il Regista: chi li vuole li accende.

## Per chi costruisce le zone

Le istruzioni sono in testa a `scripts/creature/mente_lei.gd`. In breve: `Lei.specchio(id, zona, acqua, marker, vicini, ripari)`
per ogni uscita, poi `Lei.guida[zona] = true`. Senza un riparo raggiungibile a passo normale nei 3,5 s dell'avviso lei non viene.
