extends Node
## Lo script delle luci bianche riscritto dà le stesse luci di quello di prima? Accende tutti e due sulla stessa scena, senza schermo, e
## confronta quello che toccano: luci e materiali, uno per uno. Stampa anche quanto ci mettono.
## Uso: prova.sh <squadra> confronto_lb 170 --fps 60 confronto_luci_bianche.gd <script di prima, percorso assoluto> <scena>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	var sc := GDScript.new()
	sc.source_code = FileAccess.get_file_as_string(a[1]).replace("class_name VarianteLuci\n", "")
	if sc.reload() != OK:
		print("RISULTATO: 1 falliti (lo script di prima non compila)")
		get_tree().quit(1)
		return
	var vecchio: Node = sc.new()
	add_child(vecchio)
	RenderingServer.frame_pre_draw.disconnect(vecchio.applica)
	RenderingServer.frame_post_draw.disconnect(vecchio.ripristina)
	RenderingServer.frame_pre_draw.disconnect(LuciBianche.applica)
	RenderingServer.frame_post_draw.disconnect(LuciBianche.ripristina)
	vecchio.set_process(false)
	LuciBianche.set_process(false)
	var s: Node = (load(a[2]) as PackedScene).instantiate()
	get_tree().root.add_child(s)
	var t := [0, 0, 0, 0]
	var diversi := 0
	for i in 200:
		await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		vecchio._process(0.016)
		var t1 := Time.get_ticks_usec()
		LuciBianche._process(0.016)
		var t2 := Time.get_ticks_usec()
		if i < 100:
			continue
		t[0] += t1 - t0
		t[1] += t2 - t1
		t0 = Time.get_ticks_usec()
		vecchio.applica()
		t1 = Time.get_ticks_usec()
		var suoi := _foto(vecchio)
		t2 = Time.get_ticks_usec()
		vecchio.ripristina()
		t[2] += Time.get_ticks_usec() - t2 + t1 - t0
		t0 = Time.get_ticks_usec()
		LuciBianche.applica()
		t1 = Time.get_ticks_usec()
		var miei := _foto(LuciBianche)
		t2 = Time.get_ticks_usec()
		LuciBianche.ripristina()
		t[3] += Time.get_ticks_usec() - t2 + t1 - t0
		for k in suoi:
			if not is_equal_approx(float(suoi[k]), float(miei.get(k, -1.0))):
				diversi += 1
				if diversi < 12:
					print("  diverso: ", instance_from_id(k), " prima ", suoi[k], " adesso ", miei.get(k))
		diversi += absi(miei.size() - suoi.size())
		if i == 199:
			print("luci e materiali toccati: %d prima, %d adesso; raccolti: luci %d e %d, materiali %d e %d; forse lampade %d su %d" % [suoi.size(), miei.size(), vecchio._luci.size(),
					LuciBianche._luci.size(), vecchio._materiali.size(), LuciBianche._materiali.size(), LuciBianche._forse.size(), LuciBianche._geometrie.size()])
	print("microsecondi a fotogramma: _process %d -> %d, prima e dopo il disegno %d -> %d" % [t[0] / 100, t[1] / 100, t[2] / 100, t[3] / 100])
	print("RISULTATO: %d falliti" % diversi)
	get_tree().quit()


## Quello che si vede adesso: l'energia di ogni luce e l'emissione di ogni materiale raccolto.
func _foto(v: Node) -> Dictionary:
	var d := {}
	for l: Light3D in v._luci:
		if is_instance_valid(l):
			d[l.get_instance_id()] = l.light_energy
	for m: BaseMaterial3D in v._materiali:
		d[m.get_instance_id()] = m.emission_energy_multiplier
	return d
