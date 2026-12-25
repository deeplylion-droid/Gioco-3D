class_name MenuProva
extends CanvasLayer
## Il menu di prova nascosto del titolo (scelta B dell'utente, 24 ottobre: "non posso provare e riprovare le stesse
## cose"): si apre con [constant TASTO] (F9) nella schermata del titolo, non è fra le voci né nei comandi, e fa partire
## la partita da una delle parti del capitolo come se il giocatore avesse fatto tutto quello che viene prima.
##
## Ogni partenza è un'istantanea vera di GameState (quella di un checkpoint: stato degli oggetti "persist", oggetti
## raccolti, inventario, acqua, luci, Polaroid), scritta da tests/genera_partenze_prova.gd in
## [constant CARTELLA] (<id>.json). Partire da lì è come ripartire dopo una morte (GameState.prepara_ripresa, poi la
## schermata di caricamento): torre, condotte e tunnel si caricano col loro sistema di sempre, e da lì in poi morte e
## ripartenze sono quelle del gioco.

const TASTO := KEY_F9
const CARTELLA := "res://assets/prova/"
const SCENA_CARICAMENTO := "res://scenes/ui/caricamento.tscn"
## Le partenze, in ordine: id (il file), nome nel menu, il checkpoint (la chiave persist), cosa viene prima. "inizio" è
## la nuova partita normale (niente file).
const PARTENZE := [
	{"id": "inizio", "nome": "Inizio", "nota": "nuova partita"},
	{"id": "sala_pompe", "nome": "Sala pompe", "nota": "le pompe da riavviare, poi la lezione"},
	{"id": "risalita", "nome": "Risalita", "nota": "dopo la sala generatori"},
	{"id": "rapide", "nome": "Rapide", "nota": "la porta tiepida, dopo la sala pompe"},
	{"id": "fiume", "nome": "Fiume lento", "nota": "all'ingresso del fiume"},
	{"id": "pozze", "nome": "Stanza delle pozze", "nota": "all'ingresso, l'enigma da fare"},
	{"id": "camerini", "nome": "Camerini", "nota": "dietro la porta degli artisti"},
	{"id": "passerella", "nome": "Passerella", "nota": "al teatro d'ombre, dopo lo spettacolo"},
	{"id": "vasca_show", "nome": "Vasca dello show", "nota": "in cima alla tribuna, lo spettacolo delle quattro"},
	{"id": "deposito", "nome": "Deposito dei premi", "nota": "giù dallo scivolo dei pacchi, la tessera da riprendere"},
	{"id": "sala_buio", "nome": "Sala al buio", "nota": "alla serranda, prima del giro della luce e della fossa"},
	{"id": "torre", "nome": "Torre degli scivoli", "nota": "oltre il portone"},
	{"id": "inseguimento", "nome": "Inseguimento", "nota": "le condotte, dal fondo della torre"},
	{"id": "tunnel", "nome": "Tunnel sottomarino", "nota": "dopo SB1, all'ingresso del tunnel"},
	{"id": "stazione", "nome": "La stazione", "nota": "il tunnel, quaranta metri prima della campana di vetro"},
	{"id": "abisso", "nome": "L'abisso", "nota": "il tunnel di vetro, prima della galleria bassa"},
	{"id": "portello", "nome": "Il portello", "nota": "l'ultimo tratto del tunnel, poi il finale"},
	{"id": "finale", "nome": "Finale, passo per passo", "nota": "dopo il portello; i tasti 1-9 saltano alle fasi", "scena": "res://scenes/racconto/finale_passo.tscn"},
]

## Si sceglie una partenza (l'id). Il titolo fa partire "inizio" con la sua nuova partita.
signal scelta(id: String)
signal chiuso

## «Notti via»: la partenza si fa come se fossero passate tante notti (le lune sul muro, LuneSulMuro).
const NOTTI := [0, 1, 4, 7, 30]
static var notti := 0

var _voci: Array[Button] = []


## Le partenze che ci sono davvero: "inizio" sempre, le altre se c'è il loro file.
static func disponibili() -> Array:
	return PARTENZE.filter(func(p): return p["id"] == "inizio" or p.has("scena") or FileAccess.file_exists(CARTELLA + p["id"] + ".json"))


## L'istantanea della partenza [param id] (vuota se non c'è o non è leggibile).
static func istantanea(id: String) -> Dictionary:
	var percorso: String = CARTELLA + id + ".json"
	if not FileAccess.file_exists(percorso):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	return d if d is Dictionary else {}


## Parte dalla partenza [param id] (non "inizio"): l'istantanea in GameState, poi la schermata di caricamento.
static func parti(albero: SceneTree, id: String) -> bool:
	for p: Dictionary in PARTENZE:
		if p["id"] == id and p.has("scena"):
			albero.change_scene_to_file(p["scena"])
			Dissolvenza.apri_dopo_il_cambio(albero)
			return true
	var d := istantanea(id)
	if d.is_empty():
		return false
	GameState.prepara_ripresa(d)
	if notti > 0:
		GameState.riprende = {"notti": notti, "dorme": FotoDiChiDorme.immagine(notti) != null}
	# (la schermata di caricamento apre sempre la sala: una zona che è ancora un livello a sé si apre da sola)
	var scena := String(d.get("scene", ""))
	albero.change_scene_to_file(SCENA_CARICAMENTO if scena == GameState.SCENA_SALA else scena)
	if scena != GameState.SCENA_SALA:
		Dissolvenza.apri_dopo_il_cambio(albero)
	return true


## Sopra il titolo (la sua Radice è su layer 100 e ferma i clic a vuoto: col menu sotto, il mouse non arrivava alle
## partenze, #143) e sotto la dissolvenza (120).
const LAYER := 110


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.72)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.add_theme_constant_override(&"separation", 10)
	add_child(box)
	var titolo := Label.new()
	titolo.text = "Partenza di prova"
	titolo.add_theme_font_size_override(&"font_size", 30)
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(titolo)
	for p in disponibili():
		var b := Button.new()
		b.text = "%s  ·  %s" % [tr(String(p["nome"])), tr(String(p["nota"]))]
		b.add_theme_font_size_override(&"font_size", 22)
		b.pressed.connect(func(): scelta.emit(String(p["id"])))
		box.add_child(b)
		_voci.append(b)
	var n := Button.new()
	n.add_theme_font_size_override(&"font_size", 20)
	Lingua.segui(n, func(): n.text = Lingua.t("Notti via: %d") % notti)
	n.pressed.connect(func():
		notti = NOTTI[(NOTTI.find(notti) + 1) % NOTTI.size()]
		n.text = Lingua.t("Notti via: %d") % notti)
	box.add_child(n)
	_voci.append(n)
	# (il banco di regia: colpi ed eventi da provare uno per uno; scripts/regia/banco_spaventi.gd)
	var spaventi := Button.new()
	spaventi.text = "Spaventi…"
	spaventi.add_theme_font_size_override(&"font_size", 22)
	spaventi.pressed.connect(func():
		var banco := BancoSpaventi.new()
		banco.scelto.connect(func(id: String, partenza: String):
			Regista.prova_fra_poco(StringName(id))
			scelta.emit(partenza))
		add_child(banco))
	box.add_child(spaventi)
	_voci.append(spaventi)
	var esci := Button.new()
	esci.text = "Indietro"
	esci.add_theme_font_size_override(&"font_size", 20)
	esci.pressed.connect(chiudi)
	box.add_child(esci)
	_voci.append(esci)
	# centrato davvero (il preset centra l'angolo in alto a sinistra)
	box.position -= box.get_combined_minimum_size() * 0.5
	_voci[0].grab_focus.call_deferred()
	_metti_innesti()


## A destra, le cose delle squadre montate nelle zone (Innesti): spenta una, dalla prossima partenza non c'è.
func _metti_innesti() -> void:
	var tutti := Innesti.tutti()
	if tutti.is_empty():
		return
	var giro := ScrollContainer.new()
	giro.name = "Innesti"
	giro.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	giro.offset_left = -330.0
	giro.offset_top = 20.0
	giro.offset_bottom = -20.0
	add_child(giro)
	var col := VBoxContainer.new()
	giro.add_child(col)
	for p in tutti:
		var c := CheckBox.new()
		c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		c.text = p.trim_prefix(Innesti.RADICE).trim_suffix(".tscn")
		c.add_theme_font_size_override(&"font_size", 14)
		c.button_pressed = Innesti.acceso(p)
		c.toggled.connect(func(si: bool): Innesti.accendi(p, si))
		col.add_child(c)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause") \
			or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == TASTO):
		get_viewport().set_input_as_handled()
		chiudi()


func chiudi() -> void:
	chiuso.emit()
	queue_free()
