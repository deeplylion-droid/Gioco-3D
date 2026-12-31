class_name SpecchioGemello
extends Node3D
## Lo specchio del camerino non riflette: dietro il vetro c'è la stanza gemella, le stesse mesh con la z rovesciata intorno
## al muro. Le differenze sono la verità: tu non ci sei, un occhio non si chiude, e dietro i costumi c'è una porta aperta
## con la luce calda. La gemella esiste solo mentre sei nel camerino.
## Interruttore: [member gemello] falso, vetro nero.

@export var gemello := true
## Il momento in cui il riflesso fa una cosa che tu non hai fatto ([GemellaGiacca]). Falso: nello specchio non ci sei mai.
@export var disobbedisce := true
const LAMPADINE := 22

var acceso := false
var _camerini: CameriniShow
var _gemella: Node3D
var _costumi: CostumiAppesi
var _vetro: ShaderMaterial
var _bulbi: Array[MultiMeshInstance3D] = []
var _luci: Array[OmniLight3D] = []
var _t_acceso := -1.0
var _t := 0.0
var _dentro := 0.0
var _fiato := 0.0
var _bussate := 0
var _pulsante: MeshInstance3D
var _giacca: GemellaGiacca
var _dritte: Array[OmniLight3D] = []


func prepara(c: CameriniShow, stanza: Node3D, costumi: CostumiAppesi) -> void:
	_camerini = c
	_costumi = costumi
	var s := CameriniShow.SPECCHIO
	var cx := s.position.x + s.size.x * 0.5
	var cy := s.position.y + s.size.y * 0.5
	var v := MeshInstance3D.new()
	v.name = "Vetro"
	var q := QuadMesh.new()
	q.size = s.size
	v.mesh = q
	_vetro = ShaderMaterial.new()
	_vetro.shader = preload("res://scripts/show_quinte/specchio.gdshader")
	_vetro.set_shader_parameter(&"misura", s.size)
	v.material_override = _vetro
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.position = Vector3(cx, cy, CameriniShow.SPECCHIO_Z + 0.031)
	add_child(v)
	_gemella = Node3D.new()
	_gemella.name = "Gemella"
	_gemella.transform = Transform3D(Basis.from_scale(Vector3(1, 1, -1)), Vector3(0, 0, CameriniShow.SPECCHIO_Z * 2.0))
	add_child(_gemella)
	if gemello:
		_copia(stanza)
	_fai_lampadine(self, s)
	_fai_lampadine(_gemella, s)
	_fai_pulsante()
	# una lampada con la scala negativa sbaglia le sue ombre (la porta calda restava al buio): le luci gemelle stanno
	# dritte nel mondo, solo la posizione è specchiata
	for n in _gemella.find_children("*", "OmniLight3D", true, false):
		_dritte.append(n as OmniLight3D)
	if gemello and disobbedisce:
		_giacca = GemellaGiacca.new()
		_giacca.name = "Giacca"
		add_child(_giacca)
		_giacca.passata.connect(_e_passata)
	_gemella.visible = false
	_gemella.process_mode = Node.PROCESS_MODE_DISABLED


func _copia(stanza: Node3D) -> void:
	for n in stanza.get_children():
		if n is CampanaRicambio:
			var k := CampanaRicambio.new()
			k.name = "jilly_campana"
			k.position = (n as Node3D).position
			_gemella.add_child(k)
			# (l'ombra della campana si vede già di qua: di là costerebbe un'altra stanza disegnata sei volte)
			k._luce.shadow_enabled = false
		elif n is OcchiRicambio:
			var k := OcchiRicambio.new()
			k.non_si_chiude = 1
			k.muto = true
			k.transform = (n as Node3D).transform
			_gemella.add_child(k)
		elif n is CostumiAppesi:
			var o := n as CostumiAppesi
			var k := CostumiAppesi.new()
			k.da = o.da
			k.a = o.a
			k.nastri = o.nastri
			k.abiti = o.abiti
			k.seme = o.seme
			k.segui_giocatore = false
			k.scosta = 1.0
			k.libero = o.libero
			k.soffitto = o.soffitto
			k.varco = Vector3(CameriniShow.VANO_X, o.da.y, o.da.z)
			_gemella.add_child(k)
		elif n is MeshInstance3D:
			_gemella.add_child((n as MeshInstance3D).duplicate())
		elif n is Node3D and not (n is CollisionObject3D):
			_gemella.add_child(n.duplicate())
	# oltre il vano: un pezzo di corridoio caldo
	var p := PezziShow.new()
	var x := CameriniShow.VANO_X
	p.box(Vector3(1.6, 0.05, 1.7), Vector3(x, -0.03, 45.7), PezziShow.assi(), &"")
	p.box(Vector3(2.4, 2.9, 0.05), Vector3(x, 1.45, 46.5), _camerini._parato, &"")
	for l: float in [-1.0, 1.0]:
		p.box(Vector3(0.05, 2.9, 1.7), Vector3(x + l * 1.0, 1.45, 45.7), _camerini._parato, &"")
	p.box(Vector3(2.4, 0.05, 1.9), Vector3(x, 2.6, 45.7), PezziShow.assi_nere(), &"")
	# e oltre la porta d'ingresso, il corridoio buio
	p.box(Vector3(0.05, 2.6, 1.8), Vector3(CameriniShow.CAM.end.x + 1.0, 1.3, CameriniShow.CORR.get_center().y), _camerini._parato, &"")
	for l: float in [-1.0, 1.0]:
		p.box(Vector3(0.9, 2.6, 0.05), Vector3(CameriniShow.CAM.end.x + 0.6, 1.3, CameriniShow.CORR.get_center().y + l * 0.85), _camerini._parato, &"")
	p.box(Vector3(0.9, 0.05, 1.8), Vector3(CameriniShow.CAM.end.x + 0.6, 2.45, CameriniShow.CORR.get_center().y), PezziShow.assi_nere(), &"")
	p.box(Vector3(0.9, 0.05, 1.8), Vector3(CameriniShow.CAM.end.x + 0.6, -0.03, CameriniShow.CORR.get_center().y), PezziShow.moquette(), &"")
	p.chiudi(_gemella, "Oltre")
	_camerini._lampadina(Vector3(x + 0.1, 2.15, 45.6), _gemella, 4.0, 4.0, 0.36, true)


func _fai_lampadine(padre: Node3D, s: Rect2) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var sf := SphereMesh.new()
	sf.radius = 0.036
	sf.height = 0.072
	sf.radial_segments = 14
	sf.rings = 7
	mm.mesh = sf
	mm.instance_count = LAMPADINE
	for i in LAMPADINE:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _posto(i, s)))
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Lampadine"
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/show_quinte/lampadine.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	_bulbi.append(mi)
	var g := Node3D.new()
	g.name = "jilly_luci"
	padre.add_child(g)
	for k: float in [-1.0, 1.0]:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.70, 0.40)
		o.light_energy = 0.0
		o.omni_range = 5.0
		o.omni_attenuation = 1.2
		o.visible = false
		o.position = Vector3(s.position.x + s.size.x * (0.5 + 0.30 * k), s.end.y - 0.1, CameriniShow.SPECCHIO_Z + 0.35)
		o.set_meta(&"risveglio_ignora", true)
		g.add_child(o)
		_luci.append(o)


## Le ventidue lampadine: quattro per lato, quattordici sopra.
func _posto(i: int, s: Rect2) -> Vector3:
	var z := CameriniShow.SPECCHIO_Z + 0.105
	if i < 4:
		return Vector3(s.position.x - 0.06, s.position.y + 0.18 + i * 0.34, z)
	if i >= 18:
		return Vector3(s.end.x + 0.06, s.position.y + 0.18 + (21 - i) * 0.34, z)
	return Vector3(lerpf(s.position.x + 0.06, s.end.x - 0.06, (i - 4) / 13.0), s.end.y + 0.06, z)


## Il pulsante: un bottone rosso da camerino, da colpire col getto.
func _fai_pulsante() -> void:
	var n := Node3D.new()
	n.name = "Interruttore"
	n.position = CameriniShow.INTERRUTTORE + Vector3(0, 0, 0.03)
	add_child(n)
	var p := PezziShow.new()
	p.box(Vector3(0.17, 0.17, 0.045), Vector3(0, 0, 0.022), PezziShow.ottone(), &"")
	p.tubo(Vector3(0, 0.085, 0.02), Vector3(0, 1.9, 0.02), 0.011, PezziShow.ottone(), 8)
	p.chiudi(n, "Scatola")
	_pulsante = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.052
	c.bottom_radius = 0.058
	c.height = 0.035
	_pulsante.mesh = c
	_pulsante.rotation.x = PI * 0.5
	_pulsante.position.z = 0.062
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.04, 0.04)
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = Color(1.0, 0.10, 0.06)
	m.emission_energy_multiplier = 0.9
	_pulsante.material_override = m
	n.add_child(_pulsante)
	var h := WaterHitbox.new()
	h.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	h.name = "Bersaglio"
	h.classe = WaterHitbox.Classe.TOCCO
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.15
	cs.shape = sf
	h.add_child(cs)
	h.position.z = 0.06
	n.add_child(h)
	h.riuscito.connect(accendi)


func accendi() -> void:
	if acceso:
		return
	acceso = true
	_t_acceso = 0.0
	Audio.suona(&"faro_acceso", _pulsante.global_position, -6.0, 1.5)
	(_pulsante.material_override as StandardMaterial3D).emission_energy_multiplier = 0.15
	Regista.progresso(&"specchio_acceso")


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or _camerini == null:
		return
	var l := to_local(p.global_position)
	var r := CameriniShow.CAM.grow(0.9)
	var qui := r.has_point(Vector2(l.x, l.z)) and absf(l.y) < 3.0
	var vede := gemello and qui
	if _gemella.visible != vede:
		_gemella.visible = vede
		_gemella.process_mode = Node.PROCESS_MODE_INHERIT if vede else Node.PROCESS_MODE_DISABLED
	if _giacca:
		_giacca.visible = vede
	if not qui:
		if _giacca:
			_giacca.uscito()
		return
	for o in _dritte:
		o.global_basis = Basis.IDENTITY
	_t += delta
	if acceso and _t_acceso < 4.0:
		_t_acceso += delta
		var tot := 0.0
		for i in LAMPADINE:
			var k := smoothstep(i * 0.09, i * 0.09 + 0.25, _t_acceso)
			if i == 13:
				k *= 0.0                    # una è morta
			tot += k
			for b in _bulbi:
				b.multimesh.set_instance_custom_data(i, Color(k * 0.8, 0, 0, 0))
		for o in _luci:
			o.visible = true
			o.light_energy = 0.75 * tot / LAMPADINE
	# il fiato: ogni quattro secondi, sotto gli ottanta centimetri
	var s := CameriniShow.SPECCHIO
	var occhi := to_local(p.get_eye_position())
	var dist := occhi.z - CameriniShow.SPECCHIO_Z
	if dist < 0.85 and fmod(_t, 4.0) < 1.1:
		_fiato = move_toward(_fiato, 1.0, delta * 1.5)
		_vetro.set_shader_parameter(&"fiato_p", Vector2(occhi.x - s.position.x, occhi.y - 0.12 - s.position.y))
	else:
		_fiato = move_toward(_fiato, 0.0, delta * 0.42)
	_vetro.set_shader_parameter(&"fiato", _fiato)
	# la verità, per due secondi: la nave pende e gli attaccapanni scorrono tutti insieme
	if acceso:
		_dentro += delta
	var pende := smoothstep(1.4, 2.6, absf(Nave.gradi))
	var aria := 0.0
	if _dentro > 60.0:
		aria = 0.28 * maxf(0.0, sin(_t * 1.3))
	var vicino := l.distance_to(Vector3(CameriniShow.VANO_X, l.y, CameriniShow.DOVE_COSTUMI_Z)) < 1.0
	var spinta := 0.0
	if _giacca and acceso and _t_acceso > 2.6:
		_giacca.passo(p, _guarda_il_vetro(p, occhi), delta)
		spinta = 0.9 * _giacca.scosta()
	var voluto := maxf(spinta, maxf(maxf(pende if acceso else 0.0, aria), 0.55 if vicino else 0.0))
	var prima := _costumi.scosta
	_costumi.varco = Vector3(CameriniShow.VANO_X, _costumi.da.y, _costumi.da.z)
	_costumi.scosta = lerpf(prima, voluto, 1.0 - exp(-delta * 2.6))
	if prima < 0.30 and _costumi.scosta >= 0.30:
		SuoniShow.suona(self, "attaccapanni", to_global(_costumi.varco), 0.0)
	# a due minuti: quattro colpi, da dietro
	if _dentro > 120.0 and _bussate < 4 and _dentro > 120.0 + _bussate * 0.42:
		_bussate += 1
		SuoniShow.suona(self, "grancassa", to_global(Vector3(CameriniShow.VANO_X, 1.0, 46.0)), -6.0, 2.4)


## Il giocatore ha il vetro davanti agli occhi (largo: anche con la coda dell'occhio).
func _guarda_il_vetro(p: Player, occhi: Vector3) -> bool:
	var s := CameriniShow.SPECCHIO
	var c := Vector3(s.position.x + s.size.x * 0.5, s.position.y + s.size.y * 0.5, CameriniShow.SPECCHIO_Z)
	var verso := global_basis * (c - occhi)
	return (-p.camera.global_basis.z).dot(verso.normalized()) > 0.45


## È passata attraverso i costumi: suona di qua, dietro di te.
func _e_passata() -> void:
	SuoniShow.suona(self, "attaccapanni", to_global(_costumi.varco), 3.0, 0.92)
	Regista.progresso(&"specchio_disobbedisce")
