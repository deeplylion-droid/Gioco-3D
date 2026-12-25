class_name RegiaBambini
extends Node3D
## Quello che i bambini fanno quando non li guardi (visione «bambini e squalo», 9): i pezzi pronti. Quando e dove lo decide il regista
## (Regista, eventi.json): qui c'è solo come succede. Regole: non compaiono, erano già lì; spariscono nel buio di un neon che
## salta o dietro un angolo, mai sotto gli occhi; mai due presenze entro [constant PAUSA] secondi ([method puo]).
##
##   if RegiaBambini.puo(): RegiaBambini.doccia(self, posto, [neon])      il cubo sotto la doccia, girato verso il muro
##   RegiaBambini.tubi(dove)                                            spari a un tubo: qualcuno batte tre volte, dall'altra parte

signal visto
signal andato

const CUBO := "res://scenes/creature/bambino_cubo.tscn"
const PAUSA := 180.0
const TUBI_MASSIMO := 3

static var attiva := true
## Il bagnino in coda per il fiume lo si è già passato (BagninoInFila): una volta a partita.
static var bagnino_passato := false
static var _ultima := -1.0e12
static var _tubi := 0

var bambino: Bambino
var _neon: Array = []
var _t_visto := 0.0
var _finito := false


static func azzera() -> void:
	_ultima = -INF
	_tubi = 0
	bagnino_passato = false


static func _ora() -> float:
	return Time.get_ticks_msec() / 1000.0


## Può esserci una presenza adesso: sono passati tre minuti dall'ultima. [param ora] solo per i test.
static func puo(ora := -1.0) -> bool:
	return attiva and (ora if ora >= 0.0 else _ora()) - _ultima >= PAUSA


## Segna una presenza (anche quelle fatte altrove: il corridoio del fiume, gli acquari).
static func segna(ora := -1.0) -> void:
	_ultima = ora if ora >= 0.0 else _ora()


## Il cubo piccolo sotto l'ultima doccia, girato verso il muro (il +Z di [param posto]), con l'acqua che gli rimbalza addosso. Va messo
## prima che si possa vedere. Quando lo si è visto per 0,9 s il neon salta per 0,3 s, e non c'è più. [param neon]: le luci che
## saltano. Null se è troppo presto.
static func doccia(genitore: Node, posto: Transform3D, neon: Array = []) -> RegiaBambini:
	if not puo():
		return null
	segna()
	var r := RegiaBambini.new()
	r.name = "BambinoDoccia"
	r._neon = neon
	genitore.add_child(r)
	r.global_transform = posto
	var b := (load(CUBO) as PackedScene).instantiate() as Bambino
	b.modalita = Bambino.Modalita.OSSERVA
	b.reazione = Bambino.Reazione.NESSUNA
	b.distanza_fuga = 0.0
	b.gira_il_corpo = false
	b.segue_con_la_testa = false
	b.inclina_ogni = 0.0
	b.fermo_vivo = true
	r.add_child(b)
	r.bambino = b
	var f := b.get_node_or_null(^"Firma") as FirmaLuce
	if f:
		f.imposta(&"bagnato", 1.0)
		f.accesa = 0.35
	r._schizzi()
	return r


## L'acqua che rimbalza sulla testa quadrata e sulle spalle: una corona di gocce corte.
func _schizzi() -> void:
	var p := GPUParticles3D.new()
	p.name = "Schizzi"
	p.amount = 90
	p.lifetime = 0.38
	p.position = Vector3(0, 1.20, 0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.17, 0.01, 0.17)
	m.direction = Vector3.UP
	m.spread = 62.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 1.3
	m.gravity = Vector3(0, -9.0, 0)
	m.scale_min = 0.5
	m.scale_max = 1.2
	p.process_material = m
	var g := SphereMesh.new()
	g.radius = 0.003
	g.height = 0.010
	g.radial_segments = 6
	g.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.86, 0.9, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	g.material = mat
	p.draw_pass_1 = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


func _process(delta: float) -> void:
	if _finito or bambino == null:
		return
	if Vista.guarda(bambino.punto_testa(), 20.0, 25.0, bambino):
		if _t_visto == 0.0:
			visto.emit()
		_t_visto += delta
	# (senza un neon che salti se ne va solo quando non lo guardi più: mai sotto gli occhi)
	if _t_visto >= 0.9 and (_ha_neon() or not Vista.guarda(bambino.punto_testa(), 60.0, 40.0)):
		_via()


func _ha_neon() -> bool:
	return _neon.any(func(l: Variant) -> bool: return is_instance_valid(l) and (l as Node3D).is_visible_in_tree())


func _via() -> void:
	_finito = true
	var spenti: Array = []
	for l in _neon:
		if is_instance_valid(l) and (l as Node3D).visible:
			(l as Node3D).visible = false
			spenti.append(l)
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", &"neon_clic", global_position + Vector3.UP * 2.0)
	await get_tree().create_timer(0.15, false).timeout
	bambino.visible = false
	var sch := get_node_or_null(^"Schizzi") as GPUParticles3D
	if sch:
		sch.emitting = false
	if a:
		a.call(&"suona", &"acqua_testa", global_position)
	await get_tree().create_timer(0.15, false).timeout
	for l in spenti:
		if is_instance_valid(l):
			(l as Node3D).visible = true
	andato.emit()
	queue_free.call_deferred()


## Hai battuto (sparato) su un tubo: un secondo dopo, da [param dove], tre colpi. Al massimo tre volte a partita. Vero se risponde.
static func tubi(dove: Vector3) -> bool:
	if not attiva or _tubi >= TUBI_MASSIMO:
		return false
	_tubi += 1
	var albero := Engine.get_main_loop() as SceneTree
	var a := albero.root.get_node_or_null(^"/root/Audio")
	for i in 3:
		albero.create_timer(1.0 + 0.42 * i, false).timeout.connect(func():
			if a:
				a.call(&"suona", &"tubo_colpo", dove, -3.0, 1.0 - 0.03 * i))
	return true
