class_name TastiProvvisorio
## COPIA PROVVISORIA, con le stesse firme del pezzo comune di ambienti-2 (scripts/ui/tasti.gd, class_name Tasti, build 3):
## quando c'è quello, si usa quello e questo file si toglie. Solo le due funzioni che servono all'interfaccia a disegni.


## Per i test: 1 fa come se si usasse il joypad, 0 la tastiera, -1 guarda davvero.
static var forza := -1


## Vero se il giocatore sta usando il joypad (qui: un joypad collegato).
static func usa_joypad() -> bool:
	if forza >= 0:
		return forza == 1
	return not Input.get_connected_joypads().is_empty()


## Il nome corto del tasto di [param azione] per il dispositivo in uso: «E», «Spazio», «Tasto destro», «X», «RT»…
static func etichetta(azione: StringName) -> String:
	var joy := usa_joypad()
	for e in InputMap.action_get_events(azione):
		if joy and e is InputEventJoypadButton:
			return _bottone((e as InputEventJoypadButton).button_index)
		if joy and e is InputEventJoypadMotion:
			var m := e as InputEventJoypadMotion
			return {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}.get(m.axis, "L")
		if not joy and e is InputEventKey:
			var k := e as InputEventKey
			return OS.get_keycode_string(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
		if not joy and e is InputEventMouseButton:
			return {MOUSE_BUTTON_LEFT: "Tasto sinistro", MOUSE_BUTTON_RIGHT: "Tasto destro"}.get((e as InputEventMouseButton).button_index, "Mouse")
	return String(azione)


static func _bottone(b: int) -> String:
	return {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
			JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back"}.get(b, str(b))
