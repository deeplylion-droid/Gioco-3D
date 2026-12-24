class_name ReservoirGauge
extends Node3D
## Finestrella del serbatoio sulla pistola ad acqua: un cilindro di plastica trasparente con
## dentro l'acqua che sale e scende insieme al serbatoio dello zaino. Ha il colore dell'acqua del serbatoio (WaterMix). Va
## messo dentro la scena della lancia: trova da solo lo zaino del giocatore. Il cilindro è lungo l'asse Z del nodo
## (orizzontale) o lungo Y.
##
## Il pelo pende per tre motivi, sommati (build di stupore, interfaccia 3): la nave (Nave.giu), lo sciabordio della lancia, e
## LEI. Se porti la sua acqua (WaterMix.VIVA), il pelo s'inclina sempre verso dove sta: è una bussola che nessuno spiega e
## che non mente mai. Oltre 14 m niente, sotto 4 m tutto; si raddrizza quando lei spegne la tanica.
## [member tira] falso: come nella 0.6.1. Dove lei si vede sempre (lo show) la zona mette [member tira_zona] a zero.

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

static var tira := true
static var tira_zona := 1.0
## Il pelo: inclinazione massima e minima leggibile (gradi), fin dove la sente e da dove è piena (m).
const GRADI := Vector2(14.0, 38.0)
const DISTANZE := Vector2(14.0, 4.0)
## La molla del pelo: rad/s e smorzamento.
const MOLLA := 9.0
const SMORZA := 0.25

var fill := 1.0
## Quanto tira lei adesso (0-1) e il «su» del pelo: per i test.
var tirato := 0.0
var su := Vector3.UP

var _su_v := Vector3.ZERO
var _dove := Vector3.INF
var _vel := Vector3.ZERO
var _scossa := Vector3.ZERO
var _agitata := 0.0
var _tempo := 0.0
var _water_mat: ShaderMaterial
var _pack: WaterPack
var _shown := 1.0
var _tacca_mat: StandardMaterial3D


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


## Il materiale dell'acqua dentro (LanternaViva ci fa battere la luce).
func materiale_dell_acqua() -> ShaderMaterial:
	return _water_mat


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
	var half := (radius * 0.82 if horizontal else length * 0.47) * global_basis.y.length()
	var quota := -half + 2.0 * half * _shown
	if _shown <= 0.002:
		quota = -10.0
	_muovi_pelo(minf(delta, 0.05))
	# (il piano passa dall'asse del tubo alla quota giusta: comunque penda, il livello si legge come prima)
	var centro := global_position + Vector3(0.0, quota, 0.0)
	var asse := global_basis.y.normalized()
	if not horizontal and asse.y > 0.35 and quota > -1.0:
		centro = global_position + asse * (quota / asse.y)
	_water_mat.set_shader_parameter(&"centro", centro)
	_water_mat.set_shader_parameter(&"normale", su)
	_water_mat.set_shader_parameter(&"tempo", _tempo)
	_water_mat.set_shader_parameter(&"bolle", clampf(0.12 + _agitata * 0.5 + tirato * 0.4, 0.0, 1.0))
	# (sotto la tacca del quasi vuoto l'acqua pulsa piano: la sua luce propria sale e scende)
	if tacca_quasi_vuoto > 0.0:
		var basso := _shown < tacca_quasi_vuoto and _shown > 0.002
		var viva := _parte_viva()
		var lume := LanternaViva.attuale.luce if LanternaViva.attuale else 1.0
		# (l'acqua chiara non è una lampada: 0,12, prima 0,35. La sua sì, e batte con la tanica)
		var e := lerpf(0.12, 0.95 * lume, clampf(viva * 1.6, 0.0, 1.0)) + (0.30 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if basso else 0.0)
		_water_mat.set_shader_parameter(&"emission_energy", e)
		if _tacca_mat:
			var vuoto := _shown <= 0.002
			_tacca_mat.emission_energy_multiplier = (0.3 + 1.4 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0035))) if vuoto else 0.4


## Quanta della sua acqua c'è nel tubicino (0-1).
func _parte_viva() -> float:
	return WaterMix.frazione(_pack.water_mix, WaterMix.VIVA) if _pack and _shown > 0.002 else 0.0


## Il «su» del pelo: una molla verso il contrario della gravità che sente il liquido.
func _muovi_pelo(delta: float) -> void:
	if delta <= 0.0:
		return
	_tempo += delta
	# lo sciabordio: quanto accelera la lancia, senza i salti (teletrasporti, camera che scatta)
	var qui := global_position
	if _dove == Vector3.INF or qui.distance_to(_dove) > 1.0:
		_dove = qui
		_vel = Vector3.ZERO
		_scossa = Vector3.ZERO
	var v := (qui - _dove) / delta
	_dove = qui
	var a := ((v - _vel) / delta).limit_length(9.0)
	_vel = v
	_scossa = _scossa.lerp(a, 1.0 - exp(-14.0 * delta))
	_agitata = maxf(move_toward(_agitata, 0.0, delta * 0.7), clampf(_scossa.length() / 9.0, 0.0, 1.0))
	var g := Nave.giu * 9.8 - _scossa * 0.6 + _verso_lei(delta) * 9.8
	var verso := -g.normalized()
	_su_v += ((verso - su) * MOLLA * MOLLA - _su_v * 2.0 * SMORZA * MOLLA) * delta
	su = (su + _su_v * delta).normalized()


## La spinta di lei sul pelo, in pianta: verso la sua luce, lunga la tangente dell'inclinazione voluta. Il liquido si alza
## dalla sua parte.
func _verso_lei(delta: float) -> Vector3:
	var voluto := 0.0
	var dir := Vector3.ZERO
	if tira and _parte_viva() > 0.02 and not (LanternaViva.attuale and LanternaViva.attuale.spenta):
		var lei := dove_lei()
		if lei != Vector3.INF:
			dir = lei - global_position
			dir.y = 0.0
			voluto = smoothstep(DISTANZE.x, DISTANZE.y, dir.length()) * tira_zona
			dir = dir.normalized()
	# (sale piano, in un secondo; quando lei spegne la tanica cade in due decimi)
	tirato = move_toward(tirato, voluto, delta / (0.2 if voluto < tirato and _spenta() else 1.0))
	if dir != Vector3.ZERO:
		_dir_lei = dir
	if tirato <= 0.001:
		return Vector3.ZERO
	var gradi := lerpf(GRADI.x, GRADI.y, tirato) * smoothstep(0.0, 0.12, tirato)
	return _dir_lei * tan(deg_to_rad(gradi))


var _dir_lei := Vector3.ZERO


func _spenta() -> bool:
	return LanternaViva.attuale != null and LanternaViva.attuale.spenta


## Dov'è la sua luce adesso, o INF se non c'è: la stessa fonte delle gocce sugli occhi. Il cervello di lei (autoload Lei)
## se lo dice, se no lo specchio d'acqua più vicino a lei.
static func dove_lei() -> Vector3:
	var albero := Engine.get_main_loop() as SceneTree
	var mente := albero.root.get_node_or_null(^"Lei")
	if mente and &"punto_luce" in mente and float(mente.get(&"vicinanza")) > 0.0:
		return mente.get(&"punto_luce")
	return Nave.richiamo if Nave.richiamo_quanto > 0.0 else Vector3.INF
