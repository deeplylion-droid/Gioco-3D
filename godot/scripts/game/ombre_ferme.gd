class_name OmbreFerme
extends Node3D
## Le ombre costavano il triplo della vista (4,5 milioni di triangoli a fotogramma contro 1,5, dalla soglia della sala). Una luce
## ferma rifà la sua ombra solo se dentro qualcosa si muove, e qualcosa si muoveva sempre. Qui:
## - chi si anima solo nel vertice (la carta che respira) fa ombra con una copia ferma, che non fa rifare niente;
## - le particelle non fanno ombra;
## - chi si muove sempre (le tende delle docce, i giocattoli a mollo) fa ombra solo da vicino; la medusa ci pensa da sé (MedusaStatue);
## - le lampade importate dai GLB senza raggio (4.096 m) hanno un raggio vero;
## - la luna e il lampo, che si rifanno per forza ogni volta, disegnano solo il guscio della sala, le cose grandi e quelle che
##   stanno sotto la cupola; al posto delle stanze, che sono tutte a nord e al coperto, c'è un tetto solo.
## Chi nasce dopo (lei, i bambini, la flotta) fa ombra alla luna come prima. Indietro: OmbreFerme.attive = false.

const STRATO_LUNA := 1 << 5
## Le cose grandi fuori dalla colonna di luce della cupola: fanno ombra solo al lampo, che arriva da dove vuole.
const STRATO_LAMPO := 1 << 6
## Dove finisce la sala verso nord: oltre ci sono le stanze.
const NORD := 20.4
const TETTO := AABB(Vector3(-80.0, 9.0, 20.6), Vector3(140.0, 0.2, 120.0))
## L'apertura della cupola: centro (con la quota) e raggio con un margine. Da qui scende la colonna di luce della luna.
const APERTURA := Vector3(0.0, 13.0, -5.0)
const APERTURA_RAGGIO := 15.0
## La direzione della luna (Campana.direzione).
const DIREZIONE := Vector3(0.12, -1.0, 0.80)
## Il guscio della sala: ferma la luna dappertutto, anche fuori dalla colonna.
const GUSCIO: Array[String] = ["Sala/Architettura", "Sala/Cupola", "Sala/Piscina", "Sala/TorreScivoli"]
## Le lampade delle stanze si spengono da lontano (m), ombra e luce insieme: dalla sala non si vedono, e il motore, che dietro i muri
## scarta gli oggetti ma non le luci, rifaceva lo stesso le ombre di tutte. [da dove, a dove, inizio]
const STANZE := [
	[Vector3(-14.0, -2.6, 20.4), Vector3(17.0, 4.0, 47.0), 26.0],      # interni
	[Vector3(-6.0, -13.0, -3.0), Vector3(10.0, -2.0, 50.0), 30.0],     # tecnici
	[Vector3(-90.0, -14.0, 28.0), Vector3(-12.0, 12.0, 130.0), 36.0],  # la risalita
]
const SPEGNIMENTO := 6.0
const GRANDE := 2.2
const MINIMA := 0.25
## Chi si muove sempre, e da quanto lontano (m) la sua ombra non si vede più.
const VIVI := {^"Interni/Ambienti/Spogliatoi:tenda_doccia_*": 6.0, ^"Interni/Ambienti/Cabine:porta_*": 6.0, ^"Piscina/EnigmaGiocattoli/Giocattoli": 10.0}

static var attive := true
## Dopo quanto comincia (s): il primo disegno ha già preparato le pipeline delle ombre di chi poi si spegne da lontano.
static var attesa := 2.5

var _vivi: Array = []     # [centro nodo, raggio, mesh, accesa]
var _prossimo := 0.0
var _pronto := false
static var _shader := {}
static var _unite := {}      # percorso della mesh -> la sua copia unita


func _ready() -> void:
	if not attive:
		return
	# (dalla schermata di caricamento: a schermo nero, un pezzo per volta; se no fra un po', tutto insieme)
	if CodaSala.attiva:
		CodaSala.dopo(self, _prepara)
	else:
		get_tree().create_timer(attesa).timeout.connect(_prepara)


func _prepara() -> void:
	var sala := owner if owner else get_parent()
	if sala == null or not is_inside_tree():
		return
	for pezzo: Callable in [ferma.bind(sala), _guarda_i_vivi.bind(sala), _luna.bind(sala), _lampade.bind(sala)]:
		CodaSala.fai(self, pezzo)


func _guarda_i_vivi(sala: Node) -> void:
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


func _lampade(sala: Node) -> void:
	# le lampade importate senza raggio arrivano a 4 chilometri: in vista sempre, e accoppiate con tutto il gioco
	for x in sala.find_children("*", "Light3D", true, false):
		var l := x as Light3D
		if not (l is DirectionalLight3D) and l.get_param(Light3D.PARAM_RANGE) > 100.0:
			l.set_param(Light3D.PARAM_RANGE, 20.0 if l.shadow_enabled else 40.0)
		_da_lontano(l)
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
			CodaSala.fai(g, _copia_ferma.bind(g as MeshInstance3D))
			n += 1
	return n


static func _copia_ferma(m: MeshInstance3D) -> void:
	var c := MeshInstance3D.new()
	c.name = "OmbraFerma"
	# (fatta una volta per ogni mesh dei file: ripartendo è la stessa)
	var via := m.mesh.resource_path
	if via != "" and _unite.has(via):
		c.mesh = _unite[via]
	else:
		c.mesh = _unita(m.mesh)
		if via != "":
			_unite[via] = c.mesh
	c.layers = m.layers   # strati: fuori scena
	c.lod_bias = m.lod_bias
	c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var piatto := StandardMaterial3D.new()
	piatto.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	piatto.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material_override = piatto
	m.cast_shadow = SHADOW_OFF
	m.add_child(c)


## Tutte le superfici in una, solo coi punti: un disegno invece di sei o nove.
static func _unita(m: Mesh) -> Mesh:
	var punti := PackedVector3Array()
	var indici := PackedInt32Array()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var base := punti.size()
		punti.append_array(v)
		if base == 0:
			indici.append_array(ii)
			continue
		var da := indici.size()
		indici.resize(da + ii.size())
		for k in ii.size():
			indici[da + k] = base + ii[k]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = punti
	arr[Mesh.ARRAY_INDEX] = indici
	var u := ArrayMesh.new()
	u.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return u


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
		_iscrivi(x as GeometryInstance3D, String(sala.get_path_to(x)))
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
		l.shadow_caster_mask = STRATO_LUNA if l.name == &"luce_luna" else (STRATO_LUNA | STRATO_LAMPO)
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		l.directional_shadow_max_distance = 50.0
		l.directional_shadow_split_1 = 0.3


func _iscrivi(g: GeometryInstance3D, via: String) -> void:
	# (chi non sta sullo strato 1 è escluso apposta da qualche lampada o camera, «tutti tranne»: uno strato in più ce lo rimetterebbe)
	if g.cast_shadow == SHADOW_OFF or not (g.layers & 1):
		return
	var b := g.global_transform * g.get_aabb()
	# (a nord ci sono le stanze, sotto il pavimento i tecnici: ci pensano il tetto e il pavimento)
	if b.position.z > NORD or b.end.y < -3.2:
		return
	var lungo := b.get_longest_axis_size()
	if GUSCIO.any(func(p: String) -> bool: return via.begins_with(p)) or lungo >= MINIMA and _nella_colonna(b):
		Strati.metti(g, g.layers | STRATO_LUNA)
	elif lungo >= GRANDE:
		Strati.metti(g, g.layers | STRATO_LAMPO)


## Vero se la luce che entra dalla cupola può toccare [param b] (la luna di Campana, sempre la stessa direzione).
static func _nella_colonna(b: AABB) -> bool:
	for y: float in [b.position.y, b.end.y]:
		var giu := maxf(APERTURA.y - y, 0.0) / -DIREZIONE.y
		var c := Vector2(APERTURA.x + DIREZIONE.x * giu, APERTURA.z + DIREZIONE.z * giu)
		if c.distance_to(c.clamp(Vector2(b.position.x, b.position.z), Vector2(b.end.x, b.end.z))) < APERTURA_RAGGIO:
			return true
	return false


static func _da_lontano(l: Light3D) -> void:
	if l is DirectionalLight3D or l.distance_fade_enabled:
		return
	for s in STANZE:
		if AABB(s[0], s[1] - s[0]).has_point(l.global_position):
			l.distance_fade_enabled = true
			l.distance_fade_begin = s[2]
			l.distance_fade_length = SPEGNIMENTO
			l.distance_fade_shadow = float(s[2]) + SPEGNIMENTO
			return


func _nato(n: Node) -> void:
	if n is GeometryInstance3D or n is Light3D:
		_nato_dopo.call_deferred(n)


func _nato_dopo(n: Variant) -> void:
	if not is_instance_valid(n) or not (n as Node).is_inside_tree():
		return
	if n is Light3D:
		_da_lontano(n as Light3D)
	elif (n as GeometryInstance3D).layers & 1:
		_iscrivi(n as GeometryInstance3D, "")
