extends Node
## Gli scatti della griglia: le viste della strada (docs/griglia/viste.json) dagli occhi del giocatore, coi materiali e le
## luci veri, una zona alla volta (la sala intera sul renderer software non sta in memoria). Gli stessi punti e gli stessi
## stati per ogni build: è il «prima e dopo» di tutte le squadre. Gira anche sulla 0.6.1 (non usa niente di più nuovo).
## Uso (dalla radice): tools/griglia/scatta.sh <parte> <cartella> [viste separate da virgole, o «cartoline»]
## parte: interni, sala, acquari, tecnici, risalita, torre, inseguimento, sottomarino (il campo «carica» delle viste).
## Gli stati: viva; morta (dopo il risveglio: LuciRisveglio in scena e LuciBianche, quindi il blackout vero); lampo.

const PARTI_SALA := preload("res://tests/griglia/parti_sala.gd")
const STATI := preload("res://tests/collaudo/stati.gd")
const PARTI := {
	"interni": ["Interni"],
	"tecnici": ["Tecnici"],
	"sala": ["Sala", "LuciSala", "Vasca", "Vasche", "Piscina"],
	"acquari": ["Sala", "LuciSala", "Vasche", "Gioco/EnigmaAcquari"],
	# la sala unita: tutto quello che si vede insieme, con gli innesti delle squadre (serve la memoria di scorta)
	"unita": ["Sala", "LuciSala", "Vasca", "Vasche", "Piscina", "Gioco/EnigmaAcquari", "Gioco/LeiSbuca"],
	# la sala coi suoi scivoli in cielo e le palme (CieloSala: nelle altre parti non c'è), senza lei e senza vasche
	"palme": ["Sala", "LuciSala", "Piscina", "CieloSala", "Mascotte"],
}

var ps: RefCounted
var radice: Node3D
var giocatore: Player
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var parte: String = a[1]
	var cartella: String = a[2]
	var chieste: String = a[3] if a.size() > 3 else ""
	DirAccess.make_dir_recursive_absolute(cartella)
	var file := OS.get_environment("VISTE")
	var tutte: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	var viste := []
	for nome in tutte:
		var v: Dictionary = tutte[nome]
		if v.get("carica", "") != parte:
			continue
		if chieste == "" or (chieste == "cartoline" and v.get("cartolina", false)) or nome in chieste.split(","):
			v["nome"] = nome
			viste.append(v)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "alto")
	# BUIO=1.5: la manopola «Buio» (divide l'esposizione), per provare una zona più scura senza toccare le schede
	if OS.get_environment("BUIO") != "":
		RegiaLuce.buio = float(OS.get_environment("BUIO"))
	# (mentre si carica non si disegna: col renderer software il tunnel restava più di dieci minuti sui primi fotogrammi)
	# (il 3D della finestra spento, non il ciclo del renderer: il tunnel aspetta dei frame_post_draw per preparare il mare)
	get_tree().root.disable_3d = true
	await _carica(parte)
	get_tree().root.disable_3d = false
	printerr("CRONO: caricata la parte %s, preset %s, %.0f s dall'avvio" % [parte, Grafica.preset_attuale() if Grafica.has_method(&"preset_attuale") else "?", Time.get_ticks_msec() / 1000.0])
	cam = Camera3D.new()
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	cam.fov = float(Grafica.valore("fov"))
	# ANISO=0: senza filtro anisotropico (llvmpipe lo fa con un ciclo sui texel: con derivate enormi non finisce più)
	if OS.get_environment("ANISO") != "":
		get_viewport().anisotropic_filtering_level = int(OS.get_environment("ANISO")) as Viewport.AnisotropicFiltering
		print("ANISO %d" % get_viewport().anisotropic_filtering_level)
	# SENZA=ReflectionProbe,VoxelGI: spegne tutti i nodi di quelle classi (per cercare che cosa pianta il fotogramma)
	for classe in OS.get_environment("SENZA").split(",", false):
		for n in get_tree().root.find_children("*", classe, true, false):
			(n as Node3D).visible = false
			print("SENZA %s" % n.get_path())
	if OS.get_environment("GRUPPI") != "":
		await _per_gruppi(viste[0])
		return
	await _fisica(30)
	# prima gli stati vivi, poi il lampo, poi i morti: il blackout non torna indietro pulito
	var ordine := {"viva": 0, "lampo": 1, "morta": 2}
	viste.sort_custom(func(x, y): return ordine[x["stato"]] < ordine[y["stato"]])
	var t0 := Time.get_ticks_msec()
	var ora := ""
	for v in viste:
		if v["stato"] != ora:
			ora = v["stato"]
			GameState.imposta_luci(GameState.Luci.BLACKOUT if ora == "morta" else GameState.Luci.PRIMA_DEL_RISVEGLIO)
		_vai(v)
		if v.get("lei_fossa", false):
			STATI.applica(radice, "lei_fossa")
			var fossa := radice.get_node(^"Gioco/LeiSbuca").get(&"superficie_fossa") as Node3D
			var c := (fossa as MeshInstance3D).global_transform * (fossa as MeshInstance3D).get_aabb().get_center()
			cam.look_at(c + Vector3.UP * 0.9)
			print("FOSSA %s dalla camera %s" % [c, cam.global_position])
		Engine.time_scale = 12.0
		for i in int(v.get("fermi", 14)):
			var t1 := Time.get_ticks_msec()
			await get_tree().process_frame
			if OS.get_environment("CRONO") != "":
				printerr("CRONO %s fotogramma %d: %.1f s" % [v["nome"], i, (Time.get_ticks_msec() - t1) / 1000.0])
		Engine.time_scale = 1.0
		_fermi(ora)
		for i in 6:
			if ora == "lampo":
				_lampo()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var amb: Environment = cam.environment if cam.environment else cam.get_world_3d().environment
		print("REGIA %s zona=%s stato=%s esposizione=%.3f ambiente=%.3f contrasto=%.2f" % [v["nome"], RegiaLuce.zona, RegiaLuce.stato, amb.tonemap_exposure, amb.ambient_light_energy, amb.tonemap_agx_contrast])
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(v["nome"] + ".jpg"), 0.92)
		print("salvato %s.jpg (%s) %.0f s" % [v["nome"], ora, (Time.get_ticks_msec() - t0) / 1000.0])
	print("GRIGLIA: finito, %d scatti" % viste.size())
	get_tree().quit()


func _vai(v: Dictionary) -> void:
	var p: Vector3
	var yaw: float
	if v.has("s"):
		# il tunnel: metri lungo la strada, di lato (-1, 1 le banchine), gradi rispetto al verso della strada
		var t := radice.get_node(^"SalaSottomarino") as SalaSottomarino
		var s := float(v["s"])
		var lato := float(v.get("lato", -1.0))
		var largo := lato * t.canale if absf(lato) < 0.99 else signf(lato) * (t.canale + t.banchina * 0.5)
		p = t.punto(s) + t.destra(s) * largo + Vector3.UP * (t.piano - t.acqua + 1.6)
		var d := t.direzione(s)
		yaw = atan2(-d.x, -d.z) + deg_to_rad(float(v.get("yaw", 0.0)))
	else:
		p = Vector3(v["pos"][0], v["pos"][1], v["pos"][2])
		yaw = deg_to_rad(float(v["yaw"]))
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(v.get("pitch", -5.0))), yaw, 0.0)), p)
	giocatore.global_position = p - Vector3(0, 1.6, 0)
	for z in get_tree().get_nodes_in_group(ZonaNebbiaViola.GRUPPO):
		(z as ZonaNebbiaViola).controlla_subito()
	if ps:
		ps.accendi(p, p - cam.global_basis.z * 3.0)


## I neon che sfarfallano fermi accesi e la tempesta ferma: due giri uguali devono dare scatti uguali.
func _fermi(stato: String) -> void:
	for n in radice.find_children("*", "Neon", true, false):
		if stato != "morta" and (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
			(n as Neon).livello = 1.0
	for t in get_tree().root.find_children("*", "Tempesta", true, false):
		t.set(&"automatica", false)
		if stato != "lampo":
			t.set(&"_impulsi", [])
			if t.has_method(&"ferma"):
				t.call(&"ferma", 0.0)   # (se no il lampo di prima resta acceso negli stati dopo)


func _lampo() -> void:
	for t in get_tree().root.find_children("*", "Tempesta", true, false):
		if t.has_method(&"ferma"):
			t.call(&"ferma", 1.0)
		elif (t.get(&"_impulsi") as Array).is_empty():
			(t as Tempesta).lampo_ora(1.0, 1.0, 0.6)


func _carica(parte: String) -> void:
	if PARTI.has(parte):
		ps = PARTI_SALA.new()
		ps.raggio = 22.0
		# SOLO_PARTI=Sala,LuciSala: solo quei pezzi (per cercare quello che pianta il fotogramma)
		var pezzi: Array = PARTI[parte]
		if OS.get_environment("SOLO_PARTI") != "":
			pezzi = Array(OS.get_environment("SOLO_PARTI").split(","))
		radice = await ps.carica(get_tree(), pezzi)
		giocatore = ps.giocatore
		UnificaMateriali.unifica(radice)
		if parte in ["sala", "acquari", "unita", "palme"]:
			_nebbia_della_sala()
		if parte in ["sala", "unita", "palme"] and ResourceLoader.exists("res://scripts/zone/innesti.gd"):
			# (la sala li monta da sé, ma qui il suo script non c'è)
			(load("res://scripts/zone/innesti.gd") as GDScript).call(&"monta", radice, &"sala")
		if parte == "acquari":
			STATI.applica(radice, "risolto" if OS.get_environment("RISOLTO") != "" else "ritorno")
	elif parte == "risalita":
		var z := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
		z.set(&"a_richiesta", false)
		_da_sola(z)
		await _fisica(10)
		z.call(&"carica_subito")
		for i in 6000:
			await get_tree().physics_frame
			if z.get(&"fiume") != null and z.get(&"infermeria") != null and AttesaZone.e_pronta(&"risalita"):
				break
		STATI.mostra_nascosti(radice)
	elif parte == "sottomarino":
		var s := SalaSottomarino.new()
		s.name = "SalaSottomarino"
		_da_sola(s)
		await s.costruisci_a_pezzi()
	else:
		var via: String = {"torre": "res://scenes/sala/torre/sala_torre.tscn",
				"inseguimento": "res://scenes/sala/inseguimento/sala_inseguimento.tscn"}[parte]
		_da_sola((load(via) as PackedScene).instantiate())
		await _fisica(240 if parte == "torre" else 120)
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	giocatore.visible = false
	if radice.find_children("*", "LuciRisveglio", true, false).is_empty():
		var lr := LuciRisveglio.new()
		lr.name = "LuciRisveglio"
		radice.add_child(lr)


func _da_sola(scena: Node) -> void:
	radice = Node3D.new()
	radice.name = "ZonaSola"
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	giocatore = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	radice.add_child(giocatore)
	GameState.player = giocatore
	radice.add_child(scena)


## La nebbia viola che nella sala vera mette sala_principale.gd.
func _nebbia_della_sala() -> void:
	var scatola: AABB = (load("res://scripts/game/sala_principale.gd") as Script).get_script_constant_map()["NEBBIA_SALA"]
	var z := ZonaNebbiaViola.new()
	z.name = "NebbiaViola"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = scatola.size
	cs.shape = b
	cs.position = scatola.get_center()
	z.add_child(cs)
	z.quota = 0.0
	z.luci = [^"../Sala", ^"../LuciSala"]
	radice.add_child(z)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Quale materiale pianta il fotogramma: si parte con tutte le mesh spente e si accendono per shader, un gruppo alla volta,
## scrivendo prima e dopo. L'ultima riga «accendo» senza il suo tempo è il colpevole. (GRUPPI=1)
func _per_gruppi(v: Dictionary) -> void:
	_vai(v)
	var gruppi := {}
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var chiave := "standard"
		var mats: Array = [g.material_override, g.material_overlay]
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				mats.append((g as MeshInstance3D).get_active_material(i))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
			for i in (g as MultiMeshInstance3D).multimesh.mesh.get_surface_count():
				mats.append((g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and (m as ShaderMaterial).shader:
				var via := (m as ShaderMaterial).shader.resource_path
				chiave = via if via != "" else "shader senza file (%s)" % g.name
				break
		if g is GPUParticles3D or g is CPUParticles3D:
			chiave = "particelle " + chiave
		if not gruppi.has(chiave):
			gruppi[chiave] = []
		gruppi[chiave].append(g)
	for k in gruppi:
		for g in gruppi[k]:
			(g as GeometryInstance3D).visible = false
	_crono("vuoto (luci, nebbia, cielo, effetti)")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if OS.get_environment("GRUPPI") == "luci":
		await _per_luci(gruppi)
		return
	var ordine := gruppi.keys()
	ordine.sort()
	for k in ordine:
		_crono("%s: %d nodi, il primo %s" % [k, gruppi[k].size(), radice.get_path_to(gruppi[k][0])])
		for g in gruppi[k]:
			if is_instance_valid(g):
				(g as GeometryInstance3D).visible = true
		await get_tree().process_frame
		await get_tree().process_frame
	_crono("fine")
	get_tree().quit()


var _t_crono := 0


func _crono(cosa: String) -> void:
	var ora := Time.get_ticks_msec()
	printerr("   fatto in %.1f s" % ((ora - _t_crono) / 1000.0) if _t_crono > 0 else "")
	printerr("GRUPPO accendo %s" % cosa)
	_t_crono = ora


## Quale luce: con le sole mesh del bagnato (wet_surface) accese, prima senza luci, poi una luce alla volta. (GRUPPI=luci)
func _per_luci(gruppi: Dictionary) -> void:
	radice.process_mode = Node.PROCESS_MODE_DISABLED
	var luci: Array[Light3D] = []
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		if (n as Light3D).is_visible_in_tree():
			luci.append(n)
			(n as Light3D).visible = false
	var gi: Array[Node3D] = []
	for classe in ["VoxelGI", "ReflectionProbe", "Decal"]:
		for n in get_tree().root.find_children("*", classe, true, false):
			if (n as Node3D).is_visible_in_tree():
				gi.append(n)
				(n as Node3D).visible = false
	_crono("le mesh del bagnato, senza luci (%d) né GI, sonde e decal (%d)" % [luci.size(), gi.size()])
	for g in gruppi.get("res://addons/acqua/shaders/wet_surface.gdshader", []):
		(g as GeometryInstance3D).visible = true
	for i in 2:
		await get_tree().process_frame
	for g in gi:
		_crono("%s %s" % [g.get_class(), radice.get_path_to(g)])
		g.visible = true
		for i in 2:
			await get_tree().process_frame
	for l in luci:
		_crono("%s %s in %s energia %.2f portata %s ombra %s proiettore %s" % [l.get_class(), radice.get_path_to(l), l.global_position.snapped(Vector3.ONE * 0.1),
				l.light_energy, l.get(&"omni_range") if l is OmniLight3D else l.get(&"spot_range"), l.shadow_enabled, l.light_projector != null])
		l.visible = true
		for i in 2:
			await get_tree().process_frame
	_crono("fine")
	get_tree().quit()
