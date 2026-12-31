extends Node
## Gli scatti della vasca dello show, dagli occhi del giocatore o da un punto dato.
## Uso (xvfb, vulkan): run.gd -- res://tests/show/scatti_show.gd <cartella> <preset 0|1|2> nome [nome ...]
## I nomi e le inquadrature sono in SCATTI: [tappa, prepara, occhio, mira, fov].

const PROVA := preload("res://tests/show/prova_show.gd")
const SCATTI := {
	"cartolina1": [&"bordo", "riverenza", Vector3(-3.75, 2.75, 19.95), Vector3(-2.0, 0.3, 7.0), 62.0],
	"viso": [&"bordo", "riverenza", Vector3(-3.9, 2.95, 20.9), Vector3(-2.6, 1.3, 7.0), 13.0],
	"viso_senza_ombra": [&"bordo", "riverenza senza ombra", Vector3(-3.9, 2.95, 20.9), Vector3(-2.6, 1.3, 7.0), 13.0],
	"viso_solo_faro": [&"bordo", "riverenza solo faro", Vector3(-3.9, 2.95, 20.9), Vector3(-2.6, 1.3, 7.0), 13.0],
	"cartolina1c": [&"bordo", "riverenza", Vector3(-1.35, 2.75, 19.9), Vector3(-0.5, 0.9, 7.0), 62.0],
	"cartolina1b": [&"bordo", "riverenza", Vector3(-3.0, 1.75, 16.6), Vector3(-2.2, 0.8, 7.0), 62.0],
	"ritratto": [&"bordo", "riverenza", Vector3(-3.75, 2.75, 19.95), Vector3(-2.0, 0.3, 7.0), 50.0],      # lei da due metri e mezzo
	"tribuna": [&"bordo", "culla", Vector3(0.0, 4.2, 25.0), Vector3(0.0, 0.0, 0.0), 62.0],
	"bordo": [&"bordo", "culla", Vector3(-1.0, 1.6, 14.6), Vector3(-1.5, 0.3, 0.0), 62.0],
	"isola": [&"isola", "culla", Vector3(0.2, 1.93, 0.4), Vector3(0.0, 1.2, -14.0), 62.0],
	"isola_indietro": [&"isola", "culla", Vector3(0.0, 1.93, 0.0), Vector3(0.0, 2.0, 20.0), 62.0],
	"isola_sotto": [&"isola", "sotto", Vector3(0.2, 1.93, 0.4), Vector3(0.0, 1.2, -14.0), 62.0],
	"isola_b": [&"isola", "culla", Vector3(0.0, 1.93, 0.0), Vector3(-11.0, 1.6, -6.4), 62.0],
	"palco": [&"palco", "note", Vector3(0.0, 1.9, -19.4), Vector3(0.0, 2.4, -10.0), 62.0],
	"galleria": [&"palco", "galleria", Vector3(11.3, -1.6, 3.5), Vector3(8.6, -2.3, -1.5), 62.0],
	"attesa": [&"tribuna", "attesa", Vector3(-0.2, 4.1, 23.6), Vector3(0.6, 0.9, 12.0), 62.0],
	"in_piedi": [&"isola", "piedi", Vector3(0.0, 1.93, 0.6), Vector3(0.6, 1.0, 20.0), 62.0],
	"istante": [&"palco", "istante", Vector3(0.0, 1.9, -19.4), Vector3(-0.6, 1.9, -16.5), 62.0],
	"argano": [&"isola", "argano", Vector3(0.3, 1.93, 0.3), Vector3(5.0, 0.6, -1.0), 62.0],
	"inchino": [&"palco", "inchino", Vector3(0.0, 1.9, -19.4), Vector3(-0.6, 1.7, -16.5), 62.0],
	"presa1": [&"palco", "presa 1.3", Vector3(1.5, 1.2, -7.6), Vector3(0, 1, 0), 62.0],
	"presa2": [&"palco", "presa 2.2", Vector3(1.5, 1.2, -7.6), Vector3(0, 1, 0), 62.0],
	"presa1b": [&"palco", "presa 1.8", Vector3(1.5, 1.2, -7.6), Vector3(0, 1, 0), 62.0],
	"presa3": [&"palco", "presa 3.2", Vector3(1.5, 1.2, -7.6), Vector3(0, 1, 0), 62.0],
	"retro": [&"tribuna", "attesa", Vector3(0.0, 3.6, 24.0), Vector3(-3.6, 2.2, 22.0), 60.0],
	"caduto": [&"tribuna", "attesa", Vector3(-3.7, 4.2, 24.6), Vector3(-5.2, 2.2, 23.0), 60.0],
	"destra": [&"bordo", "attesa", Vector3(2.0, 1.6, 14.4), Vector3(8.6, 2.2, 0.0), 70.0],
	"destra_isola": [&"isola", "culla", Vector3(0.0, 1.93, 0.0), Vector3(10.4, 2.0, -3.0), 70.0],
	"destra_vicino": [&"bordo", "attesa", Vector3(6.6, 1.6, 13.3), Vector3(10.0, 1.6, 3.0), 70.0],
	"fianco": [&"bordo", "riverenza", Vector3(-6.6, 1.5, 9.5), Vector3(0.8, 1.2, 4.6), 62.0],
	"parete": [&"bordo", "attesa", Vector3(6.0, 1.6, 12.6), Vector3(10.4, 1.7, 15.6), 65.0],
	"seduto": [&"tribuna", "attesa", Vector3(1.0, 1.75, 18.75), Vector3(2.55, 1.45, 19.4), 55.0],
	"alto": [&"bordo", "culla", Vector3(-8.5, 10.5, 24.5), Vector3(0.0, 0.0, -4.0), 80.0],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var preset := int(a[2])
	var wm := get_node_or_null("/root/WaterManager")
	if wm:
		wm.quality = preset
	Grafica.salva_su_disco = false
	if preset < 2:
		Grafica.applica_preset(["basso", "medio"][preset])
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(a[1])
	# (SHOW_PRESET=basso: il preset grafico vero, non solo la qualità dell'acqua)
	if OS.has_environment("SHOW_PRESET"):
		Grafica.salva_su_disco = false
		Grafica.applica_preset(OS.get_environment("SHOW_PRESET"))
	get_tree().root.scaling_3d_scale = 1.0
	var v: VascaShow = null
	var tappa := &""
	var cam := Camera3D.new()
	for nome in a.slice(3):
		var s: Array = SCATTI[nome]
		if v == null or tappa != s[0]:
			if v:
				v.get_parent().free()
			v = PROVA.crea(self, false, s[0], s[0] == &"tribuna")
			print("costruita a %d ms" % Time.get_ticks_msec())
			if OS.has_environment("SHOW_LEGGERO"):
				var e: Environment = (v.get_parent().get_child(0) as WorldEnvironment).environment
				e.ssil_enabled = false
				e.ssao_enabled = false
				e.ssr_enabled = false
			tappa = s[0]
			cam = Camera3D.new()
			v.get_parent().add_child(cam)
		cam.position = s[2]
		cam.look_at(s[3])
		cam.fov = s[4]
		cam.make_current()
		_prepara(v, s[1])
		if nome == "ritratto":
			# (all'altezza dell'occhio, mentre l'inchino comincia)
			v.lei.ap.seek(0.2, true)
			v.lei.subito()
			await get_tree().process_frame
			var occhio := v.lei.corpo.get_eye_position()
			cam.global_position = occhio + Vector3(0.7, 0.1, 2.4)
			cam.look_at(occhio + Vector3.DOWN * 0.55)
		if String(s[1]).begins_with("presa"):
			v.lei.ap.play("inseguimento/presa")
			v.lei.ap.seek(float(String(s[1]).get_slice(" ", 1)), true)
			v.lei.ap.pause()
			for i in 6:
				await get_tree().process_frame
		var quanti := int(OS.get_environment("SHOW_FRAME")) if OS.has_environment("SHOW_FRAME") else 26
		if v.lei.corpo._bersaglio:
			# (senza il mezzo giro dell'occhio dei primi fotogrammi: misura_occhio.gd)
			v.lei.corpo._occhio.duration = 0.0
			v.lei.corpo._testa.duration = 0.0
			v.lei.corpo._bersaglio.global_position = cam.global_position
		if s[1] == "galleria":
			var l := v.lei
			await get_tree().process_frame
			for k in l.sk.get_bone_count():
				var q := v.to_local(l.sk.global_transform * l.sk.get_bone_global_pose(k).origin)
				if q.x > 8.3:
					print("  oltre il vetro: ", l.sk.get_bone_name(k), q)
			print("  lei ", l._pos, " corpo ", l.corpo.position)
		for i in quanti:
			var t0 := Time.get_ticks_msec()
			await get_tree().process_frame
			if i < 4 or i == quanti - 1:
				print("  fotogramma %d: %d ms" % [i, Time.get_ticks_msec() - t0])
		var im := get_viewport().get_texture().get_image()
		im.save_jpg(a[1] + "/%s.jpg" % nome, 0.93)
		print("SCATTO %s luminanza %.3f draw %d tri %dk" % [nome, _media(im), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()


func _media(im: Image) -> float:
	var p := im.duplicate() as Image
	p.resize(32, 18, Image.INTERPOLATE_BILINEAR)
	var t := 0.0
	for y in 18:
		for x in 32:
			t += p.get_pixel(x, y).get_luminance()
	return t / (32 * 18)


func _prepara(v: VascaShow, come: String) -> void:
	v.set_physics_process(false)
	v.luci.faro = 1.0
	v.luci.corrente = 1.0
	v.luci.segue = "lei"
	var l := v.lei
	v.luci.spot.shadow_enabled = not come.contains("senza ombra")
	if come.contains("solo faro"):
		v.luci.corrente = 0.0
	match come.get_slice(" ", 0):
		"riverenza":
			v.rete.pos = ReteShow.NODI["s"]
			l.modo = LeiShow.Modo.SU
			l.dove = v.rete.pos
			l.guarda = Vector3(0, 0, 1)
			l.emersa = 1.0
			l.quota = RegiaShow.SULLE_PUNTE
			l.clip("riverenza", 0.0, true)
			l.ap.seek(1.45, true)
			l.ap.pause()
			l.subito()
		"sotto":
			l.modo = LeiShow.Modo.SOTTO
			l.dove = Vector3(0.3, 0.0, -4.5)
			l.guarda = Vector3.BACK
			l.clip("supina")
			l.subito()
		"culla":
			v._applica_lei()
			l.subito()
		"note":
			v.rete.pos = ReteShow.NODI["pozzo"]
			v.regia._alza(4)
			l.clip("dirige", 0.0, true)
			l.sguardo = 1.0
			l.subito()
			v.luci.segue = "punto"
			v.luci.punto = VascaShow.POSTO_NOTE + Vector3.UP * 0.8
			v.luci.corrente = 0.35
			v.luci.riflesso_a = 1.0
			v.luci.riflesso.light_energy = 1.5
		"attesa":
			v.luci.faro = 0.0
			v.luci.corrente = 0.0
			l.modo = LeiShow.Modo.SOTTO
			l.dove = ReteShow.NODI["casa"]
			l.subito()
		"argano":
			v._apri_sipario(false)
			v.luci.riparti(&"bordo")
			v.rete.canotti[2] = ReteShow.Canotto.CULLA
			v.gommoni[2].intero()
			v.gommoni[2].metti_subito(Vector3(4.6, ReteShow.PELO, 0.4))
			v.gommoni[2].stretta = 0.95
			v.gommoni[4].metti_subito(ReteShow.ORMEGGI[4])
			v.gommoni[3].metti_subito(ReteShow.ORMEGGI[3])
			l.modo = LeiShow.Modo.SU
			l.dove = ReteShow.NODI["abbraccio"]
			l.guarda = Vector3(4.6, 0, 0.4) - l.dove
			l.emersa = 0.95
			l.clip("abbraccia", 0.0, true)
			l.ap.seek(1.2, true)
			l.subito()
		"inchino":
			v.rete.pos = ReteShow.NODI["pozzo"]
			v.regia._alza(4)
			l.guarda = Vector3.BACK
			l.sguardo = 0.0
			l.clip("riverenza", 0.0, true)
			l.ap.seek(1.3, true)
			l.ap.pause()
			l.subito()
			v.luci.corrente = 0.35
		"presa":
			v.lei.set_process(false)
			l.modo = LeiShow.Modo.SU
			l.dove = Vector3(2.4, -1.0, -8.6)
			l.quota = ReteShow.PELO
			l.guarda = Vector3.BACK
			l.clip("inseguimento/presa", 0.0)
			l.subito()
			v.luci.segue = "punto"
			v.luci.punto = l.dove + Vector3.UP * 2.4
			v.pubblico.volta(l.dove)
		"piedi":
			v._applica_lei()
			l.subito()
			v.pubblico.in_piedi = true
			v.pubblico.volta(Vector3(0, 0, 0))
			v.pubblico.set_process(false)
		"istante":
			v.rete.pos = ReteShow.NODI["pozzo"]
			v.regia._alza(4)
			l.clip("mento", 0.0, true)
			l.ap.seek(1.0, true)
			l.sguardo = 1.0
			l.subito()
			v.luci.segue = "punto"
			v.luci.punto = VascaShow.POSTO_NOTE + Vector3.UP * 0.8
			v.luci.corrente = 0.12
			v.luci.riflesso_a = 0.55
			v.luci.riflesso.light_energy = 0.8
		"galleria":
			v.rete.pos = Vector3(5.0, -1.9, 0.6)
			l.modo = LeiShow.Modo.SOTTO
			l.dove = v.rete.pos
			l.guarda = Vector3(0, 0, 1)
			l.clip("supina", 0.0)
			v.luci.mare = 1.0
			v.luci.corrente = 0.0
			for o in v.luci._mare:
				o.light_energy = 2.6
			l.subito()
	v.luci._mira = Vector3(l._pos.x, l._orlo + 0.9, l._pos.z) if v.luci.segue == "lei" else v.luci.punto
	v._tieni_la_luce()
