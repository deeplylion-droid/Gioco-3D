class_name FotoSpeciali
extends RefCounted
## Le due stampe che non sono fra le sedici Polaroid: stanno in una riga in fondo all'album, e solo se ne hai almeno una.
##
##   FotoSpeciali.dal_palco(giocatore, camera)     la foto dal palco dello spettacolo
##   FotoSpeciali.tieni(&"scivoli", carta)         una stampa già fatta, con la carta intorno (la foto ricordo della torre)
##
## Valgono per la partita e vanno nel salvataggio, come le Polaroid ([method GameState.collect]); le immagini in user://foto/.

const RACCOLTA := &"stampe"
const CARTELLA := "user://foto/"
## L'ordine nell'album.
const TUTTE: Array[StringName] = [&"palco", &"scivoli"]
const CARTA := Vector2i(658, 800)
const LATO := 590
## Dove sta l'immagine nella carta (le proporzioni delle Polaroid).
const DOVE := Vector2i(34, 49)
## Una foto più buia di così (media da 0 a 255) viene schiarita.
const LUCE_MINIMA := 30.0

static var _cache := {}


static func ha(id: StringName) -> bool:
	return (GameState.has_collectible(RACCOLTA, id) or _dalla_08(id)) and FileAccess.file_exists(_file(id))


## (i salvataggi della 0.8 le segnavano fra le cose dell'interfaccia)
static func _dalla_08(id: StringName) -> bool:
	var d: Variant = (GameState.snapshot.get("objects", {}) as Dictionary).get("/root/Game/Interfaccia")
	return d is Dictionary and bool(d.get("foto_" + id, false))


static func elenco() -> Array[StringName]:
	return TUTTE.filter(ha)


static func texture(id: StringName) -> Texture2D:
	if not ha(id):
		return null
	if not _cache.has(id):
		var im := Image.load_from_file(ProjectSettings.globalize_path(_file(id)))
		if im == null or im.is_empty():
			return null
		im.generate_mipmaps()
		_cache[id] = ImageTexture.create_from_image(im)
	return _cache[id]


## [param carta]: la stampa intera, bordo bianco compreso.
static func tieni(id: StringName, carta: Image) -> void:
	if carta == null or carta.is_empty() or id not in TUTTE:
		return
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	var im := carta.duplicate() as Image
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(_file(id), 0.9)
	_cache.erase(id)
	GameState.collect(RACCOLTA, id)


## Mette [param foto] (quadrata) dentro una carta di Polaroid.
static func incornicia(foto: Image) -> Image:
	var c := Image.create(CARTA.x, CARTA.y, false, Image.FORMAT_RGB8)
	c.fill(Color(0.90, 0.885, 0.845))
	var f := foto.duplicate() as Image
	f.convert(Image.FORMAT_RGB8)
	f.resize(LATO, LATO, Image.INTERPOLATE_LANCZOS)
	c.blit_rect(f, Rect2i(0, 0, LATO, LATO), DOVE)
	return c


## Scatta dal posto [param cam] del mondo di [param g] (campo verticale [param campo]) e la tiene come foto dal palco. Tre
## fotogrammi di una vista piccola: si chiama sotto un lampo o un nero. Vero se è venuta.
static func dal_palco(g: Player, cam: Transform3D, campo := 62.0) -> bool:
	if not is_instance_valid(g) or not g.is_inside_tree() or RenderingServer.get_rendering_device() == null:
		return false
	var v := SubViewport.new()
	v.size = Vector2i(LATO, LATO)
	v.world_3d = g.get_world_3d()
	v.msaa_3d = g.get_viewport().msaa_3d
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	g.get_tree().root.add_child(v)
	var c := Camera3D.new()
	c.fov = campo
	c.cull_mask = 0xFFFFF & ~2          # (senza la lancia: strato 2)
	v.add_child(c)
	c.global_transform = cam
	c.current = true
	for i in 3:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(v):
		return false
	var im := v.get_texture().get_image()
	v.queue_free()
	if im == null or im.is_empty():
		return false
	im.convert(Image.FORMAT_RGB8)
	_schiarisci(im)
	tieni(&"palco", incornicia(im))
	return true


## Guadagno sulle ombre e non sulle luci: una lampada resta una lampada.
static func _schiarisci(im: Image) -> void:
	var piccola := im.duplicate() as Image
	piccola.resize(1, 1, Image.INTERPOLATE_LANCZOS)
	var media := piccola.get_pixel(0, 0).get_luminance() * 255.0
	if media >= LUCE_MINIMA:
		return
	var g := clampf(LUCE_MINIMA / maxf(media, 1.0), 1.0, 5.0)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			var l := maxf(c.get_luminance(), 0.001)
			var n := 1.0 - pow(1.0 - minf(l, 1.0), g)
			im.set_pixel(x, y, Color(minf(c.r * n / l, 1.0), minf(c.g * n / l, 1.0), minf(c.b * n / l, 1.0)))


static func _file(id: StringName) -> String:
	return CARTELLA + String(id) + ".jpg"
