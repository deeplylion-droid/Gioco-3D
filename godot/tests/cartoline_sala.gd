extends Node
## Il banco delle cartoline della sala: gli scatti fissi (tests/cartoline_sala.json) della sala VERA, a pezzi (tutta
## insieme non entra nel renderer software: CLAUDE.md, Memoria), negli stati della regia. Stesso scatto ogni volta: la nave
## è ferma (Nave.ferma), i lampi e i respiri sono pose.
## Il banco resta acceso e prende ordini da un file, così il caricamento (il grosso del tempo) si paga una volta sola.
## Uso: bash tools/cartoline_sala.sh accendi [opzioni]; poi bash tools/cartoline_sala.sh ordina <riga> <riga>...; infine spegni.
## Ordini, uno per riga: «scatto 1_soglia:lampo [suffisso]»; «esegui file.gd» (func fai(banco) -> void: prova qualsiasi cosa
## senza riavviare); «ricarica res://...gdshader»; «campana» (rilegge campana.gd dal disco); «esci».
## Uno scatto è cartolina:stato, per esempio 1_soglia:lampo. Stati: viva (fra una nuvola e l'altra), luna (la nuvola
## aperta), lampo, buio (dopo il blackout, fra due respiri), respiro, attenta (sta per uscire), occhio1..occhio5; con
## respiro@1.2 il respiro al suo secondo 1,2.
## Opzioni, separate da virgola: prima (la 0.6.1: Campana.attiva falsa), basso | medio | alto, sguardo=<fotogrammi di attesa>,
## leggero (senza rimbalzo né riflessi: per gli oggetti), senzalei, acquari (l'enigma, pieno), regia (la nebbia di profondità e il fuoco chiesti alla squadra luce, finché non arrivano).

const BANCO := "res://tests/banco_sala_tmp.tscn"
## Le cose più piccole di così (m) non si accendono: non si vedono e costano.
const PICCOLE := 0.22

var opzioni := {}
var attesa := 5
var cartella := ""
var radice: Node3D
var cam: Camera3D
var look: LookSala
var tempesta: Tempesta
var dati: Dictionary
var _t0 := 0


func _ready() -> void:
	_run.call_deferred()


func dico(cosa: String) -> void:
	var f := FileAccess.open(cartella + "/diario.txt", FileAccess.READ_WRITE if FileAccess.file_exists(cartella + "/diario.txt") else FileAccess.WRITE)
	f.seek_end()
	f.store_line("%s  [%d s]" % [cosa, (Time.get_ticks_msec() - _t0) / 1000])


func aspetta(quanti: int) -> void:
	for i in quanti:
		await get_tree().process_frame


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	for o in (a[2].split(",") if a.size() > 2 else PackedStringArray()):
		opzioni[o.get_slice("=", 0)] = o.get_slice("=", 1)
	if opzioni.has("sguardo"):
		attesa = int(opzioni["sguardo"])
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso" if opzioni.has("basso") else ("medio" if opzioni.has("medio") else "alto"))
	Grafica.imposta("scala_rendering", 1.0)
	if opzioni.has("leggero"):
		# per giudicare gli oggetti, non la luce: meno varianti di shader, metà memoria
		for k in ["gi", "ssr", "ssil", "ssao"]:
			Grafica.imposta(k, 0)
	radice = (load(BANCO) as PackedScene).instantiate()
	if not opzioni.has("prima"):
		dico("dieta: %s" % str(DietaSala.applica(radice)))
	dico("materiali unificati: %d" % UnificaMateriali.unifica(radice))
	look = radice.get_node(^"LuciSala")
	if opzioni.has("leggero"):
		look.crea_gi = false
		look.crea_sonde = false
	if opzioni.has("acquari"):
		var g := Node3D.new()
		g.name = "Gioco"
		radice.add_child(g)
		var e := (load("res://scenes/sala/enigma_acquari.tscn") as PackedScene).instantiate()
		e.name = "EnigmaAcquari"
		g.add_child(e)
		var v := Node3D.new()
		v.set_script(load("res://scripts/game/vetrate.gd"))
		g.add_child(v)
		e.ready.connect(func() -> void: e.call(&"_mostra", true))
	if opzioni.has("senzalei"):
		radice.get_node(^"Vasca/Medusa").free()
	var we := WorldEnvironment.new()
	we.environment = look.ambiente
	we.camera_attributes = look.attributi_camera
	radice.add_child(we)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 150.0
	radice.add_child(cam)
	get_tree().node_added.connect(_piccola)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	cam.make_current()
	cam.look_at_from_position(Vector3(0, 40, 0), Vector3(0, 80, 1))
	Nave.ferma(3.1)
	await aspetta(6)
	tempesta = look.tempesta
	tempesta.automatica = false
	SalaPrincipale_teli()
	if not opzioni.has("prima"):
		cielo = (load("res://scripts/game/cielo_sala.gd") as GDScript).new()
		radice.add_child(cielo)
	await metti_campana()
	if opzioni.has("regia"):
		_regia(look)
	dati = JSON.parse_string(FileAccess.get_file_as_string("res://tests/cartoline_sala.json"))
	cam.fov = float(dati["campo"])
	dico("pronta")
	var ordini := cartella + "/ordini.txt"
	while true:
		if not FileAccess.file_exists(ordini):
			OS.delay_msec(60)
			await get_tree().process_frame
			continue
		var righe := FileAccess.get_file_as_string(ordini).split("\n", false)
		DirAccess.remove_absolute(ordini)
		for r in righe:
			var p := r.split(" ", false)
			match p[0]:
				"scatto":
					await scatta(p[1], p[2] if p.size() > 2 else "")
				"esegui":
					var g := GDScript.new()
					g.source_code = FileAccess.get_file_as_string(p[1])
					if g.reload() == OK:
						await g.new().fai(self)
					else:
						dico("NON VA: " + p[1])
				"ricarica":
					ricarica(p[1])
				"campana":
					await metti_campana()
				"esci":
					dico("spenta")
					get_tree().quit()
					return
		dico("FATTO")


## Uno shader (o un .gdshaderinc e chi lo usa) com'è adesso sul disco.
func ricarica(quale: String) -> void:
	var r := load(quale)
	r.set(&"code", FileAccess.get_file_as_string(quale))
	if quale.ends_with("inc"):
		for f in DirAccess.get_files_at(quale.get_base_dir()):
			if f.ends_with(".gdshader") and FileAccess.get_file_as_string(quale.get_base_dir().path_join(f)).contains(quale):
				ricarica(quale.get_base_dir().path_join(f))


func SalaPrincipale_teli() -> void:
	var arch := radice.get_node(^"Sala/Architettura")
	var sala: GDScript = load("res://scripts/game/sala_principale.gd")
	sala.metti_teli_rovinati(arch)
	sala.metti_cartelloni_rovinati(arch)
	# il lampione: lo prepara lo script della sala
	var luce := radice.find_child("luce_lampione", true, false) as SpotLight3D
	for f in radice.find_children("*", "FlickerLight", true, false):
		for n in radice.find_children("amb_lampione*", "MeshInstance3D", true, false):
			var m: StandardMaterial3D = sala._find_surface_material(n, "M_amb_lampadina")
			if m:
				f.set_targets(luce, m)
		f.flicker_rate = 0.0
		f.base_energy = look.energia_ritratto
		f.turn_on(true)
	var vetro := radice.get_node(^"Sala/Cupola/sala_cupola_vetro") as MeshInstance3D
	for i in vetro.mesh.get_surface_count():
		vetro.set_surface_override_material(i, load("res://assets/materials/sala/vetro_cupola.tres"))


## La campana com'è adesso sul disco (anche dopo averla cambiata a banco acceso).
func metti_campana() -> void:
	if campana:
		campana.call(&"_rimetti")
		campana.free()
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string("res://scripts/game/campana.gd").replace("class_name Campana\n", "")
	if g.reload() != OK:
		dico("NON VA: campana.gd")
		return
	var n := Node3D.new()
	n.set_script(g)
	n.set(&"sala", ^"../Sala")
	n.set(&"luci", ^"../LuciSala")
	n.set(&"attiva", not opzioni.has("prima"))
	n.set(&"occhio", false)
	radice.add_child(n)
	campana = n
	n.name = "Campana"
	await aspetta(2)
	n.set_process(false)
	if soglia:
		soglia.free()
	if n.get(&"attiva"):
		soglia = Node3D.new()
		soglia.set_script(_dal_disco("res://scripts/game/soglia_sala.gd"))
		soglia.set(&"attiva", false)
		soglia.set(&"campana", ^"../Campana")
		radice.add_child(soglia)
		if ordine:
			ordine.disfa()
			ordine.free()
		cielo.name = "CieloSala"
		ordine = Node3D.new()
		ordine.set_script(_dal_disco("res://scripts/game/ordine.gd"))
		ordine.set(&"sala", ^"../Sala")
		ordine.set(&"cielo", ^"../CieloSala")
		ordine.set(&"campana", ^"../Campana")
		radice.add_child(ordine)


## Uno script com'è adesso sul disco, senza il class_name (che c'è già).
func _dal_disco(quale: String) -> GDScript:
	var g := GDScript.new()
	var t := FileAccess.get_file_as_string(quale)
	g.source_code = t.substr(t.find("extends "))
	if g.reload() != OK:
		dico("NON VA: " + quale)
	return g


var campana: Node3D
var cielo: Node3D
var soglia: Node3D
var ordine: Node3D


func scatta(scatto: String, suffisso := "") -> void:
	var quale := scatto.get_slice(":", 0)
	var stato := scatto.get_slice(":", 1)
	var c: Dictionary = dati["cartoline"][quale]
	cam.look_at_from_position(Vector3(c["da"][0], c["da"][1], c["da"][2]), Vector3(c["verso"][0], c["verso"][1], c["verso"][2]))
	_stato(stato)
	look.ambiente.volumetric_fog_temporal_reprojection_enabled = false
	await aspetta(attesa)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg("%s/%s__%s%s.jpg" % [cartella, quale, stato.replace("@", "_"), suffisso], 0.92)
	var m := _misura(img)
	dico("%s %s%s  sotto4 %.0f%%  mediana %.1f  p95 %.0f  p99 %.0f  strada %.1f" % [quale, stato, suffisso, m[0], m[1], m[2], m[3], m[4]])


func _piccola(n: Node) -> void:
	var g := n as GeometryInstance3D
	if g and not g is Label3D and g.get_aabb().size.length() * g.scale.x < PICCOLE:
		g.visible = false


func _stato(stato: String) -> void:
	var nome := stato.get_slice("@", 0)
	var quando := float(stato.get_slice("@", 1)) if stato.contains("@") else -1.0
	var buio := nome in ["buio", "respiro", "attenta"] or nome.begins_with("occhio")
	var fase := GameState.Luci.BLACKOUT if buio else GameState.Luci.PRIMA_DEL_RISVEGLIO
	if GameState.luci != fase:
		GameState.imposta_luci(fase)
	_blackout(buio)
	tempesta.set(&"_impulsi", [])
	tempesta.luce.visible = false
	tempesta.call(&"_imposta_parametri", 0.0, 0.0)
	if nome == "lampo":
		tempesta.lampo_ora(1.0, 1.0, PI + 0.12)
		tempesta.set(&"_elevazione", deg_to_rad(47.0))
		tempesta.set(&"_impulsi", [[-0.05, 1.0, 1.0e6, PI + 0.12]])
		tempesta.set(&"_durata", 1.0e6)
		tempesta.set(&"_t", 0.0)
	if not campana.attiva:
		return
	campana._process(0.0)
	match nome:
		"viva", "lampo":
			campana._metti_luna(5.0)
		"luna":
			campana._metti_luna(1.6 if quando < 0.0 else quando)
		"buio":
			campana.posa_respiro(0.0)
		"respiro":
			campana.posa_respiro(2.0 if quando < 0.0 else quando)
		"attenta":
			campana.posa_respiro(1.5, 2.6, 1.0, Vector2(-1.0, 0.5))
	if nome.begins_with("occhio"):
		var C: Dictionary = {"OMBRA": 1, "APRE": 2, "ASPETTA": 3, "TROVA": 4, "CHIUDE": 5}
		var pose := [[C.OMBRA, 1.2], [C.APRE, 0.79], [C.ASPETTA, 0.5],
				[C.TROVA, 1.0], [C.CHIUDE, 1.0], [C.CHIUDE, 1.9]]
		for i in int(nome.right(1)):
			campana.posa_occhio(pose[i][0], pose[i][1])


## Il blackout della sala (nel gioco: LuciRisveglio e RitornoAlBuio, che qui non ci sono): restano le rosse.
var _spente: Array = []

func _blackout(si: bool) -> void:
	if si == not _spente.is_empty():
		return
	if si:
		for n in radice.find_children("*", "Light3D", true, false):
			var l := n as Light3D
			if l is DirectionalLight3D or LuciRisveglio._di_emergenza(l) or not l.visible:
				continue
			_spente.append(l)
			l.visible = false
	else:
		for l in _spente:
			l.visible = true
		_spente.clear()
	var lei := radice.get_node_or_null(^"Vasca/Medusa") as Node3D
	if lei:
		lei.visible = not si
	for f in radice.find_children("*", "FlickerLight", true, false):
		if si:
			(f as FlickerLight).turn_off()
		else:
			(f as FlickerLight).turn_on(true)


func _regia(_l: LookSala) -> void:
	var e := look.ambiente
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_depth_begin = 9.0
	e.fog_depth_end = 46.0
	e.fog_depth_curve = 1.1
	e.fog_density = 0.72
	e.fog_light_color = Color(0.040, 0.052, 0.060)
	e.fog_sky_affect = 0.0
	look.attributi_camera.dof_blur_far_enabled = false
	for n in look._sala.find_children("luce_*", "Light3D", true, false):
		var nome := String(n.name)
		var k := nome.get_slice("_", 2)
		if nome.begins_with("luce_neon") and not k in ["18", "20", "25", "27"]:
			n.visible = false
		elif nome.begins_with("luce_emergenza") and not k in ["39", "48", "34", "36", "45"]:
			n.visible = false


## [% sotto 4, mediana, p95, p99, mediana della strada] su 255 (luce.md, 3.2).
func _misura(img: Image) -> Array:
	var p := img.duplicate() as Image
	p.convert(Image.FORMAT_RGB8)
	p.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	var tutti := PackedFloat32Array()
	var strada := PackedFloat32Array()
	for y in 180:
		for x in 320:
			var l := p.get_pixel(x, y).get_luminance() * 255.0
			tutti.append(l)
			if y > 120 and absf(x - 160.0) < 40.0 + (y - 120.0):
				strada.append(l)
	tutti.sort()
	strada.sort()
	var n := tutti.size()
	return [100.0 * tutti.bsearch(4.0) / n, tutti[n / 2], tutti[int(n * 0.95)], tutti[int(n * 0.99)], strada[strada.size() / 2]]
