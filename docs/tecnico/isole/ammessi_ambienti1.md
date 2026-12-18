# Isole ammesse nei modelli di ambienti-1

Pezzi che il controllo delle isole (`tools/blender/controllo_isole.py`) trova staccati, ma che sono staccati
apposta. Revisione del 18 dicembre (elenco di ambienti-2, `nel_gioco_2071c189.md`, tabella «ambienti-1»).

| modello | oggetto | distacco | perché resta così |
|---|---|---|---|
| `ambiente/sala/sala_architettura.glb` | `sala_colature` (3 pezzi, sotto gli oblò e sui muri bassi) | 12 mm | Sono decal: piani trasparenti con le colature di ruggine e calcare, staccati di 1 cm dal muro apposta perché non sfarfallino contro di lui (z-fighting). Non sono oggetti appesi: sul muro si vede solo la macchia. Generati da `colature()` in `tools/blender/ambiente_sala.py`. |
