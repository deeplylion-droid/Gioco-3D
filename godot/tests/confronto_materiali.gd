extends "res://tests/costo_vista.gd"
## Uno shader nuovo contro quello di prima, nella stessa scena e nello stesso processo, a tempo fermo: per ogni vista l'immagine con uno e con
## l'altro, quanto cambia, e quanto costano le due passate dei materiali. Gli shader di prima stanno in una cartella a parte, con lo stesso nome
## di file (anche quelli inclusi): si passano solo al giro di prova, nel progetto non ci stanno.
## Uso, col renderer vero e print_gpu_profile: ... run.gd -- res://tests/confronto_materiali.gd <scena.tscn | parti:Sala,Vasche> <cartella>
##   <cartella degli shader di prima> <vista;vista;...> [--misura=1280x720] [--comprese]
##   una vista: nome=x,y,z>x,y,z   oppure   nome=muro:x,y,z>x,y,z (dal muro che si incontra guardando lì: a un metro, a tre metri e di taglio)
## Con --comprese le texture restano BC7 (come nel gioco, ma llvmpipe ci mette molto di più).

var _da := ""
var _parti: RefCounted


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	attesa_ombre = 6
	var a := OS.get_cmdline_user_args()
	cartella = a[2]
	_da = a[3]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	seed(1)
	Grafica.applica_preset("alto")
	var misura := Vector2i(1280, 720)
	for x in a:
		if x.begins_with("--misura="):
			misura = Vector2i(int(x.get_slice("=", 1).get_slice("x", 0)), int(x.get_slice("x", 1)))
	RenderingServer.render_loop_enabled = false
	if a[1].begins_with("parti:"):
		_parti = load("res://tests/collaudo/parti_sala.gd").new()
		await _parti.call(&"carica", get_tree(), Array(a[1].trim_prefix("parti:").split(",")))
	elif a[1].contains("/interni/") or a[1].contains("/tecnici/"):
		get_tree().change_scene_to_file(a[1])
	else:
		var env := WorldEnvironment.new()
		env.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
		get_tree().root.add_child(env)
		get_tree().root.add_child((load(a[1]) as PackedScene).instantiate())
	for i in 60:
		await get_tree().process_frame
	get_window().size = misura
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.near = 0.05
	get_tree().root.add_child(_cam)
	_cam.make_current()
	await get_tree().physics_frame
	var viste := {}
	for v in a[4].split(";"):
		var nome := v.get_slice("=", 0)
		var punti := v.get_slice("=", 1)
		var da := _v(punti.trim_prefix("muro:").get_slice(">", 0))
		var verso := _v(punti.get_slice(">", 1))
		if punti.begins_with("muro:"):
			viste.merge(_dal_muro(nome, da, verso))
		else:
			viste[nome] = [da, verso]
	Engine.time_scale = 0.0
	get_tree().paused = true
	if not a.has("--comprese"):
		print("COSTO texture decompresse: %d" % _decomprimi())
	RenderingServer.render_loop_enabled = true
	for nome: String in viste:
		_cam.look_at_from_position(viste[nome][0], viste[nome][1])
		await _misura_prova(nome + "_nuovo")
		var nuova := await _scatta(nome + "_nuovo")
		var ancora := await _scatta(nome + "_nuovo")
		var indietro := _codice_di_prima()
		await _misura_prova(nome + "_prima")
		var vecchia := await _scatta(nome + "_prima")
		indietro.call()
		var d := _diverse(vecchia, nuova)
		var r := _diverse(nuova, ancora)
		var x: Dictionary = _ris[nome + "_nuovo"]["passate"]
		var y: Dictionary = _ris[nome + "_prima"]["passate"]
		print("MATERIALI %-24s immagine: media %.4f su 255, massima %d, quadretto peggiore %.2f (da sola %.4f) | profondità %.0f -> %.0f ms, colore %.0f -> %.0f ms" % [nome,
				d[0], d[1], d[2], r[0], y.get("Render Depth Pre-Pass", 0.0), x.get("Render Depth Pre-Pass", 0.0), y.get("Render Opaque Pass", 0.0), x.get("Render Opaque Pass", 0.0)])
	get_tree().quit()


## Le tre viste di un muro: a un metro, a tre metri (o quanto ce n'è) e di taglio.
func _dal_muro(nome: String, da: Vector3, verso: Vector3) -> Dictionary:
	var spazio := _cam.get_world_3d().direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + (verso - da).normalized() * 60.0))
	if r.is_empty():
		print("MATERIALI %s: nessun muro" % nome)
		return {nome: [da, verso]}
	var p: Vector3 = r["position"]
	var n: Vector3 = r["normal"]
	var su := Vector3.UP if absf(n.y) < 0.9 else Vector3.BACK
	var lungo := n.cross(su).normalized()
	var libero := 3.0
	var dietro := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p + n * 0.05, p + n * 3.2))
	if not dietro.is_empty():
		libero = maxf((dietro["position"] as Vector3).distance_to(p) - 0.15, 0.6)
	print("MATERIALI %s: muro in %s, normale %s, spazio %.1f" % [nome, p, n, libero])
	return {nome + "_1m": [p + n * minf(1.0, libero), p + lungo * 0.001], nome + "_3m": [p + n * minf(3.0, libero), p + lungo * 0.001],
		nome + "_taglio": [p + n * 0.35 - lungo * 0.5, p + n * 0.02 + lungo * 2.5]}


## I materiali con lo shader che c'è in [member _da], con lo stesso nome di file: di nuovo quello.
func _codice_di_prima() -> Callable:
	var cambiati := []
	var fatti := {}
	for m in _tutti_i_materiali():
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null:
			continue
		var via := _da.path_join(sm.shader.resource_path.get_file())
		if not FileAccess.file_exists(via):
			continue
		if not fatti.has(via):
			var s := Shader.new()
			s.code = _con_dentro(FileAccess.get_file_as_string(via))
			fatti[via] = s
		cambiati.append([sm, sm.shader])
		sm.shader = fatti[via]
	print("MATERIALI   shader di prima: %d, materiali %d" % [fatti.size(), cambiati.size()])
	var filtro: int = get_viewport().get(&"anisotropic_filtering_level")
	get_viewport().set(&"anisotropic_filtering_level", 4)      # (16x, com'era con «alto»)
	return func() -> void:
		get_viewport().set(&"anisotropic_filtering_level", filtro)
		for c: Array in cambiati:
			(c[0] as ShaderMaterial).shader = c[1]


func _con_dentro(codice: String) -> String:
	var fuori := PackedStringArray()
	for r in codice.split("\n"):
		if r.strip_edges().begins_with("#include"):
			var via := r.get_slice("\"", 1)
			var vecchio := _da.path_join(via.get_file())
			fuori.append(_con_dentro(FileAccess.get_file_as_string(vecchio if FileAccess.file_exists(vecchio) else via)))
		else:
			fuori.append(r)
	return "\n".join(fuori)
