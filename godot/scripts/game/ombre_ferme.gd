class_name OmbreFerme
extends Node3D
## Le ombre costavano il triplo della vista (4,5 milioni di triangoli a fotogramma contro 1,5, dalla soglia della sala). Una luce
## ferma rifà la sua ombra solo se dentro qualcosa si muove, e qualcosa si muoveva sempre. Qui:
## - chi si anima solo nel vertice (la carta che respira) fa ombra con una copia ferma, che non fa rifare niente;
## - le particelle non fanno ombra;
## - chi si muove sempre (la medusa, le tende delle docce, i giocattoli a mollo) fa ombra solo da vicino;
## - le lampade importate dai GLB senza raggio (4.096 m) hanno un raggio vero;
## - la luna e il lampo, che si rifanno per forza ogni volta, disegnano solo il guscio della sala, le cose grandi e quelle che
##   stanno sotto la cupola; al posto delle stanze, che sono tutte a nord e al coperto, c'è un tetto solo.
## Chi nasce dopo (lei, i bambini, la flotta) fa ombra alla luna come prima. Indietro: OmbreFerme.attive = false.

const STRATO_LUNA := 1 << 5
## Dove finisce la sala verso nord: oltre ci sono le stanze.
const NORD := 20.4
const TETTO := AABB(Vector3(-80.0, 9.0, 20.6), Vector3(140.0, 0.2, 120.0))
## Sotto la cupola: da qui a qui (m, in pianta) anche le cose piccole fanno ombra alla luna.
const SOTTO_LA_CUPOLA := Rect2(-9.0, -14.0, 18.0, 33.0)
const GRANDE := 2.2
const MINIMA := 0.25
## Chi si muove sempre, e da quanto lontano (m) la sua ombra non si vede più.
const VIVI := {^"Vasca/Medusa": 6.5, ^"Interni/Ambienti/Spogliatoi:tenda_doccia_*": 6.0, ^"Interni/Ambienti/Cabine:porta_*": 6.0, ^"Piscina/EnigmaGiocattoli/Giocattoli": 10.0}

static var attive := true
## Dopo quanto comincia (s): il primo disegno ha già preparato le pipeline delle ombre di chi poi si spegne da lontano.
static var attesa := 2.5

var _vivi: Array = []     # [centro nodo, raggio, mesh, accesa]
var _prossimo := 0.0
var _pronto := false
static var _shader := {}


func _ready() -> void:
	if not attive:
		return
	get_tree().create_timer(attesa).timeout.connect(_prepara)


func _prepara() -> void:
	var sala := owner if owner else get_parent()
	if sala == null or not is_inside_tree():
		return
	ferma(sala)
	for via: NodePath in VIVI:
		var testo := String(via)
		var n := sala.get_node_or_null(NodePath(testo.get_slice(":", 0)))
		if n == null:
			continue
		if testo.contains(":"):
			for m in n.find_children(testo.get_slice(":", 1), "MeshInstance3D", true, false):
				_vivi.append([m, VIVI[via], [m] as Array, true])
		else:
			var mm := n.find_children("*", "GeometryInstance3D", true, false).filter(func(x): return x.cast_shadow == SHADOW_ON)
			_vivi.append([n, VIVI[via], mm, true])
	_luna(sala)
	# le lampade importate senza raggio arrivano a 4 chilometri: in vista sempre, e accoppiate con tutto il gioco
	for x in sala.find_children("*", "Light3D", true, false):
		var l := x as Light3D
		if not (l is DirectionalLight3D) and l.get_param(Light3D.PARAM_RANGE) > 100.0:
			l.set_param(Light3D.PARAM_RANGE, 20.0 if l.shadow_enabled else 40.0)
	_pronto = true


const SHADOW_ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const SHADOW_OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if not _pronto:
		return
	_prossimo -= delta
	if _prossimo > 0.0:
		return
	_prossimo = 0.3
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for v in _vivi:
		if not is_instance_valid(v[0]):
			continue
		var d := (v[0] as Node3D).global_position.distance_to(cam.global_position)
		var su: bool = d < float(v[1]) + (1.5 if v[3] else 0.0)
		if su == v[3]:
			continue
		v[3] = su
		for m in v[2]:
			if is_instance_valid(m):
				(m as GeometryInstance3D).cast_shadow = SHADOW_ON if su else SHADOW_OFF


## Particelle senza ombra e copie ferme per chi si anima nel vertice, sotto [param radice]. Torna quanti ne ha sistemati.
static func ferma(radice: Node) -> int:
	var n := 0
	for x in radice.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D
		if g.cast_shadow != SHADOW_ON and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED:
			continue
		if g is GPUParticles3D or g is CPUParticles3D:
			g.cast_shadow = SHADOW_OFF
			n += 1
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).skin == null and _si_anima(g as MeshInstance3D):
			_copia_ferma(g as MeshInstance3D)
			n += 1
	return n


static func _copia_ferma(m: MeshInstance3D) -> void:
	var c := MeshInstance3D.new()
	c.name = "OmbraFerma"
	c.mesh = m.mesh
	c.layers = m.layers   # strati: fuori scena
	c.lod_bias = m.lod_bias
	c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var piatto := StandardMaterial3D.new()
	piatto.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	piatto.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in m.mesh.get_surface_count():
		var suo := m.get_active_material(i)
		c.set_surface_override_material(i, suo if suo is BaseMaterial3D else piatto)
	m.cast_shadow = SHADOW_OFF
	m.add_child(c)


static func _si_anima(m: MeshInstance3D) -> bool:
	for i in m.mesh.get_surface_count():
		var sm := m.get_active_material(i) as ShaderMaterial
		if sm == null or sm.shader == null:
			continue
		if not _shader.has(sm.shader):
			var c := sm.shader.code
			var da := c.find("void vertex")
			var a := c.find("void fragment")
			_shader[sm.shader] = da >= 0 and c.substr(da, (a - da) if a > da else -1).contains("TIME")
		if _shader[sm.shader]:
			return true
	return false


# --- la luna ---

func _luna(sala: Node) -> void:
	for x in sala.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D
		if g.cast_shadow != SHADOW_OFF and _serve_alla_luna(g):
			Strati.metti(g, g.layers | STRATO_LUNA)
	var t := MeshInstance3D.new()
	t.name = "TettoDelleStanze"
	var b := BoxMesh.new()
	b.size = TETTO.size
	t.mesh = b
	t.layers = STRATO_LUNA   # strati: fuori scena
	t.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(t)
	t.global_position = TETTO.get_center()
	get_tree().node_added.connect(_nato)
	for x in sala.find_children("*", "DirectionalLight3D", true, false):
		var l := x as DirectionalLight3D
		l.shadow_caster_mask = STRATO_LUNA
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		l.directional_shadow_max_distance = 50.0
		l.directional_shadow_split_1 = 0.3


static func _serve_alla_luna(g: GeometryInstance3D) -> bool:
	var b := g.global_transform * g.get_aabb()
	if b.position.z > NORD:
		return false
	# (sotto il pavimento della sala la luna arriva solo nella piscina e nelle vasche)
	if b.end.y < -3.2:
		return false
	var lungo := b.get_longest_axis_size()
	if lungo >= GRANDE:
		return true
	return lungo >= MINIMA and SOTTO_LA_CUPOLA.intersects(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))


func _nato(n: Node) -> void:
	if n is GeometryInstance3D:
		_nato_dopo.call_deferred(n)


func _nato_dopo(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_inside_tree() and (n as GeometryInstance3D).cast_shadow != SHADOW_OFF \
			and (n as GeometryInstance3D).layers & 1 and _serve_alla_luna(n as GeometryInstance3D):
		Strati.metti(n as GeometryInstance3D, (n as GeometryInstance3D).layers | STRATO_LUNA)
