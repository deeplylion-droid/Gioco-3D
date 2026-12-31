extends Node
## CI: {"nome": "La polvere nella luce: dove c'è, dove no, e quanto costa"}
## I granelli stanno nella luce delle due lampade che contano di più, non accendono niente, e non ci sono nel menu (senza giocatore),
## nella scena dello squalo, sotto la pioggia della torre, col preset basso e nei mondi a parte (la foto ricordo).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/luce/test_polvere_luce.gd

const POLVERE := preload("res://addons/grafica/nave/polvere_luce.gd")

var _bene := 0
var _male := 0
var _polvere: Node3D


func _ready() -> void:
	_run.call_deferred()


func _ok(cosa: String, si: bool) -> void:
	print("  ok  " if si else "  FALLITO  ", cosa)
	if si:
		_bene += 1
	else:
		_male += 1


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var prima: Player = GameState.player
	var mondo := Node3D.new()
	add_child(mondo)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.position = Vector3(0, 1.6, 4)
	cam.make_current()
	var fascio := SpotLight3D.new()
	fascio.position = Vector3(0, 2.8, 0)
	fascio.rotation_degrees = Vector3(-90, 0, 0)
	mondo.add_child(fascio)
	var tonde: Array[OmniLight3D] = []
	for x: float in [-1.5, 1.5, 0.0]:
		var o := OmniLight3D.new()
		o.position = Vector3(x, 2, -1)
		mondo.add_child(o)
		tonde.append(o)
	await _passano(10)
	_polvere = Nave.aria_vicina.get_node(^"PolvereLuce") as Node3D
	_ok("accesa di serie", POLVERE.accesa)
	GameState.player = null
	await _passano(60)
	_ok("senza giocatore (il menu) non c'è", _viste() == 0)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	mondo.add_child(p)
	p.position = Vector3(0, 0, 4)
	GameState.player = p
	p.process_mode = Node.PROCESS_MODE_DISABLED
	cam.make_current()
	await _passano(90)
	_ok("mentre si gioca sta in due lampade (%d)" % _viste(), _viste() == 2)
	_ok("il fascio viene prima delle lampade tonde", _polvere._posti.any(func(q): return q.luce == fascio))
	_ok("due chiamate di disegno, nessuna luce e nessuna ombra", _polvere.get_child_count() == 2 and _polvere.find_children("*", "Light3D", true, false).is_empty()
			and _polvere._posti.all(func(q): return q.mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	# la luce di lei: niente granelli, anche se è la più forte
	var lei := Node3D.new()
	lei.name = "LeiDiProva"
	mondo.add_child(lei)
	fascio.reparent(lei)
	await _passano(90)
	_ok("la luce di lei non ha polvere, e il posto lo prende un'altra lampada", _viste() == 2 and not _polvere._posti.any(func(q): return q.luce == fascio))
	fascio.reparent(mondo)
	# di lontano sfuma
	await _passano(180)
	var vicino := _quanta(fascio)
	cam.position.z = 12.0
	await _passano(60)
	_ok("di lontano la polvere di una lampada sfuma (%.2f a 4 m, %.2f a 12 m)" % [vicino, _quanta(fascio)], vicino > 0.95 and _quanta(fascio) < 0.1)
	cam.position.z = 4.0
	await _passano(60)
	# un fascio stretto (il faro del teatro) ne ha meno
	var largo := _granelli(fascio)
	fascio.spot_angle = 10.0
	await _passano(30)
	_ok("un fascio di 10 gradi ha un quarto dei granelli di uno largo (%d e %d)" % [_granelli(fascio), largo], largo == POLVERE.GRANELLI and _granelli(fascio) == largo / 4)
	fascio.spot_angle = 45.0
	await _passano(30)
	# una scena che vuole l'aria pulita
	mondo.add_to_group(POLVERE.FERMA)
	await _passano(90)
	_ok("nella scena dello squalo non c'è", _viste() == 0)
	mondo.remove_from_group(POLVERE.FERMA)
	await _passano(90)
	_ok("finita la scena torna", _viste() == 2)
	# sotto la pioggia
	var z := ZonaNave.new()
	z.id = &"torre"
	Nave.zona = z
	await _passano(90)
	_ok("sulla torre, dove piove, non c'è", _viste() == 0)
	Nave.zona = null
	z.free()
	Grafica.imposta("particelle", 0)
	await _passano(90)
	_ok("col preset basso non c'è", _viste() == 0)
	Grafica.applica_preset("alto")
	await _passano(90)
	# una lampada forte in un mondo a parte (il flash della foto ricordo) non conta
	var sv := SubViewport.new()
	sv.own_world_3d = true
	mondo.add_child(sv)
	var flash := SpotLight3D.new()
	flash.light_energy = 13.0
	flash.position = Vector3(0, 1.6, 2)
	sv.add_child(flash)
	await _passano(90)
	_ok("la lampada di un altro mondo non conta", _viste() == 2 and not _polvere._posti.any(func(q): return q.luce == flash))
	# le lampade che se ne vanno (una zona liberata) non lasciano granelli né errori
	fascio.free()
	for o in tonde:
		o.free()
	await _passano(90)
	_ok("liberate le lampade, niente", _viste() == 0)
	GameState.player = prima
	# la scala di rendering che lascerebbe una riga senza lampade in fondo allo schermo
	for c: Array in [[0.67, 720.0, 480], [0.67, 768.0, 512], [0.67, 1080.0, 723], [0.85, 1080.0, 918], [1.0, 1080.0, 1080]]:
		var righe := int(Grafica.scala_giusta(c[0], c[1]) * c[1])
		_ok("a %d righe con scala %.2f se ne disegnano %d: in fondo non ne avanzano da 1 a 3" % [c[1], c[0], righe], righe == c[2] and not righe % 32 in [1, 2, 3])
	print("RISULTATO: %d controlli ok, %d falliti" % [_bene, _male])
	get_tree().quit(1 if _male > 0 else 0)


func _quanta(l: Light3D) -> float:
	for q in _polvere._posti:
		if q.luce == l:
			return float((q.mat as ShaderMaterial).get_shader_parameter(&"quanta"))
	return 0.0


func _granelli(l: Light3D) -> int:
	for q in _polvere._posti:
		if q.luce == l:
			return (q.mi.multimesh as MultiMesh).visible_instance_count
	return -1


func _viste() -> int:
	return _polvere._posti.filter(func(q): return q.mi.visible).size()


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame
