extends Node
## L'occhio della pausa: il modello vero di lei (Vasca/Medusa della sala, coi materiali bagnati), a un palmo dal vetro, al
## buio, con la sua luce. Quattro riquadri da 640: guarda in alto, in mezzo e in basso (la voce scelta), e a occhio chiuso;
## tools/caricamento/occhio_pausa.py li mette insieme in assets/ui/pausa/occhio.webp. Lo sfoca lo shader (acqua_pausa).
## Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 640x640x24" godot --path godot --rendering-driver vulkan --resolution 640x640 \
##     --fixed-fps 30 --script res://tests/run.gd -- res://scenes/ui/pausa/registra_occhio.gd <cartella>

const SALA := "res://scenes/sala_principale.tscn"
@export var distanza := 0.62
@export var fov := 42.0


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		if not is_inside_tree():
			return
		await get_tree().process_frame


func _run() -> void:
	var cartella := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.post_processing_visibile(false)
	var tutta := (load(SALA) as PackedScene).instantiate()
	var lei := tutta.get_node(^"Vasca/Medusa") as MedusaAffacciata
	lei.get_parent().remove_child(lei)
	lei.owner = null
	tutta.free()
	lei.gocce = false
	lei.transform = Transform3D.IDENTITY
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.42, 0.5)
	env.ambient_light_energy = 0.10
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = env
	scena.add_child(we)
	scena.add_child(lei)
	await _frames(20)
	var occhio := lei.get_eye_position()
	var dir := lei.get_eye_direction()
	dir.y = 0.0
	dir = dir.normalized()
	var cam := Camera3D.new()
	cam.fov = fov
	cam.near = 0.02
	scena.add_child(cam)
	cam.global_position = occhio + dir * distanza
	cam.look_at(occhio)
	cam.make_current()
	var lato := cam.global_basis.x
	# la sua luce, da sotto e di fianco (è lei che la porta), e un filo di freddo dall'altro lato
	for l in [[occhio + dir * 0.32 - Vector3.UP * 0.42 + lato * 0.30, Color(1.0, 0.30, 0.62), 1.5, 1.6],
			[occhio + dir * 0.5 + Vector3.UP * 0.55 - lato * 0.55, Color(0.55, 0.85, 1.0), 0.55, 2.0]]:
		var o := OmniLight3D.new()
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		scena.add_child(o)
		o.global_position = l[0]
	var bersaglio := lei.get(&"_bersaglio") as Node3D
	lei.set_process(false)     # (il bersaglio lo muoviamo noi)
	for g in [["su", 0.34], ["mezzo", 0.0], ["giu", -0.34]]:
		bersaglio.global_position = occhio + dir * 0.9 - lato * 0.62 + Vector3.UP * float(g[1])
		await _frames(24)
		await _salva(cartella.path_join(String(g[0]) + ".png"))
	bersaglio.global_position = occhio + dir * 0.9 - lato * 0.3
	lei.set_process(true)
	lei.chiudi_occhio(3.0)
	await _frames(30)
	await _salva(cartella.path_join("chiuso.png"))
	print("SCATTI FINITI occhio ", occhio, " dir ", dir)
	get_tree().quit()


func _salva(f: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)
