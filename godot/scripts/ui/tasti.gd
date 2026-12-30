class_name Tasti
extends RefCounted
## I tasti a schermo seguono il dispositivo in uso (build 0.6.0 «Le finiture», joypad in tutto il gioco).
## Due funzioni per chi scrive i tasti a schermo (l'HUD, la schermata dei comandi, i messaggi):
## - [method usa_joypad]: vero se l'ultimo dispositivo usato è un joypad; cambia al primo ingresso dell'altro
##   (un tasto o un clic, o il mouse mosso di qualche pixel; un tasto del joypad o una levetta spinta oltre metà);
## - [method etichetta]: il nome corto del tasto di un'azione per il dispositivo in uso («E», «X», «RT», «Tasto destro»),
##   letto dalla InputMap del progetto, già tradotto nella lingua del gioco.
## Chi vuole sapere quando cambia si collega a [code]Tasti.ascoltatore().dispositivo_cambiato[/code] (senza argomenti
## si può anche rileggere [method usa_joypad] a ogni fotogramma: costa poco).
## L'ascoltatore degli ingressi è un nodo che si mette da solo sotto la radice alla prima chiamata.

## I nomi dei tasti della tastiera che OS.get_keycode_string non scrive come vogliamo.
const _NOMI_TASTI := {
	KEY_SHIFT: "Maiusc", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_SPACE: "Spazio",
	KEY_ESCAPE: "Esc", KEY_ENTER: "Invio", KEY_KP_ENTER: "Invio", KEY_TAB: "Tab",
	KEY_BACKSPACE: "Backspace", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→",
	KEY_CAPSLOCK: "Bloc Maiusc",
}
const _NOMI_MOUSE := {
	MOUSE_BUTTON_LEFT: "Tasto sinistro", MOUSE_BUTTON_RIGHT: "Tasto destro",
	MOUSE_BUTTON_MIDDLE: "Rotellina", MOUSE_BUTTON_WHEEL_UP: "Rotellina su",
	MOUSE_BUTTON_WHEEL_DOWN: "Rotellina giù",
}
const _NOMI_JOYPAD := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "Croce su", JOY_BUTTON_DPAD_DOWN: "Croce giù",
	JOY_BUTTON_DPAD_LEFT: "Croce sinistra", JOY_BUTTON_DPAD_RIGHT: "Croce destra",
}
const _NOMI_ASSI := {
	JOY_AXIS_LEFT_X: "Levetta sinistra", JOY_AXIS_LEFT_Y: "Levetta sinistra",
	JOY_AXIS_RIGHT_X: "Levetta destra", JOY_AXIS_RIGHT_Y: "Levetta destra",
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT",
}
## Una levetta conta come ingresso del joypad oltre questo valore (sotto è rumore o zona morta).
const SOGLIA_LEVETTA := 0.5
## Il mouse conta come ingresso della tastiera e del mouse se si sposta di più di tanti pixel in un evento.
const SOGLIA_MOUSE := 3.0

static var _joypad := false
static var _ascoltatore: _Ascoltatore = null


## Vero se l'ultimo dispositivo usato è un joypad.
static func usa_joypad() -> bool:
	_assicura()
	return _joypad


## Il nome corto del tasto di [param azione] per il dispositivo in uso, tradotto; più tasti per la stessa azione
## (WASD) separati da «/». Vuoto se l'azione non ha tasti per quel dispositivo.
static func etichetta(azione: StringName) -> String:
	_assicura()
	return etichetta_per(azione, _joypad)


## Come [method etichetta], ma per il dispositivo detto (per la schermata dei comandi, che li mostra tutti e due).
static func etichetta_per(azione: StringName, joypad: bool) -> String:
	var nomi := nomi_italiani([azione], joypad)
	for i in nomi.size():
		nomi[i] = Lingua.t(nomi[i])
	return "/".join(nomi)


## Il nome corto di un evento della InputMap, tradotto (vuoto se non si sa scrivere).
static func nome_evento(e: InputEvent) -> String:
	var n := nome_evento_italiano(e)
	return Lingua.t(n) if n != "" else ""


## Il nome corto di un evento della InputMap in italiano, da tradurre (le lettere dei tasti secondo la tastiera del
## giocatore: con le tastiere non QWERTY il tasto fisico ha un'altra lettera sopra).
static func nome_evento_italiano(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		var codice := k.keycode
		if k.physical_keycode != KEY_NONE:
			codice = k.physical_keycode
			if DisplayServer.get_name() != "headless":
				var locale := DisplayServer.keyboard_get_keycode_from_physical(k.physical_keycode)
				if locale != KEY_NONE:
					codice = locale
		if _NOMI_TASTI.has(codice):
			return String(_NOMI_TASTI[codice])
		return OS.get_keycode_string(codice)
	if e is InputEventMouseButton:
		return String(_NOMI_MOUSE.get((e as InputEventMouseButton).button_index, "Mouse"))
	if e is InputEventJoypadButton:
		return String(_NOMI_JOYPAD.get((e as InputEventJoypadButton).button_index, "Joypad"))
	if e is InputEventJoypadMotion:
		return String(_NOMI_ASSI.get((e as InputEventJoypadMotion).axis, ""))
	return ""


## I nomi in italiano (da tradurre) dei tasti delle azioni [param azioni] per un dispositivo: [param joypad] vero
## il joypad, falso tastiera e mouse.
static func nomi_italiani(azioni: Array, joypad: bool) -> PackedStringArray:
	var nomi := PackedStringArray()
	for azione in azioni:
		if not InputMap.has_action(azione):
			continue
		for e in InputMap.action_get_events(azione):
			if _del_joypad(e) != joypad:
				continue
			var n := nome_evento_italiano(e)
			if n != "" and not nomi.has(n):
				nomi.append(n)
	return nomi


## Il primo tasto di [param azione] per il dispositivo in uso, tradotto (per le frasi: «aspira con RT»).
static func primo(azione: StringName) -> String:
	_assicura()
	var nomi := nomi_italiani([azione], _joypad)
	return Lingua.t(nomi[0]) if not nomi.is_empty() else ""


## Come [method primo], ma da mettere dentro una frase: «Tasto destro» diventa «tasto destro» («aspira con il tasto
## destro»); Spazio, E, RT restano come sono.
static func in_frase(azione: StringName) -> String:
	_assicura()
	var nomi := nomi_italiani([azione], _joypad)
	if nomi.is_empty():
		return ""
	var n := Lingua.t(nomi[0])
	return n.to_lower() if nomi[0].begins_with("Tasto ") or nomi[0].begins_with("Rotellina") else n


## Il nodo che ascolta gli ingressi: [signal _Ascoltatore.dispositivo_cambiato] quando si passa dal joypad alla
## tastiera e al mouse o al contrario.
static func ascoltatore() -> Node:
	_assicura()
	return _ascoltatore


## Segna l'ingresso [param e] (lo chiama l'ascoltatore; i test lo possono chiamare direttamente).
static func nota(e: InputEvent) -> void:
	var joypad := _joypad
	if e is InputEventJoypadButton:
		joypad = true
	elif e is InputEventJoypadMotion:
		if absf((e as InputEventJoypadMotion).axis_value) > SOGLIA_LEVETTA:
			joypad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		joypad = false
	elif e is InputEventMouseMotion:
		if (e as InputEventMouseMotion).screen_relative.length() > SOGLIA_MOUSE:
			joypad = false
	if joypad != _joypad:
		_joypad = joypad
		if is_instance_valid(_ascoltatore):
			_ascoltatore.dispositivo_cambiato.emit()


static func _del_joypad(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or e is InputEventJoypadMotion


static func _assicura() -> void:
	if is_instance_valid(_ascoltatore):
		return
	var albero := Engine.get_main_loop() as SceneTree
	if albero == null:
		return
	_ascoltatore = _Ascoltatore.new()
	_ascoltatore.name = "Tasti"
	albero.root.add_child.call_deferred(_ascoltatore)


class _Ascoltatore:
	extends Node
	## Si passa dal joypad alla tastiera e al mouse o al contrario (Tasti.usa_joypad dice quale).
	signal dispositivo_cambiato

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _input(e: InputEvent) -> void:
		Tasti.nota(e)
