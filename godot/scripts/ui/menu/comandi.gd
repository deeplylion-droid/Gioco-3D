class_name SchermataComandi
extends Control
## Schermata dei comandi, dal titolo e dal menu di pausa (scena res://scenes/ui/comandi.tscn,
## CanvasLayer di livello 100 sopra il post-processing). I tasti si leggono dalla InputMap del
## progetto, quindi restano giusti se cambiano. Si chiude con "Indietro", Esc o B sul joypad.
## Funziona anche con il gioco in pausa.

signal chiuso

## Righe: descrizione, azioni della InputMap (vuoto = al posto dei tasti la nota), nota per tastiera e mouse, nota
## per il joypad. I tasti dei due dispositivi si leggono dalla InputMap (Tasti).
const RIGHE := [
	["Muoversi", [&"move_forward", &"move_left", &"move_back", &"move_right"], "", ""],
	["Guardarsi intorno", [], "Mouse", "Levetta destra"],
	["Correre", [&"sprint"], "tieni premuto", "premi una volta"],
	["Abbassarsi", [&"crouch"], "tieni premuto", "tieni premuto"],
	["Saltare", [&"jump"], "", ""],
	["Usare, raccogliere", [&"interact"], "", ""],
	["Coprire la lanterna", [&"copri"], "tieni premuto", "tieni premuto"],
	["Guardare indietro", [&"guarda_dietro"], "tieni premuto", "tieni premuto"],
	["Zaino: spruzzare", [&"spray"], "tieni premuto", "tieni premuto"],
	["Zaino: aspirare l'acqua", [&"suck"], "tieni premuto", "tieni premuto"],
	["Pausa", [&"pause"], "", ""],
]
## Le intestazioni delle due colonne dei tasti nella schermata dei comandi.
const COLONNE := ["Tastiera e mouse", "Joypad"]

var _indietro: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = StileMenu.tema()
	var fondo := ColorRect.new()
	fondo.color = Color(StileMenu.FONDO, 0.86)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 760
	col.add_theme_constant_override("separation", 10)
	centro.add_child(col)

	var titolo := StileMenu.etichetta("COMANDI", StileMenu.oswald(600, 6), 40)
	col.add_child(titolo)
	col.add_child(_linea())
	var spazio := Control.new()
	spazio.custom_minimum_size.y = 6
	col.add_child(spazio)
	col.add_child(crea_elenco(20, 6, true))
	var spazio2 := Control.new()
	spazio2.custom_minimum_size.y = 18
	col.add_child(spazio2)
	_indietro = StileMenu.voce("Indietro", 26)
	_indietro.name = "Indietro"
	_indietro.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_indietro.custom_minimum_size.x = 220
	_indietro.pressed.connect(chiudi)
	col.add_child(_indietro)
	StileMenu.collega_voci([_indietro])
	_indietro.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		chiudi()


func chiudi() -> void:
	if is_queued_for_deletion():
		return
	chiuso.emit()
	# Se è la scena .tscn (CanvasLayer + Control) si chiude tutta.
	if owner is CanvasLayer:
		owner.queue_free()
	else:
		queue_free()


## L'elenco dei comandi: cosa fa e i tasti. Con [param entrambi] (la schermata dei comandi) una colonna per tastiera e
## mouse e una per il joypad, con le intestazioni; senza (il caricamento) solo quelli del dispositivo in uso.
static func crea_elenco(dimensione := 19, separazione := 9, entrambi := false) -> GridContainer:
	var g := GridContainer.new()
	g.name = "Elenco"
	g.columns = 3 if entrambi else 2
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", separazione)
	var dispositivi: Array[bool] = [false, true]
	if not entrambi:
		dispositivi = [Tasti.usa_joypad()]
	if entrambi:
		g.add_child(Control.new())
		for c in COLONNE:
			g.add_child(StileMenu.etichetta(c, StileMenu.oswald(500, 3), maxi(dimensione - 3, 18), StileMenu.TESTO_SPENTO))
	for riga in RIGHE:
		var descrizione := StileMenu.etichetta(riga[0], StileMenu.barlow(), dimensione, StileMenu.TESTO)
		descrizione.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(descrizione)
		for joypad in dispositivi:
			g.add_child(_tasti_riga(riga, joypad, dimensione))
	return g


static func _tasti_riga(riga: Array, joypad: bool, dimensione: int) -> HBoxContainer:
	var tasti := HBoxContainer.new()
	tasti.add_theme_constant_override("separation", 6)
	var nota: String = riga[3] if joypad else riga[2]
	if (riga[1] as Array).is_empty():
		tasti.add_child(StileMenu.tasto(nota, maxi(dimensione - 2, 18)))
		return tasti
	for n in Tasti.nomi_italiani(riga[1], joypad):
		tasti.add_child(StileMenu.tasto(n, maxi(dimensione - 2, 18)))
	for coppia in [[&"sprint", &"corsa"], [&"crouch", &"abbassarsi"], [&"spray", &"getto"], [&"suck", &"aspira"]]:
		if riga[1] == [coppia[0]] and int(Preferenze.valore(coppia[1])) == 1:
			nota = "premi una volta"
	if riga[1] == [&"crouch"] and _abbassarsi_a_scatto():
		nota = "premi una volta"
	if nota != "":
		var l := StileMenu.etichetta(nota, StileMenu.barlow(), maxi(dimensione - 3, 18), StileMenu.TESTO_SPENTO)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tasti.add_child(l)
	return tasti


## I nomi dei tasti di una o più azioni, in italiano e secondo la tastiera del giocatore, per il dispositivo in uso
## (o per quello detto: [param joypad] 1 il joypad, 0 tastiera e mouse).
static func nomi_tasti(azioni: Array, joypad := -1) -> PackedStringArray:
	return Tasti.nomi_italiani(azioni, Tasti.usa_joypad() if joypad < 0 else joypad == 1)


static func nome_evento(ev: InputEvent) -> String:
	return Tasti.nome_evento_italiano(ev)


static func _abbassarsi_a_scatto() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var stato := tree.root.get_node_or_null(^"GameState") if tree else null
	# Tornando al titolo il giocatore è già liberato: niente variabile tipizzata (darebbe errore).
	var p: Variant = stato.get(&"player") if stato else null
	return is_instance_valid(p) and bool((p as Object).get(&"crouch_toggle"))


func _linea() -> Control:
	var r := ColorRect.new()
	r.color = StileMenu.ROSSO
	r.custom_minimum_size = Vector2(64, 3)
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r
