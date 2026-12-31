extends "res://tests/squadre/scena/scatti_scena.gd"
## Come scatti_scena.gd (camerini, teatro, deposito, vasca, labirinto: la zona da sola, coi materiali e le luci veri), ma le viste le dà un file:
##   zona=vasca vicino=1 [file=res://tests/collaudo/punti_mezzo.txt] [gruppo=vasca] [disegni=5] [passo=20] [acqua=1]
##   [solo=v1,v2: solo i nomi che cominciano così]
## Una riga per vista: gruppo ; nome ; occhio x,y,z ; punto guardato x,y,z ; campo (0: quello del gioco) ; luce in mano (0: solo le luci del gioco) ;
## stato ; nodi spenti. Coordinate del mondo di gioco. Lo stato è una funzione di scatti_scena.gd («tappa:bordo,culla», «buio:2», «apri_covo»):
## si chiama quando cambia. I file: <nome>.jpg

var _mano: OmniLight3D
var _stato_ora := "-"


func _vicini(nome_zona: String) -> void:
	_mano = OmniLight3D.new()
	_mano.light_color = Color(0.9, 0.95, 1.0)
	_mano.omni_range = 7.0
	_mano.set_meta(&"luce_piena", true)
	radice.add_child(_mano)
	var gruppo := String(o.get("gruppo", nome_zona))
	var campo_del_gioco := p.camera.fov
	var solo := String(o.get("solo", "")).split(",", false)
	var n := 0
	for riga in FileAccess.get_file_as_string(String(o.get("file", "res://tests/collaudo/punti_mezzo.txt"))).split("\n", false):
		var c: Array = Array(riga.split(";")).map(func(x: String) -> String: return x.strip_edges())
		if riga.begins_with("#") or c.size() < 4 or c[0] != gruppo:
			continue
		if not solo.is_empty() and not Array(solo).any(func(x: String) -> bool: return String(c[1]).begins_with(x)):
			continue
		while c.size() < 8:
			c.append("")
		if c[6] != _stato_ora:
			_stato_ora = c[6]
			_ogni = Callable()
			await _metti_stato(c[6])
			_acqua(String(o.get("acqua", "1")) == "1")
		var spenti: Array[Node3D] = []
		for s in String(c[7]).split(",", false):
			var x := zona.find_child(s, true, false) as Node3D
			if x and x.visible:
				x.visible = false
				spenti.append(x)
		var da := _punto(c[2])
		var dove := _punto(c[3])
		_vai(da - Vector3.UP * OCCHI, dove)
		_mano.light_energy = float(c[5])
		_mano.visible = _mano.light_energy > 0.0
		_mano.global_position = da + Vector3(0.12, 0.25, 0.0)
		await _passi(int(o.get("passo", "20")))
		p.camera.fov = float(c[4]) if float(c[4]) > 0.0 else campo_del_gioco
		p.camera.global_transform = Transform3D(Basis(), da).looking_at(dove, Vector3.UP)
		Grafica.aggiorna_environment()
		n += 1
		if DisplayServer.get_name() == "headless":
			print("PUNTO %s, a vuoto, %.0f s" % [c[1], Time.get_ticks_msec() / 1000.0])
			continue
		RenderingServer.render_loop_enabled = true
		for k in int(o.get("disegni", "5")):
			if _ogni.is_valid():
				_ogni.call()
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("%s.jpg" % c[1]), 0.93)
		print("PUNTO %s, %.0f s" % [c[1], Time.get_ticks_msec() / 1000.0])
		RenderingServer.render_loop_enabled = false
		for x in spenti:
			x.visible = true
	print("PUNTI: %d" % n)


## Dal mondo di gioco alla zona: il fiume qui sta nell'origine, le altre al loro posto.
func _punto(t: String) -> Vector3:
	var a := t.split_floats(",")
	var v := Vector3(a[0], a[1], a[2])
	return Vector3(v.z - 92.0, v.y + 5.4, -35.0 - v.x) if zona.scene_file_path.ends_with("fiume.tscn") else v


func _acqua(si: bool) -> void:
	if si:
		return
	for a in zona.find_children("*", "WaterBody", true, false):
		(a as Node3D).visible = false
		var x: Node = a.get(&"_planar")
		if x:
			x.get(&"viewport").render_target_update_mode = SubViewport.UPDATE_DISABLED


func _metti_stato(s: String) -> void:
	if s == "":
		return
	var nome := s.get_slice(":", 0)
	var arg := s.get_slice(":", 1) if ":" in s else ""
	print("STATO %s" % s)
	match nome:
		"tappa":
			await _tappa([StringName(arg.get_slice(",", 0)), arg.get_slice(",", 1)])
		"recita":
			await _recita(float(arg))
		"segno":
			await _segno(int(arg))
		"buio":
			await _buio(int(arg))
		"prima_dello_show":
			await _prima_dello_show(null)
		"sul_palco":
			await _sul_palco(null)
		"dietro":
			await call(&"_dietro", null)
		"apri_covo":
			await _apri_covo(null)
		"ripresa":
			await _ripresa(null)
		"accendi_specchio":
			await _accendi_specchio(null)
	await _passi(60)


## L'uscita della vasca dello show: la galleria sott'acqua, la scala e il corridoio di servizio fino al muro di C3 (zona=uscita).
func _carica_uscita() -> void:
	await _vasca(&"palco")
	_tappa_ora = &"palco"
	var u := UscitaShow.new()
	u.name = "UscitaShow"
	radice.add_child(u)
	# (i materiali glieli dà RisalitaGioco: senza, i muri sono bianchi e il corridoio sembra due stop più chiaro di com'è)
	var rg := RisalitaGioco.new()
	u.cemento = rg._materiale("Concrete042C", 2.5)
	u.lamiere = rg._materiale("MetalPlates013", 2.0)
	u.pericolo = rg._materiale("PaintedMetal016", 0.6)
	u.giallo = rg._materiale("PaintedMetal006", 1.0)
	(u.giallo as StandardMaterial3D).albedo_texture = load("res://assets/ambienti_tecnici/texture/vernice_giallo_Color.jpg")
	u.pavimento = load("res://assets/fiume_lento/mat_cemento.tres")
	rg.free()
	u.costruisci()
	await _passi(10)
