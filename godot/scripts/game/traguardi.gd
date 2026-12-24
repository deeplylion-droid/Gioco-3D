class_name Traguardi
extends Node
## Quattordici adesivi a pastello (interfaccia, punto 11). Mai un avviso in caccia: aspettano il primo momento calmo, uno per
## volta. Si tengono in user://traguardi.json; per un negozio (Steam) basta un [member adattatore]. Sta sotto Interfaccia.
##
##   Traguardi.dai(&"in_posa")      da qualunque zona, quante volte si vuole: vale la prima
##
## Li danno le zone: ninna_nanna (fiume o infermeria), palmo (tunnel), in_posa (torre). Gli altri arrivano da soli.

signal preso(id: StringName)

const FILE := "user://traguardi.json"
## L'ordine è quello del foglio degli adesivi (assets_src/schermo/disegna_traguardi.py). Id, nome, come si prende.
const TUTTI := [
	[&"ricordo", "Un ricordo", "Trova una Polaroid."],
	[&"ricordi", "Tutti i ricordi", "Trova tutte le Polaroid, anche in più partite."],
	[&"foglio", "Un foglio solo", "Guarda il retro di ogni Polaroid."],
	[&"luce", "Sotto la sua luce", "Guarda una foto con la sua acqua addosso."],
	[&"luna", "Una luna", "Stai via una notte."],
	[&"luna_sua", "Quella storta", "Stai via sette notti."],
	[&"rimani", "Rimani", "Resta."],
	[&"fine", "Tutti giù per terra", "Finisci il capitolo 1."],
	[&"mai_avuto", "Non ti ha mai avuto", "Finisci il capitolo 1 senza che ti prenda."],
	[&"rimesso", "Ti ha rimesso a posto", "Fatti prendere una volta."],
	[&"ci_sei_gia", "Ci sei già", "Finisci il capitolo 1 un'altra volta."],
	[&"ninna_nanna", "Ninna nanna", "Ascoltala fino in fondo."],
	[&"palmo", "Palmo contro palmo", "Appoggia la mano dove l'appoggia lei."],
	[&"in_posa", "In posa", "Fatti fare la foto."],
]
const FOGLIO := "res://assets/ui/traguardi.webp"
const LATO := 160
const RESTA := 3.6

## Chi li manda al negozio: una funzione che prende l'id. Senza, restano qui.
static var adattatore := Callable()
static var attivi := true
static var _nodo: Traguardi
static var _presi := {}

var _coda: Array[StringName] = []
var _t := 0.0
var _mostra: Control


func _ready() -> void:
	name = "Traguardi"
	_nodo = self
	if Preferenze.salva_su_disco and FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			for k in d:
				_presi[StringName(k)] = d[k]
	GameState.collectible_collected.connect(func(raccolta, _e, _n, _t2):
		if raccolta == &"polaroid":
			dai(&"ricordo"))
	GameState.player_respawned.connect(func():
		if GameState.morti_totali > 0:
			dai(&"rimesso"))


static func ha(id: StringName) -> bool:
	return _presi.has(id)


static func quanti() -> int:
	return _presi.size()


static func dai(id: StringName) -> void:
	if not attivi or _presi.has(id) or GameState.snapshot.has("partenza_prova") or not TUTTI.any(func(t): return t[0] == id):
		return
	_presi[id] = int(Time.get_unix_time_from_system())
	if Preferenze.salva_su_disco:
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(_presi))
			f.close()
	if adattatore.is_valid():
		adattatore.call(id)
	if is_instance_valid(_nodo):
		_nodo._coda.append(id)
		_nodo.preso.emit(id)


static func immagine(id: StringName) -> Texture2D:
	for i in TUTTI.size():
		if TUTTI[i][0] == id:
			var a := AtlasTexture.new()
			a.atlas = load(FOGLIO)
			a.region = Rect2((i % 4) * LATO, (i / 4) * LATO, LATO, LATO)
			return a
	return null


static func nome(id: StringName) -> String:
	for t in TUTTI:
		if t[0] == id:
			return t[1]
	return ""


## Quanti ne aspettano ancora (per i test).
func in_coda() -> int:
	return _coda.size()


func _calmo() -> bool:
	var g := GameState.player
	return not get_tree().paused and not GameState.is_dying and is_instance_valid(g) and g.input_enabled \
			and not Regista.lei_comanda() and Regista.stato != Regista.Stato.COPIONE and not Aiuti.a_schermo()


func _process(delta: float) -> void:
	if _coda.is_empty() or is_instance_valid(_mostra):
		return
	_t = _t + delta if _calmo() else 0.0
	# (due secondi di calma vera, prima)
	if _t > 2.0:
		_t = 0.0
		_attacca(_coda.pop_front())


## L'adesivo si attacca in alto a destra, col suo nome, e poi si stacca.
func _attacca(id: StringName) -> void:
	var strato := CanvasLayer.new()
	strato.layer = 62
	add_child(strato)
	var h := HBoxContainer.new()
	_mostra = h
	h.name = "Adesivo"
	h.add_theme_constant_override("separation", 14)
	h.alignment = BoxContainer.ALIGNMENT_END
	var a_sinistra := Diretta.angolo() == Diretta.ALTO_DESTRA
	h.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if a_sinistra else Control.PRESET_TOP_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_END if a_sinistra else Control.GROW_DIRECTION_BEGIN
	h.position += Vector2(36 if a_sinistra else -36, 32)
	strato.add_child(h)
	var l := StileMenu.etichetta(nome(id), TreMani.BARLOW_FORTE, 22, TreMani.CREMA)
	l.name = "Nome"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	h.add_child(l)
	var r := TextureRect.new()
	r.texture = immagine(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = Vector2(92, 92)
	r.pivot_offset = Vector2(46, 46)
	h.add_child(r)
	Audio.suona(&"cerotto_strappo", null, -10.0, 1.3)
	var tw := h.create_tween()
	if DisegnoPastello.fermi:
		h.modulate.a = 0.0
		tw.tween_property(h, ^"modulate:a", 1.0, 0.3)
	else:
		# (premuto col pollice: arriva grande e si schiaccia)
		r.scale = Vector2.ONE * 1.7
		r.rotation = -0.35
		h.modulate.a = 0.0
		tw.set_parallel()
		tw.tween_property(h, ^"modulate:a", 1.0, 0.12)
		tw.tween_property(r, ^"scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(r, ^"rotation", 0.0, 0.20)
		tw.set_parallel(false)
	tw.tween_interval(RESTA * (1.6 if Preferenze.valore(&"avvisi_lunghi") else 1.0))
	tw.tween_property(h, ^"modulate:a", 0.0, 0.3)
	tw.tween_callback(strato.queue_free)
