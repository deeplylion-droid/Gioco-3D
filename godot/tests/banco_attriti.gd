extends Node
## Il banco degli attriti: un giocatore con le mani vere (errore di mira) prova ogni cosa che si usa e ogni bersaglio del
## getto di una scena, da tutti i posti dove si può stare, e dice quante volte non risponde al primo colpo.
## Per ogni cosa: quanti posti buoni, quanto è grande sotto il mirino (gradi), quante volte su cento E (o il getto) la prende.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/banco_attriti.gd <scena> [altre...]

const ERRORE_E := 2.0        # gradi, deviazione standard: chi guarda una cosa e preme
const ERRORE_GETTO := 1.5
const TIRI := 14

var p: Player
var _caso := RandomNumberGenerator.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	_caso.seed = 25
	for scena in OS.get_cmdline_user_args().slice(1):
		get_tree().change_scene_to_file(scena)
		for i in 90:
			await get_tree().physics_frame
		get_tree().paused = false
		p = GameState.player
		if p == null or not is_instance_valid(p):
			p = load("res://scenes/player/player.tscn").instantiate()
			get_tree().current_scene.add_child(p)
			await get_tree().physics_frame
		p.set_physics_process(false)
		p.water_pack.set_physics_process(false)
		p.interactor.set_physics_process(false)
		p.water_pack.set_equipped(true, false)
		print("## ", scena)
		for n in get_tree().current_scene.find_children("*", "Area3D", true, false):
			if n.is_visible_in_tree() and (n is Interactable or n is WaterHitbox) and not p.is_ancestor_of(n):
				_prova(n)
	get_tree().quit()


func _centro(n: Area3D) -> Array:
	for c in n.get_children(true):
		if c is CollisionShape3D and c.shape and not c.disabled:
			var a: AABB = c.shape.get_debug_mesh().get_aabb()
			return [c.global_transform * a.get_center(), (c.global_transform.basis * a.size).abs().length() * 0.5]
	return []


func _prova(n: Area3D) -> void:
	var cc := _centro(n)
	if cc.is_empty():
		print("  SENZA FORMA  ", n.get_path())
		return
	var c: Vector3 = cc[0]
	var getto := n is WaterHitbox
	var spazio := p.get_world_3d().direct_space_state
	var posti := 0
	var preso := 0
	var tiri := 0
	var gradi := 0.0
	var peggio := 1.0
	var distanze := [2.5, 4.5, 7.0] if getto else [0.8, 1.3, 1.9]
	if n is Interactable:
		n.enabled = true
		if not n.can_interact(p):
			print("  (adesso non si può)  ", n.get_path())
			return
	for d: float in distanze:
		for k in 12:
			var a := TAU * k / 12.0
			var q := c + Vector3(cos(a), 0, sin(a)) * d
			# il pavimento vicino, il corpo che ci sta e la vista libera
			var g := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.3, q + Vector3.DOWN * 3.5, 1, [p.get_rid()]))
			if g.is_empty() or g.normal.y < 0.7:
				continue
			p.teleport(g.position + Vector3.UP * 0.03)
			if p.test_move(p.global_transform, Vector3.UP * 0.02):
				continue
			var occhi := p.get_eye_position()
			var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhi, c, 9, [p.get_rid()]))
			if not r.is_empty() and r.position.distance_to(c) > float(cc[1]) + 0.05:
				continue
			if not getto and occhi.distance_to(c) > p.interactor.reach + float(cc[1]):
				continue
			posti += 1
			var qui := 0
			gradi += rad_to_deg(2.0 * atan(float(cc[1]) / occhi.distance_to(c)))
			for t in TIRI:
				p.look_at_point(c)
				var e := ERRORE_GETTO if getto else ERRORE_E
				p.set_look(p.yaw + deg_to_rad(_caso.randfn(0.0, e)), p.pitch + deg_to_rad(_caso.randfn(0.0, e)))
				var si := false
				if getto:
					p.water_pack._mira(p.water_pack.get_muzzle_transform().origin)
					si = p.water_pack.hit_collider == n
				else:
					si = p.interactor._find_target() == n
				tiri += 1
				qui += int(si)
			preso += qui
			peggio = minf(peggio, float(qui) / TIRI)
	var nome := String(get_tree().current_scene.get_path_to(n))
	if posti == 0:
		print("  NESSUN POSTO  %s  a %s" % [nome, c.snapped(Vector3.ONE * 0.01)])
		return
	print("  %3d%%  peggio %3d%%  %2d posti  %4.1f°  %s %s" % [100 * preso / tiri, 100 * peggio, posti, gradi / posti, "getto" if getto else "E", nome])
