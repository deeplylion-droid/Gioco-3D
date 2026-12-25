class_name TelevisoreTrascinato
extends Node3D
## Il televisore accanto a dove ti svegli (docs/visione/reparti/apertura.md, 3.2 e 3.10): qualcuno l'ha trascinato fin qui perché
## non ti svegliassi al buio da solo. È quello su cui hai visto lo spot: quando apri gli occhi si sta spegnendo, sotto il pelo
## dell'acqua. Il cavo arancione corre lungo il muro, passa sotto il cancelletto dove tu non puoi, e lo ritrovi di là: ti porta
## alla tana, a una presa e a un rettangolo pulito nella polvere, largo quanto il televisore. Stava lì.
## Innesto degli interni (31_apertura_televisore.tscn). Ritorno: TelevisoreTrascinato.acceso = false.

static var acceso := true

const TV := preload("res://assets/apertura/televisore.res")
const VETRO := preload("res://assets/tecnici/schermo_crt_sul_vetro.res")
const SHADER := preload("res://shaders/apertura/vetro_televisore.gdshader")
## A destra del corridoio: con la testa a terra è il solo posto che si vede (a sinistra restava sopra il bordo). Contro il muro,
## nei 45 cm che lo squalo in tutta la scena non sfiora mai (misurato sulla sua pelle): per questo è un 17 pollici.
const DOVE := Vector3(16.92, 0.0, -0.225)
const VERSO := Vector2(-1.0, -0.04)      # (x, z): dov'eri steso
const SCALA := 0.2234
## Lo schermo rispetto al televisore (dalla sala pompe, tests/apertura/estrai_televisore.gd).
const SCHERMO := Transform3D(Vector3(-3.576312, 0.0, -1.30167), Vector3(0.0, 3.805832, 0.0), Vector3(1.30167, 0.0, -3.576312), Vector3(8.566987, -2.968549, 24.86706))
## Il cavo, sempre a terra: dal retro del televisore al muro sud, a ovest dietro il cartello, sotto il cancelletto, dietro le
## panche degli spogliatoi, per la porta dello stanzino, alla presa.
const CAVO: PackedVector3Array = [Vector3(17.08, 0.10, -0.22), Vector3(17.24, 0.006, -0.27), Vector3(17.33, 0.006, -0.95), Vector3(17.26, 0.006, -1.9),
	Vector3(16.95, 0.006, -2.42), Vector3(16.2, 0.006, -2.52), Vector3(14.6, 0.006, -2.50), Vector3(13.2, 0.006, -2.54), Vector3(11.9, 0.006, -2.47),
	Vector3(10.6, 0.006, -2.53), Vector3(9.3, 0.006, -2.49), Vector3(8.0, 0.006, -2.53), Vector3(7.30, 0.006, -2.66), Vector3(7.20, 0.006, -3.10),
	Vector3(7.55, 0.006, -3.55), Vector3(8.6, 0.006, -3.66), Vector3(9.55, 0.006, -3.72), Vector3(9.88, 0.006, -4.4), Vector3(9.84, 0.006, -5.8),
	Vector3(9.88, 0.006, -7.2), Vector3(10.05, 0.006, -8.0), Vector3(10.6, 0.006, -8.58), Vector3(11.15, 0.006, -8.62), Vector3(11.40, 0.006, -8.25),
	Vector3(11.31, 0.006, -7.4), Vector3(11.33, 0.006, -6.6), Vector3(11.36, 0.03, -6.28), Vector3(11.36, 0.20, -6.225)]
const PRESA := Vector3(11.36, 0.24, -6.2)
const STAMPO := Vector3(11.78, 0.003, -7.68)
const STRATO_VETRO := 1 << 5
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
	tv.transform = Transform3D(Basis(Vector3.UP, atan2(VERSO.x, VERSO.y)).scaled(Vector3.ONE * SCALA), DOVE)
	var v := MeshInstance3D.new()
	v.name = "Vetro"
	v.mesh = VETRO
	v.transform = SCHERMO
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	v.material_override = _mat
	Strati.metti(v, STRATO_VETRO)
	tv.add_child(v)
	_luce = OmniLight3D.new()
	_luce.name = "LuceTubo"
	_luce.light_color = Color(0.70, 0.90, 1.0)
	_luce.omni_range = 2.4
	_luce.light_energy = 0.0
	_luce.visible = false
	_luce.distance_fade_enabled = true
	_luce.distance_fade_begin = 8.0
	Strati.maschera_luce(_luce, _luce.light_cull_mask & ~STRATO_VETRO)     # (la sua luce non deve lavare via il punto sul suo vetro)
	add_child(_luce)
	_luce.position = DOVE + Vector3(-0.45, 0.22, -0.08)
	var corpo := StaticBody3D.new()
	corpo.name = "CorpoTelevisore"
	corpo.collision_layer = Layers.WORLD     # (ci si sbatte contro, come un mobile)
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.42, 0.38, 0.36)
	cs.shape = b
	cs.position = Vector3(0.0, 0.19, 0.0)
	corpo.add_child(cs)
	add_child(corpo)
	corpo.position = DOVE
	corpo.rotation.y = tv.rotation.y
	add_child(_cavo())
	_stampo()
	_scena = get_parent().get_node_or_null(^"Gioco/RisveglioSqualo") as RisveglioSqualo
	set_process(_scena != null)


## Si spegne nei primi istanti della scena: la riga si chiude in un punto, il punto muore, il fosforo resta un poco.
func _process(_delta: float) -> void:
	if not is_instance_valid(_scena) or not _scena.in_corso():
		return
	var t := _scena._t
	var p := 1.0 - smoothstep(0.0, 1.45, t)
	_mat.set_shader_parameter(&"punto", p)
	_mat.set_shader_parameter(&"bagliore", exp(-maxf(t, 0.0) / 1.2))
	_luce.visible = t < 3.0
	_luce.light_energy = 1.1 * exp(-maxf(t, 0.0) / 0.5)
	if t > 6.0:
		_luce.visible = false
		set_process(false)


## Dov'era il televisore: polvere tutto intorno e un rettangolo pulito.
func _stampo() -> void:
	var img := Image.create(96, 84, false, Image.FORMAT_RGBA8)
	var r := FastNoiseLite.new()
	r.seed = 7
	r.frequency = 0.11
	for y in 84:
		for x in 96:
			var u := Vector2(absf(x - 47.5) / 48.0, absf(y - 41.5) / 42.0)
			var g := 0.5 + 0.5 * r.get_noise_2d(x, y)
			var fuori := 1.0 - smoothstep(0.62, 1.0, u.length() * 0.86 + 0.22 * (g - 0.5))
			var pulito := smoothstep(0.0, 0.035, maxf(u.x - 0.60, u.y - 0.60))
			img.set_pixel(x, y, Color(1, 1, 1, fuori * pulito * (0.65 + 0.35 * g)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.145, 0.115, 0.95)
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	var q := PlaneMesh.new()
	q.size = Vector2(0.78, 0.70)
	var mi := MeshInstance3D.new()
	mi.name = "StampoPolvere"
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = STAMPO


static func _cavo() -> MeshInstance3D:
	var c := Curve3D.new()
	for i in CAVO.size():
		var prima := CAVO[maxi(i - 1, 0)]
		var dopo := CAVO[mini(i + 1, CAVO.size() - 1)]
		var tg := (dopo - prima) * 0.18
		c.add_point(CAVO[i], -tg, tg)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 520
	var lati := 6
	var lungo := c.get_baked_length()
	st.set_color(Color(0.92, 0.30, 0.04))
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
	# la presa e la spina, nella stessa mesh: [misura, dove, colore]
	var base := (n + 1) * lati
	for pezzo: Array in [[Vector3(0.085, 0.085, 0.018), Vector3(0.0, 0.0, -0.009), Color(0.62, 0.60, 0.54)], [Vector3(0.034, 0.044, 0.034), Vector3(0.0, -0.012, -0.035), Color(0.03, 0.03, 0.03)]]:
		var scatola := BoxMesh.new()
		scatola.size = pezzo[0]
		var a := scatola.get_mesh_arrays()
		st.set_color(pezzo[2])
		for v in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			st.set_normal(a[Mesh.ARRAY_NORMAL][v])
			st.add_vertex(PRESA + (pezzo[1] as Vector3) + (a[Mesh.ARRAY_VERTEX][v] as Vector3))
		for v: int in a[Mesh.ARRAY_INDEX]:
			st.add_index(base + v)
		base += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var mi := MeshInstance3D.new()
	mi.name = "CavoArancione"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.45
	mi.material_override = m
	return mi
