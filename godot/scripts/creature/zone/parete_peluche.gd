class_name ParetePeluche
extends Node3D
## La parete dei premi (deposito, 9): tanti agnellini di pezza tutti uguali, seduti in fila. Quando non li guardi girano tutti la testa verso di te. Uno
## è lui, e all'inizio non si distingue: ha gli occhi accesi come gli altri. Ti avvicini, ti volti, riguardi: i suoi sono spenti (regola del direttore
## creativo, 25 dicembre). Se gli stai davanti per un secondo respira, salta giù e scappa, e i peluche che cadono aprono il buco. Se gli punti il getto
## non scappa: chiude gli occhi. Se te ne vai, dietro di te cade un peluche solo, e quando ti volti il buco c'è già. Se lo fissi senza mai voltarti, a
## tre secondi non resiste lui: gli occhi gli si spengono mentre lo guardi, e salta giù.
## Origine: in basso a sinistra della parete (guardandola da davanti), le file salgono verso +Y, le facce verso +Z. Gli scaffali li fa la zona, coi piani
## a [method quota]. Nessuna testa si muove mai dentro l'inquadratura.

signal si_girano(quanti: int)
signal trovato
signal scappato
## Il buco è aperto: si passa ([param da_solo]: se n'è andato mentre non guardavi).
signal aperto(da_solo: bool)

const DIR := "res://assets/models/bambini/zone/"

@export var colonne := 11
@export var file := 4
## Quanto è larga e alta una casella (m), ripiano compreso. Un peluche seduto è alto 0,91 m e largo 0,63 (peluche.json): con [member scala] ci sta
## intero, e nessun ripiano gli attraversa la testa (collaudo, 25 dicembre; test_presenze_zone).
@export var casella := Vector2(0.615, 1.055)
## Quanto è grosso un ripiano (m).
@export var ripiano := 0.03
## Peluche e lui, insieme: se fossero diversi lo si troverebbe subito.
@export var scala := 0.90
@export var fondo := 0.42
## Fin dove girano la testa (gradi).
@export var giro_massimo := 75.0
## Oltre questa distanza i peluche sono quelli da 3.000 triangoli.
@export var lontano := 5.0
## Dopo tanti secondi batte le zampe, piano se sei lontano e svelto se sei vicino (0: mai).
@export var aiuto_dopo := 40.0
## Le caselle che cadono e aprono il buco (colonna, fila, quante di lato, quante in alto). Vuoto: quelle attorno a lui.
@export var buco := Rect2i()
## Dove sta lui (colonna, fila); (-1, -1): a caso, ad altezza d'occhi (dentro il buco, se c'è).
@export var lui := Vector2i(-1, -1)
## Da quanto vicino bisogna averla vista perché i suoi occhi si spengano (m), e da quanto lontano, senza guardare, lui se ne va.
@export var vicino := 4.5
@export var se_ne_va := 7.0
## Quanto resiste a chi lo fissa da vicino senza averlo mai perso di vista (s). Se no chi non si volta resterebbe chiuso qui.
@export var resiste := 3.0

var bambino: Bambino
var in_scena := false
var preso := false
## I suoi occhi sono spenti: non è più il peluche che gli fa da sosia, è lui.
var spento := false
## Tiene gli occhi chiusi ancora per tanto (s): gli hai puntato il getto.
var chiusi := 0.0
var _mm: Array[MultiMesh] = []
## Per ogni peluche: [posizione locale, giro, inclinazione, in quale MultiMesh, indice, giù]
var peluche: Array = []
var _t := 0.0
var _da_quanto := 0.0
var _prossimo := 0.0
var _batte := 0.0
var _dati: Dictionary
var _cadono: Array = []
var _sosia: Array = []
var _palpebre: Array[Node3D] = []
var _chiude := 0.0
var _vista_da_vicino := false
var _fuori := 0.0
var _corpo: StaticBody3D


func quota(fila: int) -> float:
	return casella.y * fila


func posto(c: int, f: int) -> Vector3:
	return Vector3((c + 0.5) * casella.x, quota(f), 0.0)


func _ready() -> void:
	_dati = JSON.parse_string(FileAccess.get_file_as_string(DIR + "peluche.json"))
	if lui.x < 0:
		# (la fila che ha la testa più vicina a 1,5 m)
		var f := clampi(roundi((1.6 - 0.66) / casella.y), 0, file - 1)
		if buco.has_area():
			lui = Vector2i(buco.position.x + randi() % buco.size.x, clampi(f, buco.position.y, buco.end.y - 1))
		else:
			lui = Vector2i([int(colonne * 0.2), int(colonne * 0.5), int(colonne * 0.8)].pick_random(), f)
	var mat := _materiale()
	var gruppi := [[], []]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for f in file:
		for c in colonne:
			var storto := rng.randf_range(-0.02, 0.02)
			var tinta := rng.randf()
			# (vicino: quelli che si possono guardare in faccia)
			var g := 0 if quota(f) < 2.0 else 1
			gruppi[g].append([posto(c, f), storto, tinta, Vector2i(c, f)])
	for g in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _mesh("vicino" if g == 0 else "lontano")
		mm.instance_count = gruppi[g].size()
		var tutte := []
		for i in gruppi[g].size():
			var d: Array = gruppi[g][i]
			tutte.append(Transform3D(Basis(Vector3.UP, d[1]).scaled(Vector3.ONE * scala), d[0]))
			mm.set_instance_transform(i, tutte[i])
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 1.0, d[2]))
			peluche.append([d[0], 0.0, 0.0, g, i, d[1], d[2], d[3]])
			if d[3] == lui:
				_sosia = peluche.back()
		_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Peluche%d" % g
		mi.multimesh = mm
		mi.material_override = mat
		mi.set_meta(&"trasformazioni", tutte)      # (per il controllo di posizionamento)
		add_child(mi)
	bambino = Presenze.crea(self, &"agnellino", &"seduto", Transform3D(Basis(Vector3.UP, _sosia[5]).scaled(Vector3.ONE * scala), posto(lui.x, lui.y) - Vector3(0, _coda(), 0)))
	bambino.visible = false
	var firma := bambino.get_node_or_null(^"Firma") as FirmaLuce
	if firma:
		firma.accesa = 0.0     # (la macchia rosa lo direbbe a tutti)
		firma.imposta(&"siede_su", to_global(posto(lui.x, lui.y)).y)
	var beve := bambino.get_node_or_null(^"Beve")
	if beve:
		beve.queue_free()     # (qui non beve: chiude gli occhi)
	_bersaglio()
	_muro_del_buco()
	in_scena = true


## Il getto addosso a lui: non scappa, chiude gli occhi.
func _bersaglio() -> void:
	var h := WaterHitbox.new()
	h.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	h.name = "Lui"
	var f := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.36
	f.shape = sf
	h.add_child(f)
	h.position = posto(lui.x, lui.y) + Vector3(0, 0.50 * scala, 0.05)
	add_child(h)
	h.water_hit.connect(func(_l: float, _p: Vector3, _d: Vector3) -> void: bagna())


func bagna() -> void:
	if preso:
		return
	_spegni()     # (sotto lo spruzzo non si vede lo scambio col sosia)
	if chiusi <= 0.0:
		_suona(&"stoffa", -8.0, 1.3)
	chiusi = 2.5


## Le caselle del buco.
func _nel_buco(c: Vector2i) -> bool:
	return buco.has_point(c) if buco.has_area() else Vector2(c - lui).length() < 1.5


## Finché i peluche sono lì non si passa.
func _muro_del_buco() -> void:
	if not buco.has_area():
		return
	_corpo = StaticBody3D.new()
	_corpo.name = "PelucheDavantiAlBuco"
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(buco.size.x * casella.x, buco.size.y * casella.y, fondo)
	f.shape = b
	f.position = Vector3((buco.position.x + buco.size.x * 0.5) * casella.x, (buco.position.y + buco.size.y * 0.5) * casella.y, 0.0)
	_corpo.add_child(f)
	add_child(_corpo)


## Al posto del sosia c'è lui: gli stessi panni, i bottoni che non rimandano la luce.
func _spegni() -> void:
	if spento:
		return
	spento = true
	_da_quanto = 0.0
	_mm[_sosia[3]].set_instance_transform(_sosia[4], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _sosia[0]))
	_sosia[3] = -1
	bambino.visible = true


## Due palpebre di lana sui bottoni, attaccate alla testa. Si fanno la prima volta che servono.
func _crea_palpebre() -> void:
	var sk := bambino.get_node(^"Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var att := BoneAttachment3D.new()
	att.bone_name = "Head"
	sk.add_child(att)
	# (l'aggancio prende la posa dell'osso solo al fotogramma dopo: qui la si calcola)
	var testa := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.66, 0.57)
	m.roughness = 0.95
	var piega := StandardMaterial3D.new()
	piega.albedo_color = Color(0.10, 0.07, 0.05)
	for o: Array in _dati["occhi"]:
		var n := Node3D.new()
		att.add_child(n)
		n.transform = testa.affine_inverse() * bambino.global_transform * Transform3D(Basis(Vector3.UP, 0.32 * signf(o[0])), Vector3(o[0], o[1] + float(_dati["coda"]), o[2] + 0.014))
		var s := SphereMesh.new()
		s.radius = float(_dati["raggio_occhi"]) * 1.12
		s.height = s.radius * 2.0
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = m
		mi.scale = Vector3(1.0, 1.0, 0.70)
		n.add_child(mi)
		var t := TorusMesh.new()
		t.inner_radius = s.radius * 0.90
		t.outer_radius = s.radius * 1.03
		var ti := MeshInstance3D.new()
		ti.mesh = t
		ti.material_override = piega
		ti.scale = Vector3(1.0, 0.8, 0.74)
		ti.position.y = -s.radius * 0.18
		n.add_child(ti)
		_palpebre.append(n)


## Seduto sta sopra la sua coda, schiacciata: il corpo è più giù di così rispetto alla posa (m).
func _coda() -> float:
	return float(_dati["coda"]) * scala


func _materiale() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/creature/peluche.gdshader")
	m.set_shader_parameter(&"colore", load("res://assets/models/bambini/bambino_agnello_calmo_agnello_calmo_colore.jpg"))
	m.set_shader_parameter(&"normali", load("res://assets/models/bambini/bambino_agnello_calmo_agnello_calmo_normali.jpg"))
	var v := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
	m.set_shader_parameter(&"collo", v.call(_dati["collo"]))
	m.set_shader_parameter(&"occhio_a", v.call(_dati["occhi"][0]))
	m.set_shader_parameter(&"occhio_b", v.call(_dati["occhi"][1]))
	m.set_shader_parameter(&"raggio", _dati["raggio_occhi"])
	return m


static func _mesh(quale: String) -> Mesh:
	var n := (load(DIR + "peluche_%s.glb" % quale) as PackedScene).instantiate()
	var m := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	n.free()
	return m


func _scatola(p: Vector3) -> AABB:
	return global_transform * AABB(p + Vector3(-0.32, 0.0, -0.32), Vector3(0.64, 1.05, 0.70))


## Quelli che non si vedono (o tutti, se [param al_buio]) girano la testa verso [param dove] (mondo). Torna quanti.
func gira(dove: Vector3, al_buio := false) -> int:
	var cam := Vista.camera()
	var qui := to_local(dove)
	var n := 0
	for q in peluche:
		if q[3] < 0 or (not al_buio and cam and Vista.scatola_inquadrata(cam, _scatola(q[0]), 5.0)):
			continue
		var v: Vector3 = qui - (q[0] + Vector3(0, 0.55 * scala, 0))
		var g := clampf(wrapf(atan2(v.x, v.z) - q[5], -PI, PI), -deg_to_rad(giro_massimo), deg_to_rad(giro_massimo))
		var su := clampf(-atan2(v.y, Vector2(v.x, v.z).length()), -0.6, 0.6)
		if absf(g - q[1]) < 0.05 and absf(su - q[2]) < 0.05:
			continue
		q[1] = g
		q[2] = su
		_mm[q[3]].set_instance_custom_data(q[4], Color(g, su, 1.0, q[6]))
		n += 1
	if n:
		si_girano.emit(n)
	return n


## L'ha trovato: respira, salta giù. Poi [signal scappato]: la zona lo fa correre via (LadroTessera).
func trova(subito := false) -> void:
	if preso:
		return
	_spegni()
	preso = true
	trovato.emit()
	if not subito:
		await get_tree().create_timer(1.0, false).timeout
		if not is_inside_tree():
			return
		bambino.gesto(&"seduto_respira", 0.2)
		_suona(&"fiato_trattiene", -8.0, 1.6)
		await get_tree().create_timer(1.6, false).timeout
		if not is_inside_tree():
			return
	bambino.gesto(&"salta_giu", 0.05)
	var firma := bambino.get_node_or_null(^"Firma") as FirmaLuce
	if firma:
		firma.imposta(&"siede_su", -1000.0)
	_suona(&"sonaglio", 0.0)
	_apri(false)
	var da := bambino.position
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_method(func(k: float) -> void:
		# (nello scaffale è al 90% come gli altri: torna grande com'è mentre salta)
		bambino.basis = bambino.basis.orthonormalized().scaled_local(Vector3.ONE * lerpf(scala, 1.0, k))
		bambino.position = Vector3(da.x, lerpf(da.y, 0.0, k * k) + 0.22 * sin(PI * k), da.z + 0.85 * k), 0.0, 1.0, 0.42)
	await tw.finished
	_suona(&"stoffa_flop", -2.0)
	scappato.emit()


## Non guardavi: se n'è andato. Un tonfo di stoffa, uno solo; quando ti volti il buco c'è già, coi peluche per terra.
func _se_ne_va() -> void:
	preso = true
	_suona(&"stoffa_flop", 3.0)
	bambino.visible = false
	_apri(true)
	while not _cadono.is_empty():
		_cadi(0.05)
	aperto.emit(true)


## Dopo un caricamento, se il buco era già aperto.
func gia_aperta() -> void:
	_spegni()
	preso = true
	bambino.visible = false
	_apri(true)
	while not _cadono.is_empty():
		_cadi(0.05)


## I peluche del buco vengono giù.
func _apri(zitto: bool) -> void:
	var n := 0
	for q in peluche:
		if q[3] >= 0 and _nel_buco(q[7]):
			_cadono.append([q, q[0], Vector3(randf_range(-0.5, 0.5), randf_range(0.4, 1.3), randf_range(0.9, 1.9)), Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4)), 0.0, 0.0 if zitto else 0.05 * n])
			n += 1
	if _corpo:
		_corpo.queue_free()
		_corpo = null
	if not zitto:
		_suona(&"peluche_piovono", 0.0)
		aperto.emit(false)


func _suona(n: StringName, db: float, tono := 1.0) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", n, bambino.global_position + Vector3.UP * 0.4, db, tono)


func _process(delta: float) -> void:
	_cadi(delta)
	_muovi_palpebre(delta)
	if preso:
		return
	var cam := Vista.camera()
	if cam == null:
		return
	_t += delta
	_prossimo -= delta
	if _prossimo <= 0.0:
		_prossimo = 0.1
		gira(cam.global_position)
	var testa := bambino.global_position + Vector3.UP * 0.66 * scala
	var d := cam.global_position.distance_to(testa)
	var si_vede := Vista.scatola_inquadrata(cam, _scatola(posto(lui.x, lui.y)), 5.0)
	_fuori = 0.0 if si_vede else _fuori + delta
	if si_vede and d < vicino:
		_vista_da_vicino = true
	elif _vista_da_vicino and _fuori > 0.3:
		_spegni()
		if d > se_ne_va and _fuori > 1.0:
			_se_ne_va()
			return
	if d < 1.8 and Vista.guarda(testa, 14.0, 1.8, bambino):
		_da_quanto += delta
		if _da_quanto > (1.0 if spento else resiste):
			trova()
			return
	else:
		_da_quanto = maxf(0.0, _da_quanto - delta)
	# «acqua, fuochino»: batte le zampe
	if aiuto_dopo > 0.0 and _t > aiuto_dopo:
		_batte -= delta
		if _batte <= 0.0:
			_batte = clampf(d * 0.35, 0.35, 2.6)
			_suona(&"impatto_stoffa", -8.0, 1.25)


func _muovi_palpebre(delta: float) -> void:
	chiusi = maxf(0.0, chiusi - delta)
	var k := move_toward(_chiude, 1.0 if chiusi > 0.0 and not preso else 0.0, delta / 0.12)
	if is_equal_approx(k, _chiude):
		return
	_chiude = k
	if _palpebre.is_empty():
		_crea_palpebre()
	for n in _palpebre:
		n.visible = k > 0.02
		(n.get_child(0) as Node3D).scale.y = maxf(k, 0.02)
		(n.get_child(0) as Node3D).position.y = float(_dati["raggio_occhi"]) * (1.0 - k)


func _cadi(delta: float) -> void:
	for i in range(_cadono.size() - 1, -1, -1):
		var c: Array = _cadono[i]
		c[5] -= delta
		if c[5] > 0.0:
			continue
		var q: Array = c[0]
		var v: Vector3 = c[2]
		v.y -= 9.8 * delta
		c[2] = v
		c[4] += delta
		c[1] = (c[1] as Vector3) + v * delta
		var r: Vector3 = c[3]
		var b := Basis.from_euler(r * c[4])
		var p: Vector3 = c[1]
		# (coricato su un fianco è alto 24 cm: si ferma quando il centro arriva lì)
		if p.y < 0.24 and v.y < 0.0:
			p.y = 0.24
			b = Basis(Vector3.UP, r.y) * Basis(Vector3.FORWARD, PI * 0.5 * signf(r.z))
			_cadono.remove_at(i)
		_mm[q[3]].set_instance_transform(q[4], Transform3D(b.scaled_local(Vector3.ONE * scala), p + b * Vector3(0, -0.35 if p.y > 0.24 else 0.0, 0) + (Vector3(0, 0.35, 0) if p.y > 0.24 else Vector3.ZERO)))
		if p.y <= 0.24:
			q[3] = -1
