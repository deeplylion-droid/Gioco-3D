class_name SagomeLuce
extends RefCounted
## Le sagome per le luci (Light3D.light_projector, vuole l'ombra accesa): fatte da codice, 256x256, una volta sola.
##   spot.light_projector = SagomeLuce.dai(&"croce_oblo")
## Una sagoma per zona, sempre con un motivo che si vede (la finestra, la grata, la tenda).

const NOMI: Array[StringName] = [&"sbarre", &"croce_oblo", &"costoloni", &"foglie", &"catene", &"tenda", &"dita", &"gocce", &"tondo"]
const LATO := 256

static var _fatte := {}


static func dai(nome: StringName) -> Texture2D:
	if _fatte.has(nome):
		return _fatte[nome]
	if nome not in NOMI:
		push_warning("SagomeLuce: non conosco la sagoma %s" % nome)
		return null
	var rumore := FastNoiseLite.new()
	rumore.seed = hash(nome) % 1000
	rumore.frequency = 0.02
	var lato := 64 if nome == &"tondo" else LATO
	var dati := PackedByteArray()
	dati.resize(lato * lato)
	for y in lato:
		for x in lato:
			var p := Vector2(x + 0.5, y + 0.5) / lato * 2.0 - Vector2.ONE
			dati[y * lato + x] = int(clampf(_forma(nome, p, rumore) * _bordo(p), 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(lato, lato, false, Image.FORMAT_L8, dati)
	img.convert(Image.FORMAT_RGB8)
	img.generate_mipmaps()
	_fatte[nome] = ImageTexture.create_from_image(img)
	return _fatte[nome]


## Il cerchio dello spot, che non resti il quadrato.
static func _bordo(p: Vector2) -> float:
	return smoothstep(1.0, 0.86, p.length())


## Buio dentro la striscia larga [param mezza] attorno a 0, con il bordo morbido.
static func _striscia(d: float, mezza: float, morbido := 0.02) -> float:
	return smoothstep(mezza - morbido, mezza + morbido, absf(d))


static func _forma(nome: StringName, p: Vector2, r: FastNoiseLite) -> float:
	match nome:
		&"tondo":      # (una macchia piena dal bordo morbido, senza disegno)
			return smoothstep(0.98, 0.6, p.length())
		&"sbarre":
			var d := fposmod(p.x * 4.0 + 0.5, 1.0) - 0.5
			return _striscia(d, 0.13, 0.05) * _striscia(p.y, 0.05)
		&"croce_oblo":
			return smoothstep(0.90, 0.80, p.length()) * _striscia(p.x, 0.06) * _striscia(p.y, 0.06)
		&"costoloni":
			var a := absf(fposmod(p.angle() / TAU * 10.0, 1.0) - 0.5)
			var anelli := _striscia(p.length() - 0.42, 0.02) * _striscia(p.length() - 0.72, 0.025)
			return smoothstep(0.42, 0.36, a) * anelli
		&"foglie":
			var v := 1.0
			for i in 7:
				var o := Vector2(sin(i * 2.4) * 0.75, cos(i * 1.7) * 0.75)
				var q := (p - o).rotated(i * 1.1)
				for k in 5:
					var f := q.rotated((k - 2) * 0.42)
					var larga := 0.055 * sqrt(maxf(1.0 - pow(absf(f.y - 0.3) / 0.32, 2.0), 0.0))
					v = minf(v, smoothstep(larga - 0.012, larga + 0.012, absf(f.x)) if larga > 0.0 else 1.0)
			return v
		&"catene":
			var v := 1.0
			for x0 in [-0.55, -0.12, 0.38]:
				var q := Vector2(p.x - x0, fposmod(p.y * 5.0, 1.0) - 0.5)
				var anello := Vector2(q.x / 0.075, q.y / 0.62).length()
				v = minf(v, 1.0 - smoothstep(0.55, 0.65, anello) * smoothstep(1.0, 0.9, anello))
			return v
		&"tenda":
			var piega := sin((p.x + r.get_noise_2d(p.x * 60.0, p.y * 18.0) * 0.12) * 22.0)
			return lerpf(0.12, 0.75, smoothstep(-0.6, 0.9, piega)) * smoothstep(0.95, 0.75, p.y + 0.06 * sin(p.x * 9.0))
		&"dita":
			var v := smoothstep(0.22, 0.27, (p - Vector2(0.0, 0.62)).length())
			for k in 5:
				var q := (p - Vector2(0.0, 0.62)).rotated((k - 2) * -0.36)
				var lungo: float = [0.62, 0.98, 1.10, 1.0, 0.78][k]
				var t := clampf(-q.y / lungo, 0.0, 1.0)
				v = minf(v, smoothstep(0.0, 0.025, q.distance_to(Vector2(0.0, -t * lungo)) - lerpf(0.075, 0.04, t)))
			return v
		&"gocce":
			var v := 0.85 + 0.15 * r.get_noise_2d(p.x * 90.0, p.y * 90.0)
			for i in 34:
				var o := Vector2(sin(i * 12.9898) * 0.95, cos(i * 78.233) * 0.95)
				var gr := 0.025 + 0.035 * absf(sin(i * 3.7))
				var d := (p - o).length() / gr
				v = lerpf(v, 0.15, smoothstep(1.2, 0.9, d) * smoothstep(0.45, 0.8, d))
				v = lerpf(v, 1.0, smoothstep(0.6, 0.2, d))
				# la riga che lascia scendendo
				if p.y < o.y and i % 3 == 0:
					v *= lerpf(1.0, 0.7, smoothstep(gr * 0.5, 0.0, absf(p.x - o.x)) * smoothstep(0.7, 0.0, o.y - p.y))
			return v
	return 1.0
