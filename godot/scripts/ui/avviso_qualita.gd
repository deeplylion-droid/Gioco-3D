class_name AvvisoQualita
extends CanvasLayer
## La prova della qualità ha cambiato il preset a chi giocava già: un disegno, due parole, e un tasto da tenere premuto per
## tornare com'era (coordinatore, 25 dicembre: mai in silenzio). Sta in basso, non ferma il gioco e se ne va da solo.

const DURA := 14.0
const TIENI := 1.0
const NOMI := {"basso": "Basso", "medio": "Medio", "alto": "Alto", "ultra": "Ultra"}

var prima := ""
var adesso := ""
## Quanti secondi resta ancora: parte quando lo schermo è libero e il giocatore lo vede.
var resta := DURA
signal chiuso(tornato: bool)

var _tenuto := 0.0
var _riga: HBoxContainer
var _barra: ProgressBar


static func nuovo(era: String, e: String) -> AvvisoQualita:
	var a := AvvisoQualita.new()
	a.prima = era
	a.adesso = e
	return a


func _ready() -> void:
	name = "AvvisoQualita"
	layer = 40
	_riga = HBoxContainer.new()
	_riga.theme = TreMani.tema()
	_riga.add_theme_constant_override("separation", 18)
	_riga.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_riga.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_riga.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_riga.offset_bottom = -64
	_riga.modulate.a = 0.0
	add_child(_riga)
	_riga.add_child(DisegnoPastello.nuovo("guarda", 84.0))
	var parole := VBoxContainer.new()
	parole.alignment = BoxContainer.ALIGNMENT_CENTER
	_riga.add_child(parole)
	parole.add_child(_scritta(Lingua.t("La grafica è passata da %s a %s: così va liscia.") % [Lingua.t(NOMI.get(prima, "Personalizzato")), Lingua.t(NOMI[adesso])]))
	parole.add_child(_scritta(Lingua.t("Tieni premuto per tornare com'era")))
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.max_value = TIENI
	_barra.custom_minimum_size.y = 6
	parole.add_child(_barra)
	_riga.add_child(TastoDisegnato.nuovo([&"interact"], 56.0))


func _scritta(testo: String) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", TreMani.misura(TreMani.MINIMO))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _process(delta: float) -> void:
	if get_tree().paused or not Dissolvenza.schermo_libero(get_tree()):
		return
	passo(delta, Input.is_action_pressed(&"interact"))


## Un passo, col tasto [param premuto] o no (anche per i test).
func passo(delta: float, premuto: bool) -> void:
	resta -= delta
	_tenuto = _tenuto + delta if premuto else 0.0
	_barra.value = _tenuto
	_riga.modulate.a = clampf(minf((DURA - resta) / 0.5, resta / 0.8), 0.0, 1.0)
	if _tenuto >= TIENI:
		_torna()
	elif resta <= 0.0 and _tenuto <= 0.0:
		_chiudi(false)


## Com'era prima: da qui è una scelta del giocatore, e la prova non si rifà.
func _torna() -> void:
	Grafica.applica_preset(prima)
	_chiudi(true)


func _chiudi(tornato: bool) -> void:
	set_process(false)
	chiuso.emit(tornato)
	queue_free()
