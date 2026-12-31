class_name ZonaQuinte
extends Node3D
## Chi carica le quinte: sta nell'origine della sala (lo mette RisalitaGioco), chiede la scena al thread quando si arriva
## dalle pozze in poi, la costruisce a pezzi, e tiene la porta degli artisti chiusa finché non è pronta
## (AttesaZone &"show_quinte"). Lontano, o andati oltre lo show, la toglie. Mentre si è dentro spegne le stanze della
## Risalita che stanno sotto (le nasconde RisalitaGioco da solo: sono lontane).

const SCENA := "res://scenes/show_quinte/quinte_show.tscn"
const RISORSE := ["res://assets/show_quinte/tutu.glb", "res://assets/show_quinte/scarpine.glb", "res://assets/show_quinte/macchina_del_sole.glb",
	"res://assets/show_quinte/lavagna_luminosa.glb", "res://assets/show_quinte/pupazzo_polpo.glb", "res://assets/show_quinte/grancassa.glb",
	"res://assets/show_quinte/lei_ombra.res", "res://assets/models/medusa/medusa_occhio.tres", "res://assets/show_quinte/texture/moquette_col.jpg", "res://assets/show_quinte/texture/velluto_col.jpg",
	"res://assets/show_quinte/texture/moquette_nrm.jpg", "res://assets/show_quinte/texture/velluto_nrm.jpg",
	PezziShow.TI + "lamiera_petrolio_col.jpg", PezziShow.TI + "lamiera_petrolio_nrm.jpg", PezziShow.TI + "lamiera_petrolio_met-lamiera_petrolio_rgh.jpg",
	PezziShow.TI + "cemento_col.jpg", PezziShow.TI + "cemento_nrm.jpg", PezziShow.TI + "cemento_met-cemento_rgh.jpg",
	PezziShow.TI + "legno_panca_col.jpg", PezziShow.TI + "legno_panca_nrm.jpg", PezziShow.TI + "legno_panca_met-legno_panca_rgh.jpg"]
const ZONA := &"show_quinte"
const PORTA := Vector3(-18.6, 0.0, 39.55)
## Dove serve, dalle pozze (145) in poi, entro tanto dalla porta o dal teatro.
const ORDINE_DA := 145
const VICINO := 34.0
const ORDINI_DENTRO := 151
const LONTANO := 46.0

## Dove sta l'origine delle quinte nel mondo.
const ORIGINE := Vector3(-53.5, 0.0, 30.0)

static var attivo := true
## (QuinteShow, che qui non si nomina: si porta dietro teatro e camerini, e la sala li compilerebbe prima di aprirsi)
var quinte: Node3D
var _porta: Node3D
var _chiesta := false
var _nasce := false
var _tenute: Array[Resource] = []


func _ready() -> void:
	AttesaZone.non_pronta(ZONA)
	_fai_porta()
	# ripartendo qui dentro (una presa, Continua, F9) il giocatore arriva subito dopo: la zona ci deve già essere
	if attivo and GameState.is_restoring() and _ordine() >= ORDINI_DENTRO:
		var pos: Array = (GameState.snapshot.get("player", {}) as Dictionary).get("position", [])
		if pos.size() == 3 and _distanza(Vector3(pos[0], pos[1], pos[2])) < 3.0:
			_subito()


## Tutta insieme, dietro lo schermo nero della ripartenza.
func _subito() -> void:
	var z := (load(SCENA) as PackedScene).instantiate() as Node3D
	z.position = ORIGINE
	add_child(z)
	quinte = z
	AttesaZone.pronta(ZONA)
	CodaSala.dopo(self, GameState.ripristina.bind(z))
	z.riprendi(_ordine())


## La porta degli artisti: di legno, bassa e larga, una stella d'ottone all'altezza degli occhi di un bambino, un filo di
## luce calda sotto. Si apre da sola quando ti avvicini e la zona è pronta.
func _fai_porta() -> void:
	_porta = Node3D.new()
	_porta.name = "PortaDegliArtisti"
	_porta.position = PORTA + Vector3(-0.5, 0, 0)
	add_child(_porta)
	var p := PezziShow.new()
	var legno := PezziShow.materiale("porta_artisti", PezziShow.TI + "legno_panca", Color(0.72, 0.42, 0.28), 1.2, 0.45)
	p.box(Vector3(0.99, 2.06, 0.05), Vector3(0.5, 1.04, 0), legno, &"legno")
	for s: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(0.28, 0.52), Vector2(0.72, 0.52)]:
			p.box(Vector3(0.34, 0.62, 0.014), Vector3(q.x, q.y, s * 0.03), PezziShow.assi(), &"")
		p.tubo(Vector3(0.92, 0.98, s * 0.022), Vector3(0.92, 0.98, s * 0.045), 0.013, PezziShow.ottone())      # (il collo: senza, il pomello stava per aria)
		p.sfera(Vector3(0.92, 0.98, s * 0.065), 0.032, PezziShow.ottone())
	# i cardini: dallo stipite all'anta (se no l'anta sta nel vano senza toccare niente)
	for y: float in [0.32, 1.78]:
		p.box(Vector3(0.046, 0.12, 0.03), Vector3(-0.003, y, 0), PezziShow.ottone(), &"")
	p.chiudi(_porta, "Anta")
	var st := PezziShow.new()
	st.stella(Vector3(0.5, 1.38, -0.026), 0.17, -1.0)
	st.chiudi(_porta, "Stella", false)
	var g := Node3D.new()
	g.name = "SottoLaPorta"
	add_child(g)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.light_energy = 0.9
	l.omni_range = 1.9
	l.position = PORTA + Vector3(0, 0.10, -0.35)
	l.set_meta(&"risveglio_ignora", true)
	g.add_child(l)


func _ordine() -> int:
	return int(GameState.snapshot.get("order", -1))


func _distanza(p: Vector3) -> float:
	var teatro := AABB(Vector3(-62.0, -3.5, 21.5), Vector3(17.4, 11.0, 28.0))
	var camerini := AABB(Vector3(-54.6, -0.5, 39.0), Vector3(37.5, 4.5, 10.5))
	return minf(p.distance_to(p.clamp(teatro.position, teatro.end)), p.distance_to(p.clamp(camerini.position, camerini.end)))


func _process(delta: float) -> void:
	var p: Node3D = GameState.player if GameState.player and is_instance_valid(GameState.player) else null
	if not attivo:
		return
	var d := 0.0 if p == null else _distanza(p.global_position)
	# (col giocatore già nella vasca dello show il teatro non serve più: la vasca gli sta accanto, non basta la distanza)
	var finite := ZonaVasca.quinte_finite()
	var serve := p != null and _ordine() >= ORDINE_DA and d < VICINO and not finite
	if serve and quinte == null and not _nasce:
		_chiedi()
	elif quinte and p and (d > LONTANO or (finite and d > 6.0)):
		_togli()
	if quinte:
		var si := p == null or d < 16.0
		if quinte.visible != si:
			quinte.visible = si
	_muovi_porta(p, delta)


func _chiedi() -> void:
	if not _chiesta:
		_chiesta = true
		for r: String in [SCENA] + RISORSE:
			var st := Game.stato_thread(r)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS and st != ResourceLoader.THREAD_LOAD_LOADED:
				Game.carica_in_thread(r)
		return
	for r: String in [SCENA] + RISORSE:
		if Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_nasce = true
	_chiesta = false
	var scena: PackedScene
	for r: String in [SCENA] + RISORSE:
		var q: Resource = ResourceLoader.load_threaded_get(r) if Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_LOADED else load(r)
		if r == SCENA:
			scena = q as PackedScene
		else:
			_tenute.append(q)
	var z := scena.instantiate() as Node3D
	z.costruzione_a_pezzi = true
	z.position = ORIGINE
	z.visible = false
	z.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.in_costruzione(z)
	add_child(z)
	await z.costruisci_a_pezzi()
	if not is_instance_valid(self) or not is_instance_valid(z) or not z.is_inside_tree():
		_nasce = false
		return
	await RiscaldamentoShader.disegna_fuori_vista(z, get_viewport(), 4)
	if not is_instance_valid(self) or not is_instance_valid(z) or not z.is_inside_tree():
		_nasce = false
		return
	z.process_mode = Node.PROCESS_MODE_INHERIT
	z.visible = true
	quinte = z
	_nasce = false
	_tenute.clear()
	CodaSala.dopo(self, GameState.ripristina.bind(z))
	z.riprendi(_ordine())
	AttesaZone.pronta(ZONA)


func _togli() -> void:
	GameState.parcheggia(quinte)
	remove_child(quinte)
	quinte.queue_free()
	quinte = null
	AttesaZone.non_pronta(ZONA)


## Per la ripartenza e l'uscita (SalaPrincipale.lavori_in_corso, attraverso RisalitaGioco).
func lavori_in_corso() -> bool:
	return _nasce


func _muovi_porta(p: Node3D, delta: float) -> void:
	var aperta := false
	if p and AttesaZone.passaggio_aperto(ZONA):
		var q := p.global_position - PORTA
		aperta = Vector2(q.x, q.z).length() < 1.9 and absf(q.y) < 2.0
	elif p and p.global_position.distance_to(PORTA) < 2.0:
		AttesaZone.attendi(ZONA)
	var voluto := 1.75 if aperta else 0.0
	if aperta and _porta.rotation.y < 0.02:
		SuoniShow.suona(self, "attaccapanni", PORTA + Vector3.UP, -8.0, 0.7)
	_porta.rotation.y = move_toward(_porta.rotation.y, voluto, delta * 2.3)
