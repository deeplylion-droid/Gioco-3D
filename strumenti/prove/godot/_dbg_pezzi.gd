extends Node
## Locale: i pezzi del riscaldamento col renderer vero, con OcchioVuoto acceso come nel gioco: quanti fotogrammi, quante pipeline guardando.
func _ready() -> void:
	_run.call_deferred()


func _solo(r: RiscaldamentoShader, quale: String) -> void:
	while not r.concluso:
		await get_tree().process_frame
	r.concluso = false
	var sv := SubViewport.new()
	sv.size = Vector2i(64, 64)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RiscaldamentoShader.copia_viewport(sv, get_viewport())
	r.add_child(sv)
	var luci: Array[Light3D] = [DirectionalLight3D.new(), OmniLight3D.new(), SpotLight3D.new()]
	for l in luci:
		l.position = Vector3(0.5, 1.5, 1.5)
		sv.add_child(l)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	sv.add_child(cam)
	cam.current = true
	r._luci.assign(luci)
	r._camera_prova = cam
	await r.call(quale, sv)
	r.concluso = true


func _conta() -> Array:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))]


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "alto")
	RiscaldamentoShader.senza_squadre = true
	RiscaldamentoShader.senza_lei = OS.get_environment("SENZA_LEI") == "1"
	RiscaldamentoShader.col_tetto = false
	if OS.get_environment("OCCHIO") != "0":
		OcchioVuoto.apri(get_tree())
	for i in 3:
		await get_tree().process_frame
	var r := RiscaldamentoShader.new()
	r._materiali_dati.assign([StandardMaterial3D.new()])
	var solo := OS.get_environment("SOLO")
	if solo != "":
		# (un pezzo solo, in un mondo suo)
		RiscaldamentoShader.senza_lei = true
	add_child(r)
	if solo != "":
		_solo.call_deferred(r, solo)
	var p := _conta()
	var t0 := Time.get_ticks_msec()
	var per := {}
	var ordine := []
	var u := Time.get_ticks_usec()
	while (not r.concluso or (solo != "" and not per.has("oblò: tutto insieme"))) and Time.get_ticks_msec() - t0 < int(OS.get_environment("LIMITE_MS")):
		var nome := r.pezzo
		var guarda: bool = r._camera_prova != null and is_instance_valid(r._camera_prova) and absf(r._camera_prova.rotation.y) < 0.1
		await get_tree().process_frame
		var ora := _conta()
		guarda = guarda and r._camera_prova != null and is_instance_valid(r._camera_prova) and absf(r._camera_prova.rotation.y) < 0.1
		if not per.has(nome):
			per[nome] = {"fot": 0, "draw": 0, "guarda": 0, "peggio": 0, "thread": 0, "ms": 0.0, "lungo": 0.0}
			ordine.append(nome)
		var d: Dictionary = per[nome]
		var ms := (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		var blocca: int = ora[1] - p[1] + (ora[0] - p[0] if guarda else 0)
		d["fot"] += 1
		d["draw"] += ora[1] - p[1]
		d["guarda" if guarda else "thread"] += ora[0] - p[0]
		d["peggio"] = maxi(d["peggio"], blocca)
		d["ms"] += ms
		d["lungo"] = maxf(d["lungo"], ms)
		p = ora
	for n in ordine:
		var d: Dictionary = per[n]
		print("RISULTATO %-26s %3d fotogrammi %6.1f s, il più lungo %5.0f ms | disegnando %d, guardando %d, nei thread %d | il peggiore %d" % [n, d["fot"], d["ms"] / 1000.0, d["lungo"], d["draw"], d["guarda"], d["thread"], d["peggio"]])
	print("RISULTATO %s in %.1f s" % ["finito" if r.concluso else "INTERROTTO", (Time.get_ticks_msec() - t0) / 1000.0])
	Game.esci(0)
