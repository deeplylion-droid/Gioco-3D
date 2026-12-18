extends Node
## Collaudo 0.5.0, quarta candidata (i compiti del tunnel uno alla volta): gli arredi coi compiti nel thread (tartaruga,
## pesce di vetroresina, ancora, salvagente) e le lampade a gabbia al loro posto e con le stesse collisioni di b69b925a.
## Col renderer vero (senza schermo le mesh non hanno facce e le collisioni fatte dalle facce restano vuote): il tunnel da
## solo (SalaSottomarino costruita a pezzi, come nel gioco), l'ambiente della sala, un giocatore. A costruzione finita e
## compiti chiusi scrive un file con una riga per ogni mesh degli arredi e delle lampade e per ogni corpo di collisione
## del tunnel: tipo, nome senza i numeri generati, posizione e assi nel mondo, strati, forma (scatola: misure; convessa:
## punti e loro AABB; concava: facce e AABB). Le righe ordinate: due file si confrontano con confronta_arredi.py.
## Intanto (AC:) i fotogrammi della costruzione: il più lungo e i tre più lunghi (tempo vero, llvmpipe: indicativo), e se
## si blocca (guardia: nessun fotogramma per 120 s, KO e uscita).
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --script res://tests/run.gd --
##   res://tests/collaudo/arredi_tunnel_confronto.gd <file di uscita>

const PAROLE := ["tartaruga", "pesce", "vetroresina", "ancora", "salvagente", "lampada", "gabbia"]
var _ultimo := 0
var _guardia := Thread.new()
var _finito := false
var _fine := false   # (membro: le lambda copiano le variabili locali)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_guardia.start(_sorveglia)
	_run.call_deferred()


func _sorveglia() -> void:
	_ultimo = Time.get_ticks_msec()
	while not _finito:
		OS.delay_msec(1000)
		if Time.get_ticks_msec() - _ultimo > 120000:
			print("AC: KO nessun fotogramma da 120 s: bloccato")
			OS.kill(OS.get_process_id())


func _process(_d: float) -> void:
	_ultimo = Time.get_ticks_msec()


static func _pulito(s: String) -> String:
	var r := RegEx.create_from_string("@[A-Za-z0-9_]+@[0-9]+|[0-9]+$")
	return r.sub(s, "", true)


static func _v(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]


static func _forma(s: Shape3D) -> String:
	if s is BoxShape3D:
		return "scatola %s" % _v((s as BoxShape3D).size)
	if s is ConvexPolygonShape3D:
		var p := (s as ConvexPolygonShape3D).points
		var b := AABB(p[0], Vector3.ZERO) if p.size() > 0 else AABB()
		for q in p:
			b = b.expand(q)
		return "convessa %d punti, aabb %s %s" % [p.size(), _v(b.position), _v(b.size)]
	if s is ConcavePolygonShape3D:
		var f := (s as ConcavePolygonShape3D).get_faces()
		var b := AABB(f[0], Vector3.ZERO) if f.size() > 0 else AABB()
		for q in f:
			b = b.expand(q)
		return "concava %d facce, aabb %s %s" % [f.size() / 3, _v(b.position), _v(b.size)]
	if s is CylinderShape3D:
		return "cilindro r %.3f h %.3f" % [(s as CylinderShape3D).radius, (s as CylinderShape3D).height]
	if s is SphereShape3D:
		return "sfera r %.3f" % (s as SphereShape3D).radius
	if s is CapsuleShape3D:
		return "capsula r %.3f h %.3f" % [(s as CapsuleShape3D).radius, (s as CapsuleShape3D).height]
	return s.get_class() if s else "nessuna"


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var uscita := a[1] if a.size() > 1 else "user://arredi_tunnel.txt"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var env := WorldEnvironment.new()
	env.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	add_child(env)
	var sala := SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	add_child(sala)
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(pl)
	GameState.player = pl
	pl.camera.make_current()
	# i fotogrammi della costruzione, da qui
	var tempi: Array[float] = []
	var conta := func() -> void:
		var t := Time.get_ticks_usec()
		while not _fine:
			await get_tree().process_frame
			var u := Time.get_ticks_usec()
			tempi.append((u - t) / 1000.0)
			t = u
	conta.call()
	var t0 := Time.get_ticks_msec()
	await sala.costruisci_a_pezzi()
	# (i compiti nel thread chiusi: facce e involucri)
	for i in 600:
		if not sala.facce_in_corso() and SalaSottomarino.compiti_in_corso() == 0:
			break
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	_fine = true
	var ord := tempi.duplicate()
	ord.sort()
	ord.reverse()
	print("AC: costruzione in %.1f s, %d fotogrammi; il più lungo %.0f ms, i tre più lunghi %s ms; compiti ancora aperti %d" % [
			(Time.get_ticks_msec() - t0) / 1000.0, tempi.size(), ord[0] if ord.size() > 0 else 0.0,
			str(ord.slice(0, 3).map(func(x): return snappedf(x, 1.0))), SalaSottomarino.compiti_in_corso()])
	var righe: PackedStringArray = []
	var n_arredi := 0
	var n_corpi := 0
	for n in sala.find_children("*", "", true, false):
		var via := _pulito(String(sala.get_path_to(n)))
		if via.begins_with("LeiTunnel") or via.begins_with("Gommoni"):
			continue
		var basso := via.to_lower()
		if n is MeshInstance3D and PAROLE.any(func(p): return basso.contains(p)):
			var m := n as MeshInstance3D
			var t := m.global_transform
			var b := t * m.get_aabb()
			righe.append("mesh|%s|%s|%s,%s,%s|aabb %s %s" % [via, _v(t.origin), _v(t.basis.x), _v(t.basis.y), _v(t.basis.z), _v(b.position), _v(b.size)])
			n_arredi += 1
		elif n is CollisionShape3D:
			var c := n as CollisionShape3D
			var corpo := c.get_parent() as CollisionObject3D
			var t := c.global_transform
			righe.append("collisione|%s|%s|%s,%s,%s|strati %d maschera %d|%s|%s" % [_pulito(String(sala.get_path_to(corpo))) if corpo else "-",
					_v(t.origin), _v(t.basis.x), _v(t.basis.y), _v(t.basis.z), corpo.collision_layer if corpo else 0,
					corpo.collision_mask if corpo else 0, "spenta" if c.disabled else "attiva", _forma(c.shape)])
			n_corpi += 1
	righe.sort()
	var f := FileAccess.open(uscita, FileAccess.WRITE)
	f.store_string("\n".join(righe) + "\n")
	f.close()
	print("AC: scritte %d righe (%d mesh di arredi e lampade, %d forme di collisione) in %s" % [righe.size(), n_arredi, n_corpi, uscita])
	print("AC: finito")
	_finito = true
	get_tree().quit()
