extends Node
## Scatti veri del Serpentone (senza la sala: solo i tubi, lei e l'ambiente della sala).
## Uso: ... godot --path godot --rendering-driver vulkan --resolution 960x540 --script res://tests/run.gd -- res://tests/serpentone/scatti_serpentone.gd <cartella> <scena>...
## Ogni scena: tubo:tratto:metri:corda:sguardo(gradi)[:fov]   per esempio  1:anelli_a:20:14:0

var serp: Serpentone
var env: Environment


class FintaSala extends Node3D:
	var dati := {}


func _ready() -> void:
	_vai.call_deferred()


func _vai() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args().slice(1)
	var root := get_tree().root
	var sala := FintaSala.new()
	sala.dati = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ambiente/inseguimento/inseguimento_gioco.json"))
	root.add_child(sala)
	var we := WorldEnvironment.new()
	# (sul renderer software le passate a schermo intero costano più di tutto il resto: qui nei tubi non si notano)
	env = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.ssao_enabled = false
	env.volumetric_fog_enabled = OS.has_environment("NEBBIA")
	we.environment = env
	root.add_child(we)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 900.0
	root.add_child(cam)
	cam.current = true
	serp = Serpentone.new()
	serp.sala = sala
	sala.add_child(serp)
	for f in serp.passi():
		f.call()
	print("scatto pronti %d ms" % Time.get_ticks_msec())
	serp.set_process(false)
	serp.set_physics_process(false)
	for a in args.slice(1):
		var c := a.split(":")
		var g: Dictionary = serp.partitura["tubi"][int(c[0]) - 1]
		serp.ora = serp.tubi[String(g["tubo"])]
		for t in serp.tubi.values():
			(t["radice"] as Node3D).visible = t == serp.ora
		var b := serp._binario_di(serp.ora)
		serp.binario = b
		var s := 0.0
		for tr in b.tratti:
			if tr["nome"] == c[1]:
				s = float(tr["s0"]) + float(c[2])
				serp.ultimo_evento = String(tr.get("evento", ""))
		if serp.fondo and serp.ora == serp.fondo.tubo:
			b.dritto_da = float(serp.ora["inizio"]) + serp.fondo.s_botola
			serp.fondo.azzera()
			serp._mostra_vicini()
			if OS.has_environment("APERTA") and c[1] == "braccia":
				serp.fondo.apri()
				serp.fondo.apre = 1.0
				serp._mostra_vicini()
		serp.affondo_t = -1.0
		if OS.has_environment("SCATTO") and String(c[1]).begins_with("spalle"):
			serp.affondo_t = float(OS.get_environment("SCATTO"))
		b.parti(maxf(s - 25.0, 0.5), 12.0)
		while b.s < s:
			b.avanza(1.0 / 60.0)
		serp.corda.distanza = float(c[3])
		serp.t_evento = 1.7
		serp._acqua_m = 37.0
		serp.strozza.fase = 0.35
		serp._mostra_vicini()
		serp._muovi_tende()
		var tl := b.telaio(b.s)
		var fuori := tl * Vector3(sin(b.th), -cos(b.th), 0.0)
		cam.global_position = b.punto(b.s) + fuori * (BinarioTubo.RAGGIO - BinarioTubo.OCCHIO)
		var asp := Basis(Vector3.UP, deg_to_rad(float(c[4]))) * Basis.looking_at(b.tangente(b.s), Vector3.UP)
		cam.global_basis = asp * Basis(Vector3.BACK, b.th * 0.55 * cos(deg_to_rad(float(c[4]))))
		cam.fov = float(c[5]) if c.size() > 5 and c[5] != "" else 75.0 + 14.0 * smoothstep(4.0, 16.0, b.v)
		if serp.lei._bersaglio:
			serp.lei._bersaglio.global_position = cam.global_position
		serp._davanti_via = 0.0
		serp._davanti_s = b.s + float(c[3]) if c[1] == "anello_c" else 0.0
		serp._fianco = 1.0 if c[1] == "affiancata" else 0.0
		serp.corsa.visible = c.size() > 6
		if serp.corsa.visible:

			serp.corsa.mat.set_shader_parameter(&"bagnato", 1.0)
			serp.corsa.mat.set_shader_parameter(&"tempo", 5.3)
		var posa := c[7] if c.size() > 7 else ""
		if posa != "":
			# lei da fuori, senza tubo, luce neutra (per controllare la posa)
			for mi in serp.ora["mesh"]:
				mi.transparency = 0.0
				mi.position = Vector3(0, -500, 0)
			Strati.maschera_luce(serp.luce, 0)
			Strati.maschera_luce(serp.alone, 0)
			env.ambient_light_color = Color(1, 1, 1)
			env.ambient_light_energy = 1.0
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.25, 0.3, 0.3)
			var ls := b.s - serp.corda.distanza
			var ts := b.telaio(ls)
			var vv := {"lato": ts.x * 5.0 + ts.z * 0.8, "sopra": ts.y * 5.0 + ts.z * 0.8 + ts.x * 0.01, "davanti": -ts.z * 2.6}
			var verso: Vector3 = vv[posa.split(",")[0]]
			cam.fov = 50
			var mira := b.punto(ls) + (Vector3.ZERO if posa.begins_with("davanti") else ts.z * 0.8)
			cam.look_at_from_position(mira + verso - (Vector3.ZERO if posa.begins_with("davanti") else ts.z * 0.8), mira, Vector3.UP if not posa.begins_with("sopra") else -ts.z)
			serp.corpo.position.y -= 1000
		var lampo := c[8].split(",") if c.size() > 8 else PackedStringArray()
		if not lampo.is_empty():
			serp.anello.aggiorna(0.0, b.s - float(serp.ora["inizio"]))
			serp.anello._cielo = env.sky.sky_material
			cam.global_basis = Basis(Vector3.UP, deg_to_rad(float(lampo[2]))) * cam.global_basis
			cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(lampo[3])))
			serp.anello._metti_occhio(0.0)
		for i in int(OS.get_environment("FERMI")) if OS.has_environment("FERMI") else 3:
			serp.aggiorna_vista(0.016)
			if not lampo.is_empty():
				serp.anello.mostra(float(lampo[0]), float(lampo[1]))
			if serp.lei._bersaglio:
				serp.lei._bersaglio.global_position = cam.global_position
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if OS.has_environment("DOVE"):
			print("scatto posto ", serp.strozza.posto, " cam ", cam.global_position, " bind ", serp.strozza._bind[serp.strozza._i["testa"]].origin, " dritto ", serp.fondo._dritto[0], " att ", serp.lei.global_transform)
			for o in ["testa", "campana", "braccio.L", "avambraccio.L", "mano.L", "indice_3.L", "mano.R", "tentacolo_01_05"]:
				var st = serp.strozza
				print("scatto ", o, " ", b.telaio(b.s).inverse() * (st._d[st._i[o]] * st._bind[st._i[o]].origin - cam.global_position), " ", st._d[st._i[o]].basis.determinant())
		var nome := "%s/%s_%s_%s.png" % [args[0], c[1] + ("" if lampo.is_empty() else "_" + "_".join(lampo)), c[2], c[3] + (("_" + c[7]) if c.size() > 7 else "_dietro" if absf(float(c[4])) > 90 else "")]
		root.get_texture().get_image().save_png(nome)
		print("scatto %d ms " % Time.get_ticks_msec(), nome, " v=%.1f th=%.0f" % [b.v, rad_to_deg(b.th)])
	get_tree().quit()
