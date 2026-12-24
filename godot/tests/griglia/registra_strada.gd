extends Node
## La griglia: registra le viste della strada, dagli occhi del giocatore, mentre test_strada.gd la cammina da solo.
## Una vista ogni PASSO metri, nel verso in cui si cammina; un salto più lungo di 2 m è un teletrasporto e non conta.
## Scrive una riga per vista: x y z yaw (occhi, gradi, yaw 0 verso -z). Senza schermo.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/griglia/registra_strada.gd <uscita.txt>

const PASSO := 3.0
var _f: FileAccess
var _prima := Vector3.INF
var _ultima := Vector3.INF


func _ready() -> void:
	_f = FileAccess.open(OS.get_cmdline_user_args()[1], FileAccess.WRITE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var t: Node = (load("res://tests/test_strada.gd") as GDScript).new()
	t.name = "Strada"
	add_child(t)


func _physics_process(_d: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not p.is_inside_tree() or not p.input_enabled:
		return
	var q := p.global_position
	var mosso := _prima.distance_to(q) if _prima != Vector3.INF else 0.0
	var verso := q - _prima if _prima != Vector3.INF else Vector3.ZERO
	_prima = q
	if mosso > 2.0:
		_ultima = Vector3.INF
		return
	if mosso < 0.01 or (_ultima != Vector3.INF and _ultima.distance_to(q) < PASSO):
		return
	_ultima = q
	_f.store_line("%.2f %.2f %.2f %.0f" % [q.x, q.y + 1.6, q.z, rad_to_deg(atan2(-verso.x, -verso.z))])
	_f.flush()
