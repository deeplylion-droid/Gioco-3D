class_name LuciSalaRegia
extends Node3D
## La luce della sala principale: cinque isole e una cupola (docs/visione/reparti/luce.md, 3). La tempesta entra dall'alto e
## respira, le ombre dei costoloni camminano sul pavimento; sotto, solo la lampada di lei, la piscina, l'area dei bimbi, le
## uscite in rosso. Il resto è acqua nera che riflette. Dopo il blackout è un'altra stanza: 8 rosse a 30 cm da terra, dietro
## le cose, e tutto diventa sagoma.
## Lo crea LookSala. Le lampade di ottobre restano tutte appese: qui si decide quali vivono. Con RegiaLuce.attiva = false
## tornano com'erano.

## I tubi ancora vivi (numero in sala_luci.glb) e le rosse che restano: quelle sulle uscite.
const NEON_VIVI := [2, 13, 22, 27]
const ROSSE_VIVE := [38, 39, 48, 45, 36]
## Le luci che in sala costavano senza vedersi: i fari e il controluce della statua che non c'è più, una calda sul muro ovest.
const INUTILI := [&"luce_faro_0", &"luce_faro_1", &"luce_calda_2"]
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
## Le rosse sopra le uscite, dopo il blackout, valgono tanto così rispetto a prima.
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
var _nuove: Array[Light3D] = []
var _basse: Array[Light3D] = []
var _ombre_tolte: Array[Light3D] = []
var _fila: Array[LuminoNotte] = []
var _vive: Array = []         # [rossa d'uscita, energia di prima, portata di prima]
var _lampade: MeshInstance3D  # le plafoniere della sala sono una mesh sola: quelle morte hanno il vetro spento
var _mesh_di_prima: Mesh


func prepara(sala: Node3D, tempesta: Tempesta) -> void:
	_sala = sala
	_tempesta = tempesta
	_costruisci()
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
	_applica()


func _costruisci() -> void:
	# il controluce di lei: dalla cupola a nord, stacca capelli e spalle dal buio
	var k := RegiaLuce.chiave(self, Vector3(-1.6, 7.4, 4.2), Vector3(0, 1.7, 11.8), ColoriLuce.TEMPESTA, 9.0,
			{"ruolo": &"contro", "cono": 13.0, "portata": 13.0, "attenuazione": 0.4, "nebbia": 0.3})
	k.name = "ControluceLei"
	_nuove.append(k)
	for b in BASSE:
		var l := RegiaLuce.chiave(self, b[0], b[1], ColoriLuce.NAVE, BASSE_ENERGIE[_basse.size()], {"ruolo": &"contro", "cono": 52.0, "portata": 18.0,
				"attenuazione": 0.7, "nebbia": 0.6, "ombra": _basse.size() in BASSE_OMBRE, "priorita": 2})
		l.name = "RossaBassa%d" % _basse.size()
		l.set_meta(&"risveglio_ignora", true)
		l.set_meta(RegiaLuce.STRADA, true)
		_basse.append(l)


func _applica() -> void:
	var si: bool = RegiaLuce.attiva
	var buio: bool = GameState.luci == GameState.Luci.BLACKOUT
	for l in _nuove:
		l.visible = si and not buio
	for l in _basse:
		l.visible = si and buio
	for l in _fila:
		if si and buio and not l.spenta_da_te:
			l.accendi(true)
		elif not (si and buio):
			l.spegni()
	if _tempesta:
		# (dopo il blackout la luna si vede meno: comandano le rosse basse e i lampi)
		_tempesta.energia_luna = (1.5 if buio else 2.6) if si else 0.0
		_tempesta.luce.light_volumetric_fog_energy = 0.5 if si else 1.2
	if si and _spente.is_empty():
		_spegni_le_vecchie()
	if si:
		for v in _vive:
			if is_instance_valid(v[0]):
				v[0].light_energy = v[3] * (USCITE_AL_BUIO if buio else 1.0)
	elif not si:
		for l in _ombre_tolte:
			if is_instance_valid(l):
				l.set_meta(&"grafica_ombra_originale", true)
				l.shadow_enabled = true
		_ombre_tolte.clear()
		for v in _vive:
			if is_instance_valid(v[0]):
				v[0].light_energy = v[1]
				v[0].omni_range = v[2]
		_vive.clear()
		for s in _spente:
			if is_instance_valid(s[0]):
				s[0].light_energy = s[1]
				s[0].show()
				s[0].remove_meta(&"risveglio_ignora")
		_spente.clear()
		if _lampade and _mesh_di_prima:
			_lampade.mesh = _mesh_di_prima


## I tubi e le rosse che muoiono, la luna di prima (ora la fa la tempesta), i fari e il controluce della statua che non c'è più.
func _spegni_le_vecchie() -> void:
	for n in _sala.find_children("luce_*", "Light3D", true, false):
		var l := n as Light3D
		var nome := String(l.name)
		var numero := nome.get_slice("_", 2).to_int()
		var muore: bool = l.name in INUTILI
		if l.name in SENZA_OMBRA and l.shadow_enabled:
			_ombre_tolte.append(l)
			l.set_meta(&"grafica_ombra_originale", false)
			l.shadow_enabled = false
		if nome.begins_with("luce_neon"):
			muore = numero not in NEON_VIVI
			RegiaLuce.ruolo(l, &"contro")
		elif nome.begins_with("luce_emergenza"):
			muore = numero not in ROSSE_VIVE
			RegiaLuce.ruolo(l, &"contro")
			if not muore:
				# le due della porta sud stanno accanto a chi entra: più piccole, se no tingono tutto il primo piano
				_vive.append([l, l.light_energy, (l as OmniLight3D).omni_range])
				l.light_energy = 3.0 if numero in [38, 39] else 6.0
				(_vive[-1] as Array).append(l.light_energy)
				(l as OmniLight3D).omni_range = 8.0
		elif nome.begins_with("luce_luna"):
			muore = true
		elif nome == "luce_lampione":
			RegiaLuce.ruolo(l, &"chiave")   # la lampada calda su di lei: piena, la prima cosa che si guarda
		if muore:
			_spente.append([l, l.light_energy])
			l.set_meta(&"risveglio_ignora", true)
			l.hide()
	_vetri_spenti()


## Il vetro delle lampade morte non fa più luce: i triangoli emissivi della mesh più vicini a una lampada morta che a una viva
## vanno su un materiale spento.
func _vetri_spenti() -> void:
	# (i fari della statua non fanno più luce: si spegne anche il vetro)
	for n in _sala.find_children("det_faro*", "MeshInstance3D", true, false):
		var faro := n as MeshInstance3D
		for s in faro.get_surface_override_material_count():
			var v := faro.get_active_material(s) as BaseMaterial3D
			if v and v.emission_enabled:
				var spento := v.duplicate() as BaseMaterial3D
				spento.emission_enabled = false
				spento.albedo_color = Color(0.22, 0.24, 0.24)
				spento.cull_mode = BaseMaterial3D.CULL_BACK
				faro.set_surface_override_material(s, spento)
	_lampade = _sala.find_child("sala_lampade", true, false) as MeshInstance3D
	if _lampade == null or _lampade.mesh == null:
		return
	_mesh_di_prima = _lampade.mesh
	var vive := PackedVector3Array()
	var morte := PackedVector3Array()
	for n in _sala.find_children("luce_*", "Light3D", true, false):
		if String(n.name).begins_with("luce_neon") or String(n.name).begins_with("luce_emergenza"):
			(morte if morta(n) else vive).append((n as Node3D).global_position)
	var nuova := ArrayMesh.new()
	var tr := _lampade.global_transform
	for s in _mesh_di_prima.get_surface_count():
		var dati := _mesh_di_prima.surface_get_arrays(s)
		var mat := _lampade.get_active_material(s)
		var b := mat as BaseMaterial3D
		if b == null or not b.emission_enabled or dati[Mesh.ARRAY_INDEX] == null:
			nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
			nuova.surface_set_material(nuova.get_surface_count() - 1, mat)
			continue
		# (un vetro acceso non ha bisogno dei colori dei vertici: senza, usa uno shader che la sala ha già)
		b.vertex_color_use_as_albedo = false
		var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
		var gruppi := [PackedInt32Array(), PackedInt32Array()]
		for i in range(0, indici.size(), 3):
			var p := tr * punti[indici[i]]
			var g := 1 if _distanza(p, morte) < _distanza(p, vive) else 0
			gruppi[g].append_array(indici.slice(i, i + 3))
		for g in 2:
			if gruppi[g].is_empty():
				continue
			dati[Mesh.ARRAY_INDEX] = gruppi[g]
			nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
			var m: BaseMaterial3D = b
			if g == 1:
				m = b.duplicate()
				m.emission_enabled = false
				m.albedo_color = Color(0.22, 0.24, 0.24)
			nuova.surface_set_material(nuova.get_surface_count() - 1, m)
	for s in _lampade.get_surface_override_material_count():
		_lampade.set_surface_override_material(s, null)
	_lampade.mesh = nuova


static func _distanza(p: Vector3, a: PackedVector3Array) -> float:
	var d := INF
	for q in a:
		d = minf(d, p.distance_squared_to(q))
	return d


## Vero se la regia ha spento [param l] (LookSala non la fa più sfarfallare).
func morta(l: Light3D) -> bool:
	return RegiaLuce.attiva and _spente.any(func(s: Array) -> bool: return s[0] == l)
