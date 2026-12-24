class_name SciaViva
extends Node3D
## Dove si prende l'acqua viva. Dove passa lei (la luce rosa di AcquaDiLei) un po' di lei resta nell'acqua per 40 s: una
## scia che si vede a pelo d'acqua e si beve aspirando lì. Un nodo solo, figlio dello zaino.
##   SciaViva.lascia(punto, litri, durata)     # chiunque: un tuffo, un bocciolo, una vena rotta. Il punto sta a pelo d'acqua
##   SciaViva.bevi(punto, litri) -> float      # quanti litri vivi si prendono aspirando lì (lo chiama WaterPack)
## Anche la bava a terra (BavaRosa) si beve: un litro al metro, e il nastro si ritira. Ci pensa SorgenteBava.

const DURA := 40.0
## Un segno ogni tanto lungo la strada di lei (m), coi suoi litri.
const PASSO := 0.9
const LITRI := 1.4
## Da quanto lontano, sul pelo dell'acqua, si beve un segno (m).
const RAGGIO := 1.3
const QUANTI := 48

static var _segni: Array = []
static var _ora := 0.0

var _mm: MultiMeshInstance3D
var _ultimi := {}
var _t := 0.0


static func lascia(punto: Vector3, litri := LITRI, durata := DURA) -> void:
	if not LanternaViva.acqua_viva:
		return
	_segni.append({"p": punto, "l": litri, "pieno": litri, "nato": _ora, "dura": durata, "seme": randf()})
	if _segni.size() > QUANTI:
		_segni.pop_front()


static func bevi(punto: Vector3, litri: float) -> float:
	if not LanternaViva.acqua_viva:
		return 0.0
	var preso := 0.0
	for s: Dictionary in _segni:
		if preso >= litri:
			break
		var d := Vector2(s.p.x - punto.x, s.p.z - punto.z).length()
		if d > RAGGIO or absf(s.p.y - punto.y) > 1.0:
			continue
		var q := minf(litri - preso, s.l)
		s.l -= q
		preso += q
	return preso


## Litri vivi che si possono bere vicino a [param punto] (per gli aiuti e i test).
static func litri_vicino(punto: Vector3, raggio := RAGGIO) -> float:
	var t := 0.0
	for s: Dictionary in _segni:
		if s.p.distance_to(punto) <= raggio:
			t += s.l
	return t


static func svuota() -> void:
	_segni.clear()


func _ready() -> void:
	name = "SciaViva"
	svuota()
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := PlaneMesh.new()
	q.size = Vector2(2.1, 2.1)
	var m := ShaderMaterial.new()
	m.shader = load("res://addons/grafica/scia_viva.gdshader")
	m.set_shader_parameter(&"colore", LanternaViva.LUCE)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = QUANTI
	mm.visible_instance_count = 0
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 200, 1000))
	add_child(_mm)
	get_tree().node_added.connect(_nuovo)
	_cerca_bave.call_deferred()


func _cerca_bave() -> void:
	if is_inside_tree():
		for n in get_tree().root.find_children("*", "BavaRosa", true, false):
			_nuovo(n)


func _nuovo(n: Node) -> void:
	if n is BavaRosa and n.get_node_or_null(^"SorgenteBava") == null:
		# (interno: BavaRosa.costruisci toglie tutti i figli che vede)
		n.add_child.call_deferred(SorgenteBava.new(), false, Node.INTERNAL_MODE_BACK)


func _physics_process(delta: float) -> void:
	_ora += delta
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		_segui_lei()
	_segni = _segni.filter(func(s: Dictionary) -> bool: return _ora - s.nato < s.dura and s.l > 0.02)


func _segui_lei() -> void:
	for n in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
		var a := n as AcquaDiLei
		if a == null or not (a.in_giro() or a.fase in [AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE]) or not a.in_acqua(a.punto_luce):
			continue
		var p := a.punto_luce
		if p.distance_to(_ultimi.get(a, Vector3.INF)) < PASSO:
			continue
		_ultimi[a] = p
		# (la luce passa mezzo metro sotto il pelo: il segno sta a galla)
		var pelo := a.pelo if not is_nan(a.pelo) else p.y + 0.6
		lascia(Vector3(p.x, pelo, p.z))


func _process(_delta: float) -> void:
	var mm := _mm.multimesh
	mm.visible_instance_count = _segni.size()
	for i in _segni.size():
		var s: Dictionary = _segni[i]
		var eta: float = _ora - s.nato
		var k := smoothstep(0.0, 1.5, eta) * (1.0 - smoothstep(s.dura * 0.6, s.dura, eta)) * sqrt(s.l / s.pieno)
		var b := Basis(Vector3.UP, s.seme * TAU).scaled(Vector3.ONE * lerpf(0.7, 1.15, clampf(eta / s.dura, 0.0, 1.0)))
		mm.set_instance_transform(i, Transform3D(b, s.p + Vector3.UP * (0.015 + 0.004 * i / QUANTI)))
		mm.set_instance_custom_data(i, Color(k, s.seme, 0.0, 0.0))
