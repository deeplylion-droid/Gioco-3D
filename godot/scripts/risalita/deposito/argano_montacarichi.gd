class_name ArganoMontacarichi
extends Interactable
## L'argano sul muro della passerella nord: chiama il montacarichi, che scende in mezzo minuto con le sue lampadine da festa. Fa
## rumore, e lei lo sente (SensoDiLei): cercherà per prima lì. Si può tirare di nuovo ogni volta che la cabina è su.

var montacarichi: Montacarichi
var _ruota: Node3D
var _gira := 0.0


func _init() -> void:
	super()
	prompt = "Gira l'argano"
	gesto = &"volantino"


func _ready() -> void:
	var ferro := Superfici.nudo("metallo_grezzo")
	var rosso := Superfici.materiale("vernice_rossa", DepositoPremi.ZONA)
	# la piastra sul muro (la faccia è verso +z), il perno, la ruota a sei razze
	for d in [[Vector3(0.24, 0.30, 0.02), Vector3(0, 0, 0.01), ferro], [Vector3(0.05, 0.05, 0.103), Vector3(0, 0, 0.0715), ferro], [Vector3(0.012, 1.06, 0.012), Vector3(0.07, 0.67, 0.012), ferro]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Superfici.scatola(d[0])
		mi.position = d[1]
		mi.material_override = d[2]
		mi.name = "Pezzo_%d" % get_child_count()
		add_child(mi)
	_ruota = Node3D.new()
	_ruota.name = "Ruota"
	_ruota.position = Vector3(0, 0, 0.13)
	add_child(_ruota)
	_ruota.set_meta(&"raggio", 0.15)
	mano_su = _ruota
	var t := TorusMesh.new()
	t.inner_radius = 0.135
	t.outer_radius = 0.165
	t.rings = 28
	t.ring_segments = 8
	var cerchio := MeshInstance3D.new()
	cerchio.name = "Cerchio"
	cerchio.mesh = t
	cerchio.rotation.x = PI * 0.5
	cerchio.material_override = rosso
	_ruota.add_child(cerchio)
	for i in 3:
		var r := MeshInstance3D.new()
		r.name = "Razza%d" % i
		r.mesh = Superfici.scatola(Vector3(0.29, 0.018, 0.014))
		r.rotation.z = PI * i / 3.0
		r.material_override = rosso
		_ruota.add_child(r)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.45, 0.45, 0.3)
	f.shape = b
	f.position.z = 0.12
	add_child(f)


func can_interact(by: Node) -> bool:
	return enabled and by is Player and montacarichi != null and montacarichi.chiamabile()


func get_prompt(by: Node) -> String:
	return prompt if can_interact(by) else ""


func _on_interact(_by: Node) -> void:
	_gira = 1.0
	montacarichi.chiama()
	Audio.suona(&"cancello_ruota", global_position, 2.0)
	SensoDiLei.rumore(global_position, 0.9, &"leva", 20.0)


func _process(delta: float) -> void:
	if _gira > 0.0:
		_gira = maxf(0.0, _gira - delta / 1.6)
		_ruota.rotation.z -= delta * 7.0 * _gira
