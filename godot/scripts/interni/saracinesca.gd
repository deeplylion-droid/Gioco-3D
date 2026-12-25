class_name Saracinesca
extends PoweredDoor
## La saracinesca tra il corridoio lava-piedi e la sala principale: una PoweredDoor che invece
## del pannello grigio muove il modello vero (origine in basso al centro del vano, come la porta).
## Il pannello di collisione della PoweredDoor resta e sale insieme al modello.

## Il modello della saracinesca (nodo del glTF degli spogliatoi).
@export var modello: NodePath

## Le dita sotto la saracinesca (docs/visione/reparti/interni.md, intervento 9). Sale fino a 1,25 m e si inceppa; cede di dieci
## centimetri e si ferma con uno strattone: dall'altra parte la tengono otto dita piccole. Si passa accovacciati. Un metro
## oltre, le dita lasciano e viene giù di colpo. Con [member cade] falso fa come prima: sale tutta e resta su.
## Se manca ancora una Polaroid degli interni non si chiude: resta incastrata a 1,15, e ci si ripassa sotto.
signal inceppata
signal tenuta_dalle_mani
signal caduta

enum Fase { SALE, INCEPPATA, CEDE, TENUTA, CADE, GIU, INCASTRATA }

@export var cade := false

const TENUTA_APERTA := 0.55        # di open_amount: 1,25 m con l'_ease
const TENUTA_MANI := 0.5232        # 1,15 m
const OLTRE := 1.0                 # m oltre il vano: lì le dita lasciano
const CROLLO := 0.35               # s

var fase := Fase.SALE
var _t_fase := 0.0
var _mani: Node3D
var _mani_base := Vector3.ZERO
var _riverbero: SpotLight3D     # il pavimento bagnato rimanda un filo di luce sulle dita: in controluce non si leggevano
var _da := 0.0

var _modello: Node3D
var _base: Vector3


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	_modello = get_node_or_null(modello) as Node3D
	if _modello:
		_base = _modello.position
		# Si vede solo il modello: del graybox resta solo la collisione del pannello. Le sue mesh si tolgono (non solo
		# nascoste: niente in memoria e niente nel controllo di posizionamento); la spia la usa PoweredDoor, al suo
		# posto una mesh vuota.
		var finta := MeshInstance3D.new()
		finta.name = "SpiaVuota"
		add_child(finta)
		var mesh_graybox: Array[Node] = find_children("*", "MeshInstance3D", true, false)
		for c in get_children(true):
			mesh_graybox.append_array(c.find_children("*", "MeshInstance3D", true, false))
		for m in mesh_graybox:
			if m != finta and not m.is_queued_for_deletion():
				m.queue_free()
		_lamp_mesh = finta
		_mani = _modello.get_parent().find_child("mani_serranda", true, false) as Node3D
		if _mani:
			_mani.visible = false
			_mani_base = _mani.position - _modello.position
			_riverbero = SpotLight3D.new()
			_riverbero.name = "RiverberoDita"
			_riverbero.light_color = Color(0.80, 0.90, 1.0)
			_riverbero.light_energy = 0.0
			_riverbero.spot_range = 1.6
			_riverbero.spot_angle = 19.0
			_riverbero.spot_angle_attenuation = 1.6
			_riverbero.shadow_enabled = false
			_riverbero.light_volumetric_fog_energy = 0.0
			_riverbero.visible = false
			add_child(_riverbero)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if cade and fase != Fase.SALE:
		_passo_fasi(delta)
	else:
		super._physics_process(delta)
		if cade and open_amount >= TENUTA_APERTA and not is_open:
			_vai(Fase.INCEPPATA)
	if _riverbero:
		var con := _mani != null and _mani.visible
		_riverbero.light_energy = move_toward(_riverbero.light_energy, 2.6 if con else 0.0, delta * 9.0)
		_riverbero.visible = _riverbero.light_energy > 0.01
		if con and _riverbero.visible:
			var d := _mani.global_position
			_riverbero.look_at_from_position(d + global_basis * Vector3(0.0, -0.50, 0.75), d + Vector3.UP * 0.03)
	if _modello:
		_modello.position = _base + open_offset * _ease(open_amount)
		if _mani and _mani.visible:
			var t := Time.get_ticks_msec() / 1000.0
			# tremano: due quintali
			_mani.position = _modello.position + _mani_base + Vector3(0.0012 * sin(t * 41.0), 0.0009 * sin(t * 53.0 + 1.0), 0.0)


func _vai(f: Fase) -> void:
	fase = f
	_t_fase = 0.0
	_da = open_amount


func _posa(k: float) -> void:
	open_amount = k
	_panel.position = Vector3(0, size.y * 0.5, 0) + open_offset * _ease(open_amount)


func _passo_fasi(delta: float) -> void:
	_t_fase += delta
	match fase:
		Fase.INCEPPATA:
			if _t_fase <= delta:
				Audio.suona(&"turbina_bloccata", global_position + Vector3.UP * 2.0, 0.0)
				inceppata.emit()
			if _t_fase > 0.7:
				_vai(Fase.CEDE)
		Fase.CEDE:
			var k := clampf(_t_fase / 0.22, 0.0, 1.0)
			# giù di dieci centimetri, e lo strattone
			_posa(lerpf(_da, TENUTA_MANI, k * k) + (0.006 * sin(_t_fase * 60.0) * maxf(0.0, 1.0 - _t_fase / 0.5) if k >= 1.0 else 0.0))
			if _mani and k > 0.55:
				_mani.visible = true
			if _t_fase > 0.5:
				_posa(TENUTA_MANI)
				is_open = true
				_latched = true
				Audio.suona(&"cancello_fine", global_position + Vector3.UP, -5.0, 1.3)
				opened.emit()
				open_changed.emit(true)
				tenuta_dalle_mani.emit()
				_vai(Fase.TENUTA)
		Fase.TENUTA:
			var p := GameState.player
			if p and to_local(p.global_position).z < -OLTRE and absf(to_local(p.global_position).x) < 6.0:
				_vai(Fase.CADE)
		Fase.CADE:
			if _mani:
				_mani.visible = false
			if _doorway_blocked():
				_t_fase = 0.0
				return
			if _manca_polaroid():
				_vai(Fase.INCASTRATA)
				Audio.suona(&"cancello_fine", global_position + Vector3.UP, 0.0, 0.8)
				return
			var k := clampf(_t_fase / CROLLO, 0.0, 1.0)
			_posa(lerpf(_da, 0.0, k))
			if k >= 1.0:
				is_open = false
				Audio.suona(&"saracinesca_fine", global_position + Vector3.UP * 0.3, 4.0, 0.8)
				open_changed.emit(false)
				closed.emit()
				caduta.emit()
				_vai(Fase.GIU)
		_:
			pass


## Una Polaroid degli interni (1-3) è ancora al suo posto: chi vuole può tornare a prenderla.
func _manca_polaroid() -> bool:
	var r := get_parent().get_parent() if get_parent() else null
	var pol := r.get_node_or_null(^"Polaroid") if r else null
	if pol == null:
		return false
	for c in pol.get_children():
		if c is PolaroidPhoto and not c.is_queued_for_deletion() and not GameState.is_removed(c):
			return true
	return false


func save_state() -> Dictionary:
	var d := super.save_state()
	d["fase"] = int(fase)
	return d


func load_state(data: Dictionary) -> void:
	super.load_state(data)
	if not data.has("fase"):
		return           # salvataggi di prima (e prove): sale tutta e resta su
	fase = int(data["fase"]) as Fase
	match fase:
		Fase.INCEPPATA, Fase.CEDE, Fase.TENUTA:
			fase = Fase.TENUTA
			_posa(TENUTA_MANI)
			is_open = true
			if _mani:
				_mani.visible = true
		Fase.INCASTRATA:
			_posa(TENUTA_MANI)
			is_open = true
		Fase.CADE, Fase.GIU:
			fase = Fase.GIU
			_posa(0.0)
			is_open = false
