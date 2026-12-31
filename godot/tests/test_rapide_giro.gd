extends Node
## Il giro delle rapide, dall'inizio della notte alla porta del pianerottolo T, col giocatore vero che non fa niente:
## - da tre partenze diverse (nel gommone, a metà gola, fermo in un angolo) finisce sempre seduto, e nessuno muore;
## - la testa non gira mai a più di 55 gradi al secondo nel gorgo (nausea) e la camera non si gira da sola: gira il gommone;
## - lei resta immersa almeno fino al petto e le sue mani non vengono mai a meno di 35 cm dagli occhi;
## - le mani arrivano davvero sulle cinture; in cima si slaccia con due clic e si cammina fino alla porta.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_rapide_giro.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	for da: Vector3 in [Vector3(17.4, -2.4, 25.2), Vector3(31.0, -1.7, 24.2), Vector3(22.4, -2.5, 27.6)]:
		await _giro(da, da.x < 18.0)
	print("TEST rapide giro: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


func _giro(da: Vector3, tutto: bool, ridotto := false) -> void:
	print("da ", da)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.set_physics_process(false)
	var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	await z.pronta
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.set_physics_process(true)
	z.progresso = 6
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	p.teleport(z.to_global(da))
	for i in 20:
		await get_tree().physics_frame
	z.giro.comincia()
	# (prima della caduta c'è il momento troppo bello: il conto parte da quando il sole cade)
	while z.giro.fase == GiroRapide.Fase.BELLO:
		await get_tree().physics_frame
	var t := 0.0
	var seduto := -1.0
	var gira := 0.0
	var prima := 0.0
	var mani := INF
	var occhio := -INF
	var presa_l := INF
	var presa_r := INF
	var salto := 0.0
	var giu := 0.0
	var quando := 0.0
	var storto := 0.0
	var storto_a := 0.0
	var storti := 0
	var polso := 0.0
	var polso_a := ""
	var entra := INF
	var dritte := 9.0
	var entra_a := ""
	var dov_era := Vector3.INF
	while t < 60.0 and (z.giro.fase != GiroRapide.Fase.NASTRO or z.giro.t < GiroRapide.SU + 0.2):
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if seduto < 0.0 and z.giro.seduto:
			seduto = t
		if z.giro.fase == GiroRapide.Fase.GIRO:
			var g := z.giro.gommone.position
			if dov_era != Vector3.INF and z.giro.t > 0.2:
				salto = maxf(salto, g.distance_to(dov_era))
				if (dov_era.y - g.y) * 60.0 > giu:
					giu = (dov_era.y - g.y) * 60.0
					quando = z.giro.t
			dov_era = g
			if not tutto and z.giro.t > 1.0:
				break
			if z.lei.modello.visible and z.giro.t > 1.3 and z.giro.t < GiroRapide.SPINTA + 3.0:
				var m := z.lei.modello
				var oc := rad_to_deg(m.get_eye_direction().angle_to(m.global_basis.z))
				if oc > storto:
					storto = oc
					storto_a = z.giro.t
				if oc > 32.0:
					storti += 1
			if z.giro.t > GiroRapide.TOCCA + 0.1 and z.giro.t < GiroRapide.SPINTA + 0.3:
				for l2: StringName in [&"R", &"L"]:
					if z.lei.braccia.peso[l2] > 0.95 and z.lei.braccia.piegato[l2] > polso:
						polso = z.lei.braccia.piegato[l2]
						polso_a = "%s a %.2f s" % [l2, z.giro.t]
					if z.lei.braccia.peso[l2] > 0.95:
						# quanto l'avambraccio (raggio 3 cm) entra nel tubolare di sopra (cerchio di raggio 1,15 a quota 0,58; tubo 0,28)
						var av: Array = z.lei.braccia.avambracci[l2]
						# (ogni gomito dalla parte della sua spalla: la destra di lei, di fronte, è verso +x)
						dritte = minf(dritte, z.giro.gommone.to_local(av[0]).x * (1.0 if l2 == &"R" else -1.0))
						for h in 13:
							var w: Vector3 = z.giro.gommone.to_local((av[0] as Vector3).lerp(av[1], h / 12.0))
							var fuori_di := Vector2(Vector2(w.x, w.z).length() - 1.15, w.y - 0.58).length() - 0.31
							if fuori_di < entra:
								entra = fuori_di
								entra_a = "%s a %.2f s, tratto %d, %s" % [l2, z.giro.t, h, w.snapped(Vector3.ONE * 0.01)]
			if z.giro.t > 4.7 and z.giro.t < GiroRapide.TOCCA:
				gira = maxf(gira, absf(wrapf(p.yaw - prima, -PI, PI)) * 60.0)
			if z.giro.t > 4.0 and z.giro.t < GiroRapide.SPINTA + 1.0:
				prima = p.yaw
				await get_tree().process_frame
				var sk := z.lei.braccia.get_skeleton()
				for l in ["R", "L"]:
					if z.lei.braccia.peso[StringName(l)] < 0.5:
						continue
					var m: Vector3 = z.lei.braccia.dove[StringName(l)]
					mani = minf(mani, m.distance_to(p.global_position + Vector3.UP * 1.6))
				var petto := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("petto")).origin
				occhio = maxf(occhio, z.to_local(petto).y)
				var q := z.giro.t - GiroRapide.TOCCA
				var pl := z.lei.braccia.dove[&"L"] as Vector3
				var pr := z.lei.braccia.dove[&"R"] as Vector3
				if absf(q - 3.05) < 0.02:
					# (sulla fibbia ci vanno le punte: il palmo sta a una mano di distanza)
					presa_l = (z.lei.braccia.punte[&"R"] as Vector3).distance_to(z.giro.gommone.global_transform * z.giro.fibbia(q))
					presa_r = (z.lei.braccia.punte[&"L"] as Vector3).distance_to(z.giro.gommone.global_transform * z.giro.fibbia2(q))
			if z.giro.t <= 4.0:
				prima = p.yaw
	check(seduto > 0.0 and seduto < 11.0, "seduto dopo %.1f s dalla caduta del sole" % seduto)
	check(not GameState.is_dying, "nessuno muore")
	if tutto:
		check(rad_to_deg(gira) < (24.0 if ridotto else 58.0) and rad_to_deg(gira) > (4.0 if ridotto else 30.0), "nel gorgo la vista gira al piu' a %.0f gradi al secondo, e gira" % rad_to_deg(gira))
		check(storti == 0 and storto > 1.0, "il suo occhio non esce mai dal viso (al piu' %.0f gradi, a %.1f s)" % [storto, storto_a])
		check(polso < 45.0 and polso > 5.0, "i polsi non si piegano mai oltre i 45 gradi (al piu' %.0f, %s)" % [polso, polso_a])
		check(dritte > 0.05, "le braccia non si incrociano (gomito a %.2f m dalla sua parte)" % dritte)
		check(entra > -0.03, "gli avambracci passano sopra la gomma (%.0f cm, %s)" % [entra * 100.0, entra_a])
		check(salto < 0.20 and (giu < 2.2 or not ridotto), "il gommone non fa scatti (al piu' %.2f m a fotogramma, scende a %.1f m/s, a %.1f s; scivolo %.1f m)" % [salto, giu, quando, z.giro._scivolo])
		check(mani > 0.35, "le sue mani restano a %.2f m dagli occhi" % mani)
		check(occhio < -1.9, "il petto resta al pelo (quota %.2f, il pelo a -2,6)" % occhio)
		check(presa_l < 0.08 and presa_r < 0.08, "al clic le punte delle dita sono sulle fibbie (%.2f e %.2f m)" % [presa_l, presa_r])
		check(z.giro._slacci.enabled, "in cima si puo' slacciare")
		check(LanciaRiposta.via(p), "seduti sul gommone la lancia non sta in mezzo")
		p.look_at_point(z.giro._slacci.global_position)
		for i in 12:
			await get_tree().physics_frame
		check(p.interactor.current == z.giro._slacci, "guardando in grembo c'è «Slaccia» (lo sguardo sta a %.0f gradi)" % rad_to_deg(p.pitch))
		p.set_look(p.yaw, -0.45)
		for i in 12:
			await get_tree().physics_frame
		check(p.interactor.current == z.giro._slacci, "e basta abbassare un poco gli occhi (%.0f gradi)" % rad_to_deg(p.pitch))
		z.giro.slaccia()
		check(z.giro.seduto, "un clic non basta")
		z.giro.slaccia()
		check(not z.giro.seduto and p.is_physics_processing(), "due clic: libero")
		for i in 30:
			await get_tree().physics_frame
		check(p.is_on_floor(), "in piedi sulla terrazza (%s)" % z.piedi().snapped(Vector3.ONE * 0.1))
		check(p.water_pack.view_model.visible, "con la lancia in mano")
		for q: Vector3 in [Vector3(4.0, 3.6, -7.2), Vector3(0.9, 3.6, -7.08)]:
			var s := 0.0
			while s < 6.0 and Vector2(z.piedi().x - q.x, z.piedi().z - q.z).length() > 0.4:
				var d := q - z.piedi()
				d.y = 0
				p.look_at_point(p.get_eye_position() + d.normalized() * 4.0)
				Input.action_press(&"move_forward")
				await get_tree().physics_frame
				s += 1.0 / 60.0
			Input.action_release(&"move_forward")
			check(s < 6.0, "cammina fino a %s" % q)
		check(z.sole.quota > -3.4, "qualcuno tira su il sole")
	r.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
