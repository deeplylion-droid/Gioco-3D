extends Node
## Autoload "RegiaLuce": il banco luci, uno solo per tutto il gioco. È l'unico che scrive esposizione, contrasto dell'AgX,
## luce ambiente, densità della nebbia e fuoco lontano. Guarda in quale ZonaLuce è la camera e sfuma verso la sua
## SchedaLuce. Dove non c'è una ZonaLuce non tocca niente: resta tutto com'era.
##
## Per le squadre delle zone:
##   add_child(ZonaLuce.nuova(&"infermeria", AABB(...)))            # più le schede in scripts/luce/schede/
##   var k := RegiaLuce.chiave(self, da, mira, ColoriLuce.TEMPESTA, 20.0, {"sagoma": &"croce_oblo", "cono": 28.0})
##   RegiaLuce.ruolo(lampada, &"pratica")                           # ogni luce ha un ruolo
##   RegiaLuce.area(self, Vector2(1.2, 0.8), ColoriLuce.NEON, 2.0)  # schermi e vasche: al preset basso uno spot largo
## Per la regia:
##   RegiaLuce.imposta_stato(&"sala", &"nera")                      # &"" = tutto il gioco; torna con &""
##   RegiaLuce.spegni_fila(&"neon_corridoio", 0.4)                  # muoiono una alla volta, da lontano verso di te
##   RegiaLuce.fissa(scheda, 2.0) / RegiaLuce.libera(2.0)           # una scheda per una scena
## Per la post-camera e i menu:
##   RegiaLuce.imposta_fattore(&"pupilla", 1.2)                     # moltiplica l'esposizione; 1 la toglie
##   RegiaLuce.buio = 1.2                                           # la manopola: più di 1 più buio, meno di 1 più chiaro
## Ruoli: chiave, contro, accento (le luci della regia, piene) e pratica (le lampade che si vedono: restano al 40% come
## le vuole l'autore, VarianteLuci).

## È cambiata la scheda verso cui si va ([param zona] vuota: nessuna).
signal scheda_cambiata(zona: StringName, stato: StringName)
## Una lampada è morta o si è riaccesa (spegni_fila, riaccendi_fila): l'audio ci mette il relè.
signal lampada_spenta(luce: Node3D, dove: Vector3)
signal lampada_accesa(luce: Node3D, dove: Vector3)
## Si è passati alla luce di ieri o a quella nuova (i Look delle zone rimettono le loro lampade).
signal attiva_cambiata(si: bool)

const RUOLO := &"ruolo_luce"
const RUOLI: Array[StringName] = [&"chiave", &"contro", &"accento", &"pratica"]
## La meta delle lampade che fanno vedere la strada: spegni_fila non le tocca mai.
const STRADA := &"luce_strada"
const IMPOSTAZIONE_BUIO := "gioco/buio"
## I secondi della sfumata fra due schede, e verso il buio (l'occhio ci mette di più).
const SFUMA := 2.0
const SFUMA_BUIO := 3.0
## Oltre questo spostamento della camera in un fotogramma è un salto: la scheda nuova vale subito.
const SALTO := 3.0
## Le luci che un VoxelGI può contare: il motore ne tiene 32, e con una di più il rimbalzo di tutte crolla. Le altre escono
## dal rimbalzo (restano accese): prima le meno importanti.
const LUCI_NEL_RIMBALZO := 28
const OGNI_CONTO := 0.5
const CIELO := preload("res://scripts/luce/ambiente_direzionale.gdshader")

## Falso: tutto torna com'era prima di RegiaLuce.
var attiva := true:
	set(v):
		attiva = v
		if not v:
			_rimetti_tutto()
			_scheda_ora = null
			_verso = null
			_grado = &""
			LutViva.grado(&"")
		if Grafica.nebbia_viola:
			Grafica.nebbia_viola.colore_di_ieri(not v)
			Grafica.nebbia_viola.imposta_forza(1.0)
		attiva_cambiata.emit(v)
## La manopola «Buio»: 1 com'è pensato, di più più buio.
var buio := 1.0
## La zona e lo stato di adesso.
var zona: StringName = &""
var stato: StringName = &"viva"

## La tempesta, una per tutta la nave: luna, respiro, lampo.
var tempesta: TempestaNave
## I lumini da notte di lei: quale si accende e quando.
var lumini: GuidaLumini

var _stati := {}                 # zona -> stato chiesto (&"" vale per tutte)
var _fattori := {}
var _fissa: SchedaLuce
var _ora := SchedaLuce.new()     # quella che si vede
var _da := SchedaLuce.new()
var _con_lei := SchedaLuce.new()
var _grado: StringName = &""
var _scheda_ora: SchedaLuce      # _ora, o null se non si governa niente
var _verso: SchedaLuce
var _via := false                # si sta tornando ai valori dell'ambiente, poi si lascia
var _k := 1.0
var _durata := SFUMA
var _durata_chiesta := -1.0
var _ultima_pos := Vector3.INF
var _ultima_cam := 0
var _basi := {}                  # Environment o CameraAttributes (instance id) -> [oggetto, valori di prima]
var _rimbalzi: Array[VoxelGI] = []
var _prossimo_rimbalzo := 0
var _t_conto := 0.0
var _sfoltite := {}              # luce (instance id) -> [il suo light_bake_mode di prima, chi l'ha esclusa]
var _spente := {}                # luce (instance id) -> [energia, visibile]


func _enter_tree() -> void:
	tempesta = TempestaNave.new()
	add_child(tempesta)
	lumini = GuidaLumini.new()
	lumini.name = "Lumini"
	add_child(lumini)


func _ready() -> void:
	process_priority = 1000      # dopo tutti
	process_mode = Node.PROCESS_MODE_ALWAYS
	buio = float(ProjectSettings.get_setting(IMPOSTAZIONE_BUIO, 1.0))
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is VoxelGI:
			_rimbalzi.append(n as VoxelGI)
			_t_conto = 0.0)


# --- Schede e stati ----------------------------------------------------------------------------

## La scheda che si vede adesso (già sfumata), o null se la camera non è in nessuna zona. Solo da leggere.
func scheda() -> SchedaLuce:
	return _scheda_ora


## Mette una zona (o tutte, con &"") nello stato [param nuovo]; &"" torna a seguire GameState.luci (prima del risveglio
## "viva", il flash "festa", il blackout "morta"). [param durata] in secondi; -1: quella di serie; 0: subito.
func imposta_stato(quale_zona: StringName, nuovo: StringName, durata := -1.0) -> void:
	if nuovo == &"":
		_stati.erase(quale_zona)
	else:
		_stati[quale_zona] = nuovo
	_durata_chiesta = durata


## Lo stato di una zona adesso.
func stato_di(quale_zona: StringName) -> StringName:
	if _stati.has(quale_zona):
		return _stati[quale_zona]
	if _stati.has(&""):
		return _stati[&""]
	match GameState.luci:
		GameState.Luci.FLASH:
			return &"festa"
		GameState.Luci.BLACKOUT:
			return &"morta"
	return &"viva"


## Una scheda per una scena, dovunque sia la camera, finché non si chiama [method libera].
func fissa(quale: SchedaLuce, durata := SFUMA) -> void:
	_fissa = quale
	_durata_chiesta = durata


func libera(durata := SFUMA) -> void:
	_fissa = null
	_durata_chiesta = durata


## Un moltiplicatore dell'esposizione per nome (la pupilla, una cinematica). A 1 si toglie.
func imposta_fattore(nome: StringName, valore: float) -> void:
	if is_equal_approx(valore, 1.0):
		_fattori.erase(nome)
	else:
		_fattori[nome] = maxf(valore, 0.0)


## Il guadagno della scheda di adesso per un ruolo (lo legge VarianteLuci quando disegna).
func guadagno(quale_ruolo: StringName) -> float:
	return ContiScheda.guadagno(_scheda_ora, quale_ruolo) if _scheda_ora else 1.0


# --- Luci --------------------------------------------------------------------------------------

## Dà un ruolo a una luce. Chiave, contro e accento non passano dal 40% delle lampade bianche; l'accento e tutte quelle
## con [param nel_rimbalzo] falso non entrano nel VoxelGI (ne tiene 32: oltre, il rimbalzo di tutte crolla).
func ruolo(luce: Light3D, quale: StringName, nel_rimbalzo := true) -> Light3D:
	assert(quale in RUOLI)
	luce.set_meta(RUOLO, quale)
	if quale == &"accento" or not nel_rimbalzo:
		luce.light_bake_mode = Light3D.BAKE_DISABLED
	return luce


## La chiave (o un controluce): uno spot con l'ombra, da [param pos] verso [param mira], nello spazio di [param padre].
## Opzioni: sagoma (nome di SagomeLuce), cono (gradi, 30), portata (m, 1,6 volte la distanza dalla mira), attenuazione (0,8),
## nebbia (0: niente raggio nell'aria), morbida (grandezza della sorgente, 0,05), ruolo (&"chiave"), ombra (true).
func chiave(padre: Node, pos: Vector3, mira: Vector3, colore: Color, energia: float, opz := {}) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.light_color = colore
	s.light_energy = energia
	s.spot_range = opz.get("portata", maxf(pos.distance_to(mira) * 1.6, 4.0))
	s.spot_angle = opz.get("cono", 30.0)
	s.spot_attenuation = opz.get("attenuazione", 0.8)
	s.spot_angle_attenuation = 0.6
	s.light_size = opz.get("morbida", 0.05)
	s.light_volumetric_fog_energy = opz.get("nebbia", 0.0)
	s.shadow_enabled = opz.get("ombra", true)
	s.shadow_bias = 0.03
	s.set_meta(&"grafica_priorita_ombra", int(opz.get("priorita", 1)))
	if opz.has("sagoma"):
		s.light_projector = SagomeLuce.dai(opz["sagoma"])
	ruolo(s, opz.get("ruolo", &"chiave"))
	padre.add_child(s)
	s.position = pos
	var su := Vector3.UP if absf((mira - pos).normalized().y) < 0.99 else Vector3.BACK
	s.basis = Basis.looking_at(mira - pos, su)
	return s


## Una luce da una superficie (schermo, vasca colorata), larga [param misura] metri, che guarda verso il suo -Z. Al preset
## basso è uno spot largo.
func area(padre: Node, misura: Vector2, colore: Color, energia: float, portata := 5.0, quale := &"accento") -> Light3D:
	var l: Light3D
	if String(Grafica.valore("preset")) == "basso":
		var s := SpotLight3D.new()
		s.spot_angle = 65.0
		s.spot_range = portata
		l = s
	else:
		var a := AreaLight3D.new()
		a.area_size = misura
		a.area_range = portata
		l = a
	l.light_color = colore
	l.light_energy = energia
	l.light_volumetric_fog_energy = 0.0
	ruolo(l, quale)
	padre.add_child(l)
	return l


## Le lampade del gruppo [param gruppo] muoiono una alla volta, ogni [param passo] secondi, dalla più lontana verso di te
## (o al contrario). Nel gruppo ci stanno Light3D o nodi con le luci dentro (Neon). Mai quelle con la meta
## [constant STRADA]. Restituisce quanti secondi dura.
func spegni_fila(gruppo: StringName, passo := 0.35, verso_di_te := true) -> float:
	var fila := _fila(gruppo, verso_di_te)
	fila = fila.filter(func(n: Node3D) -> bool: return not n.get_meta(STRADA, false))
	for i in fila.size():
		_dopo(passo * i, _spegni_una.bind(fila[i].get_instance_id()))
	return passo * fila.size()


## Il contrario, dalla più vicina.
func riaccendi_fila(gruppo: StringName, passo := 0.2) -> float:
	var fila := _fila(gruppo, false)
	for i in fila.size():
		_dopo(passo * i, _riaccendi_una.bind(fila[i].get_instance_id()))
	return passo * fila.size()


func _dopo(s: float, cosa: Callable) -> void:
	if s <= 0.0:
		cosa.call()
	else:
		get_tree().create_timer(s, false).timeout.connect(cosa)


func _fila(gruppo: StringName, lontane_prima: bool) -> Array:
	var cam := get_viewport().get_camera_3d()
	var da := cam.global_position if cam else Vector3.ZERO
	var fila := get_tree().get_nodes_in_group(gruppo).filter(func(n: Node) -> bool: return n is Node3D)
	fila.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		var da_a := a.global_position.distance_squared_to(da)
		var da_b := b.global_position.distance_squared_to(da)
		return da_a > da_b if lontane_prima else da_a < da_b)
	return fila


func _spegni_una(id: int) -> void:
	var n := instance_from_id(id) as Node3D
	if n == null or _spente.has(id):
		return
	_spente[id] = []
	if n.has_method(&"spegni"):
		n.call(&"spegni")
	else:
		for l in _luci_di(n):
			_spente[id].append([l, l.light_energy, l.visible])
			# un colpo più forte, poi muore; l'invisibile lascia libero il posto nel rimbalzo
			var t := l.create_tween()
			t.tween_property(l, ^"light_energy", l.light_energy * 1.6, 0.04)
			t.tween_property(l, ^"light_energy", 0.0, 0.18)
			t.tween_callback(l.hide)
	lampada_spenta.emit(n, n.global_position)


func _riaccendi_una(id: int) -> void:
	var n := instance_from_id(id) as Node3D
	if n == null or not _spente.has(id):
		return
	if n.has_method(&"accendi"):
		n.call(&"accendi")
	for s in _spente[id]:
		if is_instance_valid(s[0]):
			var l: Light3D = s[0]
			l.visible = s[2]
			l.create_tween().tween_property(l, ^"light_energy", s[1], 0.12)
	_spente.erase(id)
	lampada_accesa.emit(n, n.global_position)


static func _luci_di(n: Node3D) -> Array[Light3D]:
	var out: Array[Light3D] = []
	if n is Light3D:
		out.append(n)
	for l in n.find_children("*", "Light3D", true, false):
		out.append(l as Light3D)
	return out


# --- Il rimbalzo -------------------------------------------------------------------------------

## Le luci accese che toccano [param gi], dalla più importante: quelle nel rimbalzo e, con [param tutte], anche le escluse.
func luci_nel_volume(gi: VoxelGI, tutte := false) -> Array[Light3D]:
	var scatola := gi.global_transform * AABB(-gi.size * 0.5, gi.size)
	var pesi := {}
	var out: Array[Light3D] = []
	for l in LuciBianche.luci():
		if not is_instance_valid(l) or not l.is_inside_tree() or not l.is_visible_in_tree():
			continue
		if l.light_bake_mode == Light3D.BAKE_DISABLED:
			# (esclusa da un altro volume: lì conta di più tenerla fuori che qui dentro)
			if not tutte or _sfoltite.get(l.get_instance_id(), [0, 0])[1] != gi.get_instance_id():
				continue
		var r := 0.0
		if l is DirectionalLight3D:
			pesi[l] = INF
		else:
			r = l.get_param(Light3D.PARAM_RANGE)
			var vicino := l.global_position.clamp(scatola.position, scatola.end)
			if vicino.distance_to(l.global_position) > r:
				continue
			pesi[l] = l.light_energy * l.light_color.get_luminance() * r * r
			if l.has_meta(RUOLO):
				pesi[l] *= 1000.0 if l.get_meta(RUOLO) == &"chiave" else 100.0 if l.get_meta(RUOLO) == &"contro" else 1.0
		out.append(l)
	out.sort_custom(func(a: Light3D, b: Light3D) -> bool: return pesi[a] > pesi[b])
	return out


## Le luci e gli ambienti del livello di prima (a ogni morte il livello si ricarica) escono dagli elenchi.
func _dimentica_liberate() -> void:
	for id in _sfoltite.keys():
		if not is_instance_id_valid(id):
			_sfoltite.erase(id)
	for id in _spente.keys():
		if not is_instance_id_valid(id):
			_spente.erase(id)
	for id in _basi.keys():
		# (2: l'elenco e questa variabile; nessun altro lo usa più)
		var o: RefCounted = _basi[id][0]
		if o.get_reference_count() <= 2:
			_basi.erase(id)


## Lascia nel rimbalzo di [param gi] solo le [constant LUCI_NEL_RIMBALZO] luci più importanti.
func sfoltisci(gi: VoxelGI) -> void:
	var l := luci_nel_volume(gi, true)
	for i in l.size():
		var id := l[i].get_instance_id()
		if i >= LUCI_NEL_RIMBALZO:
			if not _sfoltite.has(id):
				_sfoltite[id] = [l[i].light_bake_mode, gi.get_instance_id()]
				l[i].light_bake_mode = Light3D.BAKE_DISABLED
		elif _sfoltite.has(id):
			l[i].light_bake_mode = _sfoltite[id][0]
			_sfoltite.erase(id)


func _conta_luci(delta: float, pos: Vector3) -> void:
	_t_conto -= delta
	if _t_conto > 0.0:
		return
	_t_conto = OGNI_CONTO
	_dimentica_liberate()
	if _rimbalzi.is_empty():
		return
	_prossimo_rimbalzo = (_prossimo_rimbalzo + 1) % _rimbalzi.size()
	var gi: Variant = _rimbalzi[_prossimo_rimbalzo]
	if not is_instance_valid(gi) or not (gi as VoxelGI).is_inside_tree():
		_rimbalzi.remove_at(_prossimo_rimbalzo)
	elif (gi as VoxelGI).is_visible_in_tree() and ((gi as VoxelGI).to_local(pos).abs() - (gi as VoxelGI).size * 0.5).clamp(Vector3.ZERO, Vector3.INF).length() < 20.0:
		sfoltisci(gi)


# --- Ogni fotogramma ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not attiva:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var pos := cam.global_position
	var salto := _ultima_pos == Vector3.INF or cam.get_instance_id() != _ultima_cam or pos.distance_to(_ultima_pos) > SALTO
	_ultima_pos = pos
	_ultima_cam = cam.get_instance_id()
	_conta_luci(delta, pos)
	var env := _environment(cam)
	if env == null:
		return
	_scegli(pos, env, salto)
	if _scheda_ora == null:
		return
	if _k < 1.0:
		_k = minf(_k + delta / maxf(_durata, 0.001), 1.0)
		if _verso:
			ContiScheda.mischia(_ora, _da, _verso, smoothstep(0.0, 1.0, _k))
	elif _via:
		_rimetti_tutto()
		_scheda_ora = null
		_verso = null
		_via = false
		return
	else:
		ContiScheda.copia(_ora, _verso)
	_scheda_ora = _ora
	var z := _zona_di(pos) if _fissa == null else null
	var lei: SchedaLuce = z.scheda(&"lei") if z else null
	if lei and LuceDiLei.vicinanza > 0.0:
		ContiScheda.mischia(_con_lei, _ora, lei, LuceDiLei.vicinanza * LuceDiLei.vicinanza)
		_scheda_ora = _con_lei
	_scrivi(env, _attributi(cam), _scheda_ora)


## La scheda giusta per dove sta la camera, e la sfumata per arrivarci.
func _scegli(pos: Vector3, env: Environment, salto: bool) -> void:
	var nuova := _fissa
	var nome: StringName = &""
	var st: StringName = &""
	if nuova == null:
		var z := _zona_di(pos)
		if z:
			nome = z.zona
			st = stato_di(nome)
			nuova = z.scheda(st)
	var cambio := nome != zona or st != stato
	zona = nome
	stato = st
	if nuova == null:
		if _scheda_ora == null or (_via and not salto):
			return
		# fuori da ogni zona: si torna ai valori dell'ambiente, e poi si lascia
		_parti(_base_di(env), 0.0 if salto else SFUMA)
		_via = true
	elif nuova != _verso:
		if _scheda_ora == null:
			ContiScheda.copia(_ora, _base_di(env))
			_scheda_ora = _ora
		_via = false
		var d := _durata_chiesta
		if d < 0.0:
			d = SFUMA_BUIO if ContiScheda.peso(nuova) < ContiScheda.peso(_ora) else SFUMA
			if st == &"festa":
				d = 0.05
		_parti(nuova, 0.0 if salto else d)
	_durata_chiesta = -1.0
	if cambio:
		scheda_cambiata.emit(zona, stato)


func _parti(verso: SchedaLuce, durata: float) -> void:
	ContiScheda.copia(_da, _ora)
	_verso = verso
	# la gradazione della post-camera segue la scheda, coi suoi stessi secondi (vuota: sceglie da sé, come prima)
	if verso.grado != _grado:
		_grado = verso.grado
		if LutViva.attiva and (_grado == &"" or LutViva.attiva._gradi.has(_grado)):
			LutViva.grado(_grado, maxf(durata, 0.01))
	_durata = durata
	_k = 0.0


func _zona_di(pos: Vector3) -> ZonaLuce:
	var scelta: ZonaLuce = null
	for n in get_tree().get_nodes_in_group(ZonaLuce.GRUPPO):
		var z := n as ZonaLuce
		if scelta and (z.priorita < scelta.priorita or (z.priorita == scelta.priorita and z.volume() >= scelta.volume())):
			continue
		if z.scheda(&"viva") and z.contiene(pos):
			scelta = z
	return scelta


# --- Scrivere sull'ambiente --------------------------------------------------------------------

func _environment(cam: Camera3D) -> Environment:
	if cam.environment:
		return cam.environment
	var w := cam.get_world_3d()
	return w.environment if w else null


func _attributi(cam: Camera3D) -> CameraAttributesPractical:
	if cam.attributes:
		return cam.attributes as CameraAttributesPractical
	var w := cam.get_world_3d()
	return w.camera_attributes as CameraAttributesPractical if w else null


## I valori che aveva l'ambiente prima di RegiaLuce, come scheda (per sfumare da lì e tornarci).
func _base_di(env: Environment) -> SchedaLuce:
	var id := env.get_instance_id()
	if _basi.has(id):
		return _basi[id][2]
	# Grafica tiene i suoi valori di partenza e li legge una volta sola: prima lei, poi si scrive.
	var g: Dictionary = Grafica.call(&"_base", env)
	var s := SchedaLuce.new()
	s.alto = env.ambient_light_color
	s.basso = env.ambient_light_color
	s.energia = env.ambient_light_energy
	s.esposizione = float(g["tonemap_exposure"])
	s.contrasto = env.tonemap_agx_contrast
	s.nebbia = float(g["volumetric_fog_density"])
	_basi[id] = [env, {
		"ambient_light_source": env.ambient_light_source,
		"ambient_light_energy": env.ambient_light_energy,
		"ambient_light_sky_contribution": env.ambient_light_sky_contribution,
		"tonemap_agx_contrast": env.tonemap_agx_contrast,
		"volumetric_fog_density": env.volumetric_fog_density,
		"fog_density": env.fog_density,
		"sky": env.sky,
	}, s]
	return s


func _scrivi(env: Environment, attr: CameraAttributesPractical, s: SchedaLuce) -> void:
	_base_di(env)
	var mat: ShaderMaterial = env.sky.sky_material as ShaderMaterial if env.sky else null
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = CIELO
		var cielo := Sky.new()
		cielo.sky_material = mat
		cielo.radiance_size = Sky.RADIANCE_SIZE_32
		env.sky = cielo
	if env.ambient_light_source != Environment.AMBIENT_SOURCE_SKY:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 1.0
	_colore(mat, &"regia_alto", s.alto)
	_colore(mat, &"regia_basso", s.basso)
	if mat.shader != CIELO and mat.get_shader_parameter(&"regia") != 1.0:
		mat.set_shader_parameter(&"regia", 1.0)
	var e := s.esposizione * float(Grafica.valore("esposizione")) / maxf(buio, 0.05)
	for f in _fattori:
		e *= float(_fattori[f])
	# la nebbia viola resta sullo schermo com'era: segue l'esposizione, e scende di quanto prima la scuriva il suo colore
	if Grafica.nebbia_viola:
		Grafica.nebbia_viola.imposta_forza(0.6 / maxf(e, 0.1))
	_metti(env, &"ambient_light_energy", s.energia * (1.0 if env.volumetric_fog_enabled else s.senza_nebbia))
	_metti(env, &"tonemap_exposure", e)
	_metti(env, &"tonemap_agx_contrast", s.contrasto)
	if env.volumetric_fog_enabled:
		_metti(env, &"volumetric_fog_density", s.nebbia)
	elif env.fog_enabled:
		_metti(env, &"fog_density", s.nebbia * 0.35)
	if attr:
		if not _basi.has(attr.get_instance_id()):
			_basi[attr.get_instance_id()] = [attr, {"dof_blur_far_distance": attr.dof_blur_far_distance,
					"dof_blur_far_transition": attr.dof_blur_far_transition}, null]
		_metti(attr, &"dof_blur_far_distance", s.fuoco)
		_metti(attr, &"dof_blur_far_transition", s.fuoco_sfuma)


## (si scrive solo se cambia: ogni scrittura su un Environment lo rimanda tutto al motore)
static func _metti(o: Object, cosa: StringName, v: float) -> void:
	if not is_equal_approx(float(o.get(cosa)), v):
		o.set(cosa, v)


## (lineare, e solo se cambia: ogni cambio rifà il cielo)
static func _colore(m: ShaderMaterial, cosa: StringName, c: Color) -> void:
	var l := c.srgb_to_linear()
	var v := Vector3(l.r, l.g, l.b)
	var prima: Variant = m.get_shader_parameter(cosa)
	if not (prima is Vector3) or not (prima as Vector3).is_equal_approx(v):
		m.set_shader_parameter(cosa, v)


func _rimetti_tutto() -> void:
	for id in _sfoltite:
		if is_instance_id_valid(id):
			(instance_from_id(id) as Light3D).light_bake_mode = _sfoltite[id][0]
	_sfoltite.clear()
	for id in _basi:
		var o: Object = _basi[id][0]
		if o is Environment and (o as Environment).sky:
			var m := (o as Environment).sky.sky_material as ShaderMaterial
			if m and m.shader != CIELO:
				m.set_shader_parameter(&"regia", 0.0)
		for cosa in _basi[id][1]:
			o.set(cosa, _basi[id][1][cosa])
	_basi.clear()
	Grafica.aggiorna_environment()
	Grafica.call(&"_applica_camera")
