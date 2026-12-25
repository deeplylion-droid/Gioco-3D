extends Node
## Scatti del fiume lento della build di stupore, dagli occhi del giocatore seduto sulla ciambella vera (Player, FiumeLento)
## o in piedi nella fila, con ambiente ed esposizione della sala e le luci del blackout. Per ogni scatto misura anche il
## nero (pixel sotto 10/255) e la luminanza media.
## Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 960x540x24" godot --path godot --rendering-driver vulkan --resolution 960x540 \
##     --script res://tests/run.gd -- res://tests/collaudo/scatti_fiume_stupore.gd <cartella> [nomi separati da virgole]
## PRESET=alto|medio|basso. VECCHIO=1: gli occhi in piedi (per il «prima»).
## VICINO=22 INTORNO=x,z: tiene solo le mesh entro 22 m da quel punto del fiume (coordinate locali): col capannone intero le
## pipeline di llvmpipe finiscono la memoria della macchina (15 GB). La Galleria: INTORNO=-36,14.
## I nomi: vedi SCATTI; «giro»: le inquadrature ogni 12 m di tutti i tratti (avanti, sinistra, destra).

const F := preload("res://scripts/risalita/fiume_gioco.gd")
## nome -> [tratto, metro, gradi a sinistra, gradi in su, dove sta la testa della lucina (m davanti; NAN: spenta)]
const SCATTI := {
	"imbarco": ["Imbarco", 9.0, 0.0, -4.0, 9.0],
	"curva": ["Imbarco", 22.0, 14.0, -3.0, 7.0],
	"giu": ["Imbarco", 9.0, 0.0, -62.0, 5.0],
	"giusto1": ["Giusto1", 14.0, -14.0, -3.0, 8.0],
	"giusto1_buio": ["Giusto1", 14.0, -14.0, -3.0, NAN],
	"bivio1": ["Imbarco", 45.0, -8.0, 2.0, 6.0],
	"giusto2": ["Giusto2", 10.0, -10.0, -2.0, 6.0],
	"bivio3": ["Giusto2", 29.0, -10.0, 1.0, 8.0],
}
## In piedi: nome -> [occhi, verso, metri della lucina sul filo della fila (NAN: spenta)]
const A_PIEDI := {
	"fila": [Vector3(-24.9, 1.6, -26.4), Vector3(-2.9, 0.1, -2.9), 14.0],
	"fila_dentro": [Vector3(-18.0, 1.6, -18.7), Vector3(-2.9, 0.4, -2.9), 14.0],
	"alto_cosi": [Vector3(-19.4, 1.6, -19.3), Vector3(-16.9, 0.95, -17.6), 13.0],
}

## Il labirinto: nome -> [cella, scarto, verso, lei sotto?]
const LABIRINTO := {
	"lab_j1": ["C2", Vector3(0, 0, 1.0), Vector3.FORWARD, true],
	"lab_mezzogiorno": ["D4", Vector3(0, 0, 0.6), Vector3.FORWARD, false],
	"lab_tramonto": ["D6", Vector3(0, 0, 0.9), Vector3.FORWARD, true],
	"lab_j4": ["C8", Vector3(1.0, 0, 0), Vector3.LEFT, false],
	"lab_notte": ["A9", Vector3(0, 0, -0.6), Vector3.BACK, true],
	"lab_riflesso2": ["B4", Vector3(0.9, 0, 0), Vector3(-1, -0.42, 0), false],
	"lab_riflesso4": ["C7", Vector3(0, 0, -0.9), Vector3(0, -0.42, 1), false],
	"lab_retro": ["C1", Vector3(-1.5, -1.05, 6.0), Vector3(-0.35, 0.12, -1), false],
	"lab_d8": ["D8", Vector3(0, 0, 0.8), Vector3(-0.5, -0.2, -1), false],
	"lab_d1": ["D2", Vector3(0, 0, -0.6), Vector3(0.1, -0.35, 1), false],
	"lab_giu": ["A6", Vector3.ZERO, Vector3(0, -0.6, 1.0), true],
}

var _cartella := ""
var _fiume: Node3D
var _fl: FiumeLento
var _p: Player
var _misure := []


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Toglie le mesh lontane prima che il motore le disegni (e ne compili gli shader).
func _sfoltisci(raggio: float) -> void:
	var q := OS.get_environment("INTORNO").split_floats(",")
	var centro := Vector3(q[0], 1.0, q[1])
	var tolte := 0
	var restano := 0
	for g: GeometryInstance3D in _fiume.find_children("*", "GeometryInstance3D", true, false):
		if _fiume.get_node(^"FiumeLento/Ciambella").is_ancestor_of(g):      # (viaggia col giocatore)
			restano += 1
			continue
		var b := _fiume.global_transform.affine_inverse() * g.global_transform * g.get_aabb()
		if b.size != Vector3.ZERO and centro.distance_to(centro.clamp(b.position, b.end)) < raggio:
			restano += 1
			continue
		tolte += 1
		if g is MeshInstance3D:
			(g as MeshInstance3D).mesh = ArrayMesh.new()
		else:
			g.visible = false
			if g is MultiMeshInstance3D:
				(g as MultiMeshInstance3D).multimesh = null
	print("sfoltito: restano %d, tolte %d" % [restano, tolte])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_cartella = a[1] if a.size() > 1 else "/tmp/fiume"
	var solo: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(_cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.luci = GameState.Luci.BLACKOUT
	var preset := OS.get_environment("PRESET") if OS.has_environment("PRESET") else "alto"
	Grafica.applica_preset(preset)
	var radice := Node3D.new()
	radice.name = "ProvaFiume"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	var t0 := Time.get_ticks_msec()
	_fiume = (load("res://scenes/risalita/fiume.tscn") as PackedScene).instantiate()
	radice.add_child(_fiume)
	print("costruito in %d ms" % (Time.get_ticks_msec() - t0))
	if OS.has_environment("VICINO"):
		_sfoltisci(float(OS.get_environment("VICINO")))
	_fl = _fiume.get_node(^"FiumeLento")
	_fl.squalo_attivo = false
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(_p)
	_p.global_position = Vector3(-4.05, 0.0, -4.05)
	_p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	_p.water_pack.set_equipped(true, false)
	var hud := _p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	_p.camera.make_current()
	await _frames(4)
	if OS.has_environment("SERVO"):
		await _servo(OS.get_environment("SERVO"))
		return
	var mie := _nomi_extra()
	for nome: String in A_PIEDI:
		if solo.is_empty() or nome in solo:
			var d: Array = A_PIEDI[nome]
			await _in_piedi(nome, d[0], d[1], d[2])
	for nome: String in SCATTI:
		if solo.is_empty() or nome in solo:
			var d: Array = SCATTI[nome]
			await _seduto(nome, d[0], d[1], d[2], d[3], d[4])
	for nome: String in mie:
		if nome in solo:
			await (mie[nome] as Callable).call(nome)
	for nome: String in ["fin_giu", "fin_avanti", "fin_onda", "fin_dritto"]:      # (lei sotto i piedi nel corridoio finale)
		if nome in solo:
			var fin: LeiSottoIPiedi = _fiume.labirinto.finale
			if fin.lei == null:
				fin._crea()
			_fiume.labirinto.set_process(false)
			fin.set_process(false)
			var c := LabirintoCieli.centro("A5")
			_fiume.labirinto._t = LabirintoCieli.PERIODO * (0.25 if nome in ["fin_onda", "fin_dritto"] else 0.6)
			fin._su = 1.0
			fin._x = c.x
			fin._z = c.z + fin.avanti()
			fin.metti(0.0)
			await _in_piedi(nome, c + Vector3.UP * 1.6, c + (Vector3(0, 1.6, 3.0) if nome == "fin_dritto" else Vector3(0, 0.7, 3.0) if nome == "fin_avanti" else Vector3(0, 0.0, 1.8)), NAN)
	if "lab_vera" in solo:      # (la luce di lei come in partita: niente acceso a mano, si aspetta che passi)
		var lab: LabirintoCieli = _fiume.labirinto
		var c := LabirintoCieli.centro("D5")
		_p.set_physics_process(false)
		_p.global_position = c
		_p.reset_physics_interpolation()
		_p.look_at_point(c + Vector3(0, 0.9, -3.0))
		for i in 900:
			await get_tree().process_frame
			var l: OmniLight3D = lab.lei.get(&"_luce") if lab.lei else null
			if l and l.visible and l.light_energy > 2.0 and l.global_position.distance_to(c + Vector3(0, -0.6, -1.2)) < 1.4:
				print("lab_vera: energia %.2f dopo %d fotogrammi" % [l.light_energy, i])
				break
		lab.set_process(false)
		if lab.lei:
			lab.lei.set_physics_process(false)
			lab.lei.set_process(false)
		await _scatta("lab_vera", 3)
		lab.set_process(true)
	if "lab_piedi" in solo:      # (i piedi del bambino di J4 sulla griglia)
		var cb := LabirintoCieli.centro("B8")
		await _in_piedi("lab_piedi", LabirintoCieli.centro("C8") + Vector3(-0.95, 1.6, 0.35), cb + Vector3(0.45, 0.35, 0.35), NAN)
	for nome: String in LABIRINTO:
		if nome in solo:
			var d: Array = LABIRINTO[nome]
			var c := LabirintoCieli.centro(d[0]) + (d[1] as Vector3)
			var luce: OmniLight3D = null
			if d[3]:      # (lei sotto la griglia, un metro avanti: la sua luce, ferma)
				luce = OmniLight3D.new()
				luce.light_color = AcquaDiLei.ROSA
				luce.light_energy = AcquaDiLei.LUCE_SOTTO
				luce.omni_range = AcquaDiLei.LUCE_SOTTO_PORTATA
				luce.shadow_enabled = true
				_fiume.add_child(luce)
				luce.position = c + (d[2] as Vector3) * 1.3 + Vector3.DOWN * 0.6
				AcquaDiLei.fai_brillare(luce, true, _fiume.to_global(Vector3(0, LabirintoCieli.PELO, 0)).y)
			await _in_piedi(nome, c + Vector3.UP * 1.6, c + Vector3.UP * 1.35 + (d[2] as Vector3) * 3.0, NAN)
			if luce:
				luce.queue_free()
	if "giro" in solo:
		# (GIRO_PASSO: ogni quanti metri)
		var passo := OS.get_environment("GIRO_PASSO").to_float() if OS.has_environment("GIRO_PASSO") else 12.0
		_fiume.galleria.accendi(1.0)
		(_fiume.giostra as Node).set(&"_carillon", true)
		for t: String in ["Imbarco", "Giusto1", "Giusto2", "Uscita", "Sbagliato1", "Sbagliato2", "Sbagliato3"]:
			var l: float = (_fl.get_node(t) as TrattoFiume).lunghezza()
			var s := 0.0
			var k := 0
			while s < l:
				for v: Array in [["a", 0.0], ["s", 70.0], ["d", -70.0]]:
					await _seduto("%s_%03d_%s" % [t, int(s), v[0]], t, s, v[1], -5.0, [6.0, 14.0, NAN][k % 3], 5)
				s += passo
				k += 1
	print("nero medio %.0f%%, luminanza media %.1f, oltre l'80%%: %d su %d" % [_misure.reduce(func(x, m): return x + m[0], 0.0) / maxi(_misure.size(), 1),
			_misure.reduce(func(x, m): return x + m[1], 0.0) / maxi(_misure.size(), 1), _misure.filter(func(m): return m[0] > 80.0).size(), _misure.size()])
	print("FINITO")
	get_tree().quit()


## Per tarare senza riavviare: guarda la cartella [param dir]; quando arriva fai.gd (func fai(t: Node) -> void, anche con
## await) ricarica gli shader del fiume, lo esegue e scrive fatto. Finisce con un file fine o dopo 20 minuti fermo.
func _servo(dir: String) -> void:
	print("SERVO pronto")
	var fermo := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - fermo < 1200000 and not FileAccess.file_exists(dir + "/fine"):
		await get_tree().process_frame
		if not FileAccess.file_exists(dir + "/fai.gd"):
			OS.delay_msec(200)
			continue
		k += 1
		var testo := FileAccess.get_file_as_string(dir + "/fai.gd")
		DirAccess.remove_absolute(dir + "/fai.gd")
		for f in DirAccess.get_files_at("res://shaders/fiume"):
			if f.ends_with(".gdshader") and ResourceLoader.has_cached("res://shaders/fiume/" + f):
				var sh := load("res://shaders/fiume/" + f) as Shader
				var nuovo := FileAccess.get_file_as_string("res://shaders/fiume/" + f)
				if sh.code != nuovo:
					sh.code = nuovo
					print("ricaricato ", f)
		var g := GDScript.new()
		g.source_code = testo
		if g.reload() == OK:
			var t0 := Time.get_ticks_msec()
			await (g.new() as RefCounted).call(&"fai", self)
			print("fatto %d in %d ms" % [k, Time.get_ticks_msec() - t0])
		FileAccess.open(dir + "/fatto", FileAccess.WRITE).store_string(str(k))
		fermo = Time.get_ticks_msec()
	get_tree().quit()


func _nomi_extra() -> Dictionary:
	return {"festa": _scena.bind("Festa", 4.0, 0), "festa_sei": _scena.bind("Festa", 13.6, 0), "festa_giro2": _scena.bind("Festa", 2.0, 2), "colazione": _scena.bind("Colazione", 2.5, 0), "colazione_teste": _scena.bind("Colazione", 4.6, 0),
		"bagnetto": _scena.bind("Bagnetto", 3.0, 0), "bagnetto_telo": _scena.bind("Bagnetto", 5.4, 0),
		"nanna_entra": _galleria.bind(9.0, 6.0, 0.0), "nanna_letti": _galleria.bind(16.0, -52.0, -4.0), "nanna_ritorno": _galleria.bind(41.0, -58.0, -5.0),
		"nanna_specchio": _nanna.bind(1.2), "nanna_arriva": _nanna.bind(4.3), "nanna_mano": _nanna.bind(6.8), "nanna_colpetti": _nanna.bind(9.0),
		"nanna_telo": _nanna.bind(10.9), "nanna_presa": _nanna.bind(-1.0), "nanna_lembo": _nanna.bind(11.9), "nanna_mento": _nanna.bind(11.6, Vector2(-6.0, -12.0))}


## Un teatrino [param quando] s dopo che si è acceso, al giro [param giro], dalla fermata, guardandolo.
func _scena(nome: String, quale: String, quando: float, giro: int) -> void:
	var sc: ScenaGiostra = _fiume.scene[quale]
	if not _fl.a_bordo():
		_p.set_physics_process(true)
		_fl.sali(_p)
	_fl.set_physics_process(false)
	sc.set_physics_process(false)
	_fl.tratto = _fl.get_node(NodePath(sc.tratto))
	# (le scene senza sosta si guardano da dove si è davvero in quel momento, passando a 2,3 m/s)
	var passa := sc.durata <= 0.0
	_fl.s = sc.s_da + 0.01 if passa else sc.s_ferma
	_fl._giro = 0.0
	_fl.giri = giro
	_p._seduta_t = 10.0
	_fl._porta_giocatore()
	sc.viva = false
	sc.vestita = -1
	sc._physics_process(0.001)
	for tw in get_tree().get_processed_tweens():
		tw.custom_step(5.0)
	var dt := 1.0 / 30.0
	for i in int(quando / dt):
		if passa:
			_fl.s += 2.3 * dt
		if i == int(3.6 / dt) and giro == 0 and not passa:
			sc.ferma = true
			sc.t_ferma = 0.0
		sc._physics_process(dt)
	for tw in get_tree().get_processed_tweens():
		tw.custom_step(5.0)
	var c := sc.to_global(Vector3(0, 1.0, -2.6))
	_p.look_at_point(c)
	_fl._porta_giocatore()
	_p.reset_physics_interpolation()
	(_fiume.giostra as Node).call(&"_aggiorna_settori")
	_lucina(Callable(), 0.0, NAN)
	await _scatta(nome, 10)


## La Galleria accesa, seduto a [param s] m del ramo d'uscita.
func _galleria(nome: String, s: float, giro: float, su: float) -> void:
	(_fiume.giostra as Node).set(&"_carillon", true)
	_fiume.galleria.accendi(1.0)
	await _seduto(nome, "Uscita", s, giro, su, NAN)


## Un momento della ninna nanna, [param quando] s dopo che la corrente si è fermata (-1: la presa), fatto scorrere a passi di
## 1/30 s senza disegnare. [param guarda]: dove guardi rispetto a dove andavi (gradi a sinistra, in su).
func _nanna(nome: String, quando: float, guarda := Vector2(-14.0, 30.0)) -> void:
	var nn: NinnaNanna = _fiume.ninna
	(_fiume.giostra as Node).set(&"_carillon", true)      # (niente onda delle stelle da capo)
	_fiume.galleria.accendi(1.0)
	if not _fl.a_bordo():
		_p.set_physics_process(true)
		_fl.sali(_p)
	_fl.set_physics_process(false)
	nn.set_physics_process(false)
	_p.set_process(false)
	_fl.tratto = _fl.get_node(^"Uscita")
	_fl.s = GalleriaNanna.FERMATA_S
	_fl._giro = 0.0
	_fl._ferma = {"id": &"ninna", "durata": -1.0}
	nn.fase = NinnaNanna.Fase.ATTESA
	nn._sdraiato = false
	nn._forma(0.0, 0.0)
	nn._su_fermata(&"ninna", true)
	var dt := 1.0 / 30.0
	for i in int((quando if quando > 0.0 else 7.0) / dt):
		_passo_nanna(nn, dt, guarda)
	if quando < 0.0:
		nn._vai(NinnaNanna.Fase.PRESA)
		nn.t = 0.0
		for i in 50:
			_passo_nanna(nn, dt, guarda)
	(_fiume.giostra as Node).call(&"_aggiorna_settori")
	for tw in get_tree().get_processed_tweens():
		tw.custom_step(3.0)
	_passo_nanna(nn, 0.001, guarda)
	_p.set_process(true)      # (la testa si rimette al suo posto nei fotogrammi veri)
	await _scatta(nome, 12)


func _passo_nanna(nn: NinnaNanna, dt: float, guarda: Vector2) -> void:
	nn._physics_process(dt)
	nn._conto_sguardo = false
	_fl._t += dt
	_fl._dondola(dt)
	if nn._sdraiato:
		_fl._indietro = move_toward(_fl._indietro, 0.22, dt * 0.2)
	_p._process(dt)
	var d := _fl.tratto.direzione(_fl.s)
	var k := clampf((nn.t - 2.2) / 1.7, 0.0, 1.0)
	_p.set_look(atan2(-d.x, -d.z) + deg_to_rad(guarda.x), deg_to_rad(lerpf(-2.0, guarda.y, k)))
	_fl._porta_giocatore()
	_p.reset_physics_interpolation()
	_p._update_head(1.0)
	_fiume.acqua._process(dt)


func _in_piedi(nome: String, occhi: Vector3, verso: Vector3, lucina: float) -> void:
	if _fl.a_bordo():
		_fl.scendi(occhi)
	_p.set_physics_process(false)
	_p.global_position = occhi - Vector3.UP * 1.6
	_p.reset_physics_interpolation()
	_p.look_at_point(verso)
	_lucina(func(f: FiloLampadine) -> void: f.corri([[&"Fila", lucina - 3.0, 30.0]], 9.0, 0.0), 3.0, lucina)
	await _scatta(nome, 10)


func _seduto(nome: String, tratto: String, s: float, giro: float, su: float, lucina: float, fermi := 10) -> void:
	if not _fl.a_bordo():
		_p.set_physics_process(true)
		_fl.sali(_p)
	_fl.set_physics_process(false)
	_fl.tratto = _fl.get_node(tratto)
	_fl.s = s
	_fl._giro = 0.0
	_p._seduta_t = 10.0
	_fl._porta_giocatore()
	var d := _fl.tratto.direzione(s)
	_p.set_look(atan2(-d.x, -d.z) + deg_to_rad(giro), deg_to_rad(su))
	_fl._porta_giocatore()
	_p.reset_physics_interpolation()
	var g: Variant = _fiume.get(&"giostra")
	if g:
		(g as Node).call(&"_aggiorna_settori")
	_lucina(func(f: FiloLampadine) -> void: f.corri((g as Node).call(&"strada_davanti", lucina - 3.0, lucina + 12.0), 9.0, 0.0), 3.0, lucina)
	await _scatta(nome, fermi)


## Ferma la lucina con la testa a [param dopo] m dall'inizio della corsa.
func _lucina(corri: Callable, dopo: float, dove: float) -> void:
	var g: Variant = _fiume.get(&"giostra")
	if g == null:
		return
	(g as Node).set(&"lucina_di", &"scatti")
	var f: FiloLampadine = (g as Node).get(&"filo")
	f.ferma()
	f.set_process(false)
	if not is_nan(dove):
		corri.call(f)
		f._process(dopo / 9.0)


func _scatta(nome: String, fermi: int) -> void:
	await _frames(fermi)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(_cartella.path_join(nome + ".jpg"), 0.92)
	var pic := im.duplicate() as Image
	pic.resize(160, 90, Image.INTERPOLATE_BILINEAR)
	var neri := 0
	var tot := 0.0
	for y in 90:
		for x in 160:
			var l := pic.get_pixel(x, y).get_luminance() * 255.0
			tot += l
			neri += 1 if l < 10.0 else 0
	_misure.append([neri / 144.0, tot / 14400.0])
	print("%s nero %.0f%% luminanza %.1f  chiamate %d" % [nome, neri / 144.0, tot / 14400.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
