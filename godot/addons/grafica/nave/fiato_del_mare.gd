class_name FiatoDelMare
extends Node3D
## La scena «il mare trattiene il fiato»: per qualche secondo la pioggia resta appesa a mezz'aria in tutta la sala, le onde
## si bloccano contro gli oblò, le lampade restano storte, nessun suono. Solo lei si muove, e il suo rosa passa di goccia
## in goccia. Il giocatore può camminare: le gocce gli si rompono addosso e resta la sua strada. Una volta sola, e si
## libera da sé. La fa partire [method SalaNave.trattieni_il_fiato].

const GOCCE := 5000
const PASSO := 0.3
const PUNTI := 24

var lei: Node3D
var secondi := 6.0
## Se vero gira da sé lo sguardo rosa da una parte all'altra; se no segue il +Z di [member lei].
var sguardo_da_se := true
var gocce_rotte := 0

var _mat: ShaderMaterial
var _strada := PackedVector4Array()
var _punti := 0
var _t := 0.0
var _finito := false


func _ready() -> void:
	name = "FiatoDelMare"
	_strada.resize(PUNTI)
	var p := GameState.player
	var cam := get_viewport().get_camera_3d()
	var qui: Vector3 = p.global_position if p else (cam.global_position - Vector3.UP * 1.6 if cam else Vector3.ZERO)
	global_position = Vector3(qui.x, qui.y - 1.0, qui.z)
	var caso := RandomNumberGenerator.new()
	caso.seed = 23
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = [GOCCE / 3, GOCCE * 2 / 3, GOCCE][clampi(int(Grafica.valore("particelle")), 0, 2)]
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(caso.randf(), caso.randf(), caso.randf(), caso.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://addons/grafica/nave/perle.gdshader")
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.custom_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 9, 28))
	add_child(mi)
	Nave.richiamo_di = lei
	Nave.fiato_mare.connect(_su_fiato)
	Nave.trattieni(secondi)
	Audio.silenzio(secondi, -60.0)
	_passo(qui)


func _su_fiato(trattenuto: bool) -> void:
	if not trattenuto:
		_finito = true
		Nave.colpo.emit(0.7)       # ricade tutto insieme


func _process(delta: float) -> void:
	_t += delta
	var p := GameState.player
	if p and is_instance_valid(p) and Nave.ritmo < 0.5:
		var qui: Vector3 = p.global_position
		if _punti == 0 or _ultimo().distance_to(qui) > PASSO:
			_passo(qui)
			gocce_rotte += 1
			Audio.suona(&"goccia_pavimento", qui + Vector3(randf_range(-0.3, 0.3), randf_range(0.9, 1.7), randf_range(-0.3, 0.3)), -12.0, randf_range(1.5, 2.1))
	if is_instance_valid(lei):
		var g := lei.global_basis.z
		if sguardo_da_se:
			# da 1 a 5 secondi, piano, da una parte all'altra
			g = g.rotated(Vector3.UP, sin(smoothstep(1.0, 5.0, _t) * TAU) * 1.1)
		_mat.set_shader_parameter("sguardo", g.normalized())
	if _finito and Nave.ritmo >= 1.0:
		queue_free()


func _ultimo() -> Vector3:
	var v := _strada[(_punti - 1) % PUNTI]
	return Vector3(v.x, v.y, v.z)


func _passo(qui: Vector3) -> void:
	_strada[_punti % PUNTI] = Vector4(qui.x, qui.y, qui.z, 1.0)
	_punti += 1
	_mat.set_shader_parameter("strada", _strada)


func _exit_tree() -> void:
	if Nave.richiamo_di == lei:
		Nave.richiamo_di = null
	if not _finito:
		Nave.lascia_andare()
