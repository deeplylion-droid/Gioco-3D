extends Node
## Sonda delle stanze per l'audio: in ogni checkpoint e marker del livello vero stampa il pezzo di scena sotto i piedi, il
## soffitto e quanto è lontano il mondo intorno (24 raggi). Serve a scrivere addons/audio/stanze.json.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/audio/sonda_stanze.gd
const LEVEL := "res://scenes/sala_principale.tscn"


func _ready() -> void:
	_run.call_deferred()


func _raggio(da: Vector3, verso: Vector3, m := 80.0) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(da, da + verso * m, 1)
	return get_viewport().world_3d.direct_space_state.intersect_ray(q)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	get_tree().change_scene_to_file(LEVEL)
	for i in 900:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player:
			break
	await get_tree().create_timer(1.0).timeout
	var liv := get_tree().current_scene
	print("FIGLI ", liv.get_children().map(func(n): return String(n.name)))
	var ris := liv.get_node_or_null(^"Risalita")
	if ris and ris.has_method(&"carica_subito"):
		ris.call(&"carica_subito")
	for i in 40:
		await get_tree().physics_frame
	var posti := []
	for c in liv.find_children("*", "Area3D", true, false):
		if &"spawn_point" in c:
			var sp: Node3D = c.get(&"spawn_point") if c.get(&"spawn_point") else c
			posti.append([String(c.name), sp.global_position])
	for m in liv.find_children("*", "Marker3D", true, false):
		posti.append([String(m.name), (m as Node3D).global_position])
	for pp in posti:
		var o: Vector3 = pp[1] + Vector3.UP * 1.5
		var giu := _raggio(o, Vector3.DOWN, 6.0)
		var su := _raggio(o, Vector3.UP)
		var d := []
		for k in 24:
			var y := 1.0 - 2.0 * (k + 0.5) / 24.0
			var a := k * 2.39996
			var v := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
			var h := _raggio(o, v)
			d.append(o.distance_to(h.position) if h else 80.0)
		d.sort()
		print("POSTO %-26s %-24s su %5.1f  mediana %5.1f  p80 %5.1f | %s" % [pp[0], (pp[1] as Vector3).snapped(Vector3.ONE * 0.1),
			o.distance_to(su.position) if su else 80.0, d[12], d[19], liv.get_path_to(giu.collider) if giu else NodePath("-")])
	get_tree().quit()
