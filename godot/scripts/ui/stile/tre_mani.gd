class_name TreMani
extends RefCounted
## Sullo schermo scrivono in tre, e ognuno ha la sua mano. Tutto quello che compare sopra il gioco passa da qui.
##
##   LA NAVE fa le PAROLE: voci, opzioni, la fine. Smalto crema e ottone; secca, 90-140 ms, senza rimbalzi.
##   I BAMBINI fanno i DISEGNI: inviti, aiuti, salvataggio, traguardi (DisegnoPastello). Il turchese indica, tu sei l'omino
##     arancione; mai il rosa. Si traccia in 0,2-0,5 s, poi bolle a 6 al secondo.
##   LEI non scrive e non disegna mai: è luce, acqua, un occhio. Rosa. Niente di suo dura meno di 1,5 s.
##
## COSA USARE
##   TreMani.CREMA, .accento(), .TURCHESE, .TU, .LEI      i colori (accento: ottone, e rosso dopo il blackout)
##   TreMani.tema()                                       il tema di tutto il gioco (res://ui/tema/tema.tres lo usa già)
##   StileMenu.tema(), StileMenu.voce("Riprendi")         lo stesso, con le voci grandi del titolo e della pausa
##   DisegnoPastello.nuovo("corri", 120)                  un disegno vivo; .traccia(), .cancella()
##   TreMani.CORPO, .MINIMO, .VOCE, .TITOLO               le misure a 1280×720: niente sotto MINIMO
## Se una mano entra nel foglio di un'altra è voluto, e succede tre volte in tutto: «Rimani», la luna rosa, l'ultima pagina
## dell'album.

# La nave
const CREMA := Color(0.910, 0.875, 0.784)
const CREMA_SPENTA := Color(0.910, 0.875, 0.784, 0.62)
const OTTONE := Color(0.788, 0.647, 0.369)
const ROSSO := Color(0.929, 0.141, 0.090)
const NOTTE := Color(0.020, 0.026, 0.031)
# I bambini
const TURCHESE := Color(0.157, 0.667, 0.686)
const TU := Color(0.925, 0.471, 0.157)
# Lei
const LEI := Color(1.0, 0.302, 0.659)

const MINIMO := 18
const CORPO := 20
const VOCE := 30
const TITOLO := 40
## I tempi (s).
const NAVE_S := 0.11
const BAMBINI_S := 0.35
const LEI_S := 1.5

const BARLOW := preload("res://ui/fonts/Barlow-Regular.ttf")
const BARLOW_FORTE := preload("res://ui/fonts/Barlow-SemiBold.ttf")
const OSWALD := preload("res://ui/fonts/Oswald.ttf")

## Quanto è grande il testo (Preferenze «testo»: 100, 125, 150%).
const TESTO := [1.0, 1.25, 1.5]

static var _tema: Theme
## Gli stili che prendono il colore dell'accento, con la loro opacità: [stile, proprietà, alfa].
static var _accesi: Array = []
static var _accento := OTTONE


## Il colore della scelta: ottone finché la nave è viva, rosso d'emergenza dopo il blackout.
static func accento() -> Color:
	return _accento


## Passa da ottone a rosso (o torna): tutto quello che usa [method tema] cambia da sé.
static func rovina(blackout: bool) -> void:
	_accento = ROSSO if blackout else OTTONE
	for s in _accesi:
		(s[0] as Resource).set(s[1], Color(_accento, s[2]))
	for t in [_tema, ThemeDB.get_project_theme()]:
		if t:
			_colori_accento(t)


## Il tema del progetto (caricato dal file) prende gli stili vivi di qui, così l'accento cambia dappertutto.
static func collega_progetto() -> void:
	var p := ThemeDB.get_project_theme()
	if p:
		p.merge_with(tema())


## Una misura di carattere con la grandezza scelta dal giocatore.
static func misura(px: int) -> int:
	return roundi(px * float(TESTO[clampi(int(Preferenze.valore(&"testo")), 0, 2)]))


## La grandezza del testo è cambiata: i temi la seguono subito.
static func aggiorna_testo() -> void:
	for t: Theme in [tema(), ThemeDB.get_project_theme(), StileMenu.tema()]:
		if t:
			t.default_font_size = misura(CORPO)
			for tipo in ["TabContainer", "TabBar"]:
				t.set_font_size("font_size", tipo, CORPO if misura(CORPO) == CORPO else 22)


static func tema() -> Theme:
	if _tema == null:
		_tema = _crea()
	return _tema


## Oswald (voci e titoli) col peso (200-700) e lo spazio fra le lettere (px).
static func oswald(peso := 400, spaziatura := 0) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = OSWALD
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
	f.spacing_glyph = spaziatura
	return f


static func _colori_accento(t: Theme) -> void:
	for tipo in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		t.set_color("font_pressed_color", tipo, _accento.lightened(0.35))
	t.set_color("font_selected_color", "TabContainer", _accento.lightened(0.45))
	t.set_color("font_selected_color", "TabBar", _accento.lightened(0.45))
	t.set_color("font_hover_color", "PopupMenu", _accento.lightened(0.5))


static func _acceso(s: Resource, proprieta: StringName, alfa: float) -> void:
	s.set(proprieta, Color(_accento, alfa))
	_accesi.append([s, proprieta, alfa])


## Un colore di un tuo stile che segue l'accento: ottone, poi rosso.
static func segui_accento(s: Resource, proprieta: StringName, alfa := 1.0) -> void:
	tema()
	_acceso(s, proprieta, alfa)


static func _lastra(colore: Color, margine_x := 14.0, margine_y := 5.0, raggio := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colore
	s.set_corner_radius_all(raggio)
	s.content_margin_left = margine_x
	s.content_margin_right = margine_x
	s.content_margin_top = margine_y
	s.content_margin_bottom = margine_y
	return s


static func _crea() -> Theme:
	_accesi.clear()
	var t := Theme.new()
	t.default_font = BARLOW
	t.default_font_size = CORPO
	t.set_color("font_color", "Label", CREMA)

	# il fuoco: una riga d'ottone a sinistra e un velo, uguale per ogni controllo
	var fuoco := _lastra(OTTONE)
	fuoco.border_width_left = 3
	_acceso(fuoco, &"bg_color", 0.13)
	_acceso(fuoco, &"border_color", 1.0)
	var lamina := _lastra(Color(CREMA, 0.055))
	var sopra := _lastra(Color(CREMA, 0.10))
	var premuto := _lastra(OTTONE)
	_acceso(premuto, &"bg_color", 0.24)
	var spento := _lastra(Color(CREMA, 0.025))
	for tipo in ["Button", "OptionButton"]:
		t.set_stylebox("normal", tipo, lamina)
		t.set_stylebox("hover", tipo, sopra)
		t.set_stylebox("pressed", tipo, premuto)
		t.set_stylebox("hover_pressed", tipo, premuto)
		t.set_stylebox("disabled", tipo, spento)
	var niente := _lastra(Color(0, 0, 0, 0), 8.0, 3.0)
	for tipo in ["CheckButton", "CheckBox"]:
		for stato in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			t.set_stylebox(stato, tipo, niente)
	for tipo in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		t.set_stylebox("focus", tipo, fuoco)
		t.set_color("font_color", tipo, CREMA)
		t.set_color("font_hover_color", tipo, Color.WHITE)
		t.set_color("font_focus_color", tipo, Color.WHITE)
		t.set_color("font_hover_pressed_color", tipo, Color.WHITE)
		t.set_color("font_disabled_color", tipo, Color(CREMA, 0.38))
	_colori_accento(t)

	# le lastre
	var pannello := _lastra(Color(NOTTE, 0.93), 24.0, 20.0, 4)
	pannello.border_color = Color(CREMA, 0.10)
	pannello.set_border_width_all(1)
	t.set_stylebox("panel", "PanelContainer", pannello)
	t.set_stylebox("panel", "Panel", pannello)
	var foglio := _lastra(Color(0, 0, 0, 0), 6.0, 14.0)
	t.set_stylebox("panel", "TabContainer", foglio)
	var tendina := _lastra(Color(0.045, 0.052, 0.058, 0.985), 8.0, 8.0)
	tendina.border_color = Color(CREMA, 0.16)
	tendina.set_border_width_all(1)
	t.set_stylebox("panel", "PopupMenu", tendina)
	t.set_stylebox("panel", "TooltipPanel", tendina)
	var riga := _lastra(OTTONE, 8.0, 3.0)
	_acceso(riga, &"bg_color", 0.20)
	t.set_stylebox("hover", "PopupMenu", riga)
	t.set_color("font_color", "PopupMenu", CREMA)
	t.set_constant("v_separation", "PopupMenu", 8)

	# le schede
	var scheda := _lastra(OTTONE, 13.0, 8.0, 0)
	scheda.bg_color = Color(0, 0, 0, 0)
	scheda.border_width_bottom = 2
	_acceso(scheda, &"border_color", 1.0)
	var schede_font := oswald(400, 1)
	var scheda_no := _lastra(Color(0, 0, 0, 0), 13.0, 8.0, 0)
	for tipo in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_selected", tipo, scheda)
		t.set_stylebox("tab_unselected", tipo, scheda_no)
		t.set_stylebox("tab_hovered", tipo, scheda_no)
		t.set_stylebox("tab_focus", tipo, fuoco)
		t.set_color("font_unselected_color", tipo, CREMA_SPENTA)
		t.set_color("font_hovered_color", tipo, CREMA)
		t.set_font("font", tipo, schede_font)
		t.set_font_size("font_size", tipo, CORPO)

	# cursori e barre
	var binario := _lastra(Color(CREMA, 0.16), 0.0, 2.0, 2)
	var corso := _lastra(OTTONE, 0.0, 2.0, 2)
	_acceso(corso, &"bg_color", 0.9)
	t.set_stylebox("slider", "HSlider", binario)
	t.set_stylebox("grabber_area", "HSlider", corso)
	t.set_stylebox("grabber_area_highlight", "HSlider", corso)
	t.set_stylebox("background", "ProgressBar", binario)
	t.set_stylebox("fill", "ProgressBar", corso)
	for tipo in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", tipo, _lastra(Color(CREMA, 0.05), 3.0, 3.0, 3))
		for stato in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(stato, tipo, _lastra(Color(CREMA, 0.28), 3.0, 3.0, 3))
	t.set_constant("separation", "HBoxContainer", 10)
	return t
