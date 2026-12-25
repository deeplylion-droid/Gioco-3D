extends Node
## CI: {"nome": "La parete degli agnellini nel deposito vero: niente attraversa una testa, e il buco si apre sempre"}
## 1. nessun ripiano, montante o filo passa dentro un peluche, con la testa dritta e girata di lato fin dove arriva; 2. ognuno sta nella sua casella: le
## file non si compenetrano; 3. visto da vicino e lasciato solo, lui se ne va e il buco del muro è aperto anche per il giocatore (se no la partita si
## blocca); 4. ricaricando a buco aperto resta aperto e il suo posto è vuoto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/bambini_squalo/test_parete_deposito.gd

var _ok := 0
var _ko := 0


func check(c: bool, che: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", che)
	else:
		_ko += 1
		printerr("  FALLITO ", che)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var cam := Camera3D.new()
	scena.add_child(cam)
	var d := DepositoPremi.new()
	scena.add_child(d)
	cam.make_current()
	cam.look_at_from_position(Vector3(-32, -3, 21), Vector3(-20, -3, 21))
	await _frames(20)
	var sala := d.find_children("*", "SalaPremi", true, false)[0] as SalaPremi
	var w := sala.parete
	check(w.peluche.size() == w.colonne * w.file, "%d agnellini, %d per %d" % [w.peluche.size(), w.colonne, w.file])

	# la pelle di un peluche (dritto, e con la testa girata fino in fondo dalle due parti, come fa lo shader), nello spazio della parete
	var dati: Dictionary = w._dati
	var collo := Vector3(dati["collo"][0], dati["collo"][1], dati["collo"][2])
	var pose := []
	for m in 2:
		var arr := w._mm[m].mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var tre := []
		for giro: float in [0.0, deg_to_rad(w.giro_massimo), -deg_to_rad(w.giro_massimo)]:
			var g := Basis(Vector3.UP, giro)
			var out := PackedVector3Array()
			for i in range(0, v.size(), 3):
				out.append(v[i].lerp(collo + g * (v[i] - collo), col[i].r) * w.scala)
			tre.append(out)
		pose.append(tre)
	var legni := []
	for n: Node in sala.get_children():
		if n is MeshInstance3D and (n.name.begins_with("Ripiano") or n.name.begins_with("Montante") or n.name.begins_with("Filo")):
			legni.append([n.name, ((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()).grow(-0.002)])
	var dentro := {}
	var alto := 0.0
	var basso := INF
	var largo := 0.0
	for q: Array in w.peluche:
		var xf := w.global_transform * Transform3D(Basis(Vector3.UP, q[5]), q[0])
		var vicini := legni.filter(func(l: Array) -> bool: return (l[1] as AABB).intersects(w._scatola(q[0]).grow(0.05)))
		for k in 3:
			for p: Vector3 in pose[q[3]][k]:
				alto = maxf(alto, p.y)
				basso = minf(basso, p.y)
				if k == 0:
					largo = maxf(largo, absf(p.x))
				var a := xf * p
				for l: Array in vicini:
					if (l[1] as AABB).has_point(a):
						dentro[l[0]] = dentro.get(l[0], 0) + 1
	check(legni.size() > 10 and dentro.is_empty(), "nessuno dei %d legni passa dentro un agnellino %s" % [legni.size(), str(dentro)])
	check(alto < w.casella.y - w.ripiano, "sopra ogni testa resta aria (alti %.2f m, casella %.2f)" % [alto, w.casella.y - w.ripiano])
	# (non basta che tocchi un punto: prima li reggeva la coda, e il sedere stava a 13 cm da terra)
	var pelle: PackedVector3Array = pose[0][0]
	var a_terra := AABB()
	for p: Vector3 in pelle:
		if p.y < 0.012:
			a_terra = AABB(p, Vector3.ZERO) if a_terra == AABB() else a_terra.expand(p)
	check(absf(basso) < 0.006 and a_terra.size.x > 0.14 and a_terra.size.z > 0.12, "sono seduti sul ripiano col sedere (appoggio %.0f x %.0f cm, il punto più basso a %+.1f mm)" % [a_terra.size.x * 100.0, a_terra.size.z * 100.0, basso * 1000.0])
	check(is_equal_approx(w.bambino.position.y, w.posto(w.lui.x, w.lui.y).y - w._coda()), "e lui come loro")
	check(largo * 2.0 < w.casella.x + 0.02, "e non entrano in quello accanto (larghi %.2f m, casella %.2f)" % [largo * 2.0, w.casella.x])

	print("Se te ne vai")
	var testa := w.bambino.global_position + Vector3.UP * 0.6
	cam.look_at_from_position(testa + Vector3(3.0, 0.2, 0), testa)
	await _frames(10)
	cam.look_at_from_position(testa + Vector3(9.0, 0.2, 0), testa + Vector3(30, 0, 0))
	await _frames(100)
	check(sala.risolta and not w.bambino.visible, "se n'è andato")
	var spazio := scena.get_world_3d().direct_space_state
	var da := Vector3(-35.4, DepositoPremi.PIANO + 0.9, 26.0)
	check(spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3(-3.0, 0, 0))).is_empty(), "e dal buco si passa nel covo")
	var salvato := sala.save_state()

	print("Ricaricando")
	d.free()
	d = DepositoPremi.new()
	scena.add_child(d)
	await _frames(10)
	sala = d.find_children("*", "SalaPremi", true, false)[0] as SalaPremi
	sala.load_state(salvato)
	await _frames(5)
	check(sala.risolta and sala.parete.spento and sala.parete._sosia[3] == -1 and not sala.parete.bambino.visible, "il suo posto è vuoto")
	spazio = scena.get_world_3d().direct_space_state
	check(spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3(-3.0, 0, 0))).is_empty(), "e il buco è aperto")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
