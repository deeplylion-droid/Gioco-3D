class_name MosseTunnel
extends Node
## Quando arriva a 8 metri (squadra tunnel, 0.8.0). Carica, doppia e veglia le decide [BattitoCaccia] (regista); qui c'è la quarta,
## una volta sola a partita: DAVANTI. Si tuffa, la sua luce ti passa accanto sott'acqua e ti supera, le lampade davanti muoiono
## in fila verso di te, e lei è là, ferma, che ti aspetta. Un getto in faccia entro la finestra e torna alle tue spalle; se no
## ti viene addosso. La sceglie jilly-mente per chi non si volta mai (Lei.mossa_tunnel()); se no capita dopo la stazione.
## La seconda fuga (dopo la stazione) è senza canto: l'avviso sono le sue mani che si fermano e le lampade che si spengono una
## dopo l'altra dietro di te.
##
## Indietro: MosseTunnel.attive = false (niente DAVANTI); MosseTunnel.senza_canto = false.

static var attive := true
static var senza_canto := true

signal cominciata
signal davanti_a_te
signal finita

## Quanto più avanti ti aspetta, quanto corre la luce (m/s oltre la tua corsa), la finestra (s) e sotto che distanza scatta.
## (il getto arriva a 22 m: più lontana, da fermi non la si potrebbe colpire)
const AVANTI: Array[float] = [17.0, 14.5, 12.0]
const LUCE_V := 16.0
const FINESTRA := 3.5
const VICINO := 8.0
## Quanto corri mentre lei ti supera (m): in questo tratto, più quello davanti, niente ostacoli, gommoni o gallerie.
const MENTRE := 20.0
const FINO := 415.0
## Da qui in poi, se non l'ha ancora fatto, lo fa alla prima occasione.
const SICURO_DA := 268.0

var sala: SalaSottomarino
## &"tuffo", &"luce", &"sale", &"aspetta", &"scatto", &"via".
var passo := &""
var _t := 0.0
var _s := 0.0
var _meta := 0.0
var _prossima := 0.0
var _colpo := false
var _avanti := AVANTI[0]


func _ready() -> void:
	sala.lei_tunnel.getto_in_faccia.connect(func() -> void: _colpo = true)


## Prova a cominciare, al posto della carica. Falso: è la carica di sempre, la fa la sala.
func comincia() -> bool:
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	if not attive or STATO.davanti_visto or sala.bersaglio != null:
		return false
	# (dove sarai quando lei esce, dalla tua parte della banchina: se di lì non la vedresti, la mossa non parte)
	var poi := sala._s_bersaglio + (0.9 + (sala.distanza_min + AVANTI[0]) / LUCE_V) * maxf(sala._v_bersaglio, 1.0)
	var u := float(sala.proietta_vicino(sala.to_local(GameState.player.global_position), sala._s_bersaglio)[1])
	var occhi := sala._al(sala.punto(poi), sala.destra(poi), Vector2(u, sala.piano))
	var posti := AVANTI.filter(func(a: float) -> bool: return libero(sala._s_bersaglio, a) and si_vede(poi, poi + a, occhi))
	if posti.is_empty():
		return false
	if Lei.fuga.mossa_fissa == &"carica" or (sala._s_bersaglio < SICURO_DA and Lei.mossa_tunnel() != &"sotto"):
		return false
	_avanti = posti[0]
	STATO.davanti_visto = true
	passo = &"tuffo"
	_t = 0.0
	_s = sala.lei_s
	sala.lei_stato = SalaSottomarino.Lei.MOSSA
	sala.lei_tunnel.stacca(0.8)
	Audio.suona(&"tonfo_acqua_lontano", sala.lei_tunnel.global_position, 0.0, 1.1)
	cominciata.emit()
	return true


## Vero se da [param s] in avanti c'è solo strada, fino a dove ti aspetterebbe ([param a] m davanti a te).
func libero(s: float, a: float) -> bool:
	var fino := s + MENTRE + a + 2.0
	if s < 20.0 or fino > FINO:
		return false
	for o in sala.ostacoli:
		if float(o["s"]) < fino and float(o["s"]) + float(o["lungo"]) > s - 2.0:
			return false
	for z in sala._zone_attraversamento:
		if float(z[0]) < fino and float(z[1]) > s - 2.0:
			return false
	return true


## Vero se da [param a] (a [param s] lungo la strada) si vede lei nel canale a [param t]: nessuna curva in mezzo.
func si_vede(s: float, t: float, a: Vector3) -> bool:
	var b := sala.punto(t)
	for i in range(1, 12):
		var q := a.lerp(b, i / 12.0)
		if absf(float(sala.proietta_vicino(q, lerpf(s, t, i / 12.0), 12.0)[1])) > sala.muro - lerpf(0.35, 2.6, i / 12.0):       # (lei è larga: verso di lei ci vuole aria)
			return false
	return true


func ferma() -> void:
	if passo != &"":
		_luce(0.0)
	passo = &""


func _fine() -> void:
	ferma()
	finita.emit()


# --- davanti ------------------------------------------------------------------------------------------------------------

## A ogni fotogramma mentre sala.lei_stato è MOSSA (lo chiama SalaSottomarino._process).
func avanti(delta: float) -> void:
	_t += delta
	var io := sala._s_bersaglio
	match passo:
		&"tuffo":
			if _t >= 0.9:
				_vai(&"luce")
		&"luce":
			# la sua luce sotto il pelo dell'acqua: ti raggiunge, ti passa accanto, va avanti
			_s = minf(_s + (LUCE_V + maxf(sala._v_bersaglio, 1.0)) * delta, io + _avanti)
			_luce(minf(_t / 0.4, 1.0))
			if _s >= io + _avanti - 0.05:
				# (dove la vedi: se c'è la curva in mezzo, più vicina; se non la vedresti da nessuna parte, torna dietro di te)
				_luce(0.0)
				_meta = -1.0
				for a in AVANTI:
					if a <= _avanti and si_vede(io, io + a, sala.to_local(GameState.player.global_position)):
						_meta = io + a
						break
				if _meta < 0.0:
					_rinuncia(io)
					return
				_prossima = _meta + 14.0
				_vai(&"sale")
				var p := sala.punto(_meta)
				sala.lei_s = _meta
				sala.lei_tunnel.riemergi(Vector3(p.x, sala.acqua, p.z), -sala.direzione(_meta), sala.acqua - sala.fondo_a(_meta))
				sala.lei_tunnel._canta(false)
				_colpo = false
				davanti_a_te.emit()
		&"sale", &"aspetta":
			_ferma_la(delta)
			_buio_verso_di_te(delta)
			if passo == &"sale":
				if sala.lei_tunnel.stato == LeiTunnel.Stato.INSEGUE:
					sala.lei_tunnel.carica()
					_vai(&"aspetta")
			elif _t >= FINESTRA or _meta - io < VICINO:
				if sala.lei_tunnel.stato == LeiTunnel.Stato.CARICA:
					sala.lei_tunnel.scatto()
				_vai(&"scatto")
			if _colpo:
				_colpo = false
				sala.lei_tunnel.respinta()
				sala.lei_respinta.emit()
				Lei.fuga.getto(true)
				_vai(&"via")
		&"scatto":
			_meta = maxf(_meta - sala.velocita_scatto * delta, io + 0.5)
			_ferma_la(delta)
			if _meta - io <= sala.distanza_presa:
				var b := sala._bersaglio()
				if b and sala._raggiungibile(b.global_position):
					_fine()
					sala._prendi()
				else:
					_vai(&"via")
		&"via":
			# colpita: si ritrae, va giù, e dopo un poco è di nuovo dietro di te. Le lampade davanti si riaccendono.
			_ferma_la(delta)
			if _t >= 1.1 and sala.lei_tunnel.stato != LeiTunnel.Stato.STACCA and sala.lei_tunnel.stato != LeiTunnel.Stato.VIA:
				sala.lei_tunnel.stacca(0.9)
				sala._rimetti_lampade(io - 1.0)
			if _t >= 3.4:
				_fine()
				sala.lei_tunnel.via()
				sala.insegui_da(maxf(io - sala.distanza_max, 0.0))


## Non c'è un posto da cui la vedresti: la mossa non c'è stata (la ritenta più avanti), e lei ricompare dietro di te.
func _rinuncia(io: float) -> void:
	preload("res://scripts/game/stato_tunnel.gd").davanti_visto = false
	_fine()
	sala.lei_tunnel.via()
	sala.insegui_da(maxf(io - sala.distanza_max, 0.0))


func _vai(p: StringName) -> void:
	passo = p
	_t = 0.0


## Ferma là, sul canale, girata verso di te.
func _ferma_la(delta: float) -> void:
	sala.lei_s = _meta
	var p := sala.punto(_meta)
	sala.lei_tunnel.vai(Vector3(p.x, sala.acqua, p.z), -sala.direzione(_meta), delta)


## Le lampade davanti muoiono in fila, dalla più lontana a te.
func _buio_verso_di_te(delta: float) -> void:
	_prossima -= 19.0 * delta
	if _prossima > sala._s_bersaglio + 3.0:
		sala._spegni_fra(_prossima, _meta + 16.0)


func _luce(quanto: float) -> void:
	var p := sala.punto(_s)
	if sala.mare:
		sala.mare.accendi_miccia(_s, quanto)
	var l := sala.scene._scia
	if l:
		l.visible = quanto > 0.01
		l.global_position = sala.to_global(Vector3(p.x, sala.acqua - 0.12, p.z))
		l.light_energy = 2.4 * quanto


# --- la seconda fuga ----------------------------------------------------------------------------------------------------

## Dopo la stazione: non canta più, e chi l'ha sfidata ce l'ha più vicina (jilly-mente). [param si] falso: com'era prima.
func seconda_fuga(si: bool) -> void:
	if sala.lei_tunnel == null:
		return
	if not si or not senza_canto:
		sala.lei_tunnel.muta = false
		sala.distanza_max = _di_serie.x
		sala.avvicinamento = _di_serie.y
		return
	var d: Dictionary = Lei.seconda_fuga()
	sala.lei_tunnel.muta = not bool(d.get("canta", false))
	sala.lei_tunnel._canta(true)
	sala.distanza_max = float(d.get("distanza_max", _di_serie.x))
	sala.avvicinamento = float(d.get("avvicinamento", _di_serie.y))


@onready var _di_serie := Vector2(sala.distanza_max, sala.avvicinamento)


## Come scappi, per la mente: a ogni fotogramma dell'inseguimento.
func guarda_come_scappi(delta: float, metri: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or p.camera == null or sala.bersaglio != null:
		return
	var corsa := sala.direzione(sala._s_bersaglio)
	var occhi := -p.camera.global_basis.z
	occhi.y = 0.0
	Lei.fuga.passo(delta, rad_to_deg(corsa.angle_to(occhi.normalized())) if occhi.length() > 0.05 else 0.0, metri)
