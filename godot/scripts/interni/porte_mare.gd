class_name PorteMare
extends Node3D
## Le porte seguono il mare. Una no. (docs/visione/reparti/interni.md, intervento 4)
## Le sei porte del corridoio delle cabine si aprono di un palmo dal lato verso cui la nave pende e si richiudono quando torna,
## una dopo l'altra. La porta col cavalluccio (est, y 7,4) dal secondo respiro, col giocatore vicino, va contro il segno: si
## apre mentre le altre si chiudono, con la luce accesa dietro, e tutte le altre si fermano. Chi corre e la supera se la
## sente aprire alle spalle.

signal storta_aperta
signal clac(porta: Node3D)

const APERTURA := 25.0
const RITARDO := 0.12
const STORTA := 40.0
const SPALANCATA := 86.0
## Quanto restano ferme le altre quando la storta si apre (s).
const FERME := 6.0

class Porta:
	var nodo: Node3D
	var riposo: Transform3D
	var verso := 1.0          # il segno che la apre verso la cabina
	var est := false
	var storta := false
	var ordine := 0
	var centro := Vector3.ZERO   # il centro del vano, nello spazio degli ambienti
	var corpo: CollisionObject3D
	var angolo := 0.0         # gradi, adesso
	var chiusa := true
	var ombra: MeshInstance3D    # chi fa ombra al suo posto (_ombra_ferma)

var porte: Array[Porta] = []
var respiri := 0
## La storta: 0 come le altre, 1 aperta di traverso, 2 spalancata dal giocatore.
var stato := 0
var _storia: PackedFloat32Array = []     # il rollio degli ultimi secondi, un campione per tick
var _segno := 0
var _ferme := 0.0
var _oltre := false
var _usa: Interactable


func prepara(radice: Node3D) -> void:
	var tutte := radice.find_children("porta_cabina_*", "MeshInstance3D", true, false)
	tutte.append_array(radice.find_children("porta_storta", "MeshInstance3D", true, false))
	for n in tutte:
		var p := Porta.new()
		p.nodo = n as Node3D
		p.riposo = p.nodo.transform
		p.storta = String(n.name) == "porta_storta"
		p.est = p.storta or String(n.name).begins_with("porta_cabina_E")
		var bb := (n as MeshInstance3D).get_aabb()
		# dal cardine al bordo libero: aprendosi deve andare verso la cabina (est: +x, ovest: -x)
		var braccio := p.riposo.basis * bb.get_center()
		p.verso = signf(Vector3.UP.cross(braccio).x) * (1.0 if p.est else -1.0)
		p.centro = p.riposo * bb.get_center()
		p.corpo = _corpo(p.nodo, bb)
		p.ombra = _ombra_ferma(n as MeshInstance3D)
		porte.append(p)
	porte.sort_custom(func(a: Porta, b: Porta) -> bool: return a.nodo.position.z > b.nodo.position.z)
	for i in porte.size():
		porte[i].ordine = i
		if porte[i].storta:
			_maniglia(porte[i])
	add_to_group(&"persist")


## Un'anta che segue il mare non sta mai ferma, e la sua ombra farebbe rifare a ogni fotogramma quella di tutte le lampade vicine: al posto
## suo fa ombra una copia che resta chiusa.
func _ombra_ferma(m: MeshInstance3D) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.name = String(m.name) + "_ombra"
	c.mesh = m.mesh
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.get_parent().add_child(c)
	c.transform = m.transform
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c


## La storta, quando si è aperta, resta ferma: da lì in poi l'ombra è la sua, e dal vano passa la luce della cabina.
func _ombra_sua(p: Porta) -> void:
	if p and p.ombra:
		p.ombra.queue_free()
		p.ombra = null
		(p.nodo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _corpo(n: Node3D, bb: AABB) -> CollisionObject3D:
	var c := AnimatableBody3D.new()
	c.name = "Corpo"
	c.collision_layer = Layers.WORLD
	c.collision_mask = 0
	c.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = bb.size
	cs.shape = b
	cs.position = bb.get_center()
	c.add_child(cs)
	n.add_child(c)
	return c


func _maniglia(p: Porta) -> void:
	_usa = Interactable.new()
	_usa.name = "ApriStorta"
	_usa.add_to_group(Interactor.LARGHE)
	_usa.prompt = "Apri"
	_usa.enabled = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.5, 2.0, 0.9)
	cs.shape = b
	_usa.add_child(cs)
	add_child(_usa)
	_usa.global_position = p.nodo.get_parent_node_3d().to_global(p.riposo * (p.nodo as MeshInstance3D).get_aabb().get_center())
	_usa.interacted.connect(func(_by: Node) -> void: spalanca())


func porta_storta() -> Porta:
	for p in porte:
		if p.storta:
			return p
	return null


## Il giocatore la spinge: si apre del tutto e resta così.
func spalanca() -> void:
	if stato == 2:
		return
	stato = 2
	if _usa:
		_usa.enabled = false
	_libera_vano()
	_ombra_sua(porta_storta())
	_suona(porta_storta(), &"porta_aperta", -10.0, 1.15)


## Spalancata contro il muro della cabina l'anta non deve stringere il vano (75 cm): lì non ferma più nessuno.
func _libera_vano() -> void:
	var p := porta_storta()
	if p and p.corpo:
		p.corpo.collision_layer = 0


func _physics_process(delta: float) -> void:
	passo(delta, RollioInterni.angolo(), GameState.player)


## Un passo del meccanismo (separato per il test: [param g] è il rollio in gradi).
func passo(delta: float, g: float, giocatore: Node3D) -> void:
	_storia.insert(0, g)
	var massimo := int(ceil(RITARDO * porte.size() / maxf(delta, 0.001))) + 2
	if _storia.size() > massimo:
		_storia.resize(massimo)
	# un respiro: la nave passa da un lato all'altro e torna
	var segno := _segno
	if g > 0.6:
		segno = 1
	elif g < -0.6:
		segno = -1
	if segno != _segno:
		if segno == 1:
			respiri += 1
		_segno = segno
	if stato == 0:
		_guarda_storta(g, giocatore)
	_ferme = maxf(0.0, _ferme - delta)
	for p in porte:
		var gr: float = _storia[mini(int(p.ordine * RITARDO / maxf(delta, 0.001)), _storia.size() - 1)]
		var mira := clampf((gr if p.est else -gr) / 2.6, 0.0, 1.0) * APERTURA
		if p.storta and stato == 1:
			mira = STORTA
		elif p.storta and stato == 2:
			mira = SPALANCATA
		elif _ferme > 0.0:
			continue                      # tutte ferme, a metà di quello che facevano
		var svelta := 60.0 if p.storta and stato > 0 else 34.0
		p.angolo = move_toward(p.angolo, mira, svelta * delta)
		p.nodo.transform = p.riposo * Transform3D(Basis(Vector3.UP, deg_to_rad(p.angolo * p.verso)), Vector3.ZERO)
		var ora := p.angolo < 0.3
		if ora and not p.chiusa:
			clac.emit(p.nodo)
			_suona(p, &"porta_chiusa", -17.0, 1.45 + 0.05 * p.ordine)
		p.chiusa = ora


func _guarda_storta(g: float, giocatore: Node3D) -> void:
	if giocatore == null or respiri < 2:
		return
	var p := porta_storta()
	if p == null:
		return
	var q := p.nodo.get_parent_node_3d().to_local(giocatore.global_position)
	# solo chi è nel corridoio delle cabine
	if q.x > -0.2 or q.x < -1.75:
		return
	var avanti := p.centro.z - q.z       # quanto l'ha superata (verso nord, -z)
	var d := absf(avanti)
	if avanti > 1.5:
		_oltre = true
	# contro il segno: la nave pende a ovest, le porte di est sono chiuse o si chiudono
	var contro := g < -0.8
	if (contro and d > 1.5 and d < 5.0) or (_oltre and avanti > 1.5):
		stato = 1
		_ferme = FERME
		_ombra_sua(p)
		if _usa:
			_usa.enabled = true
		storta_aperta.emit()
		_suona(p, &"nave_scricchiolio", -8.0, 1.5)


func _suona(p: Porta, nome: StringName, db: float, tono: float) -> void:
	if p and is_inside_tree():
		Audio.suona(nome, p.nodo.global_position, db, tono)


func save_state() -> Dictionary:
	return {"stato": stato, "respiri": respiri}


func load_state(d: Dictionary) -> void:
	stato = int(d.get("stato", 0))
	respiri = int(d.get("respiri", 0))
	if _usa:
		_usa.enabled = stato == 1
	var p := porta_storta()
	if p and stato > 0:
		_ombra_sua(p)
		p.angolo = STORTA if stato == 1 else SPALANCATA
		if stato == 2:
			_libera_vano()
