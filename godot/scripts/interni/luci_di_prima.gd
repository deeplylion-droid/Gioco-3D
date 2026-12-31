extends Node3D
## La luce della scena dello squalo: il corridoio rosso della 0.6.1 (l'autore vuole il vecchio inizio). Finché lui è lì le lampade del
## corridoio nuovo sono spente, tutte: la conchiglia, gli oblò, il neon in fondo, il freddo dalla porta e le sue tre rosse. Al loro posto ci
## sono le otto rosse di allora, con le energie e le portate di allora. Quando ti rialzi e lui se n'è andato calano, e insieme sale la
## luce del corridoio nuovo, senza salto; poi si tolgono. Restano appesi, spenti, i due corpi lampada che nella scena si vedono.
## Anche la nebbia bassa e il vapore del corridoio nuovo (AriaCorridoio, di LookInterni) arrivano solo dopo.
## La accende e la guida [RisveglioSqualo]; dal passaggio in poi va da sola, anche a scena finita. Le coordinate sono quelle degli interni.

const ROSSA := preload("res://addons/grafica/luce_emergenza.gd")
const COLORE := Color(1.0, 0.05, 0.03)
const ENERGIA := 2.8
const PORTATA := 4.2
## [dove sta la luce, fa ombra, pulsa piano, e dopo i lampi: quanto resta della sua energia, fin dove arriva], nell'ordine della 0.6.1
## (01-08). Dove allora c'era il muro nudo adesso passano un tubo o la canala dei cavi: lì la luce sta venti centimetri più in basso, davanti
## alla lampada, se no ci finiva dentro.
## Nei tre lampi sono piene, come allora. Quando la luce resta accesa si raccolgono attorno alle lampade: la carta da parati e il ferro rosso
## prendono molta più luce della lamiera di allora, e lui deve restare una sagoma contro il viola.
const LAMPADE := [
	[Vector3(3.0, 2.05, -0.30), true, false, 0.4, 3.0], [Vector3(10.8, 2.11, -2.32), false, false, 0.25, 2.4],
	[Vector3(19.2, 2.11, -2.32), true, false, 0.35, 2.2], [Vector3(17.5, 2.45, -0.35), false, true, 0.22, 2.0],
	[Vector3(21.779, 2.60, -1.30), true, false, 0.6, 3.0], [Vector3(0.35, 2.45, -1.30), false, false, 0.6, 3.0],
	[Vector3(7.5, 2.05, -0.30), true, false, 0.25, 2.4], [Vector3(17.5, 2.11, -2.32), false, true, 0.22, 2.0],
]
## I due corpi lampada che si vedono dalla faccia di chi è a terra (03 e 08), sul muro di carta, sotto il tubo: la x, e quale lampada è.
const CORPI := {17.5: 7, 19.2: 2}
const CORPO_Y := 2.11
const MURO := -2.590
## Quanto dura il passaggio dal rosso alla luce del corridoio (s).
const PASSAGGIO := 3.5
## La nebbia di sempre degli interni (ambiente_interni.tres): quella della scena all'inizio è quindici volte più densa.
const NEBBIA := 0.02

var atmosfera: AtmosferaSqualo     # quanta nebbia della scena c'è ancora (RisveglioSqualo)
var _interni: Node3D
var _rosse: Array[Node3D] = []
var _vetri: Array = []       # [il materiale del vetro, la sua emissione da acceso]
var _spente: Array = []      # le lampade del corridoio nuovo: [nodo, era visibile]
var _fasci: Array = []       # le loro luci: [luce, quanto accende la nebbia di suo]
var _porta: Light3D
var _porta_piena := 0.0
var _neon: Array = []        # [il neon, le sue energie, le sue emissioni, la sua modalità]
var _aria: Node3D
var _fumo: ShaderMaterial    # la nebbia a terra, e quanto è densa di suo
var _denso := 0.0
var _livello := 1.0
var _raccolte := false
var _t := -1.0               # da quanto è cominciato il passaggio; -1: non è cominciato


func prepara(interni: Node3D) -> void:
	_interni = interni
	set_process(false)
	# (il modello e il vetro sono quelli delle altre lampade del corridoio)
	var cassa := interni.get_node_or_null(^"Ambienti/Corridoio/luce_emergenza_05") as MeshInstance3D
	var vetro := interni.get_node_or_null(^"Ambienti/Corridoio/luce_emergenza_05_vetro") as MeshInstance3D
	if cassa == null or vetro == null:
		return
	var scala := cassa.scale.x
	for x: float in CORPI:
		for m: MeshInstance3D in [cassa, vetro]:
			var c := MeshInstance3D.new()
			c.name = "LampadaSpenta%02d%s" % [int(CORPI[x]) + 1, "Vetro" if m == vetro else ""]
			c.mesh = m.mesh
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# (appesa al muro nord: il suo «su» guarda la stanza)
			c.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN) * scala, Vector3(x, CORPO_Y, MURO))
			add_child(c)
			var mat := m.get_active_material(0) as BaseMaterial3D
			if m == vetro and mat:
				var suo := mat.duplicate() as BaseMaterial3D
				_vetri.append([suo, suo.emission_energy_multiplier])
				suo.emission_energy_multiplier = 0.0
				c.material_override = suo


## La scena comincia: le rosse di allora si preparano (spente, le guida [method imposta]) e le lampade del corridoio nuovo si spengono.
func accendi() -> void:
	basta()
	_t = -1.0
	for l: Array in LAMPADE:
		var r := ROSSA.new() as Node3D
		r.name = "RossaDiPrima"
		r.set(&"modalita", 1 if l[2] else 0)
		r.set(&"colore", COLORE)
		r.set(&"energia", ENERGIA)
		r.set(&"portata", PORTATA)
		r.set(&"energia_nebbia", 0.4)
		r.set(&"ombre", l[1])
		r.set(&"fattore", 0.0)
		add_child(r, true)
		# (la luce della classe sta venti centimetri sopra il suo nodo)
		r.position = (l[0] as Vector3) - Vector3.UP * 0.2
		for m in r.find_children("*", "MeshInstance3D", false, false):
			m.queue_free()
		for o in r.find_children("*", "OmniLight3D", false, false):
			(o as OmniLight3D).omni_attenuation = 1.8
			(o as OmniLight3D).light_specular = 0.5
			# (quelle in fondo, a più di dieci metri da chi guarda, fanno luce ma non ombra: nel passaggio ci sono anche le lampade nuove)
			KitInterni.ombra_da_vicino(o as OmniLight3D)
		_rosse.append(r)
	for n in _interni.find_children("*", "Node3D", true, false):
		if n in _rosse or not _del_corridoio(n as Node3D):
			continue
		if n is Neon:
			_neon.append([n, (n.get(&"_energie") as Array).duplicate(), (n.get(&"_emissioni") as Array).duplicate(), int(n.get(&"modalita"))])
			n.set(&"modalita", Neon.Modalita.SPENTO)
			# (se stava sfarfallando finirebbe prima la raffica, coi lampi già cominciati)
			n.set(&"_raffica", 0.0)
			n.call(&"_applica", 0.0)
		else:
			_spente.append([n, (n as Node3D).visible])
			n.set(&"fattore", 0.0)
			(n as Node3D).visible = false
			for l in [n] + n.find_children("*", "Light3D", true, false):
				if l is Light3D:
					_fasci.append([l, (l as Light3D).light_volumetric_fog_energy])
	_porta = _interni.find_child("LuceDallaPorta", true, false) as Light3D
	if _porta:
		_porta_piena = _porta.light_energy
		_porta.visible = false
		_fasci.append([_porta, _porta.light_volumetric_fog_energy])
	_aria = _interni.find_child("AriaCorridoio", true, false) as Node3D
	if _aria:
		_aria.visible = false
		for f in _aria.find_children("*", "FogVolume", true, false):
			_fumo = (f as FogVolume).material as ShaderMaterial
		if _fumo:
			var d: Variant = _fumo.get_shader_parameter(&"densita")
			if d == null:
				d = RenderingServer.shader_get_parameter_default(_fumo.shader.get_rid(), &"densita")
			_denso = float(d) if d != null else 0.0     # (senza schermo il valore di serie non si legge, e non serve)


## Le lampade che sanno farsi più deboli, nel corridoio (le stanze accanto restano accese: da lì non si vedono).
func _del_corridoio(n: Node3D) -> bool:
	if n is ObloMare:
		return true
	if not (n is LuceEmergenza or n is LuceConchiglia or n is Neon):
		return false
	var q := _interni.to_local(n.global_position)
	return q.z > -2.7 and q.z < 0.5 and q.x > -0.3 and q.x < 22.5


## Quanto è accesa adesso la luce della scena (0-1: il buio e i lampi, RisveglioSqualo.luce_al), e se i lampi sono finiti.
func imposta(livello: float, raccolte := false) -> void:
	_livello = livello
	if raccolte != _raccolte:
		_raccolte = raccolte
		for i in _rosse.size():
			var l: Array = LAMPADE[i]
			_rosse[i].set(&"energia", ENERGIA * (float(l[3]) if raccolte else 1.0))
			for o in _rosse[i].find_children("*", "OmniLight3D", false, false):
				(o as OmniLight3D).omni_range = float(l[4]) if raccolte else PORTATA
				(o as OmniLight3D).omni_attenuation = 2.0 if raccolte else 1.8
	_aggiorna()


## Ti rialzi e lui non c'è più: il rosso cala e sale il corridoio nuovo.
func passa() -> void:
	if _t >= 0.0 or _rosse.is_empty():
		return
	_t = 0.0
	for s in _spente:
		if is_instance_valid(s[0]):
			(s[0] as Node3D).visible = s[1]
	if is_instance_valid(_porta):
		_porta.visible = true
	if is_instance_valid(_aria):
		_aria.visible = true
	for n in _neon:
		if is_instance_valid(n[0]):
			n[0].set(&"modalita", Neon.Modalita.STABILE)
	_aggiorna()
	set_process(true)


func in_passaggio() -> bool:
	return _t >= 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= PASSAGGIO and _densa() <= 0.0:
		basta()
	else:
		_aggiorna()


## Quanto è densa ancora la nebbia della scena.
func _densa() -> float:
	return (atmosfera.nebbia.material as FogMaterial).density if is_instance_valid(atmosfera) and atmosfera.nebbia.visible else 0.0


func _aggiorna() -> void:
	var x := clampf(_t / PASSAGGIO, 0.0, 1.0)
	var k := x * x * (3.0 - 2.0 * x)
	var rosso := _livello * (1.0 - k)
	for r in _rosse:
		if is_instance_valid(r):
			r.set(&"fattore", rosso)
			r.visible = k < 1.0
	for v in _vetri:
		(v[0] as BaseMaterial3D).emission_energy_multiplier = float(v[1]) * rosso
	if _t < 0.0:
		return
	for s in _spente:
		if is_instance_valid(s[0]):
			s[0].set(&"fattore", k)
	if is_instance_valid(_porta):
		_porta.light_energy = _porta_piena * k
	# (nella nebbia della scena, finché non si dirada, il fascio dell'oblò sarebbe una nuvola accesa proprio dove lui è sparito: accende la
	# nebbia quanto la accende di solito)
	var aria := k * NEBBIA / (NEBBIA + _densa())
	for f in _fasci:
		if is_instance_valid(f[0]):
			(f[0] as Light3D).light_volumetric_fog_energy = float(f[1]) * aria
	if _fumo and _denso > 0.0:
		_fumo.set_shader_parameter(&"densita", _denso * k)
	_neon_a(k)


func _neon_a(k: float) -> void:
	for n in _neon:
		if not is_instance_valid(n[0]):
			continue
		for i: int in [1, 2]:
			var a: Array[float] = []
			for e: float in n[i]:
				a.append(e * k)
			n[0].set(&"_energie" if i == 1 else &"_emissioni", a)


## Il corridoio com'è sempre, subito: finito il passaggio, o la scena interrotta.
func basta() -> void:
	set_process(false)
	_t = -1.0
	_livello = 1.0
	_raccolte = false
	for r in _rosse:
		if is_instance_valid(r):
			r.queue_free()
	_rosse.clear()
	for v in _vetri:
		(v[0] as BaseMaterial3D).emission_energy_multiplier = 0.0
	for s in _spente:
		if is_instance_valid(s[0]):
			(s[0] as Node3D).visible = s[1]
			s[0].set(&"fattore", 1.0)
	_spente.clear()
	for f in _fasci:
		if is_instance_valid(f[0]):
			(f[0] as Light3D).light_volumetric_fog_energy = f[1]
	_fasci.clear()
	if is_instance_valid(_porta):
		_porta.visible = true
		_porta.light_energy = _porta_piena
	_porta = null
	if is_instance_valid(_aria):
		_aria.visible = true
	_aria = null
	if _fumo and _denso > 0.0:
		_fumo.set_shader_parameter(&"densita", _denso)
	_fumo = null
	_neon_a(1.0)
	for n in _neon:
		if is_instance_valid(n[0]):
			n[0].set(&"modalita", n[3])
	_neon.clear()


## La rossa più vicina a un punto (del mondo): da lì viene lo scatto del relè quando la luce sfarfalla.
func vicina(dove: Vector3) -> Vector3:
	var meglio := Vector3.INF
	for r in _rosse:
		if is_instance_valid(r) and (meglio == Vector3.INF or r.global_position.distance_to(dove) < meglio.distance_to(dove)):
			meglio = r.global_position
	return meglio if meglio != Vector3.INF else dove + Vector3.UP
