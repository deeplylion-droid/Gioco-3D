extends Node
## (di lavoro, non da registrare) le lampade vicino a un punto del corridoio del personale, con lei all'oblò.
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	Game.pause_on_focus_loss = false
	Engine.set_meta(&"risalita_subito", true)
	GameState.luci = GameState.Luci.BLACKOUT
	var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	add_child(ris)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	for i in 20:
		await get_tree().process_frame
	var o := ris.find_child("ObloPersonale", true, false) as ObloLei
	o.set_process(false)
	p.teleport(Vector3(-34.35, -5.4, 50.45))
	for i in 4:
		await get_tree().process_frame
	p.look_at_point(o.global_position + Vector3.DOWN * 0.1)
	o._mostra()
	for i in 90:
		await get_tree().process_frame
	print("fov ", p.camera.fov, " occhi ", p.get_eye_position())
	# il punto dello schermo (1000,615) su 1280x720 e dove tocca il muro
	var c := p.camera
	var b := p.get_aim_basis()
	var f := 360.0 / tan(deg_to_rad(c.fov) * 0.5)
	for q in [Vector2(1000, 615), Vector2(1215, 600), Vector2(968, 410)]:
		var d := (b * Vector3(q.x - 640.0, 360.0 - q.y, -f)).normalized()
		var e := p.get_eye_position()
		print("schermo ", q, " direzione ", d, " sul muro z=48.1: ", e + d * ((48.1 - e.z) / d.z), " a terra: ", e + d * ((-5.4 - e.y) / d.y))
	var punto := Vector3(-35.4, -5.15, 48.2)
	var l := get_tree().root.find_children("*", "Light3D", true, false)
	l.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(punto) < y.global_position.distance_to(punto))
	for x: Light3D in l.slice(0, 40):
		print("%s  %s  dist %.2f  vis %s  e %.2f  portata %.1f  colore %s  ombra %s  proiettore %s" % [x.get_path(), x.global_position.snappedf(0.01), x.global_position.distance_to(punto),
				x.is_visible_in_tree(), x.light_energy, x.get_param(Light3D.PARAM_RANGE), x.light_color, x.shadow_enabled, x.light_projector])
	get_tree().quit()
