extends Node
## Il pelo che s'inclina verso di lei (build di stupore, interfaccia 3): con la sua acqua nella tanica il liquido si alza
## dalla sua parte, comunque ti giri; oltre 14 m niente, vicina di più; con l'acqua chiara niente; quando la tanica si spegne
## torna dritto in due decimi e passa; la nave lo fa pendere anche senza di lei. Con una cartella come argomento fa anche il
## foglio delle otto direzioni (con xvfb e Vulkan).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_tubicino.gd [cartella]

const PLAYER := "res://scenes/player/player.tscn"


## Fa le veci di AcquaDiLei: quello che leggono Nave, la tanica e il tubicino.
class LeiFinta extends Node3D:
	var vicinanza := 1.0
	var pelo := NAN
	var fase := AcquaDiLei.Fase.LONTANA
	var punto_luce: Vector3:
		get: return global_position


var _ok := 0
var _ko := 0
var _p: Player
var _g: ReservoirGauge
var _lei: LeiFinta


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _aspetta(s: float) -> void:
	# (si disegna solo per gli scatti: col renderer software aspettare disegnando costa minuti)
	RenderingServer.render_loop_enabled = false
	for i in int(s * 60.0):
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


## Gradi con cui il pelo pende verso [param dir] (positivi: il liquido è più alto da quella parte).
func _pende(dir: Vector3) -> float:
	return rad_to_deg(asin(clampf(-_g.su.dot(dir.normalized()), -1.0, 1.0)))


func _run() -> void:
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	_stanza(scena)
	_p = (load(PLAYER) as PackedScene).instantiate()
	scena.add_child(_p)
	_p.global_position = Vector3(0, 0.05, 0)
	_lei = LeiFinta.new()
	_lei.add_to_group(&"lei_nell_acqua")
	scena.add_child(_lei)
	_lei.global_position = Vector3(3, 0, 0)
	await _aspetta(0.5)
	_p.add_item(&"zaino_pompa")
	_p.water_pack.set_equipped(true, false)
	_g = _p.find_children("*", "ReservoirGauge", true, false)[0]
	await _tieni({WaterMix.VIVA: 1.0})
	_p.look_at_point(Vector3(0, 1.6, -10))
	await _aspetta(2.5)

	check(absf(_g.su.length() - 1.0) < 0.01, "il pelo ha una direzione")
	check(_pende(Vector3.RIGHT) > 25.0, "lei a destra, a 3 m: più alto a destra (%.0f°)" % _pende(Vector3.RIGHT))
	var arg := OS.get_cmdline_user_args()
	if arg.size() > 1:
		await _foglio(arg[1])
	_lei.global_position = Vector3(-3, 0, 0)
	await _aspetta(3.0)
	check(_pende(Vector3.LEFT) > 25.0, "passa a sinistra: più alto a sinistra")
	_p.look_at_point(Vector3(0, 1.6, 10))
	await _aspetta(3.0)
	check(_pende(Vector3.LEFT) > 25.0, "mi volto, e pende sempre verso di lei")
	_lei.global_position = Vector3(-9, 0, 0)
	await _tieni({WaterMix.VIVA: 1.0})
	await _aspetta(3.0)
	var medio := _pende(Vector3.LEFT)
	check(medio > 14.0 and medio < 35.0, "a 9 m meno, ma si legge (%.0f°)" % medio)
	_lei.global_position = Vector3(-15, 0, 0)
	await _aspetta(3.0)
	check(absf(_pende(Vector3.LEFT)) < 3.0, "oltre 14 m niente")

	_lei.global_position = Vector3(3, 0, 0)
	await _tieni({})
	await _aspetta(3.0)
	check(absf(_pende(Vector3.RIGHT)) < 3.0, "con l'acqua chiara la tanica non sa niente di lei")
	await _tieni({WaterMix.VIVA: 1.0})
	await _aspetta(3.0)
	check(_g.tirato > 0.9, "con la sua di nuovo sì")
	_lei.fase = AcquaDiLei.Fase.SILENZIO
	LanternaViva.annuncia(1.5)   # (la lanterna legge gli specchi veri, AcquaDiLei: a lei finta serve l'annuncio)
	await _aspetta(0.4)
	check(_g.tirato < 0.05, "quando sta per uscire la tanica si spegne e il pelo la lascia andare")
	_lei.queue_free()
	await _aspetta(3.0)
	check(_pende(Vector3.RIGHT) < 3.0, "senza di lei è a piombo")
	Nave.imposta_forza(1.0, 0.0)
	Nave.ferma_a(1.0)
	await _aspetta(3.0)
	check(_g.su.distance_to(-Nave.giu) < 0.03 and Nave.gradi > 1.5, "la nave pende e il pelo con lei (%.1f°)" % Nave.gradi)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _tieni(mix: Dictionary) -> void:
	_p.water_pack.set_tank_amount(_p.water_pack.tank_capacity * 0.55)
	_p.water_pack.set_water_mix(mix)
	await get_tree().process_frame


func _foglio(cartella: String) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	for i in 8:
		var a := i * TAU / 8.0
		_lei.global_position = Vector3(sin(a) * 3.5, 0, -cos(a) * 3.5)
		await _tieni({WaterMix.VIVA: 1.0})
		await _aspetta(1.8)
		for k in 6:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if i == 2:
			img.save_jpg(cartella.path_join("tubicino_intero.jpg"), 0.9)
		img.get_region(Rect2i(620, 330, 400, 390)).save_jpg(cartella.path_join("tubicino_%d.jpg" % i), 0.92)
	await _tieni({})
	await _aspetta(1.0)
	for k in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().get_region(Rect2i(620, 330, 400, 390)).save_jpg(cartella.path_join("tubicino_chiara.jpg"), 0.92)
	await _tieni({WaterMix.VIVA: 1.0})


func _stanza(scena: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.33, 0.32)
	m.roughness = 0.6
	for b in [[Vector3(0, -0.25, 0), Vector3(14, 0.5, 14)], [Vector3(0, 1.5, -5), Vector3(14, 3.5, 0.3)], [Vector3(-5, 1.5, 0), Vector3(0.3, 3.5, 14)]]:
		var corpo := StaticBody3D.new()
		corpo.collision_layer = Layers.WORLD
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		(c.shape as BoxShape3D).size = b[1]
		corpo.add_child(c)
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		(mi.mesh as BoxMesh).size = b[1]
		mi.material_override = m
		corpo.add_child(mi)
		scena.add_child(corpo)
		corpo.global_position = b[0]
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.004, 0.005, 0.008)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.3, 0.4, 0.5)
	we.environment.ambient_light_energy = 0.12
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	scena.add_child(we)
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.25, 0.15)
	o.light_energy = 1.6
	o.omni_range = 8.0
	scena.add_child(o)
	o.global_position = Vector3(-2.5, 2.6, -3.5)
