extends Node
## Scatti di «Ti cerca» (jilly-mente, 4) dagli occhi del giocatore: la sala vera a pezzi (la sala intera non entra in
## memoria), al buio, coi sette giocattoli in fila, lei affiorata col faro acceso. Fra uno scatto e l'altro il motore non
## disegna: i secondi di gioco passano in fretta.
## Uso: scatti_ti_cerca.gd <cartella> [viste separate da virgole: serranda,dietro,trovato,alto,lato] [preset]

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Vasche"]
## (con 20 m, la statua e la mascotte il renderer software finisce la memoria: 24 dicembre)
var RAGGIO := float(OS.get_environment("RAGGIO")) if OS.has_environment("RAGGIO") else 11.0
## nome -> [uscita (0 est, 1 ovest, 2 nord, 3 sud), giocatore, guarda, il faro guarda (o null: te), accucciato, fov]
const VISTE := {
	"serranda": [2, Vector3(-15.6, 0.05, 18.3), Vector3(-14.2, 0.9, 5.0), Vector3(-17.2, 0.3, 11.5), false],
	"dietro": [2, Vector3(-18.2, 0.05, 11.2), Vector3(-15.9, 0.55, 6.6), Vector3(-17.4, 0.3, 9.8), true],
	"ombre": [2, Vector3(-18.9, 0.05, 9.0), Vector3(-15.5, 0.5, 17.5), Vector3(-15.4, 0.3, 13.6), true],
	"trovato": [2, Vector3(-15.2, 0.05, 11.2), Vector3(-12.5, 0.6, 4.6), null, false],
	"lato": [1, Vector3(-18.9, 0.05, 4.9), Vector3(-15.0, 0.5, 0.6), Vector3(-18.6, 0.3, 1.8), true],
	"alto": [2, Vector3(-15.2, 9.0, 9.0), Vector3(-15.3, 0.0, 8.2), Vector3(-16.8, 0.3, 10.8), false],
}

var _radice: Node3D
var _prima := {}
var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[1]
	DirAccess.make_dir_recursive_absolute(_out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	RenderingServer.render_loop_enabled = false
	_radice = Node3D.new()
	_radice.name = "SalaACerca"
	get_tree().node_added.connect(_aggiunto)
	var tutta := (load(SALA) as PackedScene).instantiate()
	var look: LookSala
	for percorso in PARTI:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			print("manca ", percorso)
			continue
		n.get_parent().remove_child(n)
		_radice.add_child(n)
		if n is LookSala:
			look = n
	tutta.free()
	_sfoltisci()
	for n in _radice.find_children("*", "", true, false):
		if n is VoxelGI or n is ReflectionProbe or n is LightmapGI or n is GPUParticles3D or n is FogVolume:
			n.queue_free()
	var we := WorldEnvironment.new()
	we.environment = look.ambiente if look else (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment)
	we.camera_attributes = look.attributi_camera if look else null
	_radice.add_child(we)
	get_tree().root.add_child(_radice)
	get_tree().current_scene = _radice
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	_radice.add_child(p)
	GameState.player = p
	await _fisica(5)
	p.add_item(&"zaino_pompa", 1, "")
	p.water_pack.set_equipped(true, false)
	p.camera.make_current()
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(90)
	var buio := LeiSalaAlBuio.new()
	buio.vasca_grande = _radice.get_node(^"Vasche/VascaArrivo")
	buio.set_physics_process(false)
	_radice.add_child(buio)
	# (PRIMA=1: la stessa inquadratura com'era, senza fila né faro, la luce che gira nella vasca)
	var com_era := OS.has_environment("PRIMA")
	if com_era:
		AcquaDiLei.acqua_brilla = false
	else:
		buio.cerca.metti_la_fila(_radice)
	var ac := buio.acqua
	var c := buio.cerca
	print("fila %d giocattoli, a galla %s" % [c.fila.size(), c.galla])
	print("pronto, memoria %d MB" % (OS.get_static_memory_usage() / 1048576))
	for nome in (a[2].split(",") if a.size() > 2 else PackedStringArray()):
		if ":" in nome:
			await _momenti(nome, buio, p)
	for nome in (a[2].split(",") if a.size() > 2 else PackedStringArray(VISTE.keys())):
		if ":" in nome:
			continue
		var v: Array = VISTE[nome]
		var q: Node3D = buio._punti[v[0]]
		if ac.fase == AcquaDiLei.Fase.AFFIORA:
			ac.immergi(0.05)
			await _fisica(10)
		p.is_crouching = false
		if nome == "alto":
			p.set_physics_process(false)
		p.teleport(v[1])
		await _fisica(3)
		if v[4]:
			Input.action_press(&"crouch")
		await _fisica(40)
		var meta: Vector3 = v[3] if v[3] != null else p.camera.global_position
		c._uscita = q
		Lei.crede_sia_li = meta
		for i in 240:
			c._totale += 1.0 / 60.0
			c._sposta_galla(1.0 / 60.0)
		if com_era:
			ac.gira(PackedVector3Array([ac._sotto(q), ac._sotto(buio._punti[0])]), 0.3)
			p.look_at_point(v[2])
			_accendi(p.camera.global_position, v[2])
			await _fisica(70)
			await _foto(nome + "_prima")
			ac.lascia()
			continue
		if not ac.affiora(q, meta, 0.72, "affacciata", 0.1):
			print("non affiora: ", ac.fase, " ", ac.lei_altrove(), " ", ac.bambino_in_vista())
		await _fisica(20)
		c._prepara_il_giro(p)
		c.faro.riconosce = v[3] == null
		c.faro._dir = (meta - AcquaDiLei._lei.get_eye_position()).normalized()
		c.faro.accendi(meta, 0.05)
		p.look_at_point(v[2])
		_accendi(p.camera.global_position, v[2])
		await _fisica(70)
		p.look_at_point(v[2])
		await _foto(nome)
		print("SCATTO %s occhio %s cam %s visto %s tocca %s cono %.0f memoria %d MB" % [nome, AcquaDiLei._lei.get_eye_position().snapped(Vector3.ONE * 0.01), p.camera.global_position.snapped(Vector3.ONE * 0.01), c.faro.visto, c.faro.tocca(p), c.faro.spot_angle, OS.get_static_memory_peak_usage() / 1048576])
		Input.action_release(&"crouch")
		c.faro.spegni(0.01)
		await _fisica(5)
	get_tree().quit()


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 7:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false


## Le scene da sola e le prese, a secondi scelti: sola:il_sorriso:3.5/7/12  morte:pupilla:0.4/1.2/2.2
func _momenti(che: String, buio: LeiSalaAlBuio, p: Player) -> void:
	var d := che.split(":")
	var ac := buio.acqua
	var da := Vector3(-17.8, 0.05, 9.0)
	p.teleport(da)
	await _fisica(10)
	p.look_at_point(Vector3(-13.2, 0.5, 3.6))
	_accendi(p.camera.global_position, Vector3(-12.5, 0.5, 4.0))
	var scena: ScenaSola
	var presa: MorteLei
	if d[0] == "sola":
		scena = ScenaSola.crea(ac, buio._punti[2], StringName(d[1]), 40.0)
	else:
		p.teleport(Vector3(-12.5, 0.05, 8.6))
		await _fisica(5)
		p.look_at_point(Vector3(-12.5, 2.5, 4.6) if d[1] == "pupilla" else Vector3(-12.5, 1.5, 15.0))
		await _fisica(3)
		ac.portata = 0.0
		ac.chiama(buio._punti[2])
		for i in 600:
			await get_tree().physics_frame
			if ac.fase == AcquaDiLei.Fase.SU:
				break
		ac.set_physics_process(false)
		p.input_enabled = false
		p.set_physics_process(false)
		p.set_process(false)
		p.water_pack.visible = d[1] == "pupilla"
		presa = MorteLei.new()
		add_child(presa)
		presa.comincia(AcquaDiLei._lei, p.camera.global_transform, StringName(d[1]))
	var t := 0.0
	for s in d[2].split("/"):
		while t < float(s):
			if presa:
				p.camera.global_transform = presa.passo(t)
			await get_tree().process_frame
			t += 1.0 / 60.0
		RenderingServer.render_loop_enabled = true
		for i in 8:
			if presa:
				p.camera.global_transform = presa.passo(t)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%s_%s.png" % [d[0], d[1], s]))
		RenderingServer.render_loop_enabled = false
		print("SCATTO %s %s fase %s occhio %s cam %s distanza %.2f" % [che, s, ac.fase, AcquaDiLei._lei.get_eye_position().snapped(Vector3.ONE * 0.01), p.camera.global_position.snapped(Vector3.ONE * 0.01), p.camera.global_position.distance_to(AcquaDiLei._lei.get_eye_position())])
	if scena:
		scena.finisci()
	if presa:
		presa.queue_free()
		get_tree().quit()
	await _fisica(130)


## Toglie prima di metterle nella scena le mesh lontane dalla vasca d'arrivo: il motore prepara le pipeline anche di quelle
## nascoste, ed è lì che il renderer software finisce la memoria. Restano la strada, la vasca, i muri a ovest e a nord.
const TIENI_SALA := AABB(Vector3(-21, -3, -5), Vector3(17, 12, 26))
## (PALCO=1: solo la vasca e quello che le sta attaccato, per provare in pochi minuti una posa di lei)
var TIENI := AABB(Vector3(-16.5, -3, -3.5), Vector3(8, 3.4, 11)) if OS.has_environment("PALCO") else TIENI_SALA


func _sfoltisci() -> void:
	var tolte := 0
	var tenute := 0
	for n in _radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var t := Transform3D.IDENTITY
		var q: Node = g
		while q and q != _radice:
			if q is Node3D:
				t = (q as Node3D).transform * t
			q = q.get_parent()
		var b := AABB()
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			b = t * (g as MeshInstance3D).mesh.get_aabb()
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			b = t * (g as MultiMeshInstance3D).multimesh.get_aabb()
		if g is GPUParticles3D or not TIENI.intersects(b) or (String(g.name).begins_with("ogg_") and (b.size.length() < 0.35 or OS.has_environment("PALCO"))):
			if g is MeshInstance3D and not String(g.name).begins_with("ogg_"):
				(g as MeshInstance3D).mesh = null
				g.visible = false
			elif g is MeshInstance3D and not TIENI.grow(2.0).intersects(b) and not String(g.name) in ["ogg_paperella_gigante_0", "ogg_pallone_spiaggia_2", "ogg_orsacchiotto_grande_10", "ogg_lettino_plastica_21"]:
				(g as MeshInstance3D).mesh = null
				g.visible = false
			tolte += 1
		else:
			tenute += 1
	print("mesh tenute %d, tolte %d" % [tenute, tolte])


func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and _radice and (_radice.is_ancestor_of(n)) and not _prima.has(n) and not _di_lei(n):
		_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func _di_lei(n: Node) -> bool:
	while n:
		if n is MedusaAffacciata or n is Player or n is AcquaDiLei:
			return true
		n = n.get_parent()
	return false


func _accendi(da: Vector3, a: Vector3) -> void:
	var quante := 0
	var mat := {}
	for g: GeometryInstance3D in _prima.keys():
		if is_instance_valid(g):
			var b := g.global_transform * g.get_aabb()
			g.visible = bool(_prima[g]) and (da.clamp(b.position, b.end).distance_to(da) < RAGGIO * 0.5 or a.clamp(b.position, b.end).distance_to(a) < RAGGIO)
			if g.visible:
				quante += 1
				if g is MeshInstance3D and (g as MeshInstance3D).mesh:
					for k in (g as MeshInstance3D).mesh.get_surface_count():
						mat[(g as MeshInstance3D).get_active_material(k)] = true
	print("accese %d mesh, %d materiali" % [quante, mat.size()])
