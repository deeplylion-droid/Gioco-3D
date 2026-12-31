class_name ColpoLente
extends Colpo
## Colpo 9, «L'occhio nella lente». Lei si è tuffata, sei al sicuro. Aspiri il giallo, il livello scende, e nella parte vuota il
## cilindro fa da lente: un punto rosa. Aspiri ancora, devi. Il punto è un occhio e riempie tutto il vetro, largo due metri. Sbatte
## la palpebra. Fai un passo di lato: niente. Laggiù, sul bordo della piscina, una lucina rosa va sotto.

const RAGGIO := 1.03
const ARCO := 2.5            # rad
const CRESCE := 3.6          # secondi di aspirazione per riempire il vetro
## Il giallo sotto questo livello: alla seconda zainata, quando c'è abbastanza vetro vuoto.
const SOGLIA := 0.62
const LATO := 35.0           # gradi: oltre, non c'è più

var acquario: Node3D         # il WaterTank del giallo
var _occhio: MeshInstance3D
var _mat: ShaderMaterial
var _lucina: OmniLight3D
var _cresce := 0.0
var _t := 0.0
var _batte := -1.0
var _da := Vector3.ZERO      # da dove lo guardava quando è cominciato
var _prima := -1.0
## Dove va sotto la lucina (il bordo nord della piscina, nel mondo).
var bordo := Vector3(2.5, -0.15, -9.0)


func prepara() -> void:
	acceso = acquario != null
	if not acceso:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/regia/occhio_lente.gdshader")
	_occhio = MeshInstance3D.new()
	_occhio.name = "Occhio"
	_occhio.mesh = _mezzo_cilindro(float((acquario.get(&"inner_size") as Vector3).y) - 0.08)
	_occhio.material_override = _mat
	_occhio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_occhio.visible = false
	add_child(_occhio)
	_occhio.global_position = acquario.global_position
	_lucina = OmniLight3D.new()
	_lucina.light_color = Color(1.0, 0.35, 0.6)
	_lucina.omni_range = 3.5
	_lucina.light_energy = 0.0
	_lucina.visible = false
	_lucina.set_meta(&"risveglio_ignora", true)
	add_child(_lucina)
	# (prima del blackout gli acquari sono chiusi: qui non gira niente)
	GameState.luci_cambiate.connect(func(_f: Variant) -> void: set_process(GameState.luci == GameState.Luci.BLACKOUT))
	set_process(GameState.luci == GameState.Luci.BLACKOUT)


## Il lato lontano del vetro: un pezzo di cilindro che guarda verso +Z.
func _mezzo_cilindro(alto: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	for i in N + 1:
		var a := (float(i) / N - 0.5) * ARCO
		for j in 2:
			st.set_uv(Vector2(float(i) / N, 1.0 - j))
			st.add_vertex(Vector3(sin(a) * RAGGIO, 0.04 + alto * j, -cos(a) * RAGGIO))
	for i in N:
		var k := i * 2
		for v in [k, k + 2, k + 1, k + 1, k + 2, k + 3]:
			st.add_index(v)
	return st.commit()


func pronta() -> bool:
	return GameState.luci == GameState.Luci.BLACKOUT and _aspira() and acquario.get(&"suckable") and _pieno() < SOGLIA


func _pieno() -> float:
	return float(acquario.get(&"fill"))


func _aspira() -> bool:
	var g := giocatore()
	return g != null and g.water_pack != null and g.water_pack.is_sucking and g.global_position.distance_to(acquario.global_position) < 4.5


func _process(delta: float) -> void:
	var g := giocatore()
	if g == null or not acceso or acquario == null:
		return
	if not in_corso:
		if fatto() or not Regista.attivo:
			return
		var f := _pieno()
		var scende := _prima >= 0.0 and f < _prima - 0.00001
		_prima = f
		if scende and _aspira():
			annuncia()
			if f < SOGLIA:
				tenta()
		return
	_t += delta
	var cam := Vista.camera()
	if cam == null:
		return
	var verso := (acquario.global_position - cam.global_position) * Vector3(1, 0, 1)
	_occhio.global_rotation.y = atan2(-verso.x, -verso.z)
	var pelo := acquario.global_position.y + _pieno() * float((acquario.get(&"inner_size") as Vector3).y)
	if _aspira() or _prova:
		_cresce = minf(1.0, _cresce + delta / CRESCE)
	_mat.set_shader_parameter(&"grande", smoothstep(0.0, 1.0, _cresce))
	_mat.set_shader_parameter(&"pelo", pelo)
	_mat.set_shader_parameter(&"vuoto", 1.0 - _pieno())
	_mat.set_shader_parameter(&"tempo", _t)
	# ti segue appena, e batte la palpebra una volta, piano
	_mat.set_shader_parameter(&"sguardo", Vector2(sin(_t * 0.7) * 0.3, cos(_t * 0.5) * 0.2))
	if _cresce >= 1.0 and _batte < 0.0:
		_batte = 0.0
	if _batte >= 0.0:
		_batte += delta
	var b := 0.0
	if _batte > 0.9:
		b = smoothstep(0.9, 1.05, _batte) * (1.0 - smoothstep(1.16, 1.5, _batte))
	_mat.set_shader_parameter(&"palpebra", b)
	# un passo di lato (o tanto tempo): non c'è più
	if _t < 0.3:
		_da = verso.normalized()
	var gira := rad_to_deg(verso.normalized().angle_to(_da)) if verso.length() > 0.1 else 0.0
	if _t > 0.3 and (gira > LATO or _t > 16.0 or cam.global_position.distance_to(acquario.global_position) > 7.0 or (_cresce > 0.2 and not Vista.vede(_occhio, 0.0, false))):
		_sparisce()


var _prova := false


func parte() -> void:
	_t = 0.0
	_cresce = 0.0
	_batte = -1.0
	var cam := Vista.camera()
	_da = ((acquario.global_position - cam.global_position) * Vector3(1, 0, 1)).normalized() if cam else Vector3.FORWARD
	_mat.set_shader_parameter(&"forza", 1.0)
	_mat.set_shader_parameter(&"grande", 0.0)
	_occhio.visible = true


func _sparisce() -> void:
	_occhio.visible = false
	_prova = false
	_lucina.global_position = bordo
	_lucina.visible = true
	var t := create_tween()
	t.tween_property(_lucina, ^"light_energy", 1.6, 0.5)
	t.tween_interval(1.4)
	t.tween_property(_lucina, ^"position:y", _lucina.position.y - 1.4, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_lucina, ^"light_energy", 0.0, 1.6)
	t.tween_callback(func():
		_lucina.visible = false
		Audio.suona(&"bagnato_a_terra", bordo, 6.0, 0.7))
	fine()


func pulisci() -> void:
	if _occhio:
		_occhio.visible = false
	if _lucina:
		_lucina.visible = false


func scena_di_prova(g: Player) -> void:
	acquario.set(&"fill", 0.35)
	_prova = true
	g.teleport(acquario.global_position * Vector3(1, 0, 1) + Vector3(-1.2, 0.95, 2.9), 0.0)
	g.look_at_point(acquario.global_position + Vector3.UP * 1.4)
