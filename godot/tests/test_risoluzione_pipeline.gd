extends Node
## Col renderer vero: scendere e risalire di tutti i gradini della RisoluzioneDinamica non compila pipeline che fermano il
## fotogramma ("surface" e "draw"), in un mondo piccolo con l'ambiente della sala, un materiale opaco, uno trasparente e la pelle di
## lei (SSS), e il fotogramma dopo il cambio non dura più di tre volte uno normale (senza RiscaldamentoShader.riscalda_scale il primo
## cambio ne durava dieci: con «senza_riscaldamento» si vede che il test se ne accorge). Va lanciato con MESA_SHADER_CACHE_DISABLE=true: con
## la cache del driver sul disco dal secondo giro gli scatti non si vedono più.
## Uso: xvfb-run -a -s "-screen 0 320x180x24" godot --path godot --rendering-driver vulkan --resolution 320x180 \
##        --script res://tests/run.gd -- res://tests/test_risoluzione_pipeline.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _conta() -> Array:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))]


## Il fotogramma più lungo (ms) in [param n] fotogrammi.
func _fotogrammi(n: int) -> float:
	var peggio := 0.0
	for i in n:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		peggio = maxf(peggio, (Time.get_ticks_usec() - t) / 1000.0)
	return peggio


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	if RenderingServer.get_rendering_device() == null:
		printerr("  FALLITO serve il renderer vero")
		get_tree().quit(1)
		return
	Grafica.applica_preset("alto")
	var mondo := Node3D.new()
	add_child(mondo)
	var we := WorldEnvironment.new()
	we.environment = (load(RiscaldamentoShader.AMBIENTE) as Environment).duplicate()
	mondo.add_child(we)
	var luce := OmniLight3D.new()
	luce.shadow_enabled = true
	luce.position = Vector3(1, 2, 1)
	mondo.add_child(luce)
	var trasparente := StandardMaterial3D.new()
	trasparente.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trasparente.albedo_color.a = 0.5
	var materiali: Array = [StandardMaterial3D.new(), trasparente, load("res://assets/models/medusa/medusa_pelle_bagnata.tres")]
	for i in materiali.size():
		var mi := MeshInstance3D.new()
		mi.mesh = SphereMesh.new()
		mi.material_override = materiali[i]
		mi.position = Vector3(i * 1.2 - 1.2, 0, -3)
		mondo.add_child(mi)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.make_current()
	Grafica.aggiorna_environment()
	var r := Grafica.risoluzione_dinamica
	r.set_process(false)
	r._calcola_gradini()
	await _fotogrammi(40)
	# come dietro la schermata di caricamento (RiscaldamentoShader)
	if not OS.get_cmdline_user_args().has("senza_riscaldamento"):
		await RiscaldamentoShader.riscalda_scale(self, get_viewport())
	# (ogni gradino sposta anche il mip delle texture, e il renderer software della CI la prima volta ricompila per questo ogni shader con delle
	# texture: 150-250 ms che una scheda vera non ha, misurati col solo scarto. Si fa prima, e qui sotto si misura solo il cambio)
	get_viewport().texture_mipmap_bias = -0.1
	await _fotogrammi(4)
	get_viewport().texture_mipmap_bias = 0.0
	await _fotogrammi(12)
	var fermo := await _fotogrammi(15)
	print("fermo: fotogramma più lungo %.0f ms" % fermo)
	var giri := range(1, r.gradini.size()) + range(r.gradini.size() - 2, -1, -1)
	for g: int in giri:
		var prima := _conta()
		r._vai(g)
		var ms := await _fotogrammi(12)
		var ora := _conta()
		var d := [ora[0] - prima[0], ora[1] - prima[1], ora[2] - prima[2], ora[3] - prima[3]]
		check(d[0] == 0 and d[1] == 0 and d[2] == 0 and ms < fermo * 3.0 + 50.0, "gradino %d %s: surface %d, draw %d, canvas %d (in sottofondo %d), fotogramma più lungo %.0f ms" % [
				g, r.gradini[g], d[0], d[1], d[2], d[3], ms])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
