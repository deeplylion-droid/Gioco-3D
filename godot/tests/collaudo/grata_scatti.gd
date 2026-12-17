extends Node
## Collaudo 0.5.0 (unione d7bad508): la grata verde di C2 con la catena e il lucchetto (si sentono dopo che
## l'agnellino si è tuffato nel buco), col renderer vero: i Tecnici della sala a pezzi (parti_sala.gd), al buio.
## GS:. Il lucchetto (AgnellinoScala.lucchetto_grata, nel modello del raccordo) da vicino da 12 direzioni intorno e da
## sopra e sotto, a 0,3 m, con una lampadina di collaudo sulla camera; per ogni direzione un raggio dal lucchetto alla
## camera dice se da lì si può guardare (niente muri in mezzo: lato raggiungibile); in più dagli occhi in piedi a 1,5 m
## dai lati raggiungibili, senza lampadina.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --script res://tests/run.gd -- res://tests/collaudo/grata_scatti.gd <cartella>

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
var cart := ""
var cam: Camera3D
var lamp: OmniLight3D
var ps


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String, da: Vector3, verso: Vector3, con_lampada: bool) -> void:
	cam.global_position = da
	cam.look_at(verso, Vector3.UP if absf((verso - da).normalized().y) < 0.97 else Vector3.FORWARD)
	cam.make_current()
	lamp.visible = con_lampada
	ps.accendi(da, verso)
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	print("GS: scatto %s" % nome)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	ps = PARTI_SALA.new()
	# (PARTI: le parti della sala da caricare; per la grata degli interni anche "Interni", se no dietro si vede il cielo)
	var parti: Array = Array((OS.get_environment("PARTI") if OS.get_environment("PARTI") != "" else "Tecnici").split(","))
	var radice: Node3D = await ps.carica(get_tree(), parti)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 120:
		await get_tree().physics_frame
	var ag: AgnellinoScala = null
	for n in radice.find_children("*", "AgnellinoScala", true, false):
		ag = n
	if ag == null:
		print("GS: AgnellinoScala non trovato")
		get_tree().quit(1)
		return
	# (lucchetto_grata() è già nel mondo: _lucchetto() fa to_global del genitore). GRATA=interni: la grata davanti alla
	# scala degli interni, nello stesso modello del raccordo (ambienti2_raccordo.py: lucchetto in Blender
	# (X_T0 + 0,06 - 0,08, (Y_T0 + Y_T1) / 2 + 0,22, Z_T + 1,0) = (43,42, 8,02, 8,25), nel genitore (x, z, -y))
	var quale := OS.get_environment("GRATA") if OS.get_environment("GRATA") != "" else "c2"
	var q := ag.lucchetto_grata()
	# (GRATA_VECCHIA: le stesse inquadrature del «prima», puntate dove stava la scatola di prima, per il confronto diretto)
	if quale == "c2" and OS.get_environment("GRATA_VECCHIA") != "":
		q = (ag.get_parent() as Node3D).to_global(Vector3(44.77, 10.05, 5.845))
	if quale == "interni":
		# (candidata finale, catena_lucchetto('grata', (XG, YS[8]), (XG, YS[9]), Z_T + 1,1, (-1, 0)): il corpo a
		# x XG - 0,036 = 43,464, y fra YS[8] e YS[9] = 7,80, centro Z_T + 1,09 = 8,34; GRATA_VECCHIA: la scatola di prima)
		q = (ag.get_parent() as Node3D).to_global(Vector3(43.42, 8.25, -8.02) if OS.get_environment("GRATA_VECCHIA") != "" else Vector3(43.464, 8.34, -7.80))
	print("GS: grata %s, lucchetto in %s; il suono del lucchetto (AgnellinoScala._lucchetto) in %s, a %.3f m" % [quale, q.snappedf(0.001), ag.lucchetto_grata().snappedf(0.001), ag.lucchetto_grata().distance_to(q)])
	print("GS: lucchetto in %s (nel genitore %s)" % [q.snappedf(0.001), ag.lucchetto])
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.near = 0.01
	radice.add_child(cam)
	lamp = OmniLight3D.new()
	lamp.omni_range = 1.5
	lamp.light_energy = 0.6
	lamp.shadow_enabled = true
	cam.add_child(lamp)
	lamp.position = Vector3(0.08, 0.1, 0)
	var sp := radice.get_world_3d().direct_space_state
	var raggiungibili: Array[Vector3] = []
	for k in 12:
		var dir := Vector3(sin(TAU * k / 12.0), 0.15, cos(TAU * k / 12.0)).normalized()
		var da := q + dir * 0.3
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + dir * 0.03, da + dir * 0.4, Layers.WORLD))
		var libero := h.is_empty()
		print("GS: direzione %d (%s): %s" % [k, dir.snappedf(0.01), "libera" if libero else "muro a %.2f m (%s)" % [q.distance_to(h.position), h.collider.name]])
		if libero:
			raggiungibili.append(dir)
			await _scatta("%s_vicino_%02d" % [quale, k], da, q, true)
	for v in [["sopra", Vector3(0.05, 1, 0.05)], ["sotto", Vector3(0.05, -1, 0.05)]]:
		var dir2: Vector3 = (v[1] as Vector3).normalized()
		await _scatta("%s_vicino_%s" % [quale, v[0]], q + dir2 * 0.3, q, true)
	var k2 := 0
	for dir in raggiungibili:
		if k2 % 3 == 0:
			var occhi := q + Vector3(dir.x, 0, dir.z).normalized() * 1.5
			occhi.y = q.y - 1.0 + 1.6
			await _scatta("%s_occhi_%02d" % [quale, k2], occhi, q, false)
		k2 += 1
	print("GS: lati raggiungibili %d su 12" % raggiungibili.size())
	print("GS: finito")
	get_tree().quit()
