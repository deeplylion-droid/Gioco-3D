extends Node
## Quanti secondi si resta fermi senza sapere dove andare: da dove comincia il giocatore si riempie a passi di 0,7 m tutto
## il pavimento che si raggiunge, e per ogni punto si guarda se da lì si vede qualcosa che si può usare adesso (E o getto,
## entro 18 m). Dove non si vede niente, conta il cammino fino al primo punto da cui qualcosa si vede (a 3 m/s).
## Non misura chi gioca davvero: misura i posti che non danno nessun invito.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/banco_fermo.gd <scena>[@x,y,z oppure @percorso/nodo da dove] [altre...]

const PASSO := 0.7
const VISTA := 18.0
const PASSI := 3.0
const MASSIMO := 2500


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	for arg in OS.get_cmdline_user_args().slice(1):
		var scena := arg.get_slice("@", 0)
		get_tree().change_scene_to_file(scena)
		for i in 90:
			await get_tree().physics_frame
		get_tree().paused = false
		var da := Vector3.INF
		if "@" in arg:
			var dove := arg.get_slice("@", 1)
			var nodo := get_tree().current_scene.get_node_or_null(dove) as Node3D
			var n := dove.split_floats(",")
			da = nodo.global_position + Vector3.UP * 0.05 if nodo else Vector3(n[0], n[1], n[2])
		var p: Player = GameState.player
		if p == null or not is_instance_valid(p):
			p = load("res://scenes/player/player.tscn").instantiate()
			get_tree().current_scene.add_child(p)
			await get_tree().physics_frame
		if da != Vector3.INF:
			p.teleport(da)
			await get_tree().physics_frame
		_misura(p, scena)
	get_tree().quit()


func _misura(p: Player, scena: String) -> void:
	var spazio := p.get_world_3d().direct_space_state
	var cose: Array = []
	for n in get_tree().current_scene.find_children("*", "Area3D", true, false):
		if not n.is_visible_in_tree() or p.is_ancestor_of(n):
			continue
		if n is Interactable and n.can_interact(p) or n is WaterHitbox and n.attivo and not n.fatto and n.monitorable:
			for c in n.get_children(true):
				if c is CollisionShape3D and c.shape and not c.disabled:
					var a: AABB = c.shape.get_debug_mesh().get_aabb()
					cose.append([c.global_transform * a.get_center(), a.size.length() * 0.5 + 0.1])
					break
	var forma := CapsuleShape3D.new()
	forma.radius = Player.BODY_RADIUS * 0.9
	forma.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [p.get_rid()]
	# si riempie il pavimento
	var qui := {}
	var lati := {}
	var coda: Array[Vector2i] = [Vector2i.ZERO]
	var zero := p.global_position
	qui[Vector2i.ZERO] = zero
	while not coda.is_empty() and qui.size() < MASSIMO:
		var k: Vector2i = coda.pop_front()
		var a: Vector3 = qui[k]
		lati[k] = []
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v := k + d
			if not qui.has(v):
				var b := Vector3(zero.x + v.x * PASSO, a.y, zero.z + v.y * PASSO)
				var g := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(b + Vector3.UP * 0.6, b + Vector3.DOWN * 0.8, 1, [p.get_rid()]))
				if g.is_empty() or g.normal.y < 0.7:
					continue
				b = g.position
				if not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.7, b + Vector3.UP * 0.7, 1, [p.get_rid()])).is_empty():
					continue
				q.transform.origin = b + Vector3.UP * 1.0
				if not spazio.intersect_shape(q, 1).is_empty():
					continue
				qui[v] = b
				coda.append(v)
			lati[k].append(v)
	# da dove si vede qualcosa
	var lontano := {}
	for k: Vector2i in qui:
		var occhi: Vector3 = qui[k] + Vector3.UP * 1.6
		for c: Array in cose:
			if occhi.distance_to(c[0]) > VISTA:
				continue
			var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhi, c[0], 1, [p.get_rid()]))
			if r.is_empty() or r.position.distance_to(c[0]) < c[1]:
				lontano[k] = 0
				coda.append(k)
				break
	var visti := lontano.size()
	coda.assign(lontano.keys())
	while not coda.is_empty():
		var k: Vector2i = coda.pop_front()
		for v: Vector2i in lati.get(k, []):
			if not lontano.has(v):
				lontano[v] = int(lontano[k]) + 1
				coda.append(v)
	if "--mappa" in OS.get_cmdline_args() or OS.has_environment("MAPPA"):
		var mn := Vector2i(999, 999)
		var mx := -mn
		for k: Vector2i in qui:
			mn = Vector2i(mini(mn.x, k.x), mini(mn.y, k.y))
			mx = Vector2i(maxi(mx.x, k.x), maxi(mx.y, k.y))
		for y in range(mn.y, mx.y + 1):
			var riga := ""
			for x in range(mn.x, mx.x + 1):
				var k := Vector2i(x, y)
				riga += " " if not qui.has(k) else "." if lontano.get(k, 99) == 0 else str(mini(9, int(lontano.get(k, 9)) / 2))
			print("|", riga)
		print("| (origine %s, angolo %s)" % [zero, mn])
	var peggio := 0
	var dove := Vector3.ZERO
	var mai := 0
	for k: Vector2i in qui:
		if not lontano.has(k):
			mai += 1
		elif int(lontano[k]) > peggio:
			peggio = lontano[k]
			dove = qui[k]
	print("## %s: %d punti, %d cose da usare; si vede un invito dal %d%%; il posto peggiore è a %.1f s, in %s; senza via %d" % [
			scena.get_file(), qui.size(), cose.size(), 100 * visti / maxi(qui.size(), 1), peggio * PASSO / PASSI, dove.snapped(Vector3.ONE * 0.1), mai])
