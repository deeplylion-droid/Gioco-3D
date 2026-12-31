class_name LuciBuio
extends Node3D
## Le luci della sala pompe e della camera delle onde nella build di stupore (tecnici, intervento 1): poche, ognuna con
## un padrone e un motivo in vista. Le comanda LookTecnici ([method fase]); le coordinate sono quelle di Tecnici.
## - nave: un faro freddo dal cavedio sopra la vasca, la lampada della scrivania, tre luci a terra dietro le pompe, una
##   luce dietro ogni pala. È buia come nella 0.6.1, appena sotto (30 dicembre): blu petrolio e quasi nero; le pompe e il cuore
##   sono sagome contro le piastrelle, nessuna lampada li prende di faccia;
## - festa: cinque secondi a piena luce, a banchi ([method banco]);
## - nero: niente;
## - lei: niente di suo (la luce la porta RegiaRisveglio, dal fondo della vasca);
## - muore: quattro rosse basse e la lampada calda sopra la porta.
## Le energie sono quelle che si vedono: VarianteLuci porta al 40% le luci bianche e bianco-calde, e qui si compensa.

const FREDDO := Color(0.50, 0.80, 1.0)
const GRIGIO_AZZURRO := Color(0.40, 0.69, 0.86)
const CALDO := Color(1.0, 0.66, 0.34)
const FESTA := Color(1.0, 0.72, 0.40)
const ROSSO := Color(1.0, 0.09, 0.04)
const LAMPADA_TAVOLO := "res://assets/infermeria/lampada_tavolo_A.glb"

## nome, tipo (s spot, o omni), dove, verso, colore, portata, angolo, ombra, nebbia, energia per fase {nave, festa, muore}
const LUCI := [
	["faro_cavedio", "s", Vector3(35.8, 7.95, 0.9), Vector3(35.8, 0.0, 0.9), FREDDO, 13.0, 17.0, true, 1.5, {"nave": 6.0, "festa": 6.0}],
	["rimbalzo_vasca", "o", Vector3(35.8, 1.0, 0.9), Vector3.ZERO, FREDDO, 8.0, 0.0, false, 0.0, {"nave": 0.1}],
	["scrivania", "s", Vector3(42.44, 1.13, 3.30), Vector3(42.05, 0.6, 3.05), CALDO, 5.5, 62.0, true, 0.6, {"nave": 1.0, "festa": 2.0}],
	["scrivania_alone", "o", Vector3(42.35, 1.25, 2.95), Vector3.ZERO, CALDO, 4.5, 0.0, false, 0.4, {"nave": 0.2}],
	["terra_1", "o", Vector3(31.5, 0.55, -7.45), Vector3.ZERO, GRIGIO_AZZURRO, 7.5, 0.0, true, 1.2, {"nave": 1.95, "festa": 1.5}],
	["terra_2", "o", Vector3(36.0, 0.55, -7.45), Vector3.ZERO, GRIGIO_AZZURRO, 7.5, 0.0, true, 1.2, {"nave": 3.0, "festa": 1.5}],
	["terra_3", "o", Vector3(40.5, 0.55, -7.45), Vector3.ZERO, GRIGIO_AZZURRO, 7.5, 0.0, false, 1.2, {"nave": 2.1, "festa": 1.5}],
	["pala_1", "s", Vector3(5.1, 3.45, -4.8), Vector3(6.3, 0.5, -0.6), FREDDO, 9.0, 40.0, true, 1.6, {"nave": 2.3}],
	["pala_2", "s", Vector3(9.1, 3.45, -4.8), Vector3(10.3, 0.5, -0.6), FREDDO, 9.0, 40.0, true, 1.6, {"nave": 2.3}],
	["pala_3", "s", Vector3(13.1, 3.45, -4.8), Vector3(14.3, 0.5, -0.6), FREDDO, 9.0, 40.0, true, 1.6, {"nave": 2.3}],
	["terra_pozzo", "o", Vector3(2.5, 0.62, 1.75), Vector3.ZERO, GRIGIO_AZZURRO, 6.5, 0.0, true, 1.0, {"nave": 0.8}],
	["terra_onde", "o", Vector3(20.0, 0.62, 1.75), Vector3.ZERO, GRIGIO_AZZURRO, 7.0, 0.0, true, 1.0, {"nave": 0.8}],
	["terra_tunnel", "o", Vector3(26.4, 0.62, -0.95), Vector3.ZERO, GRIGIO_AZZURRO, 6.0, 0.0, false, 1.0, {"nave": 0.55}],
	["terra_ovest", "o", Vector3(28.75, 0.62, 2.4), Vector3.ZERO, GRIGIO_AZZURRO, 8.0, 0.0, true, 1.0, {"nave": 0.38}],
	["schema", "s", Vector3(45.0, 3.3, -2.6), Vector3(46.27, 1.95, -2.6), CALDO, 4.0, 40.0, false, 0.2, {"nave": 0.8}],
	["festa_1", "o", Vector3(32.0, 4.5, -1.2), Vector3.ZERO, FESTA, 9.0, 0.0, false, 0.5, {"festa": 0.8}],
	["festa_2", "o", Vector3(37.0, 4.5, -1.2), Vector3.ZERO, FESTA, 9.0, 0.0, false, 0.5, {"festa": 0.8}],
	["festa_3", "o", Vector3(42.0, 4.5, -0.6), Vector3.ZERO, FESTA, 9.0, 0.0, false, 0.5, {"festa": 0.8}],
	# il controluce degli stivaletti: basso, dietro la testa della fila, verso il posto da grande. Le ombre arrivano ai tuoi piedi
	["stivali", "s", Vector3(38.45, 0.60, -3.02), Vector3(42.25, 0.0, -0.5), Color(0.98, 0.86, 0.70), 6.5, 21.0, true, 0.3, {"nave": 1.3, "muore": 5.0}],
	["bassa_1", "o", Vector3(40.0, 0.34, -7.7), Vector3.ZERO, ROSSO, 5.5, 0.0, true, 1.5, {"muore": 2.6}],
	["bassa_2", "o", Vector3(31.0, 0.34, -7.7), Vector3.ZERO, ROSSO, 5.5, 0.0, true, 1.5, {"muore": 2.6}],
	["bassa_3", "o", Vector3(33.6, 0.34, 3.45), Vector3.ZERO, ROSSO, 5.5, 0.0, false, 1.5, {"muore": 2.2}],
	["bassa_4", "o", Vector3(45.95, 0.34, -1.2), Vector3.ZERO, ROSSO, 5.5, 0.0, true, 1.5, {"muore": 2.6}],
	["sopra_porta", "s", Vector3(45.75, 2.95, 1.4), Vector3(44.9, 0.0, 1.4), CALDO, 6.0, 52.0, true, 1.2, {"nave": 0.5, "muore": 4.0}],
]
## Le lampade a muro in basso (copie di quelle del modello): dove sono e verso dove guardano. Le «terra» sono dietro
## le pompe e dietro le pale, le altre sono le rosse basse.
const LAMPADE := [
	["terra", Vector3(31.5, 0.45, -8.2), Vector3.BACK], ["terra", Vector3(36.0, 0.45, -8.2), Vector3.BACK],
	["terra", Vector3(40.5, 0.45, -8.2), Vector3.BACK],
	["terra", Vector3(5.1, 3.55, -5.1), Vector3.BACK], ["terra", Vector3(9.1, 3.55, -5.1), Vector3.BACK],
	["terra", Vector3(13.1, 3.55, -5.1), Vector3.BACK],
	["terra", Vector3(2.5, 0.5, 2.2), Vector3.FORWARD], ["terra", Vector3(20.0, 0.5, 2.2), Vector3.FORWARD], ["terra", Vector3(26.4, 0.5, -1.3), Vector3.BACK],
	["terra", Vector3(28.3, 0.5, 2.4), Vector3.RIGHT],
	["bassa", Vector3(46.3, 0.34, -1.2), Vector3.LEFT], ["bassa", Vector3(33.6, 0.34, 3.8), Vector3.FORWARD],
	["porta", Vector3(46.3, 2.95, 1.4), Vector3.LEFT],
]

## Quale fase c'è adesso.
var adesso := &""
## 0..1: quanto sono accese le luci della festa (i banchi le accendono uno alla volta).
var luci := {}          # nome -> Light3D
var _dati := {}         # nome -> riga di LUCI
var _vetri := {}        # tipo -> BaseMaterial3D
var _tw: Tween


## Costruisce luci e lampade. [param sala]: Ambienti/SalaPompe, per copiarne le lampade a muro.
func costruisci(sala: Node3D) -> void:
	for d in LUCI:
		var l: Light3D
		if d[1] == "s":
			var s := SpotLight3D.new()
			s.spot_range = d[5]
			s.spot_angle = d[6]
			s.spot_attenuation = 0.8
			s.spot_angle_attenuation = 0.6
			l = s
		else:
			var o := OmniLight3D.new()
			o.omni_range = d[5]
			o.omni_attenuation = 1.3
			l = o
		l.name = "Buio_" + d[0]
		add_child(l)
		l.position = d[2]
		if d[1] == "s":
			var giu: bool = absf((d[3] - d[2]).normalized().y) > 0.98
			l.basis = Basis.looking_at(d[3] - d[2], Vector3.FORWARD if giu else Vector3.UP)
		l.light_color = d[4]
		l.shadow_enabled = d[7]
		l.shadow_blur = 1.2
		l.light_volumetric_fog_energy = d[8]
		l.light_specular = 0.5
		l.light_energy = 0.0
		l.visible = false
		l.set_meta(&"risveglio_ignora", true)
		# (la camera delle onde e la sala non si vedono insieme: lontane si spengono)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 24.0
		l.distance_fade_length = 6.0
		luci[d[0]] = l
		_dati[d[0]] = d
	_lampade(sala)
	_lampada_da_tavolo(sala)


func _lampade(sala: Node3D) -> void:
	var corpo := sala.get_node_or_null(^"lampada_l1") as MeshInstance3D
	var vetro := sala.get_node_or_null(^"lampada_l1_vetro") as MeshInstance3D
	if corpo == null or vetro == null:
		return
	# lampada_l1 sta sul muro ovest (x -9 nel glTF) e guarda verso +X
	var base := Vector3(-9.0, 3.3, -1.0)
	for d in LAMPADE:
		var gir := Basis(Quaternion(Vector3.RIGHT, d[2]) if d[2] != Vector3.LEFT else Quaternion(Vector3.UP, PI))
		var perno := Node3D.new()
		perno.name = "Lampada_%s" % d[0]
		add_child(perno, true)
		perno.transform = Transform3D(gir, d[1])
		for m in [corpo, vetro]:
			var c := MeshInstance3D.new()
			c.name = "corpo" if m == corpo else "vetro"
			c.mesh = m.mesh
			c.transform = Transform3D(m.transform.basis, m.position - base)
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			perno.add_child(c)
			if m == vetro:
				if not _vetri.has(d[0]):
					var v := StandardMaterial3D.new()
					v.resource_name = "vetro_" + d[0]
					v.albedo_color = Color(0.12, 0.12, 0.12)
					v.roughness = 0.25
					v.emission_enabled = true
					v.emission = {"terra": GRIGIO_AZZURRO, "bassa": ROSSO, "porta": CALDO}[d[0]]
					v.emission_energy_multiplier = 0.0
					_vetri[d[0]] = v
				c.material_override = _vetri[d[0]]
		if d[0] == "bassa":
			_ferma(perno, corpo.mesh.get_aabb(), Transform3D(corpo.transform.basis, corpo.position - base))


## Le lampade rosse basse sono dove si cammina: ci si ferma contro, non ci si passa attraverso.
func _ferma(perno: Node3D, box: AABB, xf: Transform3D) -> void:
	var b := xf * box
	var forma := BoxShape3D.new()
	forma.size = b.size
	var cs := CollisionShape3D.new()
	cs.shape = forma
	var corpo := StaticBody3D.new()
	corpo.name = "Urto"
	corpo.position = b.get_center()
	corpo.add_child(cs)
	perno.add_child(corpo)


func _lampada_da_tavolo(sala: Node3D) -> void:
	if not ResourceLoader.exists(LAMPADA_TAVOLO):
		return
	var n := (load(LAMPADA_TAVOLO) as PackedScene).instantiate() as Node3D
	n.name = "LampadaScrivania"
	add_child(n)
	# in fondo a destra sul piano, il braccio verso la sedia
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(205.0)), sala.position + Vector3(5.14, 0.78, 5.55))
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## L'energia che si vedrà davvero [param e], scritta come la vuole VarianteLuci (che taglia le bianche).
static func finale(c: Color, e: float) -> float:
	return e / VarianteLuci.FATTORE_VARIANTE if VarianteLuci.is_bianca(c) else e


## Passa alla fase [param nome] (nave, festa, nero, lei, muore) in [param secondi].
func fase(nome: StringName, secondi := 0.0) -> void:
	adesso = nome
	if _tw:
		_tw.kill()
		_tw = null
	if secondi > 0.0:
		_tw = create_tween().set_parallel()
	for k in luci:
		var d: Array = _dati[k]
		_porta(luci[k], finale(d[4], float((d[9] as Dictionary).get(String(nome), 0.0))), secondi)
	var v := {"terra": {&"nave": 2.0, &"festa": 5.0}.get(nome, 0.0), "bassa": 5.0 if nome == &"muore" else 0.0,
			"porta": {&"muore": 7.0, &"nave": 1.5}.get(nome, 0.0)}
	for k in _vetri:
		_vetri[k].emission_energy_multiplier = v[k]


func _porta(l: Light3D, e: float, secondi: float) -> void:
	if secondi <= 0.0:
		l.light_energy = e
		l.visible = e > 0.0
		return
	l.visible = l.visible or e > 0.0
	_tw.tween_property(l, ^"light_energy", e, secondi)
	if e <= 0.0:
		_tw.tween_callback(l.set.bind(&"visible", false)).set_delay(secondi)


## Accende una sola luce della fase data (i banchi della festa, le rosse che tornano una alla volta).
func una(nome: String, della_fase: StringName, secondi := 0.0) -> void:
	var d: Array = _dati[nome]
	var e := finale(d[4], float((d[9] as Dictionary).get(String(della_fase), 0.0)))
	var l: Light3D = luci[nome]
	l.visible = true
	if secondi <= 0.0:
		l.light_energy = e
	else:
		create_tween().tween_property(l, ^"light_energy", e, secondi)
