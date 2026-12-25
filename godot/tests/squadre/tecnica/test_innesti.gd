extends Node
## CI: {"vietato": ["Cannot convert argument", "SCRIPT ERROR"], "nome": "Innesti: ogni zona monta le cose delle altre squadre, in ordine, e si spengono una per una"}
## Un innesto finto per ogni zona (in user://): si costruisce la zona vera e si guarda che ci sia, uno solo, figlio suo.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/tecnica/test_innesti.gd

const FINTI := "user://innesti_prova/"
const ALTRE := {&"torre": "res://scenes/sala/torre/sala_torre.tscn", &"menu": "res://scenes/ui/menu_principale.tscn",
		&"spot": "res://scenes/spot/lettore_spot.tscn"}

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_no += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	for zona in Innesti.ZONE:
		for nome in ["20_prova_dopo", "05_prova_prima"]:
			_fai(zona, nome)
	Innesti.radice = FINTI
	check(Array(Innesti.elenco(&"sala")).map(func(p): return p.get_file()) == ["05_prova_prima.tscn", "20_prova_dopo.tscn"], "in ordine di nome")
	Innesti.accendi("20_prova_dopo", false)
	check(Innesti.elenco(&"sala").size() == 1, "uno spento non si monta")
	check(Innesti.monta(self, &"zona_che_non_esiste").is_empty(), "una zona senza innesti non dà errori")
	# una zona liberata nello stesso fotogramma (o già in coda per esserlo): niente errori e niente montato
	var via := Node.new()
	Innesti.monta_dopo(via, &"sala")
	via.free()
	var in_coda := Node.new()
	add_child(in_coda)
	Innesti.monta_dopo(in_coda, &"sala")
	in_coda.queue_free()
	in_coda.tree_exiting.connect(func(): check(in_coda.get_child_count() == 0, "una zona che se ne va non monta niente"))
	var viva := Node.new()
	add_child(viva)
	Innesti.monta_dopo(viva, &"sala")
	await get_tree().process_frame
	await get_tree().process_frame
	check(viva.get_child_count() == 1, "una zona viva monta alla fine del fotogramma")
	viva.queue_free()
	# la sala con interni, tecnici e le stanze della Risalita
	Engine.set_meta(&"risalita_subito", true)
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	var sala := get_tree().current_scene
	var ris := sala.get_node(^"Risalita")
	ris.call(&"carica_subito")
	for i in 60 * 60:
		await get_tree().process_frame
		if ris.get(&"fiume") and ris.get(&"infermeria") and ris.get(&"pozze"):
			break
	_guarda(sala, &"sala")
	_guarda(sala.get_node(^"Interni"), &"interni")
	_guarda(sala.get_node(^"Tecnici"), &"tecnici")
	for zona in [&"fiume", &"infermeria", &"pozze"]:
		_guarda(ris.get(zona), zona)
	sala.queue_free()
	await get_tree().process_frame
	for zona: StringName in ALTRE:
		var n := (load(ALTRE[zona]) as PackedScene).instantiate()
		get_tree().root.add_child(n)
		for i in 10:
			await get_tree().process_frame
		_guarda(n, zona)
		if zona == &"torre":
			_guarda(n.get(&"inseguimento"), &"condotte")
		n.queue_free()
		await get_tree().process_frame
	var tunnel := SalaSottomarino.new()
	get_tree().root.add_child(tunnel)
	tunnel.costruisci()
	_guarda(tunnel, &"tunnel")
	Innesti.radice = Innesti.RADICE
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(0 if _no == 0 else 1)


func _guarda(n: Node, zona: StringName) -> void:
	var trovati: Array = n.get_children().filter(func(c): return c.has_meta(&"innesto")) if n else []
	check(trovati.size() == 1 and String(trovati[0].get_meta(&"innesto")) == FINTI + zona + "/05_prova_prima.tscn",
			"%s: monta il suo innesto (%d)" % [zona, trovati.size()])


func _fai(zona: StringName, nome: String) -> void:
	var n := Node3D.new()
	var s := PackedScene.new()
	s.pack(n)
	n.free()
	DirAccess.make_dir_recursive_absolute(FINTI + zona)
	ResourceSaver.save(s, FINTI + zona + "/" + nome + ".tscn")
