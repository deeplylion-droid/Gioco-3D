extends Node
## L'àncora come pendolo, misurata: quanto accelera la punta (contro un pendolo vero della stessa ampiezza), se scatta, e se la marra
## entra nel terzo ramo. Chi scappa è mosso a mano (corsa, passo, soste, ritorni), con gli occhi sull'àncora o avanti; 12 fasi per caso.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/griglia/dondolo_ancora.gd

var sala: SalaSottomarino
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Audio.set_process(false)
	sala = SalaSottomarino.new()
	get_tree().root.add_child(sala)
	sala._coda = sala._passi()
	while not sala._coda.is_empty():
		var c: Callable = sala._coda.pop_front()
		if c.get_method() == &"_mare_fuori" or c.get_object() is MareFuori or c.get_object() is MareEntra:
			c.call()
	sala.costruita = true
	sala.attivo = true
	sala.set_process(false)
	var e := sala.entra
	e.set_process(false)
	MareEntra.ancora_c_e = true
	MareEntra.mare_entra = true
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	GameState.player = p
	await get_tree().process_frame
	_ramo(e)
	for caso: Array in [["corsa", 5.8, -1.0, 0.0], ["passo", 3.2, -1.0, 0.0], ["corsa, sosta 8 s a 488", 5.8, 488.0, 8.0], ["corsa, sosta 8 s a 500", 5.8, 500.0, 8.0], ["corsa, sosta 20 s a 507", 5.8, 507.0, 20.0],
			["corsa, torna indietro da 498 a 480", 5.8, -498.0, 0.0]]:
		for sguardo: String in ["all'ancora", "avanti"]:
			_caso(e, caso, sguardo)
	print("FINITO")
	OS.kill(OS.get_process_id())


func _caso(e: MareEntra, c: Array, sguardo: String) -> void:
	var a_max := 0.0
	var a_dove := 0.0
	var v_max := 0.0
	var scatto := 0.0
	var scatto_dove := 0.0
	var largo := 0.0
	var colpi := []
	for fase in 12:
		e.azzera(400.0)
		e._fi = TAU * fase / 12.0
		var s := 430.0
		var sosta: float = c[3]
		var indietro := false
		var x0 := NAN
		var v0 := NAN
		var a0 := NAN
		var dt := 1.0 / 60.0
		for k in 60 * 90:
			var v: float = c[1]
			if c[2] > 0.0 and s >= c[2] and sosta > 0.0:
				v = 0.0
				sosta -= dt
			if c[2] < 0.0 and c[2] < -2.0:
				if s >= -c[2] and k > 0 and not indietro and sosta >= 0.0:
					indietro = true
				if indietro:
					v = -c[1]
					if s <= 480.0:
						indietro = false
						sosta = -1.0
			s += v * dt
			sala._s_bersaglio = s
			sala._v_bersaglio = maxf(v, 0.0)
			p.global_position = sala.to_global(sala._al(sala.punto(s), sala.destra(s), Vector2(-4.7, sala.piano)))
			var occhi := p.global_position + Vector3.UP * 1.6
			p.camera.look_at_from_position(occhi, e._ancora.to_global(Vector3(0, -MareEntra.FUNE + 2.0, 0)) if sguardo != "avanti" else occhi + sala.global_basis * sala.direzione(s))
			e._process(dt)
			if e.fase != &"dondola":
				colpi.append(s)
				break
			var x := sin(e._ang) * MareEntra.FUNE
			largo = maxf(largo, x)
			if not is_nan(x0):
				var vv := (x - x0) / dt
				if not is_nan(v0):
					var a := (vv - v0) / dt
					# (solo dove la si può vedere: prima di 510 e non alle spalle di chi guarda avanti)
					if k > 60 and (sguardo != "avanti" or s < MareEntra.VETRO.y + 2.0):
						if absf(a) > 8.0 and OS.has_environment("DOVE") and fase == 0:
							print("   s %.1f t %.2f: x %.2f, v %.1f -> %.1f, avanti %s" % [s, k * dt, x, v0, vv, e._guarda_avanti(s)])
						if absf(a) > a_max:
							a_max = absf(a)
							a_dove = s
						v_max = maxf(v_max, absf(vv))
						if not is_nan(a0) and absf(a - a0) > scatto:
							scatto = absf(a - a0)
							scatto_dove = s
					a0 = a
				v0 = vv
			x0 = x
	colpi.sort()
	var w := TAU / MareEntra.PERIODO
	var vero := absf(e._punto().x + MareEntra.SPORGE - MareEntra.PERNO.x) * 1.05
	print("CASO %s, occhi %s: velocità massima %.1f m/s (pendolo vero %.1f), accelerazione %.1f a s %.0f (pendolo vero %.1f), salto d'accelerazione in un fotogramma %.1f a s %.0f, dalla parte del terzo ramo %.2f m, colpo con lui a s %s" % [c[0], sguardo, v_max, vero * w,
			a_max, a_dove, vero * w * w, scatto, scatto_dove, largo, "%.0f-%.0f (%d su 12)" % [colpi[0], colpi[-1], colpi.size()] if colpi else "MAI"])


## Quanto la marra si avvicina al terzo ramo, per ogni scostamento.
func _ramo(e: MareEntra) -> void:
	var mi := e._ancora.get_child(0) as MeshInstance3D
	var v := mi.mesh.get_faces()
	for x: float in [2.0, 3.0, 3.5, 4.0, 5.0]:
		e._ancora.rotation.z = asin(x / MareEntra.FUNE)
		var minimo := INF
		var dove := 0.0
		for i in range(0, v.size(), 5):
			if v[i].y > -MareEntra.FUNE + 6.0:
				continue
			var q := sala.to_local(mi.to_global(v[i]))
			for k in range(0, 470, 1):
				var c := sala.punto(k)
				if Vector2(c.x - q.x, c.z - q.z).length() > 12.0:
					continue
				var u := absf((Vector3(q.x, 0, q.z) - Vector3(c.x, 0, c.z)).dot(sala.destra(k)))
				if absf((Vector3(q.x, 0, q.z) - Vector3(c.x, 0, c.z)).dot(sala.direzione(k))) < 0.6 and u - sala.muro < minimo:
					minimo = u - sala.muro
					dove = k
		print("RAMO scostamento %.1f m: la marra a %.2f m dal muro del terzo ramo (s %.0f)" % [x, minimo, dove])
