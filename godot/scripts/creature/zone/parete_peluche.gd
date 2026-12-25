class_name ParetePeluche
extends Node3D
## La parete dei premi (deposito, 9): tanti agnellini di pezza tutti uguali, seduti in fila. Quando non li guardi girano tutti la testa verso di te. Uno no.
## Quell'uno è lui: seduto come gli altri, coi bottoni che non rimandano la luce. Se gli stai davanti per un secondo respira, salta giù e scappa.
## Origine: in basso a sinistra della parete (guardandola da davanti), le file salgono verso +Y, le facce verso +Z. Gli scaffali li fa la zona, coi piani
## a [method quota]. Nessuna testa si muove mai dentro l'inquadratura.

signal si_girano(quanti: int)
signal trovato
signal scappato

const DIR := "res://assets/models/bambini/zone/"

@export var colonne := 19
@export var file := 6
## Quanto è larga e alta una casella (m). I peluche sono grandi come lui: se fossero più piccoli lo si troverebbe subito.
@export var casella := Vector2(0.52, 0.80)
@export var fondo := 0.42
## Fin dove girano la testa (gradi).
@export var giro_massimo := 75.0
## Oltre questa distanza i peluche sono quelli da 700 triangoli.
@export var lontano := 5.0
## Dopo tanti secondi batte le zampe, piano se sei lontano e svelto se sei vicino (0: mai).
@export var aiuto_dopo := 40.0
## Dove sta lui (colonna, fila); (-1, -1): uno di tre posti a caso, ad altezza d'occhi.
@export var lui := Vector2i(-1, -1)

var bambino: Bambino
var in_scena := false
var preso := false
var _mm: Array[MultiMesh] = []
## Per ogni peluche: [posizione locale, giro, inclinazione, in quale MultiMesh, indice, giù]
var peluche: Array = []
var _t := 0.0
var _da_quanto := 0.0
var _prossimo := 0.0
var _batte := 0.0
var _dati: Dictionary
var _cadono: Array = []


func quota(fila: int) -> float:
	return casella.y * fila


func posto(c: int, f: int) -> Vector3:
	return Vector3((c + 0.5) * casella.x, quota(f), 0.0)


func _ready() -> void:
	_dati = JSON.parse_string(FileAccess.get_file_as_string(DIR + "peluche.json"))
	if lui.x < 0:
		# (la fila che ha la testa più vicina a 1,5 m)
		var f := clampi(roundi((1.5 - 0.55) / casella.y), 0, file - 1)
		lui = Vector2i([int(colonne * 0.2), int(colonne * 0.5), int(colonne * 0.8)].pick_random(), f)
	var mat := _materiale()
	var gruppi := [[], []]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for f in file:
		for c in colonne:
			var storto := rng.randf_range(-0.10, 0.10)
			var tinta := rng.randf()
			if Vector2i(c, f) == lui:
				continue
			# (vicino: quelli che si possono guardare in faccia)
			var g := 0 if quota(f) < 2.2 else 1
			gruppi[g].append([posto(c, f), storto, tinta])
	for g in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _mesh("vicino" if g == 0 else "lontano")
		mm.instance_count = gruppi[g].size()
		var tutte := []
		for i in gruppi[g].size():
			var d: Array = gruppi[g][i]
			tutte.append(Transform3D(Basis(Vector3.UP, d[1]), d[0]))
			mm.set_instance_transform(i, tutte[i])
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 1.0, d[2]))
			peluche.append([d[0], 0.0, 0.0, g, i, d[1], d[2]])
		_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Peluche%d" % g
		mi.multimesh = mm
		mi.material_override = mat
		mi.set_meta(&"trasformazioni", tutte)      # (per il controllo di posizionamento)
		add_child(mi)
	bambino = Presenze.crea(self, &"agnellino", &"seduto", Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), posto(lui.x, lui.y)))
	var firma := bambino.get_node_or_null(^"Firma") as FirmaLuce
	if firma:
		firma.accesa = 0.0     # (la macchia rosa lo direbbe a tutti)
	in_scena = true


func _materiale() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/creature/peluche.gdshader")
	m.set_shader_parameter(&"colore", load("res://assets/models/bambini/bambino_agnello_calmo_agnello_calmo_colore.jpg"))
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
	return global_transform * AABB(p + Vector3(-0.30, 0.0, -0.30), Vector3(0.60, 0.85, 0.65))


## Quelli che non si vedono (o tutti, se [param al_buio]) girano la testa verso [param dove] (mondo). Torna quanti.
func gira(dove: Vector3, al_buio := false) -> int:
	var cam := Vista.camera()
	var qui := to_local(dove)
	var n := 0
	for q in peluche:
		if q[3] < 0 or (not al_buio and cam and Vista.scatola_inquadrata(cam, _scatola(q[0]), 5.0)):
			continue
		var v: Vector3 = qui - (q[0] + Vector3(0, 0.5, 0))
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


## L'ha trovato (o gli hanno puntato il getto): respira, salta giù. Poi [signal scappato]: la zona lo fa correre via (LadroTessera).
func trova(subito := false) -> void:
	if preso:
		return
	preso = true
	trovato.emit()
	if not subito:
		await get_tree().create_timer(1.0, false).timeout
		bambino.gesto(&"seduto_respira", 0.2)
		_suona(&"fiato_trattiene", -8.0, 1.6)
		await get_tree().create_timer(1.6, false).timeout
	bambino.gesto(&"salta_giu", 0.05)
	_suona(&"sonaglio", 0.0)
	cadono(posto(lui.x, lui.y), 1.0)
	var da := bambino.position
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_method(func(k: float) -> void:
		bambino.position = Vector3(da.x, lerpf(da.y, 0.0, k * k) + 0.22 * sin(PI * k), da.z + 0.85 * k), 0.0, 1.0, 0.42)
	await tw.finished
	_suona(&"stoffa_flop", -2.0)
	scappato.emit()


## I peluche attorno a [param dove] (locale) entro [param raggio] vengono giù: il buco resta aperto.
func cadono(dove: Vector3, raggio: float) -> void:
	var n := 0
	for q in peluche:
		if q[3] >= 0 and (q[0] as Vector3).distance_to(dove) < raggio:
			_cadono.append([q, q[0], Vector3(randf_range(-0.5, 0.5), randf_range(0.4, 1.3), randf_range(0.9, 1.9)), Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4)), 0.0, 0.05 * n])
			n += 1
	if n:
		_suona(&"peluche_piovono", 0.0)


func _suona(n: StringName, db: float, tono := 1.0) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", n, bambino.global_position + Vector3.UP * 0.4, db, tono)


func _process(delta: float) -> void:
	_cadi(delta)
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
	var testa := bambino.global_position + Vector3.UP * 0.5
	var d := cam.global_position.distance_to(testa)
	if d < 1.8 and Vista.guarda(testa, 14.0, 1.8, bambino):
		_da_quanto += delta
		if _da_quanto > 1.0:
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
		_mm[q[3]].set_instance_transform(q[4], Transform3D(b, p + b * Vector3(0, -0.35 if p.y > 0.24 else 0.0, 0) + (Vector3(0, 0.35, 0) if p.y > 0.24 else Vector3.ZERO)))
		if p.y <= 0.24:
			q[3] = -1
