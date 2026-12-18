extends Node
## Collaudo 0.6.0 (9682c6c7), punto 4: il serbatoio sulla lancia (ReservoirGauge, tubicino verticale con fascia e
## staffa). SB:. Nella scena di prova del fiume (tests/scene/fiume_gioco_prova.tscn), all'imbarco, a piedi:
## - la geometria, sulle facce vere (renderer vero): la staffa tocca la lancia (capo esterno: distanza dalla faccia più
##   vicina della lancia) e il tubicino (capo interno dentro il tubicino); il guanto non entra nel tubicino (vertici del
##   guanto dentro il cilindro del tubicino e dei tappi);
## - la luce propria dell'acqua e della fascia nel tempo a pieno, a metà, a un quarto, sotto il quarto e vuoto (2 s,
##   ogni 5 fotogrammi): sotto il quarto l'acqua pulsa, a vuoto la fascia lampeggia;
## - gli scatti (interi e il ritaglio 2x della lancia) a ogni livello: fermo, camminando, correndo, spruzzando.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/serbatoio_controllo.gd <cartella>

var cart := ""
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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
	print("SB: scatto %s" % nome)


## La distanza minima del punto [param q] dalle facce delle mesh [param mesh].
static func _dist_facce(q: Vector3, mesh: Array) -> float:
	var best := INF
	for m in mesh:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var inv := mi.global_transform.affine_inverse()
		var ql := inv * q
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var c := Geometry3D.get_closest_point_to_segment(ql, f[i], f[i + 1])
			# (punto più vicino sul triangolo: approssimato col più vicino fra i tre lati e il piano)
			var a := f[i]
			var b := f[i + 1]
			var cc := f[i + 2]
			var n := (b - a).cross(cc - a)
			if n.length() < 1e-12:
				continue
			n = n.normalized()
			var pp := ql - n * n.dot(ql - a)
			var dentro := (b - a).cross(pp - a).dot(n) >= 0 and (cc - b).cross(pp - b).dot(n) >= 0 and (a - cc).cross(pp - cc).dot(n) >= 0
			var d := ql.distance_to(pp) if dentro else minf(ql.distance_to(c), minf(ql.distance_to(Geometry3D.get_closest_point_to_segment(ql, b, cc)), ql.distance_to(Geometry3D.get_closest_point_to_segment(ql, cc, a))))
			# (la scala del nodo: si riporta nel mondo con la scala media)
			d *= mi.global_transform.basis.get_scale().x
			best = minf(best, d)
	return best


func _run() -> void:
	cart = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("fov", 75.0)
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 3000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			p = GameState.player
			break
	await _fisica(10)
	var level := get_tree().current_scene
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	level.add_child(we)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var fiume := level.get_node_or_null(^"Fiume/FiumeLento") as FiumeLento
	if fiume and fiume.squalo:
		(fiume.squalo as SqualoFiume).abilitato = false
		fiume.squalo.process_mode = Node.PROCESS_MODE_DISABLED
		fiume.squalo.visible = false
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.camera.make_current()
	var imb := (level.get_node(^"Fiume/Marker/Imbarco") as Node3D).global_position
	p.teleport(imb, 0.0, 0.0)
	await _fisica(30)
	var pack := p.water_pack
	pack.set_equipped(true, false)
	await _fisica(10)
	# --- la geometria
	var g: ReservoirGauge = null
	for n in p.find_children("*", "ReservoirGauge", true, false):
		g = n
	if g == null:
		print("SB: DIFETTO? niente ReservoirGauge")
		get_tree().quit()
		return
	var lancia := g.get_parent() as Node3D
	var mesh_lancia: Array = []
	var mesh_guanto: Array = []
	for m in lancia.find_children("*", "MeshInstance3D", true, false):
		if g.is_ancestor_of(m):
			continue
		var via := String(lancia.get_path_to(m)).to_lower()
		if via.contains("guanto") or via.contains("mano") or via.contains("hand") or via.contains("glove"):
			mesh_guanto.append(m)
		else:
			mesh_lancia.append(m)
	var staffa: MeshInstance3D = null
	for c in g.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			staffa = c
	print("SB: lancia %s: mesh della lancia %d, del guanto %d %s; tubicino r %.4f lungo %.3f" % [lancia.name, mesh_lancia.size(), mesh_guanto.size(),
			mesh_guanto.map(func(m): return String(lancia.get_path_to(m))), g.radius, g.length])
	if staffa:
		var sz := (staffa.mesh as BoxMesh).size
		var fuori := staffa.global_transform * Vector3(sz.x * 0.5, 0, 0)
		var dentro := staffa.global_transform * Vector3(-sz.x * 0.5, 0, 0)
		var asse_c := g.global_position
		var ax := g.global_basis.y.normalized()
		var dentro_ax := (dentro - asse_c) - ax * ax.dot(dentro - asse_c)
		var r_mondo := g.radius * g.global_basis.get_scale().x
		print("SB: staffa: capo esterno a %.1f mm dalla faccia più vicina della lancia; capo interno a %.1f mm dall'asse del tubicino (raggio %.1f mm: %s)" % [
				_dist_facce(fuori, mesh_lancia) * 1000.0, dentro_ax.length() * 1000.0, r_mondo * 1000.0,
				"dentro" if dentro_ax.length() <= r_mondo else "FUORI"])
		# anche gli spigoli del capo esterno (la piastrina larga): il più lontano dalla lancia
		var peggio := 0.0
		for sy in [-0.5, 0.5]:
			for szz in [-0.5, 0.5]:
				var q := staffa.global_transform * Vector3(sz.x * 0.5, sz.y * sy, sz.z * szz)
				peggio = maxf(peggio, _dist_facce(q, mesh_lancia))
		print("SB: staffa: lo spigolo del capo esterno più lontano dalla lancia è a %.1f mm" % (peggio * 1000.0))
	# il guanto dentro il tubicino (e i tappi, raggio 1,18)
	var ax2 := g.global_basis.y.normalized()
	var c0 := g.global_position
	var r2 := g.radius * 1.18 * g.global_basis.get_scale().x
	var meta := g.length * 0.5 * g.global_basis.get_scale().y + 0.006
	var dentro_n := 0
	var tot := 0
	for m in mesh_guanto:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var f := mi.mesh.get_faces()
		for v in f:
			var w := mi.global_transform * v
			tot += 1
			var rel := w - c0
			var lungo := ax2.dot(rel)
			if absf(lungo) <= meta and (rel - ax2 * lungo).length() < r2:
				dentro_n += 1
	print("SB: guanto: vertici dentro il tubicino o i tappi %d su %d" % [dentro_n, tot])
	# --- la luce propria nel tempo
	var wm := g.get(&"_water_mat") as ShaderMaterial
	var tm := g.get(&"_tacca_mat") as StandardMaterial3D
	for l in [["pieno", 1.0], ["tre_quarti", 0.75], ["meta", 0.5], ["quarto", 0.25], ["sotto_quarto", 0.15], ["vuoto", 0.0]]:
		pack.set_tank_amount(pack.tank_capacity * float(l[1]))
		await _fisica(120)
		var ew := []
		var et := []
		for i in 24:
			await _fisica(5)
			ew.append(snappedf(float(wm.get_shader_parameter(&"emission_energy")) if wm else -1.0, 0.01))
			et.append(snappedf(tm.emission_energy_multiplier if tm else -1.0, 0.01))
		print("SB: %s: luce dell'acqua da %.2f a %.2f, della fascia da %.2f a %.2f (2 s)" % [l[0], ew.min(), ew.max(), et.min(), et.max()])
	# --- gli scatti: per livello, fermo, camminando, correndo, spruzzando
	var avanti := -p.global_basis.z
	for l in [["pieno", 1.0], ["tre_quarti", 0.75], ["meta", 0.5], ["quarto", 0.25], ["sotto_quarto", 0.15], ["vuoto", 0.0]]:
		for st in (["fermo", "cammina", "corre", "spruzza"] if l[0] == "meta" or l[0] == "quarto" else ["fermo"]):
			p.teleport(imb, 0.0, 0.0)
			await _fisica(5)
			pack.set_tank_amount(pack.tank_capacity * float(l[1]))
			if st == "cammina" or st == "corre":
				Input.action_press(&"move_forward")
			if st == "corre":
				Input.action_press(&"sprint")
			if st == "spruzza":
				Input.action_press(&"spray")
			await _fisica(50)
			if st == "spruzza":
				pack.set_tank_amount(pack.tank_capacity * float(l[1]))
			await _scatta("%s_%s" % [l[0], st])
			for a in [&"move_forward", &"sprint", &"spray"]:
				Input.action_release(a)
			await _fisica(20)
	print("SB: finito")
	get_tree().quit()
