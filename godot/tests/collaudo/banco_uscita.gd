extends "res://tests/collaudo/banco_acqua.gd"
## Lei vera (AcquaDiLei) che esce dalla vasca del banco: una striscia di scatti ogni PASSO fotogrammi da quando la testa
## sta per bucare il pelo, col tempo nel nome.
## Uso: RISOLUZIONE=640x360 tools/scatto_sicuro.sh res://tests/collaudo/banco_uscita.gd <cartella> [quanti] [passo]

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[1]
	var quanti := int(a[2]) if a.size() > 2 else 16
	var passo := int(a[3]) if a.size() > 3 else 4
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	UscitaBagnata.attiva = true
	_stanza(6.5)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Node3D
	p.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(p)
	p.global_position = Vector3(-1.2, 0.05, 2.6)
	p.visible = false
	var q := Marker3D.new()
	q.position = Vector3(0.6, _acqua.level, -1.6)
	add_child(q)
	var s := AcquaDiLei.new()
	s.punti_uscita = [q]
	s.letale = false
	s.avviso = 0.6
	s.spegnimento = 0.05
	s.silenzio = 0.5
	add_child(s)
	s._assicura_lei()
	var cam := _camera(Vector3(-1.3, 1.6, 2.9), Vector3(0.6, 1.5, -1.6))
	cam.make_current()
	for i in 3:
		await get_tree().process_frame
	GameState.player = p
	if a.size() > 4 and a[4] == "riflesso":
		await _riflesso(s, q, out)
		OS.kill(OS.get_process_id())
	print("chiamata ", s.chiama(q))
	var t := 0.0
	var l: LinguaAcqua = WaterManager.lingua
	while s.fase != AcquaDiLei.Fase.ESCE:
		await get_tree().process_frame
	for i in 4:
		t += 1.0 / 60.0
		await get_tree().process_frame
	while s._lei.get_eye_position().y < _acqua.level - 0.25 and t < 4.0:
		t += 1.0 / 60.0
		await get_tree().process_frame
	print("la testa è al pelo a %.2f s dall'uscita, uscita bagnata %s" % [t, l.uscita])
	for i in quanti:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("u_%02d_%.2f.jpg" % [i, t]), 0.92)
		print("salvato %.2f testa %.2f" % [t, s._lei.get_eye_position().y - _acqua.level])
		for k in passo:
			t += 1.0 / 60.0
			await get_tree().process_frame
	print("memoria massima del processo")
	OS.kill(OS.get_process_id())


## L'avviso intero (3,5 s) guardando giù nell'acqua dal bordo: il riflesso che la mostra prima.
func _riflesso(s: AcquaDiLei, q: Marker3D, out: String) -> void:
	UscitaBagnata.attiva = false
	DoppioAcqua.attivo = true
	s.avviso = 3.5
	s.spegnimento = 1.0
	_camera(Vector3(-0.9, 1.6, 2.35), Vector3(0.4, -0.1, -1.0)).make_current()
	s.chiama(q)
	var t := 0.0
	for quando in [0.4, 1.2, 2.2, 3.2, 3.45, 3.75]:
		while t < quando:
			t += 1.0 / 60.0
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("r_%.2f.jpg" % quando), 0.92)
		print("salvato %.2f stato %s doppio %s" % [quando, LinguaAcqua.stato_adesso(), WaterManager.lingua.doppio and WaterManager.lingua.doppio.in_corso])
	print("memoria massima del processo")
