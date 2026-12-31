extends Node
## Autoload "RegiaLuce": le lampade delle stanze nuove, e quello che hanno in comune. Non tocca l'ambiente: esposizione, contrasto,
## luce ambiente, nebbia e fuoco lontano sono quelli dell'Environment di ogni posto, com'erano nella 0.6.1. (Dalla 0.7 alla 0.8.2
## li riscriveva da qui, una scheda per zona: era quello che schiariva tutto il gioco.)
##
##   var k := RegiaLuce.chiave(self, da, mira, ColoriLuce.TEMPESTA, 6.0, {"sagoma": &"croce_oblo", "cono": 28.0})
##   RegiaLuce.ruolo(lampada, &"pratica")                           # ogni luce ha un ruolo
##   RegiaLuce.spegni_fila(&"neon_corridoio", 0.4)                  # muoiono una alla volta, da lontano verso di te
## Ruoli: chiave, contro, accento (l'energia è quella che si vede) e pratica (le lampade bianche che si vedono: restano al 40%
## come le vuole l'autore, LuciBianche). Se una stanza non si legge si sposta una lampada, non si alza l'ambiente.

## Una lampada è morta o si è riaccesa (spegni_fila, riaccendi_fila): l'audio ci mette il relè.
signal lampada_spenta(luce: Node3D, dove: Vector3)
signal lampada_accesa(luce: Node3D, dove: Vector3)
## (non parte più: la guardano ancora LookInterni e LuciSala)
@warning_ignore("unused_signal")
signal attiva_cambiata(si: bool)

const RUOLO := &"ruolo_luce"
const RUOLI: Array[StringName] = [&"chiave", &"contro", &"accento", &"pratica"]
## La meta delle lampade che fanno vedere la strada: spegni_fila non le tocca mai.
const STRADA := &"luce_strada"
## Le luci che un VoxelGI può contare: il motore ne tiene 32, e con una di più il rimbalzo di tutte crolla. Le altre escono
## dal rimbalzo (restano accese): prima le meno importanti.
const LUCI_NEL_RIMBALZO := 28
const OGNI_CONTO := 0.5
## Le parti del gioco, dal nome della ZonaRegista (vedi [method dove_siamo]).
const DI_ZONA := {
	&"spogliatoi": &"interni", &"cabine": &"interni", &"risveglio": &"interni", &"corridoio": &"interni",
	&"sala": &"sala_accesa", &"piscina": &"sala_accesa", &"sala_pompe": &"tecnici", &"nanna": &"fiume", &"scala": &"fiume",
	&"quinte": &"camerini", &"teatro": &"camerini", &"vasca": &"show", &"premi": &"deposito", &"scarichi": &"torre",
	&"acquari": &"sala_buio", &"condotte": &"torre", &"portello": &"finale", &"bambini": &"finale",
}

## La tempesta, una per tutta la nave: luna, respiro, lampo.
var tempesta: TempestaNave
## I lumini da notte di lei: quale si accende e quando.
var lumini: GuidaLumini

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
	var ombre := preload("res://addons/grafica/ombre_vere.gd").new()
	ombre.name = "OmbreVere"
	add_child(ombre)


func _ready() -> void:
	process_priority = 1000      # dopo tutti
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is VoxelGI:
			_rimbalzi.append(n as VoxelGI)
			_t_conto = 0.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		_conta_luci(delta, cam.global_position)


## In che parte del gioco siamo, senza chiedere niente alle zone: la ZonaRegista, l'ultimo checkpoint, l'ambiente della camera.
## Vuoto se non si capisce. (La foto nera ci guarda in che tappa siamo.)
func dove_siamo() -> StringName:
	var reg := get_node_or_null(^"/root/Regista")
	if reg and reg.get(&"zona"):
		var id: StringName = reg.zona.id
		return DI_ZONA.get(id, id)
	if GameState.player:
		var qui := String(GameState.snapshot.get("checkpoint", ""))
		for x: Array in [["Rapide", &"rapide"], ["Camerini", &"camerini"], ["Quinte", &"camerini"], ["Show", &"show"], ["Deposito", &"deposito"],
				["Stazione", &"stazione"], ["Pozze", &"pozze"], ["Infermeria", &"infermeria"], ["Fiume", &"fiume"], ["Sottomarin", &"tunnel"],
				["Torre", &"torre"], ["Condott", &"torre"], ["Inseguimento", &"torre"], ["Tecnici", &"tecnici"], ["Interni", &"interni"]]:
			if qui.contains(x[0]):
				return x[1]
	var env: Environment = Grafica._trova_environment()
	if env and env.resource_path.contains("ambiente_interni"):
		return &"interni"
	if env and env.resource_path.contains("ambiente_sala"):
		return &"sala_buio" if GameState.luci == GameState.Luci.BLACKOUT else &"sala_accesa"
	return &""


# --- Luci --------------------------------------------------------------------------------------

## Dà un ruolo a una luce. Chiave, contro e accento non passano dal 40% delle lampade bianche (LuciBianche): la loro energia è
## quella che si vede. L'accento e tutte quelle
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


## Le luci del livello di prima (a ogni morte il livello si ricarica) escono dagli elenchi.
func _dimentica_liberate() -> void:
	for id in _sfoltite.keys():
		if not is_instance_id_valid(id):
			_sfoltite.erase(id)
	for id in _spente.keys():
		if not is_instance_id_valid(id):
			_spente.erase(id)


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


# --- Finché le altre squadre non tolgono le loro chiamate ------------------------------------------
# (rapide: imposta_stato, zona; apertura: fissa, libera, scheda; Percezione: imposta_fattore, scheda. Non fanno più niente.)

var attiva := true
var zona: StringName = &""


func imposta_stato(_quale: StringName, _nuovo: StringName, _durata := -1.0) -> void:
	pass


func fissa(_quale: Resource, _durata := 0.0) -> void:
	pass


func libera(_durata := 0.0) -> void:
	pass


func scheda() -> SchedaLuce:
	return null


func imposta_fattore(_nome: StringName, _valore: float) -> void:
	pass
