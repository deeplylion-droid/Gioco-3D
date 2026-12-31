extends Node
## Quando crede di essere sola (jilly-mente, sezione 4), col giocatore vero e la mente accesa:
## 1. chi sta zitto, con la lanterna coperta, la vede affiorare cantando; non prende mai; la paperella resta sul bordo;
## 2. chi fa rumore a metà (venti momenti diversi) la ferma, e prima che esca davvero passano almeno 3,5 s di avviso;
##    nessun giocattolo resta sospeso.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_scene_sole.gd

var _ok := 0
var _ko := 0
var _r: Node3D
var _p: Player
var _a: AcquaDiLei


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


func _lastra(da: Vector3, a: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = a - da
	cs.shape = f
	b.add_child(cs)
	b.position = (a + da) * 0.5
	_r.add_child(b)


## Da capo: la mente fresca, silenzio da mezzo minuto.
func _zitto(scena: String) -> void:
	Lei.azzera()
	Lei.guida[&"prova"] = &"sole" if scena == "il_sorriso" else true
	Lei.umore = CervelloLei.Umore.COMPAGNA
	Lei.cervello.scene = [{"id": scena, "zone": ["prova"], "durata": 20.0 if scena == "io_e_te" else 14.0}]
	Lei.cervello.tempo = 700.0
	Lei.cervello.ultimo_segno = 700.0
	Lei.cervello.ultima_uscita = 640.0
	Lei.cervello.ultima_attenzione = 640.0
	SensoDiLei.azzera()
	SensoDiLei.ascolta(self)


func _aspetta(f: AcquaDiLei.Fase, secondi: float) -> bool:
	for i in int(secondi * 60.0):
		if _a.fase == f:
			return true
		await get_tree().physics_frame
	return false


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	_r = Node3D.new()
	get_tree().root.add_child(_r)
	get_tree().current_scene = _r
	# una vasca di 7 m nel pavimento
	_lastra(Vector3(-30, -0.4, -30), Vector3(30, 0, -3.5))
	_lastra(Vector3(-30, -0.4, 3.5), Vector3(30, 0, 30))
	_lastra(Vector3(-30, -0.4, -3.5), Vector3(-3.5, 0, 3.5))
	_lastra(Vector3(3.5, -0.4, -3.5), Vector3(30, 0, 3.5))
	_lastra(Vector3(-4, -3, -4), Vector3(4, -2.6, 4))
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	_r.add_child(_p)
	await _fisica(5)
	_p.teleport(Vector3(0, 0.05, 11))
	await _fisica(3)
	_p.look_at_point(Vector3(0, 0.3, 0))
	_a = AcquaDiLei.new()
	_a.pelo = -0.22
	_a.letale = false
	_a.pausa_dopo = 0.2
	var m := Marker3D.new()
	_a.add_child(m)
	m.position = Vector3(0, -0.22, 1.1)
	var l: Array[Node3D] = [m]
	_a.punti_uscita = l
	_r.add_child(_a)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(3)
	Lei.zona = &"prova"
	Lei.guida[&"prova"] = true

	print("1. Zitto fino in fondo")
	for scena in ["il_sorriso", "io_e_te"]:
		_zitto(scena)
		Lei.specchio(&"s0", &"prova", _a, m, {}, [Vector3(0, 0, 9)])
		var su := await _aspetta(AcquaDiLei.Fase.AFFIORA, 12.0)
		check(su and _a.fase_canto == &"arriva", "%s: affiora cantando" % scena)
		var sorriso := 0.0
		var secondi := 0.0
		while _a.fase == AcquaDiLei.Fase.AFFIORA and secondi < 40.0:
			sorriso = maxf(sorriso, AcquaDiLei._lei.vivo.sorriso_clip if AcquaDiLei._lei.vivo else 0.0)
			await get_tree().physics_frame
			secondi += 1.0 / 60.0
		check(secondi > 12.0 and secondi < 30.0 and (sorriso > 0.5 or scena == "io_e_te"), "dura %.0f s, sorride (%.1f), e se ne va da sola" % [secondi, sorriso])
		check(Lei.cervello.sole_viste.has(scena), "consumata: non torna")
		await _fisica(30)
	var papere := _a.find_children("PaperellaColFilo*", "", true, false)
	check(papere.size() == 1 and absf((papere[0] as Node3D).global_position.y) < 0.06, "la paperella col filo arancione resta sul bordo (%d)" % papere.size())
	for q in papere:
		q.free()

	print("2. Colta sul fatto")
	var corto := 100.0
	var male := 0
	var viste := 0
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for giro in 20:
		_zitto("io_e_te")
		Lei.specchio(&"s0", &"prova", _a, m, {}, [Vector3(0, 0, 9)])
		if not await _aspetta(AcquaDiLei.Fase.AFFIORA, 12.0):
			continue
		viste += 1
		await _fisica(r.randi_range(5, 1000))
		if _a.fase != AcquaDiLei.Fase.AFFIORA:
			continue
		SensoDiLei.rumore(_p.global_position, 0.9, &"metallo", 1.0)
		var avviso := 0.0
		var visto := false
		for i in 1200:
			await get_tree().physics_frame
			if _a.fase in [AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO]:
				avviso += 1.0 / 60.0
				visto = true
			elif _a.fase == AcquaDiLei.Fase.ESCE:
				corto = minf(corto, avviso)
				break
			elif visto and _a.fase == AcquaDiLei.Fase.LONTANA:
				break
		male += _a.find_children("PaperellaColFilo*", "", true, false).size()
		_a.respingi()
		await _aspetta(AcquaDiLei.Fase.LONTANA, 30.0)
	check(viste >= 18, "venti volte da capo (%d)" % viste)
	check(corto >= 3.45 and corto < 99.0, "colta, l'avviso resta intero (il più corto %.2f s)" % corto)
	check(male == 0, "nessun giocattolo resta in giro (%d)" % male)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
