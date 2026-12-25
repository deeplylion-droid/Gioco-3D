extends Node
## Gli scatti della traversata nella sala vera, presa a pezzi (tests/collaudo/parti_sala.gd): stesse luci, stessa RegiaLuce,
## stessa bambola del gioco. Con la variabile BANCO la scena resta aperta e rilegge shader e traversata.gd a ogni richiesta.
## Prima: python3 tools/apertura/sala_ridotta.py godot/tests/apertura/tmp/sala_ridotta.tscn <i rami di PARTI>
## Uso: tools/scatto_sicuro.sh res://tests/apertura/scatti_traversata.gd <cartella> <t,t,...> [viste] [preset]

const PARTI := ["Sala", "LuciSala", "Vasca", "Piscina/Pozza", "Piscina/AcquaPozza", "Vasche", "Mascotte", "CieloSala",
	"Gioco/Campana", "Gioco/SogliaSala"]
## La sala ridotta (tools/apertura/sala_ridotta.py, coi rami di PARTI): la scena vera carica tutte le zone e non entra in 15 GB.
const SALA := "res://tests/apertura/tmp/sala_ridotta.tscn"
const VISTE := {
	"soglia": [Vector3(0.0, 1.6, 17.6), Vector3(0.0, 6.4, -3.0)],
	"dritto": [Vector3(0.0, 1.6, 17.6), Vector3(0.0, 2.0, 0.0)],
	"ovest": [Vector3(3.2, 1.6, 8.6), Vector3(-7.0, 3.2, -0.5)],
	"sotto": [Vector3(4.5, 1.6, 6.5), Vector3(-2.0, 12.0, -7.0)],
	"viso": [Vector3(-0.5, 1.6, 14.6), Vector3(0.1, 1.9, 11.2)],
	"bordo": [Vector3(-5.6, 1.6, 7.4), Vector3(-5.6, 0.0, 5.0)],
}
var _parti


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[4] if a.size() > 4 else "alto")
	Grafica.imposta("antialiasing", 2)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	seed(7)
	_parti = (load("res://tests/collaudo/parti_sala.gd") as GDScript).new()
	_parti.raggio = 24.0
	await _parti.carica(get_tree(), PARTI, SALA, true)
	var radice: Node3D = _parti.radice
	var p: Player = _parti.giocatore
	p.input_enabled = false
	p.set_physics_process(false)
	if p.water_pack:
		p.water_pack.set_equipped(false, false)
	for c in p.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var soglia := radice.get_node(^"Gioco/SogliaSala") as SogliaSala
	soglia.posa(9.0)
	soglia.set_process(false)
	var lamp := radice.get_node(^"Vasca/Sfarfallio")
	if lamp.has_method(&"turn_on"):
		lamp.call(&"turn_on", true)
	(radice.get_node(^"LuciSala") as LookSala).tempesta.automatica = false
	radice.get_node(^"Gioco/Campana").set(&"tenuta", true)
	print("pronto a %d s" % (Time.get_ticks_msec() / 1000))
	await _giro(a[2].split(","), (a[3] if a.size() > 3 else "soglia").split(","), a[1])
	print("BANCO pronto")
	var banco := OS.get_environment("BANCO")
	while banco != "":
		if FileAccess.file_exists(banco):
			var r := FileAccess.get_file_as_string(banco).strip_edges().split(" ")
			DirAccess.remove_absolute(banco)
			if r[0] == "fine":
				break
			await _giro(r[0].split(","), r[1].split(","), r[2])
			print("BANCO pronto")
		await get_tree().create_timer(0.3).timeout
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	if banco != "":     # (all'uscita con llvmpipe a volte resta appeso, col render.lock in mano)
		OS.kill(OS.get_process_id())
	get_tree().quit()


func _giro(tempi: PackedStringArray, viste: PackedStringArray, cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	var radice: Node3D = _parti.radice
	var p: Player = _parti.giocatore
	for f in ["cupola_sommersa", "cascata", "nastro_lei"]:
		var q := "res://shaders/apertura/%s.gdshader" % f
		var testo := FileAccess.get_file_as_string(q)
		if (load(q) as Shader).code != testo:      # (riscriverlo uguale ricompila tutto: due minuti e gigabyte)
			(load(q) as Shader).code = testo
	var forma := GDScript.new()
	forma.source_code = FileAccess.get_file_as_string("res://scripts/apertura/traversata.gd").replace("class_name Traversata", "")
	if forma.reload() != OK:
		print("BANCO errore nello script")
		return
	var tr: Node3D = forma.new()
	_parti.sempre = [tr] as Array[Node]
	radice.add_child(tr)
	tr.bambola = radice.get_node(^"Vasca/Medusa")
	tr.prepara(radice.get_node(^"Sala"), radice.get_viewport().find_world_3d().environment)
	tr.set_process(false)
	var orme: Node3D = Traversata.impronte(radice) if "bordo" in viste else null
	for v in viste:
		var c: Array = VISTE[v]
		p.global_position = c[0] - Vector3.UP * p.stand_eye_height
		p.reset_physics_interpolation()
		var d: Vector3 = c[1] - c[0]
		p.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		_parti.accendi(c[0], Vector3(0.0, 4.0, -2.0))
		for x in tempi:
			# (la testa di lei e il banco luci sfumano nel tempo: ci si arriva a passi)
			var da := maxf(float(x) - 1.2, 0.0)
			for i in 5:
				tr.vai_a(lerpf(da, float(x), i / 4.0))
				RegiaLuce._process(0.6)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var file := cartella.path_join("%s_%05.2f.jpg" % [v, float(x)])
			img.save_jpg(file, 0.93)
			img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			print("salvato ", file, " media %.1f a %d ms" % [img.get_pixel(0, 0).get_luminance() * 255.0, Time.get_ticks_msec()])
	tr.finisci()
	tr.free()
	if orme:
		orme.free()
