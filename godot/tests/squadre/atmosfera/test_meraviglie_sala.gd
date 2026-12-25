extends Node
## CI: {"nome": "Atmosfera nella sala vera: l'ombra sulla cupola e la grande onda partono quando devono, una volta sola"}
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/atmosfera/test_meraviglie_sala.gd

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 900:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	await _passi(60)
	var sala := get_tree().current_scene
	var p := GameState.player
	Nave.attiva = true
	Regista.attivo = true
	Regista.azzera()
	var viva := sala.find_child("SalaNave", true, false) as SalaNave
	check(viva != null and viva.onda != null, "la sala ha la sua parte di nave")
	if viva == null:
		_fine()
		return
	print("L'ombra sulla cupola")
	p.teleport(Vector3(0.0, 0.1, 15.5), 0.0, deg_to_rad(60.0))
	await _passi(200)
	check(viva._ombra == null, "fuori dalla piscina, guardando in alto: niente")
	p.teleport(Vector3(2.0, -1.0, -6.0), 0.0, 0.0)
	await _passi(200)
	check(viva._ombra == null, "in piscina guardando avanti: niente")
	p.set_look(0.0, deg_to_rad(60.0))
	var vista := false
	var seguita := false
	var bambola := viva._bambola()
	for i in 400:
		await get_tree().process_frame
		p.set_look(0.0, deg_to_rad(60.0))
		vista = vista or viva._ombra != null
		seguita = seguita or (bambola != null and bambola.has_meta(&"guarda_qui"))
	check(vista, "in piscina, fermo, guardando in alto: passa")
	check(seguita, "e la bambola ha il punto da seguire")
	check(viva._ombra == null and not (bambola and bambola.has_meta(&"guarda_qui")), "poi non c'è più, e la bambola torna libera")
	vista = false
	for i in 300:
		await get_tree().process_frame
		p.set_look(0.0, deg_to_rad(60.0))
		vista = vista or viva._ombra != null
	check(not vista, "una volta sola")
	print("La grande onda")
	var fasi: Array[StringName] = []
	Nave.onda.connect(func(f: StringName, _t: float): fasi.append(f))
	Regista.attivo = true
	Regista.azzera()
	p.teleport(Vector3(9.5, 0.1, -2.0), 0.0, 0.0)
	await _passi(30)
	Nave.entra_in_zona(viva.zona, true)
	check(fasi.is_empty(), "senza il portone non parte")
	for n in sala.find_children("*", "PortoneTorre", true, false):
		(n as PortoneTorre).aperto.emit()
	var verde: Array[float] = []
	for i in 60 * 22:
		await _passi(1)
		if viva.onda._verde.visible:
			verde.append(viva.onda._verde.global_position.x)
	check(verde.size() > 54 and verde.size() < 78, "il verde scivola per circa un secondo (%d fotogrammi)" % verde.size())
	check(verde.size() > 2 and absf(verde[0] - verde[-1]) > 26.0 and signf(verde[0]) != signf(verde[-1]), "da un lato all'altro della sala")
	check(not viva.onda._verde.visible, "e si spegne")
	check(fasi == [&"annuncio", &"vuoto", &"colpo", &"coda", &"fine"], "dal portone aperto: una sola, tutta (%s)" % [fasi])
	check(viva.onda.arrivata > 5.0, "la lama arriva (%.1f m)" % viva.onda.arrivata)
	check(not GameState.is_dying, "e non fa male a nessuno")
	_fine()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_no += 1
		print("  NO  ", cosa)
