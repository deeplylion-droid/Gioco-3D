class_name InnestoRapide
extends Node3D
## Mette le rapide nella sala principale (innesti/sala/60_rapide_innesto.tscn, nell'origine della sala): la porta tiepida sul
## pianerottolo L1 con la riga rossa sotto, l'uscita sul pianerottolo T, la paratia che chiude la rampa F2, e la zona fra le due.
## - I file si caricano nel thread dal risveglio in poi (checkpoint 70), la zona si costruisce un pezzo per fotogramma, nascosta;
##   AttesaZone [constant ZONA] dice quando è pronta: la aspettano la porta della sala pompe e quella di L1.
## - Ripartendo da un checkpoint da 70 a 87 c'è subito, dietro lo schermo di caricamento.
## - Il fiume e le stanze dopo si caricano solo dal bivio delle rapide in poi (la meta [constant PRIMA], la legge risalita_gioco): le due
##   zone non stanno insieme in memoria per più di mezza strada. L'uscita su T aspetta loro.
## - Passato C2 (checkpoint 90 e lontano), le rapide si liberano.
## Falso [member attive] (o l'innesto spento da F9): la rampa F2 è aperta e la sala pompe aspetta la risalita, come nella 0.7.0.

const ZONA := &"rapide"
const PRIMA := &"rapide_prima_del_fiume"
const SCENA := "res://scenes/rapide/rapide.tscn"
const GIUNGLA := "res://assets/fiume_lento/%s.glb"
const MODELLI := ["palma_finta", "totem_tiki", "fiori", "corallo", "scimmia", "pappagallo", "tartaruga", "capanna_tiki", "liane", "corrimano_bambu", "griglia_scolo", "pallone", "paratia", "lampada_emergenza"]
const ORDINE_DA := 70
const ORDINE_A := 90
## Oltre questa distanza dal volume della zona non si disegna; oltre [constant LONTANO], passata, si libera (m).
const VISTA := 5.0
const LONTANO := 9.0
const VOLUME := AABB(Vector3(9.4, -12.5, 41.0), Vector3(46.0, 17.0, 46.0))
## Le due porte: il centro della soglia (mondo). Il muro va da x 9,1 a 9,4.
const L1 := Vector3(9.25, -5.425, 52.96)
const T := Vector3(9.25, -1.80, 45.88)
const PORTA := Vector2(1.2, 2.2)

@export var attive := true
var rapide: RapideGioco
var porta_l1: PortaManiglione
var porta_t: PortaManiglione
var _chiesti: PackedStringArray = []
var _da_chiedere: PackedStringArray = []
var _tenuti: Array[Resource] = []
var _costruendo := false
var _fondi: Array[MeshInstance3D] = []
var _riga: Array[Node3D] = []


static func risorse() -> PackedStringArray:
	var out := PackedStringArray([SCENA, "res://assets/rapide/roccia_rapide.glb", "res://assets/rapide/fenicottero.glb", "res://assets/rapide/alture.png", "res://assets/rapide/collisioni_rapide.scn", "res://assets/storia_disegni/disegno_r2.jpg", "res://scenes/creature/bambino_agnello.tscn",
			"res://assets/fiume_lento/mat_cemento.tres"])
	for k in ["roccia_ocra_col", "roccia_ocra_nrm", "roccia_ocra_orh", "cemento_nrm"]:
		out.append("res://assets/fiume_lento/texture/%s.jpg" % k)
	for m in MODELLI:
		out.append(GIUNGLA % m)
	out.append("res://assets/enigma_acquari/lampada_gabbia.glb")      # (la gabbia della sala: quasi sempre è già in memoria)
	for f in ResourceLoader.list_directory("res://assets/rapide/shader/"):
		if f.ends_with(".gdshader"):
			out.append("res://assets/rapide/shader/" + f)
	return out


func _ready() -> void:
	AttesaZone.non_pronta(ZONA)
	# (le prove che riguardano solo il fiume le spengono: Engine.set_meta(&"senza_rapide", true))
	if Engine.has_meta(&"senza_rapide"):
		attive = false
	if not attive:
		AttesaZone.pronta(ZONA)
		return
	_porte()
	var ordine := _ordine()
	Engine.set_meta(PRIMA, ordine < 84)
	if Engine.has_meta(&"risalita_subito"):
		Engine.set_meta(PRIMA, false)
	# (l'istantanea è già stata applicata: gli innesti si montano dopo. Il giocatore è già lì, il pavimento arriva in questo stesso fotogramma)
	if (GameState.luci == GameState.Luci.BLACKOUT and ordine >= ORDINE_DA and ordine < ORDINE_A) or Engine.has_meta(&"rapide_subito"):
		_metti(false)


func _exit_tree() -> void:
	Engine.remove_meta(PRIMA)


func _ordine() -> int:
	return int(GameState.snapshot.get("order", -1))


# --- Le porte e la paratia ------------------------------------------------------------------------------------------------

func _porte() -> void:
	# la sala pompe aspetta le rapide al posto della risalita (il raccordo lo aspetta già da sé)
	var sala := get_parent()
	var ponte := sala.get_node_or_null(^"Tecnici/Logica/SalaPompe/Maniglione") as PortaManiglione if sala else null
	if ponte:
		(func() -> void:
			if is_instance_valid(ponte):
				ponte.zona = ZONA).call_deferred()
	porta_l1 = _porta("PortaRapide", L1, 1.0, ZONA)
	porta_t = _porta("PortaUscita", T, -1.0, &"risalita")
	_fondo_nero(L1)
	_fondo_nero(T)
	_fondi_neri(true)
	if _ordine() >= ORDINE_A:
		CodaSala.dopo(self, _chiudi_porte)
	porta_l1.aperta.connect(func() -> void:
		_riga_d_oro(false))
	_riga_d_oro(true)
	# il foglio accanto alla porta: si salta di sasso in sasso, il pavimento è rosso; poi in barca, e la medusa che spinge
	_foglio("FoglioEntrata", "res://assets/storia_disegni/disegno_r1.jpg", Vector3(9.1, -5.425 + 1.15, 53.745), -90.0, 1.15)
	# la rampa F2 è murata: la paratia della nave, calata
	var p := (load(GIUNGLA % "paratia") as PackedScene).instantiate() as Node3D
	p.name = "ParatiaF2"
	add_child(p)
	p.scale = Vector3(2.60 / 3.4, 1.0, 0.55)
	p.position = Vector3(7.8, -5.425, 51.80)
	_corpo(p, Vector3(2.6, 2.62, 0.24), Vector3(7.8, -5.425 + 1.31, 51.80))


func _foglio(nome: String, quale: String, dove: Vector3, gradi: float, alto: float) -> void:
	var f := DisegnoBambino.new()
	f.name = nome
	f.disegno = load(quale)
	f.altezza = alto
	f.position = dove
	f.rotation_degrees.y = gradi
	add_child(f)


func _corpo(_n: Node, misura: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.name = "CorpoParatia"
	b.collision_layer = Layers.WORLD
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = misura
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = pos


## Una porta di ferro col maniglione: si apre verso [param verso] (+1 est, dentro le rapide; -1 ovest).
func _porta(nome: String, soglia: Vector3, verso: float, zona: StringName) -> PortaManiglione:
	var n := Node3D.new()
	n.name = nome
	add_child(n)
	n.position = soglia
	var ferro := Superfici.materiale("vernice", "tecnici", {"tinta": Color(0.42, 0.24, 0.10)}) if Superfici.NUOVE else null
	var telaio := Superfici.materiale("ruggine", "tecnici") if Superfici.NUOVE else null
	for q in [[Vector3(0.36, PORTA.y, 0.06), Vector3(0, PORTA.y * 0.5, -PORTA.x * 0.5 + 0.03)], [Vector3(0.36, PORTA.y, 0.06), Vector3(0, PORTA.y * 0.5, PORTA.x * 0.5 - 0.03)], [Vector3(0.36, 0.06, PORTA.x), Vector3(0, PORTA.y - 0.03, 0)]]:
		_scatola(n, q[0], q[1], telaio, "Telaio")
	var anta := _scatola(n, Vector3(0.055, PORTA.y - 0.09, PORTA.x - 0.13), Vector3(0, (PORTA.y - 0.09) * 0.5 + 0.025, 0), ferro, "Anta")
	for y in [-0.62, 0.0, 0.62]:
		for lato in [-1.0, 1.0]:
			_scatola(anta, Vector3(0.010, 0.07, PORTA.x - 0.50), Vector3(lato * 0.0338, y, 0.08), telaio, "Costa")
	# la battuta: tre listelli dalla parte da cui la porta non si apre, e una soglia bassa dietro l'anta. Senza, dalle fessure si vedeva
	# fuori dalla nave finché la zona non è caricata
	for q in [[Vector3(0.03, PORTA.y - 0.06, 0.07), Vector3(-0.045 * verso, (PORTA.y - 0.06) * 0.5, -PORTA.x * 0.5 + 0.09)], [Vector3(0.03, PORTA.y - 0.06, 0.07), Vector3(-0.045 * verso, (PORTA.y - 0.06) * 0.5, PORTA.x * 0.5 - 0.09)],
			[Vector3(0.03, 0.10, PORTA.x - 0.12), Vector3(-0.045 * verso, PORTA.y - 0.11, 0)], [Vector3(0.05, 0.024, PORTA.x - 0.12), Vector3(0.09, 0.012, 0)]]:
		_scatola(n, q[0], q[1], telaio, "Battuta")
	var barra := _scatola(anta, Vector3(0.05, 0.05, 0.72), Vector3(-0.085 * verso, -0.06, 0), telaio, "Barra")
	for z in [-0.30, 0.30]:
		_scatola(anta, Vector3(0.06, 0.05, 0.05), Vector3(-0.0600 * verso, -0.06, z), telaio, "Attacco")
	barra.name = "Maniglione"
	var cardine := Marker3D.new()
	cardine.name = "Cardine"
	n.add_child(cardine)
	cardine.position = Vector3(0.0, 0, -PORTA.x * 0.5 + 0.07)
	var p := PortaManiglione.new()
	p.name = "Porta"
	p.bloccata = false
	p.collisione_propria = true
	p.zona = zona
	# (+Z ruota verso +X con angolo positivo)
	p.angolo_apertura = 96.0 * verso
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.5, 0.7, 1.0)
	c.shape = s
	p.add_child(c)
	p.porta_path = ^"../Anta"
	p.cardine_path = ^"../Cardine"
	p.position = Vector3(0, 1.05, 0)
	n.add_child(p)
	p.aperta.connect(func() -> void: Audio.suona(&"porta_ponte_apre", p.global_position))
	p.attesa_iniziata.connect(func() -> void: Audio.suona(&"maniglione_bloccato", p.global_position, -2.0))
	return p


func _scatola(padre: Node, misura: Vector3, pos: Vector3, mat: Material, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = Superfici.scatola(misura)
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


## La luce che esce da sotto la porta: una riga rossa sul pavimento del pianerottolo. Di là c'è una brace accesa.
func _riga_d_oro(accesa: bool) -> void:
	if _riga.is_empty():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.95, 0.15, 0.02)
		var q := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.012, 0.022, PORTA.x - 0.14)
		q.mesh = b
		q.material_override = m
		q.name = "RigaDOro"
		q.position = L1 + Vector3(0.05, 0.012, 0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		var o := OmniLight3D.new()
		o.name = "LuceRigaDOro"
		o.light_color = Color(1.0, 0.19, 0.04)
		o.light_energy = 0.6
		o.omni_range = 2.2
		o.omni_attenuation = 1.6
		o.position = L1 + Vector3(-0.22, 0.05, 0)
		o.distance_fade_enabled = true
		o.distance_fade_begin = 12.0
		o.set_meta(&"risveglio_ignora", true)
		add_child(o)
		_riga = [q, o]
	for n in _riga:
		n.visible = accesa


# --- La zona --------------------------------------------------------------------------------------------------------------

func _process(_d: float) -> void:
	if not attive or _costruendo:
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p) or Game.uscendo:
		return
	var q := p.global_position
	var lontano := q.distance_to(q.clamp(VOLUME.position, VOLUME.end))
	var ordine := _ordine()
	if rapide:
		# (si vede da dentro, o dalle porte aperte)
		rapide.visible = lontano < 0.6 or lontano < VISTA and (porta_l1.is_open or porta_t.is_open)
		if rapide.progresso >= 4 or rapide.giro.fase != GiroRapide.Fase.NIENTE:
			Engine.set_meta(PRIMA, false)
		if ordine >= ORDINE_A and lontano > LONTANO:
			_togli()
		return
	if ordine < ORDINE_DA or ordine >= ORDINE_A or GameState.luci != GameState.Luci.BLACKOUT:
		return
	if _chiesti.is_empty():
		_chiesti = risorse()
		_da_chiedere = _chiesti.duplicate()
		return
	# (uno a fotogramma: chiederli tutti insieme ne costava uno da 60 ms)
	if not _da_chiedere.is_empty():
		var f := _da_chiedere[-1]
		_da_chiedere.resize(_da_chiedere.size() - 1)
		var st := Game.stato_thread(f)
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS and st != ResourceLoader.THREAD_LOAD_LOADED:
			Game.carica_in_thread(f)
		return
	for f in _chiesti:
		if Game.stato_thread(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	for f in _chiesti:
		var r := ResourceLoader.load_threaded_get(f) if Game.stato_thread(f) == ResourceLoader.THREAD_LOAD_LOADED else load(f)
		_tenuti.append(r)
	_costruendo = true
	await get_tree().process_frame
	_costruendo = false
	_metti(true)


func _metti(a_pezzi: bool) -> void:
	if rapide or _costruendo:
		return
	_costruendo = true
	var z := (load(SCENA) as PackedScene).instantiate() as RapideGioco
	z.name = "Rapide"
	z.a_pezzi = a_pezzi
	z.visible = not a_pezzi
	z.position = PiantaRapide.ORIGINE
	GameState.in_costruzione(z)
	add_child(z)
	if z.sole == null or z.giro == null:
		await z.pronta
	if not is_instance_valid(z) or not z.is_inside_tree():
		return
	if a_pezzi:
		await get_tree().process_frame
	GameState.ripristina(z)
	rapide = z
	_fondi_neri(false)
	_costruendo = false
	_tenuti.clear()
	AttesaZone.pronta(ZONA)


## Dietro le due porte, finché la zona non c'è, un fondo nero e solido: aperte o socchiuse non danno mai sul vuoto.
func _fondi_neri(si: bool) -> void:
	for f in _fondi:
		f.visible = si
		(f.get_node(^"Corpo") as StaticBody3D).collision_layer = Layers.WORLD if si else 0


func _fondo_nero(soglia: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.BLACK
	var f := _scatola(self, Vector3(0.04, PORTA.y + 0.10, PORTA.x + 0.10), soglia + Vector3(0.20, PORTA.y * 0.5, 0), m, "FondoNero")
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := StaticBody3D.new()
	b.name = "Corpo"
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.04, PORTA.y + 0.10, PORTA.x + 0.10)
	c.shape = s
	b.add_child(c)
	f.add_child(b)
	_fondi.append(f)


## Passate le rapide, le porte si richiudono e restano chiuse: di là non c'è più niente.
func _chiudi_porte() -> void:
	for p: PortaManiglione in [porta_l1, porta_t]:
		p.is_open = false
		p.in_attesa = false
		p.bloccata = true
		p._metti(0.0)
		for i in p._corpi.size():
			p._corpi[i].collision_layer = p._livelli[i]


func _togli() -> void:
	_chiudi_porte()
	_fondi_neri(true)
	GameState.parcheggia(rapide)
	rapide.queue_free()
	rapide = null
	_chiesti.clear()
	AttesaZone.non_pronta(ZONA)
