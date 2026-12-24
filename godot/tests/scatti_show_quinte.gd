extends Node
## Scatti delle quinte dello show dagli occhi del giocatore, con la zona da sola (la sala intera non entra in memoria).
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720
##        --script res://tests/run.gd -- res://tests/scatti_show_quinte.gd <cartella> <nomi separati da virgole> [preset]

var out := ""
var zona: QuinteShow
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]
	var nomi: PackedStringArray = a[2].split(",")
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	var r := Node3D.new()
	r.name = "ProvaQuinte"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	r.add_child(we)
	Grafica.applica_tutto() if Grafica.has_method(&"applica_tutto") else null
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate()
	zona.position = QuinteShow.ORIGINE
	r.add_child(zona)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(p)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await fotogrammi(4)
	for n in nomi:
		if has_method(StringName("_" + n)):
			await call(StringName("_" + n))
	get_tree().quit()


func fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func metti(locale: Vector3, guarda: Vector3) -> void:
	p.teleport(zona.to_global(locale) + Vector3(0, 0.03, 0))
	p.look_at_point(zona.to_global(guarda))


func secondi(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func scatto(nome: String, attesa := 10) -> void:
	await fotogrammi(attesa)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(nome + ".jpg"), 0.92)
	print("scatto ", nome)


func _platea() -> void:
	zona.regola.faro.punta(zona.to_global(TeatroOmbre.passerella(0.75) + Vector3(0, 1, 0)), true)
	zona.regola.comincia(0)
	metti(Vector3(0.4, TeatroOmbre.PLATEA, 12.6), Vector3(0, 1.6, TeatroOmbre.TELO_Z))
	await scatto("platea", 24)


func _segni() -> void:
	for i in 3:
		zona.regola.comincia(i)
		metti(TeatroOmbre.passerella(OmbraEsca.SEGNI[i]), Vector3(zona.regola.x_ombra(zona.to_global(TeatroOmbre.passerella(OmbraEsca.SEGNI[i]))) * 0.75, 1.6, TeatroOmbre.TELO_Z))
		await secondi(1.6)
		await scatto("segno_%s" % ["a", "b", "c"][i], 12)


func _volo() -> void:
	# la pianta, a luci accese (solo per controllo)
	var o := DirectionalLight3D.new()
	o.rotation = Vector3(-1.2, 0.5, 0)
	zona.add_child(o)
	var c := Camera3D.new()
	c.fov = 75
	zona.add_child(c)
	c.position = Vector3(7.8, 7.0, 14.8)
	c.look_at(zona.to_global(Vector3(-1.5, 0, 0)))
	c.make_current()
	await scatto("volo", 12)
	c.position = Vector3(-7.8, 5.5, -7.2)
	c.look_at(zona.to_global(Vector3(3, 0, -4)))
	await scatto("volo_retro", 6)
	c.queue_free()
	o.queue_free()
	(p.get_node(^"Head/Camera3D") as Camera3D).make_current()


## Il segno A visto e il C, brevi (dopo la prima volta gli shader sono in cache).
func _a() -> void:
	await _un_segno(0)


func _b() -> void:
	await _un_segno(1)


func _c() -> void:
	await _un_segno(2)


func _un_segno(i: int) -> void:
	var g := zona.regola
	var q := TeatroOmbre.passerella(OmbraEsca.SEGNI[i])
	metti(q, Vector3(g.x_ombra(zona.to_global(q)) * 0.72, 1.5, TeatroOmbre.TELO_Z))
	g.comincia(i)
	await fisica(100)
	await scatto("segno_%s" % ["a", "b", "c"][i], 4)


## Tempo di gioco senza disegnare: i fotogrammi costano secondi con la scheda finta.
func fisica(n: int) -> void:
	get_viewport().disable_3d = true
	for i in n:
		await get_tree().physics_frame
	get_viewport().disable_3d = false


func _sfilata() -> void:
	var g := zona.regola
	g.comincia(2)
	metti(TeatroOmbre.passerella(OmbraEsca.SEGNI[2]), Vector3(0, 1.4, TeatroOmbre.TELO_Z))
	await fisica(260)
	g.passo_faro = 10.4
	metti(TeatroOmbre.passerella(10.4), Vector3(-0.2, 1.3, TeatroOmbre.TELO_Z))
	await fisica(70)
	await scatto("sfilata", 4)
