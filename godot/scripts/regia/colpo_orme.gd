class_name ColpoOrme
extends Colpo
## Colpo 1, «Le orme dentro le tue». Esci dalla vasca lava-piedi e lasci impronte bagnate. Il tornello è chiuso: ti volti a
## cercare il pulsante. Dentro ognuna delle tue orme ce n'è una più piccola, ancora lucida, e le ultime due sono dietro i tuoi
## talloni, pari: si è fermato quando ti sei fermato tu. Nessun suono. Da lì alla saracinesca continua: ogni volta che non
## guardi, nelle orme nuove c'è anche la sua. Entrato nella sala, basta.
## Le tue impronte ci sono sempre, anche a colpo spento: uscire dall'acqua bagna.

const SCARPA := ["res://assets/regia/impronta_scarpa_sx.png", "res://assets/regia/impronta_scarpa_dx.png"]
const PIEDE := ["res://assets/storia_disegni/impronta_sx.png", "res://assets/storia_disegni/impronta_dx.png"]
const PIEDE_ORM := ["res://assets/storia_disegni/impronta_sx_orm.png", "res://assets/storia_disegni/impronta_dx_orm.png"]
## Bagnato: lucido dappertutto.
const BAGNATA_ORM := "res://assets/regia/impronta_bagnata_orm.png"
const RISERVA := 24
const ASCIUGA := 45.0

## La vasca (nel mondo): chi ne esce ha le scarpe bagnate. E dove ci si ferma davanti al tornello.
@export var vasca := AABB(Vector3(-1.3, -0.6, 26.2), Vector3(2.8, 1.6, 2.6))
@export var fermata := AABB(Vector3(-1.4, -0.3, 24.6), Vector3(3.0, 2.2, 1.7))
## Oltre questa z (la saracinesca) non ti segue più.
@export var fin_qui := 20.6

var _mie: Array[Decal] = []
var _sue: Array[Decal] = []
var _eta := PackedFloat32Array()
var _prossima := 0
var _bagnate := 0.0
var _lato := false
var _fermo := 0.0
var _seguite: Array[int] = []       # le mie impronte di questa uscita, in ordine
var _pari: Array[Decal] = []
var _pari_dove := Vector3.INF
var _giro := 0.0


func prepara() -> void:
	for i in RISERVA:
		var a := _decal(SCARPA[i % 2], BAGNATA_ORM, Vector3(0.125, 0.10, 0.305), Color(0.022, 0.026, 0.03, 0.0))
		a.name = "Mia%d" % i
		_mie.append(a)
		_eta.append(-1.0)
		var b := _decal(PIEDE[i % 2], PIEDE_ORM[i % 2], Vector3(0.085, 0.10, 0.19), Color(0.006, 0.008, 0.011, 0.96))
		b.name = "Sua%d" % i
		_sue.append(b)
	for i in 2:
		var b := _decal(PIEDE[i], PIEDE_ORM[i], Vector3(0.085, 0.10, 0.19), Color(0.006, 0.008, 0.011, 0.96))
		b.name = "Pari%d" % i
		_pari.append(b)
	await get_tree().process_frame
	var g := giocatore()
	if g and not g.footstep.is_connected(_passo):
		g.footstep.connect(_passo)


func _decal(tex: String, orm: String, misura: Vector3, colore: Color) -> Decal:
	var d := Decal.new()
	d.texture_albedo = load(tex)
	if orm != "":
		d.texture_orm = load(orm)
	d.size = misura
	d.modulate = colore
	d.cull_mask = 0xfffff & ~2
	d.visible = false
	d.top_level = true
	add_child(d)
	return d


func _passo(_superficie: StringName, _bagnato: bool, _forza: float) -> void:
	var g := giocatore()
	if g == null:
		return
	if vasca.has_point(g.global_position) or g.is_in_water(0.02):
		_bagnate = 1.0
		_seguite.clear()
		return
	if _bagnate <= 0.05:
		return
	var v := Vector3(g.velocity.x, 0.0, g.velocity.z)
	if v.length() < 0.3:
		return
	var i := _prossima
	_prossima = (_prossima + 1) % RISERVA
	_sue[i].visible = false
	var d := _mie[i]
	_lato = not _lato
	var dir := v.normalized()
	d.texture_albedo = load(SCARPA[0 if _lato else 1])
	d.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP),
			_a_terra(g.global_position + dir.cross(Vector3.UP) * (-0.105 if _lato else 0.105) + dir * 0.08))
	d.set_meta(&"sinistra", _lato)
	d.modulate.a = 0.72 * _bagnate
	d.visible = true
	_eta[i] = 0.0
	_seguite.append(i)
	_bagnate *= 0.94


func _a_terra(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN * 0.6, Layers.WORLD)
	var g := giocatore()
	if g:
		q.exclude = [g.get_rid()]
	var u := get_world_3d().direct_space_state.intersect_ray(q)
	return u.position if not u.is_empty() else p


func _process(delta: float) -> void:
	for i in _mie.size():
		if _eta[i] < 0.0:
			continue
		_eta[i] += delta
		var k := 1.0 - smoothstep(ASCIUGA * 0.35, ASCIUGA, _eta[i])
		_mie[i].modulate.a = minf(_mie[i].modulate.a, 0.72 * k)
		_sue[i].modulate.a = 0.96 * k
		if k <= 0.0:
			_eta[i] = -1.0
			_mie[i].visible = false
			_sue[i].visible = false
	var g := giocatore()
	if g == null or not acceso:
		return
	if in_corso:
		_giro += delta
		if _giro > 0.25:
			_giro = 0.0
			_segue(g)
		return
	if fatto():
		return
	if _seguite.size() == 1:
		annuncia()
	if fermata.has_point(g.global_position) and Vector2(g.velocity.x, g.velocity.z).length() < 0.25:
		_fermo += delta
		# (fermo davanti al tornello, con le impronte alle spalle)
		if _fermo > 0.7 and pronta():
			tenta()
	else:
		_fermo = 0.0


func pronta() -> bool:
	var g := giocatore()
	if g == null or _seguite.size() < 2:
		return false
	return not Vista.vede_scatola(_ingombro(g), null, 14.0, false)


## Lo spazio di tutte le impronte, comprese le due che si aggiungono dietro i talloni.
func _ingombro(g: Player) -> AABB:
	var b := AABB(_talloni(g), Vector3.ZERO).grow(0.12)
	for i in _seguite:
		b = b.merge(AABB(_mie[i].global_position, Vector3.ZERO).grow(0.2))
	return b


func _talloni(g: Player) -> Vector3:
	var dietro := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
	return g.global_position + dietro * 0.62


func parte() -> void:
	for i in _seguite:
		_la_sua(i)
	_dietro(giocatore())
	# quattro secondi, e smette anche l'ultima goccia
	await aspetta(4.0)
	Audio.silenzio(3.5)


## Una piccola dentro la mia orma [param i].
func _la_sua(i: int) -> void:
	var m := _mie[i]
	var s := _sue[i]
	var k := 0 if bool(m.get_meta(&"sinistra", false)) else 1
	s.texture_albedo = load(PIEDE[k])
	s.texture_orm = load(PIEDE_ORM[k])
	s.global_transform = m.global_transform.rotated_local(Vector3.UP, Regista.caso(&"orma%d" % i).randf_range(-0.12, 0.12))
	s.visible = true


## Le due pari, dietro i talloni.
func _dietro(g: Player) -> void:
	var dietro := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
	var lato := dietro.cross(Vector3.UP)
	for k in 2:
		_pari[k].global_transform = Transform3D(Basis.looking_at(-dietro, Vector3.UP), _a_terra(_talloni(g) + lato * (0.062 if k == 0 else -0.062)))
		_pari[k].visible = true
	_pari_dove = g.global_position


func _segue(g: Player) -> void:
	if g.global_position.z < fin_qui or g.global_position.z > vasca.end.z + 4.0:
		if not Vista.vede_scatola(AABB(_pari_dove, Vector3.ZERO).grow(0.9), null, 8.0, false):
			for d in _pari:
				d.visible = false
			fine()
		return
	for i in _mie.size():
		if _eta[i] > 0.8 and not _sue[i].visible and not Vista.vede_scatola(AABB(_mie[i].global_position, Vector3.ZERO).grow(0.2), null, 10.0, false):
			_la_sua(i)
	var fermo := Vector2(g.velocity.x, g.velocity.z).length() < 0.25
	_fermo = _fermo + 0.25 if fermo else 0.0
	if _fermo >= 1.0 and _pari_dove.distance_to(g.global_position) > 0.6 \
			and not Vista.vede_scatola(AABB(_pari_dove, Vector3.ZERO).grow(0.9), null, 8.0, false) \
			and not Vista.vede_scatola(AABB(_talloni(g), Vector3.ZERO).grow(0.2), null, 12.0, false):
		_dietro(g)


func pulisci() -> void:
	for d in _sue + _pari:
		d.visible = false


func scena_di_prova(g: Player) -> void:
	# esce dalla vasca e va al tornello
	_bagnate = 1.0
	_seguite.clear()
	g.set_look(0.0, 0.0)
	for k in 4:
		g.teleport(Vector3(0.1 + 0.05 * k, 0.05, 26.18 - k * 0.27), 0.0)
		g.velocity = Vector3(0, 0, -1.5)
		_passo(&"", true, 1.0)
	g.velocity = Vector3.ZERO
