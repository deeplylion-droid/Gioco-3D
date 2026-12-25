extends Node
## Quanto dista il cordone col fiocco dalla catasta di sdrai, mesh contro mesh, in millimetri: per ogni giro il punto più vicino e su quanti
## lati tocca. Serve se cambia la pila (OrdineSala.GIRI va rimisurato).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/sala/misura_cordone.gd

const LEVEL := "res://scenes/sala_principale.tscn"
const TOCCA := 0.002


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and is_instance_valid(GameState.player):
			break
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 20:
		await get_tree().physics_frame
	var level := get_tree().current_scene
	var c := level.find_child("cordone_col_fiocco", true, false) as MeshInstance3D
	var punti := {}
	# (anche lungo i lati dei triangoli, ogni centimetro: sui tratti dritti il cordone ha vertici solo ai capi)
	var pelle := c.mesh.get_faces()
	for t in range(0, pelle.size(), 3):
		for e in 3:
			var a := c.global_transform * pelle[t + e]
			var b := c.global_transform * pelle[t + (e + 1) % 3]
			var n := maxi(int(ceilf(a.distance_to(b) / 0.01)), 1)
			for k in n:
				punti[a.lerp(b, float(k) / n).snapped(Vector3.ONE * 0.0001)] = true
	var facce: Array[PackedVector3Array] = []
	for n in OrdineSala.SDRAI:
		var s := level.find_child(n, true, false) as Node3D
		for mi: MeshInstance3D in ([s] if s is MeshInstance3D else []) + s.find_children("*", "MeshInstance3D", true, false):
			var f := mi.global_transform * mi.mesh.get_faces()
			for t in range(0, f.size(), 3):
				if maxf(f[t].y, maxf(f[t + 1].y, f[t + 2].y)) > 0.72 and minf(f[t].y, minf(f[t + 1].y, f[t + 2].y)) < 0.87:
					facce.append(PackedVector3Array([f[t], f[t + 1], f[t + 2]]))
	# a celle di 5 cm, ognuna coi triangoli che le passano entro 2 cm: più lontano di così non interessa
	var celle := {}
	for f in facce:
		var lo := (f[0].min(f[1]).min(f[2]) - Vector3.ONE * 0.02) / 0.05
		var hi := (f[0].max(f[1]).max(f[2]) + Vector3.ONE * 0.02) / 0.05
		for x in range(floori(lo.x), floori(hi.x) + 1):
			for z in range(floori(lo.z), floori(hi.z) + 1):
				celle.get_or_add(Vector2i(x, z), []).append(f)
	var lati := {}
	var minimo := INF
	for p: Vector3 in punti:
		var d := INF
		for f in celle.get(Vector2i(floori(p.x / 0.05), floori(p.z / 0.05)), []):
			d = minf(d, p.distance_to(_vicino(p, f[0], f[1], f[2])))
		minimo = minf(minimo, d)
		var q := p - OrdineSala.CATASTA
		var giro: float = 0.76 if q.y < 0.795 else 0.83
		var lato := ("est" if q.x > 0.0 else "ovest") if absf(q.x) > absf(q.z) else ("dietro" if q.z > 0.0 else "davanti")
		var k := "%.2f %s" % [giro, lato]
		lati[k] = snappedf(minf(float(lati.get(k, INF)), d * 1000.0), 0.01)
	print("cordone: %d punti, %d triangoli di sdraio; distanza minima %.2f mm; minimo per giro e lato (mm): %s" % [punti.size(), facce.size(), minimo * 1000.0, lati])
	get_tree().quit(0 if lati.size() == 8 and lati.values().max() < TOCCA * 1000.0 else 1)


static func _vicino(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-14:
		n = n.normalized()
		var q := p - n * n.dot(p - a)
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return q
	var m := Geometry3D.get_closest_point_to_segment(p, a, b)
	for e in [Geometry3D.get_closest_point_to_segment(p, b, c), Geometry3D.get_closest_point_to_segment(p, c, a)]:
		if p.distance_squared_to(e) < p.distance_squared_to(m):
			m = e
	return m
