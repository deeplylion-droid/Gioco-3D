extends Node
## Gli scatti delle rapide da sole, dagli occhi del giocatore vero, con l'ambiente della sala. Accanto a ogni scatto, nel registro, quanto
## pesa. Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 \
##     --script res://tests/run.gd -- res://tests/scatti_rapide.gd <cartella> viste=giorno | notte | nome,nome [preset=alto] [disegni=12]
##   viste=vicini: gli oggetti piccoli da mezzo metro. lancia=1 la mette in mano. largo=640: più piccoli e quattro volte più svelti (misura.py dà gli stessi numeri). (Gira anche sul codice della 0.8.2, con le schede di luce di allora: serve per il prima e dopo.)
const GRUPPI := {
	"giorno": "porta,curva,pedana,cart1,r3,r5,bivio,spiaggia,cengia,cengia_giu,gola_giu,gola,gola_fine,imbarco",
	"notte": "nero,not_1,not_2,giro_2,giro_7,giro_14,giro_19,giro_22_p,giro_24,nastro_a,nastro_b,terr_giu,terr_giu_p,balcone,balcone_p,terr_porta",
	"scene": "orme_in,lez_4,lez_7,orma_3,orma_6,tra_3,tra_4,tra_5,agn,agn_2,fen,lam_1,lam_2,lam_3,bello",
}
## «viste=vicini»: gli oggetti piccoli appesi o appoggiati, da mezzo metro, da due parti, con una luce sulla camera: si vede se toccano.
const VICINI := ["LampadaRossaCurva", "LampadaGabbiaPedana", "LampadaRossaPalo", "LampadaRossaBocca", "LampadaRossaGola", "LucinaViva_0", "LucinaViva_1", "LucinaViva_2", "LampadaGabbiaUscita",
	"LampadaNastro0", "LampadaNastro1", "LampadaNastro2", "Braciere", "Paletto", "FoglioUscita", "GommoneArenato"]
## Coi vicini, anche i piedi dei modelli piantati nella roccia e i fili delle lucine: [il punto (R), da dove lo si guarda].
const PIEDI := {
	"palma_a": [Vector3(12.7, -0.9, -6.3), Vector3(12.2, 1.7, 0.1)], "palma_e": [Vector3(36.3, 0.5, -2.75), Vector3(31.5, 1.1, -0.1)], "palma_f": [Vector3(40.3, -0.1, 3.6), Vector3(38.35, 0.9, 5.0)],
	"palma_g": [Vector3(39.6, -0.7, 17.0), Vector3(36.2, 0.7, 14.5)], "palma_h": [Vector3(38.3, -0.9, 19.9), Vector3(35.3, 0.4, 19.0)], "palma_i": [Vector3(8.4, 1.1, 7.3), Vector3(10.4, 2.2, 4.2)],
	"totem": [Vector3(35.95, -0.9, -0.65), Vector3(33.4, 0.9, 0.6)], "tartaruga": [Vector3(37.6, -0.6, 13.35), Vector3(35.7, 0.7, 11.4)], "fili": [Vector3(40.13, 3.1, 3.07), Vector3(38.35, 0.9, 5.0)],
	"liana": [Vector3(6.6, 3.8, 5.0), Vector3(9.4, 2.2, 3.4)],
}
const VISTE := {   # occhio, mira, quota del sole, campo
	"cart1": [Vector3(10.6, 2.2, -1.2), Vector3(30.0, 1.9, 4.6), 4.2, 75.0],
	"galleria": [Vector3(6.4, 2.0, 3.2), Vector3(30.0, 3.2, 6.6), 5.0, 75.0],
	"pozza_a": [Vector3(14.7, 1.65, 0.2), Vector3(17.6, -0.9, -4.0), 3.2, 75.0],
	"bivio": [Vector3(31.4, 1.1, -0.2), Vector3(41.0, 0.4, 7.4), 1.8, 75.0],
	"cengia": [Vector3(32.1, 2.6, 9.4), Vector3(39.5, -0.6, 10.6), 1.3, 75.0],
	"gola": [Vector3(30.6, -0.1, 24.0), Vector3(36.5, 0.0, 17.0), 0.6, 75.0],
	"lez_4": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 4.6], "lez_7": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 7.1],
	"lez_9": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 9.4], "lez_3": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 2.8],
	"tra_3": [Vector3(21.6, 1.4, -3.6), Vector3(26.0, -1.2, -2.0), 3.2, 3.0], "tra_4": [Vector3(21.6, 1.4, -3.6), Vector3(24.8, -1.0, -2.4), 3.2, 1.5], "tra_5": [Vector3.ZERO, Vector3.ZERO, 3.2, 3.2],
	"fen": [Vector3(32.1, 2.6, 9.4), Vector3(38.9, -0.9, 11.2), 1.3, 0.0], "agn": [Vector3(31.0, 1.1, -0.3), Vector3(40.8, 0.2, 7.0), 1.8, 0.0],
	"not_0": [Vector3(24.0, -0.8, 25.6), Vector3(17.0, 0.4, 19.0), 0.1, 0.35], "not_1": [Vector3(24.0, -0.8, 25.6), Vector3(17.0, 0.4, 19.0), 0.1, 5.1], "not_2": [Vector3(17.4, -1.4, 25.2), Vector3(26.0, -1.6, 26.6), 0.1, 7.6],
	"giro_2": [Vector3.ZERO, Vector3.ZERO, 0.0, 2.4], "giro_7": [Vector3.ZERO, Vector3.ZERO, 0.0, 8.0], "giro_12": [Vector3.ZERO, Vector3.ZERO, 0.0, 16.9], "giro_14": [Vector3.ZERO, Vector3.ZERO, 0.0, 18.2], "giro_15": [Vector3.ZERO, Vector3.ZERO, 0.0, 19.35],
	"giro_19": [Vector3.ZERO, Vector3.ZERO, 0.0, 22.5], "giro_30": [Vector3.ZERO, Vector3.ZERO, 0.0, 34.0], "balcone": [Vector3(4.6, 5.2, -3.2), Vector3(22.0, 0.0, 6.0), 0.0, 60.0],
	"orma_3": [Vector3(14.73, 1.65, 0.1), Vector3(17.0, -0.4, -0.75), 4.2, 3.1], "orma_6": [Vector3(14.73, 1.65, 0.1), Vector3(17.0, -0.4, -0.75), 4.2, 6.2], "orma_v": [Vector3(16.2, 0.7, 0.3), Vector3(17.0, -0.5, -0.85), 4.2, 6.8], "orma_s": [Vector3(16.6, 1.0, 0.0), Vector3(17.0, -0.55, -0.8), 4.2, -1.0],
	"agn_2": [Vector3(31.0, 1.1, -0.3), Vector3(38.5, -0.7, 5.4), 0.95, 0.0], "agn_a": [Vector3(31.4, 4.2, -0.6), Vector3(35.6, -0.8, 3.2), 0.95, 0.0],
	"vacanza": [Vector3(9.4, 2.2, 1.6), Vector3(30.0, 1.9, 4.6), 4.2, 75.0], "orme_in": [Vector3(0.7, 1.6, 0.0), Vector3(2.2, 0.0, 1.5), 5.0, 75.0],
	"imbarco": [Vector3(21.6, -1.1, 27.0), Vector3(17.4, -2.0, 25.2), 0.1, 0.0], "arenato": [Vector3(36.6, 1.0, 12.4), Vector3(40.0, -0.6, 14.5), 1.3, 0.0], "arenato_b": [Vector3(39.4, 1.6, 9.2), Vector3(39.9, -0.6, 14.0), 1.3, 0.0],
	"giro_13": [Vector3.ZERO, Vector3.ZERO, 0.0, 15.6], "giro_14b": [Vector3.ZERO, Vector3.ZERO, 0.0, 17.75], "terr": [Vector3(4.2, 5.2, -9.2), Vector3(0.0, 4.4, -7.0), 0.0, 60.0], "terr_su": [Vector3(1.2, 5.2, -7.2), Vector3(12.0, 7.4, -9.0), 0.0, 60.0], "agn_v": [Vector3(35.6, 0.6, 3.2), Vector3(37.6, -0.4, 4.7), 0.95, 0.0],
	"giallo": [Vector3(11.0, 2.2, -1.4), Vector3(14.3, -0.8, -3.9), 4.2, 0.0],
	"lam_1": [Vector3(19.3, 1.5, -1.7), Vector3(43.0, 2.0, 9.0), 3.2, 0.6], "lam_2": [Vector3(32.1, 2.6, 9.4), Vector3(43.0, 0.5, 9.0), 1.3, 1.0], "lam_3": [Vector3(21.6, -1.1, 27.0), Vector3(43.0, 1.5, 9.0), 0.0, 2.0],
	"bello": [Vector3(25.3, -0.8, 26.7), Vector3(38.0, 1.8, 10.0), 0.1, 2.9], "bello_b": [Vector3(31.4, 1.1, -0.2), Vector3(41.0, 1.6, 7.4), 0.1, 2.9],
	"foglio_u": [Vector3(1.6, 5.1, -6.2), Vector3(0.05, 4.7, -6.0), 1.3, 0.0], "sca": [Vector3(34.5, 1.5, 9.0), Vector3(38.0, -0.9, 11.5), 1.8, 0.0], "tubo": [Vector3(34.6, 0.1, 19.6), Vector3(31.5, 0.3, 24.5), 0.6, 0.0], "lap": [Vector3(24.0, -0.8, 25.6), Vector3(21.0, 3.4, 12.0), 0.1, 7.6],
	"tubo_b": [Vector3(27.0, -0.6, 26.0), Vector3(20.0, 0.0, 27.8), 0.6, 0.0],
	"alto": [Vector3(2.0, 24.0, 34.0), Vector3(23.0, -2.0, 9.0), 4.2, 70.0],
	# la strada dagli occhi del giocatore, col sole alto fino in fondo alla gola
	"porta": [Vector3(0.7, 1.6, 0.0), Vector3(3.2, 1.3, 1.6), 5.0, 75.0], "curva": [Vector3(3.0, 1.6, 2.6), Vector3(9.0, 1.7, 3.2), 5.0, 75.0],
	"pedana": [Vector3(8.6, 2.2, 0.6), Vector3(22.0, 0.6, 1.4), 4.2, 75.0], "r3": [Vector3(17.1, 1.05, -0.5), Vector3(24.0, -0.6, -2.4), 3.2, 75.0],
	"r5": [Vector3(21.6, 1.4, -3.6), Vector3(31.5, 0.4, -0.1), 3.2, 75.0], "spiaggia": [Vector3(36.7, 0.75, 8.5), Vector3(36.2, -0.3, 15.5), 0.95, 75.0],
	"spiaggia_b": [Vector3(38.3, 0.8, 5.0), Vector3(43.0, 1.0, 9.6), 0.95, 75.0], "cengia_giu": [Vector3(31.4, 2.5, 6.8), Vector3(33.8, 0.2, 14.0), 0.95, 75.0],
	"gola_giu": [Vector3(35.6, 0.7, 17.8), Vector3(32.0, -0.9, 23.0), 0.6, 75.0], "gola_fine": [Vector3(28.7, -0.5, 25.5), Vector3(20.0, -1.6, 26.6), 0.1, 75.0],
	# la notte: il nero, il cratere, il giro, il nastro, la terrazza; con «_p» il faro caduto prova a ripartire
	"corri": [Vector3(27.2, -0.7, 26.0), Vector3(17.4, -2.0, 25.4), 0.0, 5.1], "corri_b": [Vector3(27.2, -0.7, 26.0), Vector3(17.4, -2.0, 25.4), 0.0, 5.1],
	"nero": [Vector3(21.6, -1.1, 27.0), Vector3(17.4, -1.6, 24.0), 0.0, 3.6], "giro_22_p": [Vector3.ZERO, Vector3.ZERO, 0.0, 23.0], "giro_24": [Vector3.ZERO, Vector3.ZERO, 0.0, 24.2],
	"nastro_a": [Vector3.ZERO, Vector3.ZERO, 0.0, 30.5], "nastro_b": [Vector3.ZERO, Vector3.ZERO, 0.0, 44.0], "balcone_p": [Vector3(4.6, 5.2, -3.2), Vector3(22.0, 0.0, 6.0), 0.0, 60.0],
	"balcone_p2": [Vector3(4.6, 5.2, -3.2), Vector3(22.0, 0.0, 2.0), 0.0, 60.0], "terr_giu": [Vector3(4.0, 5.2, -5.6), Vector3(20.0, -1.5, 0.0), 0.0, 60.0],
	"terr_giu_p": [Vector3(4.0, 5.2, -5.6), Vector3(20.0, -1.5, 0.0), 0.0, 60.0], "terr_porta": [Vector3(4.2, 5.2, -9.2), Vector3(0.0, 4.6, -7.0), 0.0, 60.0],
}


var o := {}
var z: RapideGioco
var p: Player
var cam: Camera3D
## Vero sul codice della 0.8.2: lì ci sono ancora le schede di luce.
var ieri := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var cart := a[0]
	for x in a.slice(1):
		o[x.get_slice("=", 0) if "=" in x else "viste"] = x.substr(x.find("=") + 1)
	ieri = RegiaLuce.has_method(&"_scrivi")
	var quali := PackedStringArray()
	for q in String(o.get("viste", "giorno")).split(",", false):
		quali.append_array(String(GRUPPI.get(q, q)).split(","))
	DirAccess.make_dir_recursive_absolute(cart)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset(o.get("preset", "alto"))
	if o.has("largo"):
		get_window().size = Vector2i(int(o["largo"]), int(o["largo"]) * 9 / 16)
	RenderingServer.render_loop_enabled = false      # (finché si carica e ci si assesta non si disegna: un fotogramma dura secondi)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	r.add_child(we)
	GameState.luci = GameState.Luci.BLACKOUT
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(o.get("lancia", "0") == "1", false)
	# (la mano del giocatore, da fermo, resta davanti alla camera)
	var corpo := p.get_node_or_null(^"Head/Camera3D/Corpo") as Node3D
	if corpo:
		corpo.visible = false
	cam = p.camera
	cam.make_current()
	z = (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	if z.sole == null or z.tubo == null or z.tubo._mesh == null:
		await z.pronta
	for i in 20:
		await get_tree().process_frame
	# (la logica sta ferma: ogni scatto mette lo stato a mano)
	for n: Node in [z, z.giro, z.traghetto, z.gola, z.lampi, z.lezione, z.orma, z.agnellino, z.fenicotteri]:
		n.set_physics_process(false)
		n.set_process(false)
	Grafica.applica_tutto()
	if "alto" in quali:
		z.guscio.get_node("Soffitto").visible = false
	print("SCATTI RAPIDE: pronti in ", Time.get_ticks_msec() / 1000, " s", ", codice della 0.8.2" if ieri else "")
	if "vicini" in quali:
		quali.remove_at(quali.find("vicini"))
		await _vicini(cart)
	for n in quali:
		await _scatta(n, cart)
	print("SCATTI RAPIDE: finito")
	OS.kill(OS.get_process_id())


## Gli oggetti piccoli da vicino: due viste per ciascuno, dove la strada fra la camera e lui è libera.
func _vicini(cart: String) -> void:
	_giorno(1.3)
	z.lei.mostra(false)
	var lume := OmniLight3D.new()
	lume.omni_range = 5.0
	lume.omni_attenuation = 0.8
	lume.light_energy = 1.3
	cam.add_child(lume)
	lume.position = Vector3(-0.25, 0.2, 0.0)
	var sp := z.get_world_3d().direct_space_state
	for nome: String in VICINI:
		var n := z.find_child(nome, true, false) as Node3D
		if n == null:
			print("VICINO ", nome, ": non c'è")
			continue
		var scatola := AABB()
		var mm: Array = n.find_children("*", "MeshInstance3D", true, false)
		if n is MeshInstance3D:
			mm.append(n)
		for m: MeshInstance3D in mm:
			var b := m.global_transform * m.get_aabb()
			scatola = b if scatola.size == Vector3.ZERO else scatola.merge(b)
		var c := scatola.get_center()
		var lontano := 0.45 + scatola.size.length() * 0.9
		var buone: Array[Vector3] = []
		for alto: float in [0.10, -0.30, 0.45]:
			for i in 12:
				var d := Vector3(cos(TAU * i / 12.0), alto, sin(TAU * i / 12.0)).normalized()
				if sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + d * lontano, c + d * minf(scatola.size.length() * 0.5, lontano * 0.5), Layers.WORLD)).is_empty() \
						and sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + d * 0.12, c + d * lontano, Layers.WORLD)).is_empty():
					buone.append(d)
		if buone.is_empty():
			print("VICINO ", nome, ": nessun punto libero attorno")
			continue
		var seconda := buone[0]
		for d in buone:
			if absf(d.angle_to(buone[0]) - PI * 0.5) < absf(seconda.angle_to(buone[0]) - PI * 0.5):
				seconda = d
		var k := 0
		for d: Vector3 in [buone[0], seconda]:
			var occhio := c + d * lontano
			p.teleport(occhio - Vector3.UP * p.stand_eye_height, 0.0, 0.0)
			cam.look_at_from_position(occhio, c)
			Grafica.aggiorna_environment()
			RenderingServer.render_loop_enabled = true
			for i in 5:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cart.path_join("vic_%s_%s.jpg" % [nome, "ab"[k]]), 0.92)
			RenderingServer.render_loop_enabled = false
			k += 1
		print("VICINO %s: grande %s, in %s" % [nome, scatola.size.snapped(Vector3.ONE * 0.01), z.to_local(c).snapped(Vector3.ONE * 0.01)])
	for nome: String in PIEDI:
		var c: Vector3 = PIEDI[nome][0]
		var occhio: Vector3 = c + ((PIEDI[nome][1] as Vector3) - c).limit_length(2.3)
		p.teleport(z.to_global(occhio) - Vector3.UP * p.stand_eye_height, 0.0, 0.0)
		cam.look_at_from_position(z.to_global(occhio), z.to_global(c))
		Grafica.aggiorna_environment()
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cart.path_join("vic_piede_%s.jpg" % nome), 0.92)
		RenderingServer.render_loop_enabled = false
	lume.queue_free()


## Gli occhi del giocatore in [param q], che guardano [param mira] (R).
func _guarda(q: Vector3, mira: Vector3) -> void:
	var d := mira - q
	p.teleport(z.to_global(q) - Vector3.UP * p.stand_eye_height, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	cam.global_transform = p.get_aim_transform()


func _stato(st: StringName) -> void:
	if ieri:
		RegiaLuce.call(&"imposta_stato", &"rapide", st, 0.0)


func _giorno(q: float) -> void:
	z.sole.metti(q)
	z.guscio.fuoco(1.0)
	for f in z.guscio.fiamme:
		f.set_instance_shader_parameter(&"aria", 1.0)
	z.guscio.accendi_lucine(0.0)
	z.guscio.m_roccia.set_shader_parameter(&"lava", 0.0)
	z.guscio.m_roccia.set_shader_parameter(&"batte", 0.0)
	for l: Light3D in [z.giro.luce_lava, z.giro.luce_bocca, z.giro.luce_gola, z.giro._luce_uscita]:
		l.visible = false
	if z.guscio.has_method(&"rosse"):
		z.guscio.call(&"rosse", 1.0)
		(z.giro.get(&"_rossa_nastro") as Light3D).visible = false
	z.giro._lapilli.emitting = false
	for w in z.giro._acque:
		w.visible = false


func _scatta(n: String, cart: String) -> void:
	var v: Array = VISTE[n] if VISTE.has(n) else VISTE[n.trim_suffix("_b")]      # («_b»: nel colpo del vulcano)
	var g := z.giro
	var di_notte := n.begins_with("not") or n == "lap" or n.begins_with("giro") or n.begins_with("balcone") or n.begins_with("terr") or n.begins_with("nastro") or n == "nero" or n == "lam_3" or n.begins_with("corri")
	z.lei.mostra(false)
	z.luce_di_scena(Vector3.ZERO, 0.0, 0.0)
	z.agnellino.bambino.visible = false
	z.sole.lampo(0.0)
	_giorno(maxf(v[2], 0.1))
	_stato(&"viva")
	cam.fov = 26.0 if n == "fen" else float(Grafica.valore("fov"))
	if v[0] != v[1]:
		_guarda(v[0], v[1])
	if di_notte:
		z.sole.metti(-3.4, 1.0)
		if ieri:
			z.sole.forza = 0.06
		if n == "not_0":
			z.sole.metti(0.1)
			z.sole.quota = -1.2
		if n.begins_with("terr") or n.begins_with("balcone"):
			g.metti(GiroRapide.SU)
			z.lei.mostra(false)
			z.fenicotteri.tutti_rosa = true
			z.sole.metti(1.3, 0.55 if ieri else 1.0)
			if ieri:
				z.sole.forza = 0.35
			z.luce_di_scena(Vector3(20.5, -1.5, -2.6) if ieri else Vector3(26.4, -1.55, -3.0), 0.9 if ieri else 0.7, 0.0)
		g._notte(v[3] if n.begins_with("not") or n.begins_with("corri") or n in ["lap", "nero", "lam_3"] else 30.0)
		if g.has_method(&"_batti"):
			g.call(&"_batti", 1.0 if n.ends_with("_b") else 0.0)
		_stato(&"nera" if n in ["nero", "lam_3"] else &"morta")
	# (gli occhi: nel nero e nel lampo che lo rompe non si sono ancora abituati)
	if n in ["nero", "lam_3"] and not ieri:
		z.sole.set(&"occhi", 0.0)
	var viola := z.get(&"_viola") as CollisionShape3D
	if viola:
		viola.disabled = not di_notte
	if n in ["vacanza", "orme_in", "porta", "curva", "pedana"]:
		z.guscio.accendi_lucine(1.0 if ieri else float(z.get(&"LUCINE_DI_GIORNO")))
	if n.begins_with("tra"):
		z.traghetto.fase = [0, 0, 0, TraghettoRapide.Fase.SPINGE, TraghettoRapide.Fase.OFFRE, TraghettoRapide.Fase.VIAGGIO][int(n.get_slice("_", 1))]
		z.traghetto._t = v[3]
		z.traghetto._k = {"tra_3": 0.45, "tra_4": 0.0, "tra_5": 0.4}[n]
		z.traghetto._metti()
	if n.begins_with("lam"):
		z.sole.lampo(1.0, v[3])
	if n.begins_with("bello"):
		g._fatti[&"lampadina"] = true
		g._bello(v[3])
	if n == "fen":
		z.fenicotteri._t = 1.0
		z.fenicotteri._yaw = z.fenicotteri._verso(v[0])
	if n.begins_with("agn"):
		z.agnellino.bambino.visible = true
		z.agnellino.controluce()
	var prova := n.ends_with("_p") or n.ends_with("_p2")
	if prova:
		if n.begins_with("giro"):
			z.sole.metti(-0.95, 1.0)
		elif z.has_method(&"_lei_si_vede"):
			z.call(&"_lei_si_vede", 2 if n.ends_with("2") else 1)
	for i in 60:
		_ogni(n, v, prova)
		await get_tree().process_frame
	if n == "lap" or n == "not_2":
		g._lapilli.preprocess = 2.0
		g._lapilli.restart()
	for zn: ZonaNebbiaViola in get_tree().get_nodes_in_group(ZonaNebbiaViola.GRUPPO):
		zn.controlla_subito()
	if not Grafica.nebbia_viola.in_zona():
		Grafica.nebbia_viola.quanto = 0.0
	Grafica.aggiorna_environment()
	await _fotografa(n, v, prova, cart)


func _fotografa(n: String, v: Array, prova: bool, cart: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw            # (il primo costruisce le pipeline: non conta per il tempo)
	var t := Time.get_ticks_msec()
	var disegni := int(o.get("disegni", "12"))
	for i in disegni:
		_ogni(n, v, prova)
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_msec() - t) / disegni
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(n + ".jpg"), 0.92)
	RenderingServer.render_loop_enabled = false
	print("PESO %-12s %s  %d ms" % [n, _peso(), ms])


## Quello che si muove col tempo, tenuto fermo sul punto dello scatto.
func _ogni(n: String, v: Array, prova: bool) -> void:
	if n.begins_with("tra"):
		z.traghetto._scena(1.0)
		if n == "tra_5":
			var c := z.traghetto.gommone.position
			z.traghetto.gommone.mano_sotto = 1.0
			z.traghetto.gommone.dito = Vector3(0.12, 0.2, 1.0)
			_guarda(c + Vector3(-0.3, 1.8, 0.1), c + Vector3(0.12, 0.1, 0.0))
	elif n == "fen":
		z.fenicotteri.a_braccio(v[0], 0.0)
	elif n.begins_with("giro") or n.begins_with("nastro"):
		z.giro.metti(v[3])
		var festa: bool = v[3] > 21.6 and v[3] < 27.9
		z.guscio.accendi_lucine(1.0 if festa else 0.0)
		if festa:
			z.guscio.fuoco(1.0)
			for f in z.guscio.fiamme:
				f.set_instance_shader_parameter(&"aria", 1.0)
		var e := z.to_local(z.giro.posto()) + Vector3.UP * 1.6
		var gt := z.giro.gommone.transform
		var m := gt * Vector3(0, 0.95, 2.2)
		if v[3] > 21.6 or v[3] < 3.0:
			m = e + (gt.basis * Vector3(0, -0.12, 1.0))
		_guarda(e, m)
		z.lei.modello._guarda_qui = z.to_global(e)
		z.lei.modello._bersaglio.global_position = z.to_global(e)
	elif n.begins_with("lez"):
		z.lezione.a(v[3])
	elif n.begins_with("orma") and v[3] >= 0.0:
		z.orma.a(v[3])
	if prova and z.sole.has_method(&"_metti_prova"):
		z.sole.call(&"_metti_prova", 1.0)
	else:
		z.sole._applica()


func _peso() -> String:
	var vp := get_viewport().get_viewport_rid()
	var q := []
	for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		q.append(RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		q.append(RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
	var luci := 0
	var ombre := 0
	for l: Light3D in z.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree():
			luci += 1
			ombre += int(l.shadow_enabled)
	return "visibile %d disegni %dk, ombre %d disegni %dk, luci %d, con ombra %d" % [q[0], q[1], q[2], q[3], luci, ombre]
