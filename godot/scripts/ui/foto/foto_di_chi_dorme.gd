class_name FotoDiChiDorme
extends Node
## Quando esci dal gioco qualcuno ti fotografa mentre dormi (build di stupore, interfaccia, sezione 4). Lo scatto si fa allora,
## a schermo già nero, nel posto da cui ripartirai: il corpo per terra su un fianco, il cappuccio su (mai il viso), da un
## metro e cinque di altezza. Tre foto, e quale vedrai lo decide quanto stai via:
##   1 notte: tu che dormi, da due metri · 2-6: più vicino, ti hanno coperto con un asciugamano a righe
##   7 o più: rosa, mossa; un'altra mano ti ha tirato su l'asciugamano fino al mento
## Non c'è mai una macchina fotografica in mano a nessuno: chi le scatta non si dice.
## Interruttore: FotoDiChiDorme.attiva.

const DOVE := "user://dorme_%d.jpg"
const LATO := 512
const ALTEZZA := 1.05
const CORPO := "res://assets/models/dorme/dorme.glb"
const COPERTA := "res://assets/models/dorme/coperta.glb"

static var attiva := true


## Quale delle tre foto, per tante notti.
static func quale(notti: int) -> int:
	return 0 if notti <= 0 else (1 if notti == 1 else (2 if notti < 7 else 3))


static func immagine(notti: int) -> Image:
	var f := DOVE % quale(notti)
	if quale(notti) == 0 or not FileAccess.file_exists(f):
		return null
	var im := Image.load_from_file(ProjectSettings.globalize_path(f))
	return im if im and not im.is_empty() else null


## Le tre foto, adesso. Chi la chiama ha già coperto lo schermo. Vero se le ha fatte.
static func scatta(g: Player, posto: Transform3D) -> bool:
	if not attiva or RenderingServer.get_rendering_device() == null or not is_instance_valid(g) or not g.is_inside_tree():
		return false
	var n := FotoDiChiDorme.new()
	g.get_tree().root.add_child(n)
	var ok: bool = await n._scatta(g, posto)
	n.queue_free()
	return ok


func _scatta(g: Player, posto: Transform3D) -> bool:
	var spazio := g.get_world_3d().direct_space_state
	var terra := _raggio(spazio, posto.origin + Vector3.UP * 0.8, posto.origin + Vector3.DOWN * 1.5, g)
	if terra.is_empty() or terra.normal.y < 0.95:
		return false
	var piedi: Vector3 = terra.position
	# da che parte lo si guarda: la direzione con più spazio, che veda qualcosa dietro
	var meglio := -1.0
	var verso := Vector3.FORWARD
	for i in 12:
		var a := i * TAU / 12.0
		var d := Vector3(sin(a), 0, cos(a))
		var h := _raggio(spazio, piedi + Vector3.UP * ALTEZZA, piedi + Vector3.UP * ALTEZZA + d * 2.6, g)
		var libero: float = 2.6 if h.is_empty() else (h.position as Vector3).distance_to(piedi + Vector3.UP * ALTEZZA)
		var h2 := _raggio(spazio, piedi + Vector3.UP * 0.4, piedi + Vector3.UP * 0.4 - d * 4.0, g)
		var dietro: float = 4.0 if h2.is_empty() else (h2.position as Vector3).distance_to(piedi + Vector3.UP * 0.4)
		var voto := minf(libero, 2.2) + 0.25 * dietro
		if libero > 1.15 and dietro > 0.55 and voto > meglio:
			meglio = voto
			verso = d
	if meglio < 0.0:
		return false
	var spazio_dav := _raggio(spazio, piedi + Vector3.UP * ALTEZZA, piedi + Vector3.UP * ALTEZZA + verso * 2.4, g)
	var lontano: float = minf(2.05, (2.4 if spazio_dav.is_empty() else (spazio_dav.position as Vector3).distance_to(piedi + Vector3.UP * ALTEZZA)) - 0.15)

	var scena := Node3D.new()
	add_child(scena)
	# il petto verso chi guarda, un po' di sbieco
	var corpo := (load(CORPO) as PackedScene).instantiate() as Node3D
	scena.add_child(corpo)
	corpo.global_transform = Transform3D(Basis(Vector3.UP, atan2(verso.x, verso.z) + 0.30), piedi)
	var coperta := (load(COPERTA) as PackedScene).instantiate() as Node3D
	scena.add_child(coperta)
	coperta.global_transform = corpo.global_transform
	for m in coperta.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).material_override = LuneSulMuro.spugna()

	var vista := SubViewport.new()
	vista.size = Vector2i(LATO, LATO)
	vista.world_3d = g.get_world_3d()
	vista.msaa_3d = get_viewport().msaa_3d
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vista)
	var cam := Camera3D.new()
	cam.fov = 46.0
	cam.near = 0.05
	cam.far = 60.0
	cam.cull_mask = 0xFFFFF & ~2        # (senza la lancia e le mani del giocatore: strato 2)
	vista.add_child(cam)
	cam.current = true
	# il lampo, sopra l'obiettivo: brucia il vicino, il lontano affonda
	var lampo := OmniLight3D.new()
	lampo.omni_range = 7.0
	lampo.omni_attenuation = 1.1
	lampo.light_color = Color(1.0, 0.95, 0.88)
	lampo.light_energy = 1.7
	lampo.shadow_enabled = true
	scena.add_child(lampo)

	for k in [1, 2, 3]:
		coperta.visible = k > 1
		var d := lontano if k == 1 else minf(lontano, 1.35 if k == 2 else 1.05)
		cam.global_position = piedi + verso * d + Vector3.UP * (ALTEZZA if k < 3 else 0.80)
		# (l'inquadratura di un bambino: storta, il soggetto non al centro)
		cam.look_at(piedi + Vector3.UP * 0.16 + corpo.global_basis.x * (0.05 if k == 1 else 0.22), Vector3.UP.rotated(verso, [0.0, 0.05, -0.07, 0.13][k]))
		lampo.global_position = cam.global_position + Vector3.UP * 0.12
		lampo.light_color = Color(1.0, 0.95, 0.88) if k < 3 else Color(1.0, 0.42, 0.70)
		lampo.light_energy = 1.7 if k < 3 else 1.2
		# (tre fotogrammi: la nebbia, le ombre e le pipeline nuove)
		vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 3:
			await RenderingServer.frame_post_draw
		vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var im := vista.get_texture().get_image()
		if im == null or im.is_empty():
			return false
		im.convert(Image.FORMAT_RGB8)
		if k == 3:
			_mossa(im)
		FotoDelLuogo.prepara(im)
		im.save_jpg(DOVE % k, 0.86)
	return true


## La settima: mossa, rosa, e in un angolo una cosa lunga che si è appena ritirata.
static func _mossa(im: Image) -> void:
	var sorgente := im.duplicate() as Image
	for y in im.get_height():
		for x in im.get_width():
			var c := Color(0, 0, 0)
			for i in 9:
				var s := (i - 4) * 2
				c += sorgente.get_pixel(clampi(x + s, 0, im.get_width() - 1), clampi(y + s / 3, 0, im.get_height() - 1)) / 9.0
			im.set_pixel(x, y, Color(minf(c.r * 1.08, 1.0), c.g * 0.80, c.b * 0.96))


static func _raggio(spazio: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, g: Player) -> Dictionary:
	return spazio.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, Layers.WORLD, [g.get_rid()]))
