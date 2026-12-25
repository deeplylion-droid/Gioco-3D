class_name ArganoMontacarichi
extends Interactable
## L'argano sul muro della passerella nord: fa scendere il montacarichi, con le sue lampadine da festa. Un colpo di E e gira
## finché gli resti accanto (come quello dello show); se vai a nasconderti la cabina si ferma dov'è, e quando torni riprende da
## lì. Ci vogliono undici secondi di giri: più di quanto lei lasci con una conta sola. Fa rumore, e lei lo sente (SensoDiLei).

var montacarichi: Montacarichi
var _ruota: Node3D
## Più lontano di così smette di girare (m): dietro i ripari si è già fuori.
const VICINO := 1.35
var gira := false
var _rumore := 0.0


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
	return enabled and by is Player and montacarichi != null and not gira and montacarichi.chiamabile()


func get_prompt(by: Node) -> String:
	return prompt if can_interact(by) else ""


func _on_interact(_by: Node) -> void:
	gira = true
	_rumore = 0.0


func _physics_process(delta: float) -> void:
	if not gira:
		return
	var p := GameState.player
	var qui := p != null and is_instance_valid(p) and not GameState.is_dying \
			and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < VICINO
	if not qui or not montacarichi.tira(delta):
		gira = false
		Audio.suona(&"disco_lamiera_colpo", global_position, -8.0, 0.8)
		return
	_ruota.rotation.z -= delta * 2.6
	_rumore -= delta
	if _rumore <= 0.0:
		_rumore = 0.5
		Audio.suona(&"disco_lamiera_colpo", global_position, -9.0, 1.6)
		SensoDiLei.rumore(global_position, 0.9, &"leva", 20.0)
