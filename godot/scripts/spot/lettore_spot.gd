class_name LettoreSpot
extends CanvasLayer
## Il lettore dello spot VHS della crociera (GDD, "Lo spot della crociera Jubilee"): dopo "Nuova partita", prima del
## risveglio, a schermo intero. Il video (assets/spot/spot.ogv, registrato pulito dalla regia) va sotto; sopra, dal
## vivo, il filtro della TV a tubo e della VHS di enigmi con il guasto e l'effetto dell'occhio, e l'audio: la sigla
## pulita, poi quella rovinata, la voce dello speaker e il ronzio. Tempi in scenes/spot/spot_inquadrature.json
## ("audio" e "filtro").
## I sottotitoli delle frasi dello speaker ("sottotitoli" nel JSON) vanno puliti sopra il filtro, sempre accesi:
## in basso al centro, bianchi col contorno scuro, nel Barlow dell'interfaccia (stile A scelto dall'utente).
## Si salta tenendo premuto un tasto qualunque (o un pulsante del joypad o del mouse) per [member tenere_per_saltare]
## secondi: un anello nell'angolo si riempie. Alla fine, o saltato, emette [signal finito] e, se c'è
## [member scena_dopo], passa a quella (col velo nero della Dissolvenza, come il menu).
## Uso dal menu (dopo la v0.3.9): LettoreSpot.avvia(get_tree(), SCENA_CARICAMENTO) al posto del cambio di scena.

signal finito

const INQUADRATURE := "res://scenes/spot/spot_inquadrature.json"
const SCENA := "res://scenes/spot/lettore_spot.tscn"

const VIDEO := "res://assets/spot/spot.ogv"

## Il video dello spot (null: [constant VIDEO]).
@export var video: VideoStream
## Gli effetti di enigmi (lavoro/spot-enigmi, docs/proposte/spot/effetti/LEGGIMI.md), dal vivo sopra il video:
## l'occhio ipnotico (OcchioIpnotico, mosso con "occhio" = progresso) e sopra tutto, dopo un BackBufferCopy, il filtro
## VHS. Le altre chiavi di "filtro" nel JSON (guasto, schermo_blu, play...) sono uniform del filtro VHS.
const SHADER_VHS := "res://shaders/spot/vhs.gdshader"
const SHADER_OCCHIO := "res://shaders/spot/occhio_ipnotico.gdshader"
const SCRIPT_OCCHIO := "res://scripts/spot/occhio_ipnotico.gd"
## Dove sta la pupilla nel video, nell'inquadratura 8 (UV dello schermo).
@export var centro_occhio := Vector2(0.5, 0.5)
@export var tenere_per_saltare := 1.0
@export_file("*.tscn") var scena_dopo := ""
@export var bus := &"Musica"
## La voce dello speaker (cartella in res://assets/spot/voce/, al posto di {voce} nei file dell'audio): la sceglie
## l'utente fra le tre di enigmi.
@export var voce := VOCE
const VOCE := "A_uomo_caldo"

var _dati: Dictionary
var _t := 0.0
var _audio: Array[Dictionary] = []     ## {voce: dict del JSON, player}
var _premuto := 0.0
var _tenuto := false
var _finito := false
@onready var _video: VideoStreamPlayer = $Video
@onready var _fermo: TextureRect = $Fermo
@onready var _occhio: ColorRect = $Occhio
@onready var _vhs: ColorRect = $Vhs
@onready var _anello: Control = $Anello
@onready var _sottotitolo: Label = $Sottotitolo


## Tutto quello che lo spot carica appena entra, per chi lo prepara prima (PrecaricaSala).
static func risorse() -> Array[String]:
	var out: Array[String] = [SCENA, VIDEO, SHADER_VHS, SHADER_OCCHIO, SCRIPT_OCCHIO]
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INQUADRATURE))
	for a: Dictionary in dati["audio"]:
		out.append(String(a["file"]).replace("{voce}", VOCE))
	return out.filter(func(r: String) -> bool: return ResourceLoader.exists(r))


## Mette il lettore sopra tutto e lo fa partire; alla fine passa a [param poi] (vuoto: resta lì, si ascolta
## [signal finito]).
static func avvia(albero: SceneTree, poi := "") -> LettoreSpot:
	var l := (load(SCENA) as PackedScene).instantiate() as LettoreSpot
	l.scena_dopo = poi
	albero.root.add_child(l)
	return l


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dati = JSON.parse_string(FileAccess.get_file_as_string(INQUADRATURE))
	if video == null and ResourceLoader.exists(VIDEO):
		video = load(VIDEO)
	_video.stream = video
	_vhs.visible = _effetto(_vhs, SHADER_VHS, "")
	if _effetto(_occhio, SHADER_OCCHIO, SCRIPT_OCCHIO):
		_occhio.set(&"centro", centro_occhio)
		# i fotogrammi saltati dell'occhio: l'immagine resta ferma, il video sotto va avanti (alla ripartenza salta
		# avanti e resta in passo con l'audio; proposta di enigmi del 23 ottobre)
		_occhio.connect(&"fermo", _ferma)
	else:
		_occhio.visible = false
	for a in _dati["audio"]:
		var file := String(a["file"]).replace("{voce}", voce)
		if not ResourceLoader.exists(file):
			push_warning("spot: manca l'audio " + file)
			continue
		var p := AudioStreamPlayer.new()
		p.stream = load(file)
		p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
		p.volume_db = float(a.get("volume_db", 0.0))
		add_child(p)
		_audio.append({"voce": a, "player": p})
	_anello.draw.connect(_disegna_anello)
	_sottotitolo.add_theme_font_override(&"font", StileMenu.barlow(true))
	_sottotitolo.add_theme_color_override(&"font_color", Color.WHITE)
	_sottotitolo.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	_sottotitolo.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.5))
	_sottotitolo.add_theme_constant_override(&"shadow_offset_x", 0)
	_sottotitolo.add_theme_constant_override(&"shadow_offset_y", 2)
	get_viewport().size_changed.connect(_misura_sottotitolo)
	_misura_sottotitolo()
	_video.play()
	# se la Dissolvenza del menu è nera, si schiarisce subito: lo spot comincia dal suo schermo blu
	if Dissolvenza.presente(get_tree()):
		Dissolvenza.di(get_tree()).schiarisci(0.3)


func _process(delta: float) -> void:
	if _finito:
		return
	_t += delta
	# il video comanda il tempo finché va (l'audio resta in passo anche se un fotogramma tarda)
	if _video.is_playing():
		_t = maxf(_t, _video.stream_position)
	else:
		_video.visible = _t < float(_dati["durata_video"])
	for e in _audio:
		_suona(e, _t)
	for campo in (_dati["filtro"][0] as Dictionary).keys():
		if campo == "t":
			continue
		var v := _chiave(campo)
		if campo == "occhio":
			if _occhio.visible:
				_occhio.set(&"progresso", v)
		elif _vhs.visible:
			(_vhs.material as ShaderMaterial).set_shader_parameter(campo, v)
	_sottotitola(_t)
	if _tenuto:
		_premuto += delta
		if _premuto >= tenere_per_saltare:
			_fine()
	else:
		_premuto = maxf(_premuto - delta * 2.0, 0.0)
	_anello.visible = _premuto > 0.0
	_anello.queue_redraw()
	if _t >= float(_dati["durata"]):
		_fine()


func _suona(e: Dictionary, t: float) -> void:
	var a: Dictionary = e["voce"]
	var p: AudioStreamPlayer = e["player"]
	var da := float(a["da"])
	var a_fine := float(a.get("a", da + p.stream.get_length()))
	if t >= da and t < a_fine:
		if not p.playing:
			p.play(t - da)
		var v := float(a.get("volume_db", 0.0))
		if a.has("sale_a_db"):
			v = lerpf(v, float(a["sale_a_db"]), clampf((t - da) / (a_fine - da), 0.0, 1.0))
		var sfuma := 1.0
		if a.has("sfuma_inizio"):
			sfuma = minf(sfuma, clampf((t - da) / float(a["sfuma_inizio"]), 0.0, 1.0))
		if a.has("sfuma_fine"):
			sfuma = minf(sfuma, clampf((a_fine - t) / float(a["sfuma_fine"]), 0.0, 1.0))
		p.volume_db = v + linear_to_db(maxf(sfuma, 0.0001))
	elif p.playing:
		p.stop()


## Mostra la frase che va al tempo [param t] (nessuna: il sottotitolo si spegne).
func _sottotitola(t: float) -> void:
	var testo := ""
	for s in _dati.get("sottotitoli", []):
		if t >= float(s["da"]) and t < float(s["a"]):
			testo = String(s["testo"])
	_sottotitolo.text = testo
	_sottotitolo.visible = testo != ""


## Carattere e contorno in proporzione all'altezza dello schermo (30 px a 720).
func _misura_sottotitolo() -> void:
	var h := get_viewport().get_visible_rect().size.y
	_sottotitolo.add_theme_font_size_override(&"font_size", roundi(h * 0.042))
	_sottotitolo.add_theme_constant_override(&"outline_size", maxi(roundi(h * 0.0075), 2))
	_sottotitolo.offset_top = -h * 0.21
	_sottotitolo.offset_bottom = -h * 0.067


func _ferma(acceso: bool) -> void:
	var tex := _video.get_video_texture()
	if acceso and tex:
		_fermo.texture = ImageTexture.create_from_image(tex.get_image())
	_fermo.visible = acceso and tex != null


## Il valore di [param campo] nelle chiavi "filtro" di [param dati] al tempo [param t] dello spot (lineare tra le
## chiavi). Lo usa anche la regia, per muovere l'occhio vero di Jilly con lo stesso progresso del lettore.
static func chiave(dati: Dictionary, campo: String, t: float) -> float:
	var chiavi: Array = dati["filtro"]
	if t <= float(chiavi[0]["t"]):
		return float(chiavi[0][campo])
	for i in chiavi.size() - 1:
		var a: Dictionary = chiavi[i]
		var b: Dictionary = chiavi[i + 1]
		if t <= float(b["t"]):
			return lerpf(float(a[campo]), float(b[campo]), (t - float(a["t"])) / maxf(float(b["t"]) - float(a["t"]), 1e-4))
	return float(chiavi[-1][campo])


## Mette sul ColorRect [param r] lo shader (letto dallo schermo) e lo script, se ci sono. Falso se manca lo shader.
func _effetto(r: ColorRect, shader: String, script: String) -> bool:
	if not ResourceLoader.exists(shader):
		push_warning("spot: manca l'effetto " + shader)
		return false
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	m.set_shader_parameter(&"dallo_schermo", true)
	r.material = m
	if script != "" and ResourceLoader.exists(script):
		r.set_script(load(script))
	return true


func _chiave(campo: String) -> float:
	return chiave(_dati, campo, _t)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		if not event.is_echo():
			_tenuto = event.is_pressed()
		get_viewport().set_input_as_handled()


func _disegna_anello() -> void:
	var c := _anello.size * 0.5
	var r := minf(c.x, c.y) - 3.0
	_anello.draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 3.0, true)
	_anello.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(_premuto / tenere_per_saltare, 0.0, 1.0), 48,
			Color(1, 1, 1, 0.9), 3.0, true)


## Lo spot è finito (o saltato): tutto zitto, poi la scena dopo.
func _fine() -> void:
	if _finito:
		return
	_finito = true
	_video.stop()
	_sottotitolo.visible = false
	for e in _audio:
		(e["player"] as AudioStreamPlayer).stop()
	finito.emit()
	if scena_dopo != "":
		await Dissolvenza.di(get_tree()).scurisci(0.4)
		get_tree().change_scene_to_file(scena_dopo)
	queue_free()
