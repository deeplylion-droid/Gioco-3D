extends "res://tests/costo_vista.gd"
## Uno shader nuovo contro quello di prima, nella stessa scena e nello stesso processo, a tempo fermo: per ogni vista l'immagine con uno e con
## l'altro, quanto cambia, e quanto costano le due passate dei materiali. Gli shader di prima stanno in una cartella a parte, con lo stesso nome
## di file (anche quelli inclusi): si passano solo al giro di prova, nel progetto non ci stanno.
## Uso, col renderer vero e print_gpu_profile: ... run.gd -- res://tests/confronto_materiali.gd <scena.tscn | parti:Sala,Vasche> <cartella>
##   <cartella degli shader di prima, o - per misurare solo quelli che ci sono> <vista;vista;...> [--misura=1280x720] [--comprese] [--cabine] [--buio] [--conta]
##   una vista: nome=x,y,z>x,y,z   oppure   nome=muro:x,y,z>x,y,z (dal muro che si incontra guardando lì: a un metro, a tre metri e di taglio)
## Ogni vista si scatta anche con la camera spostata di tre centimetri di lato: se di quanto cambia l'immagine cresce con gli shader nuovi, il
## muro brulica mentre si cammina.
## Con --comprese le texture restano BC7 (come nel gioco, ma llvmpipe ci mette molto di più). Con --cabine ci sono anche quelle dietro la porta
## stagna, con --buio è dopo il blackout. Con --conta, alla fine, anche quante texture legge ogni punto con gli uni e con gli altri
## (conta_letture.gd): su una scheda vera il costo dei muri è quello, i millisecondi di llvmpipe no (esegue tutti e due i rami degli if).

## Di quanto si sposta la camera, di lato, per la seconda foto di ogni vista (m).
const PASSO := 0.03

var _da := ""
var _parti: RefCounted
var _vecchi := {}      # gli shader di prima già fatti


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
	if a.has("--cabine"):
		Engine.set_meta(&"cabine_subito", true)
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
	if a.has("--buio"):
		GameState.imposta_luci(GameState.Luci.BLACKOUT)
		if _parti:
			# (dopo il blackout i muri della sala sono quelli nuovi: SalaDiPrima)
			for via: NodePath in SalaDiPrima.MURI:
				var muro: Node = (_parti.get(&"radice") as Node).get_node_or_null(via)
				if muro:
					print("MATERIALI   rivesto %s: %d superfici" % [via, Superfici.applica(muro, "sala")])
	for i in 60:
		await get_tree().process_frame
	if a.has("--cabine"):
		# (si vedono solo quando chi gioca è lì)
		GameState.player.global_position = Vector3(-0.95, 0.1, -5.0)
		for c in get_tree().root.find_children("*", "CabineARichiesta", true, false):
			c.call(&"_guarda_se_servono")
		for i in 20:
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
	if _parti:
		# (le mesh della sala partono spente: si accendono quelle vicine alla prima e all'ultima vista)
		_parti.set(&"raggio", 14.0)
		print("MATERIALI   mesh accese: %d" % _parti.call(&"accendi", viste.values()[0][0], viste.values()[-1][0]))
		for i in 20:
			await get_tree().process_frame
	Engine.time_scale = 0.0
	get_tree().paused = true
	if not a.has("--comprese"):
		print("COSTO texture decompresse: %d" % _decomprimi())
	RenderingServer.render_loop_enabled = true
	for nome: String in viste:
		var foto := {}
		for chi: String in (["nuovo"] if _da == "-" else ["nuovo", "prima"]):
			var indietro := _codice_di_prima() if chi == "prima" else Callable()
			_cam.look_at_from_position(viste[nome][0], viste[nome][1])
			await _misura_prova("%s_%s" % [nome, chi])
			foto[chi] = await _scatta("%s_%s" % [nome, chi])
			foto[chi + "_ancora"] = await _scatta("%s_%s" % [nome, chi])
			_cam.global_position += _cam.global_basis.x * PASSO
			for i in 8:
				await RenderingServer.frame_post_draw
			foto[chi + "_lato"] = await _scatta("%s_%s_lato" % [nome, chi])
			if indietro.is_valid():
				indietro.call()
		var x: Dictionary = _ris[nome + "_nuovo"]["passate"]
		if _da == "-":
			print("MATERIALI %-24s profondità %.0f ms, colore %.0f ms" % [nome, x.get("Render Depth Pre-Pass", 0.0), x.get("Render Opaque Pass", 0.0)])
			continue
		var y: Dictionary = _ris[nome + "_prima"]["passate"]
		var d := _diverse(foto["prima"], foto["nuovo"])
		var l := _diverse(foto["prima_lato"], foto["nuovo_lato"])
		print("MATERIALI %-24s immagine: media %.4f su 255, massima %d, quadretto peggiore %.2f (da sola %.4f e %.4f) | tre centimetri di lato: media %.4f, quadretto %.2f" % [nome,
				d[0], d[1], d[2], _diverse(foto["prima"], foto["prima_ancora"])[0], _diverse(foto["nuovo"], foto["nuovo_ancora"])[0], l[0], l[2]])
		var m := _diverse(foto["prima"], foto["prima_lato"])
		var n := _diverse(foto["nuovo"], foto["nuovo_lato"])
		print("MATERIALI %-24s muovendosi: cambia di %.4f (era %.4f), quadretto peggiore %.2f (era %.2f) | profondità %.0f -> %.0f ms, colore %.0f -> %.0f ms" % [nome,
				n[0], m[0], n[2], m[2], y.get("Render Depth Pre-Pass", 0.0), x.get("Render Depth Pre-Pass", 0.0), y.get("Render Opaque Pass", 0.0), x.get("Render Opaque Pass", 0.0)])
	if a.has("--conta"):
		await _conta(viste)
	get_tree().quit()


## Quante texture legge ogni punto di ogni vista.
func _conta(viste: Dictionary) -> void:
	var conta: RefCounted = load("res://tests/conta_letture.gd").new()
	for chi: String in (["nuovo"] if _da == "-" else ["nuovo", "prima"]):
		var indietro := _codice_di_prima() if chi == "prima" else Callable()
		conta.call(&"prepara", get_tree(), _cam, _trasparente, _materiali_di)
		for nome: String in viste:
			_cam.look_at_from_position(viste[nome][0], viste[nome][1])
			for i in 12:
				await RenderingServer.frame_post_draw
			var im := await _scatta("%s_%s_letture" % [nome, chi])
			print("LETTURE %-24s %-6s %s" % [nome, chi, conta.call(&"leggi", im)])
		conta.call(&"rimetti")
		if indietro.is_valid():
			indietro.call()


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
	for m in _tutti_i_materiali():
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null or sm.shader.resource_path == "":
			continue
		var via := _da.path_join(sm.shader.resource_path.get_file())
		if not FileAccess.file_exists(via):
			continue
		if not _vecchi.has(via):
			var s := Shader.new()
			s.code = _con_dentro(FileAccess.get_file_as_string(via))
			s.set_meta(&"conta_nostro", true)
			_vecchi[via] = s
		cambiati.append([sm, sm.shader])
		sm.shader = _vecchi[via]
	print("MATERIALI   shader di prima: %d, materiali %d" % [_vecchi.size(), cambiati.size()])
	return func() -> void:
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
