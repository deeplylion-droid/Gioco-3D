# Consegna: acqua

## Dentro, acceso
- **I cinque stati** (`LinguaAcqua`): calma, c'è, arriva, specchio, esce. In tutte le `WaterBody`, a tutti i preset.
- **Onde vive**: le stesse che disegnano le caustiche; le creste lasciano passare più luce. Il pelo pende con la nave.
- **La luce di lei è nell'acqua** (volume rosa) e sui muri esce in vene. Intorno a lei l'acqua si vela.
- **Vasca d'arrivo, vasche dei bimbi, sala pompe** (`stile_3_scura`): verde trasparente. **Piscina** (`stile_2_torbida`): resta torbida, ma
  verde e senza le chiazze di sporco grigie.
- **Vene di luce chiara su muri e soffitti** intorno alle vasche (medio e alto). Da tarare: si vedono appena.
- Le 12 masse d'acqua più vicine; cubemap rifatta quando cambiano le luci (`WaterManager.rifai_riflessi`).
- `SchizzoTuffo`: gocce e corona che rifrangono, al posto di capsule grigie. Lo usa la fossa: lì non è ancora stato riguardato.

## Dentro, spento o da collegare
- `UscitaBagnata.attiva` (lenzuolo d'acqua, onde, gocciolio) e `DoppioAcqua.attivo` (il riflesso che la mostra prima): falsi di serie.
- `acqua_corrente.gdshader` con `acqua_canale.tres` e `acqua_bassa_veloce.tres`: ricette per tunnel e torre.
- `distanza_vetro` in `underwater_post` e `water_surface`: per il menu.

## Come si torna indietro
- `LinguaAcqua.attiva = false`; `onde_forza = 0` negli stili; `rimbalzo = 0`.
- Stili della 0.6.1: `godot/proposte/acqua/stile_3_scura_prima.tres` e `stile_2_torbida_prima.tres`.

## Scelte approvate toccate
- Piscina: «resta torbida com'è». È ancora torbida (il fondo non si vede oltre la riva), ma colore e sporco sono cambiati.
- Verdi delle vasche della sala: più chiari.

## Non misurato
Costo su scheda vera, memoria e disegni prima e dopo.
