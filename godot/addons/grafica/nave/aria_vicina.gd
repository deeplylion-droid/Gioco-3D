class_name AriaVicina
extends Node3D
## L'aria di ogni stanza, attorno a chi guarda: granelli nella luce e, nelle zone fredde, il fiato. Una sola per tutto il
## gioco: la crea Nave, e quanta ce n'è lo dice la ZonaNave (aria, fredda). Costa due chiamate di disegno.
##   Nave.aria_vicina.respira()             il fiato esce adesso (chi ha un respiro suo lo chiama a ogni espirazione)
##   Nave.aria_vicina.di_altri(p, verso)    una nuvoletta di fiato, e lì non c'è nessuno

const GRANELLI := 220
const RESPIRO := 3.5
const SCATOLA := Vector3(5, 3, 5)

var _polvere: MultiMeshInstance3D
var _mat: ShaderMaterial
var _fiati: Array[MultiMeshInstance3D] = []
var _eta := [10.0, 10.0]
var _quanta := 0.0
var _freddo := 0.0
var _deriva := Vector3.ZERO
var _tinta := Color(0.85, 0.82, 0.75)
var _viva := 1.0
var _prossimo := 1.0
var _guidato := 0.0


func _ready() -> void:
	name = "AriaVicina"
	_polvere = _multi(preload("res://addons/grafica/nave/aria_vicina.gdshader"), GRANELLI, 3)
	_polvere.multimesh.visible_instance_count = GRANELLI
	# (senza la luce del lampo: granelli minuscoli e molto luminosi mandano in crisi il TAA, come il Pulviscolo)
	Strati.metti(_polvere, 1 << 19)
	var luce := preload("res://addons/grafica/nave/polvere_luce.gd").new()
	luce.name = "PolvereLuce"
	add_child(luce)
	_mat = _polvere.material_override
	_mat.set_shader_parameter("scatola", SCATOLA)
	for i in 2:
		_fiati.append(_multi(preload("res://addons/grafica/nave/fiato.gdshader"), 10, 5 + i))


func _multi(shader: Shader, quanti: int, seme: int) -> MultiMeshInstance3D:
	var caso := RandomNumberGenerator.new()
	caso.seed = seme
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = quanti
	for i in quanti:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(caso.randf(), caso.randf(), caso.randf(), caso.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = shader
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	mi.visible = false
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var dt: float = delta * Nave.ritmo
	var z: ZonaNave = Nave.zona
	_quanta = move_toward(_quanta, Nave.aria if Nave.attiva else 0.0, delta * 0.4)
	_freddo = move_toward(_freddo, 1.0 if z and z.fredda else 0.0, delta * 0.5)
	_polvere.visible = _quanta > 0.01
	if _polvere.visible:
		_polvere.global_position = cam.global_position
		_tinta = _tinta.lerp(z.tinta if z else Color(0.85, 0.82, 0.75), minf(delta * 0.6, 1.0))
		_viva = move_toward(_viva, 0.0 if z and z.aria_ferma else 1.0, delta * 0.5)
		_mat.set_shader_parameter("tinta", _tinta)
		_mat.set_shader_parameter("viva", _viva)
		var corre: Vector3 = Nave.giu * lerpf(0.008, 0.03, _viva)
		if Nave.richiamo_quanto > 0.05:
			corre += (Nave.richiamo - cam.global_position).normalized() * 0.55 * Nave.richiamo_quanto
		_deriva += corre * dt
		_mat.set_shader_parameter("deriva", _deriva)
		_mat.set_shader_parameter("quanta", _quanta)
		var livello := int(Grafica.valore("particelle"))
		_polvere.multimesh.visible_instance_count = [GRANELLI / 2, GRANELLI * 3 / 4, GRANELLI][clampi(livello, 0, 2)]
	_guidato = maxf(_guidato - dt, 0.0)
	_prossimo -= dt
	if _freddo > 0.3 and _prossimo <= 0.0 and _guidato <= 0.0:
		_soffia_io(cam)
	for i in 2:
		_eta[i] += dt
		_fiati[i].visible = _eta[i] < 2.6
		if _fiati[i].visible:
			(_fiati[i].material_override as ShaderMaterial).set_shader_parameter("eta", _eta[i])


func _soffia_io(cam: Camera3D) -> void:
	_prossimo = RESPIRO
	var b := cam.global_basis
	_soffia(0, cam.global_position - b.y * 0.13 - b.z * 0.1, (-b.z * 0.9 - b.y * 0.35).normalized(), _freddo)


## Il fiato del giocatore, a tempo col suo respiro: da quando qualcuno lo chiama il ritmo è il suo.
func respira() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and _freddo > 0.3:
		_soffia_io(cam)
	_guidato = 9.0


## Una nuvoletta di fiato in [param punto] (nel mondo): qualcuno respira lì.
func di_altri(punto: Vector3, verso := Vector3.FORWARD) -> void:
	_soffia(1, punto, verso.normalized(), 1.6)


func _soffia(i: int, da: Vector3, verso: Vector3, quanto: float) -> void:
	_eta[i] = 0.0
	var m := _fiati[i].material_override as ShaderMaterial
	m.set_shader_parameter("da", da)
	m.set_shader_parameter("verso", verso)
	m.set_shader_parameter("quanto", quanto)
	_fiati[i].global_position = da
