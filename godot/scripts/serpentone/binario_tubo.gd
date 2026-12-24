class_name BinarioTubo
extends RefCounted
## La scivolata nei tubi del Serpentone su un binario (docs/visione/reparti/torre_inseguimento.md, intervento 1): niente
## fisica contro la plastica, il giocatore sta su una linea e sale sulla parete in curva come un pendolo.
## Un tubo intero è fatto di tre pezzi: l'inizio di quello di sempre (dalla vasca al primo sipario), il tubo nuovo
## (che sta lontano) e la fine di quello di sempre. s = metri dall'inizio, senza salti; nel mondo ai due sipari c'è uno
## spostamento, che il giocatore non vede: è dietro la tenda di gomma, al nero.
## Lo muove Player._physics_process, finché [member Player.binario] non è vuoto.

## Entrato in un tratto della partitura (il dizionario del tratto).
signal tratto_cambiato(tratto: Dictionary)
## Passato un giunto del tubo, ogni [constant GIUNTO] metri ([param v]: m/s).
signal giunto(v: float)
## Passato un sipario (0 si entra nel tubo nuovo, 1 si torna nel vecchio): il giocatore è già di là.
signal sipario(quale: int)
## Arrivato in fondo: il giocatore è di nuovo libero.
signal finito

const PASSO := 0.5
const RAGGIO := 0.78
const GIUNTO := 2.4
const G := 9.8
## L'occhio: sdraiati, tanto sopra la parete su cui si scivola (m). Vicino all'asse: non tocca mai la plastica.
const OCCHIO := 0.62
## Il pendolo in curva: braccio (m), smorzamento, forza del comando di lato, angolo massimo (rad).
const BRACCIO := 0.45
const SMORZA := 4.5
const STERZO := 14.0
const TH_MAX := 1.6
const V_MIN := 1.0
const V_MAX := 20.0
## Quanto spinge il getto (m/s²), come sulla ciambella del fiume.
const SPINTA_GETTO := 6.0

## I pezzi: {"s0", "s1", "punti": PackedVector3Array nel mondo, uno ogni PASSO metri}.
var pezzi: Array[Dictionary] = []
var tratti: Array[Dictionary] = []
var lunghezza := 0.0
var s := 0.0
var v := 3.0
## Quanto si è saliti sulla parete (rad; positivo a destra) e quanto in fretta.
var th := 0.0
var om := 0.0
var kap := 0.0
## Il comando di lato e la spinta del getto si possono togliere (le prove).
var comandi := true
var tratto := -1
var attivo := true
## Da qui in poi il tubo va dritto (la botola chiusa in fondo allo scivolo): INF = segue la linea.
var dritto_da := INF
## Falso: la corrente non spinge più (lei ti ha preso).
var libero := true
## Lo sguardo si mette dritto nel primo secondo (non quando si scivola di spalle).
var raddrizza := true
## Quanto forte al più si esce in fondo (la caduta dal moncone).
var v_uscita := INF
## Secondi dall'inizio.
var tempo := 0.0

var _giro := 0.0
var _giro_prima := 0.0
var _giro_dato := 0.0
var _pend := 0.0
var _pend_prima := 0.0
var _pend_data := 0.0


# --- la linea -------------------------------------------------------------------------------------------

## La linea di un tubo nuovo dai tratti della partitura, da [param da] (il primo punto e la direzione): un punto ogni
## PASSO metri. Aggiunge a ogni tratto s0 e s1 (dall'inizio di questa linea).
static func linea_da_tratti(tr: Array, da: Transform3D) -> PackedVector3Array:
	var p := da.origin
	var h := atan2(-(-da.basis.z).x, -(-da.basis.z).z)
	var pend := float(tr[0]["pendenza"])
	var out := PackedVector3Array([p])
	var ss := 0.0
	for d: Dictionary in tr:
		var lungo := float(d["metri"])
		var n := int(roundf(lungo / PASSO))
		var giro := deg_to_rad(float(d["giro"]))
		var pe := float(d["pendenza"])
		for i in n:
			var u := (i + 0.5) / n
			var a := deg_to_rad(lerpf(pend, pe, smoothstep(0.0, 1.0, minf(1.0, u * lungo / minf(lungo, 10.0)))))
			# (le curve cominciano e finiscono dolci; le spirali girano sempre uguali, coi soli capi raccordati)
			var w := 6.0 * u * (1.0 - u)
			if absf(giro) >= TAU:
				w = minf(minf(u, 1.0 - u) * n * PASSO / 4.0, 1.0) / (1.0 - 4.0 / lungo)
			h += giro / n * w
			p += Vector3(-sin(h) * cos(a), -sin(a), -cos(h) * cos(a)) * PASSO
			out.append(p)
		d["s0"] = ss
		ss += n * PASSO
		d["s1"] = ss
		pend = pe
	return out


## La stessa linea coi punti ogni PASSO metri (l'ultimo pezzetto si perde: è più corto di PASSO).
static func ricampiona(l: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([l[0]])
	var resto := 0.0
	for i in l.size() - 1:
		var a := l[i]
		var d := l[i].distance_to(l[i + 1])
		var x := PASSO - resto
		while x <= d:
			out.append(a.lerp(l[i + 1], x / d))
			x += PASSO
		resto = d - (x - PASSO)
	return out


## Aggiunge un pezzo in fondo.
func aggiungi(punti: PackedVector3Array) -> void:
	var lungo := (punti.size() - 1) * PASSO
	pezzi.append({"s0": lunghezza, "s1": lunghezza + lungo, "punti": punti})
	lunghezza += lungo


func pezzo_di(x: float) -> int:
	for i in pezzi.size():
		if x < float(pezzi[i]["s1"]):
			return i
	return pezzi.size() - 1


func punto(x: float, k := -1) -> Vector3:
	if x > dritto_da:
		var a := punto(dritto_da, 1)
		return a + (a - punto(dritto_da - 0.5, 1)) * 2.0 * (x - dritto_da)
	var pz := pezzi[pezzo_di(x) if k < 0 else k]
	var l: PackedVector3Array = pz["punti"]
	var q := (x - float(pz["s0"])) / PASSO
	# (oltre i capi del pezzo la linea continua dritta: lei e la luce guardano di là dai sipari)
	var i := clampi(int(floorf(q)), 0, l.size() - 2)
	return l[i] + (l[i + 1] - l[i]) * (q - i)


func tangente(x: float, k := -1) -> Vector3:
	if k < 0:
		k = pezzo_di(x)
	return (punto(x + 0.6, k) - punto(x - 0.6, k)).normalized()


## Il telaio: x a destra, y in alto, -z avanti lungo il tubo.
func telaio(x: float, k := -1) -> Basis:
	var t := tangente(x, k)
	var lato := t.cross(Vector3.UP).normalized()
	return Basis(lato, lato.cross(t).normalized(), -t)


## Curvatura (1/m), positiva se gira a sinistra.
func curvatura(x: float) -> float:
	var k := pezzo_di(x)
	var a := tangente(x - 1.0, k)
	var c := tangente(x + 1.0, k)
	return wrapf(Player._heading(c) - Player._heading(a), -PI, PI) / 2.0


## Un valore del tratto a x metri, raccordato in 3 metri con quello prima.
func valore(chiave: String, x: float, se_manca := 0.0) -> float:
	var i := tratto_di(x)
	var ora := float(tratti[i].get(chiave, se_manca))
	if i == 0:
		return ora
	var u := (x - float(tratti[i]["s0"])) / 3.0
	return ora if u >= 1.0 else lerpf(float(tratti[i - 1].get(chiave, se_manca)), ora, maxf(u, 0.0))


func tratto_di(x: float) -> int:
	for i in tratti.size():
		if x < float(tratti[i]["s1"]):
			return i
	return tratti.size() - 1


## Il punto della linea più vicino a [param pos] nel primo pezzo (si entra da lì).
func s_vicino(pos: Vector3) -> float:
	var l: PackedVector3Array = pezzi[0]["punti"]
	var meglio := INF
	var out := 0.0
	for i in l.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(pos, l[i], l[i + 1])
		if q.distance_squared_to(pos) < meglio:
			meglio = q.distance_squared_to(pos)
			out = (i + q.distance_to(l[i]) / PASSO) * PASSO
	return out


# --- la scivolata ---------------------------------------------------------------------------------------

func parti(da_s: float, velocita: float) -> void:
	s = da_s
	v = maxf(velocita, V_MIN)
	tratto = -1
	_giro = 0.0
	_giro_prima = 0.0
	_giro_dato = 0.0
	_pend = asin(tangente(s).y)
	_pend_prima = _pend
	_pend_data = _pend


## Un passo della scivolata, senza giocatore (le prove dei tempi): torna falso quando il tubo è finito.
func avanza(delta: float, sterzo := 0.0, spinta := 0.0) -> bool:
	var t := tangente(s)
	kap = lerpf(kap, curvatura(s), 1.0 - exp(-14.0 * delta))
	v += (G * -t.y - valore("attrito", s, 0.5) * (v - valore("corrente", s, 4.0)) + spinta) * delta
	v = clampf(v, V_MIN if libero else 0.0, V_MAX)
	om += ((v * v * kap * cos(th) - G * sin(th)) / BRACCIO - SMORZA * om + sterzo * STERZO) * delta
	th += om * delta
	if absf(th) > TH_MAX:
		th = signf(th) * TH_MAX
		om = 0.0
	var prima := s
	s += v * delta
	tempo += delta
	if floorf(s / GIUNTO) != floorf(prima / GIUNTO):
		giunto.emit(v)
	return s < lunghezza


func passo(p: Player, delta: float) -> void:
	var k0 := pezzo_di(s)
	var dir0 := Player._heading(tangente(s))
	var ster := 0.0
	var spinta := 0.0
	if comandi and p.input_enabled:
		ster = p._move_input().x
		# il comando è nel verso di chi guarda: girati all'indietro si inverte
		if (-p.get_aim_basis().z).dot(tangente(s)) < 0.0:
			ster = -ster
		if p.water_pack and p.water_pack.is_spraying:
			spinta = -p.get_aim_direction().dot(tangente(s)) * SPINTA_GETTO
	var dentro := avanza(delta, ster, spinta)
	if not dentro:
		s = lunghezza - 0.01
	var k1 := pezzo_di(s)
	var t := tangente(s)
	var f := telaio(s)
	var fuori := f * Vector3(sin(th), -cos(th), 0.0)
	p.global_position = punto(s) + fuori * RAGGIO
	p.occhi_binario = -fuori * OCCHIO
	p.velocity = t * v
	p.slide_normal = -fuori
	_giro_prima = _giro
	_pend_prima = _pend
	_giro += wrapf(Player._heading(t) - dir0, -PI, PI)
	_pend = asin(clampf(t.y, -1.0, 1.0))
	if k1 != k0:
		# (il sipario: di là tutto è girato di quanto cambia la direzione del tubo, in un colpo solo)
		_giro_prima = _giro
		_pend_prima = _pend
		p.reset_physics_interpolation()
		sipario.emit(k1 - 1)
	var i := tratto_di(s)
	if i != tratto:
		tratto = i
		tratto_cambiato.emit(tratti[i])
	if not dentro:
		p.velocity = t * minf(v, v_uscita)
		attivo = false
		finito.emit()


## Guardare avanti resta guardare avanti: a ogni fotogramma dà allo sguardo il giro del tubo e, se si guarda lungo il
## tubo, la sua pendenza. Il mouse resta libero.
func guarda(p: Player, frazione: float) -> void:
	var g := lerpf(_giro_prima, _giro, frazione)
	var pe := lerpf(_pend_prima, _pend, frazione)
	var avanti := cos(wrapf(p.yaw - Player._heading(tangente(s)), -PI, PI))
	p.set_look(p.yaw + g - _giro_dato, p.pitch + (pe - _pend_data) * avanti)
	# (chi corre guardando indietro: gira anche il corpo)
	p.yaw_corpo = wrapf(p.yaw_corpo + g - _giro_dato, -PI, PI)
	_giro_dato = g
	_pend_data = pe
	# appena sdraiati lo sguardo si mette dritto da solo (se non si stava guardando apposta altrove)
	if tempo < 1.5 and comandi and raddrizza and not p.guarda_dietro:
		var storto := wrapf(p.yaw - Player._heading(tangente(s)), -PI, PI)
		if absf(storto) < deg_to_rad(70.0):
			p.set_look(p.yaw - storto * (1.0 - exp(-3.0 * p.get_process_delta_time())), p.pitch)
