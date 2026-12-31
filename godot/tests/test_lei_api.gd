extends Node
## L'autoload Lei e il faro, in una scena di prova col giocatore vero:
## 1. la guida spenta: lei non viene da sola, ma vicinanza, punto_luce e segno raccontano quello che fa il corpo;
## 2. la guida accesa: un rumore la fa voltare e venire, con calma/ce/arriva/specchio/fuori in ordine e l'avviso intero;
## 3. «Dove arriva la sua luce, ti vede»: allo scoperto sì, dietro una cassa no, fuori dal cono no, al buio no.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lei_api.gd

var _ok := 0
var _ko := 0
var _r: Node3D
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _cassa(pos: Vector3, mis: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = mis
	cs.shape = f
	b.add_child(cs)
	b.position = pos
	_r.add_child(b)
	return b


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	_r = Node3D.new()
	get_tree().root.add_child(_r)
	get_tree().current_scene = _r
	_cassa(Vector3(0, -0.1, 0), Vector3(80, 0.2, 80))
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	_r.add_child(_p)
	SensoDiLei.ascolta(_r)
	await _fisica(5)
	_p.teleport(Vector3(0, 0.05, -5))
	var a := AcquaDiLei.new()
	a.pelo = 0.0
	a.letale = false
	a.pausa_dopo = 0.3
	var lista: Array[Node3D] = []
	for x in [0.0, 6.0]:
		var m := Marker3D.new()
		m.position = Vector3(x, 0, 3)
		a.add_child(m)
		lista.append(m)
	a.punti_uscita = lista
	_r.add_child(a)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(3)
	var visti: Array = []
	Lei.segno_cambiato.connect(func(_s: Node3D, s: StringName, _q: Vector3) -> void: visti.append(s))

	# (l'acqua parla come lei: mai un'uscita senza specchio, mai acqua ferma senza di lei)
	var parole: Array = []
	WaterManager.lingua.stato_cambiato.connect(func(x: int, _q: Vector3) -> void: parole.append(x))

	print("1. La guida spenta")
	check(Lei.umore == CervelloLei.Umore.CURIOSA, "al blackout la bambola si sveglia: curiosa")
	Lei.specchio(&"p0", &"prova", a, lista[0], {&"p1": 6.0}, [Vector3(0, 0, -5), Vector3(6, 0, -5)])
	Lei.specchio(&"p1", &"prova", a, lista[1], {}, [Vector3(0, 0, -5), Vector3(6, 0, -5)])
	for i in 600:
		SensoDiLei.tieni(&"passo", _p.global_position, 0.9)
		await get_tree().physics_frame
	check(a.fase == AcquaDiLei.Fase.LONTANA and visti.is_empty(), "dieci secondi di rumore: non viene")
	check(a.chiama(), "la zona la chiama a mano")
	var massimo := 0.0
	while a.fase != AcquaDiLei.Fase.CALMA:
		massimo = maxf(massimo, Lei.vicinanza)
		await get_tree().physics_frame
	await _fisica(30)
	check(visti == [&"arriva", &"specchio", &"fuori", &"calma"], "l'acqua lo racconta: %s" % [visti])
	var L := LinguaAcqua.Stato
	check(parole == [L.ARRIVA, L.SPECCHIO, L.ESCE, L.CALMA], "e l'acqua lo dice: %s" % [parole])
	parole.clear()
	a.chiama()
	await _fisica(100)
	a.lascia()
	await _fisica(5)
	check(parole == [L.ARRIVA, L.CALMA], "avviso annullato: torna calma (%s)" % [parole])
	visti.clear()
	check(massimo > 0.95, "vicinanza fino a %.2f" % massimo)

	print("2. La guida accesa")
	visti.clear()
	Lei.guida[&"prova"] = true
	var t := 0.0
	var arriva_da := -1.0
	var esce_dopo := -1.0
	while t < 30.0 and esce_dopo < 0.0:
		SensoDiLei.tieni(&"passo", _p.global_position, 0.9)
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if arriva_da < 0.0 and Lei.segno() == &"arriva":
			arriva_da = t
		if arriva_da >= 0.0 and Lei.segno() == &"fuori":
			esce_dopo = t - arriva_da
	check(esce_dopo >= 3.45, "un rumore lungo e viene; dall'avviso all'uscita %.2f s" % esce_dopo)
	check(Lei.diario.size() > 0, "e sa dire perché: %s" % [Lei.diario.filter(func(d: String) -> bool: return "viene" in d)])
	for i in 900:
		if a.fase == AcquaDiLei.Fase.LONTANA:
			break
		await get_tree().physics_frame
	await _fisica(30)
	check(Lei.cervello.stato == CervelloLei.Stato.VIA, "poi la tregua")
	Lei.guida.clear()

	print("3. Il faro")
	a.lascia()
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	m.bell_material = LeiOblo.CAMPANA
	m.animazioni_inseguimento = true
	_r.add_child(m)
	m.global_position = Vector3(20, -1.13, 0)
	await _fisica(10)
	var f := LuceOcchio.new()
	m.add_child(f)
	_p.teleport(Vector3(20, 0.05, 9))
	await _fisica(5)
	f.accendi(Vector3(20, 0.3, 9), 0.05)
	await _fisica(60)
	check(f.visto and Lei.vede() and f.spot_angle < 8.0, "allo scoperto, dentro il cono: ti vede e il cono si stringe (%.0f gradi)" % f.spot_angle)
	check(Lei.crede_sia_li.distance_to(_p.camera.global_position) < 0.3, "crede che tu sia dove sei")
	var c := _cassa(Vector3(20, 1.0, 7.5), Vector3(1.6, 2.0, 0.6))
	await _fisica(90)
	check(not f.visto and not Lei.vede(), "dietro una cassa ti perde")
	c.queue_free()
	f.mira = Vector3(40, 0.3, 0)
	await _fisica(10)
	f._k = 0.0
	f._dir = Vector3.RIGHT
	f.t_visto = 0.0
	f.visto = false
	await _fisica(60)
	check(not Lei.vede(), "fuori dal cono non ti vede")
	f.mira = Vector3(20, 0.3, 9)
	f.palpebra = 1.0
	f._dir = Vector3.BACK
	await _fisica(60)
	check(not Lei.vede() and f.light_energy < 0.01, "a occhio chiuso è buio e non ti vede")

	print("5. I due modi di guardarti")
	var medusa := MedusaAffacciata.new()
	medusa.model = LeiOblo.MODELLO
	medusa.animazioni_inseguimento = true
	_r.add_child(medusa)
	medusa.global_position = Vector3(30, 0, -20)
	for giro in [false, true]:
		if giro:
			Regista.fatto(&"ultima_nota")
		_p.teleport(Vector3(30, 0.05, -12))
		await _fisica(60)
		var ero := _p.camera.global_position
		_p.teleport(Vector3(34, 0.05, -12))
		await _fisica(12)
		var ora := _p.camera.global_position
		var d := Lei.sguardo(medusa, ora)
		check(d.distance_to(ora if giro else ero) < 0.3, "dopo l'ultima nota ti riconosce: è già dove sei" if giro else "prima dello show è curiosa: guarda dov'eri un momento fa")
		await _fisica(50)
		check(Lei.sguardo(medusa, _p.camera.global_position).distance_to(ora) < 0.3, "       e poi ti ritrova")
	Lei.umore = CervelloLei.Umore.BAMBOLA
	_p.teleport(Vector3(30, 0.05, -12))
	_p.look_at_point(medusa.get_eye_position() + Vector3(0, 0, 40))
	await _fisica(150)
	Lei.sguardo(medusa, _p.camera.global_position)
	_p.teleport(Vector3(33, 0.05, -12))
	_p.look_at_point(medusa.get_eye_position())
	await _fisica(150)
	check(Lei.sguardo(medusa, _p.camera.global_position).x < 30.5, "la bambola: finché la guardi non si muove")

	print("6. Le tre sagome della minaccia")
	var ap := medusa.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var ricordi := preload("res://scripts/game/stato_lei.gd")
	Lei._sfide_risposte = ricordi.sfide
	medusa.global_position = Vector3(30, 0, -20)
	_p.teleport(Vector3(30, 0.05, -12))
	check(Lei.sagoma(ap) == 0, "da lontano si allunga")
	_p.teleport(Vector3(30, 0.05, -17.5))
	check(Lei.sagoma(ap) == -1, "da vicino, senza motivo, decide il turno")
	medusa.global_position.y = 1.2
	check(Lei.sagoma(ap) == 1, "sopra di te fa il ragno")
	ricordi.sfidata()
	check(Lei.sagoma(ap) == 2 and Lei.sagoma(ap) == 1, "l'hai sfidata: sta ferma e scatta, una volta per sfida")
	var prima := &""
	var uguali := 0
	for k in 12:
		var clip := MedusaAffacciata.clip_da_suonare(ap, MedusaAffacciata.MINACCE[0])
		uguali += int(clip == prima)
		prima = clip
	check(uguali == 0, "mai la stessa due volte di fila")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
