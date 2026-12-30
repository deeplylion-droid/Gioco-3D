class_name LuciSalaRegia
extends Node3D
## La luce della sala principale. Prima del blackout sono le lampade di sempre, tutte, com'erano nella 0.6.1 (SalaDiPrima): qui non si
## tocca niente. Dopo è un'altra stanza: 8 rosse a 30 cm da terra, dietro le cose, e tutto diventa sagoma; la strada la fanno i lumini.
## Lo crea LookSala. Le lampade di ottobre restano tutte appese: qui si decide quali vivono al buio.

## I tubi ancora vivi (numero in sala_luci.glb) e le rosse che restano: quelle sulle uscite.
const NEON_VIVI := [2, 13, 22, 27]
const ROSSE_VIVE := [38, 39, 48, 45, 36]
## Le ombre che non si notano: queste luci stanno contro un muro e davanti non hanno niente.
## (il neon 02, a ovest, l'ombra la tiene: senza, la sua luce attraversa il tubo che corre sotto e lava tutta la parete)
const SENZA_OMBRA := [&"luce_neon_22", &"luce_emergenza_36", &"luce_emergenza_45", &"luce_area_bimbi"]
## Le rosse basse del blackout: dove (a 30 cm da terra) e verso dove guardano; dietro la cosa che diventa sagoma.
const BASSE := [
	# (guarda via da chi entra: verso di lui passava attraverso le pareti della vasca)
	[Vector3(-1.9, 0.3, 8.0), Vector3(0.5, 0.5, 1.5)],        # dietro la vasca di lei, sul bordo della piscina
	[Vector3(9.9, 0.3, -0.6), Vector3(9.2, 1.2, 6.0)],        # dietro lo squalo bagnino
	[Vector3(-18.4, 0.3, 3.0), Vector3(-10.0, 0.6, 5.5)],     # muro ovest, sotto l'insegna
	[Vector3(-16.6, 0.3, -21.6), Vector3(-13.6, 1.5, -13.0)], # sotto la struttura dei bimbi
	[Vector3(-6.2, 0.3, -20.6), Vector3(-3.5, 1.1, -12.0)],   # dietro il polpo
	[Vector3(12.6, 0.3, -20.8), Vector3(10.5, 1.4, -10.0)],   # base della torre degli scivoli
	[Vector3(18.6, 0.3, -9.6), Vector3(12.0, 0.8, -8.0)],     # accanto al portone
	[Vector3(17.9, 0.3, 13.6), Vector3(9.0, 0.6, 12.0)],      # gli sdrai a est
]
## Quanto valgono le basse, nello stesso ordine (0.8.0). Erano tutte uguali e l'occhio non sapeva dove andare: ne chiama una
## sola, quella sotto la struttura dei bimbi, in fondo alla strada che parte dalla serranda; le altre fanno appena la sagoma.
const BASSE_ENERGIE := [9.0, 9.0, 20.0, 48.0, 12.0, 4.0, 5.0, 6.0]
## Chi fa ombra: le tre sulla strada. (Le due tolte alla piscina e allo squalo sono andate alle vetrate.)
const BASSE_OMBRE := [2, 3, 4]
## Le rosse sopra le uscite, dopo il blackout, valgono tanto così.
const USCITE_AL_BUIO := 0.35
## La strada della sala al buio: i lumini da notte in fila, a 45 cm da terra, dalla serranda alla fossa (muro ovest) e poi
## sul muro nord fin verso gli acquari. Al blackout sono già accesi. [dove, verso dove guarda]
const FILA := [
	[Vector3(-19.9, 0.45, 13.5), Vector3.RIGHT], [Vector3(-19.9, 0.45, 10.0), Vector3.RIGHT], [Vector3(-19.9, 0.45, 6.4), Vector3.RIGHT],
	[Vector3(-19.9, 0.45, 2.6), Vector3.RIGHT], [Vector3(-19.9, 0.45, -1.2), Vector3.RIGHT], [Vector3(-19.9, 0.45, -5.0), Vector3.RIGHT],
	[Vector3(-3.0, 0.45, -23.9), Vector3.BACK], [Vector3(1.4, 0.45, -23.9), Vector3.BACK],
]

var _sala: Node3D
var _tempesta: Tempesta
var _spente: Array = []       # [luce, energia di prima, portata di prima]
var _basse: Array[Light3D] = []
var _ombre_tolte: Array[Light3D] = []
var _fila: Array[LuminoNotte] = []
var _vive: Array = []         # [rossa d'uscita, energia di prima, portata di prima]
var _lampade: MeshInstance3D  # le plafoniere della sala sono una mesh sola: quelle morte hanno il vetro spento
var _mesh_di_prima: Mesh
var _mesh_buia: ArrayMesh


func prepara(sala: Node3D, tempesta: Tempesta) -> void:
	_sala = sala
	_tempesta = tempesta
	_costruisci()
	_prepara_vetri()
	RegiaLuce.attiva_cambiata.connect(func(_si: bool) -> void: _applica())
	GameState.luci_cambiate.connect(func(_f) -> void: _applica())
	_applica()
	_metti_fila()


## I lumini della strada. (dopo un fotogramma di fisica: si fissano al muro con un raggio)
func _metti_fila() -> void:
	if not LuminoNotte.attivi:
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for i in FILA.size():
		var l := LuminoNotte.metti(self, FILA[i][0], FILA[i][1], 30 + i)
		if l:
			_fila.append(l)
			SalaDiPrima.nascondi([l], SalaDiPrima.Tempo.BUIO)
	_applica()


func _costruisci() -> void:
	for b in BASSE:
		var l := RegiaLuce.chiave(self, b[0], b[1], ColoriLuce.NAVE, BASSE_ENERGIE[_basse.size()], {"ruolo": &"contro", "cono": 52.0, "portata": 18.0,
				"attenuazione": 0.7, "nebbia": 0.6, "ombra": _basse.size() in BASSE_OMBRE, "priorita": 2})
		l.name = "RossaBassa%d" % _basse.size()
		l.set_meta(&"risveglio_ignora", true)
		l.set_meta(RegiaLuce.STRADA, true)
		_basse.append(l)


func _applica() -> void:
	var si: bool = RegiaLuce.attiva and GameState.luci == GameState.Luci.BLACKOUT
	for l in _basse:
		l.visible = si
	for l in _fila:
		if si and not l.spenta_da_te:
			l.accendi(true)
		elif not si:
			l.spegni()
	if _tempesta:
		# (la luna si vede poco: comandano le rosse basse e i lampi. Prima del blackout è quella della sala, luce_luna)
		_tempesta.energia_luna = 1.5 if si else 0.0
		_tempesta.luce.light_volumetric_fog_energy = 0.5 if si else 1.2
	if si and _spente.is_empty():
		_spegni_le_vecchie()
	elif not si and not _spente.is_empty():
		_riaccendi_le_vecchie()


## I tubi e le rosse che al buio muoiono; quelle sulle uscite restano, più raccolte.
func _spegni_le_vecchie() -> void:
	for n in _sala.find_children("luce_*", "Light3D", true, false):
		var l := n as Light3D
		var nome := String(l.name)
		if l.name in SENZA_OMBRA and l.shadow_enabled:
			_ombre_tolte.append(l)
			l.set_meta(&"grafica_ombra_originale", false)
			l.shadow_enabled = false
		if nome.begins_with("luce_neon") or nome.begins_with("luce_emergenza"):
			RegiaLuce.ruolo(l, &"contro")
		if _muore(nome):
			_spente.append([l, l.light_energy])
			l.set_meta(&"risveglio_ignora", true)
			l.hide()
		elif nome.begins_with("luce_emergenza"):
			# le due della porta sud stanno accanto a chi rientra: più piccole, se no tingono tutto il primo piano
			_vive.append([l, l.light_energy, (l as OmniLight3D).omni_range])
			l.light_energy = (3.0 if nome.get_slice("_", 2).to_int() in [38, 39] else 6.0) * USCITE_AL_BUIO
			(l as OmniLight3D).omni_range = 8.0
	if _mesh_buia:
		_metti_vetri(_mesh_buia)


func _riaccendi_le_vecchie() -> void:
	for l in _ombre_tolte:
		if is_instance_valid(l):
			l.set_meta(&"grafica_ombra_originale", true)
			l.shadow_enabled = true
	_ombre_tolte.clear()
	for v in _vive:
		if is_instance_valid(v[0]):
			v[0].light_energy = v[1]
			v[0].omni_range = v[2]
			v[0].remove_meta(RegiaLuce.RUOLO)
	_vive.clear()
	for s in _spente:
		if is_instance_valid(s[0]):
			s[0].light_energy = s[1]
			s[0].show()
			s[0].remove_meta(&"risveglio_ignora")
			if s[0].has_meta(RegiaLuce.RUOLO):
				s[0].remove_meta(RegiaLuce.RUOLO)
	_spente.clear()
	if _mesh_di_prima:
		_metti_vetri(_mesh_di_prima)


## Le lampade che al blackout si spengono: i tubi e le rosse che non stanno in [constant NEON_VIVI] e [constant ROSSE_VIVE], e la luna
## della sala (da lì in poi la fa Campana).
static func _muore(nome: String) -> bool:
	var numero := nome.get_slice("_", 2).to_int()
	if nome.begins_with("luce_neon"):
		return numero not in NEON_VIVI
	if nome.begins_with("luce_emergenza"):
		return numero not in ROSSE_VIVE
	return nome.begins_with("luce_luna")


## Le plafoniere sono una mesh sola. Al buio fanno luce solo i vetri delle rosse vive: i triangoli emissivi più vicini a una lampada morta
## che a una viva, e tutti quelli bianchi, vanno su un materiale spento. Si prepara entrando (sono 20 mila triangoli), si mette al blackout.
func _prepara_vetri() -> void:
	_lampade = _sala.find_child("sala_lampade", true, false) as MeshInstance3D
	if _lampade == null or _lampade.mesh == null:
		return
	_mesh_di_prima = _lampade.mesh
	var vive := PackedVector3Array()
	var morte := PackedVector3Array()
	for n in _sala.find_children("luce_*", "Light3D", true, false):
		if String(n.name).begins_with("luce_neon") or String(n.name).begins_with("luce_emergenza"):
			(morte if _muore(String(n.name)) else vive).append((n as Node3D).global_position)
	_mesh_buia = ArrayMesh.new()
	var tr := _lampade.global_transform
	for s in _mesh_di_prima.get_surface_count():
		var dati := _mesh_di_prima.surface_get_arrays(s)
		var mat := _lampade.get_active_material(s)
		var b := mat as BaseMaterial3D
		if b == null or not b.emission_enabled or dati[Mesh.ARRAY_INDEX] == null:
			_mesh_buia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
			_mesh_buia.surface_set_material(_mesh_buia.get_surface_count() - 1, mat)
			continue
		var rossa := LookSala._emissione_rossa(b)
		var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
		var gruppi := [PackedInt32Array(), PackedInt32Array()]
		for i in range(0, indici.size(), 3):
			var p := tr * punti[indici[i]]
			gruppi[1 if _distanza(p, morte) < _distanza(p, vive) else 0].append_array(indici.slice(i, i + 3))
		for g in 2:
			if gruppi[g].is_empty():
				continue
			dati[Mesh.ARRAY_INDEX] = gruppi[g]
			_mesh_buia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
			var m: BaseMaterial3D = b
			if g == 1 or not rossa:
				m = b.duplicate()
				m.emission_enabled = false
				if g == 1:
					m.albedo_color = Color(0.22, 0.24, 0.24)
			_mesh_buia.surface_set_material(_mesh_buia.get_surface_count() - 1, m)


func _metti_vetri(m: Mesh) -> void:
	for s in _lampade.get_surface_override_material_count():
		_lampade.set_surface_override_material(s, null)
	_lampade.mesh = m


static func _distanza(p: Vector3, a: PackedVector3Array) -> float:
	var d := INF
	for q in a:
		d = minf(d, p.distance_squared_to(q))
	return d


## Vero se la regia ha spento [param l] (LookSala non la fa più sfarfallare).
func morta(l: Light3D) -> bool:
	return _spente.any(func(s: Array) -> bool: return s[0] == l)
