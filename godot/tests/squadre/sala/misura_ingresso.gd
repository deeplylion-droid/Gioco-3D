extends Node
## Il fotogramma in cui la sala entra in scena, pezzo per pezzo: quanto costano la creazione, l'ingresso di ogni nodo nell'albero
## e il suo _ready, poi la durata dei fotogrammi dopo (le cose in differita). Stampa i più lenti.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/sala/misura_ingresso.gd [quanti=25]

var _t := 0
var _entra := {}
var _pronto := {}
var _via := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	var tenute := []
	for zona in Innesti.ZONE_SALA:
		for r: String in Innesti.risorse(zona):
			tenute.append(load(r))
	var t0 := Time.get_ticks_usec()
	var pac := load("res://scenes/sala_principale.tscn") as PackedScene
	print("I lettura %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await get_tree().process_frame
	if not "senza_anticipo" in OS.get_cmdline_user_args():
		var a := AnticipoSala.new()
		get_tree().root.add_child(a)
		a._resta = 100000
		a.parti(pac)
		t0 = Time.get_ticks_usec()
		var peggio := 0
		var prima := t0
		while not a.finito:
			await get_tree().process_frame
			peggio = maxi(peggio, Time.get_ticks_usec() - prima)
			prima = Time.get_ticks_usec()
		print("I anticipo %.0f ms, il fotogramma peggiore %.0f ms" % [(Time.get_ticks_usec() - t0) / 1000.0, peggio / 1000.0])
	await get_tree().process_frame
	t0 = Time.get_ticks_usec()
	var l := pac.instantiate()
	print("I creazione %.0f ms, %d nodi" % [(Time.get_ticks_usec() - t0) / 1000.0, l.find_children("*", "", true, false).size()])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("senza="):
			for v in a.trim_prefix("senza=").split(","):
				if l.get_node_or_null(v):
					l.get_node(v).free()
	for n: Node in [l] + l.find_children("*", "", true, false):
		_via[n] = String(l.get_path_to(n))
		n.tree_entered.connect(_segna.bind(n, _entra), CONNECT_ONE_SHOT)
		n.ready.connect(_segna.bind(n, _pronto), CONNECT_ONE_SHOT)
	await get_tree().process_frame
	var coda := "coda" in OS.get_cmdline_user_args()
	if coda:
		CodaSala.attiva = true
		get_tree().paused = true
		process_mode = Node.PROCESS_MODE_ALWAYS
	t0 = Time.get_ticks_usec()
	_t = t0
	if "rami" in OS.get_cmdline_user_args():
		_ultimo = t0
		get_tree().paused = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().process_frame.connect(_battito)
		await CodaSala.entra(get_tree(), l)
		get_tree().paused = false
	else:
		get_tree().root.add_child(l)
		get_tree().current_scene = l
	var tutto := (Time.get_ticks_usec() - t0) / 1000.0
	print("I ingresso %.0f ms: entrare %.0f, _ready %.0f" % [tutto, _somma(_entra), _somma(_pronto)])
	var quanti := 25
	for a in OS.get_cmdline_user_args():
		if a.begins_with("quanti="):
			quanti = int(a.trim_prefix("quanti="))
	for d: Array in [["entrare", _entra], ["_ready", _pronto]]:
		var ks: Array = d[1].keys()
		ks.sort_custom(func(a, b): return d[1][a] > d[1][b])
		for k in ks.slice(0, quanti):
			var s := (k as Node).get_script() as Script if is_instance_valid(k) else null
			print("I %-8s %7.1f ms  %s  %s" % [d[0], d[1][k] / 1000.0, _via[k], s.resource_path.get_file() if s else (k as Node).get_class()])
	var riga := []
	var tf := Time.get_ticks_usec()
	if coda:
		_ultimo = tf
		get_tree().process_frame.connect(_battito)
		await CodaSala.svuota(get_tree())
		get_tree().paused = false
		get_tree().process_frame.disconnect(_battito)
		_battiti.sort()
		_battiti.reverse()
		print("I coda: %d fotogrammi, %.0f ms; i più lunghi %s" % [_battiti.size(), (Time.get_ticks_usec() - tf) / 1000.0, _battiti.slice(0, 12)])
		tf = Time.get_ticks_usec()
	for i in 200:
		await get_tree().process_frame
		var o := Time.get_ticks_usec()
		if o - tf > 40000:
			riga.append("%d: %.0f" % [i, (o - tf) / 1000.0])
		tf = o
	if not coda and not _battiti.is_empty():
		get_tree().process_frame.disconnect(_battito)
		var tutti := _battiti.duplicate()
		_battiti.sort()
		_battiti.reverse()
		print("I a rami: %d fotogrammi; i più lunghi %s; in ordine %s" % [tutti.size(), _battiti.slice(0, 12), tutti.slice(0, 60)])
	print("I fotogrammi dopo, sopra i 40 ms: ", ", ".join(riga))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foto="):
			_foto(l, a.trim_prefix("foto="))
	get_tree().quit()


var _battiti := []
var _ultimo := 0


func _battito() -> void:
	var o := Time.get_ticks_usec()
	_battiti.append((o - _ultimo) / 1000)
	if o - _ultimo > 60000:
		print("I ---- fotogramma %d: %d ms" % [_battiti.size(), (o - _ultimo) / 1000])
	_ultimo = o


func _segna(n: Node, dove: Dictionary) -> void:
	var o := Time.get_ticks_usec()
	dove[n] = o - _t
	_t = Time.get_ticks_usec()


func _somma(d: Dictionary) -> float:
	var s := 0.0
	for k in d:
		s += d[k]
	return s / 1000.0


## Com'è la sala, nodo per nodo: per confrontare l'ingresso tutto insieme con quello a pezzi.
func _foto(l: Node, file: String) -> void:
	var righe := PackedStringArray()
	for n: Node in l.find_children("*", "", true, false):
		var r := String(l.get_path_to(n)).replace("@", "") + " " + n.get_class()
		if n is Node3D:
			r += " %s %s" % [(n as Node3D).global_position.snappedf(0.01), (n as Node3D).visible]
		if n is VisualInstance3D:
			r += " s%d" % (n as VisualInstance3D).layers
		if n is Light3D:
			r += " e%.2f o%s" % [(n as Light3D).light_energy, (n as Light3D).shadow_enabled]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			for i in (n as MeshInstance3D).mesh.get_surface_count():
				var m := (n as MeshInstance3D).get_active_material(i)
				r += " " + (m.resource_name if m else "-") + (m.get_class().left(3) if m else "")
		if n is CollisionObject3D:
			r += " c%d m%d" % [(n as CollisionObject3D).collision_layer, (n as CollisionObject3D).collision_mask]
		righe.append(r)
	FileAccess.open(file, FileAccess.WRITE).store_string("\n".join(righe))
