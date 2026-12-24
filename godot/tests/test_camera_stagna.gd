extends Node
## La camera stagna (interfaccia, punto 10) con un disco finto da 1, 8 e 30 secondi: la porta si chiude solo quando sei
## dentro, l'acqua è la barra di caricamento, non finisce mai prima della zona, e il volantino si tiene.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_camera_stagna.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	get_tree().change_scene_to_file("res://tests/scene/prova_vuota.tscn")
	await _passi(4)
	var g := GameState.player
	if not is_instance_valid(g):
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		get_tree().current_scene.add_child(g)
		GameState.player = g
	for disco: float in [1.0, 8.0, 30.0]:
		print("Un disco da %.0f s" % disco)
		var c := (load("res://scenes/passaggi/camera_stagna.tscn") as PackedScene).instantiate() as CameraStagna
		c.position = Vector3(40, 0, 0)
		get_tree().current_scene.add_child(c)
		var stato := {"t": -1.0}
		c.chiusa.connect(func(): stato["t"] = 0.0)
		c.avanzamento = func(): return maxf(stato["t"], 0.0) / disco
		# sulla soglia non si chiude: deve starci dentro tutto
		g.teleport(c.to_global(Vector3(0, 0.02, 1.7)))
		await _passi(20)
		check(c.fase == CameraStagna.Fase.ATTESA, "sulla soglia la porta resta aperta")
		g.teleport(c.to_global(Vector3(0, CameraStagna.FONDO + 0.05, 0.4)))
		await _passi(10)
		check(c.fase == CameraStagna.Fase.CHIUDE, "dentro: si chiude")
		await _passi(60)
		check(c.fase == CameraStagna.Fase.CALA and stato["t"] >= 0.0, "chiusa: comincia a calare")
		check(g.is_on_floor() and c.to_local(g.global_position).y < -0.4, "in piedi sul fondo, con l'acqua alle ginocchia")
		var passi := 0
		var presto := false
		var minimo := INF
		while c.fase == CameraStagna.Fase.CALA and passi < 60 * 45:
			await get_tree().physics_frame
			stato["t"] += 1.0 / 60.0
			passi += 1
			presto = presto or c.acqua.level < CameraStagna.FERMA - 0.005 and stato["t"] < disco
			minimo = minf(minimo, c.acqua.level)
		var s := passi / 60.0
		check(c.fase == CameraStagna.Fase.ASCIUTTA and s >= CameraStagna.MINIMO - 0.2 and s >= disco - 0.2 and s < maxf(CameraStagna.MINIMO, disco) + 2.0,
				"asciutta in %.1f s" % s)
		check(not presto, "mai sotto i dieci centimetri prima che la zona sia pronta")
		check(c.acqua.level < CameraStagna.FONDO, "il ferro è nudo")
		# il volantino: un tocco non basta
		var v := c.get_node(^"Volantino") as Interactable
		check(v.enabled, "il volantino si può girare")
		g.teleport(c.to_global(Vector3(0, 0.02, -1.3)))
		await _passi(3)
		Input.action_press(&"interact")
		v.interact(g)
		await _passi(20)
		Input.action_release(&"interact")
		await _passi(30)
		check(c.fase == CameraStagna.Fase.ASCIUTTA, "un tocco non basta: torna indietro")
		Input.action_press(&"interact")
		v.interact(g)
		await _passi(65)
		Input.action_release(&"interact")
		check(c.fase == CameraStagna.Fase.APERTA, "tenuto, la porta si apre")
		c.queue_free()
		await _passi(2)
	var r := (load("res://scenes/passaggi/camera_stagna.tscn") as PackedScene).instantiate() as CameraStagna
	r.risale = true
	r.position = Vector3(40, 0, 0)
	get_tree().current_scene.add_child(r)
	g.teleport(r.to_global(Vector3(0, CameraStagna.FONDO + 0.05, 0.4)))
	var asciutto := false
	var tornata := false
	for i in 60 * 14:
		await get_tree().physics_frame
		if r.fase == CameraStagna.Fase.CALA and r.quanta_acqua() < 0.01:
			asciutto = true
			tornata = tornata or r.acqua.level > CameraStagna.FONDO + 0.12
	check(asciutto and tornata and r.fase == CameraStagna.Fase.ASCIUTTA, "in quella che risale, l'acqua torna su un palmo e poi se ne va")
	r.queue_free()
	var p := (load("res://scenes/passaggi/camera_stagna.tscn") as PackedScene).instantiate() as CameraStagna
	p.position = Vector3(40, 0, 0)
	get_tree().current_scene.add_child(p)
	p.gia_passata()
	await _passi(5)
	check(p.fase == CameraStagna.Fase.APERTA and p.acqua.level < CameraStagna.FONDO, "ripartendo da oltre è già asciutta e aperta")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
