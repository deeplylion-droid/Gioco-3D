class_name ScarpeInFila
extends Interactable
## Le tue scarpe (docs/visione/reparti/apertura.md, 3.6). Fin qui hai camminato scalzo. Sotto la panca degli spogliatoi, sei paia
## di stivaletti in fila, dal più grande al più piccolo, le punte al muro; in fondo un settimo paio, da adulto: il tuo, coi lacci
## già annodati. E: ti siedi, te le infili, ti rialzi, e da qui hai un passo. Nella fila resta il posto vuoto.
## Chi non le vede se le ritrova ai piedi lo stesso: appena è lontano e non guarda. Muoversi mentre si è seduti fa alzare subito.
## Sta negli interni come innesto (innesti/interni/30_apertura_scarpe.tscn). Ritorno: ScarpeInFila.scalzo = false.

static var scalzo := true

const STIVALETTO := preload("res://assets/tecnici/cuore/stivaletto.glb")
## Davanti alle panche est degli spogliatoi, le punte al filo dei piedi della panca (spazio degli interni): la fila va lungo z.
const PANCA_X := 9.02
const PRIMA_Z := -4.45
## Un paio sotto ogni telo di SeiSullaPanca (stesso passo).
const PASSO_Z := 0.50
## Quanto sono alti i sei paia (m), dal più grande al più piccolo; poi il tuo.
const ALTI := [0.200, 0.186, 0.174, 0.160, 0.148, 0.134]
const TUO := 0.285
## Un colore per bambino (gomma, tenuta un poco viva nel buio degli spogliatoi). L'arancione sei tu.
const COLORI := [Color(0.88, 0.68, 0.16), Color(0.92, 0.48, 0.60), Color(0.80, 0.16, 0.12), Color(0.26, 0.58, 0.28), Color(0.50, 0.30, 0.72), Color(0.18, 0.40, 0.82), Color(1.0, 0.42, 0.06)]
## Il filo di luce sulle tue: da dove scende (m, rispetto a loro: bassa, da sud-ovest) e quanto è forte.
const LUCE_DA := Vector3(-0.95, 0.72, -0.85)
const LUCE := 2.9
const SEDUTO := 2.4
const LONTANO := 9.0

var prese := false
var _tue: Node3D
var _luce: SpotLight3D
var _seduto_t := -1.0
var _p: Player
var _vicino := false


func _ready() -> void:
	add_to_group(&"persist")
	prompt = "Infilati le scarpe"
	gesto = &"nessuno"
	one_shot = true
	if not scalzo:
		_metti()
	# le sei paia dei bambini in una mesh sola, le tue in un'altra: due disegni invece di quattordici
	var modello := _modello()
	var sei := []
	for i in 6:
		sei.append([Vector3(0.0, 0.0, -i * PASSO_Z), ALTI[i], COLORI[i], i])
	var fila := _paia(modello, sei, 0.012, Color(0.60, 0.46, 0.38))
	fila.name = "SeiPaia"
	add_child(fila)
	fila.position = Vector3(PANCA_X, 0.0, PRIMA_Z)
	_tue = _paia(modello, [[Vector3.ZERO, TUO, COLORI[6], 6]], 0.02, COLORI[6])
	_tue.name = "LeTue"
	add_child(_tue)
	_tue.position = Vector3(PANCA_X, 0.0, PRIMA_Z - 6 * PASSO_Z - 0.10)
	_crea_luce()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.5, 0.45, 0.5)
	cs.shape = b
	cs.position = _tue.position + Vector3(-0.02, 0.2, 0.0)
	add_child(cs)
	_scrivi_passi()


## Lo stivaletto del modello: la mesh, dove sta nel modello, il suo materiale e quanto è alto (m).
static func _modello() -> Dictionary:
	var n := STIVALETTO.instantiate() as Node3D
	var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var d := {"mesh": mi.mesh, "t": mi.transform, "materiale": mi.get_active_material(0), "alto": maxf((mi.transform * mi.get_aabb()).end.y, 0.01)}
	n.free()
	return d


## Le paia [[dove, alto, colore, numero], ...] in una mesh sola, il colore nei vertici. Le punte al muro (verso +x), appena aperte,
## mai due uguali; il sinistro è il destro allo specchio (coi triangoli rigirati, se no prende la luce al contrario).
static func _paia(modello: Dictionary, quali: Array, luce: float, tinta: Color) -> MeshInstance3D:
	var a := (modello.mesh as Mesh).surface_get_arrays(0)
	var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var o_v := PackedVector3Array()
	var o_n := PackedVector3Array()
	var o_u := PackedVector2Array()
	var o_t := PackedFloat32Array()
	var o_c := PackedColorArray()
	var o_i := PackedInt32Array()
	var impronte: Array[AABB] = []
	for q: Array in quali:
		var prima := o_v.size()
		var alto := float(q[1])
		var k := alto / float(modello.alto)
		var i := int(q[3])
		var colore := (q[2] as Color).darkened(0.14)
		for lato in 2:
			var segno := 1.0 if lato == 0 else -1.0
			var gira := Basis(Vector3.UP, PI * 0.5 + (0.07 if lato == 0 else -0.09) + 0.02 * sin(i * 3.1))
			var t := Transform3D(gira * Basis.from_scale(Vector3(k * segno, k, k)), (q[0] as Vector3) + Vector3(0.0, 0.0, -0.27 * segno * alto)) * (modello.t as Transform3D)
			var nb := t.basis.inverse().transposed()
			var da := o_v.size()
			for v in vv.size():
				o_v.append(t * vv[v])
				o_n.append((nb * nn[v]).normalized())
				o_u.append(uv[v])
				o_c.append(colore)
				var tan := (t.basis * Vector3(tg[v * 4], tg[v * 4 + 1], tg[v * 4 + 2])).normalized()
				o_t.append_array([tan.x, tan.y, tan.z, tg[v * 4 + 3] * segno])
			for n in range(0, ix.size(), 3):
				o_i.append_array([da + ix[n], da + ix[n + (1 if lato == 0 else 2)], da + ix[n + (2 if lato == 0 else 1)]])
		var box := AABB(o_v[prima], Vector3.ZERO)
		for v in range(prima, o_v.size()):
			box = box.expand(o_v[v])
		impronte.append(box)
	var fuori := []
	fuori.resize(Mesh.ARRAY_MAX)
	fuori[Mesh.ARRAY_VERTEX] = o_v
	fuori[Mesh.ARRAY_NORMAL] = o_n
	fuori[Mesh.ARRAY_TEX_UV] = o_u
	fuori[Mesh.ARRAY_TANGENT] = o_t
	fuori[Mesh.ARRAY_COLOR] = o_c
	fuori[Mesh.ARRAY_INDEX] = o_i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fuori)
	var m := (modello.materiale as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.emission_enabled = true     # (un filo: gli spogliatoi sono bui)
	m.emission = tinta
	m.emission_texture = m.albedo_texture
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = luce
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.add_child(_ombra(impronte))
	return mi


## Un filo di luce calda, radente, sulle tue e basta: con la sua ombra lunga si vede che poggiano a terra, e che sono lì per te.
func _crea_luce() -> void:
	_luce = SpotLight3D.new()
	_luce.name = "FiloDiLuce"
	_luce.light_color = Color(1.0, 0.66, 0.36)
	_luce.light_energy = LUCE
	_luce.light_specular = 0.6
	_luce.light_size = 0.0
	_luce.spot_range = 2.2
	_luce.spot_angle = 15.0
	_luce.spot_attenuation = 0.6
	_luce.spot_angle_attenuation = 1.4
	_luce.shadow_enabled = true
	_luce.shadow_bias = 0.02
	_luce.shadow_normal_bias = 0.6
	_luce.shadow_blur = 0.7
	_luce.set_meta(&"grafica_priorita_ombra", 0)     # (la sua ombra è il motivo per cui c'è: anche nel preset basso)
	_luce.light_volumetric_fog_energy = 0.4
	_luce.distance_fade_enabled = true
	_luce.distance_fade_begin = 8.0
	_luce.distance_fade_length = 2.0
	_luce.visible = _tue.visible
	add_child(_luce)
	_luce.position = _tue.position + LUCE_DA
	_luce.look_at_from_position(global_transform * _luce.position, _tue.global_position + Vector3(0.0, 0.10, 0.0))


## L'ombra dove toccano terra: la luce degli spogliatoi viene da lontano e senza, col loro filo di luce, sembravano incollate su una foto
## del pavimento (collaudo, 25 dicembre). Una macchia morbida sotto ogni paio, poco più larga di lui.
static func _ombra(impronte: Array[AABB]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: AABB in impronte:
		var c := b.get_center()
		var x := b.size.x * 0.55     # (non sotto i piedi della panca)
		var z := b.size.z * 0.72
		var q := [Vector3(c.x - x, 0.002, c.z - z), Vector3(c.x + x, 0.002, c.z - z), Vector3(c.x + x, 0.002, c.z + z), Vector3(c.x - x, 0.002, c.z + z)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[k])
			st.add_vertex(q[k])
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.78))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.45, Color(0, 0, 0, 0.62))
	var foto := GradientTexture2D.new()
	foto.gradient = g
	foto.fill = GradientTexture2D.FILL_RADIAL
	foto.fill_from = Vector2(0.5, 0.5)
	foto.fill_to = Vector2(1.0, 0.5)
	foto.width = 64
	foto.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = foto
	var mi := MeshInstance3D.new()
	mi.name = "OmbraATerra"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _on_interact(by: Node) -> void:
	_p = by as Player
	if _p == null or prese:
		return
	_seduto_t = 0.0
	_p.siedi(0.98, 0.7)
	Audio.suona(&"stoffa", _tue.global_position)


func _physics_process(delta: float) -> void:
	if prese:
		set_physics_process(false)
		return
	if _seduto_t >= 0.0:
		var prima := _seduto_t
		_seduto_t += delta
		if prima < 1.1 and _seduto_t >= 1.1:
			_metti_ai_piedi()
		var vuole := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
		if _seduto_t >= SEDUTO or (vuole and _seduto_t > 0.3):
			_metti()
			if _p and is_instance_valid(_p):
				_p.alzati()
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var d := p.global_position.distance_to(_tue.global_position)
	if d < 5.0:
		_vicino = true
	elif d > LONTANO and (_vicino or p.has_item(&"zaino_pompa")) and not Vista.vede_punto(_tue.global_position):
		_metti()


func _metti_ai_piedi() -> void:
	if _tue:
		_tue.visible = false
	if _luce:
		_luce.visible = false
	Audio.suona(&"passo_piastrelle", _tue.global_position, -4.0, 0.8)


func _metti() -> void:
	prese = true
	enabled = false
	if _tue:
		_tue.visible = false
	if _luce:
		_luce.visible = false
	_scrivi_passi()


func _scrivi_passi() -> void:
	Audio.scalzo = scalzo and not prese


func _exit_tree() -> void:
	Audio.scalzo = false


func save_state() -> Dictionary:
	return {"prese": prese}


func load_state(d: Dictionary) -> void:
	if bool(d.get("prese", false)):
		_metti()
