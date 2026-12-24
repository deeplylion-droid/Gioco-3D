extends Node
## La regola e l'immagine dicono la stessa cosa? Centoventi palline bianche fra i giocattoli della fila, il faro acceso,
## una foto dall'alto: ogni pallina accesa nella foto deve essere «vista» da LuceOcchio.illumina(), e ogni pallina nera no.
## Se il pavimento accanto a te è nero, non ti può aver visto: senza questa prova verde il faro non esce.
## Uso (col motore che disegna): --script res://tests/run.gd -- res://tests/collaudo/vista_ombra.gd <foto.png>

const LATO := 26.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	RenderingServer.render_loop_enabled = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	r.add_child(we)
	var pav := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	pav.mesh = pm
	var grigio := StandardMaterial3D.new()
	grigio.albedo_color = Color(0.25, 0.25, 0.25)
	pav.material_override = grigio
	r.add_child(pav)
	var sala := (load("res://assets/ambiente/sala/sala_oggetti.glb") as PackedScene).instantiate()
	var fila: Array[Node3D] = []
	for f: Array in TiCerca.FILA:
		var g := TiCerca._giocattolo(sala, f[0], f[2])
		r.add_child(g)
		g.global_position = Vector3(f[1].x, 0, f[1].y)
		g.rotation_degrees.y = f[3]
		fila.append(g)
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	r.add_child(m)
	m.visible = true
	m.global_position = Vector3(-12.5, 0.5 - 1.63, 4.6)
	m.look_at(Vector3(-16.5, m.global_position.y, 11.0), Vector3.UP, true)
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		Strati.metti(n as GeometryInstance3D, 0)
	var faro := LuceOcchio.new()
	m.add_child(faro)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var palline: Array[Vector3] = []
	var bianco := StandardMaterial3D.new()
	bianco.albedo_color = Color.WHITE
	bianco.roughness = 1.0
	var sf := SphereMesh.new()
	sf.radius = 0.07
	sf.height = 0.14
	while palline.size() < 120:
		var p := Vector3(rng.randf_range(-20, -11), [0.15, 0.55, 0.95][palline.size() % 3], rng.randf_range(0.5, 18))
		if fila.any(func(g: Node3D) -> bool: return Vector2(g.global_position.x - p.x, g.global_position.z - p.z).length() < 1.15) \
				or palline.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < 0.35):
			continue
		palline.append(p)
		var s := MeshInstance3D.new()
		s.mesh = sf
		s.material_override = bianco
		s.position = p
		r.add_child(s)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = LATO
	cam.position = Vector3(-15.5, 20, 9.5)
	cam.rotation_degrees.x = -90
	r.add_child(cam)
	cam.make_current()
	for i in 20:
		await get_tree().physics_frame
	var giuste := 0
	var tot := 0
	var foto: Image
	for mira in [Vector3(-17.0, 0.25, 11.0), Vector3(-14.0, 0.25, 14.0), Vector3(-19.0, 0.25, 4.5)]:
		faro._dir = (mira - m.get_eye_position()).normalized()
		faro.accendi(mira, 0.01)
		for i in 20:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		foto = get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		var ok := 0
		var storti := ""
		for p in palline:
			var q := cam.unproject_position(p) * Vector2(foto.get_size()) / get_viewport().get_visible_rect().size
			var piu := 0.0
			for x in range(-3, 4):
				for y in range(-3, 4):
					if x * x + y * y <= 10:
						piu = maxf(piu, foto.get_pixelv(Vector2i(q) + Vector2i(x, y)).get_luminance())
			var accesa := piu > 0.12
			var vista := faro.illumina(p)
			if accesa == vista:
				ok += 1
			else:
				storti += " %s luce %.2f vista %s;" % [p.snapped(Vector3.ONE * 0.1), piu, vista]
		print("mira %s: d'accordo %d su %d%s" % [mira, ok, palline.size(), storti])
		giuste += ok
		tot += palline.size()
		if a.size() > 1:
			foto.save_png(a[1].get_basename() + "_%d.png" % (tot / palline.size()))
	print("RISULTATO: %d su %d (%.0f %%), %s" % [giuste, tot, 100.0 * giuste / tot, "ok" if giuste >= tot * 0.95 else "FALLITO"])
	get_tree().quit(0 if giuste >= tot * 0.95 else 1)
