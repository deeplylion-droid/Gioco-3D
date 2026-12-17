extends Node3D
## Test (solo con un renderer vero, Vulkan; senza schermo non compila pipeline e passa sempre): i compiti del tunnel che
## hanno bisogno del thread principale non devono tenere il posto a bassa priorità del pool mentre il renderer aspetta
## una compilazione di pipeline in sottofondo (seconda ipotesi del coordinatore del 17 dicembre sul blocco della
## candidata 0.5.0: in Godot 4.4+ le pipeline in sottofondo si compilano in compiti a bassa priorità, e il renderer,
## dentro il suo mutex, li aspetta con wait_for_task_completion quando un disegno o la liberazione di uno shader ne ha
## bisogno subito).
## Qui: i compiti del tunnel in ritardo apposta (tengono i posti e poi chiedono il principale); sul principale tanti
## materiali nuovi mai disegnati messi in vista (le loro pipeline vanno in sottofondo), un fotogramma, e subito la
## liberazione dei materiali e degli shader con le compilazioni ancora in coda; poi ancora force_draw. Limite di tempo
## controllato da un altro thread: se il principale si blocca (nessuna tappa nuova da LIMITE s) scrive KO e chiude il
## processo. Tutti i lavori del tunnel stanno in un compito solo (SalaSottomarino._Fila): al più un thread del pool è
## tenuto ad aspettare il principale, e una compilazione in coda trova sempre un thread. Nella CI gira anche col pool a
## 2 thread (override.cfg), il caso che con sei compiti insieme si bloccava. PRIMA=1: compiti a bassa priorità, si
## deve ancora bloccare (il test vede il difetto).
## Uso (sotto il render.lock): xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan \
##     --resolution 1280x720 --script res://tests/run.gd -- res://tests/test_tunnel_posto_pipeline.gd

const RITARDO := 400
## Il limite della guardia per tappa (s): un blocco vero dura per sempre, quindi largo (un runner lento non fa un rosso
## falso); una tappa sopra LENTA s resta verde ma si scrive in chiaro.
const LIMITE := 240
const LENTA := 90
## I giri (GIRI=n per cambiarli: nella CI il caso col pool a 2 thread ne fa 2).
var _giri := int(OS.get_environment("GIRI")) if OS.get_environment("GIRI").is_valid_int() else 4
const MATERIALI := 24

var _ok := 0
var _ko := 0
var _guardia := Thread.new()
var _scadenza := 0
var _caso := ""
var _finito := false
var _seme := 0
var _ultima_tappa := ""
var _t_giro := 0
var _t_tappa := 0
## Il massimo di compiti del tunnel aperti insieme visto a ogni tappa e a ogni fotogramma (deve restare 1: _Fila).
var _max_compiti := 0


## Una tappa del giro: stampa il tempo dall'inizio del giro e sposta in avanti il limite della guardia.
func _tappa(nome: String) -> void:
	var ora := Time.get_ticks_msec()
	if _t_tappa > 0 and ora - _t_tappa > LENTA * 1000:
		print("    tappa lenta: %d s (da «%s» a «%s»)" % [(ora - _t_tappa) / 1000, _ultima_tappa, nome])
	_t_tappa = ora
	_ultima_tappa = nome
	_max_compiti = maxi(_max_compiti, SalaSottomarino.compiti_in_corso())
	print("    tappa %s: %d ms dall'inizio del giro" % [nome, Time.get_ticks_msec() - _t_giro])
	_scadenza = Time.get_ticks_msec() + LIMITE * 1000


func _ready() -> void:
	_guardia.start(_sorveglia)
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


## Nel thread della guardia: il limite conta da l'ultima tappa (_tappa), non dall'inizio del giro: distingue il
## principale FERMO (nessuna tappa nuova da LIMITE s) da un giro solo lungo (compilazioni lente su un runner lento).
func _sorveglia() -> void:
	while not _finito:
		OS.delay_msec(250)
		if _scadenza > 0 and Time.get_ticks_msec() > _scadenza:
			print("  KO    BLOCCATO: il thread principale è fermo da più di %d s dopo la tappa «%s», in: %s" % [LIMITE, _ultima_tappa, _caso])
			print("RISULTATO: %d controlli ok, %d falliti (bloccato)" % [_ok, _ko + 1])
			OS.kill(OS.get_process_id())
			return


## Un materiale con uno shader mai visto (una costante diversa ogni volta: un'altra pipeline da compilare).
func _materiale_nuovo() -> ShaderMaterial:
	_seme += 1
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled%s;
uniform float k = %d.0;
void fragment() {
	ALBEDO = vec3(fract(k * 0.137), fract(k * 0.071 + UV.x), fract(k * 0.013 + UV.y));
	ROUGHNESS = fract(k * 0.29);
	EMISSION = vec3(fract(k * 0.5)) * 0.1;
}
""" % [", unshaded" if _seme % 3 == 0 else "", _seme]
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _run() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 0, 6)
	cam.current = true
	var luce := DirectionalLight3D.new()
	luce.shadow_enabled = true
	add_child(luce)
	for f in 5:
		await get_tree().process_frame
	SalaSottomarino.ritardo_compiti_test = RITARDO
	# (PRIMA=1: i compiti del tunnel a bassa priorità come prima della correzione, per vedere il blocco)
	SalaSottomarino.compiti_bassa_priorita_test = OS.get_environment("PRIMA") == "1"
	print("compiti del tunnel a %s priorità" % ("bassa" if SalaSottomarino.compiti_bassa_priorita_test else "alta"))
	var mt: int = ProjectSettings.get_setting("threading/worker_pool/max_threads", -1)
	print("processori: %d; thread del pool: %s; posti a bassa priorità: %s" % [OS.get_processor_count(),
			mt if mt > 0 else OS.get_processor_count(), ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3)])
	for giro in _giri:
		_caso = "giro %d: i compiti del tunnel tengono i posti, materiali nuovi in vista, disegnati e liberati subito" % giro
		print(_caso)
		_t_giro = Time.get_ticks_msec()
		_t_tappa = 0
		_tappa("inizio")
		var t := SalaSottomarino.new()
		add_child(t)
		t._costruendo = true
		t._avvia_involucri()
		var mesh: Array[MeshInstance3D] = []
		for i in MATERIALI:
			var mi := MeshInstance3D.new()
			mi.mesh = SphereMesh.new() if i % 2 == 0 else BoxMesh.new()
			mi.material_override = _materiale_nuovo()
			mi.position = Vector3((i % 6) - 2.5, (i / 6) - 1.5, 0)
			add_child(mi)
			mesh.append(mi)
		var t0 := Time.get_ticks_usec()
		# un fotogramma vero e un disegno forzato: le pipeline nuove vanno in sottofondo
		await get_tree().process_frame
		_tappa("primo fotogramma")
		RenderingServer.force_draw(false)
		_tappa("force_draw")
		# subito la liberazione: i materiali e gli shader con le compilazioni ancora in coda
		for mi in mesh:
			mi.material_override = null
			mi.queue_free()
		mesh.clear()
		await get_tree().process_frame
		_tappa("liberazione")
		RenderingServer.force_draw(false)
		await get_tree().process_frame
		_tappa("dopo la liberazione")
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		# i compiti del tunnel finiscono girando i fotogrammi
		var f := 0
		while f < 60 * 30 and t.facce_in_corso():
			await get_tree().process_frame
			_max_compiti = maxi(_max_compiti, SalaSottomarino.compiti_in_corso())
			f += 1
		_tappa("compiti finiti")
		t._costruendo = false
		remove_child(t)
		t.free()
		_scadenza = 0
		check(true, "il principale non si ferma: disegni e liberazioni in %.0f ms, poi i compiti del tunnel finiti in %d fotogrammi" % [ms, f])
	SalaSottomarino.ritardo_compiti_test = 0
	check(_max_compiti == 1, "mai più di un compito del tunnel in corso nello stesso momento (al più %d)" % _max_compiti)
	print("PIPELINE compilate: [draw %d, specialization %d, surface %d, mesh %d]" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH)])
	_finito = true
	_guardia.wait_to_finish()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
