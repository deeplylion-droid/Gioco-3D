extends Node
## Il riscaldamento degli shader non ferma la schermata (0.8.2; l'utente sulla 0.8.1: «è tutto scattoso e non va avanti»). Col renderer vero
## (in CI quello software) si contano le pipeline che nascono mentre si disegna, cioè quelle che fermano il fotogramma: preparando prima
## nei thread devono essere quasi zero, e molte meno di prima. Senza schermo si prova solo il tetto: quando il resto è pronto si finisce.
## Uso: xvfb-run -a -s "-screen 0 320x180x24" godot --path godot --rendering-driver vulkan --resolution 320x180 \
##        --script res://tests/run.gd -- res://tests/test_riscaldamento_nei_thread.gd [materiali=30]

var _ok := 0
var _ko := 0
var _quanti := 30


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("materiali="):
			_quanti = int(a.trim_prefix("materiali="))
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok   " if c else "FALLITO", cosa])


func _conta() -> Array:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))]


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	RiscaldamentoShader.senza_squadre = true
	RiscaldamentoShader.senza_lei = true
	_antialiasing()
	await _dopo()
	await _tetto()
	if RenderingServer.get_rendering_device() != null:
		# (materiali diversi nei due giri: le pipeline già fatte non si rifanno)
		var tutti := RiscaldamentoShader.materiali()
		RiscaldamentoShader.nei_thread = false
		var prima := await _giro(tutti.slice(0, _quanti), "come nella 0.8.1")
		RiscaldamentoShader.nei_thread = true
		var dopo := await _giro(tutti.slice(_quanti, _quanti * 2), "prima nei thread")
		check(dopo[0] <= maxi(int(prima[0] * 0.15), 2), "disegnando nascono %d pipeline che fermano il fotogramma (prima %d)" % [dopo[0], prima[0]])
		check(dopo[1] == 0, "e nei fotogrammi in cui si disegna qualcosa di nuovo non ne parte nessuna nei thread (%d)" % dopo[1])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


## [pipeline nate disegnando, pipeline messe in coda in un fotogramma in cui la camera guarda i pezzi]
func _giro(mat: Array, nome: String) -> Array:
	var r := RiscaldamentoShader.new()
	RiscaldamentoShader.col_tetto = false
	r._materiali_dati.assign(mat)
	add_child(r)
	var p := _conta()
	var draw := 0
	var insieme := 0
	var fuori := 0
	var fot := 0
	var lungo := 0.0
	var t0 := Time.get_ticks_usec()
	var inizio := Time.get_ticks_msec()
	while not r.concluso and Time.get_ticks_msec() - inizio < 420000:
		# (le scale della risoluzione dinamica si disegnano in una vista loro, con la loro camera: due pipeline, una volta)
		var guarda: bool = r._camera_prova != null and is_instance_valid(r._camera_prova) and absf(r._camera_prova.rotation.y) < 0.1 and r.pezzo != "scale"
		await get_tree().process_frame
		var ora := _conta()
		draw += ora[1] - p[1]
		if guarda and r._camera_prova != null and is_instance_valid(r._camera_prova) and absf(r._camera_prova.rotation.y) < 0.1:
			insieme += ora[0] - p[0]
		else:
			fuori += ora[0] - p[0]
		p = ora
		fot += 1
		lungo = maxf(lungo, (Time.get_ticks_usec() - t0) / 1000.0)
		t0 = Time.get_ticks_usec()
		if r.fatti >= r.totale:
			break
	print("  %s: %d materiali, %d fotogrammi, %.1f s; pipeline disegnando %d, in coda guardando %d, nei thread fuori vista %d; il fotogramma più lungo %.0f ms" % [nome,
			mat.size(), fot, (Time.get_ticks_msec() - inizio) / 1000.0, draw, insieme, fuori, lungo])
	RiscaldamentoShader.col_tetto = true
	r.queue_free()
	await get_tree().process_frame
	return [draw, insieme]


## Il motore prepara in anticipo per l'antialiasing e le ombre scritti nel progetto: devono essere quelli della finestra, con ogni preset. Fino
## alla 0.8.1 il progetto diceva MSAA 4x e i preset SMAA: le pipeline dei materiali nuovi nascevano tutte disegnandoli.
func _antialiasing() -> void:
	var prima := String(Grafica.valore("preset"))
	for nome in Grafica.PRESET_NOMI:
		Grafica.applica_preset(nome)
		var vp := get_tree().root
		check(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) == int(vp.msaa_3d), "preset %s: il motore prepara per l'antialiasing che si usa (%d)" % [nome, vp.msaa_3d])
		check(bool(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/atlas_16_bits")) == vp.positional_shadow_atlas_16_bits,
				"preset %s: e per le ombre che si usano" % nome)
	Grafica.applica_preset(prima)


## Il resto è pronto: si finisce entro la coda, qualunque cosa manchi.
func _tetto() -> void:
	var r := RiscaldamentoShader.new()
	r._materiali_dati.assign(range(4000).map(func(_i: int) -> Material: return StandardMaterial3D.new()))
	add_child(r)
	var t0 := Time.get_ticks_msec()
	r.basta_poco = true
	# (in fotogrammi e non in secondi: il tetto si guarda fra un fotogramma e l'altro, e sul renderer lento uno può durare dei secondi. Il pezzo
	# più lungo che non lo guarda sono i gradini della risoluzione, una dozzina di fotogrammi)
	var oltre := 0
	while not r.concluso and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > maxf(RiscaldamentoShader.ALMENO_S, RiscaldamentoShader.CODA_S) * 1000.0:
			oltre += 1
	var s := (Time.get_ticks_msec() - t0) / 1000.0
	check(r.concluso and oltre <= 20, "con 4000 materiali e il resto pronto finisce in %.1f s, %d fotogrammi dopo il tetto (al più 20)" % [s, oltre])
	check(is_equal_approx(r.avanzamento(), 1.0), "e l'avanzamento è arrivato in fondo")
	r.queue_free()
	await get_tree().process_frame
	var dopo := get_tree().root.get_node_or_null(^"RiscaldamentoDopo")
	if RenderingServer.get_rendering_device() != null:
		check(dopo != null and not dopo._coda.is_empty(), "quelli rimasti vanno avanti in gioco, senza disegnare")
	if dopo:
		dopo.queue_free()


## I materiali rimasti: fermi finché c'è la schermata di caricamento (la sala si legge coi thread liberi), poi uno per volta, e via.
func _dopo() -> void:
	var vera := get_tree().current_scene
	var finta := Node3D.new()
	finta.scene_file_path = RiscaldamentoDopo.CARICAMENTO
	get_tree().root.add_child(finta)
	get_tree().current_scene = finta
	var resto: Array[Material] = []
	for i in 4:
		resto.append(StandardMaterial3D.new())
	RiscaldamentoDopo.prosegui(get_tree(), resto)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1000:
		await get_tree().process_frame
	var d := get_tree().root.get_node_or_null(^"RiscaldamentoDopo") as RiscaldamentoDopo
	check(d != null and d._coda.size() == 4, "finché si carica i materiali rimasti stanno fermi")
	finta.scene_file_path = "res://scenes/sala_principale.tscn"
	t0 = Time.get_ticks_msec()
	var sbagliati := 0
	var prima := 4
	while is_instance_valid(d) and Time.get_ticks_msec() - t0 < 30000:
		var pronto := not d._da_segnare and d._segno < 0
		await get_tree().process_frame
		if is_instance_valid(d) and d._coda.size() < prima:
			sbagliati += 1 if prima - d._coda.size() > 1 or (prima < 4 and not pronto and d._segno >= 0) else 0
			prima = d._coda.size()
	check(prima == 0 and sbagliati == 0, "in gioco uno per volta, il prossimo quando i thread hanno finito")
	check(not is_instance_valid(d), "e finiti se ne va (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().current_scene = vera
	finta.free()
