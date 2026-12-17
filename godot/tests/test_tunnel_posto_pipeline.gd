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
## controllato da un altro thread: se il principale si blocca scrive KO e chiude il processo.
## Uso (sotto il render.lock): xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan \
##     --resolution 1280x720 --script res://tests/run.gd -- res://tests/test_tunnel_posto_pipeline.gd

const RITARDO := 400
const LIMITE := 90
const GIRI := 4
const MATERIALI := 24

var _ok := 0
var _ko := 0
var _guardia := Thread.new()
var _scadenza := 0
var _caso := ""
var _finito := false
var _seme := 0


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


func _sorveglia() -> void:
	while not _finito:
		OS.delay_msec(250)
		if _scadenza > 0 and Time.get_ticks_msec() > _scadenza:
			print("  KO    BLOCCATO: il thread principale è fermo da più di %d s in: %s" % [LIMITE, _caso])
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
	for giro in GIRI:
		_caso = "giro %d: i compiti del tunnel tengono i posti, materiali nuovi in vista, disegnati e liberati subito" % giro
		print(_caso)
		_scadenza = Time.get_ticks_msec() + LIMITE * 1000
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
		RenderingServer.force_draw(false)
		# subito la liberazione: i materiali e gli shader con le compilazioni ancora in coda
		for mi in mesh:
			mi.material_override = null
			mi.queue_free()
		mesh.clear()
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		# i compiti del tunnel finiscono girando i fotogrammi
		var f := 0
		while f < 60 * 30 and t.facce_in_corso():
			await get_tree().process_frame
			f += 1
		t._costruendo = false
		remove_child(t)
		t.free()
		_scadenza = 0
		check(true, "il principale non si ferma: disegni e liberazioni in %.0f ms, poi i compiti del tunnel finiti in %d fotogrammi" % [ms, f])
	SalaSottomarino.ritardo_compiti_test = 0
	print("PIPELINE compilate: [draw %d, specialization %d, surface %d, mesh %d]" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH)])
	_finito = true
	_guardia.wait_to_finish()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
