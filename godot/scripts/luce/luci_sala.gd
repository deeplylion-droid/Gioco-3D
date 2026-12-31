class_name LuciSalaRegia
extends Node3D
## La luce della sala principale, in tre tempi (SalaDiPrima). Chi entra trova le lampade di sempre, tutte: qui non si tocca niente.
## Superata la vasca i tubi e le rosse di troppo muoiono uno alla volta, mai mentre li guardi: restano quattro tubi e cinque rosse, e la sala
## si fa buia alle spalle. Dopo il blackout è un'altra stanza: 8 rosse a 30 cm da terra, dietro le cose, e tutto diventa sagoma; la strada
## la fanno i lumini. Ripartendo da dopo, subito.
## Lo crea LookSala. Le lampade di ottobre restano tutte appese: qui si decide quali vivono.

## I tubi ancora vivi (numero in sala_luci.glb) e le rosse che restano: quelle sulle uscite.
const NEON_VIVI := [2, 13, 22, 27]
const ROSSE_VIVE := [38, 39, 48, 45, 36]
## Superata la vasca: quanto passa fra una lampada che muore e la prossima (s, da e a), e quanto ci mette. Senza lampi e senza suoni suoi: si
## abbassa, e col suo ronzio finisce. Una alla volta, e solo finché non la guardi: se ti volti resta com'è, e finisce quando guardi altrove.
static var muore_ogni := Vector2(2.0, 5.0)
static var muore_in := 1.8
## Attorno a una lampada (m): se questa scatola si vede, la lampada è inquadrata.
const ATTORNO := Vector3(1.8, 0.8, 1.8)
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
var _buia := false
var _da_spegnere: Array[Light3D] = []
var _ora: Array = []          # quella che sta morendo: [luce, energia di prima, quanto ne resta (1-0)]
var _fra := 0.0
var _lampade: MeshInstance3D  # le plafoniere della sala: qui restano i vetri accesi, i ferri stanno a parte (_prepara_vetri)
var _vetri: Array = []        # di ogni superficie accesa: [dati, acceso, spento, è rossa, {nome della lampada: i suoi triangoli}]


func prepara(sala: Node3D, tempesta: Tempesta) -> void:
	_sala = sala
	_tempesta = tempesta
	_costruisci()
	_prepara_vetri()
	RegiaLuce.attiva_cambiata.connect(func(_si: bool) -> void: _applica())
	GameState.luci_cambiate.connect(func(_f) -> void: _applica())
	_applica()
	_metti_fila()
	if RegiaLuce.attiva and is_instance_valid(SalaDiPrima.attuale):      # (nello spot no: lì la sala è quella di vent'anni prima)
		SalaDiPrima.aspetta(self, SalaDiPrima.Tempo.PISCINA, _comincia_a_spegnere.bind(SalaDiPrima.adesso() >= SalaDiPrima.Tempo.PISCINA))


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
	if si and not _buia:
		_buia = true
		_spegni_le_vecchie()
	elif not si and _buia:
		_buia = false
		_riaccendi_le_vecchie()


# --- Superata la vasca -------------------------------------------------------------------------

## [param subito]: si riparte da dopo, sono già spente.
func _comincia_a_spegnere(subito: bool) -> void:
	for n in _sala.find_children("luce_*", "Light3D", true, false):
		if _muore(String(n.name)) and not n is DirectionalLight3D and not morta(n as Light3D):
			_da_spegnere.append(n)
	if subito:
		spegni_subito()
	_fra = muore_ogni.x


## Quelle che restano, tutte adesso: si riparte da dopo (e gli scatti).
func spegni_subito() -> void:
	_finisci()
	for l in _da_spegnere:
		_muori(l)
	_da_spegnere.clear()
	_metti_vetri()


func _ready() -> void:
	process_priority = SalaDiPrima.DOPO_LA_CAMERA


func _process(delta: float) -> void:
	if GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO or _da_spegnere.is_empty() and _ora.is_empty():
		return
	_fra -= delta
	if not _ora.is_empty():
		_cala(delta)
	elif _fra <= 0.0:
		var l := _alle_spalle()
		if l == null:
			_fra = 0.25
			return
		_da_spegnere.erase(l)
		l.set_meta(&"muore_piano", true)         # (Audio: il suo ronzio scende con lei, senza il clic)
		_ora = [l, l.light_energy, 1.0]          # (da qui LookSala non la fa più sfarfallare)
		_fra = randf_range(muore_ogni.x, muore_ogni.y)


func _cala(delta: float) -> void:
	var l: Light3D = _ora[0]
	if _inquadrata(l):
		return
	_ora[2] = move_toward(_ora[2], 0.0, delta / muore_in)
	l.light_energy = _ora[1] * smoothstep(0.0, 1.0, _ora[2])
	if _ora[2] <= 0.0:
		_finisci()


func _finisci() -> void:
	if _ora.is_empty():
		return
	var l: Light3D = _ora[0]
	_spente.append([l, _ora[1]])
	_ora = []
	_muori(l)
	_metti_vetri()


## Nell'inquadratura, anche se in mezzo c'è un muro o una colonna: a un passo di distanza può non esserci più.
static func _inquadrata(l: Light3D) -> bool:
	return Vista.vede_scatola(AABB(l.global_position - ATTORNO * 0.5, ATTORNO), null, Vista.MARGINE, false)


## Fra quelle che devono morire, la più lontana dallo sguardo; null se si vedono tutte.
func _alle_spalle() -> Light3D:
	var cam := Vista.camera()
	if cam == null:
		return null
	var fila := _da_spegnere.map(func(l: Light3D) -> Array:
		return [cam.global_position.direction_to(l.global_position).dot(-cam.global_basis.z), l])
	fila.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for f: Array in fila.slice(0, 6):      # (se si vedono le sei più alle spalle, si vedono tutte)
		if not _inquadrata(f[1]):
			return f[1]
	return null


## La lampada [param l] è morta: spenta e basta, anche per il risveglio e per il lampo delle pompe.
func _muori(l: Light3D) -> void:
	if not morta(l):
		_spente.append([l, l.light_energy])
	l.set_meta(&"risveglio_ignora", true)
	l.hide()


# --- Il blackout -------------------------------------------------------------------------------

## I tubi e le rosse che al buio muoiono; quelle sulle uscite restano, più raccolte.
func _spegni_le_vecchie() -> void:
	_finisci()
	_da_spegnere.clear()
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
			_muori(l)
		elif nome.begins_with("luce_emergenza"):
			# le due della porta sud stanno accanto a chi rientra: più piccole, se no tingono tutto il primo piano
			_vive.append([l, l.light_energy, (l as OmniLight3D).omni_range])
			l.light_energy = (3.0 if nome.get_slice("_", 2).to_int() in [38, 39] else 6.0) * USCITE_AL_BUIO
			(l as OmniLight3D).omni_range = 8.0
	_metti_vetri()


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
	_metti_vetri()


## Le lampade che si spengono: i tubi e le rosse che non stanno in [constant NEON_VIVI] e [constant ROSSE_VIVE], e la luna
## della sala (dal blackout la fa Campana).
static func _muore(nome: String) -> bool:
	var numero := nome.get_slice("_", 2).to_int()
	if nome.begins_with("luce_neon"):
		return numero not in NEON_VIVI
	if nome.begins_with("luce_emergenza"):
		return numero not in ROSSE_VIVE
	return nome.begins_with("luce_luna")


# --- I vetri -----------------------------------------------------------------------------------

## Le plafoniere sono una mesh sola. Entrando si divide: i ferri in una sorella che non cambia più, e in quella delle lampade solo i vetri
## accesi, coi triangoli di ognuna a parte. (I vetri non fanno ombra: se cambia una mesh che la fa, il motore rifà quelle di tutta la sala.)
func _prepara_vetri() -> void:
	_lampade = _sala.find_child("sala_lampade", true, false) as MeshInstance3D
	var intera := _lampade.mesh as ArrayMesh if _lampade else null
	if intera == null:
		return
	var tubi := {}
	var rosse := {}
	for n in _sala.find_children("luce_*", "Light3D", true, false):
		var qui := _lampade.global_transform.affine_inverse() * (n as Node3D).global_position
		if String(n.name).begins_with("luce_neon"):
			tubi[String(n.name)] = qui
		elif String(n.name).begins_with("luce_emergenza"):
			rosse[String(n.name)] = qui
	var ferri := ArrayMesh.new()
	var tubo_morto: BaseMaterial3D
	for s in intera.get_surface_count():
		var dati := intera.surface_get_arrays(s)
		var m := _lampade.get_active_material(s)
		var b := m as BaseMaterial3D
		# (stesso formato della mesh importata: le pipeline sono le sue)
		var stretta: int = intera.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		if b == null or not b.emission_enabled or dati[Mesh.ARRAY_INDEX] == null:
			ferri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati, [], {}, stretta)
			ferri.surface_set_material(ferri.get_surface_count() - 1, m)
			if b and b.resource_name == "M_amb_neon_spento":
				tubo_morto = b
			continue
		var rossa := LookSala._emissione_rossa(b)
		_vetri.append([dati, b, null, rossa, _per_lampada(dati, rosse if rossa else tubi), stretta])
	for v: Array in _vetri:
		v[2] = tubo_morto
		if v[3] or tubo_morto == null:
			v[2] = v[1].duplicate()
			v[2].emission_enabled = false
			v[2].albedo_color = Color(0.22, 0.24, 0.24)
	var f := MeshInstance3D.new()
	f.name = "sala_lampade_ferri"
	f.mesh = ferri
	f.transform = _lampade.transform
	for come: StringName in [&"cast_shadow", &"gi_mode", &"layers", &"visibility_range_end", &"ignore_occlusion_culling"]:
		f.set(come, _lampade.get(come))
	_lampade.add_sibling(f)
	_lampade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (tutti spenti, su un nodo nascosto: shader e pipeline sono pronti prima che muoia la prima)
	var pronti := MeshInstance3D.new()
	pronti.name = "sala_lampade_spente"
	pronti.visible = false
	pronti.mesh = _vetri_senza(tubi.merged(rosse), true)
	f.add_child(pronti)
	_metti_vetri()


## I triangoli di ogni lampada di [param quali] (nome -> dove sta): nome -> indici. (Stanno in fila per lampada: quasi sempre è quella del
## triangolo prima.)
static func _per_lampada(dati: Array, quali: Dictionary) -> Dictionary:
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var out := {}
	for nome: String in quali:
		out[nome] = PackedInt32Array()
	var ultima := ""
	for i in range(0, indici.size(), 3):
		var p := punti[indici[i]]
		if ultima == "" or p.distance_squared_to(quali[ultima]) > 1.2:
			var d := INF
			for nome: String in quali:
				var q := p.distance_squared_to(quali[nome])
				if q < d:
					d = q
					ultima = nome
		out[ultima].append_array(indici.slice(i, i + 3))      # (senza «as»: farebbe una copia)
	return out


## La mesh dei vetri con quelli di [param morte] spenti; con [param tutti_i_tubi] anche quelli dei tubi vivi.
func _vetri_senza(morte: Dictionary, tutti_i_tubi: bool) -> ArrayMesh:
	var m := ArrayMesh.new()
	for v: Array in _vetri:
		var gruppi := [PackedInt32Array(), PackedInt32Array()]
		for nome: String in v[4]:
			gruppi[1 if morte.has(nome) or (tutti_i_tubi and not v[3]) else 0].append_array(v[4][nome])
		var dati: Array = v[0]
		for g in 2:
			if gruppi[g].is_empty():
				continue
			dati[Mesh.ARRAY_INDEX] = gruppi[g]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati, [], {}, v[5])
			m.surface_set_material(m.get_surface_count() - 1, v[1 + g])
	return m


## Il vetro delle lampade morte è spento; dopo il blackout quello di tutti i tubi.
func _metti_vetri() -> void:
	if _lampade == null or _vetri.is_empty():
		return
	var morte := {}
	for s: Array in _spente:
		if is_instance_valid(s[0]):
			morte[String((s[0] as Node).name)] = true
	for s in _lampade.get_surface_override_material_count():
		_lampade.set_surface_override_material(s, null)
	_lampade.mesh = _vetri_senza(morte, _buia)


## Vero se la regia ha spento [param l], o la sta spegnendo (LookSala non la fa più sfarfallare).
func morta(l: Light3D) -> bool:
	return not _ora.is_empty() and _ora[0] == l or _spente.any(func(s: Array) -> bool: return s[0] == l)
