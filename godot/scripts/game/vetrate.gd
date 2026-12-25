class_name Vetrate
extends Node3D
## Le tre vetrate (docs/visione/reparti/sala.md, intervento 9): la luce che passa negli acquari colorati e arriva sul pavimento
## bagnato, con le onde dentro. Contro il giallo, il bambino di spalle butta la sua ombra fino alle tue scarpe. Quando aspiri,
## la macchia per terra si ritira: è quella che ti sta salendo nella tanica.
## Due spot con ombra e sagoma, dietro ai due acquari pieni; seguono livello e colore dell'acqua. Indietro: [member attive].

## Acquario, da dove, dove cade, angolo.
const LUCI := [["AcquarioGiallo", Vector3(16.9, 4.35, -23.7), Vector3(14.9, 0.0, -17.2), 30.0], ["AcquarioBlu", Vector3(5.7, 4.35, -23.7), Vector3(5.2, 0.0, -17.0), 30.0]]
const TINTE := {"giallo": Color(1.0, 0.62, 0.06), "blu": Color(0.06, 0.26, 1.0)}

## Accese dalla 0.8.0, con AcquarioVetro.vivo (viste nel motore il 25 dicembre). Indietro: false tutte e due.
static var gioco := true
@export var attive := true
@export var enigma: NodePath = ^"../EnigmaAcquari"
@export var energia := 14.0

var _luci: Array = []      # [spot, acquario]
static var _onde: ImageTexture


func _ready() -> void:
	if not attive or not gioco:
		return
	for l in LUCI:
		var t := get_node_or_null(String(enigma) + "/" + l[0]) as Node3D
		if t == null:
			continue
		var s := SpotLight3D.new()
		s.name = "Vetrata" + String(l[0])
		s.light_color = TINTE.get(String(t.get(&"fill_pigment")), Color.WHITE)
		s.spot_range = 14.0
		s.spot_angle = l[3]
		s.spot_attenuation = 0.6
		s.spot_angle_attenuation = 0.7
		s.shadow_enabled = true
		s.shadow_bias = 0.05
		s.light_projector = onde()
		s.light_volumetric_fog_energy = 1.4
		s.light_bake_mode = Light3D.BAKE_DISABLED
		s.set_meta(&"grafica_priorita_ombra", 1)
		s.set_meta(&"risveglio_ignora", true)
		s.distance_fade_enabled = true
		s.distance_fade_begin = 26.0
		s.distance_fade_length = 6.0
		s.visible = false
		add_child(s)
		s.look_at_from_position(l[1], l[2], Vector3.UP)
		if RegiaLuce:
			RegiaLuce.ruolo(s, &"chiave")
		# (il cilindro stesso non deve fare da tappo: l'ombra la fanno il bambino, i tiranti e chi passa)
		_luci.append([s, t])


func _process(_delta: float) -> void:
	for c in _luci:
		var s: SpotLight3D = c[0]
		var t: Node3D = c[1]
		var pieno := clampf(float(t.get(&"fill")) / 0.94, 0.0, 1.0)
		var lampada := t.get_node_or_null(^"LuceAcquario") as Light3D
		var accesa := lampada != null and lampada.visible and pieno > 0.02
		s.visible = accesa
		if accesa:
			# trema appena, come l'acqua
			# (la sagoma si proietta con la matrice dell'ombra: al preset basso, senza ombra, il fascio spariva. Lì va liscio e più piano)
			var onda := onde() if s.shadow_enabled else null
			if s.light_projector != onda:
				s.light_projector = onda
			s.light_energy = energia * (1.0 if onda else 0.45) * pow(pieno, 1.3) * (1.0 + 0.05 * sin(Nave.tempo * 2.1) + 0.03 * sin(Nave.tempo * 5.3))


## La sagoma: caustiche dentro un tondo morbido (128 px, fatta una volta sola).
static func onde() -> Texture2D:
	if _onde:
		return _onde
	var r := FastNoiseLite.new()
	r.noise_type = FastNoiseLite.TYPE_CELLULAR
	r.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	r.frequency = 0.055
	r.domain_warp_enabled = true
	r.domain_warp_amplitude = 9.0
	r.domain_warp_frequency = 0.03
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
			var k := pow(1.0 - clampf(r.get_noise_2d(x, y) + 1.0, 0.0, 1.0), 3.0)
			var v := (0.22 + 1.1 * k) * (1.0 - smoothstep(0.55, 0.98, d))
			img.set_pixel(x, y, Color(v, v, v))
	_onde = ImageTexture.create_from_image(img)
	return _onde
