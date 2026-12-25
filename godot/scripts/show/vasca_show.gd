class_name VascaShow
extends Node3D
## La vasca dello show di Jilly (docs/visione/reparti/show_vasca.md): «facciamo lo spettacolo: tu metti la musica, lei
## balla». Costruisce la zona, tiene ReteShow (dov'è lei e cosa sente), la traduce in luce, corpo e gommoni, e segue la
## scaletta: tribuna, bordo, isola, palco, ultima nota, galleria. Le scene scritte stanno in RegiaShow.
## Coordinate locali: isola al centro, +Z verso la tribuna. Nel mondo sta in (−48; 0; −5).

signal tappa_cambiata(t: StringName)
signal finito
## Il giocatore è uscito dalla galleria: la zona si può togliere.
signal uscito

const POSTO_NEL_MONDO := Vector3(-48, 0, -5)
const ORDINI := {&"tribuna": 156, &"bordo": 157, &"isola": 158, &"palco": 159}
const PARTENZE := {
	&"tribuna": [Vector3(0, 2.6, 25.2), 0.0], &"bordo": [Vector3(-1.5, 0.05, 15.4), 0.0],
	&"isola": [Vector3(0.2, 0.36, 0.3), 0.0], &"palco": [Vector3(0.8, 0.33, -14.2), PI],
}
## Dove si suona l'ultima nota, e il pozzo da cui lei affiora.
const POSTO_NOTE := Vector3(0, 0.3, -19.4)

## Falso: niente enigma, la botola è aperta e dal palco si passa.
@export var attiva := true
## Lo spettacolo delle quattro all'ingresso (72 s, si può interrompere).
@export var spettacolo := true
## La spina che si stacca sull'ultimo gommone.
@export var con_spina := true
@export var tappa_iniziale: StringName = &"tribuna"
## Un pezzo per fotogramma ([method costruisci_a_pezzi]); se no tutta insieme nel _ready.
@export var costruzione_a_pezzi := false
## Montata nella sala: niente comincia finché il giocatore non ci entra (le quinte sono accanto, e lei è una sola).
@export var aspetta_giocatore := false

var rete := ReteShow.new()
var struttura: StrutturaShow
var acqua: AcquaDiLei
var lei: LeiShow
var gommoni: Array = [null]
var casse := {}
var grata: GrataShow
var campane: CampaneShow
## Le due scalette (Nuoto): quella del bordo si spegne quando gira l'argano.
var _scaletta_bordo: Marker3D
var luci: LuciShow
var regia: RegiaShow
var arredo: ArredoShow
var pubblico: PubblicoCartone
## I quattro del coro, seduti in mezzo ai cartoni: dondolano a tempo con la sigla.
var veri: PubblicoVero
var morte: MorteShow
var acque := {}
var argano: ArganoShow
var tappa: StringName = &""
var pronta := false
## Una scena della regia muove lei e la luce.
var in_scena := false
var botola_aperta := false

var _marker: Marker3D
var _barriera_sipario: CollisionShape3D
var _botola: Array[Node3D] = []
var _botola_forma: CollisionShape3D
var _guarda := Vector3.BACK
var _scia_t := 0.0


var _da_cominciare: StringName = &""


func _ready() -> void:
	add_to_group(&"persist")
	add_to_group(&"vasca_show")
	if not costruzione_a_pezzi:
		_costruisci()


func costruisci_a_pezzi() -> void:
	if not pronta:
		await _costruisci()


func _pausa() -> void:
	if costruzione_a_pezzi:
		# (tolta dalla scena a metà, per esempio cambiando partenza F9: aspetta di rientrarci; se intanto viene liberata, la
		# costruzione finisce lì, senza errori. Prima andava avanti fuori dalla scena, fino alla regia che cercava l'albero)
		if not is_inside_tree():
			await tree_entered
		await get_tree().process_frame
		if not is_inside_tree():
			await tree_entered


func _costruisci() -> void:
	struttura = StrutturaShow.new()
	struttura.name = "Struttura"
	add_child(struttura)
	struttura.costruisci()
	await _acque()
	await _gommoni()
	await _casse()
	grata = GrataShow.new()
	grata.name = "GrataB"
	grata.position = Vector3(-9.25, -3.0, -6.0)
	grata.posizione_disco = ReteShow.DISCO - grata.position
	add_child(grata)
	grata.disco_colpito.connect(rete.colpisci_disco)
	argano = ArganoShow.new()
	argano.name = "Argano"
	argano.position = Vector3(-0.62, 0.33, -0.55)
	add_child(argano)
	argano.girato.connect(_su_argano)
	await _pausa()
	campane = CampaneShow.new()
	campane.name = "Campane"
	add_child(campane)
	await _pausa()
	_barriere()
	_fai_botola()
	acqua = AcquaDiLei.new()
	acqua.name = "AcquaDiLeiShow"
	_marker = Marker3D.new()
	_marker.name = "PuntoUscita"
	add_child(_marker)
	acqua.punti_uscita = [_marker]
	acqua.profondita = 5.0
	acqua.zona_raggio = 60.0
	acqua.zona_dislivello = 12.0
	acqua.pausa_respinta = 0.3
	acqua.pausa_dopo = 0.1
	acqua.chiave_zona = &"vasca_show"
	# qui la presa è a tempo fisso (show_vasca.md 2.2): sotto il faro ti vede sempre, e con la tregua di 45 s dopo una presa
	# si attraverserebbe senza musica
	acqua.usa_senso = false
	add_child(acqua)
	acqua.pelo = to_global(Vector3(0, ReteShow.PELO, 0)).y
	acqua.respinta.connect(func(): _respinta = true)
	acqua.tornata_sotto.connect(_su_tornata_sotto)
	await _pausa()
	morte = MorteShow.new()
	morte.name = "Morte"
	morte.zona = self
	add_child(morte)
	acqua.presa.connect(func(): morte.comincia(AcquaDiLei._lei))
	await _pausa()
	lei = LeiShow.new()
	lei.name = "Lei"
	add_child(lei)
	var tent := TentacoliShow.new()
	tent.name = "Tentacoli"
	tent.zona = self
	add_child(tent)
	_scalette()
	await _pausa()
	luci = LuciShow.new()
	luci.name = "jilly_luci"        # (escluso dal 40% delle luci bianche: luci_bianche.gd)
	luci.zona = self
	add_child(luci)
	await _pausa()
	arredo = ArredoShow.new()
	arredo.name = "Arredo"
	arredo.zona = self
	arredo.a_pezzi = costruzione_a_pezzi
	add_child(arredo)
	if costruzione_a_pezzi:
		await arredo.costruisci()
	await _pausa()
	pubblico = PubblicoCartone.new()
	pubblico.name = "Pubblico"
	add_child(pubblico)
	await _pausa()
	veri = PubblicoVero.new()
	veri.name = "QuattroVeri"
	add_child(veri)
	var seduti := []
	for i in pubblico.posti_veri.size():
		# (i posti escono in ordine di fila, come SEDUTI)
		var q := PubblicoCartone.SEDUTI[i]
		seduti.append(Transform3D(Basis(Vector3.UP, PI + deg_to_rad(q.z)), pubblico.posti_veri[i] + Vector3(0, q.x, -q.y)))
	veri.metti(seduti)
	# (sono seduti lì davvero: non ci si passa attraverso, né loro né i ginocchi)
	var corpo := StaticBody3D.new()
	corpo.name = "CorpiVeri"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	add_child(corpo)
	for q in pubblico.posti_veri:
		Graybox.box_shape(corpo, Vector3(0.56, 1.5, 1.05), q + Vector3(0, 0.30, -0.42))
	veri.musica(false)
	Presenze.crea(self, &"cubo", &"manovella", Transform3D(Basis(Vector3.UP, PI), arredo.posto_cubo))
	await _pausa()
	_sipario_porta = arredo.sipario_porta()
	_fai_posto()
	_zona_luce()
	regia = RegiaShow.new()
	regia.name = "Regia"
	regia.zona = self
	add_child(regia)
	rete.fase_cambiata.connect(_su_fase)
	rete.musica_cambiata.connect(_su_musica)
	rete.canotto_cambiato.connect(_su_canotto)
	rete.grata_mossa.connect(func(su: bool): grata.muovi(su))
	rete.colpo_alla_grata.connect(func(n: int):
		grata.botta()
		Audio.suona(&"disco_lamiera_colpo", grata.global_position + Vector3.UP * 3.0, -4.0 + n * 0.2, 0.55)
		if n >= ReteShow.GRATA_COLPI:
			grata.piega())
	rete.attacca.connect(_su_attacca)
	rete.preso.connect(_su_preso)
	rete.attacco_annullato.connect(_su_annullato)
	pronta = true
	if tappa == &"":
		vai_alla_tappa(tappa_iniziale)


# --- Costruzione ------------------------------------------------------------------------------------------------------

## La scheda di luce della zona (RegiaLuce): buia ma leggibile, il riempimento freddo della notte, la foschia dei fari.
func _zona_luce() -> void:
	var s := SchedaLuce.new()
	s.classe = SchedaLuce.Classe.B
	s.alto = Color(0.15, 0.21, 0.36)
	s.basso = Color(0.06, 0.04, 0.09)
	s.energia = 0.8
	s.esposizione = 1.3
	s.contrasto = 1.15
	s.senza_nebbia = 3.2
	s.nebbia = 0.010
	s.grado = &"show"
	s.fuoco = 30.0
	s.fuoco_sfuma = 20.0
	var z := ZonaLuce.nuova(&"show_vasca", AABB(Vector3(-16.5, -7.0, -22.0), Vector3(29.0, 19.0, 49.0)), 1)
	z.schede = {&"viva": s} as Dictionary[StringName, SchedaLuce]
	add_child(z)


func _acque() -> void:
	for a in [["Vasca", Vector3(0, 0, 0), Vector2(18, 26), -6.0], ["CanaleA", Vector3(-10.55, 0, 14.55), Vector2(9.3, 3.1), -3.0],
			["BacinoA", Vector3(-12.9, 0, 10.5), Vector2(4.6, 5.0), -3.0], ["BacinoB", Vector3(-12.1, 0, -6.0), Vector2(6.2, 4.8), -3.0],
			["Pozzo", Vector3(0, 0, -15.3), Vector2(6.0, 4.6), -4.0]]:
		var w := WaterBody.new()
		w.name = "Acqua" + a[0]
		w.size = a[2]
		w.position = a[1]
		var grande: bool = a[0] == "Vasca"
		w.style = stile(a[0])
		w.planar_reflection_on_high = grande
		w.simulate_ripples = grande or a[0] == "CanaleA" or a[0] == "Pozzo"
		w.ripple_wave_speed = 1.6 if grande else 0.8
		w.capture_env_cubemap = grande
		w.env_box_min = Vector3(-10.4, -0.4, -21.5)
		w.env_box_max = Vector3(10.5, 11.5, 26.0)
		w.env_capture_height = 2.5
		add_child(w)
		var y := to_global(Vector3.ZERO).y
		w.max_level = y
		w.bottom = y + float(a[3])
		w.level = y + ReteShow.PELO
		acque[a[0]] = w
		await _pausa()
		var v := WaterVolume.new()
		v.name = "Volume" + a[0]
		add_child(v)
		var h: float = ReteShow.PELO - float(a[3])
		Graybox.box_shape(v, Vector3((a[2] as Vector2).x, h, (a[2] as Vector2).y), (a[1] as Vector3) + Vector3.UP * (ReteShow.PELO - h * 0.5))


static func stile(quale: String) -> WaterStyle:
	var s := WaterStyle.new()
	# lo specchio nero: poca luce che torna da sotto, superficie liscia
	s.absorption = Vector3(0.55, 0.20, 0.15)
	s.turbidity = 0.05
	s.scatter_color = Color(0.03, 0.20, 0.24)
	s.scatter_ambient = 0.006
	s.roughness = 0.02
	s.wave_strength_a = 0.035
	s.wave_strength_b = 0.03
	s.wave_speed = 0.035
	s.reflection_strength = 1.25
	s.foam_shore_amount = 0.12
	s.foam_shore_width = 0.1
	s.caustics_strength = 0.8
	s.glow_scatter = 3.0
	s.underwater_fog_color = Color(0.004, 0.03, 0.035)
	if quale == "BacinoB":
		s.scum_amount = 0.6
		s.wave_strength_a = 0.01
		s.wave_strength_b = 0.01
	return s


## Si nuota nella vasca (scripts/player/nuoto.gd). Muri, bordo, isola e palco non sono un appiglio, se no l'enigma si salta a
## nuoto: si sale dai gommoni all'ormeggio e dalle due scalette.
const NON_CI_SI_SALE := &"non_ci_si_aggrappa"


func _scalette() -> void:
	var volumi: Array[WaterVolume] = []
	for n in get_children():
		if n is WaterVolume:
			n.nuotabile = true
			volumi.append(n)
	for n in struttura.get_children():
		if n is CollisionObject3D:
			n.add_to_group(NON_CI_SI_SALE)
	for q: Array in [["ScalettaIsola", Vector3(ReteShow.SCALETTA_ISOLA.x, 0.12, -1.25)], ["ScalettaBordo", Vector3(ReteShow.SCALETTA_BORDO.x, 0.05, 13.75)]]:
		var m := Marker3D.new()
		m.name = q[0]
		m.position = q[1]
		add_child(m)
		(get_node(^"VolumeVasca") as WaterVolume).scalette.append(m)
		_scaletta_bordo = m


func _gommoni() -> void:
	var colori := [Color.BLACK, Color(0.9, 0.34, 0.1), Color(0.93, 0.7, 0.12), Color(0.75, 0.12, 0.1), Color(0.9, 0.38, 0.1)]
	var anelli := [Vector3.ZERO, Vector3(-2.6, -0.14, 12.968), Vector3(0.654, -0.25, 1.6253), Vector3(0.654, -0.25, -1.6253), Vector3(4.6, -0.20, -12.968)]
	for i in range(1, 5):
		var g := GommoneShow.new()
		g.name = "Gommone%d" % i
		g.indice = i
		g.colore = colori[i]
		g.anello = anelli[i]
		g.dove = ReteShow.ORMEGGI[i]
		add_child(g)
		gommoni.append(g)
		await _pausa()
		# la piastra e l'anello nel muro
		var ferro := StandardMaterial3D.new()
		ferro.albedo_color = Color(0.3, 0.28, 0.26)
		ferro.metallic = 0.7
		ferro.roughness = 0.6
		var via := Vector3(anelli[i].x if i in [2, 3] else 0.0, 0.0, anelli[i].z).normalized() * (1.0 if i in [2, 3] else -1.0)
		var pi := PezziVasca.box(self, Vector3(0.13, 0.13, 0.03), anelli[i] - via * 0.017, ferro, "PiastraOrmeggio%d" % i)
		pi.basis = Basis.looking_at(via, Vector3.UP)


func _casse() -> void:
	# A: su un palo nel bacino, girata verso il grigliato; B: appesa al soffitto della nicchia; C: sopra l'isola
	for c in [["A", Vector3(-13.0, 2.15, 8.35), Vector3(-5.5, 1.4, 14.4)], ["B", Vector3(-12.2, 2.3, -6.0), Vector3(0, 1.8, 0)],
			["C", Vector3(0.0, 3.4, 0.0), Vector3(0, 3.4, 13.0)]]:
		var k := CassaShow.new()
		k.name = "Cassa" + c[0]
		k.nome = c[0]
		k.position = c[1]
		k.appesa_a = {"A": -3.0, "B": 4.5, "C": StrutturaShow.ALTO}[c[0]]
		add_child(k)
		var verso: Vector3 = c[2] - c[1]
		verso.y = 0.0
		k.basis = Basis.looking_at(-verso.normalized(), Vector3.UP)
		k.premuta.connect(func(n: String): rete.suona(n))
		casse[c[0]] = k
		await _pausa()


func _barriere() -> void:
	var c := StaticBody3D.new()
	c.name = "Barriere"
	c.collision_layer = Layers.BARRIERS
	c.collision_mask = 0
	add_child(c)
	# il sipario d'acqua: finché l'argano non gira, al palco non si arriva
	_barriera_sipario = Graybox.box_shape(c, Vector3(20.9, 8.0, 0.3), Vector3(0, 4.0, -12.85))
	# la nicchia di A oltre il grigliato, e la banchina ovest
	Graybox.box_shape(c, Vector3(6.4, 5.0, 0.2), Vector3(-12.6, 2.5, 13.1))
	Graybox.box_shape(c, Vector3(0.2, 5.0, 4.4), Vector3(-9.6, 2.5, 11.0))
	Graybox.box_shape(c, Vector3(0.4, 5.0, 22.0), Vector3(-9.2, 2.5, -2.0))
	Graybox.box_shape(c, Vector3(0.4, 5.0, 26.5), Vector3(9.2, 2.5, 0.05))
	# (e il suo capo sul bordo: di là ci sono le quinte accatastate)
	Graybox.box_shape(c, Vector3(1.4, 5.0, 0.2), Vector3(9.9, 2.5, 13.2))
	# il grigliato sopra il canale: ci si cammina (il disegno lo fa ArredoShow)
	Graybox.box_shape(struttura.corpo_di("grata"), Vector3(10.8, 0.06, 3.5), Vector3(-10.0, -0.03, 14.85))


func _fai_botola() -> void:
	var b := StrutturaShow.BOTOLA
	var x0: float = b[0]
	var larga: float = b[1] - x0
	var c := AnimatableBody3D.new()
	c.name = "Botola"
	c.collision_layer = Layers.WORLD
	c.collision_mask = 0
	c.sync_to_physics = false
	add_child(c)
	_botola_forma = Graybox.box_shape(c, Vector3(larga, 0.10, b[3] - b[2]), Vector3(x0 + larga * 0.5, 0.25, (b[2] + b[3]) * 0.5))
	for s in 2:
		var perno := Node3D.new()
		perno.name = "Anta%d" % s
		perno.position = Vector3(x0 + larga * 0.5, 0.29, b[2] if s == 0 else b[3])
		add_child(perno)
		var meta: float = (b[3] - b[2]) * 0.5
		var m := PezziVasca.box(perno, Vector3(larga, 0.05, meta - 0.004), Vector3(0, -0.02, (meta - 0.004) * 0.5 * (1.0 if s == 0 else -1.0)),
				struttura.materiale("metallo"), "Lamiera")
		m.name = "Lamiera"
		_botola.append(perno)


func apri_botola(su: bool, subito := false) -> void:
	botola_aperta = su
	_botola_forma.set_deferred(&"disabled", su)
	for s in 2:
		# le ante cadono verso il basso, contro i fianchi della scala
		var ang := deg_to_rad(88.0) * (1.0 if s == 0 else -1.0) if su else 0.0
		if subito:
			_botola[s].rotation.x = ang
		else:
			var tw := create_tween()
			tw.tween_property(_botola[s], "rotation:x", ang, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if not subito:
		Audio.suona(&"disco_lamiera_colpo", to_global(Vector3(5.2, 0.3, -19.4)), 2.0, 0.6)


# --- Tappe e checkpoint -----------------------------------------------------------------------------------------------

func punto_tappa(t: StringName) -> Transform3D:
	var v: Array = PARTENZE[t]
	return global_transform * Transform3D(Basis(Vector3.UP, v[1]), v[0])


## Rimette tutto come all'inizio di una tappa (ripartenza, partenza di prova).
func vai_alla_tappa(t: StringName) -> void:
	regia.ferma()
	_segna(t)
	in_scena = false
	acqua.lascia()
	rete.riparti(&"bordo" if t == &"tribuna" else t)
	for i in range(1, 5):
		var g: GommoneShow = gommoni[i]
		if rete.canotti[i] == ReteShow.Canotto.SCOPPIATO:
			g.scoppia()
			g.metti_subito(Vector3(3.9, ReteShow.PELO, 2.9) if i == 2 else Vector3(-7.2, ReteShow.PELO, 9.0))
		else:
			g.intero()
			g.metti_subito(rete.posto_canotto(i))
	grata.dritta()
	grata.muovi(false, true)
	campane.riparti()
	argano.imposta(rete.argano_girato)
	_apri_sipario(rete.sipario_aperto)
	apri_botola(not attiva, true)
	_scaletta_bordo.visible = not rete.argano_girato
	luci.riparti(t)
	for k in casse:
		casse[k].viva = rete.casse_vive[k]
		casse[k].visible = k != "A" or rete.casse_vive["A"]
		casse[k].resta = 0.0
		casse[k].suona(false)
	_applica_lei()
	lei.subito()
	if not attiva:
		return
	_da_cominciare = t if aspetta_giocatore and not _giocatore_qui() else &""
	acqua.abilitata = _da_cominciare == &""
	if _da_cominciare == &"":
		regia.comincia(t)


## Il giocatore è nella zona (dalla porta in cima alla tribuna alla galleria).
func _giocatore_qui() -> bool:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return false
	var l := to_local(p.global_position)
	return l.x > -16.0 and l.x < 12.5 and l.z > -22.0 and l.z < 25.7 and l.y > -7.0 and l.y < 12.0


## Uscito dalla galleria nel corridoio: lei resta indietro e la zona ha finito.
func esci() -> void:
	# (numero saltato, o interrotto da una presa: la foto arriva lo stesso, una volta sola)
	if Regista.visto(&"ultima_nota") and regia.foto_fatte == 0 and not FotoSpeciali.ha(&"palco"):
		await regia._foto()
	regia.ferma()
	acqua.lascia()
	acqua.abilitata = false
	uscito.emit()


var _sipario_porta: StaticBody3D


func _segna(t: StringName) -> void:
	if tappa != t:
		tappa = t
		var tirato := t != &"tribuna"
		_sipario_porta.visible = tirato
		_sipario_porta.collision_layer = Layers.WORLD if tirato else 0
		tappa_cambiata.emit(t)


## Il giocatore ha raggiunto una tappa: si salva qui.
func raggiunta(t: StringName) -> void:
	if ORDINI.get(t, 0) <= ORDINI.get(tappa, 0):
		return
	_segna(t)
	if GameState.player:
		GameState.capture_snapshot("show_" + t, ORDINI[t], punto_tappa(t))


func save_state() -> Dictionary:
	return {"tappa": tappa}


func load_state(d: Dictionary) -> void:
	vai_alla_tappa(StringName(d.get("tappa", tappa_iniziale)))


# --- Il posto vuoto e la foto -------------------------------------------------------------------------------------------

var _siediti: Interactable
var _luce_posto: SpotLight3D


func _fai_posto() -> void:
	_siediti = Interactable.new()
	_siediti.name = "PostoLibero"
	_siediti.prompt = "Siediti"
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.55, 0.9, 0.6)
	f.shape = b
	_siediti.add_child(f)
	_siediti.position = pubblico.vuoto + Vector3(0, 0.25, 0)
	add_child(_siediti)
	_siediti.interacted.connect(func(_chi: Node): regia.siediti())
	# il filo di luce sul posto: dal castello del seguipersona, prima che il faro si accenda
	_luce_posto = SpotLight3D.new()
	_luce_posto.name = "LucePosto"
	_luce_posto.light_color = Color(1.0, 0.80, 0.55)
	_luce_posto.spot_range = 18.0
	_luce_posto.spot_attenuation = 0.5
	_luce_posto.spot_angle = 5.5
	_luce_posto.light_energy = 9.0
	_luce_posto.shadow_enabled = false
	add_child(_luce_posto)
	_luce_posto.look_at_from_position(to_global(LuciShow.CABINA + Vector3(-0.3, -0.5, -0.3)), to_global(pubblico.vuoto + Vector3(0, 0.15, 0)), Vector3.UP)
	posto_libero(false)


func posto_libero(si: bool) -> void:
	_siediti.enabled = si
	_luce_posto.visible = si


## Da dove guarda la foto: in piedi sul bordo, il palco in mezzo.
func punto_foto() -> Transform3D:
	return global_transform * Transform3D(Basis(), Vector3(0.6, 1.9, 3.4)).looking_at(Vector3(0.2, 1.9, -17.0), Vector3.UP)


# --- Ogni passo -------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not pronta or not attiva or GameState.is_dying:
		return
	if _da_cominciare != &"":
		if not _giocatore_qui():
			return
		var t := _da_cominciare
		_da_cominciare = &""
		acqua.abilitata = true
		if t == &"tribuna" and int(GameState.snapshot.get("order", -1)) < ORDINI[t]:
			GameState.capture_snapshot("show_tribuna", ORDINI[t], punto_tappa(t))
		regia.comincia(t)
	_posto_giocatore()
	_tanica()
	rete.passo(delta)
	for i in range(1, 5):
		var g: GommoneShow = gommoni[i]
		if g.scoppiato:
			continue
		g.dove = rete.posto_canotto(i)
		g.ormeggiato = rete.pronto(i)
		# (da quello che culla lei non si sale)
		if g.ormeggiato == g.corpo.is_in_group(NON_CI_SI_SALE):
			if g.ormeggiato:
				g.corpo.remove_from_group(NON_CI_SI_SALE)
			else:
				g.corpo.add_to_group(NON_CI_SI_SALE)
		g.pende = 0.05 * sin(Time.get_ticks_msec() * 0.0016 + i) if rete.canotti[i] == ReteShow.Canotto.CULLA else 0.0
		g.pende_verso = Vector3.RIGHT
	if rete.cassa != "":
		casse[rete.cassa].resta = clampf(rete.musica_t / ReteShow.DURATA_SIGLA, 0.0, 1.0)
	_tieni_la_luce()
	_applica_lei()
	_conta_vista(delta)
	_scia(delta)


var _tanica_ferma := false


## La tanica non tira verso di lei finché il giocatore è qui: la si vede sempre (accordo con l'interfaccia).
func _tanica() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var l := to_local(p.global_position)
	var qui := l.x > -16.5 and l.x < 12.5 and l.z > -22.0 and l.z < 26.5 and l.y > -7.0 and l.y < 12.0
	if qui != _tanica_ferma:
		_tanica_ferma = qui
		ReservoirGauge.tira_zona = 0.0 if qui else 1.0


func _exit_tree() -> void:
	if _tanica_ferma:
		ReservoirGauge.tira_zona = 1.0


func _posto_giocatore() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var l := to_local(p.global_position)
	rete.giocatore = l
	if p.nuoto.attivo():
		rete.posto = ReteShow.Posto.ACQUA
		return
	for i in range(1, 5):
		var g: GommoneShow = gommoni[i]
		if not g.scoppiato and ReteShow._pianta(g.posizione(), l) < ReteShow.CANOTTO_R and l.y > -0.45 and l.y < 0.6:
			rete.posto = ReteShow.Posto.GOMMONE
			if i == 4 and p.is_on_floor() and con_spina and rete.tocca_ultimo():
				regia.spina()
			return
	if not p.is_on_floor():
		return
	rete.posto = ReteShow.Posto.SALVO
	var r := Vector2(l.x, l.z).length()
	if r < ReteShow.ISOLA_R + 0.2:
		if rete.spina:
			rete.riaccendi()
			luci.riaccendi()
	elif l.z < -12.9 and l.y > 0.1 and rete.sipario_aperto:
		# (chi ha saltato l'ultimo gommone con la spinta: la spina si stacca qui)
		if con_spina and tappa != &"palco" and rete.tocca_ultimo():
			regia.spina()
		if tappa != &"palco":
			raggiunta(&"palco")
			regia.comincia(&"palco")
	elif l.z < 17.0 and l.z > 12.9 and l.y < 0.3 and tappa == &"tribuna":
		raggiunta(&"bordo")
		regia.comincia(&"bordo")


## La luce di AcquaDiLei sta dove dice la rete (fuori dagli attacchi, che la muovono da sé).
func _tieni_la_luce() -> void:
	if rete.fase == ReteShow.Fase.ATTACCO or acqua.fase != AcquaDiLei.Fase.LONTANA:
		return
	var q := to_global(rete.pos)
	if AcquaDiLei.chi_la_usa() != acqua or acqua._giro.size() != 1:
		if not acqua.puo_venire():
			return
		acqua.percorri(PackedVector3Array([q, q + Vector3.RIGHT * 0.01]), 1.0, null, 0.0)
	acqua._giro = PackedVector3Array([q])
	acqua._giro_i = 0
	acqua._una_volta = false


## La luce di AcquaDiLei adesso (nel mondo).
func luce_di_lei() -> Vector3:
	return acqua.punto_luce if AcquaDiLei.chi_la_usa() == acqua else to_global(rete.pos)


const SI_AFFACCIA := 4.5
const SI_AFFACCIA_OGNI := 26.0
## Quanti secondi la si è vista davvero, per tappa (in campo e fuori dall'acqua): il conto lo tiene la mente di lei.
var in_vista := {}


func _conta_vista(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var chi: Node3D = lei.corpo if lei.modo == LeiShow.Modo.SU else (AcquaDiLei._lei if lei.modo == LeiShow.Modo.VIA else null)
	if cam == null or chi == null or not is_instance_valid(chi) or not chi.is_visible_in_tree():
		return
	if lei.modo == LeiShow.Modo.VIA and AcquaDiLei.chi_la_usa() != acqua:
		return
	if cam.is_position_in_frustum(chi.global_position + Vector3.UP * 3.6):
		in_vista[tappa] = float(in_vista.get(tappa, 0.0)) + delta


func _applica_lei() -> void:
	if in_scena:
		return
	var p := rete.giocatore
	lei.dove = rete.pos
	lei.quota = NAN
	lei.sguardo = 1.0 if rete.fase == ReteShow.Fase.INTERDETTA else 0.0
	if rete.acqua_t > 0.0:
		# sale dal fondo verso di te
		lei.modo = LeiShow.Modo.SOTTO
		lei.guarda = Vector3(p.x - rete.pos.x, 0, p.z - rete.pos.z)
		lei.clip("supina")
		return
	match rete.fase:
		ReteShow.Fase.CULLA:
			# sta su quando ci arriva, e ogni tanto; se no resta la luce sotto i gommoni (in vista meno di 100 s in tutto lo show)
			if fmod(rete._t, SI_AFFACCIA_OGNI) > SI_AFFACCIA:
				lei.modo = LeiShow.Modo.SOTTO
				lei.guarda = Vector3.BACK
				lei.clip("supina")
				return
			lei.modo = LeiShow.Modo.SU
			lei.guarda = p - rete.pos if Vector2(p.x, p.z).length() < 3.0 else Vector3.BACK
			if tappa == &"isola":
				# il mento sulle mani, sul gradino basso: aspetta il tuo numero
				lei.dove = Vector3(0, -1.0, -2.72)
				lei.emersa = 0.34
				lei.sguardo = 1.0
				lei.guarda = Vector3.BACK
				lei.clip("mento")
			else:
				lei.emersa = 0.95
				lei.clip("culla")
		ReteShow.Fase.BALLA:
			lei.modo = LeiShow.Modo.SU
			lei.emersa = 1.0
			# gira su se stessa, piano, e intorno all'isola
			_giro_ballo = wrapf(_giro_ballo + 0.03, -PI, PI)
			lei.guarda = Vector3(sin(_giro_ballo), 0, cos(_giro_ballo))
			lei.clip("giravolta" if fmod(rete._t, 6.0) < 3.0 else "aspetta_applauso")
		ReteShow.Fase.SENTE:
			lei.modo = LeiShow.Modo.SU
			lei.emersa = 1.0
			if casse.has(rete.cassa):
				lei.guarda = casse[rete.cassa].position - rete.pos
			lei.clip("ascolta")
		ReteShow.Fase.RIORDINA:
			lei.modo = LeiShow.Modo.SU
			lei.emersa = 0.95
			lei.guarda = Vector3.BACK
			lei.clip("culla")
		ReteShow.Fase.VA, ReteShow.Fase.TORNA:
			lei.modo = LeiShow.Modo.SOTTO
			lei.clip("supina")
			lei.guarda = rete.verso
		ReteShow.Fase.ASCOLTA, ReteShow.Fase.SBARRE, ReteShow.Fase.INTERDETTA:
			lei.modo = LeiShow.Modo.SU
			lei.emersa = 0.9
			if casse.has(rete.cassa):
				lei.guarda = casse[rete.cassa].position - rete.pos
			elif rete.fase == ReteShow.Fase.INTERDETTA:
				lei.guarda = p - rete.pos
			lei.clip("ascolta")
		ReteShow.Fase.CHIUSA:
			lei.modo = LeiShow.Modo.SU
			lei.emersa = 0.75
			lei.dove = Vector3(-11.0, -1.0, -6.0)
			lei.guarda = Vector3.RIGHT
			lei.clip("inseguimento/colpo_grata")
		ReteShow.Fase.ATTACCO:
			lei.modo = LeiShow.Modo.VIA
	lei.guarda.y = 0.0
	if lei.guarda.length() < 0.05:
		lei.guarda = Vector3.BACK


## La scia a V sul pelo, dove passa, e l'acqua che si muove intorno a lei quando è su.
func _scia(delta: float) -> void:
	_scia_t -= delta
	if _scia_t > 0.0:
		return
	var w: WaterBody = _acqua_a(rete.pos)
	if w == null:
		return
	if rete.velocita > 0.5:
		_scia_t = 0.12
		w.add_impulse(to_global(rete.pos), 0.35, 0.010 + 0.002 * rete.velocita, 0.08)
	elif lei.modo == LeiShow.Modo.SU:
		_scia_t = 0.7
		w.add_impulse(to_global(rete.pos), 0.9, 0.006, 0.0)


func _acqua_a(q: Vector3) -> WaterBody:
	if absf(q.x) <= 9.0 and absf(q.z) <= 13.0:
		return acque["Vasca"]
	if q.z < -13.0:
		return acque["Pozzo"]
	if q.z > 13.0:
		return acque["CanaleA"]
	return acque["BacinoB"] if q.z < 0.0 else acque["BacinoA"]


# --- Quello che succede -----------------------------------------------------------------------------------------------

var _respinta := false
var _giro_ballo := 0.0


func _su_fase(f: ReteShow.Fase) -> void:
	regia.fase(f)


func _su_musica(c: String) -> void:
	veri.musica(c != "")
	for k in casse:
		casse[k].suona(k == c)
		if k != c:
			casse[k].resta = 0.0


func _su_canotto(i: int, s: ReteShow.Canotto) -> void:
	if s == ReteShow.Canotto.SCOPPIATO and gommoni[i]._scappa_t <= 0.0:
		gommoni[i].scoppia()


func _su_attacca(q: Vector3) -> void:
	_respinta = false
	_marker.position = Vector3(q.x, ReteShow.PELO - 2.45, q.z)
	if not acqua.chiama(_marker):
		# adesso non può uscire (un bambino in vista): riprova fra poco
		rete.fine_attacco(false)


## Presa nell'acqua, dal fondo: il viso di lei sott'acqua (la morte approvata il 24 dicembre).
func _su_preso() -> void:
	if GameState.is_dying or not rete.preso_in_acqua:
		return
	var p := GameState.player
	if p == null:
		return
	lei.modo = LeiShow.Modo.SU
	var davanti := -p.camera.global_basis.z
	davanti.y = 0.0
	davanti = (global_basis.inverse() * davanti).normalized() if davanti.length() > 0.1 else Vector3.FORWARD
	lei.dove = to_local(p.global_position) + davanti * 1.5
	lei.guarda = -davanti
	# l'occhio all'altezza della camera, sotto il pelo
	lei.quota = ReteShow.PELO - 0.45 - 1.95
	lei.clip("inseguimento/presa")
	lei.subito()
	lei.corpo.add_to_group(&"medusa_che_prende")
	Audio.suona(&"tuffo", p.global_position, 2.0, 0.5)
	GameState.kill_player(&"medusa")


func _su_annullato() -> void:
	# la musica vince: la luce riparte da dov'è
	if acqua.fase in [AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO]:
		rete.pos = _in_rete(to_local(acqua._luce.global_position))
		acqua._cambia(AcquaDiLei.Fase.LONTANA)
		acqua._giro = PackedVector3Array([to_global(rete.pos)])


func _su_tornata_sotto() -> void:
	rete.pos = _in_rete(Vector3(_marker.position.x, -1.0, _marker.position.z))
	rete.fine_attacco(_respinta)


func _in_rete(q: Vector3) -> Vector3:
	var r := Vector2(clampf(q.x, -8.2, 8.2), clampf(q.z, -12.2, 12.2))
	if r.length() < ReteShow.ISOLA_R + 0.7:
		r = r.normalized() * (ReteShow.ISOLA_R + 0.7) if r.length() > 0.01 else Vector2(3, 0)
	return Vector3(r.x, -1.0, r.y)


func _su_argano() -> void:
	if not rete.gira_argano():
		argano.imposta(false)
		return
	_scaletta_bordo.visible = false
	regia.argano()


## L'ultimo strattone della catena: il sipario d'acqua si apre dal centro (solo quando lei ha ripreso i gommoni 3 e 4).
func apri_il_sipario() -> void:
	_apri_sipario(true)
	luci.apri_sipario()


func _apri_sipario(su: bool) -> void:
	_barriera_sipario.set_deferred(&"disabled", su)


## Fine della zona: la botola si è aperta, lei non prende più.
func chiudi_gioco() -> void:
	apri_botola(true)
	finito.emit()
