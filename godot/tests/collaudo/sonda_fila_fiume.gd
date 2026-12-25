extends Node
## Mappa delle collisioni lungo la fila del fiume (per il bagnino di spalle): una riga ogni 0,5 m, una colonna ogni 0,2 m di lato da -3 a 3 m.
## «.» ci sta il giocatore (raggio 0,35), «#» no. Uso: godot --headless --path godot --script res://tests/run.gd -- <questo>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 60:
		await get_tree().physics_frame
	var casa: Node3D = get_tree().current_scene.get_node(^"Fiume")
	const F := preload("res://scripts/risalita/fiume_gioco.gd")
	var da := Vector3(F.INGRESSO_X, 0, F.Z0 + 1.0)
	var dir := (Vector3(F.FINE_FILA.x, 0, F.FINE_FILA.z) - da).normalized()
	var lato := Vector3(-dir.z, 0, dir.x)
	print("da ", da, " dir ", dir, " lunga ", da.distance_to(F.FINE_FILA), " fine ", F.FINE_FILA)
	var spazio := casa.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.35
	c.height = 1.5
	q.shape = c
	q.collision_mask = 0xffffffff
	if GameState.player:
		q.exclude = [GameState.player.get_rid()]
	for i in 56:
		var r := ""
		for k in range(-15, 16):
			var p := da + dir * (i * 0.5) + lato * (k * 0.2)
			q.transform = casa.global_transform * Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.95)
			r += "." if spazio.intersect_shape(q, 1).is_empty() else "#"
		print("%5.1f  %s" % [i * 0.5, r])
	get_tree().quit()
