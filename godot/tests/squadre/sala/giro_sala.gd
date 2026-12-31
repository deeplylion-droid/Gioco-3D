extends Node
## La sala dagli occhi di chi gioca, dal primo passo al blackout e al ritorno: si cammina davvero (senza disegnare) e ci si ferma ogni
## [constant PASSO] metri per uno scatto. Accanto a ogni file stampa a che punto è SalaDiPrima e chi dorme ancora. Gira anche sulla 0.6.1
## (lì SalaDiPrima non c'è): stesse camere, per metterle accanto.
## Uso, su GitHub (tools/ci/scatti.txt): giro || squadre/sala/giro_sala.gd | {} luce,buio
## Opzioni: preset=alto_smaa · passo=2.5 · da=0 a=99 (quali scatti) · disegni=14 (fotogrammi disegnati per scatto) · scala=1 (quella del 3D)
## · respiro=no (al buio la cupola resta fra un respiro e l'altro: per misurare quanto è buia la stanza)
## · ambiente=1 (quante volte la luce ambiente, al buio) · salta=1 (da una camera all'altra senza camminare: per misurare la luce. Su GitHub un
## fotogramma di gioco, al buio, dura mezzo secondo, e la strada intera più di mezz'ora)
## Una macchina di GitHub fa una decina di scatti nella sua ora: la passeggiata si divide in più righe con da= e a=.

## [dove (piedi), che cosa guarda]: la strada di chi entra, gira attorno alla vasca, costeggia la piscina, scende, va dai bimbi.
const LUCE := [
	[Vector3(0.0, 0, 19.2), Vector3(0.0, 1.9, 10.0)], [Vector3(2.4, 0, 16.6), Vector3(0.0, 1.6, 11.0)], [Vector3(5.8, 0, 13.4), Vector3(1.0, 1.6, 6.0)],
	[Vector3(6.6, 0, 9.0), Vector3(2.0, 1.4, -2.0)], [Vector3(8.0, 0, 4.4), Vector3(1.0, 0.5, -6.0)], [Vector3(8.2, 0, -2.0), Vector3(-4.0, 1.0, -8.0)],
	[Vector3(8.2, 0, -8.6), Vector3(13.5, 3.2, -17.5)], [Vector3(3.0, -0.1, -12.6), Vector3(-1.0, -1.0, 1.5)], [Vector3(0.0, -0.9, -8.0), Vector3(0.0, -0.8, 4.0)],
	[Vector3(1.0, -2.0, 0.0), Vector3(2.0, 3.0, -16.0)], [Vector3(-2.0, -0.4, -10.6), Vector3(0.0, 6.0, 4.0)], [Vector3(-8.4, 0, -12.6), Vector3(-14.0, 2.6, -18.0)],
	[Vector3(-12.5, 0, -4.5), Vector3(-12.3, 3.4, -15.0)], [Vector3(-9.0, 0, 2.0), Vector3(0.0, 1.6, 11.0)], [Vector3(-8.6, 0, 9.0), Vector3(8.0, 2.4, 0.0)],
]
## Dalla serranda alla fossa, poi verso la spiaggia e il portone.
const BUIO := [
	[Vector3(-15.0, 0, 19.0), Vector3(-18.0, 0.8, 9.0)], [Vector3(-17.0, 0, 13.0), Vector3(-6.0, 2.4, 2.0)], [Vector3(-17.2, 0, 7.0), Vector3(-14.0, 1.2, -10.0)],
	[Vector3(-17.0, 0, 0.0), Vector3(-13.6, 0.6, -9.0)], [Vector3(-16.2, 0, -5.6), Vector3(-13.6, -0.6, -8.0)], [Vector3(-8.4, 0, -12.6), Vector3(4.0, 3.0, 2.0)],
	[Vector3(1.0, -0.1, -12.6), Vector3(6.0, 1.6, -22.0)], [Vector3(12.0, 0, -12.0), Vector3(19.8, 2.4, -15.0)], [Vector3(0.0, 0, 17.0), Vector3(0.0, 2.2, 4.0)],
]
const PASSO := 2.5

var p: Player
var livello: Node
var _dove := ""
var _n := 0
var _o := {}


func _ready() -> void:
	_run.call_deferred()


func _opz(nome: String, base: String) -> String:
	return _o.get(nome, base)


func _run() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	for a in args:
		if "=" in a:
			_o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_dove = args[0] if args.size() > 0 else "user://giro_sala"
	var quali := args[1].split(",") if args.size() > 1 and not "=" in args[1] else PackedStringArray(["luce", "buio"])
	DirAccess.make_dir_recursive_absolute(_dove)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(_opz("preset", "alto_smaa").trim_suffix("_smaa"))
	if _opz("preset", "alto_smaa").ends_with("_smaa"):
		Grafica.imposta("antialiasing", 2)
	Engine.set_meta(&"precarica_torre_spento", true)
	get_viewport().scaling_3d_scale = float(_opz("scala", "1"))
	RenderingServer.render_loop_enabled = false
	livello = (load("res://scenes/sala_principale.tscn") as PackedScene).instantiate()
	for via: NodePath in [^"Interni", ^"Risalita"]:
		var n := livello.get_node_or_null(via)
		if n:
			n.get_parent().remove_child(n)
			n.free()
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	await _passano(20)
	get_tree().paused = false
	if livello.get_node_or_null(^"SalaDiPrima") == null:
		# (la 0.6.1 giocata: a nord della vasca la camera restava con l'aria degli interni, da cui si arriva; qui gli interni non ci sono)
		var tecnici := livello.find_child("LuciTecnici", true, false)
		if tecnici:
			tecnici.set(&"_cam_env_prima", load("res://addons/grafica/interni/ambiente_interni.tres"))
	p = GameState.player
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	for t in livello.find_children("*", "Tempesta", true, false):
		(t as Tempesta).automatica = false
	p.stand_eye_height = 1.7
	p.set_physics_process(false)
	var lamp := livello.get_node_or_null(^"Vasca/Sfarfallio")
	if "luce" in quali:
		await _cammina("luce", LUCE, func(i: int) -> void:
			if i == 1 and lamp:
				lamp.call(&"turn_on"))
	if "buio" in quali:
		# il blackout com'è nel gioco: chi gioca è di sotto, il lampo, poi il buio
		_metti(Vector3(1.0, -9.0, 32.0), Vector3(1.0, -8.0, 40.0))
		await _passano(30)
		GameState.imposta_luci(GameState.Luci.FLASH)
		await _passano(60)
		GameState.imposta_luci(GameState.Luci.BLACKOUT)
		await _passano(240)
		var campana := livello.get_node_or_null(^"Gioco/Campana")
		if campana and _opz("respiro", "si") == "no":
			campana.call(&"comanda", &"fuori")
		if _opz("ambiente", "1") != "1":
			p.get_world_3d().environment.ambient_light_energy *= float(_opz("ambiente", "1"))
		await _cammina("buio", BUIO)
	if "punti" in quali:
		await _punti()
	print("GIRO: %d scatti in %s" % [_n, _dove])
	get_tree().quit()


## (punti viste="x,y,z,mx,my,mz;…": la piscina com'è superata la vasca, da dove si vuole, coi piedi in x,y,z; con la luna aperta e, con
## lancia=1, la lancia in mano)
func _punti() -> void:
	const DUE_ETA := "res://scripts/game/sala_di_prima.gd"
	if ResourceLoader.exists(DUE_ETA):
		(load(DUE_ETA) as GDScript).call(&"vai_subito", 1)
		livello.find_child("RegiaDellaSala", true, false).call(&"spegni_subito")
	if _opz("lancia", "0") == "1":
		p.water_pack.set_equipped(true, false)
	var luna := livello.find_child("luce_luna", true, false) as Light3D
	for r in _opz("viste", "").split(";", false):
		var c := r.split_floats(",")
		_metti(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
		await _passano(30)
		for i in 800:
			if luna.light_energy > 1.15 or livello.get_node_or_null(^"SalaDiPrima") == null:
				break
			await get_tree().process_frame
		await _scatta("punti")
		print("  luna %.2f" % luna.light_energy)


func _metti(dove: Vector3, mira: Vector3) -> void:
	var d := mira - (dove + Vector3.UP * p.stand_eye_height)
	p.teleport(dove, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


func _cammina(nome: String, strada: Array, a_ogni := Callable()) -> void:
	if _opz("salta", "0") == "1":
		for c: Array in strada:
			if _n + 1 >= int(_opz("da", "0")) and _n + 1 <= int(_opz("a", "999")):
				_metti(c[0], c[1])
				await _passano(20)
			await _scatta(nome)
		return
	var passo := float(_opz("passo", str(PASSO)))
	_metti(strada[0][0], strada[0][1])
	await _passano(60)
	await _scatta(nome)
	for i in range(1, strada.size()):
		if a_ogni.is_valid():
			a_ogni.call(i)
		var da: Vector3 = strada[i - 1][0]
		var a: Vector3 = strada[i][0]
		var tratti := maxi(1, roundi(da.distance_to(a) / passo))
		for k in range(1, tratti + 1):
			# (a passo d'uomo: 2,2 m al secondo, e lo sguardo gira intanto)
			var quanti := maxi(1, roundi(da.distance_to(a) / tratti / 2.2 * 60.0))
			for f in quanti:
				var q := (k - 1 + (f + 1.0) / quanti) / tratti
				_metti(da.lerp(a, q), (strada[i - 1][1] as Vector3).lerp(strada[i][1], smoothstep(0.0, 1.0, q)))
				await get_tree().process_frame
			await _scatta(nome)


func _scatta(nome: String) -> void:
	_n += 1
	if _n < int(_opz("da", "0")) or _n > int(_opz("a", "999")):
		return
	# a gioco fermo: le lampade che tremano farebbero rifare il rimbalzo a ogni fotogramma (due minuti l'uno, senza scheda video)
	Engine.time_scale = 0.0
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	var file := "%s_%02d.jpg" % [nome, _n]
	await _disegna(file)
	for v in _opz("varianti", "").split(",", false):
		var indietro := _prova(v)
		await _disegna("%s_%02d_%s.jpg" % [nome, _n, v])
		indietro.call()
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	var chi := livello.get_node_or_null(^"SalaDiPrima")
	print("%s a %s, %.0f s, %s%s" % [file, p.global_position.snapped(Vector3.ONE * 0.1), Time.get_ticks_msec() / 1000.0,
			String(chi.call(&"racconta")) + _tubi() if chi else "0.6.1",
			_peso()])


func _disegna(file: String) -> void:
	for i in int(_opz("disegni", "14")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_dove.path_join(file), 0.92)


## (varianti=…: lo stesso scatto cambiando una cosa. colmo: il respiro della cupola al massimo; luna0.25: quanta luna fra un respiro e
## l'altro; senza_rosa, senza_basse, senza_uscite, senza_luna: senza quelle lampade.) Torna come si rimette tutto.
func _prova(v: String) -> Callable:
	var campana := livello.get_node_or_null(^"Gioco/Campana")
	if v == "colmo":
		campana.call(&"posa_respiro", 1.8)
		return func() -> void:
			campana.call(&"_scrivi", 0.0, 0.0, 0.0)
			campana.call(&"_luna_rosa", 0.0)
	if v == "ombra":      # (lo scivolo rosso fa ombra anche prima del blackout)
		var rosso := livello.find_child("sala_vena_rossa", true, false) as MeshInstance3D
		var strati := rosso.layers
		rosso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Strati.metti(rosso, strati | 1 << 5)      # (OmbreFerme.STRATO_LUNA)
		return func() -> void:
			rosso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Strati.metti(rosso, strati)
	if v.begins_with("luna"):
		var prima: float = campana.get(&"luna_al_buio")
		campana.set(&"luna_al_buio", float(v.trim_prefix("luna")))
		campana.call(&"_luna_rosa", 0.0)
		return func() -> void:
			campana.set(&"luna_al_buio", prima)
			campana.call(&"_luna_rosa", 0.0)
	var spente := livello.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree() and _e_di(l, v))
	for l: Light3D in spente:
		l.hide()
	return func() -> void:
		for l: Light3D in spente:
			l.show()


func _e_di(l: Light3D, quali: String) -> bool:
	match quali:
		"senza_rosa":
			return l.light_color.h > 0.72 and l.light_color.h < 0.97 and l.light_color.s > 0.3
		"senza_basse":
			return String(l.name).begins_with("RossaBassa")
		"senza_uscite":
			return String(l.name).begins_with("luce_emergenza")
		"senza_luna":
			return l is DirectionalLight3D
	return false


## Quanto costa questa vista: disegni e triangoli, quelli delle ombre rifatte in questo fotogramma, le lampade con l'ombra in vista, la memoria.
func _peso() -> String:
	var v := get_viewport().get_viewport_rid()
	var n: Array = []
	for tipo in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		n.append(RenderingServer.viewport_get_render_info(v, tipo, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		n.append(RenderingServer.viewport_get_render_info(v, tipo, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
	var piani := get_viewport().get_camera_3d().get_frustum()
	var lampade := [0, 0]
	for l: Light3D in livello.find_children("*", "Light3D", true, false):
		if not (l is OmniLight3D or l is SpotLight3D) or not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		var raggio := (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		if piani.all(func(q: Plane) -> bool: return q.distance_to(l.global_position) < raggio):
			lampade[0] += 1
			lampade[1] += int(l.shadow_enabled)
	return " · %d disegni, %d mila triangoli · ombre rifatte: %d disegni, %d mila · %d lampade in vista, %d con l'ombra · memoria video %d MB" \
			% (n + lampade + [int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20])


## Quante lampade di troppo devono ancora morire.
func _tubi() -> String:
	var r := livello.find_child("RegiaDellaSala", true, false)
	return " · %d lampade da spegnere" % (r.get(&"_da_spegnere") as Array).size() if r and r.get(&"_da_spegnere") is Array else ""


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame
