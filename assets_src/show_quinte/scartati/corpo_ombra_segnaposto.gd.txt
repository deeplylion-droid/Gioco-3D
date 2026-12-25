class_name CorpoOmbraShow
extends Node3D
## Il corpo del giocatore come ombra: giacca, zaino, stivali e lancia, tutto SHADOWS_ONLY. SEGNAPOSTO: quando la squadra
## mani consegna il suo corpo, basta mettere il percorso in [constant CORPO_VERO] (o farlo trovare lì) e questo si toglie.
## La sua luce è una sola, il faro: lo strato [constant STRATO] tiene il corpo fuori dalle ombre delle altre lampade.

const CORPO_VERO := "res://scenes/player/corpo/corpo.tscn"

var _braccio: Node3D
var _sinistro: Node3D
## 0-1: la mano sinistra tesa verso quella di lei (nella sfilata).
var tende := 0.0
var _teso := 0.0
## Quanto è sollevato da terra (m): la presa.
var solleva := 0.0
var _gambe: Array[Node3D] = []
var _busto: Node3D
var _passo := 0.0
var _prima := Vector3.INF
var segnaposto := true


func _ready() -> void:
	if ResourceLoader.exists(CORPO_VERO):
		segnaposto = false
		var c := (load(CORPO_VERO) as PackedScene).instantiate()
		add_child(c)
		for n in c.find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		return
	_busto = Node3D.new()
	add_child(_busto)
	# la giacca, il cappuccio giù, il collo e la testa
	_capsula(_busto, 0.205, 0.66, Vector3(0, 1.17, 0), Vector3.ZERO, Vector3(1.12, 1, 0.78))
	_capsula(_busto, 0.17, 0.46, Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1.2, 1, 0.85))
	_capsula(_busto, 0.075, 0.5, Vector3(0, 1.38, 0), Vector3(0, 0, PI * 0.5))
	_capsula(_busto, 0.055, 0.2, Vector3(0, 1.48, 0), Vector3.ZERO)
	_sfera(_busto, 0.108, Vector3(0, 1.66, -0.02), Vector3(0.92, 1.20, 1.05))
	_sfera(_busto, 0.10, Vector3(0, 1.46, 0.08), Vector3(1.25, 0.6, 0.9))
	# lo zaino-pompa: la tanica e i due attacchi
	_scatola(_busto, Vector3(0.33, 0.46, 0.18), Vector3(0, 1.10, 0.24))
	_capsula(_busto, 0.06, 0.22, Vector3(0.10, 1.38, 0.25), Vector3.ZERO)
	_capsula(_busto, 0.035, 0.18, Vector3(-0.10, 1.36, 0.25), Vector3.ZERO)
	for s in [-1.0, 1.0]:
		var g := Node3D.new()
		g.position = Vector3(s * 0.10, 0.86, 0)
		add_child(g)
		_gambe.append(g)
		_capsula(g, 0.085, 0.50, Vector3(0, -0.20, 0), Vector3.ZERO)
		_capsula(g, 0.072, 0.50, Vector3(0, -0.56, 0.01), Vector3.ZERO)
		_scatola(g, Vector3(0.11, 0.09, 0.27), Vector3(0, -0.815, -0.05))
	# il braccio sinistro un po' staccato dal corpo: è la mano che lei tiene ([member tende] lo alza)
	_sinistro = Node3D.new()
	_sinistro.position = Vector3(-0.23, 1.38, 0)
	_busto.add_child(_sinistro)
	_capsula(_sinistro, 0.052, 0.36, Vector3(-0.03, -0.15, 0), Vector3(0, 0, -0.15))
	_capsula(_sinistro, 0.043, 0.36, Vector3(-0.06, -0.41, -0.02), Vector3(0.10, 0, -0.05))
	_sfera(_sinistro, 0.052, Vector3(-0.07, -0.61, -0.04), Vector3(0.8, 1.3, 0.8))
	# il destro con la lancia: segue lo sguardo
	_braccio = Node3D.new()
	_braccio.position = Vector3(0.24, 1.34, 0)
	add_child(_braccio)
	_capsula(_braccio, 0.05, 0.36, Vector3(0.05, -0.12, -0.10), Vector3(0.75, 0, 0.2))
	_capsula(_braccio, 0.042, 0.36, Vector3(0.03, -0.20, -0.34), Vector3(1.45, 0, 0))
	_capsula(_braccio, 0.026, 0.95, Vector3(0.0, -0.15, -0.72), Vector3(PI * 0.5, 0, 0))
	_scatola(_braccio, Vector3(0.07, 0.12, 0.12), Vector3(0.0, -0.20, -0.44))


func _aggiungi(padre: Node3D, m: Mesh, p: Vector3, r: Vector3, s: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	mi.basis = Basis.from_euler(r) * Basis.from_scale(s)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	padre.add_child(mi)


func _capsula(padre: Node3D, r: float, h: float, p: Vector3, rot: Vector3, s := Vector3.ONE) -> void:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 14
	c.rings = 4
	_aggiungi(padre, c, p, rot, s)


func _sfera(padre: Node3D, r: float, p: Vector3, s := Vector3.ONE) -> void:
	var c := SphereMesh.new()
	c.radius = r
	c.height = r * 2.0
	c.radial_segments = 16
	c.rings = 8
	_aggiungi(padre, c, p, Vector3.ZERO, s)


func _scatola(padre: Node3D, d: Vector3, p: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = d
	_aggiungi(padre, b, p, Vector3.ZERO, Vector3.ONE)


## Segue il giocatore: il corpo gira con lui, la lancia col suo sguardo, le gambe coi passi.
func segui(p: Node3D, delta: float) -> void:
	global_position = p.global_position + Vector3(0, solleva, 0)
	var yaw: float = p.get(&"yaw") if &"yaw" in p else p.global_rotation.y
	var pitch: float = p.get(&"pitch") if &"pitch" in p else 0.0
	rotation = Vector3(0, yaw, 0)
	if not segnaposto:
		return
	_teso = move_toward(_teso, tende, delta * 1.6)
	_sinistro.rotation = Vector3(0, 0, -0.10 - 0.85 * smoothstep(0.0, 1.0, _teso))
	_braccio.rotation.x = lerp_angle(_braccio.rotation.x, pitch, 1.0 - exp(-delta * 14.0))
	var mosso := 0.0 if _prima == Vector3.INF else Vector2(p.global_position.x - _prima.x, p.global_position.z - _prima.z).length()
	_prima = p.global_position
	_passo += mosso * 3.0
	var v := clampf(mosso / maxf(delta, 0.001) / 3.4, 0.0, 1.3)
	for i in 2:
		_gambe[i].rotation.x = lerpf(_gambe[i].rotation.x, sin(_passo + PI * i) * 0.48 * v, 1.0 - exp(-delta * 12.0))
	if solleva > 0.05:
		for i in 2:
			_gambe[i].rotation.x = 0.35 * sin(Time.get_ticks_msec() * 0.011 + PI * i) + 0.2
	_busto.position.y = absf(cos(_passo)) * 0.02 * v


## Dove sta la mano sinistra (nel mondo).
func mano_sinistra() -> Vector3:
	return _sinistro.global_transform * Vector3(-0.07, -0.66, -0.04) if _sinistro else global_transform * Vector3(-0.45, 0.95, -0.05)
