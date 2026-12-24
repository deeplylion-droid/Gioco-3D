extends Node
## Scatti delle rapide da sole, col renderer vero. Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 \
##     --script res://tests/run.gd -- res://tests/scatti_rapide.gd <cartella> [viste, con la virgola] [preset]
const VISTE := {   # occhio, mira, quota del sole, campo
	"cart1": [Vector3(10.6, 2.2, -1.2), Vector3(30.0, 1.9, 4.6), 4.2, 75.0],
	"galleria": [Vector3(6.4, 2.0, 3.2), Vector3(30.0, 3.2, 6.6), 5.0, 75.0],
	"pozza_a": [Vector3(14.7, 1.65, 0.2), Vector3(17.6, -0.9, -4.0), 3.2, 75.0],
	"bivio": [Vector3(31.4, 1.1, -0.2), Vector3(41.0, 0.4, 7.4), 1.8, 75.0],
	"cengia": [Vector3(32.1, 2.6, 9.4), Vector3(39.5, -0.6, 10.6), 1.3, 75.0],
	"gola": [Vector3(30.6, -0.1, 24.0), Vector3(36.5, 0.0, 17.0), 0.6, 75.0],
	"alto": [Vector3(2.0, 24.0, 34.0), Vector3(23.0, -2.0, 9.0), 4.2, 70.0],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var cart := a[0]
	var quali: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray(["cart1"])
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[2] if a.size() > 2 else "alto")
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	r.add_child(we)
	var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	if z.sole == null:
		await z.pronta
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.make_current()
	if "alto" in quali:
		z.guscio.get_node("Soffitto").visible = false
	for n in quali:
		var v: Array = VISTE[n]
		z.sole.metti(v[2])
		cam.fov = float(Grafica.valore("fov"))
		cam.look_at_from_position(v[0], v[1])
		for i in 10:
			await get_tree().process_frame
			z._process(1.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cart.path_join(n + ".jpg"), 0.92)
		print("salvato ", n)
	get_tree().quit()
