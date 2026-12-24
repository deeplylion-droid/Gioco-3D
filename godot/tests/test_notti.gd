extends Node
## Una luna per ogni notte (build di stupore, interfaccia, sezione 4): dodici coppie di date (stessa sera, oltre
## mezzanotte, oltre le cinque, ora legale, un anno, orologio indietro); il posto sul muro (libero, piatto, dentro 2,6 m, mai
## su un muro ingombro o in un vano); la rosa solo dalla settima e solo con l'acqua a quattro metri; le lune restano nella
## partita; quale foto per quante notti; la foto non è mai nera e la lucina va nel punto più buio.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_notti.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


## Secondi unix di una data scritta con l'ora di casa, a [param bias] minuti da Greenwich.
func _t(data: String, bias: int) -> float:
	return float(Time.get_unix_time_from_datetime_string(data)) - bias * 60


func _run() -> void:
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	print("Le notti")
	for r in [["2026-12-24T21:00:00", "2026-12-24T23:30:00", 60, 0, "la stessa sera"],
			["2026-12-24T23:00:00", "2026-12-25T01:30:00", 60, 0, "oltre mezzanotte è ancora la stessa sera"],
			["2026-12-24T23:00:00", "2026-12-25T04:59:00", 60, 0, "fino alle cinque"],
			["2026-12-24T23:00:00", "2026-12-25T05:01:00", 60, 1, "dopo le cinque è passata una notte"],
			["2026-12-25T02:00:00", "2026-12-25T12:00:00", 60, 1, "smesso alle due, ripreso a mezzogiorno"],
			["2026-12-25T06:00:00", "2026-12-25T22:00:00", 60, 0, "dalla mattina alla sera"],
			["2026-12-21T21:00:00", "2026-12-25T18:00:00", 60, 4, "da lunedì sera a venerdì"],
			["2026-12-18T21:00:00", "2026-12-25T21:00:00", 60, 7, "una settimana"],
			["2026-08-01T21:00:00", "2026-08-31T21:00:00", -300, 30, "un mese, in un altro fuso"],
			["2025-11-01T21:00:00", "2026-12-06T21:00:00", 60, 60, "quattrocento giorni: al massimo sessanta"],
			["2026-12-25T21:00:00", "2026-12-20T21:00:00", 60, 0, "orologio spostato indietro"]]:
		var n := Assenza.notti(_t(r[0], r[2]), _t(r[1], r[2]), r[2])
		check(n == r[3], "%s: %d" % [r[4], n])
	# l'ora legale: il fuso di adesso vale per tutte e due le date, un'ora in più o in meno non fa una notte
	check(Assenza.notti(_t("2026-10-24T21:00:00", 120), _t("2026-10-25T21:00:00", 60), 60) == 1, "il cambio dell'ora non aggiunge notti")
	check(Assenza.notti(0.0, 1000000.0) == 0, "un salvataggio vecchio, senza orologio: nessuna")

	print("Quale foto")
	check([0, 1, 2, 6, 7, 30].map(func(n): return FotoDiChiDorme.quale(n)) == [0, 1, 2, 2, 3, 3], "una notte, poi l'asciugamano, poi lei")

	print("Il posto sul muro")
	var scena := Node3D.new()
	scena.scene_file_path = "res://prova_lune.tscn"
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	_scatola(scena, Vector3(0, -0.25, 0), Vector3(20, 0.5, 20))
	var g := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	scena.add_child(g)
	g.global_position = Vector3(0, 0.02, 0)
	await _fisica(6)
	check(LuneSulMuro.disegna(g, 4) == null, "senza muri niente lune (e niente errori)")
	var muro := _scatola(scena, Vector3(1.6, 1.5, 0), Vector3(0.3, 3, 8))
	await _fisica(3)
	var l := LuneSulMuro.disegna(g, 4)
	check(l != null and l.quante == 4, "col muro a destra, quattro lune")
	check(absf(l.global_position.x - (1.45 - LuneSulMuro.DAL_MURO)) < 0.001 and l.global_basis.z.dot(Vector3.LEFT) > 0.999, "a tre millimetri dal muro, girate verso la stanza")
	check(absf(l.global_position.y - LuneSulMuro.ALTEZZE[0]) < 0.03, "all'altezza di chi è per terra")
	check(l.mesh.get_surface_count() == 1, "una mesh sola")
	var bb := l.mesh.get_aabb()
	check(bb.size.x <= LuneSulMuro.LARGO + 0.1 and bb.size.y <= LuneSulMuro.ALTO + 0.1, "dentro il foglio (%.2f x %.2f)" % [bb.size.x, bb.size.y])
	l.queue_free()
	var mobile := _scatola(scena, Vector3(1.3, 0.8, 0), Vector3(0.4, 1.6, 8))
	muro.queue_free()
	mobile.queue_free()
	var stretto := _scatola(scena, Vector3(-1.6, 1.5, 0), Vector3(0.3, 3, 0.9))
	await _fisica(3)
	check(LuneSulMuro.cerca_posto(g).is_empty(), "su un pilastro stretto non ci stanno")
	stretto.queue_free()
	var segno := Marker3D.new()
	segno.add_to_group(LuneSulMuro.GRUPPO)
	scena.add_child(segno)
	segno.global_position = Vector3(0, 0.9, 2)
	check((LuneSulMuro.cerca_posto(g)["posto"] as Transform3D).origin.is_equal_approx(segno.global_position), "un segnaposto messo a mano vince")
	segno.queue_free()

	print("La rosa")
	_scatola(scena, Vector3(1.6, 1.5, 0), Vector3(0.3, 3, 8))
	await _fisica(3)
	l = LuneSulMuro.disegna(g, 9)
	check(l != null and not l.con_rosa, "nove notti all'asciutto: tutte turchesi")
	var acqua := Node3D.new()
	acqua.add_to_group(&"water_sources")
	scena.add_child(acqua)
	acqua.global_position = Vector3(-1.5, 0, 0)
	check(not LuneSulMuro.disegna(g, 6).con_rosa, "sei notti con l'acqua vicina: ancora i bambini")
	check(LuneSulMuro.disegna(g, 9).con_rosa, "nove con l'acqua vicina: ce n'è una sua")
	acqua.queue_free()
	for n in [1, 2, 7, 13, 30, 60]:
		var m := LuneSulMuro._fila(n, false, LuneSulMuro.forme(n)[0])
		check(m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() == n * 6, "%d notti, %d lune" % [n, n])

	print("Restano per tutta la partita")
	var quante: int = Interfaccia.memoria["lune"].size()
	for c in scena.get_children():
		if c is LuneSulMuro:
			c.free()
	LuneSulMuro.rimetti(scena)
	check(scena.get_children().filter(func(c): return c is LuneSulMuro).size() == quante and quante >= 4, "dopo una ripartenza tornano tutte (%d)" % quante)

	print("La foto")
	var im := Image.create(96, 96, false, Image.FORMAT_RGB8)
	im.fill(Color(0.03, 0.02, 0.02))
	im.fill_rect(Rect2i(0, 0, 30, 96), Color(0.16, 0.03, 0.02))
	im.fill_rect(Rect2i(66, 0, 30, 96), Color(0.14, 0.03, 0.02))
	im.fill_rect(Rect2i(42, 36, 12, 24), Color(0.0, 0.0, 0.0))
	var d := FotoDelLuogo.prepara(im)
	var dove: Array = d["dove"]
	check(dove[0] > 0.40 and dove[0] < 0.60 and dove[1] > 0.35 and dove[1] < 0.66, "la lucina va nel vano buio (%s)" % str(dove))
	var media := 0.0
	for y in 96:
		for x in 96:
			media += im.get_pixel(x, y).get_luminance() / 9216.0
	check(media * 255.0 > 12.0, "e la foto non è mai nera (%.0f su 255)" % (media * 255.0))
	GameState.reset_progress()
	print("Il pastello dopo dieci minuti di pausa")
	check(PastelloCheRotola.rotola(g) == null or g.is_on_floor(), "solo coi piedi per terra")
	_scatola(scena, Vector3(0, -0.1, 0), Vector3(12, 0.2, 12))
	g.global_position = Vector3(0, 0.02, 0)
	await _fisica(30)
	var pa := PastelloCheRotola.rotola(g)
	check(pa != null, "rotola")
	if pa:
		var da := pa.global_position.distance_to(g.global_position)
		for i in 200:
			await get_tree().process_frame
		var a := pa.global_position.distance_to(g.global_position)
		check(da > 1.3 and a < 0.6 and absf(pa.global_position.y - PastelloCheRotola.RAGGIO) < 0.002, "da %.1f m fino ai piedi (%.2f m), appoggiato per terra" % [da, a])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _scatola(scena: Node3D, dove: Vector3, misure: Vector3) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Layers.WORLD
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = misure
	corpo.add_child(c)
	scena.add_child(corpo)
	corpo.global_position = dove
	return corpo
