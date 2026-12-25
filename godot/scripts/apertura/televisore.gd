class_name TelevisoreTrascinato
extends Node3D
## Il televisore accanto a dove ti svegli (docs/visione/reparti/apertura.md, 3.2 e 3.10): qualcuno l'ha trascinato fin qui perché
## non ti svegliassi al buio da solo. È quello su cui hai visto lo spot: quando apri gli occhi si sta spegnendo. Il cavo
## arancione corre lungo il muro, passa sotto il cancelletto dove tu non puoi, e arriva alla lampada accesa.
## Innesto degli interni (31_apertura_televisore.tscn). Ritorno: TelevisoreTrascinato.acceso = false.

static var acceso := true

const TV := preload("res://assets/apertura/televisore.res")
const VETRO := preload("res://assets/tecnici/schermo_crt_sul_vetro.res")
const SHADER := preload("res://shaders/apertura/vetro_televisore.gdshader")
const DOVE := Vector3(15.32, 0.0, -2.26)
const SCALA := 0.2628
## Lo schermo rispetto al televisore (dalla sala pompe, tests/apertura/estrai_televisore.gd).
const SCHERMO := Transform3D(Vector3(-3.576312, 0.0, -1.30167), Vector3(0.0, 3.805832, 0.0), Vector3(1.30167, 0.0, -3.576312), Vector3(8.566987, -2.968549, 24.86706))
## Il cavo, sul pavimento: dal retro del televisore al muro sud, a ovest, sotto il cancelletto, fino alla lampada da cantiere.
const CAVO: PackedVector3Array = [Vector3(15.50, 0.09, -2.40), Vector3(15.40, 0.006, -2.53), Vector3(14.6, 0.006, -2.50), Vector3(13.2, 0.006, -2.54),
	Vector3(11.9, 0.006, -2.47), Vector3(10.6, 0.006, -2.53), Vector3(9.3, 0.006, -2.49), Vector3(8.0, 0.006, -2.53), Vector3(7.35, 0.006, -2.62),
	Vector3(7.05, 0.006, -3.1), Vector3(6.85, 0.006, -3.9)]
const RAGGIO := 0.0055

var _mat: ShaderMaterial
var _luce: OmniLight3D
var _scena: RisveglioSqualo


func _ready() -> void:
	if not acceso:
		set_process(false)
		return
	var tv := MeshInstance3D.new()
	tv.name = "Televisore"
	tv.mesh = TV
	add_child(tv)
	# lo schermo (+Z) guarda dov'eri steso
	tv.transform = Transform3D(Basis(Vector3.UP, atan2(-0.80, 1.0)).scaled(Vector3.ONE * SCALA), DOVE)
	var v := MeshInstance3D.new()
	v.name = "Vetro"
	v.mesh = VETRO
	v.transform = SCHERMO
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	v.material_override = _mat
	tv.add_child(v)
	_luce = OmniLight3D.new()
	_luce.name = "LuceTubo"
	_luce.light_color = Color(0.70, 0.90, 1.0)
	_luce.omni_range = 2.4
	_luce.light_energy = 0.0
	_luce.visible = false
	_luce.distance_fade_enabled = true
	_luce.distance_fade_begin = 8.0
	add_child(_luce)
	_luce.position = DOVE + Vector3(-0.32, 0.30, 0.40)
	var corpo := StaticBody3D.new()
	corpo.name = "CorpoTelevisore"
	corpo.collision_layer = Layers.PROPS
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.48, 0.44, 0.42)
	cs.shape = b
	cs.position = Vector3(0.0, 0.22, 0.0)
	corpo.add_child(cs)
	add_child(corpo)
	corpo.position = DOVE
	corpo.rotation.y = tv.rotation.y
	add_child(_cavo())
	_scena = get_parent().get_node_or_null(^"Gioco/RisveglioSqualo") as RisveglioSqualo
	set_process(_scena != null)


## Si spegne nei primi istanti della scena: la riga si chiude in un punto, il punto muore, il fosforo resta un poco.
func _process(_delta: float) -> void:
	if not is_instance_valid(_scena) or not _scena.in_corso():
		return
	var t := _scena._t
	var p := 1.0 - smoothstep(0.0, 0.85, t)
	_mat.set_shader_parameter(&"punto", p)
	_mat.set_shader_parameter(&"bagliore", exp(-maxf(t, 0.0) / 0.9))
	_luce.visible = t < 2.0
	_luce.light_energy = 0.55 * exp(-maxf(t, 0.0) / 0.28)
	if t > 6.0:
		_luce.visible = false
		set_process(false)


static func _cavo() -> MeshInstance3D:
	var c := Curve3D.new()
	for i in CAVO.size():
		var prima := CAVO[maxi(i - 1, 0)]
		var dopo := CAVO[mini(i + 1, CAVO.size() - 1)]
		var tg := (dopo - prima) * 0.18
		c.add_point(CAVO[i], -tg, tg)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 150
	var lati := 6
	var lungo := c.get_baked_length()
	for i in n + 1:
		var p := c.sample_baked(lungo * i / n, true)
		var tg := (c.sample_baked(minf(lungo * i / n + 0.03, lungo), true) - c.sample_baked(maxf(lungo * i / n - 0.03, 0.0), true)).normalized()
		var lato := tg.cross(Vector3.UP).normalized()
		var su := lato.cross(tg)
		for k in lati:
			var a := TAU * k / lati
			var nn := lato * cos(a) + su * sin(a)
			st.set_normal(nn)
			st.add_vertex(p + nn * RAGGIO)
	for i in n:
		for k in lati:
			var a := i * lati + k
			var b := i * lati + (k + 1) % lati
			for q in [a, b, a + lati, b, b + lati, a + lati]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.name = "CavoArancione"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.30, 0.04)
	m.roughness = 0.45
	mi.material_override = m
	return mi
