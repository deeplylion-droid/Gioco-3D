extends SceneTree
## Il metro della calma. L'autore ha bocciato due volte i muri con troppo disegno: qui ogni ricetta da muro si misura senza luci
## a 4 m e a 50 cm. Contrasto del colore <= 0,02 (pareti approvate: 0,01-0,02; bocciate: 0,08-0,10), pendenza media del
## rilievo 1,7-3 gradi a 50 cm (piatte di prima: 0,6-0,7; bocciate: 4,5-4,8). Serve il renderer (un minuto):
##   flock /home/user/tools/render.lock xvfb-run -a godot --path godot --rendering-driver vulkan --resolution 512x512 \
##     --script res://tests/superfici/metro_muri.gd

const MURI := ["lamiera_crema", "lamiera_petrolio", "soffitto_lamiera", "porta_lamiera", "vernice_navale", "cemento", "intonaco", "carta", "vetroresina", "vernice_rossa"]
const MATTONELLE := ["piastrelle_pavimento", "piastrelle_doccia", "piastrelle_verdi", "piastrelle_muro", "infermeria_muro", "pavimento_bagnato"]
## Macchine e cemento delle zone tecniche: la ruggine ce l'hanno apposta, ma devono restare sotto le pareti bocciate (0,08).
const FERRI := ["lamiere_rivettate", "cemento_bagnato"]
const MAX_FERRI := 0.05
const MAX_CONTRASTO := 0.02
const PENDENZA := Vector2(1.7, 3.0)

var _cam: Camera3D
var _muro: MeshInstance3D
var _errori := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for c in root.find_children("*", "CanvasLayer", true, false):   # niente vignetta del post
		(c as CanvasLayer).visible = false
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = e
	root.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	root.add_child(_cam)
	_cam.make_current()
	_muro = MeshInstance3D.new()
	_muro.mesh = Superfici.scatola(Vector3(14, 8, 0.2))
	_muro.position = Vector3(0.31, 4.0, -0.1)
	root.add_child(_muro)
	# taratura: una lastra piatta girata di 0 e di 3 gradi dice quanto vale un grado nel buffer delle normali
	var piatto := StandardMaterial3D.new()
	_muro.material_override = piatto
	await _posa(0.5)
	var n0 := await _scatta(Viewport.DEBUG_DRAW_NORMAL_BUFFER)
	_muro.rotation_degrees.y = 3.0
	var n3 := await _scatta(Viewport.DEBUG_DRAW_NORMAL_BUFFER)
	_muro.rotation_degrees.y = 0.0
	var zero := _media(n0)
	var grado := Vector3(_media(n3).r - zero.r, _media(n3).g - zero.g, 0).length() / 3.0
	print("un grado = ", snappedf(grado * 255.0, 0.01), " livelli")
	for nome in MURI + FERRI + MATTONELLE:
		_muro.material_override = Superfici.materiale(nome)
		await _posa(4.0)
		var c4 := _contrasto(await _scatta(Viewport.DEBUG_DRAW_UNSHADED))
		await _posa(0.5)
		var c05 := _contrasto(await _scatta(Viewport.DEBUG_DRAW_UNSHADED))
		var p := _pendenza(await _scatta(Viewport.DEBUG_DRAW_NORMAL_BUFFER), zero, grado)
		var massimo := MAX_FERRI if nome in FERRI else MAX_CONTRASTO
		var ok: bool = nome in MATTONELLE or c4 <= massimo and c05 <= massimo and p >= PENDENZA.x and p <= PENDENZA.y
		_errori += int(not ok)
		print("%s %-22s contrasto a 4 m %.3f, a 50 cm %.3f, pendenza %.1f gradi" % ["ok " if ok else "NO ", nome, c4, c05, p])
	print("METRO: ", "TUTTO CALMO" if _errori == 0 else "%d pareti fuori" % _errori)
	quit(1 if _errori else 0)


func _posa(d: float) -> void:
	_cam.position = Vector3(0.0, 1.30 if d < 1.0 else 2.4, d)
	for i in 2:
		await process_frame


func _scatta(modo: Viewport.DebugDraw) -> Image:
	root.debug_draw = modo
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGBF)
	return im


func _media(im: Image) -> Color:
	var q := im.get_region(Rect2i(96, 96, 320, 320))
	q.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	return q.get_pixel(0, 0)


## Contrasto del dettaglio medio: quello che resta fra la sfocatura a 4 e quella a 32 pixel, diviso il chiaro medio.
func _contrasto(im: Image) -> float:
	var a := im.get_region(Rect2i(0, 64, 512, 384))
	var b: Image = a.duplicate()
	a.resize(128, 96, Image.INTERPOLATE_LANCZOS)
	b.resize(16, 12, Image.INTERPOLATE_LANCZOS)
	b.resize(128, 96, Image.INTERPOLATE_CUBIC)
	var s := 0.0
	var m := 0.0
	for y in 96:
		for x in 128:
			var l := a.get_pixel(x, y).get_luminance()
			s += pow(l - b.get_pixel(x, y).get_luminance(), 2.0)
			m += l
	return sqrt(s / 12288.0) / (m / 12288.0)


func _pendenza(im: Image, zero: Color, grado: float) -> float:
	var s := 0.0
	for y in range(64, 448, 4):
		for x in range(64, 448, 4):
			var c := im.get_pixel(x, y)
			s += Vector2(c.r - zero.r, c.g - zero.g).length()
	return s / 9216.0 / grado
