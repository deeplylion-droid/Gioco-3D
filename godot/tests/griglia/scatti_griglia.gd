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
	await _carica(parte)
	cam = Camera3D.new()
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	cam.fov = float(Grafica.valore("fov"))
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
		Engine.time_scale = 12.0
		for i in int(v.get("fermi", 14)):
			await get_tree().process_frame
		Engine.time_scale = 1.0
		_fermi(ora)
		for i in 6:
			if ora == "lampo":
				_lampo()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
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
		radice = await ps.carica(get_tree(), PARTI[parte])
		giocatore = ps.giocatore
		UnificaMateriali.unifica(radice)
		if parte in ["sala", "acquari"]:
			_nebbia_della_sala()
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
