extends Node
## La lingua dell'acqua: i cinque stati e i loro tempi, chi comanda, lo specchio vero di lei (AcquaDiLei) letto da sé, la
## sua luce nel volume, e la tabella delle masse che tiene le 12 più vicine.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lingua_acqua.gd

const S := LinguaAcqua.Stato

var _ok := 0
var _no := 0
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.make_current()
	_stati()
	await _specchio_vero()
	await _doppio()
	await _ricordo()
	await _disco()
	_luce_media()
	await _masse()
	await _gocce()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


## Lo shader dei pavimenti bagnati legge solo le gocce vive (erano ventiquattro letture per punto anche all'asciutto).
func _gocce() -> void:
	print("Le gocce")
	for i in 90:
		await get_tree().process_frame
	check(WaterManager._gocce.is_empty(), "se non cade niente non ce n'è da guardare (%d)" % WaterManager._gocce.size())
	for i in 3:
		WaterManager.add_drop_ring(Vector3(i, 0, 5), 1.0 + i)
	await get_tree().process_frame
	var c: Color = WaterManager._drop_img.get_pixel(2, 0)
	check(WaterManager._gocce.size() == 3 and is_equal_approx(c.r, 2.0) and is_equal_approx(c.g, 5.0) and is_equal_approx(c.a, 3.0), "tre cadute, tre in testa alla tabella")
	for i in WaterManager.MAX_DROPS + 5:
		WaterManager.add_drop_ring(Vector3(i, 0, 0))
	await get_tree().process_frame
	check(WaterManager._gocce.size() == WaterManager.MAX_DROPS, "mai più di %d: escono le più vecchie" % WaterManager.MAX_DROPS)
	for i in ceili(WaterManager.GOCCIA_VIVA * 60.0) + 5:
		await get_tree().process_frame
	check(WaterManager._gocce.is_empty(), "dopo %.1f s non ce n'è più nessuna" % WaterManager.GOCCIA_VIVA)


func _passa(s: float) -> void:
	for i in roundi(s * 60.0):
		WaterManager.lingua.avanza(1.0 / 60.0)


func _stati() -> void:
	print("Gli stati")
	var l: LinguaAcqua = WaterManager.lingua
	l.set_process(false)
	var visti: Array = []
	l.stato_cambiato.connect(func(s, _p): visti.append(s))
	var p := Vector3(1, -0.6, 2)
	LinguaAcqua.segno(S.CE, p)
	_passa(1.3)
	check(l.presenza == 1.0 and is_equal_approx(l.raggio, 1.7) and l.fiato == 0.0, "c'è: chiazza piena da 1,7 m in 1,2 s")
	check(absf(l.quota) < 0.001, "senza vasca il pelo è 0,6 m sopra la sua luce")
	check(LinguaAcqua.quiete_a(Vector3(1, 0, 2)) == 1.0 and LinguaAcqua.quiete_a(Vector3(4, 0, 2)) == 0.0,
			"ferma nella chiazza, viva fuori")
	check(LinguaAcqua.quiete_a(Vector3(1, 3, 2)) == 0.0, "l'acqua di un altro piano non risponde")
	var su := 0.0
	var giu := 1.0
	for i in 150:
		_passa(1.0 / 60.0)
		su = maxf(su, l.arrivo)
		giu = minf(giu, l.arrivo)
	check(su > 0.3 and giu == 0.0, "c'è: un anello alla volta, poi niente")
	LinguaAcqua.segno(S.ARRIVA, p)
	_passa(2.05)
	check(l.arrivo == 1.0 and is_equal_approx(l.raggio, 3.4), "arriva: anelli pieni e chiazza da 3,4 m in 2 s")
	var f0 := l._fase
	_passa(1.0 / 60.0)
	check(fposmod(l._fase - f0, TAU) < PI, "gli anelli si chiudono")
	LinguaAcqua.segno(S.SPECCHIO, p)
	_passa(0.15)
	check(l.fiato == 1.0 and LinguaAcqua.quiete_a(Vector3(8, 0, 2)) == 1.0, "specchio: tutta ferma in 0,12 s")
	check(LinguaAcqua.quiete_a(Vector3(20, 0, 2)) == 0.0, "le vasche dall'altra parte della sala no")
	LinguaAcqua.segno(S.ESCE, p)
	_passa(3.0 / 60.0)
	check(l.fiato == 0.0 and l.presenza == 0.0 and l.arrivo < -0.9, "esce: il vetro si rompe in tre fotogrammi")
	f0 = l._fase
	_passa(1.0 / 60.0)
	check(fposmod(l._fase - f0, TAU) > PI, "gli anelli si aprono")
	_passa(3.1)
	check(l.arrivo == 0.0, "e dopo 3 s sono finiti")
	LinguaAcqua.segno(S.CALMA)
	check(visti == [S.CE, S.ARRIVA, S.SPECCHIO, S.ESCE, S.CALMA], "un segnale per ogni cambio, in ordine")
	l.set_process(true)


func _specchio_vero() -> void:
	print("Lo specchio vero")
	var w := WaterBody.new()
	w.size = Vector2(8, 8)
	w.level = 0.0
	w.bottom = -2.0
	w.capture_env_cubemap = false
	add_child(w)
	var q := Marker3D.new()
	add_child(q)
	var s := AcquaDiLei.new()
	s.punti_uscita = [q]
	add_child(s)
	s._assicura_lei()
	var luce: OmniLight3D = s._luce
	check(s.get(&"_luce") == luce, "la luce di lei si legge per nome")
	s.set_physics_process(false)
	luce.visible = true
	luce.global_position = Vector3(1, -0.6, 1)
	s.punto_luce = luce.global_position
	s.vicinanza = 0.5
	var attesi := {AcquaDiLei.Fase.LONTANA: S.CE, AcquaDiLei.Fase.ARRIVA: S.ARRIVA, AcquaDiLei.Fase.SPEGNE: S.ARRIVA,
			AcquaDiLei.Fase.SILENZIO: S.SPECCHIO, AcquaDiLei.Fase.ESCE: S.ESCE, AcquaDiLei.Fase.SU: S.ESCE,
			AcquaDiLei.Fase.SCENDE: S.CALMA}
	for f in attesi:
		s.fase = f
		await get_tree().process_frame
		await get_tree().process_frame
		check(LinguaAcqua.stato_adesso() == attesi[f], "fase %s: stato %s" % [AcquaDiLei.Fase.keys()[f], S.keys()[attesi[f]]])
		if f == AcquaDiLei.Fase.ARRIVA:
			check(luce in WaterManager._glows, "la sua luce è nel volume")
			check(WaterManager._glow_rows_for_light(luce)[1].a < 0.0, "e gli shader la riconoscono")
			check(absf(WaterManager.lingua.quota) < 0.001, "la quota è quella della vasca")
	s.fase = AcquaDiLei.Fase.SU
	luce.global_position.y = 2.4
	await get_tree().process_frame
	await get_tree().process_frame
	check(not luce in WaterManager._glows, "fuori dall'acqua il volume non è più suo")
	LinguaAcqua.segno(S.ARRIVA, Vector3(2, -0.6, 2))
	s.fase = AcquaDiLei.Fase.LONTANA
	await get_tree().process_frame
	check(LinguaAcqua.stato_adesso() == S.ARRIVA, "se qualcuno parla per lei, comanda lui")
	LinguaAcqua.segno(S.CALMA)
	s.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(LinguaAcqua.stato_adesso() == S.CALMA, "senza di lei l'acqua è calma")
	w.queue_free()
	await get_tree().process_frame


func _doppio() -> void:
	print("Nell'acqua succede prima")
	var w := WaterBody.new()
	w.size = Vector2(8, 8)
	w.level = 0.0
	w.bottom = -2.0
	w.capture_env_cubemap = false
	w.style = load("res://addons/acqua/presets/stile_3_scura.tres")
	add_child(w)
	var q := Marker3D.new()
	add_child(q)
	var s := AcquaDiLei.new()
	s.punti_uscita = [q]
	add_child(s)
	s.set_physics_process(false)
	s._assicura_lei()
	s._punto = q
	_cam.global_position = Vector3(0, 1.6, 3)
	_cam.cull_mask = 0xFFFFF
	var suoi := get_tree().get_nodes_in_group(MedusaAffacciata.GRUPPO_LEI).size()
	s.fase = AcquaDiLei.Fase.ARRIVA
	for i in 5:
		await get_tree().process_frame
	var d: DoppioAcqua = WaterManager.lingua.doppio
	check(d != null and d.in_corso, "all'inizio dell'avviso il riflesso la mostra già")
	check(not s._lei.visible, "e lei, sopra l'acqua, non c'è")
	check(_cam.cull_mask & DoppioAcqua.STRATO == 0 and d.camera.cull_mask == DoppioAcqua.STRATO,
			"la copia la vede solo la camera dello specchio")
	var fuori := 0
	for n in d._copia.find_children("*", "VisualInstance3D", true, false):
		if n.layers != DoppioAcqua.STRATO:
			fuori += 1
	check(fuori == 0, "nessun pezzo della copia, lampada compresa, su altri strati")
	check(get_tree().get_nodes_in_group(MedusaAffacciata.GRUPPO_LEI).size() == suoi, "nessuno la conta come un'altra lei")
	check(is_equal_approx(d.camera.global_position.y, -_cam.global_position.y), "la camera è speculare rispetto al pelo")
	s.fase = AcquaDiLei.Fase.ESCE
	for i in 20:
		await get_tree().process_frame
	check(not d.in_corso and d.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"quando esce davvero il doppio svanisce e non costa più niente")
	w.style = load("res://assets/pozze_colorate/acqua_rosa.tres")
	s.fase = AcquaDiLei.Fase.ARRIVA
	for i in 3:
		await get_tree().process_frame
	check(not d.in_corso, "nelle pozze opache niente riflesso")
	s.queue_free()
	w.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _ricordo() -> void:
	print("L'acqua ricorda")
	var w := WaterBody.new()
	w.size = Vector2(6, 4)
	w.level = 0.0
	w.bottom = -1.0
	w.capture_env_cubemap = false
	add_child(w)
	LinguaAcqua.segno(S.CE, Vector3(0, -0.6, 0))
	check(not RicordoAcqua.passa(w), "con lei nell'acqua niente ricordi")
	LinguaAcqua.segno(S.CALMA)
	check(RicordoAcqua.passa(w, Vector2(0, -1)) and not RicordoAcqua.passa(w), "ne passa uno, e uno solo per volta")
	var r: RicordoAcqua = w.get_node(^"Ricordo")
	var finito := [false]
	r.passato.connect(func(): finito[0] = true)
	var risate := int(Audio.conteggio.get(&"ricordo_risata", 0))
	var massimo := 0.0
	var t := 0.0
	while is_instance_valid(r) and t < 20.0:
		massimo = maxf(massimo, r.quanta())
		await get_tree().process_frame
		t += 1.0 / 60.0
	check(finito[0] and massimo == 1.0, "la vasca ricorda tutta, poi l'onda se lo riprende (%.1f s)" % t)
	check(w.luce_ricordo == Color(0, 0, 0) and w.material.get_shader_parameter(&"ricordo") == 0.0, "e non resta niente acceso")
	for i in 40:
		await get_tree().process_frame
	check(int(Audio.conteggio.get(&"ricordo_risata", 0)) == risate + 1, "poi uno ride, una volta sola")
	RicordoAcqua.passa(w)
	r = w.get_node(^"Ricordo")
	for i in 120:
		await get_tree().process_frame
	LinguaAcqua.segno(S.ARRIVA, Vector3(0, -0.6, 0))
	t = 0.0
	while is_instance_valid(r) and t < 20.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
	for i in 40:
		await get_tree().process_frame
	check(int(Audio.conteggio.get(&"ricordo_risata", 0)) == risate + 1, "con lei nessuno ride")
	check(t < 3.0, "se arriva lei il ricordo se ne va in fretta (%.1f s)" % t)
	LinguaAcqua.segno(S.CALMA)
	w.queue_free()
	await get_tree().process_frame


func _disco() -> void:
	print("Il disco di mosaico sotto l'acqua")
	var r := (load("res://assets/ambiente/sala/sala_piscina.glb") as PackedScene).instantiate()
	add_child(r)
	var c := WetSurfaceConverter.new()
	add_child(c)
	c.convert_root(r)
	var m := (r.find_child("sala_piscina_rosa_venti", true, false) as MeshInstance3D).get_active_material(0) as ShaderMaterial
	check(m != null and m.shader == WetSurfaceConverter.WET_SHADER and m.get_shader_parameter("ritaglio") == true,
			"è una superficie che si bagna, col ritaglio: fra i trasparenti l'acqua non lo vedrebbe")
	r.queue_free()
	c.queue_free()
	await get_tree().process_frame


func _luce_media() -> void:
	print("La luce che rimbalza sui muri")
	var img := Image.create_empty(128, 128, false, Image.FORMAT_RGBAH)
	img.fill(Color(0.02, 0.03, 0.04))
	img.fill_rect(Rect2i(40, 40, 24, 24), Color(60000, INF, NAN))
	var m := WaterEnvCapture.luce_media(img)
	check(m.r >= 0.0 and m.g >= 0.0 and m.b >= 0.0 and m.r < 1.0 and is_finite(m.r + m.g + m.b),
			"mai negativa né infinita, anche con una lampada enorme in vista (%s)" % m)


func _masse() -> void:
	print("Le masse d'acqua")
	var prima: int = WaterManager.get_bodies().size()
	var tutte: Array[WaterBody] = []
	for i in 60:
		var w := WaterBody.new()
		w.size = Vector2(2, 2)
		w.simulate_ripples = false
		w.capture_env_cubemap = false
		w.position = Vector3(i * 3.0, 0, 0)
		add_child(w)
		tutte.append(w)
	_cam.global_position = Vector3(177, 1.6, 0)
	for i in 30:
		await get_tree().process_frame
	var s: Array = WaterManager._scelte
	check(prima == 0 and s.size() == 48, "agli shader ne vanno 48")
	check(tutte[59] in s and tutte[12] in s and not tutte[11] in s, "le 48 più vicine, non le prime registrate")
	check(WaterManager.get_bodies().size() == 60, "il gioco le vede tutte")
	_cam.global_position = Vector3(0, 1.6, 0)
	for i in 30:
		await get_tree().process_frame
	check(WaterManager._scelte == tutte.slice(0, 48), "camminando cambiano, sempre nell'ordine di registrazione")
	# una sopra l'altra: l'acqua del piano di sotto, una vasca nella vasca, una che si sposta
	var sopra := WaterBody.new()
	sopra.size = Vector2(9, 9)
	sopra.level = 5.0
	sopra.bottom = 4.0
	sopra.simulate_ripples = false
	sopra.capture_env_cubemap = false
	sopra.position = Vector3(6, 5, 1)
	add_child(sopra)
	for w in tutte.slice(20):
		w.free()
	for i in 30:
		await get_tree().process_frame
	# la mappa contro il conto di prima (tutte, una per una) in punti a caso, bordi compresi
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	var mancate := 0
	var ordine_no := 0
	var viste := 0
	for i in 20000:
		var q := Vector3(caso.randf_range(-10, 70), 0, caso.randf_range(-8, 8))
		var dalla_mappa: Array[Node] = WaterManager.acque_della_mappa(q)
		viste += dalla_mappa.size()
		var vere := WaterManager._scelte.filter(func(b): return b.contains_xz(q, 0.1))
		for b in vere:
			if not b in dalla_mappa:
				mancate += 1
		var trovate := dalla_mappa.filter(func(b): return b in vere)
		if trovate != vere:
			ordine_no += 1
	check(mancate == 0, "la mappa non perde nessuna acqua (20000 punti)")
	check(ordine_no == 0, "e le dà nell'ordine di prima")
	check(viste < 20000, "lo shader ne guarda %.2f a punto invece di %d" % [viste / 20000.0, WaterManager._scelte.size()])
	sopra.position.x = 40.0
	for i in 30:
		await get_tree().process_frame
	check(sopra in WaterManager.acque_della_mappa(Vector3(40, 0, 1)) and not sopra in WaterManager.acque_della_mappa(Vector3(6, 0, 4)),
			"una vasca che si sposta la mappa la segue")


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_no += 1
		print("  NO  ", cosa)
