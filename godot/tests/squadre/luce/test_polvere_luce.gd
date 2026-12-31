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
	print("RISULTATO: %d controlli ok, %d falliti" % [_bene, _male])
	get_tree().quit(1 if _male > 0 else 0)


func _viste() -> int:
	return _polvere._posti.filter(func(q): return q.mi.visible).size()


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame
