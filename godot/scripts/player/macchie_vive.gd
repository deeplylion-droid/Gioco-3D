class_name MacchieVive
extends Node3D
## L'acqua viva che spari resta attaccata dove cade e fa luce per 15 s: segni la strada, accendi un angolo, e lei ci va
## (SensoDiLei, causa &"macchia"). Al più 24 macchie, con tre luci vere che si spostano sulle più fresche.
## Un nodo solo, figlio dello zaino: ascolta l'acqua che arriva.

const QUANTE := 24
const DURA := 15.0
const LUCI := 3
const RICHIAMO := 0.5

var _macchie: Array = []
var _decal: Array[Decal] = []
var _luci: Array[OmniLight3D] = []
var _ora := 0.0
static var _tex: Texture2D


func _ready() -> void:
	name = "MacchieVive"
	top_level = true
	global_transform = Transform3D.IDENTITY
	for i in LUCI:
		var l := OmniLight3D.new()
		l.light_color = LanternaViva.LUCE
		l.omni_range = 2.6
		l.omni_attenuation = 1.1
		l.light_bake_mode = Light3D.BAKE_DISABLED
		l.light_volumetric_fog_energy = 0.6
		l.set_meta(&"risveglio_ignora", true)
		l.visible = false
		add_child(l)
		_luci.append(l)


## [param viva]: i litri vivi arrivati su [param punto].
func schizza(punto: Vector3, normale: Vector3, viva: float) -> void:
	if viva <= 0.0 or not LanternaViva.acqua_viva:
		return
	for m: Dictionary in _macchie:
		if m.p.distance_to(punto) < 0.38:
			m.nata = _ora
			m.l = minf(m.l + viva, 1.5)
			return
	if _macchie.size() >= QUANTE:
		_macchie.pop_front()
	_macchie.append({"p": punto, "n": normale, "l": viva, "nata": _ora, "giro": randf() * TAU})


func _physics_process(delta: float) -> void:
	_ora += delta
	_macchie = _macchie.filter(func(m: Dictionary) -> bool: return _ora - m.nata < DURA)
	if not _macchie.is_empty():
		var m: Dictionary = _macchie[-1]
		SensoDiLei.tieni(&"macchia", m.p, RICHIAMO * _forza(m))


func _forza(m: Dictionary) -> float:
	return (1.0 - smoothstep(DURA * 0.45, DURA, _ora - m.nata)) * clampf(m.l / 0.35, 0.25, 1.0)


func _process(_delta: float) -> void:
	for i in _macchie.size():
		if i >= _decal.size():
			_decal.append(_nuova())
		var m: Dictionary = _macchie[i]
		var d := _decal[i]
		var k := _forza(m)
		d.visible = true
		d.emission_energy = 2.2 * k * (0.88 + 0.12 * sin(_ora * 3.0 + m.giro))
		d.modulate.a = k
		var grande := lerpf(0.45, 1.05, clampf(m.l / 1.0, 0.0, 1.0))
		d.size = Vector3(grande, 0.4, grande)
		var y: Vector3 = m.n
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		d.global_transform = Transform3D(Basis(x, y, x.cross(y)).orthonormalized() * Basis(Vector3.UP, m.giro), m.p)
	for i in range(_macchie.size(), _decal.size()):
		_decal[i].visible = false
	for i in LUCI:
		var j := _macchie.size() - 1 - i * 3
		var l := _luci[i]
		l.visible = j >= 0
		if j >= 0:
			var m: Dictionary = _macchie[j]
			l.global_position = m.p + m.n * 0.3
			l.light_energy = 0.75 * _forza(m)


func _nuova() -> Decal:
	var d := Decal.new()
	d.texture_albedo = _macchia_tex()
	d.texture_emission = _macchia_tex()
	d.albedo_mix = 0.35
	d.modulate = LanternaViva.LUCE
	d.upper_fade = 0.25
	d.lower_fade = 0.25
	d.cull_mask &= ~2
	d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(d)
	return d


## Uno schizzo: il centro pieno, i raggi e le gocce staccate, più acceso sull'orlo dove l'acqua si raccoglie.
static func _macchia_tex() -> Texture2D:
	if _tex:
		return _tex
	var n := 192
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	var r1 := FastNoiseLite.new()
	r1.seed = 24
	r1.frequency = 0.9
	var gocce: Array = []
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	for i in 26:
		var a := caso.randf() * TAU
		gocce.append([Vector2(cos(a), sin(a)) * caso.randf_range(0.5, 0.9), caso.randf_range(0.015, 0.06)])
	for y in n:
		for x in n:
			var p := Vector2(x - n * 0.5, y - n * 0.5) / (n * 0.5)
			var a := p.angle()
			var orlo := 0.42 + 0.2 * r1.get_noise_2d(cos(a) * 2.2, sin(a) * 2.2) + 0.16 * r1.get_noise_2d(cos(a) * 7.0 + 9.0, sin(a) * 7.0)
			var d := orlo - p.length()
			var v := clampf(d / 0.05, 0.0, 1.0) * (0.55 + 0.45 * exp(-pow((d - 0.05) / 0.05, 2.0)))
			for g: Array in gocce:
				v = maxf(v, clampf((g[1] - p.distance_to(g[0])) / 0.02, 0.0, 1.0) * 0.9)
			var c := LanternaViva.LUCE
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0) * Color(v, v, v, v))
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex
