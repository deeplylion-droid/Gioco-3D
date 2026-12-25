extends Node
## Il primo minuto col cronometro: dalla mano con la foto nera al primo passo non più di 35 s, e mai più di 4 s in cui
## non si muove e non suona niente. Aprendo gli occhi, il televisore che si spegne occupa almeno un quinto della larghezza (16:9).
## «Si muove» = la camera, le palpebre o lo squalo; «suona» = un suono che parte.

const TETTO := 35.0
const FERMO := 4.0

var _suonato := -1.0
var _t := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var guai := 0
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	RisveglioSqualo.forza_nei_test = true
	RisveglioSqualo.prologo_nei_test = true
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await get_tree().scene_changed
	var r := get_tree().current_scene.get_node(^"Gioco/RisveglioSqualo") as RisveglioSqualo
	Audio.suono_partito.connect(func(_n, _d): _suonato = _t)
	for i in 300:
		await get_tree().process_frame
		if i > 20 and GameState.player and is_instance_valid(GameState.player):
			break
	get_tree().current_scene.call(&"fai_risveglio", GameState.player, true)
	var aspetto := 0
	while not r.in_prologo() and aspetto < 1200:
		await get_tree().process_frame
		aspetto += 1
	if not r.in_prologo():
		printerr("ERRORE il prologo della foto nera non parte")
		get_tree().quit(1)
		return
	var p := GameState.player
	var cam := p.camera
	var prima := cam.global_transform
	var vivo := 0.0
	var peggio := 0.0
	var peggio_a := 0.0
	var tratti := PackedStringArray()
	var tele := 0.0
	var scatto := [false]
	Audio.suono_partito.connect(func(n, _d): scatto[0] = scatto[0] or n == &"televisore_spegne")
	while _t < 60.0 and not (p.input_enabled and not r.in_corso()):
		await get_tree().process_frame
		var delta := get_process_delta_time()
		_t += delta
		var ora := cam.global_transform
		if r._prologo is SpegnimentoTele and r._prologo.t > 0.35 and r._prologo.t < SpegnimentoTele.SCHIACCIA.x:
			var s := (get_tree().get_first_node_in_group(&"televisore_trascinato") as TelevisoreTrascinato).schermo_mondo()
			var a := cam.to_local(s.origin - s.basis.x)
			var b := cam.to_local(s.origin + s.basis.x)
			tele = absf(b.x / -b.z - a.x / -a.z) / (2.0 * tan(deg_to_rad(cam.fov * 0.5)) * 16.0 / 9.0)
		var gira := rad_to_deg(prima.basis.get_rotation_quaternion().angle_to(ora.basis.get_rotation_quaternion()))
		var mosso := ora.origin.distance_to(prima.origin) > 0.0004 or gira > 0.03
		prima = ora
		if mosso or _suonato >= _t - delta * 1.5 or (r.squalo and r.squalo.visible and not r.in_prologo()):
			if _t - vivo > 1.0:
				tratti.append("%.1f-%.1f" % [vivo, _t])
			vivo = _t
		if _t - vivo > peggio:
			peggio = _t - vivo
			peggio_a = _t
	print("dalla foto nera ai comandi: %.1f s; il tratto fermo più lungo %.1f s (finisce a %.1f); tratti oltre 1 s: %s" % [_t, peggio, peggio_a, ", ".join(tratti)])
	print("lo schermo del televisore: %.0f%% della larghezza" % (tele * 100.0))
	guai += _se(tele < 0.2, "il televisore che si spegne è largo il %.0f%% dello schermo: ne serve almeno il 20" % (tele * 100.0))
	guai += _se(not scatto[0], "il televisore si spegne senza suono")
	guai += _se(_t > TETTO, "il primo passo arriva dopo %.1f s: il tetto è %.0f" % [_t, TETTO])
	guai += _se(peggio > FERMO, "per %.1f s non si muove e non suona niente (fino a %.1f)" % [peggio, peggio_a])
	# e i comandi ci sono davvero: si preme avanti e si cammina
	var da := p.global_position
	Input.action_press("move_forward")
	for i in 40:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	guai += _se(p.global_position.distance_to(da) < 0.4, "a scena finita il primo passo non parte (%.2f m)" % p.global_position.distance_to(da))
	print("test_primo_minuto: %s" % ("OK" if guai == 0 else "%d guai" % guai))
	get_tree().quit(1 if guai else 0)


func _se(male: bool, che: String) -> int:
	if male:
		printerr("ERRORE ", che)
	return 1 if male else 0
