class_name Pausa
extends CanvasLayer
## La pausa (build di stupore, interfaccia 2): l'acqua ti copre gli occhi, le voci stanno in fila a sinistra. Qui sei salvo:
## non si muore, non salta fuori niente, nessun suono arriva all'improvviso. Ma dopo il blackout, se resti fermo, lei ti
## viene a vedere: un chiarore, poi passa dietro le parole, poi il suo occhio contro il vetro guarda la voce che scegli. Un
## tasto e si allontana di un gradino, senza fretta. Al settantacinquesimo secondo «Riprendi» diventa «Rimani», una volta
## per partita; e fa sempre la stessa cosa.
## La crea Game (il nodo PauseOverlay). [member vetro] falso: il velo grigio della 0.6.1, senza lei.

signal riprendi_chiesto
signal scelta(voce: StringName)

static var vetro := true
## Opzione «Pausa tranquilla»: solo l'acqua, per chi si ferma perché ne ha bisogno.
static var tranquilla := false

## Da quanti secondi è fermo: il chiarore, il passaggio, l'occhio, «Rimani».
const SOGLIE := [12.0, 25.0, 45.0, 75.0]
## Dove la paura è già alta (blackout della sala, torre, tunnel) i tempi si accorciano.
const FRETTA := 0.7
const SALE := 0.34
const CALA := 0.28
const GOCCE := 1.8
const NOMI: Array[StringName] = [&"riprendi", &"polaroid", &"opzioni", &"comandi", &"titolo", &"esci"]
const VOCI := ["Riprendi", "Polaroid", "Opzioni", "Comandi", "Torna al titolo", "Esci dal gioco"]
const X := 96.0
const Y := 312.0
const PASSO := 52.0
## Dove sta l'occhio (UV): il centro a (960, 330) su 1280×720.
const POSTO_OCCHIO := Vector2(0.75, 0.458)

## Da quanti secondi non tocca niente, e il gradino in cui è lei (0 non c'è, 4 «Rimani»).
var fermo := 0.0
var gradino := 0
## Per gli scatti e i test: il tempo corre così tante volte.
var velocita := 1.0

var _voci := {}                    # nome -> Button
var _scelto := 0
var _acqua: CanvasLayer
var _velo: ColorRect
var _mat: ShaderMaterial
var _avviso: Label
var _livello := 0.0
var _aperta := false
var _calando := false
var _tempo := 0.0
var _rosa := 0.0
var _occhio := 0.0
var _lei := Vector2(0.86, 0.26)
var _guarda := 0.0
var _palpebra := 0.0
var _battito := 4.0
var _passaggio := -1.0             # da quanti secondi sta passando dietro le voci
var _gocce := 0.0
var _canto: Node
var _canto_n := 0
var _canto_t := 0.0
var _rimani := -1.0                # da quanti secondi si sta scrivendo «Rimani»
var _fps_prima := -1
var _x := X
var _aperta_da := 0
var _torno: Button
var _scritta_torno: Label
var _in_diretta := false
var _giro := 0.0


func _init() -> void:
	name = "PauseOverlay"
	layer = 100
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_acqua = CanvasLayer.new()
	_acqua.name = "Acqua"
	_acqua.layer = 99
	_acqua.visible = false
	add_child(_acqua)
	_velo = ColorRect.new()
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_acqua.add_child(_velo)
	if vetro:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/ui/acqua_pausa.gdshader")
		_mat.set_shader_parameter(&"occhi", load("res://assets/ui/pausa/occhio.webp"))
		_velo.material = _mat
	else:
		_velo.color = Color(0, 0, 0, 0.6)
	var radice := Control.new()
	radice.name = "Voci"
	radice.theme = _tema()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(radice)
	for i in NOMI.size():
		var b := _voce(NOMI[i], VOCI[i])
		radice.add_child(b)
		b.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		b.offset_left = X - 14.0
		b.offset_top = Y - 360.0 + PASSO * i - 6.0
		b.offset_right = b.offset_left + 380.0
		b.offset_bottom = b.offset_top + 48.0
		b.focus_entered.connect(_su_scelta.bind(i))
		_voci[NOMI[i]] = b
	StileMenu.collega_voci(_voci.values())
	_avviso = StileMenu.etichetta("", TreMani.BARLOW, 20, TreMani.CREMA_SPENTA)
	_avviso.name = "Avviso"
	_avviso.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_avviso.offset_left = X
	_avviso.offset_top = Y - 360.0 - 56.0
	_avviso.offset_right = X + 460.0
	radice.add_child(_avviso)
	_torno = _voce(&"torno", "Torno subito")
	_torno.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	radice.add_child(_torno)
	_scritta_torno = StileMenu.etichetta("Torno subito", StileMenu.oswald(300, 6), 34, TreMani.CREMA_SPENTA)
	_scritta_torno.name = "TornoSubito"
	_scritta_torno.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_scritta_torno.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_scritta_torno.position.y -= 60.0
	_scritta_torno.visible = false
	radice.add_child(_scritta_torno)
	Preferenze.segui(self, _posa_voci)


## In diretta le voci stanno dalla parte senza webcam, e c'è «Torno subito».
func _posa_voci() -> void:
	var dir := Diretta.angolo()
	_x = X if dir != Diretta.BASSO_SINISTRA and dir != Diretta.ALTO_SINISTRA else 1280.0 - 380.0 - X
	var tutte := NOMI.duplicate()
	_torno.visible = dir != Diretta.NO
	for i in tutte.size():
		var b: Button = _voci[tutte[i]]
		b.offset_left = _x - 14.0
		b.offset_right = b.offset_left + 380.0
	_torno.offset_left = _x - 14.0
	_torno.offset_right = _torno.offset_left + 380.0
	_torno.offset_top = Y - 360.0 - PASSO - 6.0
	_torno.offset_bottom = _torno.offset_top + 48.0
	_avviso.offset_left = _x
	_avviso.offset_right = _x + 460.0
	_avviso.offset_top = Y - 360.0 - 56.0 - (PASSO if _torno.visible else 0.0)
	StileMenu.collega_voci(([_torno] if _torno.visible else []) + _voci.values())


## Vero mentre lo schermo è lasciato a chi guarda la diretta: niente voci, lei che gira ogni 90-180 secondi, niente canto.
func in_diretta() -> bool:
	return _in_diretta


func torno_subito(si: bool) -> void:
	_in_diretta = si
	for b: Button in _voci.values():
		b.visible = not si
	_torno.visible = not si and Diretta.accesa()
	_scritta_torno.visible = si
	_giro = 8.0
	_passaggio = -1.0
	gradino = 0
	fermo = 0.0
	_zitta(0.5)
	if not si:
		_torno.grab_focus.call_deferred()


## Da quanti secondi si è in pausa.
func da_quanto_aperta() -> float:
	return (Time.get_ticks_msec() - _aperta_da) / 1000.0


## «Rimani» è già scritto al posto di «Riprendi».
func dice_rimani() -> bool:
	return _rimani >= 1.2


## Il pulsante di una voce: &"riprendi", &"opzioni", ... (vedi [constant NOMI]).
func voce(quale: StringName) -> Button:
	return _voci.get(quale)


# --- Aprire e chiudere -------------------------------------------------------------------------

## Il gioco è appena andato in pausa. [param avviso]: una riga sopra le voci («Joypad scollegato»).
func apri(avviso := "") -> void:
	_aperta = true
	_aperta_da = Time.get_ticks_msec()
	_calando = false
	visible = true
	_acqua.visible = true
	fermo = 0.0
	gradino = 0
	_rosa = 0.0
	_occhio = 0.0
	_passaggio = -1.0
	_gocce = 0.0
	_lei = Vector2(1.12, 0.30)
	if _mat == null or DisegnoPastello.fermi:
		_livello = 1.0
	_avviso.text = avviso
	_rimani = -1.0
	_scrivi_rimani()
	(_voci[&"riprendi"] as Button).grab_focus.call_deferred()
	if vetro and not Game.is_automated():
		Audio.suona(&"pausa_acqua_sale")
	# (in pausa sessanta fotogrammi bastano: la scheda riposa)
	_fps_prima = Engine.max_fps
	if _fps_prima == 0 or _fps_prima > 60:
		Engine.max_fps = 60


## Mentre si scelgono le opzioni l'acqua si toglie: a destra del pannello si vede il gioco che cambia. Intanto nessuno viene.
func scopri(si: bool) -> void:
	if get_tree().paused:
		_acqua.visible = not si


## Riprendi: l'acqua cala, e solo a schermo libero il gioco riparte. Chi chiama aspetta la fine.
func cala() -> void:
	if _calando:
		return
	_calando = true
	visible = false
	_zitta(0.25)
	if _mat and not DisegnoPastello.fermi:
		Audio.suona(&"pausa_acqua_cala")
		while is_inside_tree() and _livello > 0.0 and _aperta:
			await get_tree().process_frame


## Il gioco è ripartito (subito, anche se l'acqua non è ancora calata: il titolo, un test).
func chiudi() -> void:
	_aperta = false
	visible = false
	_zitta(0.25)
	if _fps_prima >= 0:
		Engine.max_fps = _fps_prima
		_fps_prima = -1
	_rosa = 0.0
	_occhio = 0.0
	if _mat and _calando and not DisegnoPastello.fermi:
		_livello = 0.0
		_gocce = 1.0
	else:
		_livello = 0.0
		_acqua.visible = false
	_calando = false
	_scrivi_shader()


# --- Lei ---------------------------------------------------------------------------------------

## Viene solo dopo il blackout, e mai con «Pausa tranquilla».
func puo_venire() -> bool:
	return vetro and not tranquilla and GameState.luci == GameState.Luci.BLACKOUT


func _soglia(i: int) -> float:
	return float(SOGLIE[i]) * (FRETTA if _posto_di_paura() else 1.0)


func _posto_di_paura() -> bool:
	var z := Regista.zona
	return z != null and Regista.tensione_voluta >= 7.0


func _input(e: InputEvent) -> void:
	if not _aperta or not e.is_pressed() or e.is_echo():
		return
	if _in_diretta:
		if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
			torno_subito(false)
			get_viewport().set_input_as_handled()
		return
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		_arretra()


## Un tasto: arretra di un gradino, e da lì il tempo ricomincia.
func _arretra() -> void:
	var prima := maxi(gradino - 1, 0)
	fermo = _soglia(prima - 1) if prima > 0 else 0.0
	if gradino > prima:
		gradino = prima
		if gradino < 2:
			_passaggio = -1.0
			_zitta(2.0)


func _process(delta: float) -> void:
	if not _acqua.visible:
		return
	var dt := delta * velocita
	_tempo += dt
	if _aperta and not _calando:
		_livello = move_toward(_livello, 1.0, delta / SALE)
		# (il conto corre solo con la finestra davanti)
		if _in_diretta:
			_in_giro(dt)
		elif _livello >= 1.0 and puo_venire() and (get_window().has_focus() or Game.is_automated()):
			fermo += dt
			while gradino < 4 and fermo >= _soglia(gradino):
				gradino += 1
				_sale_di(gradino)
		if gradino == 4 and not visible:
			pass       # (dentro un sottomenu la parola aspetta)
		_muovi_lei(dt)
	else:
		_livello = move_toward(_livello, 0.0, delta / CALA)
		_gocce = maxf(0.0, _gocce - delta / GOCCE)
		if not _aperta and _gocce <= 0.0:
			_acqua.visible = false
	if _rimani >= 0.0:
		_rimani += dt
		_scrivi_rimani()
	for i in NOMI.size():
		var b: Button = _voci[NOMI[i]]
		var x := _x - 14.0 + (10.0 if i == _scelto and b.has_focus() else 0.0)
		if b.offset_left != x:
			b.offset_left = move_toward(b.offset_left, x, delta * 10.0 / TreMani.NAVE_S)
			b.offset_right = b.offset_left + 380.0
	_scrivi_shader()


## In diretta: un passaggio lento ogni minuto e mezzo, tre al massimo, e basta. Anche a chi ha scelto la pausa tranquilla no.
func _in_giro(dt: float) -> void:
	_giro -= dt
	if gradino == 2 and _passaggio > 4.6:
		gradino = 0
		_passaggio = -1.0
	if _giro <= 0.0:
		_giro = randf_range(90.0, 180.0)
		if not tranquilla:
			gradino = 2
			_lei = Vector2(0.98, 0.30)
			_passaggio = 0.0


func _sale_di(g: int) -> void:
	match g:
		2:
			_passaggio = 0.0
			_canto_n = 0
			_canto_t = 0.0
		4:
			if not Interfaccia.memoria.get("rimani", false):
				Interfaccia.memoria["rimani"] = true
				_rimani = 0.0


## Dove sta e quanto è vicina: tutto piano, niente di suo dura meno di un secondo e mezzo.
func _muovi_lei(dt: float) -> void:
	var meta := _lei
	var rosa := 0.0
	var vel := 0.05
	match gradino:
		0:
			meta = Vector2(1.10, 0.34)
		1:
			# un chiarore in fondo, a destra
			meta = Vector2(0.90 + 0.02 * sin(_tempo * 0.21), 0.26 + 0.02 * sin(_tempo * 0.33))
			rosa = 0.24
		2:
			# passa dietro le voci in quattro secondi, da destra a sinistra, e poi torna a mezza strada
			if _passaggio >= 0.0:
				_passaggio += dt
			var k := smoothstep(0.0, 4.0, _passaggio)
			meta = Vector2(lerpf(0.86, 0.10, k), 0.30 + 0.10 * sin(k * PI))
			if _passaggio > 5.0:
				meta = meta.lerp(Vector2(0.62, 0.30), smoothstep(5.0, 11.0, _passaggio))
			rosa = 0.52
			vel = 0.6
		_:
			meta = POSTO_OCCHIO + Vector2(0.004 * sin(_tempo * 0.5), 0.006 * sin(_tempo * 0.37))
			rosa = 0.62
			vel = 0.10
	_lei = _lei.move_toward(meta, vel * dt)
	_rosa = move_toward(_rosa, rosa, dt * (0.16 if rosa > _rosa else 0.22))
	var arrivata := _lei.distance_to(POSTO_OCCHIO) < 0.06
	_occhio = move_toward(_occhio, 1.0 if gradino >= 3 and arrivata else 0.0, dt / (3.5 if gradino >= 3 else 2.2))
	# la pupilla segue la voce scelta, con un attimo di ritardo
	_guarda = lerpf(_guarda, remap(float(_scelto), 0.0, 5.0, -1.0, 1.0), 1.0 - exp(-3.2 * dt))
	_battito -= dt
	if _battito <= 0.0:
		_battito = randf_range(5.0, 11.0)
	_palpebra = clampf(1.0 - absf(_battito - 0.16) / 0.16, 0.0, 1.0)
	_canta(dt)


func _canta(dt: float) -> void:
	_canto_t -= dt
	if _in_diretta or gradino < 2 or _canto_t > 0.0 or Game.is_automated():
		return
	_canto = Audio.suona(&"pausa_canto_a" if _canto_n == 0 else &"pausa_canto_b")
	_canto_n += 1
	_canto_t = 17.0


func _zitta(secondi: float) -> void:
	_canto_t = 0.0
	if is_instance_valid(_canto) and bool(_canto.get(&"playing")):
		var c := _canto
		var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(c, ^"volume_db", -60.0, secondi)
		tw.tween_callback(func(): if is_instance_valid(c): c.call(&"stop"))
	_canto = null


func _scrivi_shader() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter(&"livello", _livello)
	_mat.set_shader_parameter(&"tempo", _tempo)
	_mat.set_shader_parameter(&"rollio", deg_to_rad(Nave.gradi) + 0.02 * sin(_tempo * 0.6))
	_mat.set_shader_parameter(&"nera", 1.0 if GameState.luci == GameState.Luci.BLACKOUT else 0.0)
	_mat.set_shader_parameter(&"lei", _lei)
	_mat.set_shader_parameter(&"rosa", _rosa)
	_mat.set_shader_parameter(&"occhio", smoothstep(0.0, 1.0, _occhio))
	_mat.set_shader_parameter(&"guarda", _guarda)
	_mat.set_shader_parameter(&"palpebra", _palpebra)
	_mat.set_shader_parameter(&"gocce", _gocce)


## Per gli scatti: subito com'è dopo [param secondi] fermo.
func dopo(secondi: float) -> void:
	var passo := 1.0 / 30.0
	_livello = 1.0
	for i in int(secondi / passo):
		fermo += passo
		_tempo += passo
		while gradino < 4 and fermo >= _soglia(gradino):
			gradino += 1
			_sale_di(gradino)
		_muovi_lei(passo)
		if _rimani >= 0.0:
			_rimani += passo
	_palpebra = 0.0
	_battito = 9.0
	_scrivi_rimani()
	_scrivi_shader()


# --- Le voci -----------------------------------------------------------------------------------

func _su_scelta(i: int) -> void:
	_scelto = i


func _tema() -> Theme:
	var t := Theme.new()
	t.merge_with(StileMenu.tema())
	var fuoco := StyleBoxFlat.new()
	fuoco.bg_color = Color(0, 0, 0, 0)
	fuoco.border_width_left = 3
	fuoco.content_margin_left = 14
	fuoco.content_margin_right = 18
	TreMani.segui_accento(fuoco, &"border_color", 1.0)
	var vuoto := StyleBoxEmpty.new()
	vuoto.content_margin_left = 14
	vuoto.content_margin_right = 18
	for stato in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(stato, "Button", vuoto)
	t.set_stylebox("focus", "Button", fuoco)
	t.set_color("font_color", "Button", Color(TreMani.CREMA, 0.72))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.975, 0.92))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.975, 0.92))
	# (un'ombra morbida: le voci si leggono anche quando la sua luce ci passa dietro)
	t.set_color("font_outline_color", "Button", Color(0.0, 0.02, 0.03, 0.55))
	t.set_constant("outline_size", "Button", 7)
	return t


func _voce(quale: StringName, testo: String) -> Button:
	var b := StileMenu.voce(testo)
	b.name = "Voce" + String(quale).capitalize()
	b.set_meta(&"testo", testo)
	b.accessibility_name = Lingua.t(testo)
	b.pressed.connect(func():
		if quale == &"riprendi":
			riprendi_chiesto.emit()
		elif quale == &"torno":
			torno_subito(true)
		else:
			scelta.emit(quale))
	return b


## «RIPRENDI» diventa «RIMANI» una lettera alla volta in 1,2 s. Il nome per chi ascolta lo schermo resta «Riprendi».
func _scrivi_rimani() -> void:
	var b: Button = _voci[&"riprendi"]
	var da := Lingua.t("Riprendi").to_upper()
	if _rimani < 0.0:
		if b.text != da:
			b.text = da
		return
	b.text = mescola_parola(da, Lingua.t("Rimani").to_upper(), clampf(_rimani / 1.2, 0.0, 1.0))


static func mescola_parola(da: String, a: String, k: float) -> String:
	var n := maxi(da.length(), a.length())
	var cambiate := roundi(k * n)
	return (a.rpad(n).substr(0, cambiate) + da.rpad(n).substr(cambiate)).strip_edges(false, true)
