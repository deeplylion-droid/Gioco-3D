class_name TeloOmbre
extends Node3D
## Il telo del teatro d'ombre: 16,8 x 6,2 m di lenzuoli cuciti. L'origine è in mezzo al bordo di sotto; il davanti guarda
## +Z (la platea). Si bagna col getto e le colate scendono; premuto da dietro si gonfia; bagnato e [member trasparente]
## diventa un vetro sporco; si apre ([method apri]).
##
##   telo.premi([[punto_nel_mondo, raggio, spinta], ...])     # palmi e dita, ogni fotogramma
##   telo.bagna(punto_nel_mondo, raggio, quanto)
##   telo.lastra = subviewport.get_texture()                  # la lavagna luminosa

signal colpito(punto: Vector3, litri: float)

const LARGO := 16.8
const ALTO := 6.2
## Lo strato del telo: le luci di lei che stanno a un palmo dalla stoffa non lo accendono.
const STRATO_TELO := 1 << 6
const PX := Vector2i(692, 256)
const SHADER := preload("res://scripts/show_quinte/telo_ombre.gdshader")

var materiale: ShaderMaterial
var mesh: MeshInstance3D
var bersaglio: WaterHitbox
## La luce che il telo rimanda in sala: le lampade dietro accendono solo la stoffa (se no passerebbero attraverso e
## accenderebbero muri e passerella come se il telo non ci fosse). La scrivono ombra e spettacolo con [method rimanda].
var rimbalzo: OmniLight3D
var _rimandi := {}
var barriera: StaticBody3D
## Le colate, i punti ancora bagnati che scendono: [x, y, larghezza, velocità, quanto resta] in pixel.
var _colate: Array = []
var _bagnato := PackedByteArray()
var _img: Image
var _tex: ImageTexture
var _sporca := false
var _t := 0.0
var _caso := RandomNumberGenerator.new()


func _ready() -> void:
	_caso.seed = 7
	mesh = MeshInstance3D.new()
	mesh.name = "Stoffa"
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(LARGO, ALTO)
	q.subdivide_width = 280
	q.subdivide_depth = 104
	mesh.mesh = q
	mesh.position.y = ALTO * 0.5 + 0.02
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin = 0.6
	mesh.layers = STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	materiale = ShaderMaterial.new()
	materiale.shader = SHADER
	materiale.set_shader_parameter(&"misura", Vector2(LARGO, ALTO))
	mesh.material_override = materiale
	add_child(mesh)
	_bagnato.resize(PX.x * PX.y)
	_img = Image.create_from_data(PX.x, PX.y, false, Image.FORMAT_R8, _bagnato)
	_tex = ImageTexture.create_from_image(_img)
	materiale.set_shader_parameter(&"bagnato", _tex)
	var g := Node3D.new()
	g.name = "LuceDelTelo"
	add_child(g)
	rimbalzo = OmniLight3D.new()
	rimbalzo.name = "Rimbalzo"
	rimbalzo.omni_range = 12.0
	rimbalzo.omni_attenuation = 1.0
	rimbalzo.light_size = 1.5
	# (niente disco bianco nell'acqua: lo specchio della fossa fa già vedere il telo vero)
	rimbalzo.light_specular = 0.0
	rimbalzo.light_energy = 0.0
	rimbalzo.light_cull_mask = 0xFFFFF & ~STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	rimbalzo.visible = false
	rimbalzo.position = Vector3(0, 2.0, 0.9)
	rimbalzo.set_meta(&"risveglio_ignora", true)
	g.add_child(rimbalzo)
	bersaglio = WaterHitbox.new()
	bersaglio.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	bersaglio.name = "BersaglioTelo"
	bersaglio.add_child(_scatola(Vector3(LARGO, ALTO, 0.12)))
	bersaglio.position.y = ALTO * 0.5
	add_child(bersaglio)
	bersaglio.water_hit.connect(_su_getto)
	barriera = StaticBody3D.new()
	barriera.name = "BarrieraTelo"
	barriera.collision_layer = Layers.BARRIERS
	barriera.collision_mask = 0
	barriera.position = Vector3(0, ALTO * 0.5, 0.05)
	barriera.add_child(_scatola(Vector3(LARGO, ALTO, 0.3)))
	add_child(barriera)


func _scatola(s: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	c.shape = b
	return c


func usa_lastra(t: Texture2D, quanto := 1.0) -> void:
	materiale.set_shader_parameter(&"proiezione", t)
	materiale.set_shader_parameter(&"usa_proiezione", quanto)


## Quanta luce rimanda in sala per conto di [param chi]: colore, energia (0: niente), a che x del telo.
func rimanda(chi: StringName, colore: Color, energia: float, x := 0.0) -> void:
	_rimandi[chi] = [colore, energia, x]
	var tot := 0.0
	var c := Vector3.ZERO
	var px := 0.0
	for k in _rimandi:
		var r: Array = _rimandi[k]
		var e: float = r[1]
		tot += e
		c += Vector3((r[0] as Color).r, (r[0] as Color).g, (r[0] as Color).b) * e
		px += float(r[2]) * e
	rimbalzo.visible = tot > 0.003
	if tot > 0.003:
		c /= tot
		rimbalzo.light_color = Color(c.x, c.y, c.z)
		# (senza nebbia volumetrica l'aria non rimanda niente: il telo deve bastare a far vedere le file. Al 40% di ogni colore, come le lampade
		# calde che lo accendono: se no cambiando scena la sala si schiariva)
		rimbalzo.light_energy = tot * (1.0 if int(Grafica.valore("nebbia")) > 0 else 2.5) * (1.0 if VarianteLuci.is_bianca(rimbalzo.light_color) else VarianteLuci.FATTORE_VARIANTE)
		rimbalzo.position.x = px / tot


func parametro(nome: StringName, v: Variant) -> void:
	materiale.set_shader_parameter(nome, v)


## Da un punto del mondo alle coordinate della stoffa in metri (dall'angolo in basso a sinistra di chi guarda).
func su_stoffa(p: Vector3) -> Vector2:
	var l := to_local(p)
	return Vector2(l.x + LARGO * 0.5, l.y - 0.02)


## Quello che preme da dietro: [[punto nel mondo, raggio, spinta], ...], al più 26. Il primo di ogni sei è un palmo.
func premi(punti: Array) -> void:
	var v: Array[Vector4] = []
	for q in punti:
		if v.size() >= 26:
			break
		var s := su_stoffa(q[0])
		v.append(Vector4(s.x, s.y, q[1], q[2]))
	var n := v.size()
	while v.size() < 26:
		v.append(Vector4(0, -9, 0.1, 0))
	materiale.set_shader_parameter(&"palle", v)
	materiale.set_shader_parameter(&"quante_palle", n)


## Un palmo e cinque dita, girati di [param giro] (radianti), nel punto [param p] del mondo.
static func mano(p: Vector3, spinta: float, giro := 0.0, scala := 1.0) -> Array:
	var out := [[p, 0.12 * scala, spinta]]
	for j in 5:
		var a := giro + deg_to_rad(-58.0 + j * 27.0)
		var l := (0.24 if j > 0 else 0.19) * scala
		out.append([p + Vector3(sin(a) * l, cos(a) * l, 0.0), 0.05 * scala, spinta * 0.9])
	return out


func _su_getto(litri: float, punto: Vector3, _dir: Vector3) -> void:
	bagna(punto, 0.30, minf(litri * 5.0, 0.5))
	colpito.emit(punto, litri)


## Bagna una macchia tonda e sfrangiata, e fa partire qualche colata.
func bagna(punto: Vector3, raggio: float, quanto: float) -> void:
	var s := su_stoffa(punto)
	var sc := Vector2(PX.x / LARGO, PX.y / ALTO)
	var c := Vector2(s.x * sc.x, (ALTO - s.y) * sc.y)
	var r := raggio * sc.x
	for y in range(maxi(0, int(c.y - r)), mini(PX.y, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(PX.x, int(c.x + r) + 1)):
			var d := Vector2(x, y).distance_to(c) / r
			d += 0.22 * sin(x * 0.61 + y * 0.23) * sin(y * 0.47 - x * 0.19)
			if d >= 1.0:
				continue
			var i := y * PX.x + x
			_bagnato[i] = mini(255, _bagnato[i] + int(255.0 * quanto * (1.0 - d * d)))
	if _colate.size() < 90 and _caso.randf() < 0.55:
		_colate.append([c.x + _caso.randf_range(-0.85, 0.85) * r, c.y + r * 0.3, _caso.randf_range(0.8, 2.4),
				_caso.randf_range(14.0, 46.0), _caso.randf_range(40.0, 190.0)])
	_sporca = true


## Quanto è bagnato il telo intorno a un punto del mondo, da 0 a 1.
func quanto_bagnato(punto: Vector3, raggio := 0.3) -> float:
	var s := su_stoffa(punto)
	var sc := Vector2(PX.x / LARGO, PX.y / ALTO)
	var tot := 0.0
	for j in 9:
		var q := s + Vector2((j % 3 - 1) * raggio, (j / 3 - 1) * raggio)
		var x := clampi(int(q.x * sc.x), 0, PX.x - 1)
		var y := clampi(int((ALTO - q.y) * sc.y), 0, PX.y - 1)
		tot += _bagnato[y * PX.x + x] / 255.0
	return tot / 9.0


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < 1.0 / 15.0:
		return
	var dt := _t
	_t = 0.0
	for i in range(_colate.size() - 1, -1, -1):
		var g: Array = _colate[i]
		var passo: float = g[3] * dt
		for k in int(ceilf(passo)):
			var y := int(g[1]) + k
			if y < 0 or y >= PX.y:
				continue
			var l: float = g[2] * (0.75 + 0.35 * sin(y * 0.21 + g[0]))
			for x in range(maxi(0, int(g[0] - l)), mini(PX.x, int(g[0] + l) + 2)):
				var idx := y * PX.x + x
				var f := clampf(1.35 - absf(x - g[0]) / maxf(l, 0.5), 0.0, 1.0)
				_bagnato[idx] = maxi(_bagnato[idx], int(225.0 * f))
		g[0] += _caso.randf_range(-0.22, 0.22)
		g[1] += passo
		g[4] -= passo
		_sporca = true
		if g[4] <= 0.0 or g[1] >= PX.y:
			_colate.remove_at(i)
	if _sporca:
		_sporca = false
		_img.set_data(PX.x, PX.y, false, Image.FORMAT_R8, _bagnato)
		_tex.update(_img)


## Il sipario si apre: le due metà scappano di lato; la barriera sparisce a metà corsa.
func apri(secondi := 0.9) -> void:
	bersaglio.collision_layer = 0
	var tw := create_tween()
	tw.tween_method(func(v: float): materiale.set_shader_parameter(&"apertura", v), 0.0, 1.0, maxf(secondi, 0.01)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	barriera.collision_layer = 0
