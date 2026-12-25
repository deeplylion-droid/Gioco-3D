extends Node
## Le giunture fra le zone, dagli occhi del giocatore, nella partita vera: si riprende da un salvataggio della strada 0.8.0, si mette
## il giocatore in ogni punto e si aspetta che le zone attorno si carichino. Si disegna solo quando si scatta, e solo le mesh vicine:
## così la sala intera sta in memoria (con la memoria di scorta). In più, per ogni punto, cento raggi contro le mesh: quelli che non
## trovano niente sono buchi verso il vuoto.
## Uso: PRESET=basso tools/scatto_sicuro.sh res://tests/griglia/giunture.gd <cartella> <salvataggio> <file.json> [viste]
##   salvataggio: dopo_1 (tests/strada_080) o il nome di una partenza di prova. Il file: {"nome": [rif, [x,y,z], rif, [x,y,z] verso cui guarda]}
##   rif: "m" mondo, "tec", "ris", "rapide", "casa", "inf", "st", "v" (vasca dello show), "mr:Nome" (Marker di Risalita; la terna si somma)

var level: Node
var p: Player
var raggio := float(OS.get_environment("RAGGIO")) if OS.get_environment("RAGGIO") != "" else 24.0
var _prima := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var viste: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[3]))
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
	RenderingServer.render_loop_enabled = false
	var via := "res://tests/strada_080/%s.json" % a[2]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(via)) if FileAccess.file_exists(via) else MenuProva.istantanea(a[2])
	if OS.get_environment("PARTI") != "":
		await _a_parti(OS.get_environment("PARTI").split(","), d)
	else:
		GameState.prepara_ripresa(d)
		get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
		for i in 60 * 120:
			await get_tree().process_frame
			level = get_tree().current_scene
			p = GameState.player
			if level and level.scene_file_path.ends_with("sala_principale.tscn") and p and p.is_inside_tree() and not GameState.is_restoring() and i > 60:
				break
	print("pronto in %s, %d s" % [p.global_position, Time.get_ticks_msec() / 1000])
	for c in p.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var quali: PackedStringArray = a[4].split(",") if a.size() > 4 else PackedStringArray(viste.keys())
	for nome in quali:
		await _vista(a[1], nome, viste[nome])
	print("GIUNTURE: finito")
	OS.kill(OS.get_process_id())


## PARTI=Tecnici,Risalita: solo quei rami della sala (la sala intera col renderer software non sta in 15 GB nemmeno con la scorta),
## con gli stessi nomi, l'innesto delle rapide se c'è Tecnici, e lo stato degli oggetti del salvataggio.
func _a_parti(parti: PackedStringArray, d: Dictionary) -> void:
	var ps: RefCounted = (load("res://tests/griglia/parti_sala.gd") as GDScript).new()
	level = await ps.carica(get_tree(), Array(parti))
	(level as Node3D).visible = true
	p = ps.giocatore
	GameState.snapshot = d
	GameState.imposta_luci(int(d.get("luci", 2)) as GameState.Luci)
	if "Tecnici" in parti:
		var inn := (load("res://innesti/sala/60_rapide_innesto.tscn") as PackedScene).instantiate()
		inn.name = "60_rapide_innesto"
		level.add_child(inn)
	for i in 60:
		await get_tree().physics_frame
	for giro in 2:
		for n in get_tree().get_nodes_in_group(&"persist"):
			var k := GameState.persist_key(n)
			if d["objects"].has(k) and n.has_method(&"load_state") and level.is_ancestor_of(n):
				n.call(&"load_state", d["objects"][k])
		for i in 60:
			await get_tree().physics_frame


func _dove(rif: String, q: Array) -> Vector3:
	var v := Vector3(q[0], q[1], q[2])
	if rif == "m":
		return v
	var ris := level.get_node(^"Risalita")
	if rif.begins_with("mr:"):
		return (ris.get_node("Marker/" + rif.substr(3)) as Node3D).global_position + v
	var n: Node3D
	match rif:
		"tec":
			n = level.get_node(^"Tecnici")
		"ris":
			n = ris
		"rapide":
			n = level.get_node(^"60_rapide_innesto").get(&"rapide")
		"casa":
			n = ris.get_node_or_null(^"Fiume")
		"inf":
			n = ris.get_node_or_null(^"Infermeria")
		"st":
			n = ris.get_node_or_null(^"StanzaPozze")
		"v":
			n = ris.get(&"vasca_show").vasca if ris.get(&"vasca_show") else null
	if n == null:
		push_error("giunture: non c'è " + rif)
		return Vector3.INF
	return n.to_global(v)


func _vista(dir: String, nome: String, v: Array) -> void:
	# due volte: la prima fa caricare le zone attorno (a richiesta), la seconda mette il giocatore dove si deve
	var qui := Vector3.INF
	for giro in 2:
		qui = _dove(v[0], v[1])
		if qui == Vector3.INF:
			print("NON C'È %s" % nome)
			return
		p.teleport(qui, 0.0, 0.0)
		for i in (240 if giro == 0 else 40):
			await get_tree().physics_frame
	var mira := _dove(v[2], v[3])
	p.look_at_point(mira)
	for i in 6:
		await get_tree().physics_frame
	var occhio := p.camera.global_position
	var n := 0
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if p.is_ancestor_of(g):
			continue
		if _prima.has(g):
			g.visible = true
			_prima.erase(g)
		if not g.visible:
			continue
		if not (g.global_transform * g.get_aabb()).grow(raggio).has_point(occhio):
			_prima[g] = true
			g.visible = false
		else:
			n += 1
	var buchi := _buchi(occhio)
	print("VISTA %s in %s (chiesto %s), %d mesh, raggi nel vuoto %d su 91: %s" % [nome, p.global_position.snapped(Vector3.ONE * 0.01), qui.snapped(Vector3.ONE * 0.01), n,
			buchi.size(), buchi.slice(0, 6)])
	RenderingServer.render_loop_enabled = true
	for i in (int(OS.get_environment("FERMI")) if OS.get_environment("FERMI") != "" else 34):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(nome + ".jpg"), 0.92)
	RenderingServer.render_loop_enabled = false
	print("salvato ", nome, " a %d s" % (Time.get_ticks_msec() / 1000))


## 13 × 7 raggi nell'inquadratura: [colonna, riga] di quelli che non toccano nessuna mesh accesa né collisione.
func _buchi(occhio: Vector3) -> Array:
	var fuori := []
	var t := tan(deg_to_rad(p.camera.fov) * 0.5)
	var spazio := p.get_world_3d().direct_space_state
	var liberi := []
	for r in 7:
		for c in 13:
			var dir := (p.camera.global_basis * Vector3((c - 6) / 6.0 * 0.96 * t * 16.0 / 9.0, (3 - r) / 3.0 * 0.96 * t, -1.0)).normalized()
			var q := PhysicsRayQueryParameters3D.create(occhio, occhio + dir * 80.0)
			if spazio.intersect_ray(q).is_empty():
				liberi.append([c, r, dir])
	for l in liberi:
		fuori.append([l[0], l[1]])
	return fuori
