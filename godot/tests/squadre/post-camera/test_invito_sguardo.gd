extends Node
## L'invito a guardare: gira piano chi non sta guardando altrove, smette appena si tocca il mouse, non strattona mai.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/post-camera/test_invito_sguardo.gd

var _ok := 0
var _no := 0
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Grafica.salva_su_disco = false
	var c := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(40, 1, 40)
	cs.shape = b
	cs.position.y = -0.5
	c.add_child(cs)
	add_child(c)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	for i in 20:
		await get_tree().physics_frame
	var e := await _prova(&"p1", 40.0, false)
	_controlla(e["esito"] == "si" and e["svelta"] <= InvitoSguardo.SVELTA + 0.5 and e["prima"] >= 0.3,
			"chi non guarda altrove viene invitato piano (%.0f gradi al secondo al massimo, comincia dopo %.1f s)" % [e["svelta"], e["prima"]])
	e = await _prova(&"p2", 40.0, true)
	_controlla(e["esito"] == "no" and e["dopo"] < 0.01, "appena muove il mouse l'invito smette e non ci riprova")
	e = await _prova(&"p3", 120.0, false)
	_controlla(e["esito"] == "" and e["svelta"] < 0.01, "alle spalle non strattona")
	e = await _prova(&"p1", 40.0, false)
	_controlla(e["esito"] == "" and e["svelta"] < 0.01, "una volta per partita")
	p.head_bob_enabled = false
	e = await _prova(&"p4", 40.0, false)
	_controlla(e["svelta"] < 0.01, "con l'oscillazione spenta non muove niente")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	p.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if _no == 0 else 1)


func _prova(id: StringName, gradi: float, tocca: bool) -> Dictionary:
	p.teleport(Vector3.ZERO, 0.0, 0.0)
	var a := deg_to_rad(gradi)
	var inv := InvitoSguardo.crea(id, AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4)), null, p.get_eye_position() + Vector3(-sin(a), 0.0, -cos(a)) * 8.0)
	var r := {"esito": "", "svelta": 0.0, "prima": -1.0, "dopo": 0.0}
	inv.accettato.connect(func(): r["esito"] = "si")
	inv.rifiutato.connect(func(): r["esito"] = "no")
	add_child(inv)
	var prima := p.yaw
	var toccato := false
	for i in 260:
		await get_tree().process_frame
		var v := absf(rad_to_deg(wrapf(p.yaw - prima, -PI, PI))) * 60.0
		if v > 0.05 and r["prima"] < 0.0:
			r["prima"] = i / 60.0
		if toccato:
			r["dopo"] = maxf(r["dopo"], v)
		else:
			r["svelta"] = maxf(r["svelta"], v)
		if tocca and not toccato and v > 5.0:
			p.set_look(p.yaw - 0.02, p.pitch)
			toccato = true
			await get_tree().process_frame
			await get_tree().process_frame
		prima = p.yaw
	if is_instance_valid(inv):
		inv.queue_free()
	await get_tree().process_frame
	return r


func _controlla(vero: bool, testo: String) -> void:
	if vero:
		_ok += 1
	else:
		_no += 1
	print(("  ok   " if vero else "  NO   ") + testo)
