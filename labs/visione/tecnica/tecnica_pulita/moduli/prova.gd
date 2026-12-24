extends Node3D
var ok := 0
var no := 0
func _c(nome: String, vero: bool) -> void:
	if vero: ok += 1
	else: no += 1
	print("  %s  %s" % ["ok" if vero else "NO", nome])
func _muro(p: Vector3, s: Vector3, nome := "muro") -> void:
	var b := StaticBody3D.new(); b.name = nome; add_child(b); b.position = p
	var cs := CollisionShape3D.new(); var m := BoxMesh.new(); m.size = s
	cs.shape = m.create_trimesh_shape(); b.add_child(cs)
	var mi := MeshInstance3D.new(); mi.mesh = m; b.add_child(mi)
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	# Nave: stessa funzione per tutti, ampiezza giusta, estremi con un ritmo credibile
	_c("angolo e' una funzione pura", Nave.angolo(12.5, 0.6).is_equal_approx(Nave.angolo(12.5, 0.6)))
	var massimo := 0.0; var estremi := 0; var prima := 0.0; var sale := false
	for i in 6000:
		var a: Vector2 = Nave.angolo(i * 0.1, 0.35); massimo = maxf(massimo, absf(a.x))
		if (a.x > prima) != sale and absf(a.x) > 0.25: estremi += 1
		sale = a.x > prima; prima = a.x
	print("  nave a 0,35: rollio massimo %.2f gradi, %.1f estremi al minuto" % [massimo, estremi / 10.0])
	_c("rollio sotto 1,2 gradi con tempesta 0,35", massimo < 1.2)
	# lampade: solo 2 muovono la luce
	var occhio := Vector3.ZERO; var mosse := 0
	for i in 6:
		var l := Node3D.new(); add_child(l); l.position = Vector3(i * 3.0, 2, 0); Nave.iscrivi_lampada(l)
	for l in Nave._lampade:
		if Nave.puo_muovere_la_luce(l, occhio, 2): mosse += 1
	_c("al preset alto solo 2 lampade su 6 muovono la luce", mosse == 2)
	# luce rosa
	var r := OmniLight3D.new(); r.omni_range = 4.0; r.light_energy = 2.0; add_child(r); r.position = Vector3(0, 1, 0); LuceRosa.registra(r)
	_c("vicino alla luce rosa ti si vede, lontano no", LuceRosa.quanta(Vector3(0, 1, 0.5)) > 0.6 and LuceRosa.quanta(Vector3(0, 1, 6)) == 0.0)
	var b := 0.0
	for i in 60: b = maxf(b, LuceRosa.battito(1.0 / 60.0))
	_c("il battito sale fino a 1", b > 0.9)
	# innesti
	var m := Innesti.monta(self, "sala", ["20_regista_punti"])
	_c("innesti montati in ordine e uno spento", m.size() == 2 and String(m[0].name).begins_with("05_acqua"))
	_c("una zona senza innesti non da' errori", Innesti.monta(self, "zona_che_non_esiste").is_empty())
	# occlusori dalle collisioni: parete con una porta aperta di 1,2 m; dietro 600 oggetti
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(3.0, 1.6, 6); cam.make_current()
	var stanza := Node3D.new()
	_muro(Vector3(0, -0.1, 0), Vector3(20, 0.2, 14)); _muro(Vector3(-5.3, 2, -6), Vector3(9.4, 4, 0.2)); _muro(Vector3(5.3, 2, -6), Vector3(9.4, 4, 0.2)); _muro(Vector3(0, 3.2, -6), Vector3(1.2, 1.6, 0.2))
	_muro(Vector3(0, 4.1, 0), Vector3(20, 0.2, 14))
	_muro(Vector3(9.9, 2, 0), Vector3(0.2, 4, 14)); _muro(Vector3(-9.9, 2, 0), Vector3(0.2, 4, 14))
	var folla := Node3D.new(); add_child(folla)
	for i in 600:
		var mi := MeshInstance3D.new(); mi.mesh = BoxMesh.new(); (mi.mesh as BoxMesh).size = Vector3.ONE * 0.4; folla.add_child(mi); mi.position = Vector3(randf_range(-9, 9), randf_range(0.3, 3.4), randf_range(-24, -7))
	for i in 10: await get_tree().process_frame
	var senza := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var oi := Occlusori.da_collisioni(self)
	for i in 14: await get_tree().process_frame
	var con := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	cam.position = Vector3(0, 1.6, -4.5)
	for i in 14: await get_tree().process_frame
	var porta := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	print("  occlusori da collisioni: %d triangoli; oggetti disegnati %d -> %d; davanti alla porta aperta %d" % [(oi.occluder as ArrayOccluder3D).indices.size() / 3, senza, con, porta])
	if DisplayServer.get_name() != "headless":
		_c("gli occlusori tolgono almeno due terzi degli oggetti dietro il muro", con < senza * 0.35)
		_c("dalla porta aperta si continua a vedere", porta > con)
	# vista
	for i in 3: await get_tree().physics_frame
	cam.position = Vector3(3, 1.6, 6)
	_c("dietro il muro non lo vede, davanti si'", not Vista.vede(cam, [Vector3(3, 1.6, -10)]) and Vista.vede(cam, [Vector3(3, 1.6, 0)]))
	print("RISULTATO: %d controlli ok, %d falliti" % [ok, no])
	get_tree().quit()
