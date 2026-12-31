extends Node
## Il risveglio con lo squalo, fotogramma per fotogramma, dagli occhi del giocatore: gli interni da soli, nel posto che hanno nella nave
## e con l'ambiente della sala, il giocatore vero, le bianche al 40%. Gira uguale sulla 0.6.1 e adesso: serve a metterli accanto.
## Uso: ... --fixed-fps 60 --resolution 1280x720 --script res://tests/run.gd -- res://tests/scatti_inizio.gd <cartella> [t=0.62,2.7,...] [dopo=0] [disegni=10] [preset=alto]
## t: i secondi della scena (di serie, quelli che contano). dopo=0: senza i tre scatti a scena finita. disegni: fotogrammi disegnati per scatto.
## ambiente=<un .tres>: la camera vede quello. Serve sulla 0.6.1: lì giocando gli interni avevano l'aria dei locali tecnici, che con gli
## interni da soli non c'è (adesso è di serie, ambiente_interni.tres).
## Dopo la scena: «fine» (torna il controllo), «giu» (ti guardi i piedi), «strada» (ti giri verso gli spogliatoi).
## I file: <decimi di secondo>_<nome>.jpg. Fra uno scatto e l'altro la scena avanza a mano, a passi di un sessantesimo, senza fotogrammi: sul
## renderer software ognuno costa un secondo e mezzo anche se non si disegna. veri=1: coi fotogrammi veri.

const TEMPI := {0.3: "buio", 0.66: "lampo1", 1.42: "lampo2", 2.14: "lampo3", 2.7: "luce", 3.3: "annusa", 4.3: "annusa", 5.3: "apre", 5.89: "morso", 7.0: "pausa",
	7.7: "morso_chiuso", 8.7: "richiamo", 10.4: "arretra", 12.0: "si_gira", 13.3: "corre", 14.3: "porta", 16.4: "ti_alzi"}
const POSTO := Vector3(-9.7, 0.0, 40.9)

var o := {}
var p: Player
var _ambiente: Environment
var _resta := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "user://scatti_inizio")
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.applica_preset(o.get("preset", "alto"))
	_disegna(false)
	var radice := Node3D.new()
	radice.name = "InterniSoli"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(false, false)
	var n := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	n.position = POSTO
	n.set(&"giocatore_proprio", false)
	radice.add_child(n)
	var posto := n.get_node(^"Gioco/Risveglio") as Node3D
	p.teleport(posto.global_position, posto.global_rotation.y)
	for i in 40:
		await get_tree().physics_frame
	Grafica.applica_tutto()
	if o.has("ambiente"):
		_ambiente = (load(o["ambiente"]) as Environment).duplicate()
	n.call(&"fai_risveglio", p, true)
	# (i rossi che pulsano fermi alla loro media: se no due versioni si guardano in due momenti diversi del battito)
	for x in n.find_children("*", "LuceEmergenza", true, false):
		if int(x.get(&"modalita")) == 1:
			x.set(&"modalita", 0)
			x.set(&"energia", float(x.get(&"energia")) * 0.425)
	var s := n.get_node(^"Gioco/RisveglioSqualo")
	var t := TEMPI
	if o.has("t"):
		t = {}
		for x in String(o["t"]).split_floats(","):
			t[x] = TEMPI.get(x, "scena")
	for quando: float in t:
		await _avanza(s, func() -> bool: return bool(s.call(&"in_corso")) and float(s.get(&"_t")) < quando - 3.5 / 60.0)
		while bool(s.call(&"in_corso")) and float(s.get(&"_t")) < quando:
			await get_tree().process_frame
		await _scatta(cartella, "%03d_%s" % [roundi(quando * 10.0), t[quando]], s)
	if o.get("dopo", "1") == "0":
		print("SCATTI INIZIO: finito")
		_esci()
		return
	await _avanza(s, func() -> bool: return bool(s.call(&"in_corso")))
	await _aspetta(3)
	await _scatta(cartella, "900_fine", s)
	_resta = 300      # (la nebbia della scena si dirada)
	await _avanza(s, func() -> bool: return _resta > 0)
	p.set_look(p.yaw, deg_to_rad(-55.0))
	await _aspetta(20)
	await _scatta(cartella, "910_giu", s)
	p.set_look(p.yaw + PI, deg_to_rad(-12.0))
	await _aspetta(20)
	await _scatta(cartella, "920_strada", s)
	print("SCATTI INIZIO: finito")
	_esci()


## A volte Godot si ferma per sempre mentre smonta il gioco (Game.esci): su GitHub la riga restava accesa un'ora. Le immagini ci sono già:
## se dopo mezzo minuto è ancora vivo, lo si ferma da fuori.
func _esci() -> void:
	OS.create_process("sh", ["-c", "sleep 30; kill -9 %d" % OS.get_process_id()])
	Game.esci(0)


## La scena e quello che c'è sotto (l'atmosfera, la bava, la luce, il contorno) vanno avanti finché serve.
func _avanza(s: Node, finche: Callable) -> void:
	while finche.call():
		_resta -= 1
		if o.get("veri", "0") == "1":
			await get_tree().process_frame
			continue
		for n in [s] + s.find_children("*", "", true, false) + [s.get(&"luci")]:
			if is_instance_valid(n) and n.get_script() and n.is_processing() and n.has_method(&"_process"):
				n.call(&"_process", 1.0 / 60.0)


## Spegnere solo il ciclo del disegno non basta: ogni fotogramma d'attesa costava come uno disegnato. Si spegne anche la vista.
func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


func _aspetta(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Si disegna fermi: il tempo della scena non passa, la nebbia e l'antialiasing si assestano.
func _scatta(cartella: String, nome: String, s: Node) -> void:
	if _ambiente:
		p.camera.environment = _ambiente
	Grafica.aggiorna_environment()
	get_tree().paused = true
	_disegna(true)
	for i in int(o.get("disegni", "10")):
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	_disegna(false)
	get_tree().paused = false
	var cam := get_viewport().get_camera_3d()
	printerr("SCATTO %s  t %.2f  occhi %s  sguardo %s  rollio %.1f  campo %.0f  %.0f s" % [nome, float(s.get(&"_t")), cam.global_position.snappedf(0.001),
			(-cam.global_basis.z).snappedf(0.01), rad_to_deg(cam.global_rotation.z), cam.fov, Time.get_ticks_msec() / 1000.0])
