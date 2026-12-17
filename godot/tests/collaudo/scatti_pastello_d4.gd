extends Node
## Scatti del pastello di D4 (accanto alla porta di servizio in cima alla scaletta del bacino), dal motore e non
## schiariti: uno ravvicinato e basso (si vede che appoggia sul grigliato) e uno dagli occhi del giocatore in piedi
## davanti al disegno. Stampa dove sta il pastello rispetto al foglio e al bordo del grigliato.
## Uso (sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/collaudo/scatti_pastello_d4.gd <cartella>

## L'altezza degli occhi del giocatore in piedi sopra il pavimento (m).
const OCCHI := 1.6

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	var f := cartella.path_join(nome + ".jpg")
	get_viewport().get_texture().get_image().save_jpg(f, 0.92)
	print("scatto -> ", f)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	cartella = args[1] if args.size() > 1 else "user://scatti_pastello_d4"
	DirAccess.make_dir_recursive_absolute(cartella)
	var s := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate()
	add_child(s)
	for i in 60:
		await get_tree().process_frame
	var d4 := s.find_child("StoriaD4", true, false) as Node3D
	var pa := d4.find_child("Pastello", true, false) as Node3D
	var avanti := d4.global_basis.z.normalized()
	var terra := pa.global_position.y
	print("D4 centro ", d4.global_position, ", davanti ", avanti, "; pastello ", pa.global_position,
			", davanti al muro %.2f m, di lato %.2f m dal centro del foglio" % [(pa.global_position - d4.global_position).dot(avanti),
			(pa.global_position - d4.global_position).dot(d4.global_basis.x.normalized())])
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	var cam_g := s.find_children("*", "Camera3D", true, false)
	for c in cam_g:
		if (c as Camera3D).environment:
			cam.environment = (c as Camera3D).environment
			cam.attributes = (c as Camera3D).attributes
			break
	# dagli occhi del giocatore, in piedi a 1,2 m davanti al disegno
	var occhio := d4.global_position + avanti * 1.2
	occhio.y = terra + OCCHI
	cam.global_position = occhio
	cam.look_at(d4.global_position.lerp(pa.global_position, 0.6), Vector3.UP)
	for i in 30:
		await get_tree().process_frame
	_scatta("d4_dagli_occhi")
	# ravvicinato e basso: 30 cm davanti e un po' di lato, 6 cm sopra il grigliato
	var lato := d4.global_basis.x.normalized()
	cam.fov = 45.0
	cam.global_position = pa.global_position + avanti * 0.30 + lato * 0.10 + Vector3.UP * 0.06
	cam.look_at(pa.global_position, Vector3.UP)
	for i in 30:
		await get_tree().process_frame
	_scatta("d4_pastello_vicino")
	get_tree().quit()
