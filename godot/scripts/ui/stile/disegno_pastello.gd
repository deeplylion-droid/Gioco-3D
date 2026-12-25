class_name DisegnoPastello
extends TextureRect
## Un disegno dei bambini, vivo: si traccia da solo tratto dopo tratto, poi «bolle» a 6 disegni al secondo, e quando se ne
## va si consuma dallo stesso capo da cui è nato. I disegni: assets/ui/icone/ (512 px) e, per la vita, icone/vivi/
## (assets_src/schermo/disegna_icone.py e disegna_aiuti.py). Uno senza la cartella «vivi» si vede lo stesso, fermo.
##
##   var d := DisegnoPastello.nuovo("corri", 120)
##   add_child(d)
##   d.traccia()            # 0,35 s, col suono della cera
##   d.cancella(0.3, true)  # sparisce e si toglie
## Corre anche in pausa (gli orologi sono suoi). Con «Meno movimento» non bolle: resta fermo sul primo disegno.

signal tracciato
signal cancellato

const CARTELLA := "res://assets/ui/icone/"
const AL_SECONDO := 6.0
const SHADER := preload("res://shaders/ui/pastello.gdshader")

## Quanti disegni restano in memoria dopo l'uso (4 MB l'uno), dal più recente.
const TENUTI := 6
static var _tenuti := {}

## «Meno movimento»: i disegni non bollono e compaiono interi.
static var fermi := false

var nome := "":
	set(v):
		nome = v
		_carica()
var _mat: ShaderMaterial
var _t := 0.0
var _mano := -1
var _tween: Tween
var _vivo := false


static func nuovo(quale: String, lato := 96.0, ombra := 0.0) -> DisegnoPastello:
	var d := DisegnoPastello.new()
	d.nome = quale
	d.custom_minimum_size = Vector2(lato, lato)
	d.size = d.custom_minimum_size
	d._mat.set_shader_parameter(&"buio", ombra)
	return d


## Vero se il disegno si può mettere adesso senza leggere niente dal disco. Se no lo chiede al thread e torna falso: chi lo mostra
## riprova al fotogramma dopo (i quattro PNG letti lì per lì fermavano il gioco una ventina di ms, la prima volta). Un file che il
## thread non sa leggere non blocca l'invito: lo legge poi il disegno, come prima.
static func pronto(quale: String) -> bool:
	if not esiste(quale):
		return true
	if _tenuti.has(quale):
		var t: Array = _tenuti[quale]
		_tenuti.erase(quale)      # (l'ultimo usato in fondo)
		_tenuti[quale] = t
		return true
	var file: Array[String] = [CARTELLA + quale + ".png"]
	for f: String in ["_b.png", "_c.png", "_tempo.png"]:
		if ResourceLoader.exists(CARTELLA + "vivi/" + quale + f):
			file.append(CARTELLA + "vivi/" + quale + f)
	var tutti := true
	for f in file:
		if ResourceLoader.has_cached(f):
			continue
		var s := Game.stato_thread(f)
		if s == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if Game.carica_in_thread(f) == OK:
				tutti = false
		elif s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			tutti = false
	if not tutti:
		return false
	var immagini := []
	for f in file:
		immagini.append(ResourceLoader.load_threaded_get(f) if Game.stato_thread(f) == ResourceLoader.THREAD_LOAD_LOADED else load(f))
	_tenuti[quale] = immagini
	while _tenuti.size() > TENUTI:
		_tenuti.erase(_tenuti.keys()[0])
	return true


static func esiste(quale: String) -> bool:
	return quale != "" and ResourceLoader.exists(CARTELLA + quale + ".png")


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	_t = randf() * 3.0


func _carica() -> void:
	texture = load(CARTELLA + nome + ".png") if esiste(nome) else null
	var vivi := CARTELLA + "vivi/" + nome
	_vivo = texture != null and ResourceLoader.exists(vivi + "_tempo.png")
	# (senza le altre mani tutte e tre sono la prima; senza la mappa del tempo il disegno compare intero)
	_mat.set_shader_parameter(&"variante_b", load(vivi + "_b.png") if _vivo else texture)
	_mat.set_shader_parameter(&"variante_c", load(vivi + "_c.png") if _vivo else texture)
	_mat.set_shader_parameter(&"quando", load(vivi + "_tempo.png") if _vivo else null)
	_mano = -1


func _process(delta: float) -> void:
	_t += delta
	var m := 0 if fermi or not _vivo else int(_t * AL_SECONDO) % 3
	if m != _mano:
		_mano = m
		_mat.set_shader_parameter(&"mano", float(m))


## Il disegno nasce tratto dopo tratto in [param durata] secondi.
func traccia(durata := TreMani.BAMBINI_S, suono := true) -> void:
	_mat.set_shader_parameter(&"via", 0.0)
	visible = true
	if fermi or durata <= 0.0 or not is_inside_tree():
		_ferma()
		_quanto(&"traccia", 1.0)
		tracciato.emit()
		return
	_quanto(&"traccia", 0.0)
	if suono:
		Audio.suona(&"cera")
	_anima(&"traccia", 1.0, durata).finished.connect(tracciato.emit)


## Si consuma in [param durata] secondi; con [param togli] alla fine sparisce dal gioco.
func cancella(durata := 0.25, togli := false) -> void:
	if durata <= 0.0 or not is_inside_tree():
		_ferma()
		_sparito(togli)
		return
	_anima(&"via", 1.0, durata).finished.connect(_sparito.bind(togli))


## Quanto è tracciato (0-1), per i test.
func quanto_tracciato() -> float:
	return float(_mat.get_shader_parameter(&"traccia")) if _mat.get_shader_parameter(&"traccia") != null else 1.0


func _sparito(togli: bool) -> void:
	visible = false
	cancellato.emit()
	if togli:
		queue_free()


func _quanto(parametro: StringName, v: float) -> void:
	_mat.set_shader_parameter(parametro, v)


func _anima(parametro: StringName, a: float, durata: float) -> Tween:
	_ferma()
	var da: Variant = _mat.get_shader_parameter(parametro)
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(func(v: float): _quanto(parametro, v), float(da) if da != null else 0.0, a, durata)
	return _tween


func _ferma() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
