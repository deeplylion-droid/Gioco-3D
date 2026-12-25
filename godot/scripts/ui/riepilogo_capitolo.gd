class_name RiepilogoCapitolo
extends CanvasLayer
## «Siete stati insieme»: la fine del capitolo (build di stupore, interfaccia 7). «FINE DEL CAPITOLO 1» l'ha appena scritto un
## bambino (Hud.show_banner); sotto, con l'educazione della nave: quanto siete stati insieme, quante volte ti ha rimesso a
## posto coi cerotti in fila, le Polaroid, le notti in cui ti hanno aspettato (NottiVere: dal 12 agosto 1997 a oggi). A destra tre foto, coi loro angolini:
## ieri (la foto nera, finita di svilupparsi), stanotte (quella del flash nella torre: chi l'ha saltato ha il posto vuoto) e una ancora
## nera, che non si spiega. Niente scritte. Niente crediti (stanno in Opzioni, Gioco, Riconoscimenti).
## Un tasto mostra subito tutto; un altro, o tenerlo [constant TIENI] s, riporta al titolo; da soli dopo [constant DA_SOLO] s.
## Quella di prima: scartati/riepilogo_050.gd.

signal finito

## Quando compare ogni riga (s): tempo, volte, Polaroid, notti, foto.
const TEMPI := [0.3, 1.2, 2.1, 3.0, 4.4]
## Da qui un tasto riporta al titolo.
const TASTO_DOPO := 5.4
const TIENI := 1.0
const DA_SOLO := 35.0
## Sopra la scritta della fine (Hud.LIVELLO_SCRITTA, 90), sotto il menu di pausa (100).
const LIVELLO := 95
const X := 96.0

## I tre posti sulla pagina: centro (dal mezzo del bordo destro, su 1280 x 720) e quanto pendono. Ieri, stanotte, la nera.
const POSTI := [[Vector2(-456, -164), -0.045], [Vector2(-178, -128), 0.055], [Vector2(-322, 150), -0.018]]
const FOTO_ALTA := 262.0
const FOTO_OGNI := 0.4

var polaroid := 0
var tempo := 0.0
var morti := 0
## I cerotti in fila: uno per presa, più quello che non sai chi te l'ha messo (ColpoSonno).
var cerotti := 0
var notti := 0
## Le righe di parole, in ordine (per i test).
var righe: Array[Label] = []
## I tre posti delle foto: ieri, stanotte, la nera. Dentro c'è un nodo "Foto", se la foto c'è.
var posti: Array[Control] = []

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
	_foto()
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


## La pagina con le tre foto: prima gli angolini, tutti insieme, poi una foto per volta nel suo posto.
func _foto() -> void:
	var ieri := _nera(1.0)
	var stanotte: Control = null
	var t := FotoSpeciali.texture(&"scivoli")
	if t:
		stanotte = TextureRect.new()
		stanotte.texture = t
		stanotte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stanotte.stretch_mode = TextureRect.STRETCH_SCALE
		stanotte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		stanotte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tre: Array = [ieri, stanotte, _nera(0.0)]
	var misura := Vector2(FOTO_ALTA * 1024.0 / 1245.0, FOTO_ALTA)
	for i in POSTI.size():
		var posto := Control.new()
		posto.name = ["Ieri", "Stanotte", "Nera"][i]
		posto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		posto.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		var c: Vector2 = POSTI[i][0]
		posto.offset_left = c.x - misura.x * 0.5
		posto.offset_right = c.x + misura.x * 0.5
		posto.offset_top = c.y - misura.y * 0.5
		posto.offset_bottom = c.y + misura.y * 0.5
		posto.pivot_offset = misura * 0.5
		posto.rotation = POSTI[i][1]
		posto.modulate.a = 0.0
		_fondo.add_child(posto)
		posti.append(posto)
		_pezzi.append([TEMPI[4], posto, func(): posto.create_tween().tween_property(posto, ^"modulate:a", 1.0, 0.5)])
		var foto: Control = tre[i]
		if foto:
			foto.name = "Foto"
			foto.position = Vector2.ZERO
			foto.size = misura
			foto.modulate.a = 0.0
			posto.add_child(foto)
			_pezzi.append([TEMPI[4] + 0.2 + FOTO_OGNI * i, foto, func(): foto.create_tween().tween_property(foto, ^"modulate:a", 1.0, 0.6)])
		posto.add_child(_angolini(misura))


## La Polaroid della tasca, sviluppata fino a [param quanto]: 1 è la foto di ieri finita, 0 una che non è ancora stata scattata.
static func _nera(quanto: float) -> Control:
	var f := FotoNera.riquadro(FOTO_ALTA)
	((f.get_child(0) as TextureRect).material as ShaderMaterial).set_shader_parameter(&"sviluppo", quanto)
	return f


## I quattro angolini di carta che tengono la foto alla pagina, un poco più larghi di lei.
static func _angolini(misura: Vector2) -> Control:
	var a := Control.new()
	a.name = "Angolini"
	a.size = misura
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func():
		const LATO := 30.0
		const FUORI := 4.0
		for k in 4:
			var v := Vector2(k % 2, k / 2)
			var verso := Vector2.ONE - v * 2.0
			var p := v * misura - verso * FUORI
			var x := p + Vector2(verso.x * LATO, 0.0)
			var y := p + Vector2(0.0, verso.y * LATO)
			a.draw_colored_polygon(PackedVector2Array([p, x, y]), Color(0.34, 0.30, 0.245))
			a.draw_line(x, y, Color(0.47, 0.42, 0.34), 1.5, true))
	return a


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
