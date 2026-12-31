class_name SalaPremi
extends Node3D
## La sala dei premi: un paradiso prima di diventare una trappola (coordinatore, 25 dicembre). In faccia a chi entra la
## parete degli agnellini grandi (ParetePeluche, di bambini-squalo), con lui in mezzo agli altri; attorno scaffali di premi
## piccoli fino al soffitto, la macchinetta con la pinza che pesca da sola, i palloni nella rete, tre file di lampadine calde.
## Trovato lui, i peluche davanti al buco vengono giù e l'agnellino corre nel covo. Ripresa la tessera le file si spengono una
## alla volta, la pinza si ferma: resta il buio, e comincia la conta (ContaDeposito, di jilly-mente).

signal aperta

const F := DepositoPremi.PIANO
const TETTO := DepositoPremi.SOFFITTO
## La parete grande: colonne, righe, casella; il muro ovest da z 30,0 a 23,24 (un peluche intero per casella: ParetePeluche.casella).
const COLONNE := 11
const RIGHE := 4
const PARETE_Z := 30.0
## Il buco nel muro è dietro queste colonne e sotto questa riga.
const BUCO_C := [5, 7]
const BUCO_R := 2
const FILE_LUCI := [&"sud", &"mezzo", &"nord"]
## Quanto è viva ogni fila: quella sulla porta fa ancora luce, in mezzo restano due brace, a nord sono tutte morte (lì c'è il neon). Così della
## parete si vedono due o tre file di peluche, e le altre si indovinano dagli occhi.
const VIVA := {&"sud": 1.0, &"mezzo": 0.35, &"nord": 0.0}
## (l'emissione delle lucine non passa dal 40% delle lampade: qui è già scesa)
const LUCINA := 0.40
const PINZA := Vector3(-32.95, F, 29.78)

var parete: ParetePeluche
var piccoli: ScaffaliPeluche
var luci: FiloLampadine
var risolta := false
var spenta := false
var _omni: Array[OmniLight3D] = []
var _tappo: StaticBody3D
var _stanza: DepositoPremi
var _forza := {}               # fila -> quanto è accesa
var _pinza: Node3D
var _cavo: MeshInstance3D
var _t := 0.0
var _tradito := false


func _ready() -> void:
	add_to_group(&"persist")
	_stanza = get_parent() as DepositoPremi
	_metti_parete()
	piccoli = ScaffaliPeluche.new()
	piccoli.name = "Premi"
	# sul muro sud ai due lati della macchinetta, sopra la porta del covo, e sul muro nord della passerella
	piccoli.scaffali = [[180.0, -35.90, -33.55, 30.2, 8, 7, F], [180.0, -32.35, -31.15, 30.2, 4, 7, F],
			[0.0, -36.55, -34.05, 20.6, 8, 3, F + 2.35], [0.0, -33.75, -31.52, 20.6, 7, 3, F + 2.35]]
	add_child(piccoli)
	_luci()
	_macchinetta()
	_palloni()


# --- la parete grande --------------------------------------------------------------------------------------

func _metti_parete() -> void:
	parete = ParetePeluche.new()
	parete.name = "Parete"
	parete.colonne = COLONNE
	parete.file = RIGHE
	parete.position = Vector3(DepositoPremi.MURO_E + 0.27, F + 0.03, PARETE_Z)
	parete.rotation_degrees.y = 90.0
	add_child(parete)
	parete.scappato.connect(_scappa)
	parete.aperto.connect(func(da_solo: bool) -> void:
		if da_solo:
			_andato_da_solo())
	var legno := DepositoPremi.pelle("legno_panca")
	var w: float = parete.casella.x
	var x0 := DepositoPremi.MURO_E
	var fondo := 0.50
	var largo := COLONNE * w
	var urti := StaticBody3D.new()
	urti.name = "Scaffale"
	add_child(urti)
	_tappo = StaticBody3D.new()
	_tappo.name = "Tenda"
	add_child(_tappo)
	var b0: float = PARETE_Z - (BUCO_C[1] + 1) * w
	var b1: float = PARETE_Z - BUCO_C[0] * w
	for r in RIGHE + 1:
		var y := F + parete.quota(r)
		# (dietro il buco i primi ripiani sono due mensole ai lati: in mezzo i peluche stanno uno sull'altro, e cadono)
		var tratti := [[PARETE_Z - largo, b0], [b1, PARETE_Z]] if r < BUCO_R else [[PARETE_Z - largo, PARETE_Z]]
		for t in tratti:
			_asse("Ripiano", Vector3(x0, y, t[0]), Vector3(x0 + fondo, y + 0.03, t[1]), legno)
		if r < BUCO_R:
			# in mezzo restano due tondini di ferro che li reggono, sotto le cosce e dietro (con uno solo sembravano per aria), anche la fila
			# più bassa: il ripiano lì non c'è
			for x: float in [0.14, 0.40]:
				_asse("Filo", Vector3(x0 + x, y + 0.012, b0), Vector3(x0 + x + 0.018, y + 0.03, b1), Superfici.nudo("metallo_grezzo"))
	for z in [PARETE_Z - largo, PARETE_Z - 9.0 * w, b0, b1, PARETE_Z - 2.0 * w, PARETE_Z]:
		var q: float = clampf(z, PARETE_Z - largo + 0.007, PARETE_Z - 0.007)
		_asse("Montante", Vector3(x0, F, q - 0.007), Vector3(x0 + fondo, F + RIGHE * parete.casella.y + 0.03, q + 0.007), legno)
	var alto := TETTO - F
	for t in [[PARETE_Z - largo, b0, F, F + alto, urti], [b1, PARETE_Z, F, F + alto, urti], [b0, b1, F + BUCO_R * parete.casella.y, F + alto, urti],
			[b0, b1, F, F + BUCO_R * parete.casella.y, _tappo]]:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(fondo, t[3] - t[2], t[1] - t[0])
		f.shape = b
		f.position = Vector3(x0 + fondo * 0.5, (t[2] + t[3]) * 0.5, (t[0] + t[1]) * 0.5)
		(t[4] as StaticBody3D).add_child(f)


func _asse(nome: String, lo: Vector3, hi: Vector3, m: Material, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = Superfici.scatola(hi - lo)
	mi.material_override = m
	mi.position = (lo + hi) * 0.5
	padre.add_child(mi, true)
	return mi


## È sceso: corre verso il buco, e quelli davanti gli cadono attorno. Il suo posto resta vuoto.
func _scappa() -> void:
	risolta = true
	var b := parete.bambino
	var da := b.global_position
	b.visible = false
	var ladro := LadroTessera.new()
	ladro.name = "Ladro"
	add_child(ladro)
	ladro.global_position = Vector3(da.x, F, da.z)
	ladro.tessera.visible = true
	var buco := Vector3(da.x, F, 26.0)
	var strada: Array[Vector3] = [buco, Vector3(-37.6, F, 26.0), Vector3(-39.0, F, 28.6)]
	ladro.corri(strada)
	ladro.arrivato.connect(ladro.via)
	get_tree().create_timer(maxf(0.05, da.distance_to(buco) / 4.6 - 0.35), false).timeout.connect(_apri.bind(true))


## L'avevi visto da vicino e ti sei allontanato senza guardare: se n'è andato lui, e il buco è già aperto (se no si resterebbe chiusi qui).
func _andato_da_solo() -> void:
	risolta = true
	_apri(false)


func _apri(cadendo: bool) -> void:
	for f: CollisionShape3D in _tappo.find_children("*", "CollisionShape3D", false, false):
		f.set_deferred(&"disabled", true)
	var via := []
	for i in parete.peluche.size():
		var q: Array = parete.peluche[i]
		var c := int(q[0].x / parete.casella.x)
		if q[3] >= 0 and c >= BUCO_C[0] and c <= BUCO_C[1] and q[0].y < BUCO_R * parete.casella.y - 0.1:
			via.append(q)
	for q in via:
		if cadendo:
			# uno di qua e uno di là: in mezzo si passa
			var lato := 1.0 if q[0].x > (BUCO_C[0] + BUCO_C[1] + 1) * 0.5 * parete.casella.x else -1.0
			parete._cadono.append([q, q[0], Vector3(lato * randf_range(1.6, 2.4), randf_range(0.6, 1.4), randf_range(0.7, 1.1)), Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(2, 4) * lato), 0.0, randf_range(0.0, 0.18)])
		else:
			parete._mm[q[3]].set_instance_transform(q[4], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))
			q[3] = -1
	for m in find_children("Filo*", "MeshInstance3D", false, false):
		(m as Node3D).visible = false
	if cadendo:
		Audio.suona(&"peluche_piovono", Vector3(-36.3, F + 1.0, 26.0), 2.0)
	aperta.emit()


# --- la luce calda -----------------------------------------------------------------------------------------

func _luci() -> void:
	luci = FiloLampadine.new()
	luci.name = "Lampadine"
	add_child(luci)
	var y := TETTO - 0.36
	var su := TETTO - 0.321      # (i fili sono legati sotto l'ala delle travi, a filo)
	for d in [[&"sud", 28.95], [&"mezzo", 25.35], [&"nord", 21.75]]:
		var z: float = d[1]
		luci.aggiungi_filo(d[0], [[Vector3(-33.9, su, z), 0.0], [Vector3(-31.4, su, z), 2.5]], 0.12, 0.5)
		luci.aggiungi_filo(StringName(String(d[0]) + "_o"), [[Vector3(DepositoPremi.MURO_E - 0.002, su, z), 0.0], [Vector3(-33.9, su, z), 2.75]], 0.12, 0.5)
		_forza[d[0]] = 1.0
		var o := OmniLight3D.new()
		o.name = "Calda_%s" % d[0]
		o.light_color = Color(1.0, 0.66, 0.34)
		o.omni_range = 6.5
		o.omni_attenuation = 1.5
		o.light_energy = 0.0
		o.position = Vector3(-33.6, y - 0.55, z)
		o.set_meta(&"risveglio_ignora", true)
		o.light_volumetric_fog_energy = 0.8
		add_child(o)
		_omni.append(o)
	luci.chiudi()
	_accendi()


func _accendi() -> void:
	var m := get_node_or_null(^"Macchinetta/LuceMacchinetta") as Light3D
	if m:
		m.light_energy = 1.4 * float(_forza[&"nord"])
	for i in 3:
		var k: float = float(_forza[FILE_LUCI[i]]) * float(VIVA[FILE_LUCI[i]])
		luci.fisso(FILE_LUCI[i], k * LUCINA)
		luci.fisso(StringName(String(FILE_LUCI[i]) + "_o"), k * LUCINA)
		_omni[i].light_energy = 4.2 * k
		_omni[i].visible = k > 0.01


## Una fila alla volta, da quella più lontana dalla porta nord: uno schiocco, e resta il pezzo di dopo.
func spegni(subito := false) -> void:
	if spenta:
		return
	spenta = true
	# (anche il neon della passerella: mentre lei conta è buio, e ogni tanto prova a riaccendersi)
	var neon := _stanza.get_node_or_null(^"NeonNord") as Neon if _stanza else null
	if neon:
		neon.modalita = Neon.Modalita.MORENTE
	if subito:
		for n in FILE_LUCI:
			_forza[n] = 0.0
		_accendi()
		return
	var tw := create_tween()
	for i in 3:
		tw.tween_interval(0.75)
		tw.tween_callback(func() -> void: Audio.suona(&"banco_lampade", _omni[i].global_position, -3.0))
		tw.tween_method(func(k: float) -> void:
			_forza[FILE_LUCI[i]] = k * (1.0 if sin(k * 40.0) > -0.4 else 0.35)
			_accendi(), 1.0, 0.0, 0.35)


# --- la macchinetta e i palloni ------------------------------------------------------------------------------

## La macchinetta con la pinza: una cabina di 78 cm con dentro un mucchio di peluche; pesca da sola e non prende mai niente.
func _macchinetta() -> void:
	var m := Node3D.new()
	m.name = "Macchinetta"
	m.position = PINZA
	add_child(m)
	var rosso := Superfici.materiale("vernice_rossa", DepositoPremi.ZONA)
	var ferro := Superfici.nudo("metallo_grezzo")
	var a := 0.39
	_asse("Base", Vector3(-a, 0, -a), Vector3(a, 0.72, a), rosso, m)
	_asse("Cielo", Vector3(-a, 1.72, -a), Vector3(a, 1.98, a), rosso, m)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_asse("Spigolo", Vector3(sx * a - (0.03 if sx > 0 else 0.0), 0.72, sz * a - (0.03 if sz > 0 else 0.0)), Vector3(sx * a + (0.0 if sx > 0 else 0.03), 1.72, sz * a + (0.0 if sz > 0 else 0.03)), rosso, m)
	var vetro := StandardMaterial3D.new()
	vetro.resource_name = "vetro_macchinetta"
	vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vetro.albedo_color = Color(0.75, 0.85, 0.9, 0.07)
	vetro.roughness = 0.08
	vetro.metallic_specular = 0.8
	vetro.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lastre := SurfaceTool.new()
	lastre.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [[Vector3(2.0 * a - 0.06, 1.0, 0.006), Vector3(0, 1.22, -a + 0.015)], [Vector3(0.006, 1.0, 2.0 * a - 0.06), Vector3(-a + 0.015, 1.22, 0)], [Vector3(0.006, 1.0, 2.0 * a - 0.06), Vector3(a - 0.015, 1.22, 0)]]:
		var bx := BoxMesh.new()
		bx.size = d[0]
		lastre.append_from(bx, 0, Transform3D(Basis.IDENTITY, d[1]))
	var v := MeshInstance3D.new()
	v.name = "Vetri"
	v.mesh = lastre.commit()
	v.material_override = vetro
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(v)
	# lo sportello dove cade il premio e la leva
	_asse("Sportello", Vector3(-0.30, 0.10, -a - 0.012), Vector3(-0.02, 0.36, -a), Superfici.materiale("gomma_nera", DepositoPremi.ZONA), m)
	_asse("Mensola", Vector3(-0.30, 0.66, -a - 0.12), Vector3(0.30, 0.72, -a), ferro, m)
	_asse("Leva", Vector3(0.14, 0.72, -a - 0.075), Vector3(0.156, 0.86, -a - 0.059), ferro, m)
	# i premi dentro
	var g := (load(ScaffaliPeluche.PELUCHE) as PackedScene).instantiate()
	var mesh := (g.find_child("PELUCHE_vicino", true, false) as MeshInstance3D).mesh
	g.free()
	var pelle: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = 22
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var posti: Array[Transform3D] = []
	for i in 22:
		var piano := i / 13
		var ang := i * 2.4
		var raggio := 0.24 * sqrt(float(i % 13) / 13.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-1.7, -1.1))
		var xf := Transform3D(b.scaled(Vector3.ONE * 0.5), Vector3(cos(ang) * raggio, 0.745 + 0.06 * piano, sin(ang) * raggio))
		# (dentro i vetri con tutto il corpo: qualche zampa usciva di cinque centimetri)
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for punto in pelle:
			lo = lo.min(xf * punto)
			hi = hi.max(xf * punto)
		const VETRO := 0.365
		for asse: int in [0, 2]:
			xf.origin[asse] += maxf(0.0, -VETRO - lo[asse]) - maxf(0.0, hi[asse] - VETRO)
		posti.append(xf)
		mm.set_instance_transform(i, xf)
		mm.set_instance_custom_data(i, Color(rng.randf_range(-0.8, 0.8), 0, 1, rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Dentro"
	mi.multimesh = mm
	mi.material_override = piccoli._mat
	mi.set_meta(&"trasformazioni", posti)
	m.add_child(mi)
	# la pinza: il carrello, il cavo, tre dita
	_pinza = Node3D.new()
	_pinza.name = "Pinza"
	m.add_child(_pinza)
	_asse("Carrello", Vector3(-0.05, -0.025, -0.05), Vector3(0.05, 0.026, 0.05), ferro, _pinza)
	_cavo = _asse("Cavo", Vector3(-0.004, -1.0, -0.004), Vector3(0.004, 0.0, 0.004), ferro, _pinza)
	var testa := Node3D.new()
	testa.name = "Testa"
	_pinza.add_child(testa)
	_asse("Mozzo", Vector3(-0.03, -0.05, -0.03), Vector3(0.03, 0.0, 0.03), ferro, testa)
	for i in 3:
		var dito := Node3D.new()
		dito.name = "Dito%d" % i
		dito.rotation.y = TAU * i / 3.0
		testa.add_child(dito)
		var q := Node3D.new()
		q.name = "Snodo"
		q.position = Vector3(0, -0.04, 0.025)
		dito.add_child(q)
		_asse("Falange", Vector3(-0.007, -0.11, -0.004), Vector3(0.007, 0.0, 0.006), ferro, q)
		var p := _asse("Punta", Vector3(-0.007, -0.06, -0.004), Vector3(0.007, 0.0, 0.006), ferro, q)
		p.position = Vector3(0, -0.13, -0.018)
		p.rotation.x = 0.7
	var o := OmniLight3D.new()
	o.name = "LuceMacchinetta"
	o.light_color = Color(1.0, 0.72, 0.42)
	o.light_energy = 1.4
	o.omni_range = 1.9
	o.position = Vector3(0, 1.62, 0)
	o.set_meta(&"risveglio_ignora", true)
	m.add_child(o)
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(a * 2.0, 1.98, a * 2.0)
	f.shape = bs
	f.position = PINZA + Vector3.UP * 0.99
	(get_node(^"Scaffale") as StaticBody3D).add_child(f)
	_muovi_pinza()


func _muovi_pinza() -> void:
	# un giro di dodici secondi: cerca, scende, stringe, risale con niente
	var u := fmod(_t, 12.0)
	var giro := floorf(_t / 12.0)
	var da := Vector2(sin(giro * 2.1), cos(giro * 3.7)) * 0.19
	var a := Vector2(sin((giro + 1.0) * 2.1), cos((giro + 1.0) * 3.7)) * 0.19
	var q := da.lerp(a, smoothstep(0.0, 4.0, u))
	var giu := smoothstep(5.0, 7.0, u) - smoothstep(8.2, 10.4, u)
	var stringe := smoothstep(7.2, 7.9, u) - smoothstep(10.8, 11.4, u)
	var lungo := 0.16 + 0.42 * giu
	_pinza.position = Vector3(q.x, 1.695, q.y)
	_pinza.rotation = Vector3(sin(_t * 1.9) * 0.02, 0, cos(_t * 1.6) * 0.02)
	_cavo.scale.y = lungo
	_cavo.position.y = -lungo * 0.5
	var testa := _pinza.get_node(^"Testa") as Node3D
	testa.position.y = -lungo
	for i in 3:
		(testa.get_node(NodePath("Dito%d/Snodo" % i)) as Node3D).rotation.x = lerpf(-0.75, -0.12, stringe)


## I palloni nella rete, appesi alla trave sopra l'angolo del boccaporto.
func _palloni() -> void:
	var n := Node3D.new()
	n.name = "Palloni"
	n.position = Vector3(-31.4, TETTO - 0.32, 27.55)
	add_child(n)
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.26
	s.radial_segments = 16
	s.rings = 8
	var lucido := StandardMaterial3D.new()
	lucido.resource_name = "palloni_premio"
	lucido.vertex_color_use_as_albedo = true
	lucido.roughness = 0.35
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = s
	var posti: Array[Transform3D] = []
	var raggio := 0.44
	var centro := Vector3(0, -0.95, 0)
	for y in range(-1, 2):
		var r := sqrt(maxf(0.0, pow(raggio - 0.13, 2.0) - pow(y * 0.215, 2.0)))
		var quanti := 7 if y == 0 else 5
		for i in quanti:
			var g := TAU * (i + 0.5 * absf(y)) / quanti
			posti.append(Transform3D(Basis.IDENTITY, centro + Vector3(cos(g) * r, y * 0.215, sin(g) * r)))
	mm.instance_count = posti.size()
	var tinte := [Color(0.75, 0.10, 0.08), Color(0.85, 0.62, 0.10), Color(0.10, 0.34, 0.62), Color(0.82, 0.80, 0.74), Color(0.16, 0.50, 0.30)]
	for i in posti.size():
		mm.set_instance_transform(i, posti[i])
		mm.set_instance_color(i, tinte[(i * 3) % 5])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Sfere"
	mi.multimesh = mm
	mi.material_override = lucido
	mi.set_meta(&"trasformazioni", posti)
	n.add_child(mi)
	# la rete: spicchi e paralleli di corda, che si chiudono in cima attorno alla fune
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corda := func(p: Vector3, q: Vector3, r: float) -> void:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = p.distance_to(q) + r
		c.radial_segments = 4
		c.rings = 0
		var y := (q - p).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
		st.append_from(c, 0, Transform3D(Basis(x, y, x.cross(y)), (p + q) * 0.5))
	var punto := func(i: int, k: int) -> Vector3:
		# (k 0 in fondo, 6 il collo della rete)
		var t := k / 6.0
		var ang := lerpf(-PI * 0.5, PI * 0.42, t)
		var g := TAU * i / 10.0 + 0.16 * k
		return centro + Vector3(cos(ang) * cos(g), sin(ang) * 1.08, cos(ang) * sin(g)) * (raggio + 0.003)
	for i in 10:
		for k in 6:
			corda.call(punto.call(i, k), punto.call(i, k + 1), 0.005)
			if k > 0:
				corda.call(punto.call(i, k), punto.call(i + 1, k), 0.004)
		corda.call(punto.call(i, 6), Vector3(0, -0.34, 0), 0.005)
	corda.call(Vector3(0, -0.35, 0), Vector3(0, 0.0, 0), 0.012)
	var rete := MeshInstance3D.new()
	rete.name = "Rete"
	rete.mesh = st.commit()
	var spago := StandardMaterial3D.new()
	spago.albedo_color = Color(0.36, 0.30, 0.22)
	spago.roughness = 0.95
	rete.material_override = spago
	n.add_child(rete)


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or p.global_position.y > -1.5:
		return
	if not spenta:
		_t += delta
		_muovi_pinza()
	piccoli.rosa(4.0 * _stanza.passa if _stanza else 0.0)


## Lei cerca: una volta sola, i premi vicini a te guardano dove sei.
func tradisci() -> void:
	var p := GameState.player
	if _tradito or p == null or not is_instance_valid(p):
		return
	if piccoli.tradisci(p.global_position + Vector3.UP * 1.2) > 3:
		_tradito = true


func save_state() -> Dictionary:
	return {"risolta": risolta, "lui": [parete.lui.x, parete.lui.y]}


func load_state(s: Dictionary) -> void:
	if bool(s.get("risolta", false)) and not risolta:
		risolta = true
		parete._spegni()      # (via anche il peluche che gli faceva da sosia)
		parete.preso = true
		parete.bambino.visible = false
		_apri(false)
