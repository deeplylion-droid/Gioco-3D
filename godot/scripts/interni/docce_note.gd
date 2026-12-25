class_name DocceNote
extends Node3D
## Cinque docce, cinque note (docs/visione/reparti/interni.md, intervento 6). Le docce scorrono nel buio dietro le tende; quando
## entri i rubinetti si chiudono da soli, uno dopo l'altro, verso di te. Restano le gocce: mi, sol, do, si, la, sol, la
## prima battuta della pubblicità. L'ultima cade su una paperella e stona. Se prendi la paperella ricominciano da capo, e la
## nota stonata c'è ancora. Le tende seguono il mare.

signal nota(indice: int, nome: StringName, istante: float)
signal rubinetto_chiuso(doccia: int)

enum Stato { FERMA, SCORRONO, CHIUDE, GOCCE }

## [battito, doccia 0-4, nome della nota]; 60 battiti al minuto. L'ultima è quella della paperella.
const SPARTITO := [[0.0, 0, &"mi"], [0.5, 1, &"sol"], [1.0, 4, &"do"], [2.0, 3, &"si"], [2.5, 2, &"la"], [3.0, 1, &"stonata"]]
const BATTUTA := 8.0          # una battuta di note, una di silenzio
const CHIUSURA := 1.15        # s fra un rubinetto e l'altro
const CADUTA := 2.0           # m, dal soffione al recipiente

@export var docce_cantano := true

var stato := Stato.FERMA
var fatto := false            # i rubinetti si sono già chiusi una volta
var _interni: Node3D
var _getti: Array[Node] = []
var _soffioni: Array[Vector3] = []
var _bersagli: Array[Vector3] = []
var _rubinetti: Array[Node3D] = []
var _tende: Array[Node3D] = []
var _papera: Node3D
var _papera_p := Vector3.ZERO
var _t := 0.0
var _i := 0
var _gocce: Array[MeshInstance3D] = []
var _in_volo: Array = []      # [mesh, da, a, tempo passato, indice nello spartito]
var _tende_ang := 0.0
var _anelli: Array = []       # le increspature nei recipienti


func prepara(interni: Node3D, ambienti: Node3D) -> void:
	_interni = interni
	for k in 5:
		var e := ambienti.find_child("emit_doccia_%02d" % (k + 1), true, false) as Node3D
		if e == null:
			return
		_soffioni.append(interni.to_local(e.global_position))
		_bersagli.append(Vector3(_soffioni[k].x, [0.012, 0.012, 0.012, 0.012, 0.014][k], _soffioni[k].z))
		_rubinetti.append(ambienti.find_child("doccia_%02d_rubinetto" % (k + 1), true, false) as Node3D)
		_getti.append(interni.get_node_or_null(NodePath("getto_doccia_%02d" % (k + 1))))
	for t in ambienti.find_children("tenda_doccia_*", "Node3D", true, false):
		_tende.append(t as Node3D)
		(t as Node3D).position.y += 0.0017     # gli anelli poggiano sull'asta, non dentro (entravano di 1,2 mm)
	_papera = ambienti.find_child("paperella_spogliatoi", true, false) as Node3D
	if _papera:
		_papera_p = interni.to_local(_papera.global_position)
		_prendi_papera()
	var m := CapsuleMesh.new()
	m.radius = 0.0045
	m.height = 0.030
	m.radial_segments = 8
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.95, 1.0, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.03
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.75, 0.85)
	mat.emission_energy_multiplier = 0.35
	m.material = mat
	for k in 6:
		var g := MeshInstance3D.new()
		g.name = "GocciaNota%d" % k
		g.mesh = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visible = false
		add_child(g)
		_gocce.append(g)
	add_to_group(&"persist")


func _prendi_papera() -> void:
	var a := Interactable.new()
	a.name = "PrendiPaperella"
	a.prompt = "Prendi la paperella"
	a.one_shot = true
	a.gesto = &"paperella"
	a.mano_su = _papera
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.26, 0.24, 0.26)
	cs.shape = b
	a.add_child(cs)
	add_child(a)
	a.position = _papera_p + Vector3(0, 0.05, 0)
	a.interacted.connect(func(_by: Node) -> void: togli_paperella())


## La paperella non c'è più: le gocce ricominciano da capo, e l'ultima stona lo stesso.
func togli_paperella() -> void:
	if _papera and _papera.visible:
		_papera.visible = false
		_t = -1.6
		_i = 0
		for v in _in_volo:
			(v[0] as MeshInstance3D).visible = false
		_in_volo.clear()


func _physics_process(delta: float) -> void:
	_muovi_tende(delta)
	var p := GameState.player
	if p == null or _interni == null or not docce_cantano or _soffioni.is_empty():
		return
	var q := _interni.to_local(p.global_position)
	match stato:
		Stato.FERMA:
			# dal fondo del corridoio delle cabine si sentono già scorrere
			if not fatto and q.x < 3.0 and q.x > -1.8 and q.z < -9.5 and q.z > -13.2:
				_scorri(true)
				stato = Stato.SCORRONO
			elif fatto and _nelle_docce(q):
				_inizia_gocce()
		Stato.SCORRONO:
			if _nelle_docce(q) and q.x > 3.2:
				stato = Stato.CHIUDE
				_t = 0.9
				_i = 4
		Stato.CHIUDE:
			_t -= delta
			if _t <= 0.0:
				_chiudi(_i)
				_i -= 1
				_t = CHIUSURA
				if _i < 0:
					fatto = true
					_inizia_gocce()
					_t = -1.8
		Stato.GOCCE:
			_suona(delta)
			if q.distance_to(Vector3(5.6, 0, -12.9)) > 9.0:
				stato = Stato.FERMA
	_vola(delta)


func _nelle_docce(q: Vector3) -> bool:
	return q.x > 2.7 and q.x < 8.2 and q.z < -10.9 and q.z > -14.7


func _inizia_gocce() -> void:
	stato = Stato.GOCCE
	_t = -0.6
	_i = 0


## Quanto prima dell'istante della nota la goccia si stacca.
static func anticipo() -> float:
	return sqrt(2.0 * CADUTA / 9.8)


func _suona(delta: float) -> void:
	_t += delta
	while _i < SPARTITO.size() and _t >= float(SPARTITO[_i][0]) - anticipo():
		_lascia(_i, _t - (float(SPARTITO[_i][0]) - anticipo()))
		_i += 1
	if _t >= BATTUTA - anticipo():
		_t -= BATTUTA
		_i = 0


func _lascia(i: int, ritardo: float) -> void:
	for g in _gocce:
		if not g.visible:
			var d: int = SPARTITO[i][1]
			var a := _bersagli[d]
			var da := _soffioni[d]
			if SPARTITO[i][2] == &"stonata":
				a = _papera_p + Vector3(0, 0.075 if _papera and _papera.visible else 0.0, 0)
				da = Vector3(a.x, da.y, a.z)
			g.visible = true
			_in_volo.append([g, da, a, ritardo, i])
			return


func _vola(delta: float) -> void:
	for k in range(_in_volo.size() - 1, -1, -1):
		var v: Array = _in_volo[k]
		v[3] = float(v[3]) + delta
		var f := float(v[3]) / anticipo()
		var g: MeshInstance3D = v[0]
		if f >= 1.0:
			g.visible = false
			_in_volo.remove_at(k)
			var n: StringName = SPARTITO[v[4]][2]
			Audio.suona(StringName("goccia_" + n), _interni.to_global(v[2]), -1.0)
			nota.emit(int(v[4]), n, _t)
			continue
		g.position = (v[1] as Vector3).lerp(v[2], f * f)


func _scorri(aperte: bool) -> void:
	for g in _getti:
		if g:
			g.set(&"always_on", aperte)


func _chiudi(k: int) -> void:
	if _getti[k]:
		_getti[k].set(&"always_on", false)
	if _rubinetti[k]:
		create_tween().tween_property(_rubinetti[k], "rotation:z", _rubinetti[k].rotation.z + PI * 0.5, 0.35).set_trans(Tween.TRANS_SINE)
	Audio.suona(&"cassaforte_clic_c", _interni.to_global(_soffioni[k] + Vector3(0, -1.0, 0.1)), 3.0, 0.72)
	rubinetto_chiuso.emit(k)


func _muovi_tende(delta: float) -> void:
	# pendono dall'asta: col rollio vanno tutte da una parte, in ritardo, con un filo d'aria
	_tende_ang = lerpf(_tende_ang, deg_to_rad(RollioInterni.angolo()) * 1.7, 1.0 - exp(-delta * 1.6))
	var t := Time.get_ticks_msec() / 1000.0
	for i in _tende.size():
		# si inclinano e basta: gli anelli restano infilati sull'asta (girando rigida, la tenda li alzava di 3 cm da un capo)
		var x := tan(_tende_ang + 0.010 * sin(t * 0.9 + i * 0.8))
		_tende[i].basis = Basis(Vector3.RIGHT, Vector3(-x, 1.0, 0.012 * sin(t * 0.7 + i * 1.3)), Vector3.BACK)


func save_state() -> Dictionary:
	return {"fatto": fatto, "papera": _papera != null and _papera.visible}


func load_state(d: Dictionary) -> void:
	fatto = bool(d.get("fatto", false))
	stato = Stato.FERMA
	_scorri(false)
	if _papera and not bool(d.get("papera", true)):
		_papera.visible = false
		var a := get_node_or_null(^"PrendiPaperella") as Interactable
		if a:
			a.enabled = false
