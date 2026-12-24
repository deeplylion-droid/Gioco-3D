# post-camera: finitura, lente, camera

## Le firme (definitive dal 24 dicembre)
Tutte statiche: si chiamano da ovunque, senza cercare nodi; senza schermo non fanno niente. La spiegazione completa sta in
testa a ogni file. Nessuno mette più un `CanvasLayer` a schermo intero, né scrive su `player.camera`.

| Serve | Si chiama | File |
|---|---|---|
| Il colore della zona | `LutViva.grado(&"tunnel", 2.5)`, o la meta `&"grado"` sull'Environment, o una `ZonaRegista` con lo stesso id | `addons/grafica/lente/lut_viva.gd`, `gradi.json` |
| Il corridoio che si torce | `Lente.torsione(gradi, metri: Vector2, fuga := Vector2(0.5, 0.5))` | `addons/grafica/lente/lente.gd` |
| Vetro appannato | `Lente.condensa(quanto, da := Vector2.DOWN, secondi := 0.5, luce := Color.BLACK)` | |
| Palpebre | `Lente.palpebre(chiuse, secondi := 0.3)` | |
| Garza, pollice | `Lente.copri(maschera, quanto := 1.0, secondi := 0.4, dove := Rect2(0, 0, 1, 1))` | |
| L'occhio a metà nell'acqua | `Lente.pelo(quota, asciutto := Vector2.UP, secondi := 0.0, tinta)`, `Lente.pelo_via(secondi)` | |
| Resta negli occhi | `Lente.retina(forza := 1.0)` (prima `Regista.chiedi(&"retina")`) | |
| Lo schermo libero? Via tutto | `Lente.quanto(&"condensa")`, `Lente.azzera(secondi)` | |
| Il faro negli occhi | `Pupilla.abbaglia(dove: Vector3, forza)`, ogni fotogramma; forza 0 la toglie | `scripts/player/pupilla.gd` |
| Dopo un lampo | `Pupilla.ferisci(ev)`. RegiaLuce moltiplica l'esposizione per `Pupilla.fattore()` | |
| Acqua in faccia | `GocceOcchi.bagna(quante, grandi := 1.0)` | `addons/grafica/lente/gocce_occhi.gd` |
| Un colpo alla testa | `RegiaCamera.colpo(verso: Vector3, gradi, cm)`, verso nello spazio della camera | `scripts/player/regia_camera.gd` |
| Campo visivo in più | `RegiaCamera.campo(&"nome", gradi, secondi := 0.8)`; 0 gradi lo toglie | |
| Una scena prende la camera | `RegiaCamera.scena(&"nome", posa: Transform3D, campo := 0.0, secondi := 0.0)`, poi `lascia(&"nome", secondi)` | |
| Il fuoco, solo nelle scene | `RegiaCamera.fuoco(distanza, forza := 1.0, secondi := 0.3)`, `fuoco_via(secondi)` | |
| L'onda grande, la fotografia | `RegiaCamera.onda(gradi, secondi)`, `RegiaCamera.ferma(secondi)` | |
| Il fiato (meccaniche) | `Percezione.fiato(0..1)`, `Percezione.espira()` | `scripts/player/percezione.gd` |
| Le gocce in un copione | `Percezione.trattieni(1.0)`, `chiama(punto, tiro)`, `libera()`. Solo se lì c'è davvero lei | |

**I livelli a schermo:** 45 Lente · 46 gocce · 60 HUD · 80-95 scene che coprono tutto · 100 e oltre menu.
**Al massimo due effetti insieme:** il terzo si spegne da solo e torna quando c'è posto (`Lente.ORDINE`).
**Provati:** `tests/test_lut_neutra.gd` e `tests/test_finitura.gd` (in CI).

## Come si torna indietro
- Colori: Opzioni, «Color grading», voce «Notte fredda».
- Lente: `Lente.accesa = false` rimette `post_processing.gdshader` a livello 50.
- Percezione: `Percezione.accesa = false`. Gocce: opzione «Gocce sugli occhi».
- Sfocatura lontana: Opzioni, «Profondità di campo», voce «Sempre».

## File comuni toccati
`project.godot` (soglia dell'SMAA a 0,02) · `lingue/testi.csv` (sei righe) · `scenes/ui/hud.tscn` (livello 60) ·
`addons/grafica/menu_opzioni.gd` (due voci) · `addons/grafica/nebbia_viola/nebbia_viola.gd` (il colore viola passa nella LUT) ·
`.github/workflows/build.yml` (due passi).
