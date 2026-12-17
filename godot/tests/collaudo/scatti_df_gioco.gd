extends Node
## Scatti del corridoio del foglio DF (la Risalita) con l'ambiente del gioco: come nel gioco la Risalita sta nella sala
## principale, sotto la sua luce (LookSala: l'ambiente, gli attributi della camera e le sue sonde di riflesso), non
## sotto un ambiente fatto dallo script. La sala intera, col renderer software, non sta nei 15 GB della macchina: come
## scatti_bambino_acquari si caricano solo le parti che servono, con gli stessi nomi (la sala, le sue luci e la Risalita
## con le sue stanze), e si accendono solo le mesh entro [member raggio] m dalla camera.
## Scatti df_1 (dalla scala), df_2 (a metà corridoio) e df_3 (davanti al foglio), ognuno dopo 12 fotogrammi disegnati,
## e da df_3 il raggio verso il pannello a destra (che cosa c'è lì, e le mesh vicine col loro materiale).
## Uso (renderer vero, sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_df_gioco.gd <cartella>

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Risalita"]

var raggio := 30.0
var _cartella := ""
var _radice: Node3D
var _prima := {}
var _accese := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_cartella = a[1] if a.size() > 1 else "user://scatti_df_gioco"
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	DirAccess.make_dir_recursive_absolute(_cartella)
	var radice := Node3D.new()
	radice.name = "SalaPerDF"
	_radice = radice
	get_tree().node_added.connect(_aggiunto)
	var tutta := (load(SALA) as PackedScene).instantiate()
	for percorso in PARTI:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			print("manca ", percorso)
			continue
		var tr := _globale(n, tutta)
		n.get_parent().remove_child(n)
		n.transform = tr
		radice.add_child(n)
	tutta.free()
	var look: LookSala = null
	for c in radice.find_children("*", "LookSala", true, false):
		look = c
	var we := WorldEnvironment.new()
	we.environment = look.ambiente if look else (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment)
	we.camera_attributes = look.attributi_camera if look else null
	radice.add_child(we)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	GameState.player = p
	# (fra uno scatto e l'altro non si disegna: col renderer software un fotogramma della Risalita intera costa secondi)
	RenderingServer.render_loop_enabled = false
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	for i in 30:
		await get_tree().process_frame
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	print("LookSala %s; sonde di riflesso: %s" % [look != null, radice.find_children("*", "ReflectionProbe", true, false).map(func(r): return "%s %s %s" % [r.name, r.global_position, r.size])])
	var ris := radice.get_node(^"Risalita") as Node3D
	ris.call(&"carica_subito")
	for i in 3000:
		await get_tree().process_frame
		if ris.get(&"fiume") != null:
			break
	await _fisica(120)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var df := ris.find_child("StoriaDF", true, false) as DisegnoBambino
	if df == null:
		push_error("niente StoriaDF")
		get_tree().quit(1)
		return
	var c := df.global_position
	var verso := df.global_basis.z.normalized()
	var piedi := c - Vector3.UP * df.altezza
	# prima che le stanze siano costruite (come gli scatti del 15 novembre e di stamattina): dalla porta del capannone
	# ancora vuota si vede il cielo dell'ambiente
	print("risalita pronta: %s" % AttesaZone.e_pronta(&"risalita"))
	RenderingServer.render_loop_enabled = false
	p.teleport(piedi + verso * 3.0, atan2(verso.x, verso.z), 0.0)
	await _fisica(20)
	p.look_at_point(c)
	_accendi(p.get_eye_position())
	await _fisica(8)
	await _scatta("df_3_davanti_prima_che_sia_pronta")
	# poi come nel gioco: si arriva nel corridoio solo con la Risalita pronta (AttesaZone, modo PORTA: la porta resta
	# chiusa finché le stanze non sono costruite)
	RenderingServer.render_loop_enabled = false
	var t0 := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"risalita") and Time.get_ticks_msec() - t0 < 900000:
		await get_tree().physics_frame
	print("risalita pronta: %s dopo %d s" % [AttesaZone.e_pronta(&"risalita"), (Time.get_ticks_msec() - t0) / 1000])
	await _fisica(60)
	for v in [["df_1_dalla_scala", 16.0], ["df_2_meta_corridoio", 8.0], ["df_3_davanti", 3.0]]:
		RenderingServer.render_loop_enabled = false
		p.teleport(piedi + verso * float(v[1]), atan2(verso.x, verso.z), 0.0)
		await _fisica(20)
		p.look_at_point(c)
		_accendi(p.get_eye_position())
		await _fisica(8)
		await _scatta(v[0])
	# da df_3: il raggio dalla camera verso il centro del pannello a destra (x 1050, y 300 su 1280x720)
	var cam := get_viewport().get_camera_3d()
	var o := cam.project_ray_origin(Vector2(1050, 300))
	var d := cam.project_ray_normal(Vector2(1050, 300))
	var space := p.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 30.0))
	print("PANNELLO raggio da %s verso %s: %s" % [o, d, ("%s in %s" % [String(radice.get_path_to(hit.collider)), hit.position]) if hit else "niente collisioni"])
	# le mesh visibili che il raggio attraversa (entro 30 m), con il materiale
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var b := g.global_transform * g.get_aabb()
		if b.intersects_segment(o, o + d * 30.0):
			print("PANNELLO mesh sul raggio: %s aabb %s..%s %s" % [String(radice.get_path_to(g)), b.position.snapped(Vector3.ONE * 0.01), b.end.snapped(Vector3.ONE * 0.01), _materiali(g)])
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	print("SCATTI FINITI")
	get_tree().quit()


func _materiali(g: GeometryInstance3D) -> String:
	var out := []
	if g is MeshInstance3D and (g as MeshInstance3D).mesh:
		var mi := g as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if m is BaseMaterial3D:
				out.append("%s met %.2f rug %.2f" % [m.resource_path.get_file() if m.resource_path else m.resource_name, (m as BaseMaterial3D).metallic, (m as BaseMaterial3D).roughness])
			elif m is ShaderMaterial:
				out.append("shader %s" % (m as ShaderMaterial).shader.resource_path.get_file())
	return str(out)


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_cartella.path_join(nome + ".jpg"), 0.9)
	print("SCATTO %s" % nome)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


static func _globale(n: Node3D, tutta: Node) -> Transform3D:
	var tr := n.transform
	var q := n.get_parent()
	while q and q != tutta:
		if q is Node3D:
			tr = (q as Node3D).transform * tr
		q = q.get_parent()
	if tutta is Node3D:
		tr = (tutta as Node3D).transform * tr
	return tr


func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and _radice and _radice.is_ancestor_of(n) and not _accese.has(n) and _della_scena(n):
		if not _prima.has(n):
			_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func _della_scena(n: Node) -> bool:
	return not (GameState.player and is_instance_valid(GameState.player) and GameState.player.is_ancestor_of(n))


## Accende le mesh entro raggio m dalla camera (il resto spento; il giocatore com'è).
func _accendi(da: Vector3) -> void:
	_accese.clear()
	var n_accese := 0
	for n in _radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _della_scena(g):
			continue
		if not _prima.has(g):
			_prima[g] = g.visible
		var b := g.global_transform * g.get_aabb()
		var vicino := da.clamp(b.position, b.end).distance_to(da) < raggio and bool(_prima[g])
		if vicino:
			_accese[g] = true
			n_accese += 1
		g.visible = vicino
	print("mesh accese %d di %d" % [n_accese, _prima.size()])
