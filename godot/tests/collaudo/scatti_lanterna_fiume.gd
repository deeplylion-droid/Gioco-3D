extends Node
## Il corridoio del fiume con la lanterna e l'ombra vera (visione «bambini e squalo», intervento 2): prima del clic, dopo il
## clic da lontano e da 6 m, la lanterna rimasta davanti al disegno. Si costruisce solo il corridoio (RisalitaGioco._scala_fiume
## fuori dall'albero), non tutta la risalita: un giro dura poco più di un minuto.
## Uso: ... --script res://tests/run.gd -- res://tests/collaudo/scatti_lanterna_fiume.gd <cartella> [basso]

const RIS := preload("res://scripts/risalita/risalita_gioco.gd")
var _cartella := ""
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatto(nome: String, da: Vector3, a: Vector3, attesa := 14) -> void:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("solo=") and not nome.begins_with(q.substr(5)):
			return
	cam.look_at_from_position(da, a, Vector3.UP)
	await _frames(attesa)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_cartella.path_join(nome + ".jpg"), 0.93)
	print("scatto ", nome, " ", Time.get_ticks_msec() / 1000, " s")


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	_cartella = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(_cartella)
	if OS.get_cmdline_user_args().has("basso"):
		Grafica.imposta_preset(&"basso")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var scena := Node3D.new()
	var env := WorldEnvironment.new()
	env.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	env.environment.sdfgi_enabled = false
	env.environment.volumetric_fog_enabled = false
	env.environment.ssil_enabled = false
	env.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(env)
	cam = Camera3D.new()
	cam.fov = 75.0
	scena.add_child(cam)
	# il corridoio e basta
	var ris = RIS.new()
	ris._mat_cemento = ris._materiale("Concrete042C", 2.5)
	ris._mat_lamiere = ris._materiale("MetalPlates013", 2.0)
	ris._mat_pericolo = ris._materiale("PaintedMetal016", 0.6)
	ris._mat_giallo = ris._materiale("PaintedMetal006", 1.0)
	ris._mat_pav = load("res://assets/fiume_lento/mat_cemento.tres")
	ris._materiali_strisce()
	ris._corpo = StaticBody3D.new()
	ris.add_child(ris._corpo)
	var mk := Node3D.new()
	mk.name = "Marker"
	ris.add_child(mk)
	ris._scala_fiume()
	for c in ris.get_children():
		ris.remove_child(c)
		if c is ObloLei:
			continue
		scena.add_child(c)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	var b := scena.find_child("BambinoCorridoioFiume", true, false) as BambinoSfuggita
	b.set_process(false)     # (il tempo lo decide questo script)
	var Y := b.position.y
	var x := b.position.x - 0.1
	var occhi := func(z: float) -> Vector3: return Vector3(x - 0.1, Y + 1.62, z)
	var a := Vector3(x, Y + 1.05, b.position.z)
	await _scatto("1_prima_del_clic", occhi.call(52.5), a, 25)
	b.call(&"_clic")
	b.bambino.guarda_qui = occhi.call(60.0)
	await get_tree().create_timer(2.0).timeout
	await _scatto("2_clic_da_14m", occhi.call(52.5), a)
	await _scatto("3_da_6m", occhi.call(61.0), a)
	await _scatto("3b_da_4m", occhi.call(63.0), a)
	cam.fov = 38.0
	await _scatto("5_viso", occhi.call(63.6), Vector3(x + 0.1, Y + 0.85, b.position.z))
	cam.fov = 58.0
	await _scatto("6_cartolina", Vector3(x - 0.25, Y + 1.45, 62.9), Vector3(x + 0.05, Y + 1.12, b.position.z), 24)
	cam.fov = 75.0
	b.bambino.visible = false
	await _scatto("4_il_disegno", occhi.call(63.5), a)
	get_tree().quit(0)
