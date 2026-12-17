extends Node
## Collaudo 0.5.0 (unione d7bad508): il vano della porta del capannone del fiume, lato ovest del corridoio del fiume
## (x -6,1; z 65,3-66,7), col renderer vero: la Risalita da sola col giocatore (come scatti_storia_fiume df). VS:.
## Tre momenti: A) le stanze non ancora pronte (subito, prima di carica_subito): fondo nero; B) pronte: il capannone;
## C) il giocatore lontano (le stanze si tolgono?) e di ritorno di corsa: scatti mentre si ricostruiscono. Mai cielo.
## Per ogni scatto: dagli occhi nel corridoio davanti al vano (1,2 m), di sbieco da metà corridoio, e la media del colore
## dei pixel dentro il vano, con lo stato (AttesaZone "risalita" pronta, fondo nero visibile, fiume costruito).
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --script res://tests/run.gd -- res://tests/collaudo/vano_scatti.gd <cartella>

var cart := ""
var ris: Node3D
var p: Player
const VANO := Vector3(-6.1, 0.0, 66.0)


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _stato() -> String:
	var f := ris.get(&"fondo_vano") as Node3D
	return "pronta %s, fondo nero visibile %s, fiume %s, morendo %s, schermo libero %s, giocatore %s" % [AttesaZone.e_pronta(&"risalita"),
			f.is_visible_in_tree() if f else "-", ris.get(&"fiume") != null, GameState.is_dying, Dissolvenza.schermo_libero(get_tree()),
			p.global_position.snappedf(0.1)]


func _scatto(nome: String, da: Vector3, y_vano: float) -> void:
	p.teleport(da, 0.0, 0.0)
	await _fisica(2)
	var c := Vector3(VANO.x, y_vano + 1.1, VANO.z)
	p.look_at_point(c)
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	# la media del colore dentro il vano (proiettato sullo schermo, ridotto del 20 % per stare dentro gli stipiti)
	var cam := p.camera
	var sz := Vector2(img.get_width(), img.get_height())
	var vis := get_viewport().get_visible_rect().size
	var somma := Color(0, 0, 0)
	var n := 0
	for fz in [-0.4, -0.2, 0.0, 0.2, 0.4]:
		for fy in [0.15, 0.35, 0.55, 0.75]:
			var w := Vector3(VANO.x - 0.3, y_vano + 2.3 * fy, VANO.z + 1.4 * fz)
			if cam.is_position_behind(w):
				continue
			var s := cam.unproject_position(w) * sz / vis
			if s.x < 0 or s.y < 0 or s.x >= sz.x or s.y >= sz.y:
				continue
			somma += img.get_pixel(int(s.x), int(s.y))
			n += 1
	var media := somma / maxf(n, 1)
	print("VS: %s: %s; colore medio nel vano (%d punti) r %.3f g %.3f b %.3f" % [nome, _stato(), n, media.r, media.g, media.b])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	# (il preset basso: con la Risalita intera il preset alto su llvmpipe è andato fuori memoria; qui conta solo se dal vano
	# si vede nero, il capannone o il cielo)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
	var radice := Node3D.new()
	radice.name = "SoloRisalita"
	get_tree().root.add_child(radice)
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	ris = (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(ris)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	GameState.player = p
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(5)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var marker := ris.get_node_or_null(^"Marker/PortaFiume") as Node3D
	var y := marker.global_position.y if marker else 0.0
	print("VS: porta del fiume (marker) %s" % [marker.global_position.snappedf(0.01) if marker else "-"])
	# A) subito
	await _scatto("A_subito_davanti", Vector3(-4.9, y, 66.0), y)
	await _scatto("A_subito_sbieco", Vector3(-4.6, y, 61.5), y)
	# B) pronte
	ris.call(&"carica_subito")
	for i in 3000:
		await get_tree().process_frame
		if ris.get(&"fiume") != null and AttesaZone.e_pronta(&"risalita"):
			break
	await _fisica(120)
	await _scatto("B_pronte_davanti", Vector3(-4.9, y, 66.0), y)
	await _scatto("B_pronte_sbieco", Vector3(-4.6, y, 61.5), y)
	# C) lontano, poi di ritorno
	# (lontano su un pavimento vero: il checkpoint della Risalita più lontano dal vano; il primo giro, a (40, 0, 0), era nel
	# vuoto: il giocatore cadeva e moriva e gli scatti di ritorno erano neri)
	var lontano := Vector3(40.0, 0.0, 0.0)
	var dmax := 0.0
	for n in ris.find_children("Checkpoint*", "", true, false):
		var q := (n as Node3D).global_position if n is Node3D else VANO
		if q.distance_to(VANO) > dmax:
			dmax = q.distance_to(VANO)
			lontano = q
	print("VS: lontano: %s, a %.1f m dal vano" % [lontano.snappedf(0.01), lontano.distance_to(VANO)])
	p.teleport(lontano + Vector3.UP * 0.1, 0.0, 0.0)
	for i in 60 * 30:
		await get_tree().physics_frame
	print("VS: lontano 30 s: %s" % _stato())
	for k in 6:
		await _scatto("C_ritorno_%d" % k, Vector3(-4.9, y, 66.0), y)
	await _fisica(240)
	await _scatto("C_ritorno_dopo_4s", Vector3(-4.9, y, 66.0), y)
	print("VS: finito")
	get_tree().quit()
