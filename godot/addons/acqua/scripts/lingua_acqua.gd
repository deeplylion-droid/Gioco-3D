class_name LinguaAcqua
extends Node
## La lingua dell'acqua: quello che il pelo dice di lei. Cinque stati, sempre gli stessi, in tutte le acque del gioco.
## Altrove fa paura l'acqua che si muove: qui fa paura quella che si ferma.
##
##   CALMA     onde vere, le lampade riflesse sono in venti pezzi
##   CE        lei è là sotto: una chiazza di vetro di 1,7 m che si sposta con lei, un anello ogni 2,4 s che SI CHIUDE
##   ARRIVA    la chiazza cresce a 3,4 m, gli anelli si chiudono uno dietro l'altro, il pelo fa una gobba di 5 cm
##   SPECCHIO  trattiene il fiato (0,5 s): tutta l'acqua intorno è uno specchio, le lampade sono intere
##   ESCE      si rompe: gli stessi anelli si aprono, forti, e muoiono in 3 s
##
## COSA USARE DALLE ALTRE SQUADRE
##   LinguaAcqua.segno(LinguaAcqua.Stato.ARRIVA, punto)   (jilly-mente, da Lei.segno) lo stato, e dov'è lei nel mondo.
##                 Da qui in poi comanda chi chiama, finché non dice CALMA. Se nessuno chiama, l'acqua legge da sé gli
##                 specchi AcquaDiLei che ci sono: non serve fare niente.
##   LinguaAcqua.sposta(punto)      lei si muove (anche a ogni fotogramma): la chiazza la segue.
##   LinguaAcqua.stato_adesso()     lo stato; il segnale stato_cambiato(stato, punto) è in WaterManager.lingua (audio).
##   LinguaAcqua.quiete_a(punto)    0-1, quanto l'acqua è ferma lì: per galleggianti, gocce, riflessi, suoni.
##   LinguaAcqua.attiva = false     l'acqua torna quella di prima.
##
## È l'unico che scrive i globali water_lei e water_lei_stato. I tempi dell'avviso (3,5 s) non li tocca: li legge.

signal stato_cambiato(stato: Stato, punto: Vector3)

enum Stato { CALMA, CE, ARRIVA, SPECCHIO, ESCE }

const RAGGIO_CE := 1.7
const RAGGIO_ARRIVA := 3.4
## Secondi: la chiazza che compare, che cresce, il fiato che si ferma, l'acqua che torna calma.
const APPARE := 1.2
const CRESCE := 2.0
const FIATO := 0.12
const SFUMA := 2.5
const ANELLO_OGNI := 2.4
const ANELLO_DURA := 1.3
const ANELLI_VELOCI := 7.0
const APERTI_DURANO := 3.0
## Oltre questi metri da lei il fiato non si sente (gli stessi numeri di acqua_quiete nello shader).
const FIATO_VICINO := 10.0
const FIATO_LONTANO := 14.0
const GRUPPO_SPECCHI := &"lei_nell_acqua"
## La sua luce registrata nell'acqua: forza e raggio del bagliore. Mai alzare la forza se il rosa sembra grigio.
const LUCE_FORZA := 1.6
const LUCE_RAGGIO := 5.0

static var attiva := true
static var _io: LinguaAcqua

var stato := Stato.CALMA
## Dov'è lei (nel mondo) e la quota del pelo che la copre.
var punto := Vector3.ZERO
var quota := -1000.0
var presenza := 0.0
var raggio := RAGGIO_CE
var arrivo := 0.0
var fiato := 0.0
## Quanto l'acqua intorno a lei è velata: resta piena finché è fuori, e nasconde da dove è salita.
var velo := 0.0

var _t := 0.0
var _fase := 0.0
var _a_mano := false
var _ultimo_lei := Vector4.INF
var _ultimo_stato := Vector4.INF


static func segno(nuovo: Stato, dove := Vector3.INF, pelo := NAN) -> void:
	if not is_instance_valid(_io):
		return
	_io._a_mano = nuovo != Stato.CALMA
	_io._metti(nuovo, dove, pelo)


static func sposta(dove: Vector3, pelo := NAN) -> void:
	if is_instance_valid(_io):
		_io._dove(dove, pelo)


static func stato_adesso() -> Stato:
	return _io.stato if is_instance_valid(_io) else Stato.CALMA


static func quiete_a(p: Vector3) -> float:
	if not is_instance_valid(_io) or not attiva or absf(p.y - _io.quota) > 1.0:
		return 0.0
	var d := Vector2(p.x - _io.punto.x, p.z - _io.punto.z).length()
	return clampf(maxf(_io.presenza * (1.0 - smoothstep(_io.raggio * 0.45, _io.raggio, d)),
			_io.fiato * (1.0 - smoothstep(FIATO_VICINO, FIATO_LONTANO, d))), 0.0, 1.0)


func _enter_tree() -> void:
	_io = self


func _exit_tree() -> void:
	if _io == self:
		_io = null


func _process(delta: float) -> void:
	if not _a_mano:
		_leggi_specchi()
	_rifletti()
	_bagnala(delta)
	avanza(delta)
	_scrivi()


## Il tempo che passa nello stato di adesso (staccato da _process: i test e gli scatti lo chiamano da sé).
func avanza(delta: float) -> void:
	_t += delta
	velo = move_toward(velo, 0.0 if stato == Stato.CALMA else 1.0, delta / (SFUMA if stato == Stato.CALMA else APPARE))
	var verso := 1.0
	match stato:
		Stato.CALMA:
			presenza = move_toward(presenza, 0.0, delta / SFUMA)
			fiato = move_toward(fiato, 0.0, delta / SFUMA)
			arrivo = move_toward(arrivo, 0.0, delta / APERTI_DURANO)
		Stato.CE:
			presenza = move_toward(presenza, 1.0, delta / APPARE)
			raggio = move_toward(raggio, RAGGIO_CE, delta / CRESCE)
			fiato = move_toward(fiato, 0.0, delta / SFUMA)
			var k := fmod(_t, ANELLO_OGNI) / ANELLO_DURA
			var anello := 0.5 * pow(sin(PI * k), 2.0) if k < 1.0 else 0.0
			arrivo = move_toward(arrivo, anello, delta * 4.0)
		Stato.ARRIVA:
			presenza = move_toward(presenza, 1.0, delta / APPARE)
			raggio = move_toward(raggio, RAGGIO_ARRIVA, delta * (RAGGIO_ARRIVA - RAGGIO_CE) / CRESCE)
			fiato = 0.0
			arrivo = move_toward(arrivo, 1.0, delta / CRESCE)
		Stato.SPECCHIO:
			presenza = 1.0
			fiato = move_toward(fiato, 1.0, delta / FIATO)
		Stato.ESCE:
			# due fotogrammi: il vetro si rompe, gli anelli cambiano verso
			fiato = move_toward(fiato, 0.0, delta * 30.0)
			presenza = move_toward(presenza, 0.0, delta * 30.0)
			arrivo = -exp(-_t / APERTI_DURANO * 2.5) if _t < APERTI_DURANO else 0.0
	if arrivo < 0.0:
		verso = -1.6
	_fase = fposmod(_fase + verso * ANELLI_VELOCI * delta, TAU)


func _metti(nuovo: Stato, dove: Vector3, pelo: float) -> void:
	_dove(dove, pelo)
	if nuovo == stato:
		return
	stato = nuovo
	_t = 0.0
	if nuovo == Stato.CE and presenza <= 0.01:
		raggio = RAGGIO_CE
	stato_cambiato.emit(stato, punto)


func _dove(dove: Vector3, pelo: float) -> void:
	if not dove.is_finite():
		return
	punto = dove
	if not is_nan(pelo):
		quota = pelo
		return
	var wm := get_parent()
	var massa: Node = wm.get_body_at(dove, 0.3) if wm and wm.has_method("get_body_at") else null
	# senza una vasca sotto (canali, fossa): la sua luce sta 0,6 m sotto il pelo
	quota = massa.level if massa else dove.y + 0.6


## Se nessuno parla per lei: lo stato dello specchio (AcquaDiLei) che la sta usando. Si legge per nome, senza la classe:
## l'autoload dell'acqua non deve caricarsi dietro il modello di lei.
func _leggi_specchi() -> void:
	for s in get_tree().get_nodes_in_group(GRUPPO_SPECCHI):
		var f: Variant = s.get(&"fase")
		if f == null:
			continue
		var nuovo := _stato_da(int(f), float(s.get(&"vicinanza")))
		if nuovo == Stato.CALMA:
			continue
		var luce: Variant = s.get(&"_luce")
		if luce is Light3D and is_instance_valid(luce):
			# fuori dall'acqua la porta con sé: il volume non è più suo
			if nuovo == Stato.ESCE and luce.global_position.y > quota:
				lascia_luce(luce)
			else:
				registra_luce(luce)
		# fuori dall'acqua gli anelli restano dove il pelo si è rotto
		_metti(nuovo, Vector3.INF if stato == Stato.ESCE and nuovo == Stato.ESCE else s.get(&"punto_luce"),
				s.pelo if not is_nan(s.pelo) else NAN)
		return
	_metti(Stato.CALMA, Vector3.INF, NAN)


## Le fasi di AcquaDiLei: LONTANA, ARRIVA, SPEGNE, SILENZIO, ESCE, SU, PRESA, SCENDE, CALMA.
static func _stato_da(fase: int, vicinanza: float) -> Stato:
	match fase:
		0:
			return Stato.CE if vicinanza > 0.1 else Stato.CALMA
		1, 2:
			return Stato.ARRIVA
		3:
			return Stato.SPECCHIO
		4, 5, 6:
			return Stato.ESCE
	return Stato.CALMA


## La luce di lei entra nell'acqua: il volume intorno diventa rosa e i muri la vedono passare dal pelo.
func registra_luce(luce: Light3D) -> void:
	if luce.has_meta(&"water_glow_lei"):
		return
	luce.set_meta(&"water_glow_lei", true)
	get_parent().register_underwater_light(luce, LUCE_FORZA, LUCE_RAGGIO)
	luce.tree_exiting.connect(lascia_luce.bind(luce), CONNECT_ONE_SHOT)


func lascia_luce(luce: Light3D) -> void:
	if not luce.has_meta(&"water_glow_lei"):
		return
	luce.remove_meta(&"water_glow_lei")
	if luce.tree_exiting.is_connected(lascia_luce):
		luce.tree_exiting.disconnect(lascia_luce)
	if get_parent():
		get_parent().unregister_glow(luce)


## Lei che esce e rientra bagnata (UscitaBagnata): si segue la sua testa, chiunque comandi gli stati.
var uscita: UscitaBagnata


## Il riflesso che la mostra prima (DoppioAcqua).
var doppio: DoppioAcqua
var _fase_prima := {}


func _rifletti() -> void:
	for s in get_tree().get_nodes_in_group(GRUPPO_SPECCHI):
		var f: Variant = s.get(&"fase")
		if f == null:
			continue
		var prima: int = _fase_prima.get(s.get_instance_id(), 0)
		if int(f) == prima:
			continue
		_fase_prima[s.get_instance_id()] = int(f)
		if int(f) == 1:
			var q: Variant = s.get(&"_punto")
			var lei: Variant = s.get(&"_lei")
			var solo: Variant = s.get(&"_solo_avviso")
			var cam := get_viewport().get_camera_3d()
			if not (q is Node3D and is_instance_valid(q) and lei is Node3D and is_instance_valid(lei) and cam) \
					or (solo is Callable and solo.is_valid()):
				continue
			var massa: Node = get_parent().get_body_at(q.global_position + Vector3.DOWN * 0.1, 0.3)
			if doppio == null:
				doppio = DoppioAcqua.new()
				doppio.name = "Doppio"
				add_child(doppio)
			if doppio.puo(s, massa, cam.global_position, q.global_position):
				doppio.comincia(lei, massa, q.global_position, cam.global_position, float(s.get(&"profondita")))
		elif int(f) >= 4 or int(f) == 0:
			if doppio and doppio.in_corso:
				doppio.finisci()


func _bagnala(delta: float) -> void:
	for s in get_tree().get_nodes_in_group(GRUPPO_SPECCHI):
		var f: Variant = s.get(&"fase")
		if f == null or int(f) < 4 or int(f) > 7 or s.get(&"modo") != 0:
			continue
		var lei: Variant = s.get(&"_lei")
		if not (lei is Node3D and is_instance_valid(lei) and lei.visible and lei.has_method(&"get_eye_position")):
			continue
		var testa: Vector3 = lei.get_eye_position()
		if testa == Vector3.ZERO:
			continue
		if uscita == null:
			uscita = UscitaBagnata.new()
			uscita.name = "UscitaBagnata"
			add_child(uscita)
		uscita.guarda(testa, quota, delta)
		return
	if uscita:
		uscita.dimentica()


func _scrivi() -> void:
	var a := Vector4(punto.x, punto.z, raggio, presenza if attiva else 0.0)
	var b := Vector4(arrivo, fiato, quota, _fase) if attiva else Vector4(0, 0, -1000, 0)
	RenderingServer.global_shader_parameter_set("water_lei_velo", velo if attiva else 0.0)
	if a != _ultimo_lei:
		_ultimo_lei = a
		RenderingServer.global_shader_parameter_set("water_lei", a)
	if b != _ultimo_stato:
		_ultimo_stato = b
		RenderingServer.global_shader_parameter_set("water_lei_stato", b)
