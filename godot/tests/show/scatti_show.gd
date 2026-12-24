extends Node
## Gli scatti della vasca dello show, dagli occhi del giocatore o da un punto dato.
## Uso (xvfb, vulkan): run.gd -- res://tests/show/scatti_show.gd <cartella> <preset 0|1|2> nome [nome ...]
## I nomi e le inquadrature sono in SCATTI: [tappa, prepara, occhio, mira, fov].

const PROVA := preload("res://tests/show/prova_show.gd")
const SCATTI := {
	"cartolina1": [&"bordo", "riverenza", Vector3(-3.55, 2.62, 19.95), Vector3(-1.9, 0.75, 7.0), 68.0],
	"cartolina1b": [&"bordo", "riverenza", Vector3(-3.0, 1.75, 16.6), Vector3(-2.2, 0.8, 7.0), 75.0],
	"tribuna": [&"bordo", "culla", Vector3(0.0, 4.2, 25.0), Vector3(0.0, 0.0, 0.0), 75.0],
	"bordo": [&"bordo", "culla", Vector3(-1.0, 1.6, 14.6), Vector3(-1.5, 0.3, 0.0), 75.0],
	"isola": [&"isola", "culla", Vector3(0.2, 1.93, 0.4), Vector3(0.0, 1.2, -14.0), 75.0],
	"isola_indietro": [&"isola", "culla", Vector3(0.0, 1.93, 0.0), Vector3(0.0, 2.0, 20.0), 75.0],
	"isola_b": [&"isola", "culla", Vector3(0.0, 1.93, 0.0), Vector3(-11.0, 1.6, -6.4), 75.0],
	"palco": [&"palco", "note", Vector3(0.0, 1.9, -19.4), Vector3(0.0, 2.4, -10.0), 75.0],
	"galleria": [&"palco", "galleria", Vector3(11.3, -1.6, 3.5), Vector3(8.6, -2.3, -1.5), 75.0],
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
	get_tree().root.scaling_3d_scale = 1.0
	var v: VascaShow = null
	var tappa := &""
	var cam := Camera3D.new()
	for nome in a.slice(3):
		var s: Array = SCATTI[nome]
		if v == null or tappa != s[0]:
			if v:
				v.get_parent().free()
			v = PROVA.crea(self, false, s[0])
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
		var quanti := int(OS.get_environment("SHOW_FRAME")) if OS.has_environment("SHOW_FRAME") else 26
		if v.lei.corpo._bersaglio:
			v.lei.corpo._bersaglio.global_position = cam.global_position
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
	match come:
		"riverenza":
			v.rete.pos = ReteShow.NODI["scena"]
			v.gommoni[1].metti_subito(ReteShow.BRACCIO[1])
			l.modo = LeiShow.Modo.SU
			l.dove = v.rete.pos
			l.guarda = Vector3(0, 0, 1)
			l.emersa = 1.0
			l.quota = ReteShow.PELO + 0.35
			l.clip("riverenza", 0.0, true)
			l.ap.seek(1.45, true)
			l.ap.pause()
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
		"galleria":
			v.rete.pos = Vector3(6.4, -1.9, 0.0)
			l.modo = LeiShow.Modo.SOTTO
			l.dove = v.rete.pos
			l.guarda = Vector3(0, 0, 1)
			l.clip("supina", 0.0)
			v.luci.mare = 1.0
			v.luci.corrente = 0.0
			for o in v.luci._mare:
				o.light_energy = 2.6
			l.subito()
	v.luci._mira = l._pos + Vector3.UP * 1.3 if v.luci.segue == "lei" else v.luci.punto
	v._tieni_la_luce()
