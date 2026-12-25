extends Node
## «La sala d'attesa» dell'infermeria (SalaAttesa) e «La vetrata» delle pozze (VetrataPozze):
## 1. sei posti, cinque peluche e l'agnellino seduto; niente si muove mentre lo guardi;
## 2. un peluche buttato giù col getto torna seduto, con un cerotto in più, solo quando non lo vedi;
## 3. il colpo: presa la keycard, la prima volta che l'agnellino è nell'inquadratura manca la luce per meno di un secondo; poi la
##    sua sedia è vuota e gli altri guardano il giocatore; una volta sola, e resta così nei salvataggi;
## 4. la vetrata: 25 luci dei colori delle pozze; un colore tolto le spegne e porta via due neon; allo sbaglio tornano.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/infermeria/test_sala_attesa.gd

var _ok := 0
var _no := 0
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	print(("  ok  " if vero else "  NO  ") + cosa)
	if vero:
		_ok += 1
	else:
		_no += 1


func _secondi(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	get_tree().change_scene_to_file("res://tests/scene/infermeria_gioco_prova.tscn")
	for i in 10:
		await get_tree().process_frame
	var inf := get_tree().current_scene.get_node(^"Infermeria") as Node3D
	p = GameState.player
	var sa := inf.get_node(^"SalaAttesa") as SalaAttesa
	print("1. I pazienti")
	check(sa.pazienti.size() == 5 and sa.agnello != null and sa.agnello.visible, "cinque peluche e l'agnellino")
	var occhi := 0
	for q in sa.pazienti:
		if (q.nodo as Node3D).find_child("Occhio", true, false) and (q.nodo as Node3D).find_child("Cerotti", true, false):
			occhi += 1
	check(occhi == 5, "ognuno con un occhio solo e i cerotti")
	# (31 cm: la pancia del modello scende tanto sotto l'anca; più in basso entra nella seduta, controllo di posizionamento)
	var sedere := (sa.agnello.global_transform.affine_inverse() * sa._sk.global_transform * sa._sk.get_bone_global_pose(sa._sk.find_bone("Hips"))).origin.y + sa.agnello.position.y
	check(absf(sedere - SalaAttesa.SEDUTA - 0.315) < 0.01, "l'agnellino è seduto (anca a %.2f m)" % sedere)
	p.teleport(inf.to_global(Vector3(1.4, 0.02, -1.4)), 0.0, 0.0)
	p.look_at_point(inf.to_global(Vector3(-0.6, 0.5, 0.0)))
	await _secondi(0.5)
	var pose: Array = sa.pazienti.map(func(q): return (q.nodo as Node3D).transform)
	await _secondi(1.0)
	check(pose == sa.pazienti.map(func(q): return (q.nodo as Node3D).transform), "guardati, stanno fermi")
	print("   La strada della stanza: 90 cm liberi, alti 2 m")
	var spazio := inf.get_world_3d().direct_space_state
	var cil := CylinderShape3D.new()
	cil.radius = 0.45
	cil.height = 1.9
	var strada := [Vector3(1.6, 0, 2.6), Vector3(1.8, 0, 1.6), Vector3(0, 0, 0), Vector3(-2.2, 0, -2.4)]
	var tocca := {}
	for i in strada.size() - 1:
		var lungo: float = (strada[i] as Vector3).distance_to(strada[i + 1])
		for k in int(lungo / 0.05) + 1:
			var c := PhysicsShapeQueryParameters3D.new()
			c.shape = cil
			c.transform = Transform3D(Basis.IDENTITY, inf.to_global((strada[i] as Vector3).move_toward(strada[i + 1], k * 0.05)) + Vector3.UP * 1.03)
			c.exclude = [p.get_rid()]
			c.collision_mask = p.collision_mask
			for h in spazio.intersect_shape(c, 8):
				var corpo := h.collider as CollisionObject3D
				var f := corpo.shape_owner_get_owner(corpo.shape_find_owner(h.shape)) as Node3D
				tocca["%s %s" % [corpo.name, inf.to_local(f.global_position).snapped(Vector3.ONE * 0.01)]] = (strada[i] as Vector3).move_toward(strada[i + 1], k * 0.05).snapped(Vector3.ONE * 0.01)
	check(tocca.is_empty(), "niente a meno di 45 cm dalla linea di mezzo %s" % str(tocca))
	print("2. Un peluche buttato giù")
	var primo: Dictionary = sa.pazienti[0]
	var bers := (primo.nodo as Node3D).get_node(^"Bersaglio") as WaterHitbox
	for i in 10:
		bers.receive_water(0.05, bers.global_position, Vector3(0, 0, 1))
	await _secondi(1.0)
	check(primo.giu and (primo.nodo as Node3D).position.y < 0.2, "cade dalla sedia e resta giù finché lo guardi")
	p.look_at_point(inf.to_global(Vector3(3.2, 1.3, -1.05)))
	await _secondi(1.2)
	check(not primo.giu and (primo.nodo as Node3D).transform.is_equal_approx(primo.posa), "alla prossima occhiata è di nuovo seduto")
	check((primo.piu as MeshInstance3D).visible, "con i cerotti in più")
	print("3. Il colpo")
	check(not sa.partito, "l'agnellino è ancora lì")
	(inf.get_node(^"Interruttore") as WaterButton).powered = true
	inf.call(&"_su_keycard", p)
	await _secondi(1.0)
	check(not sa.partito and is_equal_approx(float(inf.get(&"corrente")), 1.0), "presa la keycard, finché non lo vedi non succede niente")
	p.look_at_point(sa.agnello.global_position + Vector3.UP * 0.8)
	await _secondi(0.35)
	check(float(inf.get(&"corrente")) < 0.05, "lo guardi: manca la luce")
	var acceso: float = sa._mat_agnello[0].emission_energy_multiplier
	check(sa.agnello.visible and acceso > 1.0, "e lui brilla (%.1f)" % acceso)
	await _secondi(1.0)
	check(is_equal_approx(float(inf.get(&"corrente")), 1.0) and sa.partito and not sa.agnello.visible, "torna la luce: la sua sedia è vuota")
	var girati := 0
	for q in sa.pazienti:
		var n := q.nodo as Node3D
		var v := p.global_position - n.global_position
		v.y = 0.0
		if n.global_basis.z.normalized().dot(v.normalized()) > 0.4 and float((q.occhio as ShaderMaterial).get_shader_parameter(&"segue")) > 0.9:
			girati += 1
	check(girati == 5, "gli altri cinque musi sono verso di te (%d)" % girati)
	var stato := sa.save_state()
	var altra := (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	altra.position = Vector3(60, 0, 0)
	add_child(altra)
	var sa2 := altra.get_node(^"SalaAttesa") as SalaAttesa
	sa2.load_state(stato)
	check(sa2.partito and not sa2.agnello.visible, "nel salvataggio resta così")
	altra.queue_free()

	print("4. La vetrata")
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	poz.position = Vector3(-60, 0, 0)
	add_child(poz)
	await _secondi(0.2)
	var e := poz.get_node(^"EnigmaPozze") as EnigmaPozze
	var v := poz.get_node(^"Vetrata") as VetrataPozze
	var tinte := 0
	for i in 25:
		var c: Vector3 = VetrataPozze.LUCE[EnigmaPozze.colore_di(i % 5, i / 5)]
		var w := v.valori()[i]
		if Vector3(w.x, w.y, w.z).normalized().dot(c.normalized()) > 0.999:
			tinte += 1
	check(tinte == 25, "ogni pozza fa la luce del suo colore (%d su 25)" % tinte)
	check(v.neon.all(func(n): return (n as Neon).modalita != Neon.Modalita.SPENTO), "quattro neon accesi")
	for t: WaterTank in e.pozze_del_colore(WaterMix.TURCHESE):
		t.drain_time = 0.3
		t.fill = e.pieno - 0.03
	for i in 400:
		if WaterMix.TURCHESE in e.tolti:
			break
		await get_tree().physics_frame
	await _secondi(0.8)
	var buie := 0
	for i in 25:
		var w := v.valori()[i]
		if Vector3(w.x, w.y, w.z).length() < 0.02:
			buie += 1
	check(buie == 5, "tolto il turchese, cinque quadrati se ne vanno (%d)" % buie)
	check(v.neon.filter(func(n): return (n as Neon).modalita == Neon.Modalita.SPENTO).size() == 2, "e due neon muoiono")
	e.call(&"_fine_ricarica")
	await _secondi(1.0)
	check(v.neon.all(func(n): return (n as Neon).modalita != Neon.Modalita.SPENTO), "riempite di nuovo, i neon tornano")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
