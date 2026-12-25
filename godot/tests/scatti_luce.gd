extends Node
## Scatto rapido della luce: una zona da sola, col renderer vero, il giocatore nel punto (così la nebbia viola c'è), le
## luci del risveglio in scena, in più stati e preset. Le viste stanno in docs/luce/cartoline.json, o si scrivono a mano.
## Uso (dalla radice; circa 1 minuto di caricamento e 10-20 s a vista; poi si misura con tools/luce/misura_luce.py):
##   tools/luce/scatti_luce.sh zona=tecnici cartella=/tmp/prova viste=tutte stati=viva,morta
##   tools/luce/scatti_luce.sh scena=res://scenes/mia_zona.tscn cartella=/tmp/prova viste="0,1.6,5,0,-5;2,1.6,1,90,0"
## zona: interni, sala, acquari (la sala con l'enigma), tecnici, risalita, torre, inseguimento, sottomarino, deposito; oppure scena=<percorso .tscn>.
## viste: tutte (quelle della zona nelle cartoline), nomi separati da virgole, o x,y,z,yaw,pitch separate da punto e virgola
##   (yaw 0 guarda verso -z, gradi).
## stati: viva (nella sala la luna al colmo del respiro), calma (fra un respiro e l'altro), morta (dopo il risveglio), respiro (la cupola della sala accesa del suo rosa), lampo (la tempesta ferma al colmo), lei (la sua luce nel punto "lei" della vista),
##   riempimento (tutte le luci spente: deve bocciare). preset: basso, medio, alto (di serie), ultra; più d'uno con la virgola.
## modo: nuova (di serie), ieri (RegiaLuce spenta), o tutte e due. fermi=N: fotogrammi di attesa per vista
## (14, non disegnati); disegni=N: quelli disegnati (6).
## banco=<cartella>: la zona resta carica e si provano le luci dal vivo (vedi _banco).
## I file: <vista>_<stato>[_<preset>][_ieri].jpg

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
const STATI := preload("res://tests/collaudo/stati.gd")
const CARTOLINE := "res://../docs/luce/cartoline.json"
const PARTI := {
	"interni": ["Interni"],
	"tecnici": ["Tecnici"],
	"sala": ["Sala", "LuciSala", "Vasca", "Vasche", "Piscina", "Gioco/Campana"],
	# (la sala al buio come la vede chi gioca: con l'aria, i coni, gli acquari, le vetrate, il portone e la scia)
	# (senza la piscina e la vasca di lei: tutto insieme non sta in memoria)
	"buio": ["Sala", "LuciSala", "Vasche", "Atmosfera", "Gioco/Campana", "Gioco/EnigmaAcquari", "Gioco/Vetrate", "Gioco/PortoneTorre"],
	"ordine": ["Sala", "LuciSala", "Gioco/Campana", "Gioco/Ordine"],
	# (il confronto fra le pareti est e ovest)
	"pareti": ["Sala", "LuciSala", "Vasche", "Mascotte", "CieloSala"],
	"acquari": ["Sala", "LuciSala", "Vasche", "Gioco/EnigmaAcquari"],
}

var o := {}
var ps: RefCounted
var radice: Node3D
var giocatore: Player
var cam: Camera3D
var _spente: Array[Light3D] = []
var _luce_lei: OmniLight3D
var _punto_lei := Vector3.INF


func _ready() -> void:
	_run.call_deferred()


func _process(_d: float) -> void:
	if _punto_lei != Vector3.INF:
		LuceDiLei.segnala(self, 0.85, _punto_lei)
		LuceDiLei.vicinanza = 0.85


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var zona: String = o.get("zona", "")
	var cartella: String = o.get("cartella", "/tmp/scatti_luce")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	# niente riscaldamenti degli shader: qui servono solo gli scatti
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BambinoSfuggita:
			(n as BambinoSfuggita).set_script(null))
	var preset: PackedStringArray = String(o.get("preset", "alto")).split(",", false)
	Grafica.applica_preset(preset[0])
	# finché si carica e si aspetta non si disegna: sul renderer software un fotogramma della sala dura secondi
	RenderingServer.render_loop_enabled = false
	await _carica(zona, o.get("scena", ""), o.get("collaudo", ""))
	cam = Camera3D.new()
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	cam.fov = float(Grafica.valore("fov"))
	for i in 30:
		await get_tree().physics_frame
	if o.has("banco"):
		await _banco(o["banco"])
		return
	var viste := _viste(zona, o.get("viste", "tutte"))
	var stati: PackedStringArray = String(o.get("stati", "")).split(",", false)
	var n := 0
	for pr in preset:
		Grafica.applica_preset(pr)
		for modo in String(o.get("modo", "nuova")).split(",", false):
			RegiaLuce.attiva = modo != "ieri"
			for st in (stati if stati.size() > 0 else PackedStringArray(["viva", "morta", "lampo", "lei"])):
				for nome in viste:
					var v: Dictionary = viste[nome]
					if stati.is_empty() and st not in v.get("stati", ["viva"]):
						continue
					if st == "lei" and not v.has("lei"):
						continue
					await scatta(nome, v, st, pr, modo, cartella)
					n += 1
	print("SCATTI: finito, %d" % n)
	get_tree().quit()


## Uno scatto: la vista [param v] nello stato [param st].
func scatta(nome: String, v: Dictionary, st: String, pr := "alto", modo := "nuova", cartella := "/tmp") -> void:
	_vai(v)
	_stato(st, v)
	# il tempo corre finché lampade e sfumate si assestano, poi va piano per lo scatto
	Engine.time_scale = 12.0
	for i in int(o.get("fermi", "14")):
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_fermi()
	# (sei fotogrammi: la nebbia volumetrica e il rimbalzo si assestano)
	RenderingServer.render_loop_enabled = true
	for i in int(o.get("disegni", "6")):
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var file := "%s_%s%s%s.jpg" % [nome, st, "" if pr == "alto" else "_" + pr, "_ieri" if modo == "ieri" else ""]
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(file), 0.92)
	print("salvato ", file, "  ", Time.get_ticks_msec() / 1000, " s  zona luce «", RegiaLuce.zona, "» ", RegiaLuce.stato)


## Il banco: la zona resta carica (caricarla è la parte lunga) e si provano le luci dal vivo. Ogni volta che compare
## <cartella del banco>/prova.gd si esegue la sua funzione fai(b), dove b è questo nodo (b.radice, b.vista("nome"),
## await b.scatta(...)), e alla fine si scrive <cartella>/fatto. Uno script con dentro solo get_tree().quit() lo chiude.
func _banco(dove: String) -> void:
	DirAccess.make_dir_recursive_absolute(dove)
	print("banco pronto ", Time.get_ticks_msec() / 1000, " s")
	FileAccess.open(dove.path_join("fatto"), FileAccess.WRITE).store_string("pronto")
	while true:
		await get_tree().create_timer(0.25, true, false, true).timeout
		var via := dove.path_join("prova.gd")
		if not FileAccess.file_exists(via):
			continue
		var testo := FileAccess.get_file_as_string(via)
		DirAccess.remove_absolute(via)
		var sc := GDScript.new()
		sc.source_code = testo
		var esito := "errore nello script"
		if sc.reload() == OK:
			var n: Node = sc.new()
			add_child(n)
			await n.call(&"fai", self)
			n.queue_free()
			esito = "fatto"
		print("banco ", esito)
		FileAccess.open(dove.path_join("fatto"), FileAccess.WRITE).store_string(esito)


func vista(nome: String) -> Dictionary:
	return _viste("", nome)[nome]


func _viste(zona: String, chieste: String) -> Dictionary:
	var out := {}
	if ";" in chieste or chieste.count(",") == 4 and chieste.split(",")[0].is_valid_float():
		for r in chieste.split(";", false):
			var c := r.split_floats(",")
			out["v%02d" % out.size()] = {"pos": [c[0], c[1], c[2]], "yaw": c[3], "pitch": c[4]}
		return out
	var tutte: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(CARTOLINE)))
	var nomi := chieste.split(",", false)
	for k in tutte:
		if k in nomi or (chieste == "tutte" and tutte[k].get("zona", "") == zona):
			out[k] = tutte[k]
	return out


func _vai(v: Dictionary) -> void:
	var p := Vector3(v["pos"][0], v["pos"][1], v["pos"][2])
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(v.get("pitch", 0.0)), deg_to_rad(v.get("yaw", 0.0)), 0.0)), p)
	if v.has("mira"):
		cam.look_at(Vector3(v["mira"][0], v["mira"][1], v["mira"][2]))
	giocatore.global_position = p - Vector3(0, 1.6, 0)
	if ps:
		ps.accendi(p, p - cam.global_basis.z * 3.0)


func _stato(st: String, v: Dictionary) -> void:
	for l in _spente:
		if is_instance_valid(l):
			l.visible = true
	_spente.clear()
	_punto_lei = Vector3.INF
	if _luce_lei:
		_luce_lei.visible = false
	LuceDiLei.vicinanza = 0.0
	GameState.imposta_luci(GameState.Luci.BLACKOUT if st in ["morta", "lei", "respiro"] or (st == "calma" and radice.name == &"ZonaSola") or v.get("buio", false) else GameState.Luci.PRIMA_DEL_RISVEGLIO)
	for t in get_tree().root.find_children("*", "Tempesta", true, false):
		(t as Tempesta).ferma(1.0 if st == "lampo" else 0.0, TempestaNave.LUNA_NORD - 0.25, 0.8)
	# il deposito: il rosa di lei che passa sotto i bancali, al colmo (morta) o via (calma)
	for d in radice.find_children("*", "DepositoPremi", true, false):
		d.set_process(false)
		(d as DepositoPremi).rosa.light_energy = 0.0 if st == "calma" else 5.0
	# le quinte dello show: lo specchio acceso, il telo che conta, lo spettacolo d'ombre a metà
	for q in radice.find_children("*", "QuinteShow", true, false):
		match String(v.get("scena", "")):
			"specchio":
				q.camerini.specchio.accendi()
			"conta":
				q.regola.faro.punta(q.to_global(TeatroOmbre.passerella(0.75) + Vector3(0, 1, 0)), true)
				q.regola.comincia(0)
			"recita":
				q.recita.comincia(19.0)
	for c in get_tree().get_nodes_in_group(&"campana"):
		var calma := GameState.luci != GameState.Luci.BLACKOUT
		c.set_process(not calma and st != "respiro")
		if st == "respiro":
			c.call(&"_luna_nostra")
			c.call(&"_vesti")
			c.call(&"_scrivi", 1.0, 0.8, 0.5)
			c.call(&"_luna_rosa", 0.8)
		if calma:
			c.call(&"_luna_nostra")
			if c.get(&"_tempesta"):
				(c.get(&"_tempesta") as Tempesta).energia_luna = 0.0
			c.call(&"_metti_luna", 5.5 if st == "calma" else 1.3)
	# il lampione su di lei, che nel gioco si accende uscendo dagli spogliatoi
	for f in radice.find_children("*", "FlickerLight", true, false):
		f.process_mode = Node.PROCESS_MODE_DISABLED
	var lamp := radice.find_child("luce_lampione", true, false) as Light3D
	if lamp:
		lamp.light_energy = 6.0
		lamp.visible = GameState.luci != GameState.Luci.BLACKOUT
		var lei := radice.get_node_or_null(^"Vasca/Medusa") as Node3D
		if lei:
			lei.visible = lamp.visible
	match st:
		"lei":
			_punto_lei = Vector3(v["lei"][0], v["lei"][1], v["lei"][2])
			if _luce_lei == null:
				_luce_lei = OmniLight3D.new()
				_luce_lei.shadow_enabled = true
				_luce_lei.shadow_bias = 0.02
				_luce_lei.shadow_normal_bias = 0.3
				_luce_lei.light_energy = 5.0
				_luce_lei.omni_range = 7.0
				_luce_lei.omni_attenuation = 0.8
				_luce_lei.set_meta(&"risveglio_ignora", true)
				radice.add_child(_luce_lei)
			_luce_lei.light_color = ColoriLuce.LEI
			_luce_lei.global_position = _punto_lei
			_luce_lei.visible = true
		"riempimento":
			for l in get_tree().root.find_children("*", "Light3D", true, false):
				if (l as Light3D).visible:
					(l as Light3D).visible = false
					_spente.append(l)


## I neon che sfarfallano fermi accesi: due scatti uguali devono essere uguali.
func _fermi() -> void:
	for n in radice.find_children("*", "Neon", true, false):
		if (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
			(n as Neon).livello = 1.0


# --- Le zone, una alla volta (la sala intera sul renderer software non sta in memoria) ----------

func _carica(zona: String, scena: String, collaudo: String) -> void:
	if PARTI.has(zona):
		ps = PARTI_SALA.new()
		ps.raggio = 16.0 if zona in ["buio", "ordine", "pareti"] else 22.0
		# (tecnici e interni si caricano con le mesh accese: LookTecnici misura la sua zona su quelle visibili, e con le mesh
		# spente restava senza il suo ambiente e senza rimbalzo)
		radice = await ps.carica(get_tree(), PARTI[zona], ps.SALA, zona in ["sala", "acquari", "buio", "ordine", "pareti"])
		giocatore = ps.giocatore
		UnificaMateriali.unifica(radice)
		if zona in ["sala", "acquari", "buio", "ordine", "pareti"]:
			_nebbia_della_sala()
		if zona == "buio":
			# l'aria della sala (innesto dell'atmosfera) e la scia rosa di RitornoAlBuio, coi punti della scena
			radice.add_child((load("res://innesti/sala/20_atmosfera_zone.tscn") as PackedScene).instantiate())
			var b := BavaRosa.new()
			b.larghezza = 0.34
			b.seme = 3
			b.punti = PackedVector3Array([Vector3(-0.62, 0, 12.33), Vector3(-1.8, 0, 13), Vector3(-4.6, 0, 12.55), Vector3(-9, 0, 12.5),
					Vector3(-13.5, 0, 12.45), Vector3(-16.3, 0, 12.2), Vector3(-18.2, 0, 10.8), Vector3(-18.3, 0, 6), Vector3(-18.3, 0, 1.3),
					Vector3(-18.3, 0, -4.1), Vector3(-16.3, 0, -5.5), Vector3(-14.7, 0, -6.1)])
			radice.add_child(b)
	elif zona == "risalita":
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
	elif zona == "deposito":
		_da_sola(DepositoPremi.new())
		await _fisica(120)
	elif zona == "quinte":
		var z := (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as Node3D
		z.position = QuinteShow.ORIGINE
		_da_sola(z)
		await _fisica(120)
	elif zona == "sottomarino":
		var s := SalaSottomarino.new()
		s.name = "SalaSottomarino"
		_da_sola(s)
		await s.costruisci_a_pezzi()
	else:
		var via: String = {"torre": "res://scenes/sala/torre/sala_torre.tscn",
				"inseguimento": "res://scenes/sala/inseguimento/sala_inseguimento.tscn"}.get(zona, scena)
		_da_sola((load(via) as PackedScene).instantiate())
		await _fisica(240 if zona == "torre" else 120)
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	giocatore.visible = false
	if collaudo != "":
		STATI.applica(radice, collaudo)
	# le luci del risveglio, che nella sala vera stanno in Gioco/LuciRisveglio
	if radice.find_children("*", "LuciRisveglio", true, false).is_empty():
		var lr := LuciRisveglio.new()
		lr.name = "LuciRisveglio"
		radice.add_child(lr)


func _da_sola(scena: Node) -> void:
	radice = Node3D.new()
	radice.name = "ZonaSola"
	var ha_ambiente := scena is WorldEnvironment or not scena.find_children("*", "WorldEnvironment", true, false).is_empty()
	if not ha_ambiente:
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
	z.luci = [^"../Sala", ^"../LuciSala"]
	radice.add_child(z)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
