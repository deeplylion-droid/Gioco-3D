class_name ReservoirGauge
extends Node3D
## Finestrella del serbatoio sulla pistola ad acqua: un cilindro di plastica trasparente con
## dentro l'acqua che sale e scende insieme al serbatoio dello zaino. Il pelo dell'acqua resta
## orizzontale (shader liquid_fill) e ha il colore dell'acqua del serbatoio (WaterMix). Va messo dentro la scena della lancia: trova da solo lo
## zaino del giocatore. Il cilindro è lungo l'asse Z del nodo (orizzontale) o lungo Y.

@export var length := 0.12
@export var radius := 0.02
## Se vero il cilindro è orizzontale (lungo Z), altrimenti verticale (lungo Y).
@export var horizontal := true
@export var water_color := Color(0.32, 0.72, 0.95, 0.88)
@export var plastic_color := Color(0.75, 0.95, 1.0, 0.22)
## Il segno del quasi vuoto: una fascia chiara sul tubicino a questa frazione dell'altezza (0: niente); sotto, l'acqua
## pulsa piano; a serbatoio vuoto la fascia lampeggia lenta (build 0.6.0, voce 16 A: l'acqua rimasta si legge sulla
## lancia; la fascia è chiara perché sulla lancia rossa una rossa non si staccava al buio). Solo col tubicino verticale.
@export var tacca_quasi_vuoto := 0.0
@export var colore_tacca := Color(0.93, 0.9, 0.8)
## La staffa che tiene il tubicino attaccato alla lancia: il punto della lancia (coordinate di questo nodo) a cui
## arriva una piastrina dal fianco del tubicino. Zero: niente staffa.
@export var attacco := Vector3.ZERO

var fill := 1.0

var _water_mat: ShaderMaterial
var _pack: WaterPack
var _shown := 1.0
var _tacca_mat: StandardMaterial3D
var _corpo: Corpo


func _ready() -> void:
	var rot := Vector3(PI * 0.5, 0, 0) if horizontal else Vector3.ZERO
	var plastic := materiale_plastica(plastic_color)
	_add_cylinder(radius, length, rot, plastic)
	_water_mat = materiale_acqua(water_color, 0.97 if tacca_quasi_vuoto > 0.0 else 0.0)
	_add_cylinder(radius * 0.82, length * 0.94, rot, _water_mat)
	# Tappi colorati alle estremità, come sui giocattoli.
	var cap_mat := materiale_tappi()
	for side in [-1.0, 1.0]:
		var cap := _add_cylinder(radius * 1.18, 0.012, rot, cap_mat)
		cap.position = (Vector3(0, 0, side) if horizontal else Vector3(0, side, 0)) * length * 0.5
	if tacca_quasi_vuoto > 0.0 and not horizontal:
		_tacca_mat = materiale_tacca(colore_tacca)
		var tacca := _add_cylinder(radius * 1.12, length * 0.06, rot, _tacca_mat)
		tacca.mesh = _anello(tacca.mesh as CylinderMesh)
		tacca.position = Vector3(0, -length * 0.47 + length * 0.94 * tacca_quasi_vuoto, 0)
	if attacco != Vector3.ZERO and not horizontal:
		# Piastrina dal fianco del tubicino (dentro di 2 mm) fino alla lancia (dentro di 2 mm).
		var oriz := Vector3(attacco.x, 0, attacco.z)
		var lungo := oriz.length() - radius + 0.004
		var staffa := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(lungo, radius * 0.9, radius * 0.7)
		staffa.mesh = b
		staffa.material_override = cap_mat
		staffa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Strati.metti(staffa, 2)
		add_child(staffa)
		var dir := oriz.normalized()
		staffa.basis = Basis(Vector3.UP, atan2(-dir.z, dir.x))
		staffa.position = dir * (radius - 0.002 + lungo * 0.5) + Vector3(0, attacco.y, 0)
	_find_pack.call_deferred()


## I materiali del serbatoio, uguali a quelli che crea [method _ready]: il riscaldamento degli shader li disegna uno
## alla volta dietro la schermata di caricamento (RiscaldamentoShader.materiali). Creati tutti insieme con la lancia
## erano 16 pipeline in un fotogramma, e la luce di lei sul serbatoio ne compilava una a gioco avviato
## (test_riscaldamento_pipeline, 17 dicembre).
static func materiali_campione() -> Array[Material]:
	return [materiale_plastica(Color(0.75, 0.95, 1.0, 0.22)), materiale_acqua(Color(0.32, 0.72, 0.95, 0.88), 0.97),
			materiale_tappi(), materiale_tacca(Color(0.93, 0.9, 0.8))]


static func materiale_plastica(colore: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.12
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.4
	m.use_z_clip_scale = true
	m.z_clip_scale = LanceRig.CLIP_VICINO
	return m


static func materiale_acqua(colore: Color, opacita_min: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/liquid_fill.gdshader")
	m.set_shader_parameter(&"color", colore)
	if opacita_min > 0.0:
		m.set_shader_parameter(&"opacita_min", opacita_min)
	return m


static func materiale_tappi() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.98, 0.55, 0.12)
	m.roughness = 0.45
	m.use_z_clip_scale = true
	m.z_clip_scale = LanceRig.CLIP_VICINO
	return m


static func materiale_tacca(colore: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.emission_enabled = true
	m.emission = colore
	m.emission_energy_multiplier = 0.4
	m.roughness = 0.5
	m.use_z_clip_scale = true
	m.z_clip_scale = LanceRig.CLIP_VICINO
	return m


## Un anello attorno al vetro, non un disco: il cilindro senza tappi, con le facce di fuori e quelle di dentro (dal
## vetro si vede la faccia interna di dietro). Le facce interne sono nella mesh e non nel materiale: col materiale a
## doppia faccia ed emissivo, nella luce rosa di lei all'oblò il motore compilava 1 pipeline "draw" a gioco avviato
## (test_riscaldamento_pipeline e sonda del 18 dicembre).
static func _anello(c: CylinderMesh) -> ArrayMesh:
	c.cap_top = false
	c.cap_bottom = false
	var a := c.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nv := v.size()
	var v2 := v.duplicate()
	v2.append_array(v)
	var n2 := n.duplicate()
	for k in nv:
		n2.append(-n[k])
	var t2 := t.duplicate()
	for k in nv:
		t2.append_array(PackedFloat32Array([-t[k * 4], -t[k * 4 + 1], -t[k * 4 + 2], t[k * 4 + 3]]))
	var uv2 := uv.duplicate()
	uv2.append_array(uv)
	var idx2 := idx.duplicate()
	for k in range(0, idx.size(), 3):
		idx2.append_array(PackedInt32Array([idx[k] + nv, idx[k + 2] + nv, idx[k + 1] + nv]))
	a[Mesh.ARRAY_VERTEX] = v2
	a[Mesh.ARRAY_NORMAL] = n2
	a[Mesh.ARRAY_TANGENT] = t2
	a[Mesh.ARRAY_TEX_UV] = uv2
	a[Mesh.ARRAY_INDEX] = idx2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _add_cylinder(r: float, h: float, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 24
	mi.mesh = m
	mi.rotation = rot
	mi.material_override = mat
	Strati.metti(mi, 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _find_pack() -> void:
	var n := get_parent()
	while n and not (n is Player):
		n = n.get_parent()
	if n:
		_pack = (n as Player).water_pack
	if _pack:
		_pack.tank_changed.connect(_on_tank_changed)
		_pack.water_mix_changed.connect(_on_mix_changed)
		_on_mix_changed(_pack.water_mix)
		_on_tank_changed(_pack.tank_amount, _pack.tank_capacity)
		_shown = fill


func _on_mix_changed(m: Dictionary) -> void:
	_water_mat.set_shader_parameter(&"color", WaterMix.colore(m, water_color))


func _on_tank_changed(amount: float, capacity: float) -> void:
	fill = clampf(amount / maxf(capacity, 0.001), 0.0, 1.0)


func _process(delta: float) -> void:
	if _pack:
		visible = _pack.tank_indicator == WaterPack.TankIndicator.LANCE
	# Il livello segue il serbatoio con un po' di morbidezza (niente scatti).
	_shown = lerpf(_shown, fill, 1.0 - exp(-8.0 * delta))
	# (la lancia in mano è disegnata in scala: Corpo.SCALA_LANCIA)
	var scala := global_basis.y.length()
	var half := (radius * 0.82 if horizontal else length * 0.47) * scala * (1.0 if horizontal else maxf(0.35, absf(global_basis.y.normalized().y)))
	var center_y := global_position.y
	var level := center_y - half + 2.0 * half * _shown
	if _shown <= 0.002:
		level = center_y - 10.0
	_water_mat.set_shader_parameter(&"level_y", level)
	# lo sciabordio: il pelo dell'acqua si inclina attorno al centro del tubicino
	if _corpo == null and _pack:
		_corpo = Corpo.di(_pack.player)
	if _corpo:
		var s := _corpo.sciabordio
		var b := _corpo.global_basis
		var p := b.x * tan(s.x) - b.z * tan(s.y)
		_water_mat.set_shader_parameter(&"pelo", Vector4(p.x, p.z, global_position.x, global_position.z))
	# (sotto la tacca del quasi vuoto l'acqua pulsa piano: la sua luce propria sale e scende)
	if tacca_quasi_vuoto > 0.0:
		var basso := _shown < tacca_quasi_vuoto and _shown > 0.002
		# (0,35 fino alla 0.6.1: nel buio la tanica brillava più del segno e delle lampade)
		var e := 0.17 + (0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if basso else 0.0)
		_water_mat.set_shader_parameter(&"emission_energy", e)
		if _tacca_mat:
			var vuoto := _shown <= 0.002
			_tacca_mat.emission_energy_multiplier = (0.3 + 1.4 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0035))) if vuoto else 0.4
