class_name TrecciaRossa
extends Node3D
## Dal buio in cima alla torre pende una treccia rossa, grossa come una gamba (racconto.md, 9). La guardi: sale di trenta centimetri, una volta
## sola. Quando non la guardi più, non c'è. Esce da dietro un ferro della lanterna, e lì si raccoglie quando sale; lontana dal pozzo e dalle vasche:
## non è lei. Nessun suono, nessuna luce sua. Innesto: innesti/torre/33_racconto_treccia.tscn. Indietro: ACCESA = false.

static var ACCESA := true
## Dal ferro della terza costola della lanterna (TempestaTorre), a 65 cm dal posto misurato dalla squadra torre.
const DOVE := Vector2(25.15, -5.0)
const FONDO := 10.0
const SPESSA := 0.095          # raggio dell'insieme (a 9 cm di diametro, da venti metri, non la vedeva nessuno)
const SALE := 0.30
const FERRO := 0.052           # mezzo ferro sotto il vetro: la cima è lì
const LONTANO := 12.0          # più vicino di così non reagisce
const FISSA := 0.6             # quanto bisogna guardarla (s)

signal salita

var stato := 0                 # 0 pende, 1 sta salendo, 2 salita, 3 non c'è più
var _guardata := 0.0
var _via := 0.0
var _corpo: MeshInstance3D
var _ombra: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	if not ACCESA:
		set_physics_process(false)
		return
	add_to_group(&"persist")
	var tetto := quota_vetro(DOVE.x, DOVE.y) - FERRO
	position = Vector3(DOVE.x, tetto, DOVE.y)
	_corpo = MeshInstance3D.new()
	_corpo.name = "Treccia"
	_corpo.mesh = mesh(tetto - FONDO)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/racconto/treccia_rossa.gdshader")
	_corpo.material_override = m
	add_child(_corpo)
	# (dondola sempre, di un niente: l'ombra la fa una copia ferma, se no si rifanno a ogni fotogramma quelle delle lampade della cima)
	_corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ombra = MeshInstance3D.new()
	_ombra.name = "OmbraFerma"
	_ombra.mesh = _corpo.mesh
	_ombra.material_override = m
	_ombra.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_ombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(_ombra)
	m.set_shader_parameter(&"taglio", to_global(Vector3.ZERO).y)


## La falda della lanterna in un punto (la stessa forma di TempestaTorre).
static func quota_vetro(x: float, z: float) -> float:
	var u := inverse_lerp(TempestaTorre.X.x, TempestaTorre.X.y, x)
	var w := inverse_lerp(TempestaTorre.Z.x, TempestaTorre.Z.y, z)
	return TempestaTorre.Y0 + TempestaTorre.ALTA * minf(minf(minf(u, 1.0 - u) * 2.0, minf(w, 1.0 - w) * 2.6), 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_corpo.rotation = Vector3(0.010 * sin(_t * 0.61), 0.05 * sin(_t * 0.23), 0.012 * sin(_t * 0.47 + 1.0))
	var g := GameState.player
	if g == null or not is_instance_valid(g):
		return
	if stato == 0:
		var mira := global_position + Vector3.DOWN * (position.y - FONDO - 0.8)
		var vista := g.global_position.distance_to(mira) > LONTANO and Vista.guarda(mira, 9.0, 45.0)
		_guardata = _guardata + delta if vista else 0.0
		if _guardata > FISSA:
			stato = 1
			var tw := create_tween()
			tw.tween_property(_corpo, ^"position:y", _corpo.position.y + SALE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func() -> void:
				stato = 2
				_ombra.position.y = _corpo.position.y
				salita.emit())
	elif stato == 2:
		_via = 0.0 if Vista.vede(_corpo) else _via + delta
		if _via > 1.5:
			_sparita()


func _sparita() -> void:
	stato = 3
	visible = false
	set_physics_process(false)


func save_state() -> Dictionary:
	return {"via": stato > 0}


func load_state(d: Dictionary) -> void:
	if bool(d.get("via", false)):
		_sparita()
	elif stato > 0:
		stato = 0
		visible = true
		_corpo.position.y = 0.0
		_ombra.position.y = 0.0
		set_physics_process(true)


## La treccia, lunga [param l], dall'origine in giù: tre ciocche che si scavalcano, una legatura e la coda aperta.
static func mesh(l: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coda := 0.55
	var passo := 0.62
	for c in 3:
		var asse := PackedVector3Array()
		var raggi := PackedFloat32Array()
		var n := int(l / 0.03)
		for i in n + 1:
			var y := l * i / n
			var a := TAU * (y / passo + c / 3.0)
			# (verso il fondo si assottiglia; sotto la legatura le ciocche si aprono)
			var k := lerpf(1.0, 0.72, y / l)
			var fuori := smoothstep(l - coda, l, y)
			var stretta := 1.0 - 0.55 * exp(-pow((y - (l - coda)) / 0.060, 2.0))
			var p := Vector3(sin(a) * SPESSA * 0.62 * k * stretta, -y, sin(2.0 * a) * SPESSA * 0.36 * k * stretta)
			if fuori > 0.0:
				p = p.lerp(Vector3(sin(TAU * c / 3.0) * 0.060, -y, cos(TAU * c / 3.0) * 0.060), fuori)
			asse.append(p)
			raggi.append(SPESSA * 0.50 * k * stretta * (1.0 - 0.93 * fuori * fuori))
		_tubo(st, asse, raggi, 10)
	st.generate_tangents()
	return st.commit()


static func _tubo(st: SurfaceTool, asse: PackedVector3Array, raggi: PackedFloat32Array, lati: int) -> void:
	var base := st.get_meta(&"n", 0) as int
	var su := Vector3.RIGHT
	for i in asse.size():
		var d := (asse[mini(i + 1, asse.size() - 1)] - asse[maxi(i - 1, 0)]).normalized()
		var x := su.slide(d).normalized()
		var z := d.cross(x)
		for k in lati + 1:
			var a := TAU * k / lati
			var fuori := x * cos(a) + z * sin(a)
			st.set_normal(fuori)
			st.set_uv(Vector2(float(k) / lati, -asse[i].y))
			st.add_vertex(asse[i] + fuori * raggi[i])
	for i in asse.size() - 1:
		for k in lati:
			var q := base + i * (lati + 1) + k
			for v: int in [q, q + 1, q + lati + 1, q + 1, q + lati + 2, q + lati + 1]:
				st.add_index(v)
	st.set_meta(&"n", base + asse.size() * (lati + 1))
