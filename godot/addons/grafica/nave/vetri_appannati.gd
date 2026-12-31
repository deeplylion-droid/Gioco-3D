extends Node3D
## La condensa sugli oblò della sala: il palmo o il getto puliscono il vetro più vicino, e si richiude in quaranta secondi.
## Una volta per partita, mentre ne guardi uno da vicino, un dito disegna un viso: dall'altra parte, dove c'è il mare.
## Chi pulisce con la mano: get_tree().call_group(&"vetri_appannati", &"pulisci", punto_nel_mondo, 0.09).

const LATO := 128
const LARGA := 0.8            # metri coperti dalla maschera
const SI_RICHIUDE := 40.0
const DITO_DOPO := 1.8

var mat: ShaderMaterial
## I centri degli oblò all'altezza degli occhi (nel mondo).
var centri := PackedVector3Array()
var disegnato := false
## Il viso disegnato col dito, una volta per partita.
var col_dito := true

var _img: Image
var _tex: ImageTexture
var _sporca := false
var _su := -1                 # quale oblò ha la maschera
var _pulito := 0.0            # secondi che mancano alla chiusura
var _bersaglio: WaterHitbox
var _vicino := -1
var _guarda := 0.0
var _giro := 0.0


func _ready() -> void:
	add_to_group(&"vetri_appannati")
	for z in range(17, -24, -4):
		centri.append(Vector3(-20.07, 1.52, z))
		if z > -4:
			centri.append(Vector3(20.07, 1.52, z))
	_img = Image.create_empty(LATO, LATO, false, Image.FORMAT_L8)
	_tex = ImageTexture.create_from_image(_img)
	mat.set_shader_parameter("pulito_tex", _tex)
	_bersaglio = WaterHitbox.new()
	_bersaglio.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	var f := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.34
	f.shape = s
	_bersaglio.add_child(f)
	add_child(_bersaglio)
	_bersaglio.position = Vector3(0, -50, 0)
	_bersaglio.water_hit.connect(func(_q: float, punto: Vector3, _d: Vector3): pulisci(punto, 0.1))


## Pulisce un tondo di raggio [param raggio] (m) attorno a [param punto], se è su un oblò. Falso se non c'è vetro lì.
func pulisci(punto: Vector3, raggio := 0.09) -> bool:
	var i := _piu_vicino(punto)
	if i < 0 or centri[i].distance_to(punto) > 0.6:
		return false
	if i != _su:
		_su = i
		_img.fill(Color.BLACK)
		mat.set_shader_parameter("pulito_c", centri[i])
	var c := Vector2(punto.z - centri[i].z, centri[i].y - punto.y) / LARGA * LATO + Vector2.ONE * LATO * 0.5
	var r := raggio / LARGA * LATO
	for y in range(maxi(int(c.y - r) - 1, 0), mini(int(c.y + r) + 2, LATO)):
		for x in range(maxi(int(c.x - r) - 1, 0), mini(int(c.x + r) + 2, LATO)):
			var v := 1.0 - smoothstep(r * 0.7, r, c.distance_to(Vector2(x, y)))
			if v > _img.get_pixel(x, y).r:
				_img.set_pixel(x, y, Color(v, v, v))
	_sporca = true
	_pulito = SI_RICHIUDE
	return true


func _piu_vicino(p: Vector3) -> int:
	var m := -1
	for i in centri.size():
		if m < 0 or centri[i].distance_squared_to(p) < centri[m].distance_squared_to(p):
			m = i
	return m


func _process(delta: float) -> void:
	if _sporca:
		_sporca = false
		_tex.update(_img)
	if _pulito > 0.0:
		_pulito = maxf(_pulito - delta * Nave.ritmo, 0.0)
		mat.set_shader_parameter("pulito", smoothstep(0.0, 0.7, _pulito / SI_RICHIUDE))
	_giro -= delta
	if _giro > 0.0:
		return
	_giro = 0.2
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var i := _piu_vicino(cam.global_position)
	if i != _vicino:
		_vicino = i
		_bersaglio.global_position = centri[i]
		_guarda = 0.0
	if disegnato or not col_dito:
		return
	var v := centri[i] - cam.global_position
	if v.length() < 3.2 and v.length() > 0.8 and v.normalized().dot(-cam.global_basis.z) > 0.9:
		_guarda += 0.2
		if _guarda >= DITO_DOPO and not Regista.visto(&"sala_dito") and Regista.chiedi(&"sala_dito"):
			Regista.fatto(&"sala_dito", 2)
			disegna(i)
	else:
		_guarda = 0.0


## Il dito disegna sull'oblò [param i]: il cerchio, un occhio, l'altro, la bocca. Cinque secondi. Poi resta.
func disegna(i: int, secondi := 5.0) -> void:
	disegnato = true
	mat.set_shader_parameter("disegno_dove", centri[i])
	var tw := create_tween()
	tw.tween_method(func(k: float): mat.set_shader_parameter("disegno", k), 0.0, 1.0, secondi)
