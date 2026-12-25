class_name BancoSpaventi
extends CanvasLayer
## Il banco di regia (F9 nel titolo, voce «Spaventi»): i colpi e gli eventi del catalogo, da provare uno per uno invece di
## giocare due ore. Si sceglie; si apre il livello dalla partenza giusta (MenuProva) e, appena in piedi, il Regista porta il
## giocatore sul posto e fa partire l'evento. Nel livello, [constant ANCORA] (F9) lo rifà e [constant DOPO] (F10) passa al prossimo
## della stessa zona. Mentre si prova, lo stato del Regista si legge in alto a destra.
## Diario: con [member Regista.diario] acceso (qui sempre) ogni mezzo secondo una riga in user://regia_diario.csv; il disegno
## della curva lo fa tools/regia/curva.py.

const ANCORA := KEY_F9
const DOPO := KEY_F10
## zona -> partenza del menu di prova
const PARTENZA := {"risveglio": "sala_pompe", "spogliatoi": "sala_pompe", "stanzino": "sala_pompe", "lavapiedi": "sala_pompe",
	"sala": "sala_pompe", "piscina": "sala_pompe", "onde": "sala_pompe", "sala_pompe": "sala_pompe", "scala_servizio": "pozze",
	"sala_buio": "sala_buio", "acquari": "sala_buio",
	"rapide": "rapide", "fiume": "fiume", "infermeria": "pozze", "pozze": "pozze", "torre": "torre", "tunnel_fine": "tunnel", "stazione": "stazione"}
const NOMI := {"orme": "Le orme dentro le tue", "si_e_girata": "Si è girata", "cam3": "CAM 3", "passo_in_piu": "Un passo in più",
	"sei_piedi": "Sei paia di piedi", "occhio_lente": "L'occhio nella lente", "bussa": "Bussa col tuo ritmo"}

signal scelto(id: String, partenza: String)
signal chiuso

static var da_provare: StringName = &""


## [id, nome, zona, partenza], prima i colpi. Solo quelli che nelle zone di adesso ci sono.
static func voci() -> Array:
	var out := [["sonno", "Ti sei addormentato", "ovunque", "sala_pompe"]]
	for z in Regista.curva.get("zone", {}):
		var c := String(Regista.curva["zone"][z]["colpo"])
		if NOMI.has(c) and PARTENZA.has(z):
			out.append([c, NOMI[c], z, PARTENZA[z]])
	for id in Regista.catalogo:
		var e: Dictionary = Regista.catalogo[id]
		if PARTENZA.has(e.get("zona", "")) and not e.get("fisso", false) and e.get("attivo", true) and FATTI.has(String(id)):
			out.append([String(id), String(id).replace("_", " "), e["zona"], PARTENZA[e["zona"]]])
	return out


## Gli eventi che hanno già il loro punto nel livello.
const FATTI := ["stanzino_fischietto", "stanzino_radio", "spogliatoi_annusa", "spogliatoi_doccia", "spogliatoi_armadietto", "spogliatoi_grata",
	"lavapiedi_neon", "sala_pallone", "sala_orsacchiotto", "sala_sigla", "sala_secchio", "sala_onda_cupola", "sala_vasca_respira", "piscina_mano",
	"onde_pala", "onde_corre_nel_tubo", "sala_pompe_bolle", "fiume_teste", "fiume_festa", "fiume_scatolone", "infermeria_attesa", "infermeria_giostrina", "infermeria_cavallo", "infermeria_tenda",
	"pozze_cerchi", "torre_pallone", "tunnel_bussa", "rapide_ciabattine", "rapide_pastello"]


func _ready() -> void:
	layer = 112
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.86)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var griglia := GridContainer.new()
	griglia.columns = 3
	griglia.add_theme_constant_override(&"h_separation", 14)
	griglia.add_theme_constant_override(&"v_separation", 7)
	griglia.set_anchors_preset(Control.PRESET_CENTER)
	griglia.grow_horizontal = Control.GROW_DIRECTION_BOTH
	griglia.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(griglia)
	for v in voci():
		var b := Button.new()
		b.text = "%s  ·  %s" % [v[1], String(v[2]).replace("_", " ")]
		b.custom_minimum_size = Vector2(380, 38)
		b.add_theme_font_size_override(&"font_size", 17)
		b.pressed.connect(func(): scelto.emit(v[0], v[3]))
		griglia.add_child(b)
	var indietro := Button.new()
	indietro.text = "Indietro"
	indietro.pressed.connect(_chiudi)
	griglia.add_child(indietro)
	(griglia.get_child(0) as Button).grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_chiudi()


func _chiudi() -> void:
	chiuso.emit()
	queue_free()


## La mette il Regista nel livello quando c'è qualcosa da provare.
class InGioco extends CanvasLayer:
	var id: StringName
	var _scritta: Label
	var _t := 0.0
	var _partito := false

	func _ready() -> void:
		layer = 70
		_scritta = Label.new()
		_scritta.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_scritta.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_scritta.offset_right = -18
		_scritta.offset_top = 14
		_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_scritta.add_theme_font_size_override(&"font_size", 14)
		_scritta.add_theme_constant_override(&"outline_size", 4)
		add_child(_scritta)

	func _process(delta: float) -> void:
		_t += delta
		if not _partito and _t > 2.0 and GameState.player and GameState.player.input_enabled:
			_partito = true
			Regista.prova(id)
		_scritta.text = "%s  (F9 ancora, F10 il prossimo)\n%s   T %.1f   paura %.2f   noia %.2f   smarrito %d s\n%s" % [id,
				Regista.Stato.keys()[Regista.stato], Regista.tensione, Regista.paura, Regista.noia, int(Regista.smarrimento),
				Regista.zona.id if Regista.zona else &"-"]

	func _unhandled_key_input(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k == null or not k.pressed or k.echo:
			return
		if k.keycode == BancoSpaventi.ANCORA:
			Regista.prova(id)
		elif k.keycode == BancoSpaventi.DOPO:
			var lista := BancoSpaventi.voci()
			var io := lista.filter(func(v): return v[0] == String(id))
			if io.is_empty():
				return
			var qui := lista.filter(func(v): return v[3] == io[0][3])
			id = StringName(qui[(qui.find(io[0]) + 1) % qui.size()][0])
			Regista.prova(id)
