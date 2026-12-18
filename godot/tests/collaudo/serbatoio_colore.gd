extends Node
## Collaudo 0.6.0 (92aee53a): il serbatoio sulla lancia mentre si aspira un colore dagli acquari della sala (giallo,
## poi blu), dagli occhi, non schiarito, con il ritaglio 2x della lancia. Sala in parti (Sala, LuciSala, acquari).
## SB2:. Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/serbatoio_colore.gd <cartella>

const SALA := "res://scenes/sala_principale/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Gioco/EnigmaAcquari"]
var cart := ""
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _globale(n: Node3D, radice: Node) -> Transform3D:
	var t := n.transform
	var q := n.get_parent()
	while q != null and q != radice:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


func _scatta(nome: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	var r := img.get_region(Rect2i(Vector2i(int(img.get_width() * 0.5), int(img.get_height() * 0.45)),
			Vector2i(int(img.get_width() * 0.5), int(img.get_height() * 0.55))))
	r.resize(r.get_width() * 2, r.get_height() * 2, Image.INTERPOLATE_NEAREST)
	r.save_jpg(cart.path_join(nome + "_lancia.jpg"), 0.92)
	var pk := p.water_pack
	print("SB2: scatto %s: aspira %s, litri %.2f su %.2f, colore %s" % [nome, pk.is_sucking, pk.tank_amount, pk.tank_capacity, pk.water_mix])


func _run() -> void:
	cart = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("fov", 75.0)
	Engine.set_meta(&"precarica_torre_spento", true)
	var radice := Node3D.new()
	radice.name = "SalaPerSerbatoio"
	var tutta := (load(SALA) as PackedScene).instantiate()
	for percorso in PARTI:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			continue
		var tr := _globale(n, tutta)
		var padre: Node3D = radice
		var pezzi: PackedStringArray = String(percorso).split("/")
		for i in pezzi.size() - 1:
			var c := padre.get_node_or_null(NodePath(pezzi[i])) as Node3D
			if c == null:
				c = Node3D.new()
				c.name = pezzi[i]
				padre.add_child(c)
			padre = c
		n.get_parent().remove_child(n)
		n.transform = tr
		padre.add_child(n)
	var ea := radice.get_node(^"Gioco/EnigmaAcquari") as EnigmaAcquari
	ea.tappa8 = null
	ea.serranda = null
	ea.portone = null
	tutta.free()
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	GameState.player = p
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	for i in 600:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.camera.make_current()
	await _fisica(120)
	var pack := p.water_pack
	pack.set_equipped(true, false)
	await _fisica(10)
	print("SB2: acquari comparsi %s, attivi %s" % [ea.comparsi, ea.attivi])
	for nome in ["AcquarioGiallo", "AcquarioBlu"]:
		var t := ea.get_node(NodePath(nome)) as WaterTank
		var sup := Vector3(t.global_position.x, t.get_surface_global_y() - 0.15, t.global_position.z)
		# davanti al vetro, dal lato libero verso il centro della sala
		var sp := p.get_world_3d().direct_space_state
		var migliore := Vector3.FORWARD
		var lib := 0.0
		for k in 16:
			var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(sup + d * 1.0, sup + d * 4.0, Layers.WORLD))
			var l := 4.0 if h.is_empty() else sup.distance_to(h.position)
			if l > lib:
				lib = l
				migliore = d
		var piedi := Vector3(sup.x, t.get_floor_global_y(), sup.z) + migliore * 1.8
		var hp := sp.intersect_ray(PhysicsRayQueryParameters3D.create(piedi + Vector3.UP * 3.0, piedi + Vector3.DOWN * 6.0, Layers.WORLD))
		if not hp.is_empty():
			piedi = hp.position
		p.teleport(piedi)
		await _fisica(10)
		pack.set_tank_amount(pack.tank_capacity * 0.3)
		for i in 30:
			p.look_at_point(sup)
			await get_tree().physics_frame
		print("SB2: %s: sorgente puntata %s, aspirabile %s" % [nome, pack.find_suction_source(), t.get(&"suckable")])
		Input.action_press(&"suck")
		await _fisica(40)
		await _scatta("aspira_%s_inizio" % nome)
		await _fisica(120)
		await _scatta("aspira_%s_dopo_2s" % nome)
		Input.action_release(&"suck")
		await _fisica(30)
		await _scatta("dopo_aspirato_%s" % nome)
	print("SB2: finito")
	get_tree().quit()
