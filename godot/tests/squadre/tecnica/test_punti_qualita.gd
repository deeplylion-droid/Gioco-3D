extends Node
## La prova della qualità ([QualitaAutomatica]) guarda i punti pesanti della sala con una camera che conosce solo il motore: sullo schermo si
## vede quello che c'è lì, per gli script la camera resta sempre quella del giocatore, e alla fine si torna ai suoi occhi.
## CI: {"vulkan": true}
## Uso: xvfb-run ... godot --path godot --rendering-driver vulkan --script res://tests/run.gd -- res://tests/squadre/tecnica/test_punti_qualita.gd

const SALA := "res://scenes/sala_principale.tscn"
var _falliti := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.risoluzione_dinamica.set_process(false)
	get_window().size = Vector2i(320, 180)
	var sala := Node3D.new()
	get_tree().root.add_child(sala)
	sala.scene_file_path = SALA      # (dopo: chi monta la regia della sala la riconosce da qui quando entra)
	get_tree().current_scene = sala
	var cam := Camera3D.new()
	sala.add_child(cam)
	cam.position = Vector3(100, 0, 0)
	cam.current = true
	_palla(sala, cam.position, Color.BLUE)
	for p: Array in QualitaAutomatica.PUNTI[SALA]:
		_palla(sala, p[0], Color.RED)
	for i in 4:
		await get_tree().process_frame
	controlla(await _colore() == "blu", "prima si vede dagli occhi del giocatore")
	Grafica.valori["qualita_provata"] = false
	QualitaAutomatica.tutti_i_punti = true
	var q := QualitaAutomatica.avvia(get_tree())
	var visti := {}
	var sempre_lui := true
	while is_instance_valid(q) and not q.is_queued_for_deletion():
		visti[await _colore()] = true
		sempre_lui = sempre_lui and get_viewport().get_camera_3d() == cam
	controlla(visti.has("rosso"), "durante la prova si guardano i punti pesanti %s" % str(visti.keys()))
	controlla(sempre_lui, "e per gli script la camera è sempre quella del giocatore")
	for i in 3:
		await get_tree().process_frame
	controlla(await _colore() == "blu", "finita la prova si torna ai suoi occhi")
	print("RISULTATO: %s" % ("tutto bene" if _falliti == 0 else "%d falliti" % _falliti))
	get_tree().quit(mini(_falliti, 1))


## Una palla di colore pieno, vista da dentro.
func _palla(dove: Node, centro: Vector3, colore: Color) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.flip_faces = true
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colore
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	dove.add_child(mi)
	mi.position = centro


func _colore() -> String:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var c := im.get_pixel(im.get_width() / 2, im.get_height() / 2)
	return "rosso" if c.r > 2.0 * c.b else "blu" if c.b > 2.0 * c.r else str(c)


func controlla(vero: bool, cosa: String) -> void:
	print("  %s %s" % ["ok  " if vero else "FALLITO", cosa])
	_falliti += int(not vero)
