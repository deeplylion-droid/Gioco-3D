# Bilanci delle zone

`tests/squadre/tecnica/test_conti.gd` conta quanto pesa ogni zona e la confronta con la 0.6.1 (`docs/tecnico/conti_0601.json`). Senza un file qui il
tetto di ogni voce è la 0.6.1 più il 25%. Per un tetto diverso, deciso col coordinatore: `<zona>.json` con `tetti` (le voci: `triangoli`, `disegni`,
`particelle`, `luci`, `ombre`, `luci_nel_rimbalzo`, `texture_mb`, `rimbalzo_mb`, `shader`) e `perche`. Sono i conti di tutta la zona accesa, non di
quello che si vede da un punto.
