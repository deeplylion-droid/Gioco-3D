class_name RegiaRisveglio
extends Node3D
## Il risveglio della sala pompe, secondo per secondo (build di stupore, tecnici 3): un orologio solo e la tabella come
## dati ([method tabella]). La festa torna per cinque secondi e si spezza una nota prima della fine; nel nero resta negli
## occhi la stanza, coi bambini dentro gli stivaletti ([Fosfene]); poi dal fondo della vasca sale il rosa, lei prova a
## finire la canzone, la sbaglia, e una mano grande come il soffitto si chiude sulla luce. Cucù.
## La fa partire RisveglioSalaPompe, che tiene la logica, i salvataggi e i segnali; i comandi restano sempre al
## giocatore e la porta si apre a 0,9 s. Chi è già nel corridoio vede la sua ombra nel riquadro della porta, e le dita
## che le si chiudono attorno. Coordinate locali di Tecnici; sta sotto il nodo Tecnici.
## Per tornare com'era: RisveglioSalaPompe.regia_nuova = false.

## [param momento]: il nome della riga della tabella appena passata (per i test, l'audio e il regista).
signal passato(momento: StringName, t: float)
## 26,5 s: la luce di lei se n'è andata nel tubo.
signal lezione_finita
## 28,0 s: la nave che muore, le rosse accese.
signal finita

const VASCA := Vector3(36.5, 0.0, 0.9)
const PELO := -0.15
## La luce di lei sotto il pelo, a 40 cm dal fondo.
const LUCE_Y := -1.30
const ROSA := Color(1.0, 0.34, 0.66)
const ROSA_LATTE := Color(0.34, 0.07, 0.19, 1.0)
## Strato di quello che fa ombra alla luce di lei: la mano, i muri attorno alla porta, il giocatore (non i tubi, non la
## ringhiera: ne farebbero una macchia).
const OMBRA := 1 << 7   # (il 16 è dello squalo)
const E_SU := 8.6
const E_RIMBALZO := 0.5
const E_ACQUA := 1.7
const SIGLA_DA := 28.0
const PAPERELLA := "res://assets/fiume_lento/paperella.glb"

var t := -1.0
var in_corso := false
## Dov'era il giocatore quando la mano si è chiusa: &"sala", &"corridoio" o &"lontano".
var versione := &""
var mano: ManoOmbra
var paperella: Node3D
var fosfene: Fosfene

var _tec: Node3D
var _look: LookTecnici
var _cuore: CuorePompe
var _ris: Node
var _righe: Array = []
var _prossima := 0
var _su: SpotLight3D
var _rimbalzo: OmniLight3D
var _acqua: OmniLight3D
var _porta: SpotLight3D
var _mano_porta: ManoOmbra
var _sagoma: Node3D
var _raso_dietro: SpotLight3D
var _raso_davanti: SpotLight3D
var _sigla: Node
var _fattore := 0.4
var _forza := 0.0            # quanto è accesa la luce di lei (0..1), prima che la mano la copra
var _coperta := 0.0          # quanto la mano la copre (0..1)
var _tw_forza: Tween
var _corpo_acqua: Node
var _latte := 0.0
var _mano_giu := 0.0         # 0 fuori dal riquadro, 1 chiusa sull'ombra del giocatore


func _ready() -> void:
	set_process(false)


## [param ris]: il RisveglioSalaPompe che la usa.
func prepara(tec: Node3D, ris: Node) -> void:
	_tec = tec
	_ris = ris
	_look = tec.get_node_or_null(^"LuciTecnici") as LookTecnici
	_cuore = tec.get(&"cuore") as CuorePompe
	mano = ManoOmbra.new()
	mano.name = "Mano"
	add_child(mano)
	Strati.metti(mano.mesh(), 1 | OMBRA)
	mano.visible = false
	_su = SpotLight3D.new()
	_su.name = "LeiDalFondo"
	_su.spot_range = 15.0
	_su.spot_angle = 74.0
	_su.spot_attenuation = 0.55
	_su.spot_angle_attenuation = 0.35
	_su.shadow_enabled = true
	_su.shadow_caster_mask = OMBRA
	_su.shadow_bias = 0.02
	_su.shadow_normal_bias = 0.5
	_su.shadow_blur = 1.0
	_su.light_volumetric_fog_energy = 0.45
	# (il rimbalzo riempirebbe l'ombra della mano)
	_su.light_indirect_energy = 0.2
	# (il preset tiene solo le ombre delle luci più importanti: questa sempre)
	_su.set_meta(&"grafica_priorita_ombra", 0)
	# (piena, dal bordo morbido: fino alla 0.9.1 disegnava sul soffitto la rete delle onde, tolta con gli altri riflessi finti)
	_su.light_projector = SagomeLuce.dai(&"tondo")
	_rimbalzo = OmniLight3D.new()
	_rimbalzo.name = "LeiRimbalzo"
	_rimbalzo.omni_range = 12.0
	_rimbalzo.omni_attenuation = 1.1
	_rimbalzo.light_specular = 0.2
	_acqua = OmniLight3D.new()
	_acqua.name = "LeiNellAcqua"
	_acqua.omni_range = 3.6
	_acqua.light_volumetric_fog_energy = 0.5
	_porta = SpotLight3D.new()
	_porta.name = "LeiDallaPorta"
	_porta.spot_range = 24.0
	_porta.spot_angle = 11.0
	_porta.spot_attenuation = 0.3
	_porta.spot_angle_attenuation = 0.3
	_porta.set_meta(&"grafica_priorita_ombra", 0)
	_porta.shadow_enabled = true
	_porta.shadow_caster_mask = OMBRA
	_porta.shadow_blur = 0.6
	_porta.light_volumetric_fog_energy = 1.2
	for l in [_su, _rimbalzo, _acqua, _porta]:
		(l as Light3D).light_color = ROSA
		(l as Light3D).light_energy = 0.0
		(l as Light3D).visible = false
		(l as Light3D).set_meta(&"risveglio_ignora", true)
		add_child(l)
	_su.position = VASCA + Vector3(0, LUCE_Y, 0)
	_su.basis = Basis.looking_at(Vector3.UP, Vector3.FORWARD)
	_rimbalzo.position = VASCA + Vector3(0, 0.9, 0)
	_acqua.position = VASCA + Vector3(0, LUCE_Y + 0.35, 0)
	_porta.position = VASCA + Vector3(0, 0.32, 0)
	_porta.basis = Basis.looking_at(Vector3(52.6, 1.25, 1.4) - _porta.position, Vector3.UP)
	# il rosso raso terra dei tre colpi: da dietro la fila, che ne allunga le ombre verso il giocatore, e appena da davanti
	_raso_dietro = _raso(Vector3(36.6, 0.42, -3.6), Vector3(43.0, 0.0, -0.4), 30.0, true)
	_raso_davanti = _raso(Vector3(45.6, 0.5, -0.3), Vector3(40.8, 0.0, -1.5), 5.0, false)
	fosfene = Fosfene.new()
	fosfene.name = "Fosfene"
	add_child(fosfene)
	_corpo_acqua = _trova_acqua()


func _raso(da: Vector3, a: Vector3, energia: float, ombra: bool) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = "RossoRasoTerra"
	l.light_color = LuciBuio.ROSSO
	l.light_energy = energia
	l.spot_range = 13.0
	l.spot_angle = 34.0
	l.spot_attenuation = 0.7
	l.shadow_enabled = ombra
	l.light_volumetric_fog_energy = 2.0
	l.set_meta(&"grafica_priorita_ombra", 0)
	l.set_meta(&"risveglio_ignora", true)
	l.visible = false
	add_child(l, true)
	l.position = da
	l.basis = Basis.looking_at(a - da, Vector3.UP)
	return l


func _trova_acqua() -> Node:
	for n in _tec.get_node(^"Acqua").find_children("*", "Node3D", true, false):
		if n is WaterBody:
			return n
	return null


## La tabella: [secondo, nome, cosa succede]. T = la leva che scatta.
func tabella() -> Array:
	var r := [
		[0.0, &"leva", _leva],
		[1.0, &"banco_1", _banco.bind(1)],
		[1.5, &"banco_2", _banco.bind(2)],
		[2.0, &"banco_3", _banco.bind(3)],
		[2.5, &"banco_4", _banco.bind(4)],
		[3.0, &"banco_5", _banco.bind(5)],
		[5.93, &"presa", _prendi_fosfene],
		[6.0, &"taglio", _taglio],
		[6.4, &"fosfene", _mostra_fosfene],
		[8.4, &"paratie", _paratie],
		[9.6, &"tum_1", _tum.bind(1.0)],
		[9.85, &"buio_1", _spegni_tum],
		[10.4, &"girati", _girati],
		[11.0, &"tum_2", _tum.bind(0.86)],
		[11.25, &"buio_2", _spegni_tum],
		[12.0, &"piu_vicini", _piu_vicini],
		[12.9, &"tum_3", _tum.bind(0.72)],
		[13.15, &"buio_3", _spegni_tum],
		[13.2, &"silenzio", _silenzio],
		[15.9, &"rosa", _rosa],
		[17.1, &"voce", _voce],
		[21.5, &"mano_apre", _mano_apre],
		[22.45, &"mano_chiude", _mano_chiude],
		[22.95, &"paperella", _metti_paperella],
		[23.75, &"mano_riapre", _mano_riapre],
		[24.75, &"mano_chiude_2", _mano_chiude],
		[25.2, &"alla_porta", _alla_porta],
		[25.75, &"mano_saluta", _mano_saluta],
		[26.75, &"via", _via],
		[27.0, &"rossa_1", _rossa.bind("bassa_1")],
		[27.25, &"rossa_2", _rossa.bind("bassa_2")],
		[27.5, &"rossa_3", _rossa.bind("bassa_3")],
		[27.75, &"rossa_4", _rossa.bind("bassa_4")],
		[28.0, &"fine", _fine],
	]
	return r


func avvia() -> void:
	_righe = tabella()
	_prossima = 0
	t = 0.0
	in_corso = true
	if _look:
		_look.copione = true
	set_process(true)
	_passa()


func _process(delta: float) -> void:
	if in_corso:
		t += delta
		_passa()
	_luce_di_lei(delta)


func _passa() -> void:
	while _prossima < _righe.size() and t >= float(_righe[_prossima][0]):
		var r: Array = _righe[_prossima]
		_prossima += 1
		(r[2] as Callable).call()
		passato.emit(r[1], t)


## Per gli scatti e i test: salta al secondo [param s] facendo tutte le righe in mezzo.
func vai_a(s: float) -> void:
	t = s
	_passa()


func dove_sta() -> StringName:
	var p := GameState.player as Node3D
	if p == null or not is_instance_valid(p):
		return &"lontano"
	var l := _tec.to_local(p.global_position)
	if l.x > 24.0 and l.x < 46.5 and l.y > -2.5 and l.y < 3.0:
		return &"sala"
	if l.x >= 46.5 and l.x < 53.0 and l.y < 1.2 and l.z > -0.2:
		return &"corridoio"
	return &"lontano"


# --- 0-6: la festa -----------------------------------------------------------------------------------

func _leva() -> void:
	_fattore = LuciBianche.fattore
	var a := get_node_or_null(^"/root/Audio")
	if a and a.has_method(&"silenzio"):
		a.call(&"silenzio", -12.0, 6.0)


func _banco(n: int) -> void:
	var dolce := 0.4 if bool(Grafica.valori.get("riduci_lampi", false)) else 0.0
	if n == 1:
		# la sigla a tutto volume, dal secondo 28: il taglio cade un istante prima del Do che chiude
		GameState.imposta_luci(GameState.Luci.FLASH)
		LuciBianche.imposta(1.0)
		_sigla = _suona(&"sigla_pulita", null, 4.0)
		if _sigla and _sigla.has_method(&"seek") and _sigla.is_inside_tree():
			_sigla.call(&"seek", SIGLA_DA)
	if _look and _look.buio:
		if n == 1:
			_look.imposta_fase(&"nero")
		match n:
			1:
				_look.buio.una("festa_1", &"festa", dolce)
				_look.buio.una("terra_1", &"festa", dolce)
			2: _look.buio.una("festa_2", &"festa", dolce)
			3: _look.buio.una("festa_3", &"festa", dolce)
			4:
				for k in ["terra_2", "terra_3", "scrivania"]:
					_look.buio.una(k, &"festa", dolce)
			5: _look.imposta_fase(&"festa", dolce)
	if _cuore:
		match n:
			1: _cuore.festa(true, "sole")
			2: _cuore.festa(true, "cuore")
			3: _cuore.festa(true, "goccia")
	if n == 5:
		# la vasca turchese, com'era
		_acqua.light_color = Color(0.16, 0.85, 0.80)
		_acqua.visible = true
		_acqua.light_energy = 2.6
		_registra_acqua(true)
	var punti := [Vector3(32, 4.5, -1.2), Vector3(37, 4.5, -1.2), Vector3(42, 4.5, -0.6), Vector3(36, 4.8, -3.4), VASCA]
	_suona(&"banco_lampade", _tec.global_transform * punti[n - 1], 0.0 if n < 5 else 2.0)


func _prendi_fosfene() -> void:
	if _cuore == null or dove_sta() != &"sala":
		return
	var via: Array[CanvasItem] = []
	var p := GameState.player
	var hud := p.get_node_or_null(^"HUD") if p else null
	if hud is CanvasItem:
		via.append(hud)
	elif hud:
		for c in hud.get_children():
			if c is CanvasItem:
				via.append(c)
	fosfene.prendi(_cuore.posti_delle_paia(), via)


# --- 6-15,9: il nero ---------------------------------------------------------------------------------

func _taglio() -> void:
	if is_instance_valid(_sigla) and _sigla.has_method(&"stop"):
		_sigla.call(&"stop")
	LuciBianche.imposta(_fattore)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	if _look:
		_look.imposta_fase(&"nero")
	if _cuore:
		_cuore.festa(false)
		_cuore.spegni()
	if fosfene.pronto:
		_tubicino(false)
	_acqua.light_energy = 0.0
	_acqua.visible = false
	_registra_acqua(false)
	_acqua.light_color = ROSA
	if _ris and _ris.has_method(&"ferma_pompe"):
		_ris.call(&"ferma_pompe")
	_monitor(true)
	_suona(&"corrente_taglio")


func _monitor(buio: bool) -> void:
	var m = _ris.get(&"monitor") if _ris else null
	if m and is_instance_valid(m) and m.has_method(&"buio"):
		m.call(&"buio", buio)


## Il tubicino dell'acqua sulla lancia ha una luce sua: nel nero stava davanti alle sagome. Si spegne finché dura il fosfene.
func _tubicino(acceso: bool) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	for g in p.find_children("*", "Node3D", true, false):
		if g is ReservoirGauge:
			(g as Node3D).visible = acceso


func _mostra_fosfene() -> void:
	_suona(&"orecchio_fischio")
	if fosfene.pronto:
		_tubicino(false)
		fosfene.finito.connect(_tubicino.bind(true), CONNECT_ONE_SHOT)
	fosfene.mostra(bool(Grafica.valori.get("riduci_lampi", false)))


func _paratie() -> void:
	if _ris and _ris.has_method(&"chiudi_paratie"):
		_ris.call(&"chiudi_paratie")


## Un quarto di secondo di rosso raso terra, col cuore che dà un altro colpo: ogni volta più lento.
func _tum(tono: float) -> void:
	_suona(&"cuore_ultimo", _tec.global_transform * Vector3(36.3, 1.2, -3.2), 0.0, tono)
	_raso_dietro.visible = true
	_raso_davanti.visible = true
	if _look and _look.buio:
		_look.buio.una("bassa_1", &"muore")


func _spegni_tum() -> void:
	_raso_dietro.visible = false
	_raso_davanti.visible = false
	if _look and _look.buio:
		_look.buio.fase(&"nero")


func _girati() -> void:
	if _cuore and GameState.player:
		_cuore.girati_verso(GameState.player.global_position)


func _piu_vicini() -> void:
	if _cuore and GameState.player:
		_cuore.girati_verso(GameState.player.global_position, 0.38)


## Tre secondi di silenzio vero; dal cavedio un rosso spento, solo sull'acqua.
func _silenzio() -> void:
	if _look and _look.buio:
		var f := _look.buio.luci["faro_cavedio"] as SpotLight3D
		f.light_color = LuciBuio.ROSSO
		f.visible = true
		create_tween().tween_property(f, ^"light_energy", 5.0, 1.2)


# --- 15,9-26,5: lei ----------------------------------------------------------------------------------

func _rosa() -> void:
	if _look:
		var f := _look.buio.luci["faro_cavedio"] as SpotLight3D if _look.buio else null
		if f:
			var tw := create_tween()
			tw.tween_property(f, ^"light_energy", 0.0, 1.0)
			tw.tween_callback(func():
				f.visible = false
				f.light_color = LuciBuio.FREDDO)
		_look.imposta_fase(&"lei")
	versione = dove_sta()
	for l in [_su, _rimbalzo, _acqua]:
		(l as Light3D).visible = true
	_registra_acqua(true)
	_porta_forza(1.0, 4.6)


func _voce() -> void:
	var dove := _tec.global_transform * (VASCA + Vector3(0, -0.2, 0))
	var db := 0.0
	if dove_sta() == &"lontano" and GameState.player:
		# già sulle scale: arriva dentro i tubi, accanto
		dove = GameState.player.global_position + Vector3(0, 1.2, 0)
		db = -9.0
	_suona(&"lei_finisce_la_sigla", dove, db)


## La mano entra dal tubo a ovest, chiusa, e si apre sopra la luce.
func _mano_apre() -> void:
	versione = dove_sta()
	mano.visible = true
	mano.apertura = 0.12
	mano.ventaglio = 0.0
	mano.saluto = 0.0
	mano.position = VASCA + Vector3(-1.05, LUCE_Y + 0.72, 0.05)
	mano.rotation = Vector3(0, 0, deg_to_rad(-3.0))
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(mano, ^"position", VASCA + Vector3(-0.24, LUCE_Y + 0.52, 0.0), 0.75)
	mano.vai(1.0, 1.0, 0.0, 0.85)
	if versione == &"corridoio":
		_scena_della_porta()
		_mano_alla_porta()


## Scende e si chiude: l'ombra cresce, poi tutto va a zero in un quarto di secondo.
func _mano_chiude() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mano, ^"position", VASCA + Vector3(-0.20, LUCE_Y + 0.31, 0.0), 0.42)
	mano.vai(0.0, 0.0, 0.0, 0.42)
	var c := create_tween()
	c.tween_interval(0.20)
	c.tween_property(self, ^"_coperta", 1.0, 0.25)
	if _mano_porta:
		# le dita si chiudono attorno alla sua ombra
		_mano_porta.vai(0.42, 0.0, 0.0, 0.42)
		create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_property(self, ^"_mano_giu", 1.0, 0.42)


func _apri_ancora(secondi: float) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(mano, ^"position", VASCA + Vector3(-0.24, LUCE_Y + 0.52, 0.0), secondi)
	tw.tween_property(self, ^"_coperta", 0.0, secondi * 0.5)
	mano.vai(1.0, 1.0, 0.0, secondi)
	if _mano_porta:
		_mano_porta.vai(1.0, 1.0, 0.0, secondi)
		create_tween().tween_property(self, ^"_mano_giu", 0.7, secondi)


func _mano_riapre() -> void:
	_apri_ancora(0.6)


## Cucù: apre le dita e fa ciao, come la mascotte nello spot.
func _mano_saluta() -> void:
	_apri_ancora(0.35)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.30)
	for s in [1.0, -1.0, 1.0]:
		tw.tween_property(mano, ^"saluto", s, 0.2)
	tw.tween_property(mano, ^"saluto", 0.0, 0.12)
	if _mano_porta:
		var tp := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tp.tween_interval(0.30)
		for s in [1.0, -1.0, 1.0, 0.0]:
			tp.tween_property(_mano_porta, ^"saluto", s, 0.2)


## Nel buio: sul bordo della vasca, dalla parte del giocatore, una paperella bagnata, messa dritta, rivolta a lui.
func _metti_paperella() -> void:
	if not ResourceLoader.exists(PAPERELLA):
		return
	paperella = (load(PAPERELLA) as PackedScene).instantiate() as Node3D
	paperella.name = "PaperellaSulBordo"
	add_child(paperella)
	var p := VASCA + Vector3(0, 0, -5)
	if GameState.player and is_instance_valid(GameState.player):
		p = _tec.to_local(GameState.player.global_position)
	paperella.position = posto_sul_bordo(p)
	var v := (p - paperella.position) * Vector3(1, 0, 1)
	paperella.rotation.y = atan2(v.x, v.z)
	paperella.scale = Vector3.ONE * 1.35
	for m in paperella.find_children("*", "MeshInstance3D", true, false):
		for s in (m as MeshInstance3D).mesh.get_surface_count():
			var b := (m as MeshInstance3D).get_active_material(s) as BaseMaterial3D
			if b:
				var c := b.duplicate() as BaseMaterial3D
				c.roughness = 0.12
				c.roughness_texture = null
				(m as MeshInstance3D).set_surface_override_material(s, c)
	_suona(&"paperella_colpetti", paperella.global_position)


## Il punto del bordo della vasca (largo 24 cm, alto 16) più vicino a [param p], lontano dai montanti della ringhiera.
static func posto_sul_bordo(p: Vector3) -> Vector3:
	var lo := Vector2(33.98, -0.72)
	var hi := Vector2(39.02, 2.52)
	var q := Vector2(clampf(p.x, lo.x + 0.45, hi.x - 0.45), clampf(p.z, lo.y + 0.35, hi.y - 0.35))
	var d := [absf(p.x - lo.x), absf(hi.x - p.x), absf(p.z - lo.y), absf(hi.y - p.z)]
	match d.find(d.min()):
		0: q.x = lo.x
		1: q.x = hi.x
		2: q.y = lo.y
		3: q.y = hi.y
	return Vector3(q.x, 0.16, q.y)


## Nel secondo buio gli stivaletti vanno in fila accanto alla porta: sei passetti di gomma.
func _alla_porta() -> void:
	if _cuore:
		_cuore.alla_porta()
	_suona(&"passetti_gomma", _tec.global_transform * Vector3(44.6, 0.1, -1.4))


## La luce se ne va nel tubo; nell'acqua ne resta un po'.
func _via() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(mano, ^"position", VASCA + Vector3(-2.1, LUCE_Y + 0.5, 0.0), 0.9)
	mano.vai(0.35, 0.0, 0.0, 0.5)
	for l in [_su, _acqua]:
		tw.tween_property(l, ^"position:x", VASCA.x - 1.9, 1.1)
	_porta_forza(0.14, 1.2)
	tw.chain().tween_callback(func(): mano.visible = false)
	if _porta.visible:
		create_tween().tween_property(_porta, ^"light_energy", 0.0, 0.6)
	lezione_finita.emit()


func _rossa(nome: String) -> void:
	if _look and _look.buio:
		_look.buio.una(nome, &"muore", 0.12)
	_suona(&"banco_lampade", _look.buio.luci[nome] if _look and _look.buio else null, -14.0, 0.7)


func _fine() -> void:
	in_corso = false
	if _look:
		_look.copione = false
		_look.imposta_fase(&"muore")
	_monitor(false)
	for l in [_su, _rimbalzo, _porta]:
		(l as Light3D).visible = false
	for n in [_mano_porta, _sagoma]:
		if is_instance_valid(n):
			n.queue_free()
	_acqua.position = VASCA + Vector3(0, LUCE_Y + 0.35, 0)
	finita.emit()


# --- La luce di lei ----------------------------------------------------------------------------------

func _porta_forza(a: float, secondi: float) -> void:
	if _tw_forza:
		_tw_forza.kill()
	_tw_forza = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw_forza.tween_property(self, ^"_forza", a, secondi)


## Le tre luci insieme: sotto la mano chiusa è la stanza intera che si spegne.
func _luce_di_lei(delta: float) -> void:
	if t < 15.9 and _forza <= 0.0:
		return
	var s := Time.get_ticks_msec() / 1000.0
	# respira appena
	var vivo := 0.93 + 0.05 * sin(s * 2.1) + 0.03 * sin(s * 5.3 + 1.0)
	var k := _forza * vivo * (1.0 - _coperta)
	if in_corso and t < 26.0 and _sagoma == null and dove_sta() == &"corridoio":
		_scena_della_porta()
	_segui_giocatore()
	_su.light_energy = E_SU * k
	_rimbalzo.light_energy = E_RIMBALZO * k * (0.55 + 0.45 * mano.apertura if mano.visible else 1.0)
	_acqua.light_energy = E_ACQUA * k
	_su.basis = Basis.looking_at(Vector3(0.035 * sin(s * 0.9), 1.0, 0.03 * sin(s * 1.27 + 0.6)), Vector3.FORWARD) \
			* Basis(Vector3.BACK, s * 0.11)
	if _porta.visible:
		_porta.light_energy = 26.0 * k
	_torbida(move_toward(_latte, clampf(_forza * 1.2, 0.0, 1.0), delta * 0.5))


## L'acqua si fa latte rosa mentre la luce sale (e la mano ci si vede nera dentro).
func _torbida(quanto: float) -> void:
	if is_equal_approx(quanto, _latte) or _corpo_acqua == null:
		return
	_latte = quanto
	var m := _corpo_acqua.get(&"material") as ShaderMaterial
	var st = _corpo_acqua.get(&"style")
	if m == null or st == null:
		return
	m.set_shader_parameter("absorption", (st.absorption as Vector3).lerp(Vector3(0.35, 0.75, 0.55), quanto))
	m.set_shader_parameter("turbidity", lerpf(st.turbidity, 0.85, quanto))
	m.set_shader_parameter("scatter_color", (st.scatter_color as Color).lerp(ROSA_LATTE, quanto))


func _registra_acqua(si: bool) -> void:
	var wm := get_node_or_null(^"/root/WaterManager")
	if wm == null:
		return
	if si:
		wm.call(&"register_underwater_light", _acqua, 2.2, 5.0)
	else:
		wm.call(&"unregister_glow", _acqua)


# --- Chi è già nel corridoio -------------------------------------------------------------------------

## Il rosa passa dalla porta alle sue spalle e disegna la sua ombra sul muro in fondo, col disegno della medusa: un
## riquadro largo quanto la porta. Appena lui è nel corridoio, dal secondo 15,9 in poi.
func _scena_della_porta() -> void:
	if _sagoma != null:
		return
	for percorso in ["Ambienti/SalaPompe/SALA_struttura", "Ambienti/SalaPompe/SALA_parete_est"]:
		var m := _tec.get_node_or_null(percorso) as VisualInstance3D
		if m:
			Strati.metti(m, m.layers | OMBRA)
	_sagoma = (load(CuorePompe.DOVE + "sagoma_giocatore.glb") as PackedScene).instantiate() as Node3D
	add_child(_sagoma)
	for m in _sagoma.find_children("*", "GeometryInstance3D", true, false):
		Strati.metti(m as GeometryInstance3D, OMBRA)
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_porta.visible = true


## Poi, dall'alto del riquadro, scende una mano grande più di lui: solo ombra, a metà strada fra la luce e il muro.
func _mano_alla_porta() -> void:
	_mano_porta = ManoOmbra.new()
	_mano_porta.name = "ManoAllaPorta"
	add_child(_mano_porta)
	var g := _mano_porta.mesh()
	Strati.metti(g, OMBRA)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# le dita in giù, il palmo verso la luce
	_mano_porta.basis = Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK).scaled(Vector3.ONE * 1.5)
	_mano_porta.apertura = 0.75
	_mano_porta.ventaglio = 0.6
	_mano_giu = 0.0
	_mano_porta.vai(1.0, 1.0, 0.0, 0.8)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(self, ^"_mano_giu", 0.7, 0.85)


## La mano sta sulla riga fra la luce e il giocatore: la sua ombra gli arriva sempre addosso, dovunque sia.
func _segui_giocatore() -> void:
	var p := GameState.player as Player
	if _sagoma == null or not is_instance_valid(_sagoma) or p == null or not is_instance_valid(p):
		return
	_sagoma.global_position = p.global_position
	_sagoma.global_rotation = Vector3(0, p.yaw + PI, 0)
	if _mano_porta and is_instance_valid(_mano_porta):
		var l := _tec.to_local(p.global_position)
		var x := 43.4
		var k := (x - _porta.position.x) / maxf(l.x - _porta.position.x, 0.1)
		# (0: sopra la testa, 0,7: le dita aperte sulle spalle, 1: chiusa attorno al petto)
		var cima := lerpf(3.9, 2.15, _mano_giu)
		_mano_porta.position = Vector3(x, _porta.position.y + (cima - _porta.position.y) * k, _porta.position.z + (l.z - _porta.position.z) * k)


func _suona(nome: StringName, dove: Variant = null, db := 0.0, tono := 1.0) -> Node:
	var a := get_node_or_null(^"/root/Audio")
	return a.call(&"suona", nome, dove, db, tono) if a else null
