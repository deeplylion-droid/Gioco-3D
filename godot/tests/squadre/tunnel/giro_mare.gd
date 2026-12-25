extends Node
## Il banco del tunnel (squadra tunnel): gli scatti dagli occhi del giocatore lungo il tunnel di vetro, a stati.
## Uso, dalla radice:
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/giro_mare.gd cartella=/tmp/giro viste=v1_cartolina,v1_su
## viste=tutte | nomi | un prefisso con l'asterisco (v1*). stati=calma,lampo. preset=alto,basso.
## modo=nuovo | ieri (senza vetrate, la 0.6.1). tempo=N: l'orologio della nave (s) per gli scatti (di serie 7).
## tutto=1: anche arredi, ostacoli e gommoni (di serie solo i pezzi di tunnel e le lampade attorno alle viste: un minuto).
## scena=fuori | occhio: una scena di lei (SceneTunnel) dall'inizio, coi tempi in secondi: tempi=2,5,9; passo=3.2: il giocatore
##   cammina a tanti m/s (0 fermo); viste non serve. File: scena_<nome>_<tempo>.jpg
## maschera=1: in più, per ogni vista, <nome>_maschera.png, bianco dove si vede il fuori (per misura_mare.py).

## [s, di lato (m, destra positiva), altezza occhi sul piano, s guardata, di lato, altezza guardata, campo]
const VISTE := {
	"o_soffitto": [8.7, -4.9, 1.62, 13.0, 0.0, 6.4, 75.0],
	"o_vetro_su": [37.0, -4.4, 1.62, 47.0, 0.0, 6.6, 75.0],
	"o_staffa": [44.0, -3.4, 1.62, 48.0, -2.6, 7.3, 40.0],
	"o_150": [146.5, 4.6, 1.62, 151.5, -5.2, 2.55, 42.0],
	"o_350": [344.5, 4.6, 1.62, 349.5, -5.2, 2.55, 42.0],
	"o_520": [515.5, -4.6, 1.62, 520.5, 5.2, 2.55, 42.0],
	"p0_mosaico": [14.0, -4.9, 1.62, 30.0, 0.0, 1.6, 75.0],
	"v1_soglia": [28.0, -4.9, 1.62, 42.0, 1.5, 3.2, 75.0],
	"v1_cartolina": [40.0, -4.7, 1.62, 53.0, -0.4, 7.0, 75.0],
	"v1_nave": [38.0, 4.6, 1.62, 47.0, -1.0, 9.5, 75.0],
	"v1_su": [46.0, -4.6, 1.62, 55.0, 5.0, 11.0, 80.0],
	"v1_mare_aperto": [48.0, 4.8, 1.62, 54.0, -8.0, 3.4, 75.0],
	"v1_indietro": [58.0, -4.9, 1.62, 44.0, 2.0, 3.0, 75.0],
	"v1_lampada": [36.5, 3.0, 1.62, 39.0, 6.2, 2.9, 45.0],
	"v1_corsa": [52.0, -4.9, 1.62, 66.0, -1.0, 1.2, 75.0],
	"p1_coralli": [90.0, -4.9, 1.62, 106.0, 0.0, 1.8, 75.0],
	"p1_relitto": [126.0, 4.9, 1.62, 140.0, 0.0, 1.8, 75.0],
	"v2_soglia": [163.0, -4.9, 1.62, 178.0, 2.0, 3.0, 75.0],
	"v2_ramo_corso": [172.0, 4.9, 1.62, 181.0, -9.0, 2.0, 75.0],
	"v2_palombaro": [182.0, -4.9, 1.62, 190.0, 6.0, 2.8, 70.0],
	"v2_su": [186.0, 4.6, 1.62, 193.0, 0.0, 11.0, 80.0],
	"v2_verso_stazione": [180.0, -4.6, 1.62, 200.0, 5.0, 1.8, 70.0],
	"v3_soglia": [219.5, 4.9, 1.62, 232.0, -2.0, 2.6, 75.0],
	"v3_dentro": [228.0, 4.9, 1.62, 237.0, -6.0, 4.0, 75.0],
	"p3_pesci": [262.0, -4.9, 1.62, 276.0, 0.0, 1.8, 75.0],
	"p3_macerie": [335.0, -4.9, 1.62, 350.0, 2.0, 1.8, 75.0],
	"v4_soglia": [389.0, -4.9, 1.62, 402.0, 3.0, 2.6, 75.0],
	"v4_abisso": [404.0, 4.9, 1.62, 414.0, -7.0, 2.4, 75.0],
	"v4_curva": [418.0, 1.0, 0.9, 432.0, -5.0, 2.6, 75.0],
	"v4_giu": [444.0, -4.9, 1.62, 452.0, -9.0, 0.6, 75.0],
	"v4_fine": [456.0, -4.9, 1.62, 470.0, 3.0, 2.6, 75.0],
	"p4_buio": [476.0, 4.9, 1.62, 490.0, 0.0, 1.8, 75.0],
	"v5_soglia": [482.0, 4.9, 1.62, 497.0, -2.0, 2.6, 75.0],
	"v5_ancora": [488.0, 4.9, 1.62, 499.0, -6.0, 3.4, 75.0],
	"v5_fine": [504.0, -4.9, 1.62, 520.0, 0.0, 1.8, 75.0],
	"p5_approdo": [536.0, -4.9, 1.62, 552.0, 0.0, 3.2, 75.0],
}
const ATTORNO := 62.0

var sala: SalaSottomarino
var cam: Camera3D
var giocatore: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/giro_mare")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	if o.get("modo", "nuovo") == "ieri":
		SalaSottomarino.vetrate = []
	var preset: PackedStringArray = String(o.get("preset", "alto")).split(",", false)
	Grafica.applica_preset(preset[0])
	var nomi: Array = []
	for k: String in VISTE:
		for q in String(o.get("viste", "tutte")).split(",", false):
			if q == "tutte" or k.match(q):
				nomi.append(k)
				break
	if o.has("scena"):
		nomi = [{"fuori": "v1_cartolina", "occhio": "v4_curva"}[o["scena"]]]
	await _carica(nomi, o.get("tutto", "0") == "1")
	if o.has("scena"):
		await _scena(o["scena"], String(o.get("tempi", "2,4,7,10,13,15")).split_floats(","), float(o.get("passo", "1.5")), cartella)
		return
	Nave.attiva = true
	Nave.ferma(float(o.get("tempo", "7")))
	if sala.mare:
		sala.mare.cose_affondano = false
	if o.has("ancora"):            # ancora=-7.4 (m verso il quarto ramo) | colpo | entra,4 (secondi da quando entra il mare)
		var q := String(o["ancora"]).split(",")
		var e := sala.entra
		sala.attivo = true
		sala._s_bersaglio = 505.0
		e._process(0.01)
		if q[0] == "colpo":
			e._ang = asin(-14.0 / MareEntra.FUNE)
			e._ancora.rotation.z = e._ang
			e._stella.visible = true
			(e._stella.material_override as ShaderMaterial).set_shader_parameter(&"apre", 1.0)
		elif q[0] == "entra":
			e._rompi()
			for k in int(float(q[1]) * 30.0):
				e._process(1.0 / 30.0)
		else:
			e._ancora.rotation.z = asin(float(q[0]) / MareEntra.FUNE)
		e.set_process(false)
	if o.has("cosa"):              # cosa=sdraio,48,-1,2.2,14,10: nome, s, lato, metri fuori, da che altezza, secondi
		var c := String(o["cosa"]).split(",")
		sala.mare.set_process(true)
		sala.mare.affonda(c[0], float(c[1]), float(c[2]), float(c[3]), float(c[4]), float(c[5]))
		sala.mare.cosa_ferma = true
	var n := 0
	for pr in preset:
		Grafica.applica_preset(pr)
		for nome: String in nomi:
			_vai(VISTE[nome])
			for st in String(o.get("stati", "calma")).split(",", false):
				_lampo(1.0 if st == "lampo" else 0.0)
				Engine.time_scale = 8.0
				for i in int(o.get("fermi", "10")):
					await get_tree().process_frame
				Engine.time_scale = 1.0
				for i in 4:
					_lampo(1.0 if st == "lampo" else 0.0)
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var file := "%s_%s%s%s" % [nome, st, "" if pr == "alto" else "_" + pr, "_ieri" if o.get("modo", "") == "ieri" else ""]
				get_viewport().get_texture().get_image().save_jpg(cartella.path_join(file + ".jpg"), 0.93)
				print("salvato ", file, " ", Time.get_ticks_msec(), "  disegni ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
						"  triangoli ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
						"  texture MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576,
						"  buffer MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576)
				n += 1
			_lampo(0.0)
	print("SCATTI: finito, %d" % n)
	OS.kill(OS.get_process_id())


var _lampo_ora := 0.0


## Una scena di lei fuori dal vetro, dagli occhi di chi cammina.
func _scena(quale: String, tempi: PackedFloat64Array, passo: float, cartella: String) -> void:
	Nave.attiva = true
	var carponi := quale == "occhio"
	var s := 429.2 if carponi else 31.5
	var u := -7.35 if carponi else -4.9
	var alto := 0.86 if carponi else 1.62
	sala.set_process(false)
	sala.attivo = true
	sala._s_bersaglio = s
	sala.lei_stato = SalaSottomarino.Lei.VIA
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	var t := 0.0
	cam.fov = 75.0
	for q in tempi:
		while t < q:
			var dt := get_process_delta_time()
			t += dt
			s += passo * dt
			sala._s_bersaglio = s
			var p := sala._al(sala.punto(s), sala.destra(s), Vector2(u, sala.piano + alto))
			giocatore.global_position = p - Vector3(0, 1.6 if not carponi else 0.9, 0)
			var mira := sala._al(sala.punto(s + 5.0), sala.destra(s + 5.0), Vector2(5.0, sala.piano + 2.6))
			var lt := sala.lei_tunnel
			if carponi:
				var fu := SceneTunnel.OCCHIO_DOVE
				mira = sala._al(sala.punto(fu), sala.destra(fu), Vector2(-14.0, sala.piano + 1.0))
			elif lt.stato == LeiTunnel.Stato.FUORI:
				mira = lt.global_position + Vector3.UP * 2.4 + sala.direzione(s) * 1.0
			elif sala.scene.fase == &"miccia" or t > 14.0:
				mira = sala._al(sala.punto(s - 12.0), sala.destra(s - 12.0), Vector2(0.0, sala.piano + 0.6))
			cam.look_at_from_position(p, mira)
			Engine.time_scale = 14.0 if q - t > 0.7 else 4.0
			await get_tree().process_frame
		Engine.time_scale = 0.001
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var f := "scena_%s_%04.1f" % [quale, q]
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(f + ".jpg"), 0.93)
		print("salvato ", f, " fase ", sala.scene.fase, " s ", snappedf(s, 0.1))
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())       # (all'uscita normale Godot resta fermo un minuto e mezzo col blocco in mano)


func _lampo(v: float) -> void:
	_lampo_ora = v


func _process(_d: float) -> void:
	Nave.segna_lampo(_lampo_ora, Vector3(0.4, 0.9, 0.17).normalized())


func _vai(v: Array) -> void:
	var p := sala._al(sala.punto(v[0]), sala.destra(v[0]), Vector2(v[1], sala.piano + float(v[2])))
	var q := sala._al(sala.punto(v[3]), sala.destra(v[3]), Vector2(v[4], sala.piano + float(v[5])))
	cam.fov = v[6]
	cam.look_at_from_position(p, q)
	sala._s_bersaglio = v[0]
	giocatore.global_position = p - Vector3(0, 1.6, 0)


func _carica(nomi: Array, tutto: bool) -> void:
	var radice := Node3D.new()
	radice.name = "ZonaSola"
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	giocatore = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Node3D
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	radice.add_child(giocatore)
	GameState.player = giocatore
	giocatore.visible = false
	for c in giocatore.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	sala = SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	radice.add_child(sala)
	if tutto:
		await sala.costruisci_a_pezzi(200.0)
	else:
		_costruisci_attorno(nomi)
	cam = Camera3D.new()
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	for i in 10:
		await get_tree().physics_frame


## Solo i pezzi, le lampade e il mare: attorno alle viste, più tutti i gusci (gli altri rami si vedono dal vetro).
func _costruisci_attorno(nomi: Array) -> void:
	sala.set_process(false)
	sala.set_physics_process(false)
	var vicino := func(a: float, b: float) -> bool:
		for k in nomi:
			if b > float(VISTE[k][0]) - ATTORNO and a < float(VISTE[k][0]) + ATTORNO:
				return true
		return false
	sala._coda = sala._passi()
	var tieni := [&"_pezzo", &"_pezzo_sezioni", &"_pezzo_fine", &"_mare_fuori", &"_luci", &"_lampada_gabbia", &"_oblo", &"_nebbia_viola",
			&"_testa", &"_abisso_lampade", &"_abisso_lucine", &"_palombaro", &"_lei_crea", &"_galleria", &"_stazione", &"_galleria_bocca", &"_fascia_bocca", &"_lampada"]
	while not sala._coda.is_empty():
		var c: Callable = sala._coda.pop_front()
		var m := c.get_method()
		var a := c.get_bound_arguments()
		if c.get_object() is MareFuori or c.get_object() is MareEntra or c.get_object() is StazioneTunnel or m in tieni:
			if m == &"_pezzo" and not vicino.call(a[0], a[1]):
				continue
			if m in [&"_lampada_gabbia", &"_oblo"] and not vicino.call(a[1], a[1]):
				continue
			if m == &"_galleria" and not vicino.call(float(a[0]["s"]), float(a[0]["s"])):
				continue
			if m == &"_palombaro" and not vicino.call(190.0, 190.0):
				continue
			c.call()
	sala.costruita = true
