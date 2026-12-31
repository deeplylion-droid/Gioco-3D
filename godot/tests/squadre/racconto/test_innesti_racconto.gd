extends Node
## Torta e muro delle notti nel livello vero: montati, contro un muro libero, e niente ci passa attraverso.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_innesti_racconto.gd

const Attesa := preload("res://tests/squadre/racconto/attesa.gd")
var _male := 0


func _ok(c: bool, cosa: String) -> void:
	print("  %s    %s" % ["ok" if c else "NO", cosa])
	if not c:
		_male += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	MenuProva.parti(get_tree(), "sala_pompe")
	var liv: Node = await Attesa.livello(self, ["31_racconto_torta", "Tecnici/30_racconto_notti"])
	if liv == null:
		print("test_innesti_racconto: 1 ERRORI")
		get_tree().quit(1)
		return
	var torta := liv.get_node_or_null(^"31_racconto_torta") as Node3D
	var muro := liv.find_child("MuroNotti", true, false) as MuroNotti
	_ok(torta != null, "la torta è montata")
	_ok(muro != null, "il muro delle notti è montato")
	if torta:
		# (la torta c'è dal blackout: SalaDiPrima. Per terra, lì, fino ad allora c'è un foglio)
		var luci := GameState.luci
		await _candeline(torta)
		_libero(liv, torta, AABB(torta.global_position + Vector3(-0.47, 0.02, -0.47), Vector3(0.94, 0.80, 0.94)))
		GameState.imposta_luci(luci)
		await _fermi(5)
	if muro:
		var sp := muro.get_world_3d().direct_space_state
		var storti := 0
		for i in 31:
			for y: float in [0.15, 0.6, 1.0, 1.25]:
				var o := muro.global_transform * Vector3(-7.4 + i * 14.8 / 30.0, y, 0.6)
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - muro.global_basis.z * 1.0, 0xFFFFFFFF))
				if h.is_empty() or absf(o.distance_to(h.position) - 0.6) > 0.03:
					storti += 1
		_ok(storti == 0, "il muro è piano e libero sotto le tacche (%d punti no)" % storti)
		var a := muro.global_transform * AABB(Vector3(-7.5, 0.08, 0.02), Vector3(15.0, 1.2, 0.30))
		_libero(liv, muro, a)
	print("test_innesti_racconto: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)


## Nessuna mesh piccola (non muri e pavimenti) dentro la scatola.
func _libero(liv: Node, mio: Node3D, a: AABB) -> void:
	var dentro: Array = []
	for g: MeshInstance3D in liv.find_children("*", "MeshInstance3D", true, false):
		if mio.is_ancestor_of(g) or g == mio or g.mesh == null or not g.is_visible_in_tree():
			continue
		var b := g.global_transform * g.get_aabb()
		if b.size.length() < 7.0 and b.intersects(a) and not String(g.get_path()).contains("/Lampada_"):     # (le tacche passano dietro alle lampade)
			dentro.append("%s %s" % [String(g.get_path()).right(50), b.position.snappedf(0.01)])
	for g: MultiMeshInstance3D in liv.find_children("*", "MultiMeshInstance3D", true, false):
		for t: Transform3D in g.get_meta(&"trasformazioni", []):
			if g.is_visible_in_tree() and (g.global_transform * t * g.multimesh.mesh.get_aabb()).intersects(a):
				dentro.append("%s %s" % [g.name, t.origin.snappedf(0.01)])
	_ok(dentro.is_empty(), "%s: niente ci sta dentro %s" % [mio.name, dentro.slice(0, 8)])


## La prima si spegne davanti agli occhi, le altre mancano al ritorno, e dopo cinque basta. Chi muore le ritrova com'erano.
func _candeline(tavolo: Node3D) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		_ok(false, "candeline: manca chi gioca")
		return
	var prima := p.global_position
	var t: TortaDiSale = tavolo.get(&"torta")
	var qui := tavolo.global_position + Vector3(0, 0.05, -1.4)
	var via := tavolo.global_position + Vector3(0, 0.05, -9.0)
	p.teleport(qui, PI, 0.0)
	await _fermi(90)
	_ok(t.spente == 0 and not tavolo.is_visible_in_tree(), "prima del blackout la torta non c'è")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fermi(5)
	_ok(tavolo.is_visible_in_tree(), "dopo sì, con le candeline intere")
	p.look_at_point(t.global_position)
	await _fermi(90)
	_ok(t.spente == 1, "la prima si spegne quando ti avvicini (%d)" % t.spente)
	await _fermi(120)
	_ok(t.spente == 1, "e restando lì non se ne spegne un'altra")
	var viste: Array[int] = []
	for giro in 6:
		p.teleport(via, 0.0, 0.0)      # (di spalle)
		await _fermi(20)
		p.teleport(qui, PI, 0.0)
		p.look_at_point(t.global_position)
		await _fermi(20)
		viste.append(t.spente)
	_ok(viste == [2, 3, 4, 5, 5, 5], "al ritorno ne manca un'altra, cinque in tutto: %s" % [viste])
	var s: Dictionary = tavolo.call(&"save_state")
	_ok(int(s.spente) == 5 and tavolo.is_in_group(&"persist"), "si salvano")
	p.teleport(prima)


func _fermi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
