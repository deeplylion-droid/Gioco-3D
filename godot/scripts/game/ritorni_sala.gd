class_name RitorniSala
extends Node3D
## La sala si attraversa quattro volte, e ogni volta è cambiata una cosa sola, piccola, che nessuno annuncia:
## 1. l'andata è il «prima»;
## 2. tornando al buio, qualcuno ha riordinato (OrdineSala);
## 3. dopo la prima acqua versata nell'acquario del miscuglio: le due paperelle giganti, che galleggiavano girate verso la cupola,
##    sono girate verso di te, e dove eri fermo a versare c'è una barchetta di carta;
## 4. a miscuglio riuscito: la paperella che teneva fermi i fogli non è più sulla pila. È sulla soglia del portone, e guarda dentro.
## Si cambia solo fuori vista e da lontano. Con la sala non riordinata (OrdineSala.gioco falso) non succede niente.
## Indietro: RitorniSala.attivi = false.

const BARCHETTA := preload("res://scripts/racconto/sala/flotta.gd")
## Da quanto lontano (m) si può spostare una cosa, oltre a non averla davanti.
const LONTANO := 5.0
const SOGLIA := Vector3(19.15, 0.0, -17.25)

static var attivi := true

@export var ordine: NodePath = ^"../Ordine"
@export var enigma: NodePath = ^"../EnigmaAcquari"

var papere_girate := false
var barchetta: MeshInstance3D
var fermacarte_via := false
var _dove_versavi := Vector3.INF
var _tra := 0.0


func _ready() -> void:
	set_process(attivi)


func _process(delta: float) -> void:
	_tra -= delta
	if _tra > 0.0:
		return
	_tra = 0.25
	var o := get_node_or_null(ordine) as OrdineSala
	var e := get_node_or_null(enigma) as EnigmaAcquari
	var g: Node3D = GameState.player
	if o == null or e == null or g == null or not o.fatto:
		return
	var misto := e.get_node_or_null(^"AcquarioMisto") as WaterTank
	if misto and misto.fill > 0.02 and _dove_versavi == Vector3.INF:
		_dove_versavi = Vector3(g.global_position.x, 0.0, g.global_position.z)
	if _dove_versavi != Vector3.INF:
		if not papere_girate and o.papere.all(func(p: Node3D) -> bool: return _non_vista(p.global_position + Vector3.UP * 0.4, 1.0)):
			papere_girate = true
			for p: Node3D in o.papere:
				o.gira_papera(p, g.global_position)
		if barchetta == null and _non_vista(_dove_versavi, 0.4):
			_metti_barchetta(o)
	if not fermacarte_via and e.stato == EnigmaAcquari.Stato.RISOLTO and o.fermacarte:
		if _non_vista(o.fermacarte.global_position, 0.4) and _non_vista(SOGLIA, 0.4):
			fermacarte_via = true
			# (guarda verso la torre: il muso delle paperelle del kit è a +Z)
			o.fermacarte.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(o.fermacarte.global_basis.get_scale()),
					SOGLIA - Vector3.UP * o.fermacarte.mesh.get_aabb().position.y * o.fermacarte.global_basis.get_scale().y)


## Vero se la telecamera non può vedere una palla di raggio [param r] in [param p], ed è lontana.
func _non_vista(p: Vector3, r: float) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(p) < LONTANO:
		return false
	for piano in cam.get_frustum():
		if piano.distance_to(p) > r:
			return true
	return false


func _metti_barchetta(o: OrdineSala) -> void:
	var sotto := PhysicsRayQueryParameters3D.create(_dove_versavi + Vector3.UP * 0.8, _dove_versavi + Vector3.DOWN * 0.6, Layers.WORLD)
	var t := get_world_3d().direct_space_state.intersect_ray(sotto)
	if t.is_empty():
		return
	barchetta = MeshInstance3D.new()
	barchetta.name = "BarchettaDoveEri"
	barchetta.mesh = BARCHETTA.barchetta(0.27)
	barchetta.material_override = BARCHETTA._carta(Color(0.74, 0.73, 0.68))
	add_child(barchetta)
	# la prua verso l'acquario: come te
	var verso := get_node(enigma).get_node(^"AcquarioMisto") as Node3D
	var a := Vector3(verso.global_position.x, t["position"].y, verso.global_position.z)
	barchetta.global_position = t["position"]
	if a.distance_to(t["position"]) > 0.3:
		barchetta.look_at(a, Vector3.UP)
