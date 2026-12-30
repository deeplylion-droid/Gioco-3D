extends Node
## Il bilancio delle luci: carica una stanza una volta sola e scatta le stesse camere in più varianti, per sapere di quanto
## abbassare le lampade nuove prima di toccarle. Gira uguale sulla 0.6.1 (lì c'è solo la variante «com»).
##
## Uso: ... -- res://tests/luce/bilancio.gd <cartella> zona=<nome> [viste=a,b] [varianti=com,catena,catena:0.5] [disegni=10]
##   zona: interni, sala, buia (la sala dopo il blackout), tecnici, tecnici_buio, fiume, torre, tunnel. Le camere sono quelle degli
##         scatti di sempre (com-era, 082); altre si scrivono: viste="x,y,z,mx,my,mz;…" (occhio e punto guardato).
##   varianti: «com» il gioco com'è; «catena» l'immagine della 0.6.1 (ambiente, contrasto, LUT, passaggio finale, nebbia viola,
##         fuoco lontano) con le lampade nuove; «vecchie» la stessa con le lampade della 0.6.1; dopo i due punti il fattore di
##         tutte le lampade; dopo la chiocciola il respiro della luna (0-1), per esempio catena:0.5@1.
## I file: <zona>_<vista>__<variante>.jpg (i due punti diventano x, la chiocciola r).

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := preload("res://tests/collaudo/parti_sala.gd")
## nome: [piedi, punto guardato] per il giocatore, che guarda da 1,7 m nella sala e da 1,6 altrove.
const CAMERE := {
	"interni": {"corridoio": [Vector3(11.5, 0, 39.55), Vector3(-0.7, 1.25, 39.85)], "corridoio_meta": [Vector3(3.0, 0, 39.6), Vector3(-9.0, 1.3, 39.7)],
			"spogliatoi": [Vector3(-2.9, 0, 37.65), Vector3(-3.4, 1.15, 28.9)], "lavapiedi": [Vector3(0, 0, 29.5), Vector3(0.1, 1.2, 22.9)],
			"stanzino": [Vector3(1.8, 0, 32.35), Vector3(5.5, 1.0, 32.6)]},
	"sala": {"a_ingresso": [Vector3(0, 0, 19.2), Vector3(0, 1.9, 10)], "c_piscina_spiaggia": [Vector3(2, -0.15, -11), Vector3(-1, -1.6, 1.5)],
			"d_area_bimbi": [Vector3(-12.5, 0, -4.5), Vector3(-12.3, 3.4, -15)]},
	"buia": {"a_ingresso": [Vector3(0, 0, 19.2), Vector3(0, 1.9, 10)], "serranda": [Vector3(-15, 0, 19), Vector3(-6, 1.5, 4)],
			"bordo": [Vector3(-9.5, 0, 9), Vector3(4, 1.2, -12)], "bimbi": [Vector3(-12.5, 0, -4.5), Vector3(-12.3, 3.4, -15)]},
	"tecnici": {"camera": [Vector3(1.4, 0, 0.9), Vector3(20, 1.9, -0.4)], "pompe": [Vector3(40.5, 0, 3.2), Vector3(34, 1, -4.2)],
			"vasca": [Vector3(39.6, 0, 3.1), Vector3(36, -0.2, 0.4)]},
	"fiume": {}, "torre": {}, "tunnel": {},
}

var o := {}
var cartella := ""
var p: Player
var cam: Camera3D
var regia: Node          # RegiaLuce, se c'è
var bianche: Node        # LuciBianche
var livello: Node
var _lut: ImageTexture3D
var _lente: Script
var _sala: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	for x in a.slice(2):
		o[x.get_slice("=", 0)] = x.substr(x.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(cartella)
	regia = get_node_or_null(^"/root/RegiaLuce")
	bianche = get_node_or_null(^"/root/LuciBianche")
	if ResourceLoader.exists("res://addons/grafica/lente/lente.gd"):
		_lente = load("res://addons/grafica/lente/lente.gd")
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset("alto")
	Grafica.imposta("antialiasing", 2)
	RenderingServer.render_loop_enabled = false      # finché si carica non si disegna
	var zona: String = o.get("zona", "")
	await _carica(zona)
	for i in 40:
		await get_tree().process_frame
	var viste := _viste(zona)
	print("caricata ", zona, " in ", Time.get_ticks_msec() / 1000, " s")
	for v in String(o.get("varianti", "com")).split(",", false):
		_variante(v)
		for i in 30:
			await get_tree().process_frame
		for nome: String in viste:
			_vai(viste[nome])
			for i in 12:
				await get_tree().process_frame
			_vai(viste[nome])
			_fermi()
			RenderingServer.render_loop_enabled = true
			for i in int(o.get("disegni", "10")):
				await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			var file := "%s_%s__%s.jpg" % [zona, nome, v.replace(":", "x").replace("@", "r")]
			img.save_jpg(cartella.path_join(file), 0.92)
			print("salvato ", file, "  ", Time.get_ticks_msec() / 1000, " s")
	get_tree().quit()


# --- le varianti --------------------------------------------------------------------------------

func _variante(v: String) -> void:
	var respiro := float(v.get_slice("@", 1)) if "@" in v else 0.4
	v = v.get_slice("@", 0)
	var forza := float(v.get_slice(":", 1)) if ":" in v else 1.0
	var nome := v.get_slice(":", 0)
	if regia:
		regia.get(&"tempesta").call(&"posa", 0.0, respiro)
		if nome == "com":
			regia.set(&"attiva", true)
			regia.set_process(true)
			Grafica.nebbia_viola.call(&"colore_di_ieri", false)
		else:
			# spegnerla rimette l'ambiente di prima; riaccesa senza il suo _process restano solo le lampade nuove
			regia.set(&"attiva", false)
			regia.set_process(false)
			if nome == "catena":
				regia.set(&"attiva", true)
			Grafica.nebbia_viola.call(&"colore_di_ieri", true)
			Grafica.nebbia_viola.call(&"imposta_forza", 1.0)
			Grafica._lut_cache[4] = _lut_061()
		_lente.set(&"accesa", nome == "com")
		print("variante ", nome, " x", forza, " luna ", respiro, ": regia ", regia.get(&"attiva"), ", lente ", Grafica.lente.visible)
		Grafica.imposta("color_grading", 1 if nome == "com" else 4)
		Grafica.imposta("profondita_campo", 1 if nome == "com" else 2)
		Grafica.aggiorna_environment()
		Grafica.call(&"_applica_camera")
	if bianche and &"prova" in bianche:
		bianche.set(&"prova", forza)
		bianche.set(&"rimbalzo_di_ieri", nome != "com")


## La LUT «Notte fredda» della 0.6.1, storta di mezzo texel: è dentro ogni immagine approvata.
func _lut_061() -> ImageTexture3D:
	if _lut:
		return _lut
	const N := 32
	var fette: Array[Image] = []
	for b in N:
		var img := Image.create_empty(N, N, false, Image.FORMAT_RGB8)
		for g in N:
			for r in N:
				img.set_pixel(r, g, Grafica._grading(4, Color(r / float(N - 1), g / float(N - 1), b / float(N - 1))))
		fette.append(img)
	_lut = ImageTexture3D.new()
	_lut.create(Image.FORMAT_RGB8, N, N, N, false, fette)
	return _lut


# --- le camere ----------------------------------------------------------------------------------

func _viste(zona: String) -> Dictionary:
	var chieste: String = o.get("viste", "")
	var out := {}
	if ";" in chieste or chieste.count(",") == 5 and chieste.get_slice(",", 0).is_valid_float():
		for r in chieste.split(";", false):
			var c := r.split_floats(",")
			out["v%02d" % out.size()] = [Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5])]
		return out
	var nomi := chieste.split(",", false)
	var tutte := {}
	match zona:
		"fiume":
			var f: Dictionary = load("res://tests/scatti_fiume_gioco.gd").camere()
			for k in ["imbarco", "ramo", "bivio3", "approdo"] if nomi.is_empty() else nomi:
				tutte[k] = f[k]
		"torre":
			var sc: Script = load("res://tests/scatti_torre.gd")
			var t: Dictionary = sc.get_script_constant_map()["SCATTI"]
			for k in ["p0_portone", "p2_se6", "vista_giu"] if nomi.is_empty() else nomi:
				tutte[k] = [sc.b(t[k][0]), sc.b(t[k][1]), t[k][2]]
		"tunnel":
			var t: Node = load("res://tests/scatti_sottomarino.gd").new()
			for k in ["02_partenza", "30_palombaro", "08_volta"] if nomi.is_empty() else nomi:
				var s: Array = t.SCATTI[k]
				tutte[k] = [t._occhio(_sala, s[0], s[1], s[2]), t._occhio(_sala, s[3], s[4], s[5]), s[6]]
			t.free()
		_:
			var t: Dictionary = CAMERE[zona.trim_suffix("_buio")]
			for k in t:
				if nomi.is_empty() or k in nomi:      # (con la camera libera i piedi diventano occhi)
					tutte[k] = [t[k][0] + Vector3(0, 1.6, 0), t[k][1]] if cam else t[k]
	return tutte


func _vai(v: Array) -> void:
	if cam:
		cam.fov = v[2] if v.size() > 2 else 62.0
		cam.look_at_from_position(v[0], v[1])
		if p:
			p.global_position = v[0] - Vector3(0, 1.6, 0)
	else:
		p.teleport(v[0], 0.0, 0.0)
		p.look_at_point(v[1])
		if p.has_method(&"get_aim_transform"):
			p.camera.global_transform = p.get_aim_transform()


func _fermi() -> void:
	for n in get_tree().root.find_children("*", "Neon", true, false):
		if (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
			(n as Neon).livello = 1.0


# --- le stanze ----------------------------------------------------------------------------------

func _carica(zona: String) -> void:
	match zona:
		"sala", "buia":
			livello = (load(SALA) as PackedScene).instantiate()
			var n := livello.get_node_or_null(^"Interni")      # (dalle camere della sala non si vedono, e la memoria non basta)
			if n:
				n.get_parent().remove_child(n)
				n.free()
			get_tree().root.add_child(livello)
			get_tree().current_scene = livello
			await _giocatore(true)
			for t in livello.find_children("*", "Tempesta", true, false):
				(t as Tempesta).automatica = false
			if zona == "buia":
				GameState.imposta_luci(GameState.Luci.BLACKOUT)
			else:
				var lamp := livello.get_node_or_null(^"Vasca/Sfarfallio")
				if lamp and lamp.has_method(&"turn_on"):
					lamp.call(&"turn_on")
			p.stand_eye_height = 1.7
			await _fotogrammi(20)
		"tecnici", "tecnici_buio":
			get_tree().change_scene_to_file("res://scenes/tecnici/tecnici.tscn")
			await _giocatore(false)
			livello = get_tree().current_scene
			await _fotogrammi(20)
			(livello.find_child("LuciTecnici", true, false) as LookTecnici).imposta_stato(2 if zona == "tecnici_buio" else 0)
		"interni":
			var ps: RefCounted = PARTI.new()
			livello = await ps.carica(get_tree(), ["Interni"], SALA, false)
			p = ps.giocatore
			p.process_mode = Node.PROCESS_MODE_DISABLED
			_camera()
		"fiume", "torre", "tunnel":
			var we := WorldEnvironment.new()
			we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
			we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
			get_tree().root.add_child(we)
			if zona == "tunnel":
				var s := SalaSottomarino.new()
				s.name = "SalaSottomarino"
				get_tree().root.add_child(s)
				s.costruisci()
				_sala = s
			else:
				_sala = (load("res://scenes/risalita/fiume.tscn" if zona == "fiume" else "res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate()
				get_tree().root.add_child(_sala)
			livello = _sala
			_camera()
			await _fotogrammi(60)


func _camera() -> void:
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 200.0
	get_tree().root.add_child(cam)
	cam.make_current()


func _giocatore(aspetta: bool) -> void:
	await _fotogrammi(10)
	get_tree().paused = false
	p = GameState.player
	for i in 400 if aspetta else 0:
		if p.input_enabled:
			break
		await get_tree().process_frame
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame
