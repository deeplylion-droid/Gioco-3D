class_name SalaAttesa
extends Node3D
## «La sala d'attesa» dell'infermeria (squadra infermeria, 24 dicembre). Sei seggioline in due file, voltate verso lo
## schermo delle lastre: cinque peluche coi cerotti dove stavano gli occhi e una goccia di gelatina in mezzo al muso, e
## l'agnellino, che ha ancora i suoi bottoni. Sulla sedia del medico la bambola di Jilly, voltata verso di loro.
## (La settima sedia non c'è: il settimo posto qui lo dice la lastra, DECISIONI.md.)
## - IL COLPO, uno solo e muto: presa la keycard, la prima volta che l'agnellino è nell'inquadratura la luce manca per
##   [constant BUIO] s; lui brilla, la testa girata verso di te. Torna la luce: la sua sedia dondola vuota e gli altri
##   cinque musi ti guardano. Zampette verso le pozze. Parte prima se lo bagni o gli stai a un passo per 3 s.
## - Niente si muove mentre lo guardi: i musi si girano verso di te, e un peluche buttato giù col getto torna seduto, con
##   due cerotti in più, solo quando non li vedi.
## Lo costruisce InfermeriaGioco, di cui è figlio: le coordinate sono quelle della stanza.
## Per tornare a prima: [member attiva] falso prima di costruire la stanza.

signal colpo_fatto

const DIR := "res://assets/infermeria/sala_attesa/"
const OCCHIO := preload("res://shaders/infermeria/occhio_gelatina.gdshader")
const AGNELLO := preload("res://assets/models/bambini/bambino_agnello_calmo.glb")
const MASCHERA := preload("res://assets/models/bambini/luminoso/agnello_luminoso_calmo.png")
const BUIO := 0.7
## Il piano di una seggiolina (m, misurato sul modello) e quello della sedia del medico.
const SEDUTA := 0.322
const SEDUTA_MEDICO := 0.532
## [nome, posto (x, z), giro in gradi, dove guarda l'occhio]. Stanno a ovest della strada (porta sud, centro della stanza,
## porta nord): fra le sedie e la linea di mezzo restano almeno 45 cm (test_sala_attesa lo misura).
const POSTI := [
	["pel_coniglio", Vector2(-2.09, 0.18), 4.0, Vector2(0.1, 0.1)],
	["pel_papera", Vector2(-1.47, 0.22), -3.0, Vector2(0.0, 0.2)],
	["pel_polpo", Vector2(-0.87, 0.20), -6.0, Vector2(-0.1, 0.15)],
	["pel_elefante", Vector2(-1.66, 0.88), 5.0, Vector2(0.15, 0.1)],
	["agnello", Vector2(-1.04, 0.90), 0.0, Vector2.ZERO],
	["pel_foca", Vector2(-0.43, 0.88), -7.0, Vector2(-0.15, 0.1)],
]
## I colori delle seggioline.
const TINTE := [Color(0.95, 0.66, 0.70), Color(0.62, 0.86, 0.80), Color(0.66, 0.78, 0.95), Color(0.97, 0.88, 0.60),
		Color(0.86, 0.80, 0.94), Color(0.95, 0.74, 0.58)]
## Energia del bagliore rosa dell'agnello al buio.
const BAGLIORE := 1.6

static var attiva := true

var infermeria: Node3D
## I cinque peluche: {nodo, posa, occhio (materiale), giu, colpi, fuori_vista}.
var pazienti: Array[Dictionary] = []
var agnello: Node3D
var partito := false
## La keycard è stata presa: al primo sguardo succede.
var armato := false

## Vero mentre il fonendoscopio è sull'agnello.
var ascoltato := false

var _perni: Array[Node3D] = []
var _forme: Array[Node3D] = []
var _sedia_agnello: Node3D
var _sk: Skeleton3D
var _mat_agnello: Array[StandardMaterial3D] = []
var _vicino := 0.0
var _bagnato := 0.0
var _in_corso := false
var _dondola := -1.0
var _t := 0.0


func costruisci(inf: Node3D) -> void:
	infermeria = inf
	add_to_group(&"persist")
	for i in POSTI.size():
		_posto(i)
	_medico()
	_vassoio()


func _carica(nome: String) -> Node3D:
	return (load(DIR + nome + ".glb") as PackedScene).instantiate() as Node3D


func _posto(i: int) -> void:
	var d: Array = POSTI[i]
	var q: Vector2 = d[1]
	var perno := Node3D.new()
	perno.name = "Posto%d" % (i + 1)
	# (voltati verso lo schermo, a nord: i modelli guardano +Z)
	perno.transform = Transform3D(Basis(Vector3.UP, PI + deg_to_rad(float(d[2]))), Vector3(q.x, 0.0, q.y))
	add_child(perno)
	var s := _carica("seggiolina")
	s.name = "Seggiolina"
	perno.add_child(s)
	_tingi(s, TINTE[i])
	infermeria.call(&"_forma", Vector3(0.38, 0.62, 0.40), Vector3(q.x, 0.31, q.y), rad_to_deg(perno.rotation.y))
	var corpo := infermeria.get(&"_collisioni") as Node3D
	_perni.append(perno)
	_forme.append(corpo.get_child(corpo.get_child_count() - 1) as Node3D)
	if String(d[0]) == "agnello":
		_sedia_agnello = s
		_metti_agnello(perno)
		return
	var p := _carica(d[0])
	p.name = String(d[0]).trim_prefix("pel_").capitalize()
	p.position = Vector3(0.0, SEDUTA, 0.03)
	perno.add_child(p)
	var piu := p.find_child("CerottoPiu", true, false) as MeshInstance3D
	if piu:
		piu.visible = false
	var m := ShaderMaterial.new()
	m.shader = OCCHIO
	m.set_shader_parameter(&"fissa", d[3])
	m.set_shader_parameter(&"pupilla", 0.32 + 0.03 * (i % 3))
	var o := p.find_child("Occhio", true, false) as MeshInstance3D
	if o:
		o.material_override = m
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paz := {"nodo": p, "posa": p.transform, "occhio": m, "giu": false, "colpi": 0.0, "piu": piu, "da": 0.0}
	pazienti.append(paz)
	var hb := WaterHitbox.new()
	hb.name = "Bersaglio"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.17
	cs.shape = sf
	cs.position = Vector3(0, 0.18, 0)
	hb.add_child(cs)
	p.add_child(hb)
	hb.water_hit.connect(func(litri: float, _pt: Vector3, dir: Vector3): _colpito(paz, litri, dir))


static func _tingi(n: Node3D, c: Color) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := (mi.mesh.surface_get_material(k) as BaseMaterial3D).duplicate() as BaseMaterial3D
			m.albedo_color = c
			mi.set_surface_override_material(k, m)


# --- L'agnellino -------------------------------------------------------------------------------------------------

## Il modello calmo vero, senza la logica di Bambino (qui non scappa e non si gira: sta seduto e basta), piegato sulla
## seggiolina: le gambe corte stese in avanti, come un pupazzo, le mani sulle gambe, la testa un filo bassa.
func _metti_agnello(perno: Node3D) -> void:
	agnello = AGNELLO.instantiate() as Node3D
	agnello.name = "Agnellino"
	perno.add_child(agnello)
	var ap := agnello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.stop()
		ap.active = false
	_sk = agnello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_sk.reset_bone_poses()
	for lato in ["Left", "Right"]:
		var s := 1.0 if lato == "Left" else -1.0
		_piega(lato + "UpLeg", Vector3.RIGHT, -66.0)
		_piega(lato + "UpLeg", Vector3.UP, s * 9.0)
		_piega(lato + "Leg", Vector3.RIGHT, 12.0)
		_piega(lato + "Arm", Vector3.FORWARD, s * 52.0)
		_piega(lato + "Arm", Vector3.RIGHT, -30.0)
		_piega(lato + "ForeArm", Vector3.RIGHT, -46.0)
		_piega(lato + "ForeArm", Vector3.UP, -s * 22.0)
	_piega("Spine02", Vector3.RIGHT, 5.0)
	_piega("Head", Vector3.RIGHT, 6.0)
	# il sedere sulla seduta, la schiena davanti allo schienale (misurati sulla mesh in posa: la pancia scende 31 cm sotto
	# l'anca, la schiena sta 14 cm dietro)
	var anca := (agnello.global_transform.affine_inverse() * _sk.global_transform * _sk.get_bone_global_pose(_sk.find_bone("Hips"))).origin
	agnello.position = Vector3(0.0, SEDUTA + 0.315 - anca.y, 0.10 - anca.z)
	for mi: MeshInstance3D in agnello.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var o := mi.get_active_material(k) as StandardMaterial3D
			if o == null:
				continue
			# (la stessa emissione di AgnelloFluorescente, spenta finché c'è luce: si accende solo il numero)
			var m := o.duplicate() as StandardMaterial3D
			m.emission_enabled = true
			m.emission = Color(1.0, 0.18, 0.66)
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = MASCHERA
			m.emission_energy_multiplier = 0.0
			mi.set_surface_override_material(k, m)
			_mat_agnello.append(m)
	var hb := WaterHitbox.new()
	hb.name = "BersaglioAgnellino"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.3
	cs.shape = sf
	cs.position = Vector3(0, 0.7, 0)
	hb.add_child(cs)
	perno.add_child(hb)
	hb.water_hit.connect(func(litri: float, _pt: Vector3, _d: Vector3):
		_bagnato += litri
		if _bagnato > 0.05:
			colpo())


## Gira l'osso [param nome] di [param gradi] intorno all'asse [param asse] del modello, sommandosi a com'è.
func _piega(nome: String, asse: Vector3, gradi: float) -> void:
	var b := _sk.find_bone(nome)
	if b < 0:
		return
	var g := _sk.get_bone_global_pose(b)
	var in_sk := (_sk.global_basis.inverse() * agnello.global_basis * asse).normalized()
	var nuovo := Basis(in_sk, deg_to_rad(gradi)) * g.basis.orthonormalized()
	var padre := _sk.get_bone_parent(b)
	var bp := _sk.get_bone_global_pose(padre).basis.orthonormalized() if padre >= 0 else Basis.IDENTITY
	_sk.set_bone_pose_rotation(b, (bp.inverse() * nuovo).get_rotation_quaternion())


## La testa dell'agnello verso il punto [param q] (mondo), al più 78 gradi: oltre, gira anche le spalle.
func _testa_verso(q: Vector3) -> void:
	var l := agnello.to_local(q)
	var y := rad_to_deg(atan2(l.x, l.z))
	var spalle := clampf(y * 0.35, -42.0, 42.0)
	_piega("Spine", Vector3.UP, spalle)
	_piega("Head", Vector3.UP, clampf(y - spalle, -82.0, 82.0))
	_piega("Head", Vector3.RIGHT, -9.0)


# --- Il medico e il vassoio -----------------------------------------------------------------------------------------

## La bambola di Jilly del negozio di souvenir sulla sedia del medico, voltata verso i pazienti, col fonendoscopio.
func _medico() -> void:
	var sedia := infermeria.get(&"sedia_medico") as Node3D
	if sedia == null:
		return
	var b := _carica("bambola_souvenir")
	b.name = "BambolaMedico"
	sedia.add_child(b)
	b.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.4), Vector3(0.0, SEDUTA_MEDICO - 0.01, 0.0))
	var f := infermeria.get(&"fonendoscopio") as Node3D
	if f:
		f.get_parent().remove_child(f)
		sedia.add_child(f)
		# al collo: i tubi intorno alla testa, la campana che pende sul grembo
		f.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(62.0)).scaled(Vector3.ONE * 0.72), Vector3(0.0, SEDUTA_MEDICO + 0.315, 0.125))


## Sulla scrivania, accanto alla bambola: il vassoio con due cerotti già aperti e una goccia più grande delle altre.
func _vassoio() -> void:
	var v := _carica("vassoio")
	v.name = "Vassoio"
	add_child(v)
	v.position = Vector3(0.70, 0.812, -2.80)
	v.rotation_degrees.y = -14.0
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.74, 0.50, 0.36)
	mc.roughness = 0.8
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.88, 0.80, 0.72)
	mt.roughness = 0.9
	for i in 2:
		var c := MeshInstance3D.new()
		c.name = "CerottoAperto%d" % (i + 1)
		var cm := CapsuleMesh.new()
		cm.radius = 0.010
		cm.height = 0.072
		c.mesh = cm
		c.material_override = mc
		c.transform = Transform3D(Basis(Vector3.UP, 0.35 + 0.5 * i) * Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3(1.0, 1.0, 1.0)), Vector3(-0.065, 0.0045, -0.022 + 0.042 * i))
		c.scale = Vector3(0.12, 1.0, 1.0)
		v.add_child(c)
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.022, 0.0022, 0.015)
		t.mesh = b
		t.material_override = mt
		t.transform = Transform3D(Basis(Vector3.UP, 0.35 + 0.5 * i), Vector3(-0.065, 0.0056, -0.022 + 0.042 * i))
		v.add_child(t)
	var o := MeshInstance3D.new()
	o.name = "GocciaTua"
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 16
	o.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = OCCHIO
	m.set_shader_parameter(&"segue", 0.0)
	m.set_shader_parameter(&"fissa", Vector2(0.0, -0.4))
	o.material_override = m
	# l'iride in su e verso chi guarda la scrivania
	o.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-62.0)).scaled(Vector3(0.034, 0.034, 0.026)), Vector3(0.062, 0.026, 0.0))
	v.add_child(o)


# --- Per il ricovero (RicoveroInfermeria) -------------------------------------------------------------------------

## Sulla sedia dell'agnello, che è vuota, [param n] (l'orsetto: guarda -Z). Se l'agnello c'era ancora, se n'è andato.
func siedi_al_suo_posto(n: Node3D) -> void:
	if not partito:
		_vai_via()
	n.reparent(_sedia_agnello.get_parent(), false)
	n.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, SEDUTA, 0.02))


## Le seggioline tutte intorno al letto: [param posti] = [x, z, gradi] per ognuna, nell'ordine di [constant POSTI].
func in_cerchio(posti: Array) -> void:
	for i in mini(posti.size(), _perni.size()):
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(float(posti[i][2]))), Vector3(posti[i][0], 0.0, posti[i][1]))
		_perni[i].transform = t
		_forme[i].transform = Transform3D(t.basis, t.origin + Vector3(0.0, 0.31, 0.0))


# --- Le regole ------------------------------------------------------------------------------------------------------

func _giocatore() -> Player:
	var g := GameState.player
	return g if g and is_instance_valid(g) and g.is_inside_tree() else null


## Vero se il punto [param q] (mondo) è nell'inquadratura (con [param margine] gradi in più o in meno).
func _inquadrato(q: Vector3, margine := 0.0) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var l := cam.global_transform.affine_inverse() * q
	if l.z > -0.05:
		return false
	var v := deg_to_rad(cam.fov * 0.5 + margine)
	var o := atan(tan(v) * get_viewport().get_visible_rect().size.aspect())
	return absf(atan2(l.y, -l.z)) < v and absf(atan2(l.x, -l.z)) < o


func _physics_process(delta: float) -> void:
	var g := _giocatore()
	if g == null or not is_visible_in_tree():
		return
	if not partito and not _in_corso:
		_aspetta_il_colpo(g, delta)
	# (cinque nodi: pochi conti, e solo col giocatore nella stanza)
	var qui := to_local(g.global_position)
	if absf(qui.x) > 3.4 or absf(qui.z) > 3.4:
		return
	for p in pazienti:
		var n := p.nodo as Node3D
		if _inquadrato(n.global_position + Vector3.UP * 0.2, 6.0):
			p.da = 0.0
			continue
		p.da = float(p.da) + delta
		if float(p.da) < 0.5:
			continue
		if p.giu:
			p.giu = false
			p.colpi = 0.0
			n.transform = p.posa
			if p.piu:
				(p.piu as MeshInstance3D).visible = true
		if partito:
			_guarda(p, g)


## Il muso di un peluche verso il giocatore (solo mentre non lo vedi): gira sulla seggiolina, l'occhio finisce il lavoro.
func _guarda(p: Dictionary, g: Player) -> void:
	var n := p.nodo as Node3D
	var l := (n.get_parent() as Node3D).to_local(g.global_position)
	var y := clampf(atan2(l.x, l.z), deg_to_rad(-115.0), deg_to_rad(115.0))
	n.transform = Transform3D(Basis(Vector3.UP, y), (p.posa as Transform3D).origin)
	(p.occhio as ShaderMaterial).set_shader_parameter(&"segue", 1.0)


func _aspetta_il_colpo(g: Player, delta: float) -> void:
	var testa := agnello.global_position + Vector3.UP * 0.85
	var d := testa.distance_to(g.get_eye_position())
	if ascoltato:
		return          # (gli stai sentendo il cuore: decide OrecchioInfermeria quando non ce la fa più)
	_vicino = _vicino + delta if d < 1.15 else 0.0
	if _vicino >= 3.0:
		colpo()
	elif armato and d < 6.0 and _inquadrato(testa, -9.0):
		colpo()


## Il colpo (vedi in cima).
func colpo() -> void:
	if partito or _in_corso:
		return
	_in_corso = true
	var g := _giocatore()
	var ridotti := Grafica.fattore_lampi() < 0.99
	Audio.suona(&"corrente_salta", infermeria.to_global(Vector3(0.4, 2.4, -3.0)), -8.0)
	if g:
		_testa_verso(g.get_eye_position())
	await _luce_a(0.0, 0.35 if ridotti else 0.04, true)
	await get_tree().create_timer(BUIO, false).timeout
	if not is_inside_tree():
		return
	_vai_via()
	if g:
		for p in pazienti:
			if not p.giu:
				_guarda(p, g)
	_dondola = 0.0
	_zampette()
	Audio.suona(&"neon_clic", infermeria.to_global(Vector3(0.4, 1.8, -3.0)), -2.0)
	await _luce_a(1.0, 0.35 if ridotti else 0.05, false)
	_in_corso = false
	colpo_fatto.emit()


## La luce della stanza verso [param k] in [param secondi]; l'agnello brilla dove manca.
func _luce_a(k: float, secondi: float, brilla: bool) -> void:
	var da := float(infermeria.get(&"corrente"))
	var tw := create_tween()
	tw.tween_method(func(v: float):
		infermeria.set(&"corrente", v)
		for m in _mat_agnello:
			m.emission_energy_multiplier = BAGLIORE * (1.0 - v) if brilla else 0.0, da, k, secondi)
	await tw.finished


func _vai_via() -> void:
	partito = true
	agnello.visible = false
	for n in agnello.get_parent().find_children("BersaglioAgnellino", "Area3D", false, false):
		n.queue_free()
	for m in _mat_agnello:
		m.emission_energy_multiplier = 0.0


## Le zampette, di corsa, dalla sua sedia alla porta delle pozze.
func _zampette() -> void:
	var strada := PackedVector3Array([Vector3(-1.0, 0, 1.2), Vector3(-0.1, 0, 0.7), Vector3(-1.2, 0, -1.2), Vector3(-2.2, 0, -2.6), Vector3(-2.2, 0, -4.4)])
	var passi := 15
	for i in passi:
		var u := float(i) / (passi - 1) * (strada.size() - 1)
		var k := mini(int(u), strada.size() - 2)
		Audio.suona(&"passo_agnellino", infermeria.to_global(strada[k].lerp(strada[k + 1], u - k)), 2.0, 1.08)
		await get_tree().create_timer(0.115, false).timeout
		if not is_inside_tree():
			return


func _process(delta: float) -> void:
	if _dondola < 0.0:
		return
	# la sedia vuota dondola avanti e indietro sulle gambe e si ferma
	_dondola += delta
	var a := deg_to_rad(9.0) * exp(-_dondola * 1.5) * absf(cos(_dondola * 5.2)) if _dondola < 3.2 else 0.0
	_sedia_agnello.transform = Transform3D(Basis(Vector3.RIGHT, -a), Vector3(0, 0.0, 0)) * Transform3D(Basis.IDENTITY, Vector3.ZERO)
	# (il perno è ai piedi di dietro)
	_sedia_agnello.position = Vector3(0, 0, -0.19) - _sedia_agnello.basis * Vector3(0, 0, -0.19)
	if _dondola >= 3.2:
		_dondola = -1.0
		_sedia_agnello.transform = Transform3D.IDENTITY


## Il getto su un peluche: un quarto di litro e va giù dalla sedia, dalla parte del getto.
func _colpito(p: Dictionary, litri: float, dir: Vector3) -> void:
	if p.giu:
		return
	p.colpi = float(p.colpi) + litri
	if float(p.colpi) < 0.25:
		return
	p.giu = true
	var n := p.nodo as Node3D
	var perno := n.get_parent() as Node3D
	var d := perno.global_basis.inverse() * dir
	d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else Vector3.BACK
	# (cade nel posto libero davanti o dietro alla sedia, non dentro quella accanto)
	d = Vector3(0, 0, 1.0 if d.z >= 0.0 else -1.0)
	var fine := Transform3D(Basis(Vector3.UP, randf_range(-0.6, 0.6)) * Basis(d.cross(Vector3.UP).normalized(), deg_to_rad(-90.0)), d * 0.36 + Vector3(0, 0.13, 0))
	var tw := create_tween()
	var da := n.transform
	tw.tween_method(func(k: float):
		var t := da.interpolate_with(fine, k)
		t.origin.y = lerpf(da.origin.y, fine.origin.y, k * k) + 0.10 * sin(PI * k)
		n.transform = t, 0.0, 1.0, 0.42)
	tw.tween_callback(func(): Audio.suona(&"passo_agnellino", n.global_position, 0.0, 0.6))


# --- Checkpoint -----------------------------------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"partito": partito, "armato": armato}


func load_state(data: Dictionary) -> void:
	armato = bool(data.get("armato", false))
	if bool(data.get("partito", false)) and not partito:
		_vai_via()
