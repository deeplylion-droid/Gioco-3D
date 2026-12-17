extends Node
## Scatti dagli occhi del giocatore della build 0.5.0, «La storia», lato enigmi:
## - "squalo": nel fiume lento del gioco (tests/scene/fiume_gioco_prova.tscn, col giocatore vero sulla ciambella, la
##   strada giusta), con l'ambiente e le luci del blackout della sala: lo squalo che segue (girandosi indietro), la testa
##   fuori quando attacca, il morso davanti alla camera;
## - "df": il foglio DF nel corridoio del fiume (la Risalita da sola, coi suoi corridoi): arrivando dalla scala, a metà
##   corridoio, davanti al foglio, e da vicino gli angoli col nastro, il pastello e le impronte;
## - "squalo_fermo" (per mascotte e il coordinatore: si vede il fondo, o il corpo tagliato dal fondo?): con la ciambella
##   ferma e lo squalo tenuto fermo, a 3, 6 e 10 m mentre nuota (pinna e scia) e nell'attacco con la testa fuori, nel
##   tratto più illuminato (davanti alla paratia 1, coi cartelli verdi), e a 3, 6 e 10 m al buio (a metà del tratto
##   dopo); gli stessi punti per il prima e dopo della pinna e della scia.
## Uso (scena col renderer vero: llvmpipe, sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_storia_fiume.gd <cartella> squalo|df|squalo_fermo

const S := SqualoFiume.Stato
var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	# (mentre la ciambella va si disegna poco: col renderer software il giro intero sarebbe lentissimo)
	# (12 fotogrammi disegnati prima dello scatto: nei primi 5 dopo un salto della camera gli effetti che si accumulano
	# nel tempo non sono ancora assestati, per esempio il pannello chiaro di df_3, sonda df_sonda del 15 novembre)
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	print("SCATTO %s" % nome)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ambiente(dove: Node) -> void:
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	dove.add_child(we)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var cosa := a[2] if a.size() > 2 else "squalo"
	if cosa == "df":
		await _df()
	elif cosa == "squalo_fermo":
		await _squalo_fermo()
	elif cosa == "squalo_quattro":
		# (l'ultimo giro sulla scia, 17 dicembre: solo chiaro a 3 m, buio a 6 e 12 m, l'attacco al buio a 6 e a 3 m)
		await _squalo_fermo(true)
	elif cosa == "df_sonda":
		await _df(true)
	elif cosa == "df_vano":
		await _df_vano()
	else:
		await _squalo()
	print("SCATTI FINITI")
	get_tree().quit()


# --- Lo squalo nel fiume lento ---------------------------------------------------------------

func _squalo() -> void:
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	var p: Player = null
	for i in 3000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			p = GameState.player
			break
	await _fisica(10)
	var level := get_tree().current_scene
	_ambiente(level)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var fiume := level.get_node(^"Fiume/FiumeLento") as FiumeLento
	var squalo := fiume.squalo as SqualoFiume
	(fiume.get_node(^"Paratia1") as ParatiaFiume).a_destra = false
	(fiume.get_node(^"Paratia3") as ParatiaFiume).a_destra = false
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	p.teleport((level.get_node(^"Fiume/Marker/Imbarco") as Node3D).global_position, 0.0, 0.0)
	await get_tree().physics_frame
	fiume.sali(p)
	# all'imbarco, guardando avanti: è calmo
	await _fisica(120)
	await _scatta("squalo_0_imbarco_calmo")
	RenderingServer.render_loop_enabled = false
	while fiume.tratto == fiume.imbarco:
		await get_tree().physics_frame
	# segue: ci si gira indietro, verso la scia
	for i in 60 * 12:
		await get_tree().physics_frame
		if squalo.stato == S.SEGUE and squalo.squalo.visible:
			break
	await _fisica(60 * 3)
	for k in 3:
		var pinna := squalo.squalo.global_position
		p.look_at_point(pinna + Vector3.UP * 0.1)
		await _fisica(2)
		await _scatta("squalo_1_segue_%d" % k)
		RenderingServer.render_loop_enabled = false
		await _fisica(60)
	# attacca: la testa fuori dall'acqua, a bocca aperta
	RenderingServer.render_loop_enabled = false
	for i in 60 * 40:
		await get_tree().physics_frame
		if squalo.stato == S.ATTACCO:
			break
	print("  (attacco: %s)" % S.find_key(squalo.stato))
	var muso := squalo.get(&"_muso") as Node3D
	for k in 3:
		if squalo.stato != S.ATTACCO:
			break
		if muso:
			p.look_at_point(muso.global_position)
		await _fisica(2)
		await _scatta("squalo_2_attacco_%d" % k)
		RenderingServer.render_loop_enabled = false
		await _fisica(40)
	# il morso, se non lo si respinge
	RenderingServer.render_loop_enabled = false
	for i in 60 * 6:
		await get_tree().physics_frame
		if squalo.stato == S.MORSO:
			break
	for k in 3:
		await _fisica(9)
		await _scatta("squalo_3_morso_%d" % k)


# --- Lo squalo fermo, a 3 e 6 m (per la profondità del fiume) ---------------------------------

func _squalo_fermo(quattro := false) -> void:
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	var p: Player = null
	for i in 3000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			p = GameState.player
			break
	await _fisica(10)
	var level := get_tree().current_scene
	_ambiente(level)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var fiume := level.get_node(^"Fiume/FiumeLento") as FiumeLento
	var squalo := fiume.squalo as SqualoFiume
	(fiume.get_node(^"Paratia1") as ParatiaFiume).a_destra = false
	(fiume.get_node(^"Paratia3") as ParatiaFiume).a_destra = false
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	p.teleport((level.get_node(^"Fiume/Marker/Imbarco") as Node3D).global_position, 0.0, 0.0)
	await get_tree().physics_frame
	fiume.sali(p)
	RenderingServer.render_loop_enabled = false
	# il tratto più illuminato: gli ultimi metri prima della paratia 1 (i cartelli verdi)
	for i in 60 * 120:
		await get_tree().physics_frame
		if fiume.tratto != fiume.imbarco and fiume.tratto.paratia != null and fiume.s > fiume.tratto.lunghezza() - 12.0:
			break
	print("  (chiaro: %s a %.0f/%.0f m, squalo %s)" % [fiume.tratto.name, fiume.s, fiume.tratto.lunghezza(), S.find_key(squalo.stato)])
	await _fermo(fiume, squalo, p, "chiaro", [3.0] if quattro else [3.0, 6.0, 10.0, 12.0], [] if quattro else [6.0, 3.0])
	# al buio: a metà del tratto dopo
	var prima := fiume.tratto
	RenderingServer.render_loop_enabled = false
	for i in 60 * 120:
		await get_tree().physics_frame
		if fiume.tratto != prima and fiume.s > fiume.tratto.lunghezza() * 0.5:
			break
	print("  (buio: %s a %.0f/%.0f m, squalo %s)" % [fiume.tratto.name, fiume.s, fiume.tratto.lunghezza(), S.find_key(squalo.stato)])
	await _fermo(fiume, squalo, p, "buio", [6.0, 12.0] if quattro else [3.0, 6.0, 10.0, 12.0], [6.0, 3.0])


## Ciambella ferma, lo squalo tenuto a [param distanze] m dietro mentre nuota (girandosi a guardarlo), e l'attacco
## a [param attacchi] m (com'è nel gioco: l'emersione e la testa fuori, fermato quando è a quella distanza; a
## distanza_attacco con la testa appena fuori); poi tutto riparte. Ogni scatto anche senza lo squalo e la sua scia
## (cartella "senza"), per misurare in pixel il segno che lasciano.
func _fermo(fiume: FiumeLento, squalo: SqualoFiume, p: Player, dove: String, distanze: Array, attacchi: Array) -> void:
	if squalo.stato == S.ASSENTE:
		squalo.comincia()
		await _fisica(60 * 3)
	fiume.set_physics_process(false)
	squalo.distanza_min = 1.0
	for d in distanze:
		squalo.set_physics_process(true)
		squalo._cambia(S.SEGUE)
		squalo.distanza = float(d)
		squalo.dietro = float(d)
		await _fisica(3)
		squalo.set_physics_process(false)
		await _fisica(20)
		p.look_at_point(squalo.squalo.global_position + Vector3.UP * 0.15)
		await _fisica(2)
		print("  (%s %d m: squalo a %.2f m dalla camera, pelo %.2f)" % [dove, int(d), squalo.squalo.global_position.distance_to(p.camera.global_position), squalo.squalo.global_position.y])
		await _scatta("fermo_%s_%dm" % [dove, int(d)])
		await _scatta_senza(squalo, "fermo_%s_%dm" % [dove, int(d)])
		RenderingServer.render_loop_enabled = false
	for d in attacchi:
		# l'attacco come nel gioco (CARICA -> ATTACCO: l'emersione, poi la bocca aperta), fermato a [d] m
		squalo.set_physics_process(true)
		squalo._cambia(S.ATTACCO)
		squalo.call(&"_anima", SqualoFiume.ANIM_EMERGE)
		var ap := squalo.get(&"_anim") as AnimationPlayer
		if ap:
			ap.queue(SqualoFiume.ANIM_ATTACCO)
		for i in 60 * 5:
			await get_tree().physics_frame
			if squalo.stato != S.ATTACCO or (squalo.dietro <= float(d) and squalo._t >= 0.25):
				break
		squalo.set_physics_process(false)
		var muso := squalo.get(&"_muso") as Node3D
		p.look_at_point(muso.global_position if muso else squalo.squalo.global_position + Vector3.UP * 0.4)
		await _fisica(2)
		print("  (%s attacco a %d m: squalo a %.2f m dietro, a %.2f m dalla camera, %s)" % [dove, int(d), squalo.dietro,
			squalo.squalo.global_position.distance_to(p.camera.global_position), S.find_key(squalo.stato)])
		await _scatta("fermo_%s_attacco_%dm" % [dove, int(d)])
		await _scatta_senza(squalo, "fermo_%s_attacco_%dm" % [dove, int(d)])
		RenderingServer.render_loop_enabled = false
	squalo.set_physics_process(true)
	squalo._cambia(S.SEGUE)
	squalo.call(&"_anima", SqualoFiume.ANIM_NUOTA)
	squalo.distanza = 12.0
	squalo.distanza_min = 4.0
	squalo.riparti(true)
	fiume.set_physics_process(true)


## Lo stesso scatto senza lo squalo e la sua scia (in "senza/"), per la misura del segno.
func _scatta_senza(squalo: SqualoFiume, nome: String) -> void:
	var scia := squalo.get(&"_scia") as Node3D
	var vis := [squalo.squalo.visible, scia.visible if scia else false]
	squalo.squalo.visible = false
	if scia:
		scia.visible = false
	DirAccess.make_dir_recursive_absolute(cartella.path_join("senza"))
	await _scatta("senza/" + nome)
	squalo.squalo.visible = vis[0]
	if scia:
		scia.visible = vis[1]


# --- Il foglio DF nel corridoio del fiume --------------------------------------------------

func _df(sonda := false) -> void:
	var radice := Node3D.new()
	radice.name = "Radice"
	add_child(radice)
	_ambiente(radice)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(ris)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	GameState.player = p
	await _fisica(10)
	# le stanze (il capannone del fiume, il cui muro est chiude il lato ovest del corridoio) come col giocatore vicino
	ris.call(&"carica_subito")
	for i in 3000:
		await get_tree().process_frame
		if ris.get(&"fiume") != null:
			break
	await _fisica(120)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var df := ris.find_child("StoriaDF", true, false) as DisegnoBambino
	if df == null:
		push_error("niente StoriaDF")
		return
	# il bambino col cubo non c'è ancora (compare solo col giocatore nel corridoio): si guarda il foglio da solo
	var b := ris.find_child("BambinoCorridoioFiume", true, false)
	if b:
		b.set_process(false)
		b.set_physics_process(false)
	var c := df.global_position
	var verso := df.global_basis.z.normalized()
	var piedi := c - Vector3.UP * df.altezza
	if sonda:
		await _sonda_pannello(ris, p, piedi + verso * 3.0, atan2(verso.x, verso.z), c)
		return
	for v in [["df_1_dalla_scala", 16.0], ["df_2_meta_corridoio", 8.0], ["df_3_davanti", 3.0], ["df_4_vicino", 1.3]]:
		p.teleport(piedi + verso * float(v[1]), atan2(verso.x, verso.z), 0.0)
		await _fisica(20)
		p.look_at_point(c)
		await _fisica(8)
		await _scatta(v[0])
	# da vicino (camera libera, come chi si avvicina col viso): i quattro angoli col nastro, il pastello e le impronte
	p.visible = false
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.02
	radice.add_child(cam)
	cam.make_current()
	var m := df.misura()
	var i := 0
	for ang in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var q := df.to_global(Vector3(ang.x * m.x * 0.5, ang.y * m.y * 0.5, 0.0))
		cam.global_position = q + verso * 0.28 + df.global_basis.x * ang.x * 0.12
		cam.look_at(q, Vector3.UP)
		await _fisica(6)
		await _scatta("df_5_nastro_%d" % i)
		i += 1
	var pastello := df.find_child("Pastello*", true, false) as Node3D
	if pastello:
		cam.global_position = pastello.global_position + verso * 0.35 + Vector3.UP * 0.25
		cam.look_at(pastello.global_position, Vector3.UP)
		await _fisica(6)
		await _scatta("df_6_pastello")
	# le impronte dalla porta del capannone fin sotto il foglio, da in piedi nel corridoio
	cam.fov = 70.0
	cam.global_position = df.to_global(Vector3(0.1, -df.altezza + 1.6, 2.6))
	cam.look_at(df.to_global(Vector3(0.45, -df.altezza, 0.7)), Vector3.UP)
	await _fisica(6)
	await _scatta("df_7_impronte")


## Il vano della porta del capannone da df_3 (17 dicembre): prima delle stanze (il capannone non c'è: il fondo nero,
## dove prima si vedeva il cielo dell'ambiente) e con la Risalita pronta come nel gioco (AttesaZone: la porta del ponte
## resta chiusa fino a lì), il vano col capannone dietro. Solo la Risalita, sotto l'ambiente della sala (gli stessi
## file di LookSala; le sue sonde di riflesso non arrivano al corridoio): con le parti della sala non sta in memoria.
func _df_vano() -> void:
	var radice := Node3D.new()
	radice.name = "Radice"
	add_child(radice)
	_ambiente(radice)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	RenderingServer.render_loop_enabled = false
	var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(ris)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	GameState.player = p
	await _fisica(10)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var df := ris.find_child("StoriaDF", true, false) as DisegnoBambino
	var b := ris.find_child("BambinoCorridoioFiume", true, false)
	if b:
		b.set_process(false)
		b.set_physics_process(false)
	var c := df.global_position
	var verso := df.global_basis.z.normalized()
	var piedi := c - Vector3.UP * df.altezza
	print("  (risalita pronta %s, capannone %s, fondo nel vano %s)" % [AttesaZone.e_pronta(&"risalita"), ris.get(&"fiume") != null,
		(ris.get(&"fondo_vano") as Node3D).visible if ris.get(&"fondo_vano") else "manca"])
	p.teleport(piedi + verso * 3.0, atan2(verso.x, verso.z), 0.0)
	await _fisica(4)
	p.look_at_point(c)
	await _fisica(2)
	await _scatta("df_3_davanti_stanze_non_pronte")
	RenderingServer.render_loop_enabled = false
	ris.call(&"carica_subito")
	var t0 := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"risalita") and Time.get_ticks_msec() - t0 < 900000:
		await get_tree().physics_frame
	await _fisica(60)
	print("  (risalita pronta %s dopo %d s, capannone %s, fondo nel vano %s)" % [AttesaZone.e_pronta(&"risalita"),
		(Time.get_ticks_msec() - t0) / 1000, ris.get(&"fiume") != null, (ris.get(&"fondo_vano") as Node3D).visible])
	p.teleport(piedi + verso * 3.0, atan2(verso.x, verso.z), 0.0)
	await _fisica(4)
	p.look_at_point(c)
	await _fisica(2)
	await _scatta("df_3_davanti_risalita_pronta")


## Dal punto di df_3: le sonde di riflesso che ci sono, poi il pannello a destra (la sua luminosità media) nascondendo un
## pezzo per volta della Risalita e delle sue stanze: quello che lo fa sparire è la sorgente.
func _sonda_pannello(ris: Node3D, p: Player, piedi: Vector3, yaw: float, guarda: Vector3) -> void:
	for pr in get_tree().root.find_children("*", "ReflectionProbe", true, false):
		var r := pr as ReflectionProbe
		var box := AABB(r.global_position - r.size * 0.5, r.size)
		print("SONDA riflesso %s centro %s misura %s contiene la camera %s" % [r.get_path(), r.global_position, r.size, box.has_point(piedi + Vector3.UP * 1.6)])
	p.teleport(piedi, yaw, 0.0)
	await _fisica(20)
	p.look_at_point(guarda)
	await _fisica(8)
	var base := await _luce_pannello()
	print("SONDA pannello con tutto: %.3f" % base)
	var pezzi: Array[Node] = []
	for n in ris.get_children():
		pezzi.append(n)
	for st in [ris.get(&"fiume"), ris.get(&"infermeria")]:
		if st is Node:
			for n in (st as Node).get_children():
				pezzi.append(n)
	for n in pezzi:
		if not (n is Node3D) or not (n as Node3D).visible:
			continue
		(n as Node3D).visible = false
		var l := await _luce_pannello()
		(n as Node3D).visible = true
		if absf(l - base) > 0.01:
			print("SONDA nascondendo %s il pannello va da %.3f a %.3f" % [ris.get_path_to(n), base, l])
	print("SONDA finita")


## La luminosità media del pannello a destra in df_3 (x 900-1200, y 60-640 su 1280x720).
func _luce_pannello() -> float:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var somma := 0.0
	var n := 0
	for y in range(60, 640, 20):
		for x in range(900, 1200, 20):
			var c := img.get_pixel(x, y)
			somma += c.get_luminance()
			n += 1
	return somma / maxf(n, 1)
