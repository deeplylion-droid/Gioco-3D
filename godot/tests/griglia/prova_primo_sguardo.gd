extends Node
## Il primo istante in cui lei compare a un oblò: l'occhio deve guardare avanti già dal primo fotogramma (25 dicembre: per 0,35 s il
## bulbo era girato di 180° e si vedeva la testa vuota). Si misura l'angolo fra lo sguardo e il giocatore, fotogramma per fotogramma,
## creata al momento e preparata prima. La controprova rimette la sfumata di prima.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	var w := Node3D.new()
	get_tree().root.add_child(w)
	get_tree().current_scene = w
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	w.add_child(p)
	GameState.player = p
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.global_position = Vector3(0.4, 0, 2.5)
	var ko := 0
	for vecchia in [false, true]:
		for prima in [false, true]:
			for posa in ["schiacciata", "sbircia", "capovolta"]:
				var o := LeiOblo.new()
				w.add_child(o)
				var vetro := Vector3(0, 1.6, 0)
				if prima:
					o.prepara(vetro, Vector3.BACK, posa)
					if vecchia:
						o.lei._occhio.duration = 0.35
					await _f(60)
				o.mostra(vetro, Vector3.BACK, posa)
				if vecchia and not prima:
					o.lei._occhio.duration = 0.35
				if o.lei._occhio == null:
					print("  (niente occhio per %s)" % posa)
					continue
				var angoli := []
				for i in 40:
					await get_tree().process_frame
					# (la posa com'è disegnata: l'osso dopo tutti i modificatori, preso da skeleton_updated)
					var sguardo: Vector3 = o.lei._dir_occhio
					angoli.append(rad_to_deg(sguardo.angle_to(p.camera.global_position - o.lei._pos_occhio)))
				var peggio: float = angoli.slice(1).max()
				var si := peggio < 75.0
				if not vecchia and not si:
					ko += 1
				print("  %s %s, %s, %s: peggiore %.0f°, ai fotogrammi 1 2 3 5 10 20 40: %s" % ["ok     " if si else "NO     ",
						"[di prima]" if vecchia else "[adesso]", "preparata" if prima else "creata lì", posa, peggio,
						[1, 2, 3, 5, 10, 20, 39].map(func(k): return roundi(angoli[k]))])
				o.queue_free()
				await _f(3)
	print("RISULTATO: %d falliti" % ko)
	get_tree().quit(1 if ko > 0 else 0)


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
