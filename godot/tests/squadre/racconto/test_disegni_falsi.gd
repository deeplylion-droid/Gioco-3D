extends Node
## I disegni falsi: il vero bagnato resta uguale, il falso cola, quello sopra si scolla; chi sbaglia trova il foglio cambiato, mai sotto
## gli occhi; lo stato si salva. Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_disegni_falsi.gd

var _male := 0


func _ok(c: bool, cosa: String) -> void:
	if not c:
		_male += 1
		printerr("NO  ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _p(f: FoglioBagnabile, nome: StringName) -> float:
	var v: Variant = f._mat.get_shader_parameter(nome)
	return 0.0 if v == null else float(v)


func _run() -> void:
	var d := DisegniFalsi.new()
	add_child(d)
	for n in 4:
		d.incrocio(n + 1, Transform3D(Basis(), Vector3(n * 4, 1.2, 0)), Transform3D(Basis(), Vector3(n * 4 + (0 if n == 2 else 1), 1.2, 0)))
	for n: int in d.incroci:
		var i: Dictionary = d.incroci[n]
		for f: FoglioBagnabile in [i.vero, i.falso]:
			for k in 20:
				f._hb.receive_water(0.1, f.global_position, Vector3.FORWARD)
	await get_tree().create_timer(2.6).timeout
	var j3: FoglioBagnabile = d.incroci[3].falso
	_ok(_p(j3, &"stacco") > 0.99 and float(j3._mezzo.get_shader_parameter(&"stacco") if j3._mezzo.get_shader_parameter(&"stacco") != null else 0.0) < 0.01, "J3: prima si vede la prova venuta male")
	await get_tree().create_timer(3.6).timeout
	_ok(float(j3._mezzo.get_shader_parameter(&"stacco")) > 0.99, "J3: poi cade da sola, e sotto c'è il vero")
	_ok(_p(d.incroci[1].vero, &"cola") == 0.0 and not d.incroci[1].vero.fatto, "J1: il vero non cola")
	_ok(_p(d.incroci[1].falso, &"cola") > 0.99, "J1: il falso cola")
	_ok(_p(d.incroci[2].falso, &"cola") > 0.99 and _p(d.incroci[2].vero, &"cola") == 0.0, "J2")
	_ok(_p(d.incroci[3].falso, &"stacco") > 0.99 and _p(d.incroci[3].falso, &"cola") == 0.0, "J3: si scolla")
	_ok(_p(d.incroci[4].falso, &"cola") == 0.0 and _p(d.incroci[4].vero, &"cola") == 0.0, "J4: l'acqua non dice niente")
	# un colpetto non basta
	var e := FoglioBagnabile.new()
	e.disegno = &"j2_falso"
	e.falso = true
	add_child(e)
	e._hb.receive_water(0.5, Vector3.ZERO, Vector3.FORWARD)
	_ok(not e.fatto, "mezzo litro non basta")
	# tornare senza essersi sbagliati non cambia niente; sbagliandosi, J1 sparisce e gli altri cambiano
	d.tornato(1)
	_ok(not d.incroci[1].falso.via, "senza sbagliare resta")
	d.entrato_sbagliato(1)
	d.tornato(1)
	_ok(d.incroci[1].falso.via and not d.incroci[1].falso._sopra.visible and not (d.incroci[1].falso.get_node("Nastro0") as Node3D).visible, "J1: non resta niente, nemmeno i nastri")
	for g in 2:
		d.entrato_sbagliato(4)
		d.tornato(4)
	_ok(d.incroci[4].falso._lei == 2, "J4: al secondo giro lei è più vicina")
	# il salvataggio
	var s: Dictionary = d.incroci[4].falso.save_state()
	var nuovo := FoglioBagnabile.new()
	nuovo.disegno = &"j4_falso"
	add_child(nuovo)
	nuovo.load_state(s)
	_ok(nuovo._lei == 2 and _p(nuovo, &"apparsa") == 1.0, "si riprende")
	e.load_state({"fatto": true, "via": false, "lei": 0})
	_ok(_p(e, &"cola") == 1.0, "il falso già colato resta colato")
	print("test_disegni_falsi: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)
