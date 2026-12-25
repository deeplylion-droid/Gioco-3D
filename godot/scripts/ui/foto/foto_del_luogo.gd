class_name FotoDelLuogo
extends Node
## A ogni salvataggio una foto del posto in cui sei (build di stupore, interfaccia 5): è quella che si sviluppa quando
## continui. Si prende dallo schermo che c'è già, senza rendere niente di più e senza fermare la scheda video (i dati
## arrivano dopo qualche fotogramma, da soli). Sta sotto Interfaccia. Il file: user://luogo.jpg, 40 KB, e accanto
## user://luogo.json col punto più buio della foto: è lì che, quando torni, c'è una lucina rosa.

const FOTO := "user://luogo.jpg"
const DATI := "user://luogo.json"
const LATO := 384
## Il quadrato dello schermo che si tiene (in altezze di schermo): a sinistra della lancia, che è in basso a destra.
const TAGLIO := Rect2(0.12, 0.03, 0.80, 0.80)
## Sotto questa luce media (0-255) la foto si schiarisce: una Polaroid nera non dice niente.
const LUCE_MINIMA := 30.0

signal fatta(immagine: Image)

var _vista: SubViewport
var _foglio: TextureRect
var _attesa := -1.0
var _lavora := false


func _ready() -> void:
	name = "FotoDelLuogo"
	GameState.checkpoint_reached.connect(func(_id): _attesa = 0.0)


## La foto salvata, o null.
static func immagine() -> Image:
	if not FileAccess.file_exists(FOTO):
		return null
	var im := Image.load_from_file(ProjectSettings.globalize_path(FOTO))
	return im if im and not im.is_empty() else null


static func dati() -> Dictionary:
	if not FileAccess.file_exists(DATI):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(DATI))
	return d if d is Dictionary else {}


func _process(delta: float) -> void:
	if _attesa < 0.0 or _lavora:
		return
	_attesa += delta
	if _attesa > 8.0:
		_attesa = -1.0
		return
	# (non al buio di una dissolvenza, non mentre lei ti prende)
	var p := GameState.player
	if get_tree().paused or GameState.is_dying or not is_instance_valid(p) or not p.input_enabled or not Dissolvenza.schermo_libero(get_tree()):
		return
	_attesa = -1.0
	scatta()


## Scatta adesso.
func scatta() -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd == null or _lavora:
		return
	_lavora = true
	if _vista == null:
		_vista = SubViewport.new()
		_vista.size = Vector2i(LATO, LATO)
		_vista.disable_3d = true
		_vista.positional_shadow_atlas_size = 0
		_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_vista)
		_foglio = TextureRect.new()
		_foglio.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_foglio.stretch_mode = TextureRect.STRETCH_SCALE
		_foglio.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_foglio.size = Vector2(LATO, LATO)
		_vista.add_child(_foglio)
	var a := AtlasTexture.new()
	a.atlas = get_tree().root.get_texture()
	var h := float(a.atlas.get_height())
	a.region = Rect2(TAGLIO.position * h, TAGLIO.size * h)
	_foglio.texture = a
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_foglio.texture = null
	var rid := RenderingServer.texture_get_rd_texture(_vista.get_texture().get_rid())
	if not rid.is_valid() or rd.texture_get_data_async(rid, 0, _arrivata) != OK:
		_lavora = false


func _arrivata(byte: PackedByteArray) -> void:
	_lavora = false
	if byte.size() < LATO * LATO * 4:
		return
	var im := Image.create_from_data(LATO, LATO, false, Image.FORMAT_RGBA8, byte.slice(0, LATO * LATO * 4))
	var buio := GameState.luci == GameState.Luci.BLACKOUT
	# (schiarire e scrivere su disco non sul thread del gioco. Un metodo, e il compito si aspetta sempre: uno mai aspettato
	# resta al pool fino alla fine del motore, e una funzione anonima che vive più degli script interrompe l'uscita, codice 134)
	_raccogli_compito()
	if _compito >= 0:
		return      # (la foto di prima si sta ancora scrivendo: questa si salta)
	_compito = WorkerThreadPool.add_task(_scrivi.bind(im, buio))


var _compito := -1


## Uscendo: aspetta che la foto in corso sia sul disco, al più un secondo (scrive 40 KB, e non usa il motore grafico).
func chiudi_compito() -> void:
	var fino := Time.get_ticks_msec() + 1000
	while _compito >= 0 and not WorkerThreadPool.is_task_completed(_compito) and Time.get_ticks_msec() < fino:
		OS.delay_msec(2)
	_raccogli_compito()


## Restituisce al pool il compito, se ha finito.
func _raccogli_compito() -> void:
	if _compito >= 0 and WorkerThreadPool.is_task_completed(_compito):
		WorkerThreadPool.wait_for_task_completion(_compito)
		_compito = -1


func _exit_tree() -> void:
	chiudi_compito()


## Nel thread.
func _scrivi(im: Image, buio: bool) -> void:
	var d := prepara(im)
	d["buio"] = buio
	im.save_jpg(FOTO, 0.86)
	var f := FileAccess.open(DATI, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
	_fatta.call_deferred(im)


func _fatta(im: Image) -> void:
	fatta.emit(im)


## Schiarisce la foto se è troppo buia e trova il punto più scuro, lontano dai bordi: {"dove": [x, y], "luce": media}.
static func prepara(im: Image) -> Dictionary:
	im.convert(Image.FORMAT_RGB8)
	var piccola := im.duplicate() as Image
	piccola.resize(16, 16, Image.INTERPOLATE_LANCZOS)
	var media := 0.0
	var dove := Vector2(0.7, 0.4)
	var minimo := INF
	for y in 16:
		for x in 16:
			var l := piccola.get_pixel(x, y).get_luminance()
			media += l / 256.0
			if x >= 3 and x <= 12 and y >= 3 and y <= 10:
				# (a parità di buio, dove intorno c'è qualcosa: un vano di porta, non un muro)
				var intorno := maxf(piccola.get_pixel(x - 2, y).get_luminance(), piccola.get_pixel(x + 2, y).get_luminance())
				var voto := l - 0.25 * minf(intorno, 0.3)
				if voto < minimo:
					minimo = voto
					dove = Vector2((x + 0.5) / 16.0, (y + 0.5) / 16.0)
	media *= 255.0
	if media < LUCE_MINIMA:
		var g := clampf(LUCE_MINIMA / maxf(media, 1.0), 1.0, 5.0)
		# (guadagno sulle ombre e non sulle luci: una lampada resta una lampada)
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				var l := maxf(c.get_luminance(), 0.001)
				var n := 1.0 - pow(1.0 - minf(l, 1.0), g)
				im.set_pixel(x, y, Color(minf(c.r * n / l, 1.0), minf(c.g * n / l, 1.0), minf(c.b * n / l, 1.0)))
	return {"dove": [dove.x, dove.y], "luce": media}
