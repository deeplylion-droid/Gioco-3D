extends Node
## Scatti delle due grate con catena e lucchetto degli ambienti tecnici (correzione del collaudo della 0.5.0: la catena
## abbraccia due sbarre sopra il traverso, il lucchetto ha l'arco dentro i due capi e il corpo appoggiato al traverso).
## Per ognuna: dagli occhi del giocatore in piedi davanti (1,5 m), e da vicino davanti, di fianco, da sopra e da sotto;
## ogni vista al buio com'è lì e con una lampada accanto alla camera. Non schiariti.
## Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/collaudo/scatti_grata_lucchetto.gd <cartella>

const LIVELLO := "res://scenes/tecnici/tecnici.tscn"
## Le grate: nome, il centro del corpo del lucchetto nel modello del raccordo (Godot: x, z Blender, −y Blender), verso
## fuori (dalla parte del giocatore) e la direzione lungo il traverso.
const GRATE := [
	["c2", Vector3(44.55, 10.14, 5.889), Vector3(0, 0, -1), Vector3(1, 0, 0)],
	["interni", Vector3(43.464, 8.34, -7.80), Vector3(-1, 0, 0), Vector3(0, 0, -1)],
]

var cartella := "user://scatti_grata_lucchetto"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		cartella = args[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	_run.call_deferred()


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("scatto -> ", nome)


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	get_tree().change_scene_to_file(LIVELLO)
	await _fotogrammi(10)
	get_tree().paused = false
	var livello := get_tree().current_scene
	var p := GameState.player
	var hud := p.get_node_or_null(^"HUD") if p else null
	if hud:
		hud.visible = false
	var racc := livello.find_child("Raccordo", true, false) as Node3D
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.01
	livello.add_child(cam)
	var cam_g := get_viewport().get_camera_3d()
	if cam_g:
		cam.environment = cam_g.environment
		cam.attributes = cam_g.attributes
	var lampada := OmniLight3D.new()
	lampada.omni_range = 4.0
	lampada.light_energy = 1.2
	lampada.light_color = Color(1.0, 0.93, 0.8)
	lampada.shadow_enabled = true
	cam.add_child(lampada)
	lampada.position = Vector3(0.12, 0.1, 0.0)
	for gr in GRATE:
		var nome: String = gr[0]
		var c := racc.to_global(gr[1])
		var fuori := (racc.global_basis * (gr[2] as Vector3)).normalized()
		var lungo := (racc.global_basis * (gr[3] as Vector3)).normalized()
		# il centro della catena: sopra il corpo del lucchetto, sul traverso
		var catena := c + Vector3.UP * 0.05 - fuori * 0.03
		var viste := [
			["occhi", c + fuori * 1.5 + Vector3.UP * (1.6 - 1.09), catena, 50.0],
			["davanti", c + fuori * 0.32 + Vector3.UP * 0.04, catena, 50.0],
			["fianco", catena + lungo * 0.3 + fuori * 0.08, catena, 50.0],
			["sopra", catena + Vector3.UP * 0.3 + fuori * 0.1, catena, 50.0],
			["sotto", c + Vector3.DOWN * 0.25 + fuori * 0.2, catena, 50.0],
		]
		for v in viste:
			cam.global_position = v[1]
			cam.look_at(v[2], Vector3.UP if absf((v[2] - v[1]).normalized().y) < 0.95 else lungo)
			cam.fov = v[3]
			cam.make_current()
			for luce in [false, true]:
				lampada.visible = luce
				await _fotogrammi(20)
				await _scatta("%s_%s_%s" % [nome, v[0], "lampada" if luce else "buio"])
	get_tree().quit()
