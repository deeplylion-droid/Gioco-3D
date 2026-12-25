class_name SogliaSala
extends Node3D
## La soglia (docs/visione/reparti/sala.md, intervento 3): i tredici secondi della prima vista della sala. Davanti alla porta
## un palmo d'acqua nera con dentro la cupola capovolta; poi il lampo da nord, il tuono che muove tutto insieme, i neon in
## fondo che ci provano, il lampione che le accende il viso, e sei secondi senza un suono.
## Parte da sola quando il giocatore mette piede nella sala la prima volta, o quando la chiama chi chiude la porta alle sue
## spalle ([method comincia]). Ripartendo da un checkpoint, da Continua o da F9 non c'è: tutto è già acceso.
## Per l'audio: il segnale [signal tempo] con il nome del momento. Indietro: [member attiva] falso.

## &"porta" 0 s, &"eco" 0,25, &"lampo" 2, &"neon" 4,5, &"lampione" 7, &"silenzio" 8,2, &"fine" 13.
signal tempo(nome: StringName)

const POZZA := preload("res://assets/shaders/sala/pozza_cupola.gdshader")
const TEMPI := [[0.0, &"porta"], [0.25, &"eco"], [2.0, &"lampo"], [4.5, &"neon"], [7.0, &"lampione"], [8.2, &"silenzio"], [13.0, &"fine"]]
## I quattro neon ancora vivi (LuciSala.NEON_VIVI): il terzo non ce la fa.
const NEON := ["luce_neon_22", "luce_neon_27", "luce_neon_02", "luce_neon_13"]
const NEON_GUASTO := 2
## Quanto del neon c'è dopo t secondi dal primo tentativo (colpi d'accensione: [quando, quanto]).
const COLPI := [[0.0, 0.9], [0.07, 0.0], [0.42, 0.7], [0.5, 0.05], [0.95, 1.0], [1.02, 0.25], [1.2, 1.0]]
const COLPI_GUASTO := [[0.1, 0.6], [0.16, 0.0], [0.7, 0.8], [0.76, 0.0], [1.5, 0.35], [1.62, 0.0]]

@export var attiva := true
@export var sala: NodePath = ^"../../Sala"
@export var luci: NodePath = ^"../../LuciSala"
@export var campana: NodePath = ^"../Campana"
@export var lampione: FlickerLight

var in_corso := false
var fatta := false
var specchio: MeshInstance3D
var _t := 0.0
var _i := 0
var _neon: Array = []       # [luce, energia, materiale o null]
var _tempesta: Tempesta


func _ready() -> void:
	add_to_group(&"persist")
	_metti_pozza()
	if not attiva:
		return
	var a := Area3D.new()
	a.name = "Ingresso"
	a.collision_layer = 0
	a.collision_mask = Layers.PLAYER
	a.monitorable = false
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.4, 2.4, 1.4)
	c.shape = b
	a.add_child(c)
	add_child(a)
	a.global_position = Vector3(0.0, 1.2, 18.9)
	a.body_entered.connect(func(corpo: Node3D) -> void:
		if corpo is Player and not GameState.is_restoring():
			comincia())
	CodaSala.dopo(self, _prepara)     # (dopo LuciSala, che decide quali neon vivono)


## La pozza: 4 x 3 m, dove dagli occhi di chi entra la cupola si specchia intera.
func _metti_pozza() -> void:
	specchio = MeshInstance3D.new()
	specchio.name = "PozzaSpecchio"
	var p := PlaneMesh.new()
	p.size = Vector2(4.4, 3.4)
	specchio.mesh = p
	var m := ShaderMaterial.new()
	m.shader = POZZA
	specchio.material_override = m
	specchio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specchio.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(specchio)
	specchio.global_position = Vector3(0.0, 0.006, 16.95)
	var c := get_node_or_null(campana)
	if c:
		c.call(&"aggiungi_specchio", m)


func _prepara() -> void:
	var l := get_node_or_null(luci)
	if l:
		_tempesta = l.get(&"tempesta")
	if fatta or GameState.is_restoring() or GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO:
		fatta = true
		return
	# prima che entri: i neon del fondo spenti, la luna tenuta giù, nessun lampo a caso
	var s := get_node_or_null(sala)
	if s == null:
		return
	for nome in NEON:
		var n := s.find_child(nome, true, false) as Light3D
		if n:
			_neon.append([n, n.light_energy])
			n.light_energy = 0.0
	_tieni(true)


func _tieni(si: bool) -> void:
	if _tempesta:
		_tempesta.automatica = not si
	var c := get_node_or_null(campana)
	if c:
		c.set(&"tenuta", si)


func comincia() -> void:
	if not attiva or fatta or in_corso or GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO:
		return
	in_corso = true
	_t = 0.0
	_i = 0


## Per gli scatti e i test: tutto com'è a [param quando] secondi dall'inizio.
func posa(quando: float) -> void:
	comincia()
	_process(quando - _t)


func _process(delta: float) -> void:
	if not in_corso:
		return
	_t += delta
	while _i < TEMPI.size() and _t >= float(TEMPI[_i][0]):
		_succede(TEMPI[_i][1])
		_i += 1
	for k in _neon.size():
		if is_instance_valid(_neon[k][0]):
			(_neon[k][0] as Light3D).light_energy = float(_neon[k][1]) * neon_a(_t - 4.5 - 0.23 * k, k == NEON_GUASTO)
	# chi corre: il lampione non aspetta
	var p := GameState.player
	if p and is_instance_valid(p) and p.global_position.z < 15.2 and _t > 0.5:
		_accendi_lampione()


func _succede(cosa: StringName) -> void:
	match cosa:
		&"lampo":
			if _tempesta:
				_tempesta.lampo_ora(1.4, 0.4, PI + 0.10)
				# a 47 gradi: la ragnatela arriva a un palmo dalle scarpe; più in alto (Nave ne sceglie una a caso) no
				Nave.set(&"_lampo_el", deg_to_rad(47.0))
				Nave.lampo_verso = Nave.call(&"_verso", PI + 0.10)
			# il tuono (1,2 s dopo) spinge la nave: teli, palme e lampada insieme
			get_tree().create_timer(1.15, false).timeout.connect(func() -> void:
				Nave.spinta(1.4, 2.6)
				Nave.colpo.emit(0.6))
		&"lampione":
			_accendi_lampione()
		&"silenzio":
			var c := get_node_or_null(campana)
			if c:
				c.set(&"tenuta", false)     # la prima nuvola si apre nel silenzio
		&"fine":
			in_corso = false
			fatta = true
			_tieni(false)
	tempo.emit(cosa)


func _accendi_lampione() -> void:
	if lampione and not lampione.is_on:
		lampione.turn_on()


static func neon_a(t: float, guasto: bool) -> float:
	var q := 0.0
	for c in (COLPI_GUASTO if guasto else COLPI):
		if t >= c[0]:
			q = c[1]
	return q


func save_state() -> Dictionary:
	return {"fatta": fatta or in_corso}


func load_state(data: Dictionary) -> void:
	fatta = bool(data.get("fatta", false))
	if fatta:
		in_corso = false
		for n in _neon:
			if is_instance_valid(n[0]):
				(n[0] as Light3D).light_energy = 0.0 if _neon.find(n) == NEON_GUASTO else float(n[1])
		_tieni(false)
