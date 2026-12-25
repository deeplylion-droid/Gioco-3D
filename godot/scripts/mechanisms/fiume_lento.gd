class_name FiumeLento
extends Node3D
## Il fiume lento (prototipo di enigma-logica, docs/proposte/fiume_infermeria/nota_logica.md): un
## canale con la corrente che porta il giocatore seduto su una ciambella. La strada è fatta di tratti
## (TrattoFiume, Path3D figli) collegati tra loro; ai bivi una paratia (ParatiaFiume) sceglie il tratto
## dopo e si gira col getto. I rami sbagliati riportano all'imbarco; il tratto con l'uscita finisce
## all'approdo, dove si scende.
## - Sulla ciambella il giocatore non cammina, ma si guarda intorno, spara e aspira; il serbatoio si
##   ricarica da solo (l'acqua scorre).
## - Col getto ci si spinge: sparando all'indietro si accelera, in avanti si frena
##   ([member velocita_min], [member velocita_max]); poi la corrente torna piano alla sua velocità.
## - La corrente c'è solo dopo che le pompe sono ripartite ([member dopo_le_pompe]: GameState.luci
##   non più PRIMA_DEL_RISVEGLIO); prima la ciambella non si muove.
## - Nei checkpoint si riparte all'imbarco, giù dalla ciambella; le paratie restano come erano.
## - Lo squalo (SqualoFiume di mascotte, build 0.5.0, scelta A del GDD): dopo il primo bivio segue la ciambella
##   lungo i tratti, anche nei rami sbagliati; nel tratto d'imbarco non c'è. Questo nodo gli fa da guida
##   ([method ciambella], [method dietro], [method avanti], [method velocita], [method puo_attaccare],
##   [method durata_giro]). Se morde: nero, e si riparte sulla ciambella all'imbarco con le paratie come le si era
##   lasciate, senza ricaricare la zona (conta come una morte); con [member squalo_letale] spento urta e fa girare la
##   ciambella.

signal salito
signal ricominciato
signal uscito
## Lo squalo ha morso: nero, e si riparte sulla ciambella all'imbarco (emesso a ripartenza fatta).
signal morso_dallo_squalo
## La ciambella arriva a una fermata di scena ([member fermate]) o riparte.
signal fermata(id: StringName, inizio: bool)

## Il primo tratto, dall'imbarco.
@export var imbarco: TrattoFiume
## La velocità della corrente e i limiti con la spinta del getto (m/s).
@export var velocita := 2.2
@export var velocita_min := 1.2
@export var velocita_max := 3.2
## Quanto spinge il getto (m/s² a getto pieno, nella direzione della corrente).
@export var spinta := 2.5
## Quanto in fretta la corrente torna alla sua velocità senza getto (m/s²).
@export var ritorno := 0.6
## Litri al secondo che entrano nel serbatoio stando sulla ciambella.
@export var ricarica := 8.0
## Vero: la corrente c'è solo dopo le pompe (tappa 6).
@export var dopo_le_pompe := true
## Dove si scende all'approdo, rispetto alla fine del tratto d'uscita (globale, in più).
@export var discesa := Vector3(0.0, 0.0, 0.0)
## La ciambella ondeggia piano (m) e nelle curve gira un po' su sé stessa (giri per radiante di curva).
@export var ondeggio := 0.04
@export var giro_nelle_curve := 0.12
## Il modello della ciambella (vuoto: un toro rosso provvisorio).
@export var modello_ciambella: PackedScene

@export_group("Seduto")
## Sulla ciambella si sta seduti: gli occhi scendono a [member occhi_seduto] m dal suo centro in [member tempo_seduta] s,
## e l'orizzonte pende con lei (build di stupore, docs/visione/reparti/risalita_fiume.md, 1). Falso: in piedi com'era.
@export var seduto := true
@export var occhi_seduto := 0.82
@export var tempo_seduta := 1.8
## La molla dell'inclinazione (1/s², 1/s) e quanto può pendere al massimo (gradi).
@export var rigidezza := 14.0
@export var smorzamento := 5.0
@export var pendenza_max := 10.0
## Le tue gambe, sedute (davanti = -Z, l'origine al centro della ciambella): si vedono solo a bordo.
@export var modello_gambe: PackedScene

@export_group("Squalo")
## Lo squalo c'è (spento: non compare) e morde (spento: urta la ciambella e la fa girare).
@export var squalo_attivo := true:
	set(v):
		squalo_attivo = v
		_passa_allo_squalo()
@export var squalo_letale := true:
	set(v):
		squalo_letale = v
		_passa_allo_squalo()
## Quanto sta sotto la ciambella il pelo dell'acqua (m): la guida dà i punti sul pelo.
@export var pelo_sopra_la_ciambella := 0.12
## In fondo ai rami sbagliati (lo scivolo e la vasca dell'imbarco) lo squalo non attacca: per quanti metri.
@export var calmo_in_fondo_ai_rami := 14.0
## Il nero del morso: quanto ci mette a scendere, quanto resta, quanto a schiarirsi (s).
@export var nero_giu := 0.25
@export var nero_fermo := 0.6
@export var nero_su := 0.8
## Urtata dallo squalo, la ciambella gira su sé stessa (giri al secondo, all'inizio).
@export var giri_urto := 0.6
## Dopo quanti morsi nello stesso giro di fiume lo squalo smette di mordere e urta soltanto, fino all'approdo (regola
## B del coordinatore, 15 novembre: chi non lo respinge mai finisce il giro al terzo tentativo). Il conto non si
## azzera ripartendo dall'imbarco dopo un morso; si azzera all'approdo (e col suo checkpoint) e con la partita nuova.
@export var morsi_per_giro := 2
## Quante volte artiglia la ciambella (che perde aria e si abbassa di [member aria_artiglio] m) prima di mordere davvero. 0:
## morde subito, com'era nella 0.6.1.
@export var artigli_prima_del_morso := 0:
	set(v):
		artigli_prima_del_morso = v
		_passa_allo_squalo()
@export var aria_artiglio := 0.04
## Negli ultimi metri prima di un bivio lo squalo non comincia un attacco: un urto lì farebbe perdere il disco.
@export var calmo_prima_del_bivio := 20.0

## Quanto va la corrente lungo i tratti: nome del tratto -> punti (metro, m/s) in ordine. Senza: [member velocita].
var profilo := {}
## Le fermate di scena: {id, tratto (nome), s (metro), durata (s; negativa: finché [method riparti_dalla_fermata]), giri
## (fino a che giro vale; di serie 0, solo il primo)}. La corrente rallenta, si ferma lì, poi riparte.
var fermate: Array[Dictionary] = []
## I metri fatti dalla ciambella da quando si è saliti, integrati: per l'acqua, che non salta quando la velocità cambia.
var metri := 0.0
## Da dove si riparte dopo un morso (tratto e metro); senza, dall'imbarco.
var ripresa_tratto: TrattoFiume
var ripresa_s := 0.0

var giocatore: Player
var tratto: TrattoFiume
var s := 0.0
var v := 0.0
var giri := 0
var arrivato := false

## Lo squalo (SqualoFiume), o null.
var squalo: Node3D:
	set(v):
		squalo = v
		_attacca_squalo()
## Quante volte lo squalo ha morso da quando si è saliti (per i test), e quante in questo giro (fino all'approdo).
var morsi := 0
var morsi_giro := 0
## Quante artigliate dall'ultima ripartenza.
var artigliate := 0

var gambe: Node3D
var _ciambella: Node3D
var _sali: Interactable
var _t := 0.0
var _giro := 0.0
var _dir_prima := Vector3.ZERO
## I tratti fatti prima di quello di adesso, dal più recente (per la guida dello squalo: i punti dietro).
var _storia: Array[TrattoFiume] = []
## Il nero del morso in corso (la ciambella ferma), e l'urto (secondi che restano di giro su sé stessa).
var _nel_nero := false
var _urto := 0.0
var _urto_durata := 3.0
## L'inclinazione della ciambella: il vettore orizzontale verso cui il bordo va giù (radianti), la sua velocità, e i pesi
## che la tengono giù da una parte (chi -> vettore).
var _pende := Vector2.ZERO
var _pende_v := Vector2.ZERO
var _pesi := {}
## Quanto la ciambella sta sopra o sotto la sua quota (m), e la sua velocità.
var _alza := 0.0
var _alza_v := 0.0
## L'aria persa: di quanto sta più giù per sempre (m), vedi [method perdi_aria].
var aria_persa := 0.0
## Già in moto: appena saliti e ripartendo da una fermata la corrente prende piano, poi il getto in avanti non scende sotto
## la minima.
var _avviata := false
var _fatte := {}
var _ferma := {}
var _ferma_t := 0.0


func _ready() -> void:
	add_to_group(&"persist")
	tratto = imbarco
	_ciambella = Node3D.new()
	_ciambella.name = "Ciambella"
	add_child(_ciambella)
	if modello_ciambella:
		_ciambella.add_child(modello_ciambella.instantiate())
	else:
		var mi := MeshInstance3D.new()
		var toro := TorusMesh.new()
		toro.inner_radius = 0.35
		toro.outer_radius = 0.75
		mi.mesh = toro
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.3, 0.25)
		mi.material_override = mat
		_ciambella.add_child(mi)
	if modello_gambe:
		gambe = modello_gambe.instantiate() as Node3D
		gambe.name = "Gambe"
		gambe.visible = false
		_ciambella.add_child(gambe)
	_sali = Interactable.new()
	_sali.name = "Sali"
	_sali.prompt = "Sali"
	var forma := CollisionShape3D.new()
	var sfera := SphereShape3D.new()
	sfera.radius = 0.9
	forma.shape = sfera
	_sali.add_child(forma)
	_ciambella.add_child(_sali)
	_sali.interacted.connect(func(by: Node):
		if by is Player:
			sali(by))
	_metti_ciambella()


func corrente_accesa() -> bool:
	return not dopo_le_pompe or GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO


func a_bordo() -> bool:
	return giocatore != null


## Il giocatore si siede sulla ciambella.
func sali(p: Player) -> void:
	if giocatore or arrivato:
		return
	giocatore = p
	p.set_physics_process(false)
	p.velocity = Vector3.ZERO
	_sali.enabled = false
	v = 0.0 if seduto else velocita
	_avviata = not seduto
	if seduto:
		_sieditici(p)
	_porta_giocatore()
	p.reset_physics_interpolation()
	salito.emit()


## Ci si cala giù: gli occhi scendono, la ciambella affonda e pende dalla parte da cui si è saliti.
func _sieditici(p: Player) -> void:
	var da := p.global_position - _ciambella.global_position
	da.y = 0.0
	p.siedi(occhi_seduto, tempo_seduta)
	if gambe:
		gambe.visible = true
	sobbalza(-0.05)
	if da.length() > 0.1:
		spingi(da, 6.0)


## Si scende (all'approdo, o ripartendo da un checkpoint).
func scendi(dove: Vector3) -> void:
	if giocatore == null:
		return
	var p := giocatore
	giocatore = null
	if gambe:
		gambe.visible = false
	p.alzati()
	p.set_physics_process(true)
	p.teleport(dove, p.yaw, p.pitch)


func _physics_process(delta: float) -> void:
	_aggiorna_paratie()
	_dondola(delta)
	if giocatore == null or not corrente_accesa() or _nel_nero:
		if giocatore and seduto and not _nel_nero:
			_t += delta
			_porta_giocatore()
		return
	var pack := giocatore.water_pack
	# La spinta del getto lungo la corrente: all'indietro accelera, in avanti frena.
	var d := tratto.direzione(s)
	var fissa := tratto.velocita > 0.0
	if not fissa:
		if pack and pack.is_spraying and pack.flow > 0.05:
			var mira := -giocatore.get_aim_basis().z
			v -= mira.dot(d) * spinta * pack.flow * delta
		else:
			v = move_toward(v, velocita_corrente(), (ritorno if _avviata else 1.3) * delta)
		var minima := minf(velocita_min, velocita_corrente())
		_avviata = _avviata or v >= minima
		v = clampf(v, minima if _avviata else 0.0, velocita_max)
		_frena_alla_fermata(delta)
	if pack:
		pack.refill(ricarica * delta)
		if seduto and pack.is_spraying and pack.flow > 0.05:
			# il rinculo del getto: il bordo dietro va giù, poco
			var mira2 := -giocatore.get_aim_basis().z
			_pende_v -= Vector2(mira2.x, mira2.z) * deg_to_rad(1.5) * rigidezza * pack.flow * delta
	var passo := (tratto.velocita if fissa else v) * delta
	s += passo
	metri += passo
	# Nelle curve la ciambella gira un po' su sé stessa (verso la curva), poi rallenta.
	_t += delta
	var dn := tratto.direzione(s)
	if _dir_prima != Vector3.ZERO:
		_giro += _dir_prima.signed_angle_to(dn, Vector3.UP) * giro_nelle_curve * TAU
	_giro *= exp(-0.15 * delta)
	if _urto > 0.0:
		# urtata dallo squalo: gira su sé stessa, sempre più piano; il giocatore gira con lei
		var d_giro := TAU * giri_urto * (_urto / _urto_durata) * delta
		_giro += d_giro
		giocatore.set_look(giocatore.yaw + d_giro, giocatore.pitch)
		_urto = maxf(0.0, _urto - delta)
	_dir_prima = dn
	while s >= tratto.lunghezza():
		var dopo := tratto.seguente()
		if tratto.uscita or dopo == null:
			s = tratto.lunghezza()
			_porta_giocatore()
			_arriva()
			return
		s -= tratto.lunghezza()
		var sbagliato := tratto.ramo_sbagliato
		var dall_imbarco := tratto == imbarco
		_storia.push_front(tratto)
		if _storia.size() > 4:
			_storia.resize(4)
		tratto = dopo
		if sbagliato and tratto == imbarco:
			giri += 1
			_fatte.clear()
			ripresa_tratto = null
			v = velocita
			# (di nuovo nel tratto d'imbarco: calmo, lo squalo se ne va e torna dopo il primo bivio)
			if squalo:
				squalo.call(&"ferma")
			ricominciato.emit()
		elif dall_imbarco and squalo and squalo_attivo:
			# passato il primo bivio: arriva lo squalo
			squalo.call(&"comincia")
	_porta_giocatore()


func _arriva() -> void:
	arrivato = true
	morsi_giro = 0
	_passa_allo_squalo()
	if squalo:
		squalo.call(&"ferma")
	var fine := tratto.punto(tratto.lunghezza())
	scendi(fine + tratto.direzione(tratto.lunghezza()) * 1.2 + discesa)
	uscito.emit()


## I bersagli rispondono solo dalla ciambella, sul tratto che arriva al loro bivio.
func _aggiorna_paratie() -> void:
	if _tratti.is_empty():
		_tratti = find_children("*", "TrattoFiume", true, false)
	for t in _tratti:
		if not is_instance_valid(t):
			_tratti.clear()
			return
		var tf := t as TrattoFiume
		if tf.paratia:
			tf.paratia.attiva = giocatore != null and tratto == tf and corrente_accesa()


## I tratti figli, cercati una volta (prima a ogni passo di fisica).
var _tratti: Array[Node] = []


func _metti_ciambella() -> void:
	if tratto == null or _ciambella == null:
		return
	var d := tratto.direzione(s)
	var su := Vector3.UP * (ondeggio * sin(_t * 1.3) + _alza - aria_persa) if giocatore else Vector3.ZERO
	var b := Basis.looking_at(d, Vector3.UP).rotated(Vector3.UP, _giro)
	if giocatore and _pende.length() > 0.0001:
		b = _base_pendente() * b
	_ciambella.global_transform = Transform3D(b, tratto.punto(s) + su)


func _porta_giocatore() -> void:
	_metti_ciambella()
	if giocatore:
		# (pendendo, la testa si sposta verso il lato basso: la ciambella gira intorno al suo centro)
		var testa := (_base_pendente() * Vector3.UP - Vector3.UP) * occhi_seduto if seduto else Vector3.ZERO
		testa.y = 0.0
		# (sdraiati la testa sta più indietro, sul bordo)
		testa -= tratto.direzione(s) * _indietro
		giocatore.global_position = _ciambella.global_position + Vector3(0.0, 0.05, 0.0) + testa
		giocatore.velocity = Vector3.ZERO
		if seduto:
			giocatore.pendi(-_pende.dot(_piano(giocatore.get_aim_basis().x)))


# --- Seduti: la ciambella pende, affonda, si ferma ------------------------------------------------------------

static func _piano(q: Vector3) -> Vector2:
	return Vector2(q.x, q.z)


## La rotazione che porta giù il bordo verso [member _pende].
func _base_pendente() -> Basis:
	var a := _pende.length()
	if a < 0.0001:
		return Basis()
	var d := Vector3(_pende.x, 0.0, _pende.y) / a
	return Basis(Vector3.UP.cross(d).normalized(), a)


## Un colpo: il bordo verso [param verso] va giù di circa [param gradi], poi torna.
func spingi(verso: Vector3, gradi: float) -> void:
	var d := _piano(verso)
	if d.length() > 0.001:
		_pende_v += d.normalized() * deg_to_rad(gradi) * sqrt(rigidezza) * 1.9


## Qualcosa pesa sul bordo verso [param verso] finché [param gradi] non torna 0 (la mano dello squalo, lei). [param chi]
## distingue i pesi.
func pesa(chi: StringName, verso: Vector3, gradi: float) -> void:
	if absf(gradi) < 0.001:
		_pesi.erase(chi)
	else:
		_pesi[chi] = _piano(verso).normalized() * deg_to_rad(gradi)


## Qualcosa la solleva (o la spinge giù, negativo) di circa [param metri_in_su] m, poi torna.
func sobbalza(metri_in_su: float) -> void:
	_alza_v += metri_in_su * 9.0


## La ciambella perde aria e resta più bassa di [param m] metri.
func perdi_aria(m: float) -> void:
	aria_persa = maxf(0.0, aria_persa + m)


## Quanto pende adesso (gradi), per i test e per chi la guarda.
func pendenza() -> float:
	return rad_to_deg(_pende.length())


func _dondola(delta: float) -> void:
	if not seduto:
		return
	var verso := Vector2.ZERO
	if giocatore:
		# un respiro lento, e nelle curve ci si appoggia verso fuori
		verso = Vector2(sin(_t * 0.83), sin(_t * 0.61 + 1.3)) * deg_to_rad(0.7)
		for q: Vector2 in _pesi.values():
			verso += q
	_pende_v += (verso - _pende) * rigidezza * delta
	_pende_v *= exp(-smorzamento * delta)
	_pende = (_pende + _pende_v * delta).limit_length(deg_to_rad(pendenza_max))
	_alza_v += -_alza * 40.0 * delta
	_alza_v *= exp(-4.0 * delta)
	_alza += _alza_v * delta


## La velocità della corrente qui ([member profilo], o [member velocita]).
func velocita_corrente() -> float:
	var pr: PackedVector2Array = profilo.get(StringName(tratto.name), PackedVector2Array()) if tratto else PackedVector2Array()
	if pr.is_empty():
		return velocita
	for i in pr.size():
		if s < pr[i].x:
			if i == 0:
				return pr[0].y
			return lerpf(pr[i - 1].y, pr[i].y, (s - pr[i - 1].x) / maxf(pr[i].x - pr[i - 1].x, 0.001))
	return pr[-1].y


func _frena_alla_fermata(delta: float) -> void:
	if not _ferma.is_empty():
		v = 0.0
		_ferma_t -= delta
		if float(_ferma.durata) >= 0.0 and _ferma_t <= 0.0:
			riparti_dalla_fermata()
		return
	for f in fermate:
		if _fatte.has(f.id) or StringName(tratto.name) != f.tratto or giri > int(f.get("giri", 0)):
			continue
		var manca: float = f.s - s
		if manca < -0.5:
			continue
		if manca < 0.03:
			_ferma = f
			_fatte[f.id] = true
			_ferma_t = f.durata
			v = 0.0
			_avviata = false
			fermata.emit(f.id, true)
			return
		v = minf(v, sqrt(2.0 * 0.55 * manca) + 0.04)


func riparti_dalla_fermata() -> void:
	if _ferma.is_empty():
		return
	var id: StringName = _ferma.id
	_ferma = {}
	fermata.emit(id, false)


func in_fermata() -> StringName:
	return _ferma.id if not _ferma.is_empty() else &""


## Ci si sdraia: gli occhi a [param occhi] m dal centro della ciambella e [param indietro] m più indietro.
func sdraia(occhi: float, indietro: float, secondi := 1.7) -> void:
	if giocatore:
		giocatore.siedi(occhi, secondi)
	_testa_a(indietro, secondi)
	_pancia(0.4, secondi)
	spingi(-tratto.direzione(s), 3.0)


## Di nuovo seduti.
func rialza(secondi := 1.8) -> void:
	if giocatore:
		giocatore.siedi(occhi_seduto, secondi)
	_testa_a(0.0, secondi)
	_pancia(1.0, secondi)


## Sdraiandosi la pancia della giacca si appiattisce (se no, dagli occhi, copre tutto).
func _pancia(alta: float, secondi: float) -> void:
	var g := gambe.find_child("giacca", true, false) as Node3D if gambe else null
	if g:
		var t := create_tween().set_parallel()
		t.tween_property(g, ^"scale:y", alta, secondi)
		t.tween_property(g, ^"position:y", 0.2 * (1.0 - alta), secondi)


var _indietro := 0.0
var _tween_testa: Tween


func _testa_a(quanto: float, secondi: float) -> void:
	if _tween_testa:
		_tween_testa.kill()
	_tween_testa = create_tween()
	_tween_testa.tween_property(self, ^"_indietro", quanto, secondi).set_trans(Tween.TRANS_SINE)


## Si riparte da un punto del fiume, seduti, senza ricaricare niente (dopo il nero di una scena).
func ricomincia_da(nome: StringName, metro: float) -> void:
	tratto = get_node(NodePath(nome)) as TrattoFiume
	s = metro
	v = 0.0
	_avviata = false
	_giro = 0.0
	_dir_prima = Vector3.ZERO
	_fatte.clear()
	_azzera_dondolio()
	_pancia(1.0, 0.01)
	if giocatore:
		giocatore.siedi(occhi_seduto, 0.01)
		_indietro = 0.0
		_porta_giocatore()
		giocatore.reset_physics_interpolation()
		giocatore.set_look(_ciambella.global_basis.get_euler().y, 0.0)


func _azzera_dondolio() -> void:
	_indietro = 0.0
	_pende = Vector2.ZERO
	_pende_v = Vector2.ZERO
	_pesi.clear()
	_alza = 0.0
	_alza_v = 0.0
	_ferma = {}


# --- Lo squalo ---------------------------------------------------------------------------------

## La guida che SqualoFiume vuole (ciambella, dietro, avanti, velocita, puo_attaccare, durata_giro): un oggetto a
## parte, perché qui «velocita» è già la velocità della corrente.
class GuidaSqualo extends RefCounted:
	var fiume: FiumeLento

	func _init(f: FiumeLento) -> void:
		fiume = f

	func ciambella() -> Vector3:
		return fiume.ciambella()

	func dietro(m: float) -> Vector3:
		return fiume.dietro(m)

	func avanti(m: float) -> Vector3:
		return fiume.avanti(m)

	func velocita() -> float:
		return fiume.velocita_ciambella()

	func puo_attaccare() -> bool:
		return fiume.puo_attaccare()

	func durata_giro() -> float:
		return fiume.durata_giro()


var _guida: GuidaSqualo


func _attacca_squalo() -> void:
	if squalo == null:
		return
	if _guida == null:
		_guida = GuidaSqualo.new(self)
	squalo.set(&"guida", _guida)
	if squalo.has_signal(&"morde") and not squalo.is_connected(&"morde", _su_morso):
		squalo.connect(&"morde", _su_morso)
	if squalo.has_signal(&"urta") and not squalo.is_connected(&"urta", _su_urto):
		squalo.connect(&"urta", _su_urto)
	_passa_allo_squalo()


func _passa_allo_squalo() -> void:
	if squalo == null or not is_instance_valid(squalo):
		return
	squalo.set(&"abilitato", squalo_attivo)
	squalo.set(&"letale", squalo_letale and morsi_giro < morsi_per_giro and artigliate >= artigli_prima_del_morso)
	if not squalo_attivo:
		squalo.call(&"ferma")


## La guida dello squalo: dove sta la ciambella, sul pelo.
func ciambella() -> Vector3:
	return _sul_pelo(tratto.punto(s)) if tratto else global_position


## Il punto del fiume [param m] metri dietro la ciambella, lungo la strada fatta (prima dell'imbarco, dritto
## all'indietro), sul pelo.
func dietro(m: float) -> Vector3:
	if tratto == null:
		return global_position
	var t := tratto
	var ss := s - m
	var i := 0
	while ss < 0.0:
		if i >= _storia.size() or not is_instance_valid(_storia[i]):
			return _sul_pelo(t.punto(0.0) + t.direzione(0.0) * ss)
		t = _storia[i]
		i += 1
		ss += t.lunghezza()
	return _sul_pelo(t.punto(ss))


## Il punto [param m] metri davanti alla ciambella, lungo i tratti che verranno (con le paratie di adesso), sul pelo.
func avanti(m: float) -> Vector3:
	if tratto == null:
		return global_position
	var t := tratto
	var ss := s + m
	while ss > t.lunghezza():
		var dopo := t.seguente()
		if dopo == null or t.uscita:
			return _sul_pelo(t.punto(t.lunghezza()) + t.direzione(t.lunghezza()) * (ss - t.lunghezza()))
		ss -= t.lunghezza()
		t = dopo
	return _sul_pelo(t.punto(ss))


## La velocità della ciambella (m/s).
func velocita_ciambella() -> float:
	if tratto and tratto.velocita > 0.0:
		return tratto.velocita
	return v if giocatore else 0.0


## Lo squalo può attaccare: col giocatore sulla ciambella e la corrente accesa, fuori dal tratto d'imbarco, non in
## fondo a un ramo sbagliato (lo scivolo e la vasca), non nel nero del morso.
func puo_attaccare() -> bool:
	if giocatore == null or arrivato or _nel_nero or not corrente_accesa() or tratto == null or tratto == imbarco:
		return false
	# (nella Galleria della nanna c'è lei: la chiusa del bivio 3 è il confine, lo squalo non passa)
	if tratto.uscita and tratto.lunghezza() > 30.0:
		return false
	if tratto.ramo_sbagliato and s > tratto.lunghezza() - calmo_in_fondo_ai_rami:
		return false
	if tratto.paratia and s > tratto.lunghezza() - calmo_prima_del_bivio:
		return false
	return true


## Quanto dura un giro per lo squalo (s): i tratti giusti dove può attaccare, alla velocità della corrente.
func durata_giro() -> float:
	var l := 0.0
	for t: TrattoFiume in find_children("*", "TrattoFiume", true, false):
		# (la Galleria della nanna non conta: lì lo squalo non passa, vedi puo_attaccare)
		if not t.ramo_sbagliato and not (t.uscita and t.lunghezza() > 30.0):
			l += t.lunghezza()
	return l / maxf(velocita, 0.1)


func _sul_pelo(q: Vector3) -> Vector3:
	return q + Vector3(0.0, pelo_sopra_la_ciambella, 0.0)


## Il morso: nero, e si riparte sulla ciambella all'imbarco con le paratie come sono; conta come una morte. La zona
## non si ricarica (non passa da GameState.kill_player).
func _su_morso() -> void:
	if _nel_nero or giocatore == null:
		return
	_nel_nero = true
	morsi += 1
	morsi_giro += 1
	# (i primi morsi contano come morti, come GameState.kill_player: il contatore va nell'istantanea e su disco)
	GameState.morti_totali += 1
	GameState.salva_contatori()
	var velo := Dissolvenza.di(get_tree())
	await velo.scurisci(nero_giu)
	if not is_inside_tree():
		return
	_avviata = true
	artigliate = 0
	tratto = ripresa_tratto if ripresa_tratto else imbarco
	s = ripresa_s if ripresa_tratto else 0.0
	v = velocita
	aria_persa = 0.0
	_azzera_dondolio()
	_storia.clear()
	_giro = 0.0
	_urto = 0.0
	_dir_prima = Vector3.ZERO
	if squalo:
		squalo.call(&"riparti", false)
	# (dopo [member morsi_per_giro] morsi, fino all'approdo urta soltanto)
	_passa_allo_squalo()
	_porta_giocatore()
	if giocatore:
		giocatore.reset_physics_interpolation()
		# (prima c'era + PI: dopo il nero si ripartiva girati all'indietro)
		giocatore.set_look(_ciambella.global_basis.get_euler().y, 0.0)
	await get_tree().create_timer(nero_fermo, false).timeout
	if not is_inside_tree():
		return
	_nel_nero = false
	velo.schiarisci(nero_su)
	morso_dallo_squalo.emit()


## L'urto (squalo non letale): la ciambella gira su sé stessa.
func _su_urto() -> void:
	_urto_durata = float(squalo.get(&"giro_urto")) if squalo and squalo.get(&"giro_urto") != null else 3.0
	_urto = _urto_durata
	if artigli_prima_del_morso > 0 and artigliate < artigli_prima_del_morso:
		artiglia()


## Le unghie bucano la ciambella: vero se tiene ancora, falso se è la volta buona e adesso deve mordere. Dopo
## [member morsi_per_giro] morsi (regola B) non buca più niente: urta e basta.
func artiglia() -> bool:
	if not squalo_letale or morsi_giro >= morsi_per_giro:
		return true
	if artigliate >= artigli_prima_del_morso:
		return false
	artigliate += 1
	perdi_aria(aria_artiglio)
	_passa_allo_squalo()
	return true


# --- Checkpoint -------------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"arrivato": arrivato, "morsi_giro": morsi_giro}


## Si riparte all'imbarco, giù dalla ciambella (il checkpoint mette il giocatore al suo posto).
func load_state(data: Dictionary) -> void:
	if giocatore:
		giocatore.alzati()
		if gambe:
			gambe.visible = false
		giocatore.set_physics_process(true)
		giocatore = null
	aria_persa = 0.0
	artigliate = 0
	_fatte.clear()
	ripresa_tratto = null
	_azzera_dondolio()
	arrivato = bool(data.get("arrivato", false))
	morsi_giro = int(data.get("morsi_giro", 0))
	_passa_allo_squalo()
	tratto = imbarco
	s = 0.0
	v = velocita
	_storia.clear()
	_urto = 0.0
	# (ripartendo da un checkpoint lo squalo non c'è: torna calmo dopo il primo bivio)
	if squalo:
		squalo.call(&"ferma")
	_sali.enabled = not arrivato
	_metti_ciambella()
