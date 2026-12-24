class_name Rimappa
extends RefCounted
## I tasti li sceglie il giocatore, tastiera e joypad. Cambia la InputMap e la salva in user://settings.cfg, sezione
## [comandi]: «k:87» un tasto fisico, «m:1» un bottone del mouse, «j:0» uno del joypad, «a:5» un grilletto. Tutti i
## disegni e le schermate leggono la InputMap (Tasti), quindi si aggiornano da soli. Esc e Start restano la pausa.
##
##   Rimappa.assegna(&"jump", evento)      mette il tasto; se era di un'altra azione si scambiano, e la restituisce
##   Rimappa.ripristina()                  i tasti di serie

const SEZIONE := "comandi"
const AZIONI: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch",
	&"jump", &"interact", &"copri", &"guarda_dietro", &"spray", &"suck"]
## Il movimento col joypad è la levetta: non è un tasto da cambiare (si scambiano le due levette).
const SOLO_TASTIERA: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
const LEVETTE := [[&"move_left", &"guarda_sinistra"], [&"move_right", &"guarda_destra"], [&"move_forward", &"guarda_su"],
	[&"move_back", &"guarda_giu"]]

static var _di_serie := {}


## Una volta all'avvio: ricorda i tasti di serie e mette quelli salvati.
static func avvia() -> void:
	if _di_serie.is_empty():
		for a in InputMap.get_actions():
			_di_serie[a] = InputMap.action_get_events(a)
	if not Preferenze.salva_su_disco:
		return
	carica()


static func carica(percorso := Preferenze.PERCORSO) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(percorso) != OK:
		return
	for a in AZIONI:
		for joypad in [false, true]:
			var e := evento_da(String(cfg.get_value(SEZIONE, _voce(a, joypad), "")))
			if e and del_joypad(e) == joypad:
				_metti(a, e)


static func salva(percorso := Preferenze.PERCORSO) -> void:
	var cfg := ConfigFile.new()
	cfg.load(percorso)
	for a in AZIONI:
		for joypad in [false, true]:
			if joypad and a in SOLO_TASTIERA:
				continue
			cfg.set_value(SEZIONE, _voce(a, joypad), scritto(evento(a, joypad)))
	cfg.save(percorso)


## Il tasto di [param azione] per la tastiera e il mouse, o per il joypad.
static func evento(azione: StringName, joypad: bool) -> InputEvent:
	for e in InputMap.action_get_events(azione):
		if del_joypad(e) == joypad:
			return e
	return null


## Dà [param e] a [param azione]. Se era già di un'altra, quella prende il tasto di prima: la restituisce (vuoto se era
## libero). Un tasto che non si può usare non cambia niente.
static func assegna(azione: StringName, e: InputEvent) -> StringName:
	var pulito := evento_da(scritto(e))
	if pulito == null:
		return &""
	var joypad := del_joypad(pulito)
	if joypad and azione in SOLO_TASTIERA:
		return &""
	var prima := evento(azione, joypad)
	var altra := &""
	for a in AZIONI:
		if a != azione and scritto(evento(a, joypad)) == scritto(pulito):
			altra = a
			_metti(a, prima)
			break
	_metti(azione, pulito)
	if Preferenze.salva_su_disco:
		salva()
	return altra


## Vero se [param e] può diventare un tasto del gioco: Esc, Start e le levette no.
static func va_bene(e: InputEvent) -> bool:
	var s := scritto(e)
	return s != "" and s != "k:%d" % KEY_ESCAPE and s != "j:%d" % JOY_BUTTON_START


static func ripristina() -> void:
	for a in AZIONI:
		if _di_serie.has(a):
			InputMap.action_erase_events(a)
			for e in _di_serie[a]:
				InputMap.action_add_event(a, e)
	scambia_levette(bool(Preferenze.valore(&"levette_scambiate")))
	if Preferenze.salva_su_disco:
		salva()


## La levetta sinistra guarda e la destra cammina (per chi è mancino).
static func scambia_levette(scambiate: bool) -> void:
	for coppia in LEVETTE:
		for i in 2:
			if not _di_serie.has(coppia[i]):
				continue
			var da: StringName = coppia[1 - i] if scambiate else coppia[i]
			for e in InputMap.action_get_events(coppia[i]):
				if e is InputEventJoypadMotion:
					InputMap.action_erase_event(coppia[i], e)
			for e in _di_serie[da]:
				if e is InputEventJoypadMotion:
					InputMap.action_add_event(coppia[i], e)


static func del_joypad(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or e is InputEventJoypadMotion


## Un evento scritto in quattro caratteri, per il file. Vuoto se non è un tasto che si può usare.
static func scritto(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		var codice := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return "k:%d" % codice if codice != KEY_NONE else ""
	if e is InputEventMouseButton:
		return "m:%d" % (e as InputEventMouseButton).button_index
	if e is InputEventJoypadButton:
		return "j:%d" % (e as InputEventJoypadButton).button_index
	if e is InputEventJoypadMotion:
		var asse := (e as InputEventJoypadMotion).axis
		return "a:%d" % asse if asse in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] else ""
	return ""


static func evento_da(s: String) -> InputEvent:
	var p := s.split(":")
	if p.size() != 2 or not p[1].is_valid_int():
		return null
	var n := int(p[1])
	match p[0]:
		"k":
			var k := InputEventKey.new()
			k.physical_keycode = n as Key
			k.device = -1
			return k
		"m":
			var m := InputEventMouseButton.new()
			m.button_index = n as MouseButton
			m.device = -1
			return m
		"j":
			var j := InputEventJoypadButton.new()
			j.button_index = n as JoyButton
			j.device = -1
			return j
		"a":
			var a := InputEventJoypadMotion.new()
			a.axis = n as JoyAxis
			a.axis_value = 1.0
			a.device = -1
			return a
	return null


static func _metti(azione: StringName, e: InputEvent) -> void:
	if e == null:
		return
	var joypad := del_joypad(e)
	Input.action_release(azione)
	for v in InputMap.action_get_events(azione):
		if del_joypad(v) == joypad:
			InputMap.action_erase_event(azione, v)
	InputMap.action_add_event(azione, e)


static func _voce(azione: StringName, joypad: bool) -> String:
	return String(azione) + ("_joypad" if joypad else "")
