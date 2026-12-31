class_name FiumeArrivi
extends Node3D
## Lo squalo del fiume arriva in quattro modi (docs/visione/reparti/risalita_fiume.md, 5 e 6), e questo nodo decide quando e
## mette in scena tutto quello che non è lui: i fari che si spengono, la gobba nell'acqua, il peso sulla ciambella, la
## lucina, la chiusa che gli cade in faccia. Lui è SqualoFiume (squadra bambini-squalo).
## - SOTTO: i fari si spengono in fila da dietro, poi sotto di te, poi davanti: ti alza di 6 cm e ti posa. Niente da fare.
## - MANO: nessun ringhio, solo il peso: la ciambella pende, quattro unghie sul bordo.
## - DIETRO: la lucina corre all'indietro, una gobba senza schiuma, poi la bocca.
## - DAVANTI: prima del bivio 3 la lucina lo illumina tre volte, più vicino; la chiusa del disco cade fra lui e te.
## Al primo giro in quest'ordine, nei loro posti; dopo, a caso ma mai due uguali di fila. Un solo attacco per volta, e almeno
## [constant VUOTO] s prima del successivo.

enum Arrivo { SOTTO, MANO, DIETRO, DAVANTI }

signal comincia_arrivo(come: Arrivo)
signal finito_arrivo(come: Arrivo, respinto: bool)

const VUOTO := 8.0
## Il primo giro: tratto e metro di ogni arrivo.
const PRIMO_GIRO := [[&"Giusto1", 1.5, Arrivo.SOTTO], [&"Giusto1", 18.8, Arrivo.MANO], [&"Giusto2", 1.0, Arrivo.DIETRO],
	[&"Giusto2", 22.0, Arrivo.DAVANTI], [&"Sbagliato1", 1.5, Arrivo.SOTTO]]
## Dal secondo giro passa sotto anche all'imbarco, a questo metro: ti alza e ti posa, non attacca (lì non si viene morsi). È per chi
## resta seduto senza fare niente, che sbaglia sempre il bivio 1 e non arriva mai ai posti del primo giro (test_fermo_sul_fiume).
const ALL_IMBARCO := 7.0
## Quanto pesa la mano (gradi), quanto aspetta prima di artigliare (s), quanto getto la stacca (s).
const MANO_GRADI := 9.0
const MANO_ARTIGLIA := 5.0
const MANO_GETTO := 0.5

var giostra: FiumeGiostra
var fiume: FiumeLento
var acqua: FiumeAcqua
## Falso: lo squalo della 0.6.1, tre attacchi da dietro a giro.
var attivi := true
const IMBARCO := 100      # (in _fatti: passato sotto all'imbarco in questo giro)
var in_corso := -1
var ultimo := -1
## Quando comincia il prossimo a caso (s), dal secondo giro.
var _pausa := 0.0
var _t := 0.0
var _fatti := {}
var _artigliate := 0
var _getto := 0.0
var _ultimo_getto := -100
var _lato := Vector3.RIGHT
var _bordo: WaterHitbox
var _dietro_partito := false
var _loop_onda: Node


func _ready() -> void:
	_bordo = WaterHitbox.new()
	_bordo.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	_bordo.name = "ManoSulBordo"
	var f := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.34
	f.shape = sf
	_bordo.add_child(f)
	add_child(_bordo)
	_bordo.monitorable = false
	_bordo.water_hit.connect(_getto_sulla_mano)
	fiume.ricominciato.connect(_ricomincia)
	fiume.morso_dallo_squalo.connect(_ricomincia)
	fiume.salito.connect(_ricomincia)
	fiume.uscito.connect(_smetti)


func _ricomincia() -> void:
	_smetti()
	_fatti.clear()
	_pausa = VUOTO


func _smetti() -> void:
	in_corso = -1
	fiume.pesa(&"mano", Vector3.ZERO, 0.0)
	acqua.eclissi(Vector3.INF)
	acqua.corpo(FiumeAcqua.Massa.SQUALO, Vector3.ZERO, 0.0, 0.0)
	_bordo.monitorable = false
	if giostra.lucina_di == &"lui":
		giostra.lucina_di = &""


func squalo() -> SqualoFiume:
	return fiume.squalo as SqualoFiume


func _physics_process(delta: float) -> void:
	if not attivi or fiume == null or not fiume.a_bordo() or not fiume.squalo_attivo or fiume._nel_nero:
		return
	var sq := squalo()
	if fiume.tratto.uscita and in_corso < 0:
		if sq and sq.stato == SqualoFiume.Stato.SEGUE:
			sq.ferma()
		return
	if sq and sq.stato == SqualoFiume.Stato.SEGUE:
		# (gli attacchi li decide questo nodo; finché segue è sott'acqua e non si vede)
		sq._prossimo = 1000.0
		sq.squalo.visible = false
		sq._scia.visible = false
	_t += delta
	if in_corso >= 0:
		match in_corso:
			Arrivo.SOTTO: _sotto()
			Arrivo.MANO: _mano(delta)
			Arrivo.DIETRO: _dietro()
			Arrivo.DAVANTI: _davanti()
		return
	_pausa -= delta
	if fiume.tratto == fiume.imbarco:
		if fiume.giri > 0 and fiume.s > ALL_IMBARCO and fiume.s < ALL_IMBARCO + 6.0 and not _fatti.has(IMBARCO):
			_fatti[IMBARCO] = true
			comincia(Arrivo.SOTTO)
		return
	if fiume.giri == 0 and fiume.morsi == 0:
		for i in PRIMO_GIRO.size():
			var a: Array = PRIMO_GIRO[i]
			if _fatti.has(i) or StringName(fiume.tratto.name) != a[0] or fiume.s < a[1] or fiume.s > a[1] + 6.0:
				continue
			_fatti[i] = true
			comincia(a[2])
			return
	elif _pausa <= 0.0 and fiume.puo_attaccare():
		var scelte := [Arrivo.SOTTO, Arrivo.MANO, Arrivo.DIETRO].filter(func(q: int) -> bool: return q != ultimo)
		comincia(scelte[randi() % scelte.size()])
	elif StringName(fiume.tratto.name) == &"Giusto2" and fiume.s > 22.0 and not _fatti.has(3) and _pausa < VUOTO - 3.0:
		_fatti[3] = true
		comincia(Arrivo.DAVANTI)


func comincia(come: Arrivo) -> void:
	in_corso = come
	ultimo = come
	_t = 0.0
	_getto = 0.0
	_dietro_partito = false
	comincia_arrivo.emit(come)
	match come:
		Arrivo.SOTTO:
			_prendi_la_lucina()
		Arrivo.MANO:
			var d := fiume.tratto.direzione(fiume.s)
			_lato = d.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 or fiume.giri == 0 else -1.0)
		Arrivo.DIETRO:
			_prendi_la_lucina()
			giostra.corri_indietro()
		Arrivo.DAVANTI:
			_prendi_la_lucina()
			_lampo = 0


func _finisci(respinto: bool) -> void:
	var come := in_corso as Arrivo
	_smetti()
	_pausa = VUOTO if fiume.giri == 0 else randf_range(VUOTO, VUOTO + 6.0)
	finito_arrivo.emit(come, respinto)


func _prendi_la_lucina() -> void:
	giostra.lucina_di = &"lui"
	giostra.filo.ferma()


## Il punto [param m] metri davanti (o dietro, negativo) alla ciambella, sul pelo.
func _lungo(m: float) -> Vector3:
	return fiume.avanti(m) if m >= 0.0 else fiume.dietro(-m)


# --- sotto --------------------------------------------------------------------------------------------------

func _sotto() -> void:
	# da 15 m dietro a 17 m davanti, a 7 m/s in più di te; i fari sono i suoi passi
	var m := -15.0 + 7.0 * (_t - 0.6)
	if m > 17.0:
		_finisci(false)
		return
	if m > -15.0:
		acqua.eclissi(_lungo(m), 2.3)
	var k := exp(-m * m / 1.6)
	acqua.corpo(FiumeAcqua.Massa.SQUALO, _lungo(m), 1.3, 0.05 * k, fiume.tratto.direzione(fiume.s))
	if m > -0.8 and not _dietro_partito:
		_dietro_partito = true
		fiume.sobbalza(0.075)
		fiume.spingi(fiume.tratto.direzione(fiume.s), 2.5)
		Audio.suona(&"vinile_stride", fiume.ciambella(), -6.0, 0.8)
		Vibrazione.vibra(0.2, 0.35, 0.5, "sotto")


# --- la mano ------------------------------------------------------------------------------------------------

func bordo() -> Vector3:
	return fiume.ciambella() + _lato * 0.56 + Vector3.UP * 0.2


func _mano(delta: float) -> void:
	_bordo.global_position = bordo()
	if not _dietro_partito:
		_dietro_partito = true
		_bordo.monitorable = true
		fiume.pesa(&"mano", _lato, MANO_GRADI)
		Audio.suona(&"vinile_unghie", bordo(), 0.0, 1.0)
		var sq := squalo()
		if sq and sq.has_method(&"arriva"):
			sq.call(&"arriva", Arrivo.MANO, Transform3D(Basis.looking_at(-_lato, Vector3.UP), bordo()))
	acqua.eclissi(fiume.ciambella() + _lato * 1.0, 2.6)
	acqua.corpo(FiumeAcqua.Massa.SQUALO, fiume.ciambella() + _lato * 1.05, 0.55, 0.05, fiume.tratto.direzione(fiume.s), 0.3, 0.1)
	if (Engine.get_physics_frames() - _ultimo_getto) > 12:
		_getto = maxf(0.0, _getto - delta)
	if _t > MANO_ARTIGLIA:
		_artiglia()


func _getto_sulla_mano(_litri: float, _punto: Vector3, _dir: Vector3) -> void:
	if in_corso != Arrivo.MANO:
		return
	var ora := Engine.get_physics_frames()
	if ora != _ultimo_getto:
		_getto += clampf((ora - _ultimo_getto) / float(Engine.physics_ticks_per_second), 0.0, 0.05)
	_ultimo_getto = ora
	if _getto >= MANO_GETTO:
		lascia(true)


## La mano lascia il bordo: la ciambella salta su dall'altra parte.
func lascia(respinto: bool) -> void:
	fiume.pesa(&"mano", Vector3.ZERO, 0.0)
	fiume.sobbalza(0.03)
	Audio.suona(&"tuffo", bordo(), -4.0, 0.85)
	var sq := squalo()
	if sq and sq.has_method(&"lascia"):
		sq.call(&"lascia")
	_finisci(respinto)


## Le unghie bucano: la ciambella perde aria e si abbassa di 4 cm. Alla terza, morde.
func _artiglia() -> void:
	fiume.spingi(_lato, 5.0)
	if fiume.artiglia():
		Audio.suona(&"vinile_aria", bordo(), 0.0, 1.0)
		lascia(false)
	else:
		_smetti()
		var sq := squalo()
		if sq:
			sq.dietro = 0.0
			sq.squalo.visible = true
			sq._mordi()


# --- da dietro ----------------------------------------------------------------------------------------------

func _dietro() -> void:
	var sq := squalo()
	if sq == null:
		_finisci(false)
		return
	if _t > 1.2 and not _dietro_partito:
		if not fiume.puo_attaccare():
			_finisci(false)
			return
		_dietro_partito = true
		if sq.stato == SqualoFiume.Stato.ASSENTE:
			sq.comincia()
		sq._prossimo = 0.0
		sq._calma = 0.0
		Audio.suona(&"onda_gonfia", _lungo(-9.0), 2.0, 1.0)
	if not _dietro_partito:
		return
	var fuori := sq.stato == SqualoFiume.Stato.ATTACCO
	sq.squalo.visible = sq.stato != SqualoFiume.Stato.SEGUE and sq.stato != SqualoFiume.Stato.CARICA
	sq._scia.visible = false
	var m := sq.dietro
	acqua.eclissi(_lungo(-m), 2.0)
	# la gobba viene verso di te, liscia; la schiuma solo quando la testa è fuori
	acqua.corpo(FiumeAcqua.Massa.SQUALO, _lungo(-m), 1.0, 0.11 if not fuori else 0.05, sq._verso_dietro(m), 1.0, 0.7 if fuori else 0.0)
	if _t > 2.2 and sq.stato in [SqualoFiume.Stato.SEGUE, SqualoFiume.Stato.RESPINTO, SqualoFiume.Stato.URTO, SqualoFiume.Stato.MORSO]:
		_finisci(sq.stato == SqualoFiume.Stato.RESPINTO)


# --- davanti, e la chiusa in faccia ----------------------------------------------------------------------------

var _lampo := 0
## I tre lampi: a quanti metri dal bivio, che figura, a quanti metri dal centro della conca verso il ramo destro.
const LAMPI := [[15.0, &"in_piedi_spalle", -0.6], [10.0, &"in_piedi_fronte", 0.4], [6.0, &"braccia_aperte", 4.6]]
var chiusa_caduta := false


func _davanti() -> void:
	var manca := fiume.tratto.lunghezza() - fiume.s if StringName(fiume.tratto.name) == &"Giusto2" else 0.0
	var sq := squalo()
	if manca <= 0.0:
		if sq and sq.has_method(&"posa"):
			sq.call(&"posa", &"", Transform3D())
		_finisci(false)
		return
	if _lampo < LAMPI.size() and manca <= LAMPI[_lampo][0]:
		# lui cambia posto solo a lucina spenta; poi la lucina corre fin lì e muore a metà di un tic
		if sq and sq.has_method(&"posa"):
			sq.call(&"posa", LAMPI[_lampo][1], posto_davanti(LAMPI[_lampo][2]))
		giostra.filo.corri(giostra.strada_davanti(1.0, manca + 1.0), 11.0, 0.0)
		_lampo += 1


## In piedi sul fondo del canale, a [param m] metri dal centro della conca del bivio 3 verso il ramo destro, girato verso chi
## arriva dall'anello.
func posto_davanti(m: float) -> Transform3D:
	var casa: Node3D = giostra.casa
	var c := FiumeGiostra.F.anello(270.0)
	var p := c - c.normalized() * m + Vector3.UP * FiumeGiostra.F.ACQUA
	var da := FiumeGiostra.F.anello(248.0)
	var v := da - c
	v.y = 0.0
	return casa.global_transform * Transform3D(Basis.looking_at(v.normalized(), Vector3.UP, true), p)


## Dietro la chiusa calata del bivio 3, dritto contro la lamiera, con gli artigli in cima (SqualoFiume.ARTIGLI_CHIUSA).
func dietro_la_chiusa() -> Transform3D:
	var c := FiumeGiostra.F.anello(270.0)
	var d := -c.normalized()
	var a := SqualoFiume.ARTIGLI_CHIUSA
	var cima := c + d * (FiumeGiostra.F.CONCA + 0.25) + Vector3.UP * (FiumeGiostra.F.FONDO + CHIUSA_ALTA)
	var b := Basis.looking_at(-d, Vector3.UP, true)
	return (giostra.casa as Node3D).global_transform * Transform3D(b, cima - b * Vector3(0.0, a.y, a.z - 0.06))


## Quanto è alta la chiusa (paratia.glb, m).
const CHIUSA_ALTA := 2.61


## La chiusa del bivio 3 è arrivata in fondo (la chiama fiume_gioco): se lui era lì, i colpi, le unghie, poi due mani sole che
## applaudono nel buio.
func schianto(dove: Vector3) -> void:
	chiusa_caduta = true
	Audio.suona(&"chiusa_schianto", dove, 4.0)
	if fiume.a_bordo() and fiume.ciambella().distance_to(dove) < 24.0:
		var v := dove - fiume.ciambella()
		get_tree().create_timer(0.12, false).timeout.connect(func() -> void:
			fiume.spingi(-v, 6.0)
			fiume.sobbalza(0.09))
	if in_corso != Arrivo.DAVANTI:
		return
	var sq := squalo()
	if sq and sq.has_method(&"posa"):
		sq.call(&"posa", &"unghie_chiusa", dietro_la_chiusa())
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void: Audio.suona(&"chiusa_colpi", dove, 2.0))
	get_tree().create_timer(5.2, false).timeout.connect(func() -> void: Audio.suona(&"applauso_mani", dove, 0.0))
