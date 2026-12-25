# Riscaldamento: mai uno scatto al primo uso

La prima volta che si disegna un materiale nuovo la scheda si ferma a compilarlo. Quello che sta qui si disegna una volta,
fuori vista, dietro la schermata di caricamento:

- `riscaldamento/<squadra>/*.tres`: un materiale. Basta per muri, oggetti, acqua ferma.
- `riscaldamento/<squadra>/*.tscn`: una scena `Node3D` piccola, un metro circa attorno all'origine, per quello che non è una mesh semplice:
  particelle (`emitting` acceso), `MultiMesh` coi colori, mesh con lo scheletro, `FogVolume`, `Decal`. Senza script pesanti e senza suoni.

Serve per tutto quello che **compare a gioco avviato** e per ogni **materiale fatto da codice**. Senza texture, o con texture piccole: conta lo
shader, non l'immagine. I materiali che stanno già in una scena caricata con la zona non servono.

I campioni li fa uno strumento (shader, materiali o scene intere, senza texture):

`godot --headless --path godot --script res://tests/run.gd -- res://tests/aggiorna_campioni.gd <squadra> res://...`

Il controllo in CI è `tests/squadre/tecnica/test_mai_uno_scatto.gd`: trova da solo quello che manca e scrive il comando da lanciare.
