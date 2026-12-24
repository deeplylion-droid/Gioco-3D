extends Node
## Le API comuni della squadra meccaniche: SensoDiLei, WaterMix.VIVA, LanternaViva (curve), WaterHitbox a classi,
## RispostaBersaglio.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_api_meccaniche.gd

var _ok := 0
var _ko := 0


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


func _bersaglio(c: WaterHitbox.Classe) -> WaterHitbox:
	var b := WaterHitbox.new()
	b.classe = c
	add_child(b)
	return b


func _run() -> void:
	print("— acqua viva")
	var m := WaterMix.mescola({}, 10.0, WaterMix.pura(WaterMix.VIVA), 10.0)
	check(is_equal_approx(WaterMix.litri(m, 20.0, WaterMix.VIVA), 10.0), "10 litri chiari e 10 suoi: 10 litri di acqua viva")
	m = WaterMix.schiarisci(m, 20.0, WaterMix.VIVA, 4.0)
	check(is_equal_approx(WaterMix.litri(m, 20.0, WaterMix.VIVA), 6.0), "ne muoiono 4: ne restano 6, il resto è chiara")
	check(WaterMix.schiarisci(m, 20.0, WaterMix.VIVA, 9.0).is_empty(), "morta tutta: acqua chiara")
	check(WaterMix.VIVA != WaterMix.ROSA, "la sua acqua non è il rosa delle pozze")

	print("— lanterna")
	check(LanternaViva.energia(0.0) == 0.0 and is_equal_approx(LanternaViva.energia(20.0), 2.8), "energia da 0 a 2,8")
	check(absf(LanternaViva.portata(10.0) - 5.03) < 0.02, "con 10 litri arriva a cinque metri")
	check(LanternaViva.battiti(0.0) == 55.0 and LanternaViva.battiti(1.0) == 140.0, "da 55 a 140 battiti")
	check(LanternaViva.onda(0.12) > 0.98 and LanternaViva.onda(0.8) < 0.01, "due colpi e poi il riposo")

	print("— di che materia è")
	for c in [["M_amb_parete", &"piastrella"], ["M_amb_alfa_grata", &"grata"], ["M_amb_vetro_oblo", &"vetro"], ["lamiere_rivettate", &"metallo"],
			["M_prop_paperella_gigante", &"gomma"], ["M_det_asciugamano_tinta_rosa", &"tessuto"], ["cemento_bagnato", &"cemento"],
			["M_amb_tsc_rosso", &"gomma"], ["hq_quadro_elettrico", &"metallo"], ["M_pelle", &"lei"], ["piscina_e_1_griglia", &"grata"],
			["cordolo_cs_col", &"piastrella"], ["pavimento_bagnato", &"piastrella"], ["Boh", &""]]:
		check(Superfici.dal_nome(c[0]) == c[1], "%s è %s (%s)" % [c[0], c[1], Superfici.dal_nome(c[0])])

	print("— bersagli")
	var b := _bersaglio(WaterHitbox.Classe.TENUTA)
	var visti: Array = []
	var fatti := [0]
	b.progresso.connect(func(k: float) -> void: visti.append(k))
	b.riuscito.connect(func() -> void: fatti[0] += 1)
	b.receive_water(1.5, Vector3.ZERO, Vector3.FORWARD, {WaterMix.VIVA: 1.0})
	check(visti.size() == 1 and is_equal_approx(visti[0], 0.5), "tenuta: 1,5 litri su 3 fanno mezzo progresso, subito")
	check(WaterMix.frazione(b.miscuglio, WaterMix.VIVA) == 1.0, "il bersaglio sa che acqua è")
	await _fisica(62)
	check(absf(b.litri - 0.5) < 0.05, "perde un litro al secondo (%.2f)" % b.litri)
	for i in 30:
		b.receive_water(0.1, Vector3.ZERO, Vector3.FORWARD)
	check(fatti[0] == 1 and b.avanzamento() == 1.0, "riuscito una volta sola")
	b.riarma()
	check(b.avanzamento() == 0.0 and not b.fatto, "riarmato")
	var l := _bersaglio(WaterHitbox.Classe.LIBERO)
	l.progresso.connect(func(_k: float) -> void: fatti[0] += 100)
	l.receive_water(5.0, Vector3.ZERO, Vector3.FORWARD)
	check(fatti[0] == 1 and l.total_received == 5.0, "libero: solo water_hit, come prima")

	print("— risposta")
	var t := _bersaglio(WaterHitbox.Classe.TOCCO)
	var r := RispostaBersaglio.new()
	r.corpo = Node3D.new()
	add_child(r.corpo)
	r.corpo.position = Vector3(1, 2, 3)
	var luce := OmniLight3D.new()
	add_child(luce)
	luce.light_energy = 0.2
	r.luci = [luce]
	t.add_child(r)
	var quando := [-1]
	r.scattato.connect(func() -> void: quando[0] = Engine.get_physics_frames())
	t.receive_water(0.3, Vector3.ZERO, Vector3.FORWARD)
	await get_tree().process_frame
	await get_tree().process_frame
	check(luce.light_energy > 0.6 and r.corpo.position != Vector3(1, 2, 3), "entro due tick trema e si accende")
	var ora := Engine.get_physics_frames()
	t.receive_water(0.4, Vector3.ZERO, Vector3.FORWARD)
	await _fisica(20)
	check(quando[0] - ora >= 3 and quando[0] - ora <= 6, "lo scatto dopo 60 ms di silenzio (%d tick)" % (quando[0] - ora))
	await _fisica(20)
	check(r.corpo.position == Vector3(1, 2, 3), "poi torna fermo al suo posto")

	print("— il richiamo")
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	suolo.add_child(cs)
	add_child(suolo)
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await _fisica(80)
	check(SensoDiLei.richiamo() == 0.0, "fermo al buio: zero (%.2f, %s)" % [SensoDiLei.richiamo(), SensoDiLei.causa()])
	Input.action_press("move_forward")
	await _fisica(60)
	check(is_equal_approx(SensoDiLei.richiamo(), 0.15), "camminando 0,15 (%.2f)" % SensoDiLei.richiamo())
	Input.action_press("sprint")
	await _fisica(60)
	check(is_equal_approx(SensoDiLei.richiamo(), 0.45) and SensoDiLei.causa() == &"corsa", "di corsa 0,45 (%.2f)" % SensoDiLei.richiamo())
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await _fisica(90)
	check(SensoDiLei.richiamo() == 0.0, "ti fermi: svanisce")
	SensoDiLei.rumore(Vector3(0, 0, -30), 0.9, &"campana", 1.0)
	SensoDiLei.tieni(&"luce", Vector3.ZERO, SensoDiLei.forza_luce(10.0))
	check(absf(SensoDiLei.segno(&"luce") - 0.55) < 0.001, "dieci litri scoperti 0,55")
	check(absf(SensoDiLei.forza_luce(10.0, 1.0) - 0.055) < 0.001, "coperti un decimo")
	check(SensoDiLei.causa() == &"campana" and SensoDiLei.dove().z == -30.0, "il più forte è la campana, laggiù")
	check(SensoDiLei.sentito_da(Vector3(0, 0, 2)).causa == &"luce", "ma a chi è vicino a te arriva di più la luce")
	check(SensoDiLei.sentito_da(Vector3(0, 0, 2), Callable(), true).valore == 0.0, "col solo udito, da lontano, niente")
	SensoDiLei.difficolta = 0.6
	check(absf(SensoDiLei.segno(&"campana") - 0.54) < 0.001, "in Storia sente il 60%")
	SensoDiLei.difficolta = 1.0
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
