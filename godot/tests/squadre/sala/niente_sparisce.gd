extends Node
## Gli occlusori (MuriCheCoprono) non devono far sparire niente. Ogni oggetto ha un colore suo; da tanti punti dove si cammina, in
## sala, negli interni e nei tecnici, a quattro direzioni, con le porte tolte (il caso peggiore: tutto aperto), si confronta lo stesso
## fotogramma con e senza occlusione. I pixel diversi sono qualcosa che è sparito.
## Uso (sotto render.lock, con xvfb, 320x180): ... -- res://tests/squadre/sala/niente_sparisce.gd [parte=0/1] [punti=40]

const ZONE := {"sala": AABB(Vector3(-19.5, -2.6, -23.5), Vector3(39, 4.5, 43)), "interni": AABB(Vector3(-12.5, -1.0, 20.5), Vector3(27.5, 3.0, 24)),
		"tecnici": AABB(Vector3(-4.0, -10.5, -0.8), Vector3(12, 7, 48)), "porte": AABB(Vector3(-18, -0.5, 14), Vector3(28, 2.5, 9))}
const PORTE := ["*portone*", "*serranda*", "*Serranda*", "*porta_*", "*Porta*", "*portello*", "*tornello*", "*sportell*"]

var _cam := Camera3D.new()
var _l: Node
var _di_chi := {}     # colore -> nodo


func _opz(nome: String, base: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nome + "="):
			return a.trim_prefix(nome + "=")
	return base


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _colora(n: Node) -> void:
	if n is GPUParticles3D or n is CPUParticles3D or n is FogVolume or n is Decal or n is VoxelGI or n is ReflectionProbe or n is Light3D or n is Label3D:
		(n as Node3D).visible = false
	elif n is GeometryInstance3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color.from_hsv(randf(), randf_range(0.3, 1.0), randf_range(0.35, 1.0))
		(n as GeometryInstance3D).material_override = m
		_di_chi[m.albedo_color] = n
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	Engine.set_meta(&"precarica_torre_spento", true)
	OmbreFerme.attive = false
	seed(7)
	get_tree().node_added.connect(_colora)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 40:
		await get_tree().process_frame
	_l = get_tree().current_scene
	get_tree().paused = true
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		w.environment = Environment.new()
		w.compositor = null
	for c: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	for l: Light3D in _l.find_children("*", "Light3D", true, false):
		l.visible = false
	var tolte := 0
	for g: String in PORTE:
		for n in _l.find_children(g, "MeshInstance3D", true, false):
			n.visible = false
			tolte += 1
	# (chi gioca è in cabina, la camera no: mani e lancia si disegnano sopra tutto e si vedrebbero attraverso i muri)
	(GameState.player as Node3D).visible = false
	# (il monitor trasmette: cambia da solo)
	for n: Node3D in _l.find_children("*MONITOR_CRT*", "Node3D", true, false) + _l.find_children("Monitor", "Node3D", true, false):
		n.visible = false
	print("N porte tolte: %d; occlusore: %s" % [tolte, get_tree().root.use_occlusion_culling])
	_l.add_child(_cam)
	_cam.fov = 90.0
	_cam.near = 0.05
	_cam.make_current()
	await get_tree().physics_frame
	var spazio := _cam.get_world_3d().direct_space_state
	var tutti := 0
	var male := 0
	var tolti := 0
	var fuori := 0
	for z: String in _opz("zone", ",".join(ZONE.keys())).split(","):
		var fatti := 0
		for prova in 4000:
			if fatti >= int(_opz("punti", "12")):
				break
			var a: AABB = ZONE[z]
			var p := a.position + Vector3(randf(), randf(), randf()) * a.size
			var giu := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 3.0, Layers.WORLD))
			if giu.is_empty() or (giu["normal"] as Vector3).y < 0.7 or z != "tecnici" and (giu["position"] as Vector3).y < -2.6:
				continue
			var occhi: Vector3 = giu["position"] + Vector3.UP * (1.62 if prova % 4 else 0.7)
			var q := PhysicsShapeQueryParameters3D.new()
			var s := SphereShape3D.new()
			s.radius = 0.3
			q.shape = s
			q.transform.origin = occhi
			q.collision_mask = Layers.WORLD
			# (testa libera, e un soffitto sopra: se no è fuori dalle stanze)
			if not spazio.intersect_shape(q, 1).is_empty() or spazio.intersect_ray(PhysicsRayQueryParameters3D.create(giu["position"] + Vector3.UP * 0.05, occhi, Layers.WORLD)):
				continue
			fatti += 1
			for k in 4:
				_cam.global_transform = Transform3D(Basis.from_euler(Vector3(randf_range(-0.35, 0.35), TAU * k / 4.0 + randf() * 0.7, 0.0)), occhi)
				var im: Array[Image] = []
				for su in [false, true]:
					get_tree().root.use_occlusion_culling = su
					for i in 3:
						await RenderingServer.frame_post_draw
					im.append(get_viewport().get_texture().get_image())
					im[-1].convert(Image.FORMAT_RGB8)
					if su:
						tolti += _oggetti()
					else:
						tolti -= _oggetti()
				tutti += 1
				var d0 := im[0].get_data()
				var d1 := im[1].get_data()
				# (si vede il vuoto: la camera è fuori dalle stanze, dove chi gioca non arriva)
				var nero := 0
				for i in range(0, d0.size(), 30):
					nero += 1 if d0[i] + d0[i + 1] + d0[i + 2] < 24 else 0
				if nero > d0.size() / 30 / 10:
					fuori += 1
					continue
				var diversi := 0
				var chi := {}
				for i in range(0, d0.size(), 3):
					if absi(d0[i] - d1[i]) + absi(d0[i + 1] - d1[i + 1]) + absi(d0[i + 2] - d1[i + 2]) > 24:
						diversi += 1
						if diversi % 5 == 1:
							chi[_nome(Color8(d0[i], d0[i + 1], d0[i + 2]))] = true
				if diversi > 0:
					male += 1
					print("N SPARISCE %s %d pixel da %s giro %d: %s" % [z, diversi, occhi.snappedf(0.01), k, ", ".join(chi.keys().slice(0, 4))])
					if male <= 6:
						im[0].save_png("/home/user/tools/spar_%d_senza.png" % male)
						im[1].save_png("/home/user/tools/spar_%d_con.png" % male)
		print("N %s: %d punti" % [z, fatti])
	print("N RISULTATO: %d viste (altre %d scartate, fuori dalle stanze), %d con qualcosa che sparisce; oggetti disegnati in meno per vista: %d" % [tutti - fuori, fuori, male, -tolti / maxi(tutti, 1)])
	get_tree().quit(1 if male else 0)


func _oggetti() -> int:
	return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)


## Di chi è il colore [param c] dello schermo.
func _nome(c: Color) -> String:
	var meglio := 9.0
	var chi := "?"
	for k: Color in _di_chi:
		var d := absf(k.r - c.r) + absf(k.g - c.g) + absf(k.b - c.b)
		if d < meglio and is_instance_valid(_di_chi[k]):
			meglio = d
			chi = String(_l.get_path_to(_di_chi[k])) if (_di_chi[k] as Node).is_inside_tree() else "?"
	return "%s (%.2f)" % [chi, meglio]
