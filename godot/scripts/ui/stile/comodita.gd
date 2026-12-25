class_name Comodita
extends Node
## Porta le preferenze del giocatore dove servono, a partita in corso: quanto si muovono testa, mani e nave, la zona morta,
## e «scatta» al posto di «tieni premuto» per correre, abbassarsi, spruzzare e aspirare. Sta sotto Interfaccia: nessun
## altro file deve sapere che queste scelte esistono.

## Le azioni a scatto: la chiave di Preferenze e l'azione. Abbassarsi ce l'ha già il giocatore (crouch_toggle).
const A_SCATTO := {&"corsa": &"sprint", &"getto": &"spray", &"aspira": &"suck"}
## Getto e aspirazione che da tanto non fanno niente si staccano da soli (serbatoio vuoto, acqua finita).
const A_VUOTO := 0.8

var _giocatore: Player
var _tenute := {}          # azione -> da quanto non fa niente


func _ready() -> void:
	name = "Comodita"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	process_physics_priority = -100
	Rimappa.avvia()
	Preferenze.segui(self, applica)


func applica() -> void:
	Rimappa.scambia_levette(bool(Preferenze.valore(&"levette_scambiate")))
	_molla_tutto()
	Nave.movimento = Preferenze.parte(&"movimento_nave")
	# (gli interruttori di prima seguono i cursori: chi li legge non deve cambiare)
	for coppia in [["oscillazione_camera", &"movimento_testa"], ["vibrazione", &"vibrazione"], ["gocce_occhi", &"gocce"]]:
		var acceso := Preferenze.parte(coppia[1]) > 0.0
		if bool(Grafica.valore(coppia[0])) != acceso:
			Grafica.imposta(coppia[0], acceso)
	if not is_equal_approx(float(Grafica.valore("movimento_testa")), Preferenze.parte(&"movimento_testa")):
		Grafica.imposta("movimento_testa", Preferenze.parte(&"movimento_testa"))
	Grafica.aggiorna_comodita()
	var g := GameState.player
	if is_instance_valid(g):
		_al_giocatore(g)


func _al_giocatore(g: Player) -> void:
	_giocatore = g
	if not g.has_meta(&"comodita_base"):
		g.set_meta(&"comodita_base", [g.head_bob_vertical, g.head_bob_horizontal, g.crouch_toggle])
	var b: Array = g.get_meta(&"comodita_base")
	var testa := Preferenze.parte(&"movimento_testa")
	g.head_bob_vertical = b[0] * testa
	g.head_bob_horizontal = b[1] * testa
	g.zona_morta_levetta = clampf(Preferenze.parte(&"zona_morta"), 0.0, 0.6)
	g.crouch_toggle = bool(b[2]) or int(Preferenze.valore(&"abbassarsi")) == 1
	var z := g.water_pack
	if is_instance_valid(z):
		if not z.has_meta(&"comodita_base"):
			z.set_meta(&"comodita_base", [z.hold_bob, z.hold_sway])
		var m: Array = z.get_meta(&"comodita_base")
		z.hold_bob = m[0] * Preferenze.parte(&"movimento_mani")
		z.hold_sway = m[1] * Preferenze.parte(&"movimento_mani")


func _process(_delta: float) -> void:
	var g := GameState.player
	if is_instance_valid(g) and g != _giocatore and g.is_node_ready():
		_al_giocatore(g)
	if _tenute.is_empty():
		return
	if not is_instance_valid(g) or not g.input_enabled or get_tree().paused:
		_molla_tutto()


func _physics_process(delta: float) -> void:
	var g := GameState.player
	if _tenute.is_empty() or not is_instance_valid(g):
		return
	for a: StringName in _tenute.keys():
		var fa := true
		match a:
			&"sprint": fa = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.15
			&"spray": fa = g.water_pack.is_spraying
			&"suck": fa = g.water_pack.is_sucking
		_tenute[a] = 0.0 if fa else float(_tenute[a]) + delta
		if _tenute[a] > (0.25 if a == &"sprint" else A_VUOTO):
			_molla(a)


func _input(e: InputEvent) -> void:
	var g := GameState.player
	if e.is_echo() or get_tree().paused or not is_instance_valid(g) or not g.input_enabled:
		return
	for chiave: StringName in A_SCATTO:
		var a: StringName = A_SCATTO[chiave]
		if int(Preferenze.valore(chiave)) != 1 or not e.is_action(a):
			continue
		# (la corsa col joypad è già a scatto: resta finché la levetta non torna al centro)
		if a == &"sprint" and Rimappa.del_joypad(e):
			continue
		if e.is_action_pressed(a):
			if _tenute.has(a):
				_tenute.erase(a)
			else:
				if a != &"sprint":
					_molla(&"suck" if a == &"spray" else &"spray")
				_tenute[a] = 0.0
		if _tenute.has(a):
			Input.action_press(a)
		elif not e.is_action_pressed(a):
			Input.action_release(a)


## Vero se quell'azione si sta tenendo da sola.
func tenuta(azione: StringName) -> bool:
	return _tenute.has(azione)


func _molla(a: StringName) -> void:
	if _tenute.erase(a):
		Input.action_release(a)


func _molla_tutto() -> void:
	for a: StringName in _tenute.keys():
		_molla(a)
