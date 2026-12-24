extends Node
## Giro del capitolo 0.6.1 (collaudo, 21 dicembre), passata dagli occhi con i materiali e le luci veri: una zona alla
## volta, caricata da sola come negli scatti per parti (la sala intera su llvmpipe non sta in memoria), i neon che
## sfarfallano fermi accesi e il fulmine della tempesta fermo. Per ogni riga della lista (nome x y z yaw pitch, come
## punti_giro.py: yaw 0 guarda verso -z) uno scatto 640x360 e il tempo dei fotogrammi su quella vista (media e
## massimo su 20 fotogrammi, dopo che l'esposizione si è assestata). GZ:.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 640x360 --script res://tests/run.gd --
##   res://tests/collaudo/giro_parti.gd <zona> <luci accese|buio> <lista> <cartella> [stato della sala]
## zona: Interni, Sala, Tecnici (parti della sala), risalita, torre, inseguimento, sottomarino.

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
const STATI := preload("res://tests/collaudo/stati.gd")
var ps
var radice: Node3D
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _scena_sola(nome: String, scena: Node) -> void:
	ps = null
	radice = Node3D.new()
	radice.name = nome
	get_tree().root.add_child(radice)
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	radice.add_child(scena)
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	radice.add_child(pl)
	pl.visible = false
	GameState.player = pl


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var zona: String = a[1]
	var luci: String = a[2]
	var lista: String = a[3]
	var cart: String = a[4]
	var stato: String = a[5] if a.size() > 5 else ""
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	match zona:
		"Interni", "Sala", "Tecnici":
			ps = PARTI_SALA.new()
			ps.raggio = 22.0
			var parti := {"Interni": ["Interni"], "Tecnici": ["Tecnici"],
					"Sala": ["Sala", "LuciSala", "Vasche", "Piscina", "Gioco/EnigmaAcquari"]}
			radice = await ps.carica(get_tree(), parti[zona])
			var pl0: Player = ps.giocatore
			pl0.process_mode = Node.PROCESS_MODE_DISABLED
			pl0.visible = false
			if stato != "":
				STATI.applica(radice, stato)
				print("GZ: stato %s" % stato)
		"risalita":
			var z := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
			z.set(&"a_richiesta", false)
			_scena_sola("SoloRisalita", z)
			await _fisica(10)
			z.call(&"carica_subito")
			for i in 6000:
				await get_tree().physics_frame
				if z.get(&"fiume") != null and z.get(&"infermeria") != null and AttesaZone.e_pronta(&"risalita"):
					break
			STATI.mostra_nascosti(radice)
		"torre":
			_scena_sola("SoloTorre", (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate())
			await _fisica(240)
		"inseguimento":
			_scena_sola("SoloInseguimento", (load("res://scenes/sala/inseguimento/sala_inseguimento.tscn") as PackedScene).instantiate())
			await _fisica(120)
		"sottomarino":
			var s := SalaSottomarino.new()
			s.name = "SalaSottomarino"
			_scena_sola("SoloSottomarino", s)
			await s.costruisci_a_pezzi()
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO if luci == "accese" else GameState.Luci.BLACKOUT)
	cam = Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	await _fisica(60)
	var fermati := 0
	for n in get_tree().root.find_children("*", "Node", true, false):
		if n is Neon and (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
			(n as Neon).livello = 1.0
			fermati += 1
		elif n is Tempesta:
			(n as Tempesta).automatica = false
			(n as Tempesta).set(&"_impulsi", [])
	print("GZ: zona %s, luci %s, neon fermati %d" % [zona, luci, fermati])
	var righe := FileAccess.get_file_as_string(lista).split("\n", false)
	var n_fatti := 0
	for r in righe:
		if r.begins_with("#"):
			continue
		var c := r.split(" ", false)
		if c.size() < 6:
			continue
		var p := Vector3(float(c[1]), float(c[2]), float(c[3]))
		var yaw := deg_to_rad(float(c[4]))
		var pitch := deg_to_rad(float(c[5]))
		cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), p)
		if ps:
			ps.accendi(p, p - cam.global_basis.z * 3.0)
		for i in 12:
			await get_tree().process_frame
		var tempi: Array[float] = []
		var t0 := Time.get_ticks_usec()
		for i in 10:
			await get_tree().process_frame
			var t1 := Time.get_ticks_usec()
			tempi.append((t1 - t0) / 1000.0)
			t0 = t1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cart.path_join("%s_%s.jpg" % [c[0], luci]), 0.88)
		var somma := 0.0
		for t in tempi:
			somma += t
		print("GZ: %s %s pos %s yaw %s ms media %.0f max %.0f" % [c[0], luci, p, c[4], somma / tempi.size(), tempi.max()])
		n_fatti += 1
	print("GZ: finito, %d scatti" % n_fatti)
	get_tree().quit()
