class_name RiepilogoCapitolo
extends CanvasLayer
## «Siete stati insieme»: la fine del capitolo (build di stupore, interfaccia 7). «FINE DEL CAPITOLO 1» l'ha appena scritto un
## bambino (Hud.show_banner); sotto, con l'educazione della nave: quanto siete stati insieme, quante volte ti ha rimesso a
## posto coi cerotti in fila, le Polaroid, le notti in cui ti hanno aspettato (NottiVere: dal 12 agosto 1997 a oggi). A destra i due ritratti tuoi, quello che ti ha
## fatto lei e quello che ti hanno fatto loro. Niente crediti (stanno in Opzioni, Gioco, Riconoscimenti).
## Un tasto mostra subito tutto; un altro, o tenerlo [constant TIENI] s, riporta al titolo; da soli dopo [constant DA_SOLO] s.
##
## I ritratti li mette chi li fa: RiepilogoCapitolo.ritratto_di_lei = texture (la foto ricordo della torre),
## RiepilogoCapitolo.ritratto_di_loro = texture (il foglio dei bambini). Quella di prima: scartati/riepilogo_050.gd.

signal finito

## Quando compare ogni riga (s): tempo, volte, Polaroid, notti, ritratti.
const TEMPI := [0.3, 1.2, 2.1, 3.0, 4.4]
## Da qui un tasto riporta al titolo.
const TASTO_DOPO := 5.4
const TIENI := 1.0
const DA_SOLO := 35.0
## Sopra la scritta della fine (Hud.LIVELLO_SCRITTA, 90), sotto il menu di pausa (100).
const LIVELLO := 95
const X := 96.0

static var ritratto_di_lei: Texture2D
static var ritratto_di_loro: Texture2D

var polaroid := 0
var tempo := 0.0
var morti := 0
## I cerotti in fila: uno per presa, più quello che non sai chi te l'ha messo (ColpoSonno).
var cerotti := 0
var notti := 0
## Le righe di parole, in ordine (per i test).
var righe: Array[Label] = []

var _t := 0.0
var _tenuto := 0.0
var _fatto := false
var _pezzi: Array = []          # [quando, Control, chiamata]
var _invito: Label
var _fondo: ColorRect


## Crea il riepilogo coi contatori di adesso e lo mette in [param genitore].
static func mostra(genitore: Node) -> RiepilogoCapitolo:
	var r := RiepilogoCapitolo.new()
	r.name = "RiepilogoCapitolo"
	r.polaroid = PolaroidPhoto.quante_trovate()
	r.tempo = GameState.tempo_gioco
	r.morti = GameState.morti_totali
	r.cerotti = maxi(r.morti, Cerotti.quanti())
	r.notti = NottiVere.quante()
	genitore.add_child(r)
	return r


func _ready() -> void:
	MenuMemoria.segna_capitolo_finito()      # l'alba del titolo
	layer = LIVELLO
	Traguardi.dai(&"fine")
	if morti == 0:
		Traguardi.dai(&"mai_avuto")
	if Pagine.segna_fine() > 1:
		Traguardi.dai(&"ci_sei_gia")
	_fondo = ColorRect.new()
	_fondo.color = Color.BLACK
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	var titolo := titolo_dei_bambini()
	_fondo.add_child(titolo)
	titolo.traccia(0.0, false)          # (l'ha già scritto la scritta di prima, nello stesso posto)

	var y := 292.0
	_riga(tr("Siete stati insieme %s") % GameState.tempo_leggibile(tempo), y, TEMPI[0], 34)
	y += 62.0
	_riga(volte(morti), y, TEMPI[1], 26)
	if cerotti > 0:
		y += 46.0
		_cerotti(y)
		y += 14.0
	y += 58.0
	_riga(tr("Polaroid %d su %d") % [polaroid, PolaroidPhoto.NOMI_RACCOLTA.size()], y, TEMPI[2], 26)
	_tacche(y)
	y += 56.0
	_riga(tr("Ti hanno aspettato %s notti") % migliaia(notti), y, TEMPI[3], 26)
	_ritratti()
	_invito = _etichetta(tr("Premi un tasto per tornare al titolo"), 664.0, TreMani.MINIMO)
	_invito.modulate.a = 0.0


## «Ti ha rimesso a posto 12 volte»: non si muore, qui.
static func volte(n: int) -> String:
	if n <= 0:
		return Lingua.t("Non ti ha mai avuto")
	return Lingua.t("Ti ha rimesso a posto una volta") if n == 1 else Lingua.t("Ti ha rimesso a posto %d volte") % n


## 10726 -> «10.726», o «10,726» in inglese.
static func migliaia(n: int) -> String:
	var t := str(n)
	var out := ""
	while t.length() > 3:
		out = ("," if TranslationServer.get_locale().begins_with("en") else ".") + t.right(3) + out
		t = t.left(-3)
	return t + out


## «FINE DEL CAPITOLO 1» in arancione, a mano, nella lingua del gioco, al suo posto in alto a sinistra.
static func titolo_dei_bambini() -> DisegnoPastello:
	var d := DisegnoPastello.nuovo("fine_en" if TranslationServer.get_locale().begins_with("en") else "fine_it", 10)
	d.name = "Titolo"
	d.custom_minimum_size = Vector2.ZERO
	d.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	d.offset_left = X - 24.0
	d.offset_right = d.offset_left + 600.0
	d.offset_top = 48.0 - 360.0
	d.offset_bottom = d.offset_top + 200.0
	d.rotation = -0.022
	return d


func _etichetta(testo: String, y: float, misura: int) -> Label:
	var l := StileMenu.etichetta(testo, TreMani.oswald(400, 1) if misura > TreMani.MINIMO else TreMani.BARLOW, misura, TreMani.CREMA)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	l.offset_left = X
	l.offset_top = y - 360.0 - misura * 0.75
	_fondo.add_child(l)
	return l


func _riga(testo: String, y: float, quando: float, misura: int) -> void:
	var l := _etichetta(testo, y, misura)
	l.modulate.a = 0.0
	righe.append(l)
	_pezzi.append([quando, l, func():
		Audio.suona(&"ui_fuoco")
		l.create_tween().tween_property(l, ^"modulate:a", 1.0, TreMani.NAVE_S)])


## Un cerotto per volta, in fila; oltre dodici si accavallano, come in una scatola.
func _cerotti(y: float) -> void:
	var n := mini(cerotti, 40)
	var passo := minf(46.0, 540.0 / n)
	for i in n:
		var d := DisegnoPastello.nuovo("cerotto", 48)
		d.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		d.offset_left = X - 6.0 + passo * i
		d.offset_top = y - 360.0 - 24.0 + (3.0 if i % 2 else -3.0)
		d.offset_right = d.offset_left + 48.0
		d.offset_bottom = d.offset_top + 48.0
		d.pivot_offset = Vector2(24, 24)
		d.rotation = [-0.2, 0.35, 0.05, -0.45, 0.25][i % 5]
		d.visible = false
		_fondo.add_child(d)
		_pezzi.append([TEMPI[1] + 0.25 + minf(0.09, 0.9 / n) * i, d, func(): d.traccia(0.12, i % 3 == 0)])


## Le sedici Polaroid in piccolo: quelle trovate piene, le altre solo l'orlo.
func _tacche(y: float) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	fila.offset_left = X + 220.0
	fila.offset_top = y - 360.0 - 10.0
	fila.modulate.a = 0.0
	for i in PolaroidPhoto.NOMI_RACCOLTA.size():
		var p := Panel.new()
		var s := StyleBoxFlat.new()
		var presa := PolaroidPhoto.trovata(i + 1)
		s.bg_color = Color(TreMani.CREMA, 0.9 if presa else 0.0)
		s.border_color = Color(TreMani.CREMA, 0.9 if presa else 0.3)
		s.set_border_width_all(1)
		s.border_width_bottom = 5 if presa else 1
		p.add_theme_stylebox_override("panel", s)
		p.custom_minimum_size = Vector2(15, 19)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if presa:
			s.bg_color = Color(0.22, 0.30, 0.31)
		fila.add_child(p)
	_fondo.add_child(fila)
	_pezzi.append([TEMPI[2] + 0.1, fila, func(): fila.create_tween().tween_property(fila, ^"modulate:a", 1.0, 0.2)])


## Quello che ti ha fatto lei e quello che ti hanno fatto loro. Se non ci sono, la foto dell'ultimo posto: vuoto.
func _ritratti() -> void:
	var foto := []
	if ritratto_di_lei:
		foto.append(ritratto_di_lei)
	if ritratto_di_loro:
		foto.append(ritratto_di_loro)
	if foto.is_empty():
		var im := FotoDelLuogo.immagine()
		if im == null:
			return
		foto.append(ImageTexture.create_from_image(im))
	for i in foto.size():
		var t: Texture2D = foto[i]
		var alto := 300.0
		var largo := alto * t.get_width() / t.get_height()
		var carta := PanelContainer.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.90, 0.885, 0.84)
		s.set_content_margin_all(12)
		s.content_margin_bottom = 40
		s.shadow_color = Color(0, 0, 0, 0.7)
		s.shadow_size = 14
		carta.add_theme_stylebox_override("panel", s)
		var r := TextureRect.new()
		r.texture = t
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.custom_minimum_size = Vector2(largo, alto)
		carta.add_child(r)
		carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carta.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		var da_destra := 110.0 + (foto.size() - 1 - i) * 285.0
		carta.offset_right = -da_destra
		carta.offset_left = -da_destra - largo - 24.0
		carta.offset_top = -190.0 + 46.0 * i
		carta.offset_bottom = carta.offset_top + alto + 52.0
		carta.pivot_offset = Vector2(largo * 0.5, alto * 0.5)
		carta.rotation = -0.045 if i == 0 else 0.06
		carta.modulate.a = 0.0
		_fondo.add_child(carta)
		_pezzi.append([TEMPI[4] + 0.5 * i, carta, func(): carta.create_tween().tween_property(carta, ^"modulate:a", 1.0, 0.8)])


func _process(delta: float) -> void:
	_t += delta
	while not _pezzi.is_empty():
		var primo := -1
		for i in _pezzi.size():
			if _pezzi[i][0] <= _t:
				primo = i
				break
		if primo < 0:
			break
		var p: Array = _pezzi.pop_at(primo)
		(p[1] as Control).visible = true
		(p[2] as Callable).call()
	if _t >= TASTO_DOPO:
		_invito.modulate.a = minf(0.62, (_t - TASTO_DOPO) / 1.0)
	_tenuto = _tenuto + delta if Input.is_action_pressed(&"skip") else 0.0
	if _t >= DA_SOLO or _tenuto >= TIENI:
		_al_titolo()


func _unhandled_input(event: InputEvent) -> void:
	if _t < 0.5 or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if pronto_al_tasto():
			_al_titolo()
		else:
			_t = maxf(_t, TASTO_DOPO - 0.4)       # (tutto subito, e un attimo per guardarlo)


## Vero quando si vede tutto, e un tasto riporta al titolo.
func pronto_al_tasto() -> bool:
	return _t >= TASTO_DOPO


func _al_titolo() -> void:
	if _fatto:
		return
	_fatto = true
	finito.emit()
	Game.return_to_title()
