class_name DiceNo
extends Node
## Il bambino col cubo dietro la grata del J4: guarda il foglio dell'alba con la sua firma sopra, guarda te, e scuote la testa. No, no, no.
## Si aggiunge come figlio di un Bambino (cubo) e gli si dà il foglio.

signal detto

@export var foglio: Node3D
## Da quanto vicino comincia (m), e ogni quanto lo ripete se resti lì (s).
@export var vicino := 3.4
@export var ogni := 7.0

var _pose: Array[PosaCoro] = []
var _t := 0.0
var _suonato := 0


func _ready() -> void:
	for sk: Skeleton3D in get_parent().find_children("*", "Skeleton3D", true, false):
		var p := PosaCoro.new()
		sk.add_child(p)
		_pose.append(p)


func _process(delta: float) -> void:
	var g := GameState.player
	if g == null or not is_instance_valid(g) or foglio == null:
		return
	var io := get_parent() as Node3D
	if _t <= 0.0 and io.global_position.distance_to(g.global_position) > vicino:
		return
	_t += delta
	if _t > ogni:
		_t = 0.0
		_suonato = 0
		return
	# 0-1,1 s il foglio · 1,1-1,9 te · 1,9-3,7 tre no · poi ti guarda fermo
	var occhi := g.get_eye_position()
	var mira := foglio.global_position.lerp(occhi, smoothstep(1.1, 1.6, _t))
	var testa := io.global_position + Vector3.UP * 0.95
	var lato := (occhi - testa).cross(Vector3.UP).normalized()
	var s := clampf((_t - 1.9) / 1.8, 0.0, 1.0)
	mira += lato * sin(s * TAU * 3.0) * 0.62 * sin(s * PI) ** 0.4 * (occhi - testa).length()
	var peso := smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(ogni - 1.2, ogni - 0.2, _t))
	for p in _pose:
		p.mira = mira
		p.guarda = peso
	var no := int(s * 6.0)
	if s > 0.0 and s < 1.0 and no > _suonato:
		_suonato = no
		Audio.suona(&"nave_tic", testa, -8.0, 1.5)
	if s >= 1.0 and _suonato < 99:
		_suonato = 99
		detto.emit()
