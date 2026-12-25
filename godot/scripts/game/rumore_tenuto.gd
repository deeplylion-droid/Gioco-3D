class_name RumoreTenuto
extends RefCounted
## Le texture di rumore senza cucitura, uguali a quelle di NoiseTexture2D, ma calcolate una volta sola e tenute. NoiseTexture2D la
## prima volta le calcola sul filo principale: due per ogni vetro degli acquari facevano 250 ms di schermo fermo entrando nella sala.
## AnticipoSala le prepara in un thread durante la schermata; se non c'è, si calcolano quando servono.

static var _fatte := {}


static func dai(lato: int, frequenza: float, ottave: int, seme := 0) -> Texture2D:
	var k := [lato, frequenza, ottave, seme]
	if not _fatte.has(k):
		_fatte[k] = fai(lato, frequenza, ottave, seme)
	return _fatte[k]


static func fai(lato: int, frequenza: float, ottave: int, seme := 0) -> Texture2D:
	var n := FastNoiseLite.new()
	n.frequency = frequenza
	n.fractal_octaves = ottave
	n.seed = seme
	var im := n.get_seamless_image(lato, lato)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
