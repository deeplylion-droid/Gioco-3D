extends Node
## Autoload «Nave»: il respiro della nave, uno solo per tutto il gioco. Un orologio, un angolo, una verticale.
## Il livello non si muove mai (né collisioni, né gravità, né giocatore, né camera): pende solo quello che è appeso,
## liquido o dipinto, e pende tutto insieme. Quando una cosa sola va fuori tempo, è lei.
##
## COSA USARE DALLE ALTRE SQUADRE
##   Nave.u                        da -1 (pende verso -X) a 1 (verso +X): prendetelo e metteteci il vostro guadagno.
##   Nave.angolo(t), Nave.fra(0.5) lo stesso numero a un tempo qualsiasi, e fra mezzo secondo: è una formula, senza caso.
##   Nave.giu                      la verticale vera (unitaria), nello spazio del mondo; Nave.gradi l'inclinazione vera.
##   Nave.tempo                    l'orologio della nave (s). Niente TIME, randf() o seni propri per far dondolare qualcosa.
##   Nave.appendi(nodo, perno, lungo)   una lampada, un cartello, un'anta: da qui pende da sola (Appeso). Il perno è nel
##                                 mondo. Quando il nodo sparisce si stacca da sé.
##   Nave.sfasa(appeso, &"ferma", 4.0)  «è lei»: &"ferma", &"contro", &"verso", &"doppio". Al più due volte per zona.
##   Nave.imposta_forza(0.6)       la tempesta, 0-1 (di regola la mette la ZonaNave della stanza).
##   Nave.fulmine(1.0, 2.0)        un lampo; il tuono arriva dopo 2,9 s per km. radente = true: entra dagli oblò.
##   Nave.svela(nodo)              il nodo si vede solo nel primo impulso del prossimo fulmine.
##   Nave.spinta(1.5, 1.2)         un colpo sullo scafo; Nave.respinta() quello che dà il mare quando la spruzzi.
##   Nave.quiete(0.4)              tutto a piombo e fermo, e così resta finché la scena non si ricarica (il finale).
##   Nave.grande_onda()            falso se adesso non si può (lei è vicina, scale, scivoli, troppo presto).
##   Nave.trattieni(6.0)           il mare trattiene il fiato.
##   Nave.aria_vicina.di_altri(p)  una nuvoletta di fiato dove non c'è nessuno. Fascio.metti(lampada) il cono di luce nell'aria.
##   Nave.ferma(t)                 scatti e controlli: tutto fermo al tempo t; Nave.ferma_a(-1.0) a un estremo;
##                                 Nave.riparti() toglie il fermo.
##   segnali: zero (il battito della culla), estremo (gemiti, porte, grate), onda, lampo, tuono, colpo, fiato_mare
## Negli shader: #include "res://addons/grafica/nave/nave_comune.gdshaderinc".
##
## Nei test e negli scatti (--script) è spenta: tutto a piombo. Chi la vuole fa Nave.attiva = true (o Nave.ferma(t)).
## Spenta vale anche come ritorno alla 0.6.1.

signal estremo(lato: int, u: float)
## La nave passa dal centro andando verso destra (+X): il primo battito della culla. Ogni 10,7 s, sedici battiti a 89,7.
signal zero
## La grande onda: &"annuncio" (la nave pende e non torna), &"vuoto", &"colpo", &"coda", &"fine"; tra quanti secondi
## arriva la fase dopo.
signal onda(fase: StringName, tra: float)
signal lampo(forza: float, dir: Vector3)
signal tuono(forza: float, km: float)
## Il mare ha colpito lo scafo (0-1): polvere dal soffitto, un tonfo.
signal colpo(forza: float)
signal fiato_mare(trattenuto: bool)

const GLOBALI := [
	["nave_giu", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, -1, 0, 0)],
	["nave_moto", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	["nave_lampo", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0],
	["nave_lampo_dir", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0, 1, 0)],
	["nave_acqua", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	["nave_richiamo", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	["nave_onda", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
]
const TUONO_S_PER_KM := 2.9
## Il periodo del rollio (s): è canone, la ninna nanna ci sta sopra in sedici battiti.
const CULLA := 10.7
const APPESI_RAGGIO := 30.0
const APPESI_INSIEME := 40
const ONDA_INTERVALLO := 360.0
const ONDA_GRADI := 5.5
## Da -3 s (la nave pende e non torna) a +6: [istante, fase].
## Da quando a quando il mare passa sopra la cupola (s dal vuoto): un'onda che attraversa e se ne va. La cupola che resta sott'acqua
## a lungo è della traversata, all'apertura: qui no.
const ONDA_PASSA := Vector2(0.55, 1.7)
const ONDA_FASI := [[-3.0, &"annuncio"], [0.0, &"vuoto"], [0.5, &"colpo"], [2.0, &"coda"], [6.0, &"fine"]]
## Le stanze che non hanno una ZonaNave loro, per nome di ZonaRegista: [forza, aria]. Le altre restano com'erano.
const ZONE := {
	# (spogliatoi, stanzino e lava-piedi sono quelli della 0.6.1: lì la nave sta ferma, e l'aria è pulita)
	&"risveglio": [0.25, 0.4], &"spogliatoi": [0.0, 0.0], &"stanzino": [0.0, 0.0], &"lavapiedi": [0.0, 0.0],
	&"sala": [0.35, 0.5], &"piscina": [0.35, 0.5], &"onde": [0.3, 0.5], &"sala_pompe": [0.3, 0.6],
	&"rapide": [0.45, 0.6], &"raccordo": [0.45, 0.5], &"fiume": [0.45, 0.6], &"disegni": [0.45, 0.45],
	&"infermeria": [0.45, 0.4], &"pozze": [0.45, 0.45], &"scala_servizio": [0.5, 0.5], &"camerini": [0.5, 0.5],
	&"teatro": [0.5, 0.7], &"vasca_show": [0.4, 0.6], &"deposito": [0.45, 0.6], &"sala_buio": [0.65, 0.6],
	&"acquari": [0.65, 0.5], &"torre": [0.8, 0.5], &"condotte": [0.85, 0.5], &"tunnel": [0.6, 0.4],
	&"stazione": [0.6, 0.4], &"tunnel_fine": [0.7, 0.4], &"bambini": [0.7, 0.2],
}
## L'aria dove nessuno ha detto niente (si vede solo dove c'è una luce).
const ARIA := 0.35
const FIATO_FERMA := 0.4
const FIATO_RIPARTE := 0.25

## Interruttori per tornare indietro, uno per intervento.
var attiva := true:
	set(v):
		attiva = v
		_calcola()
		_scrivi()
var pioggia_dentro := true
var onde_grandi := true
var fiato := true
## I fulmini automatici: li accende la squadra luce quando Tempesta disegna questi e non decide più da sé.
var fulmini_da_soli := false
## Un fulmine automatico su quanti è radente (0: nessuno).
var radenti := 3
## Opzione «Movimento della nave» (0-1): a zero lampade e oblò restano a un terzo, così lo sfasamento si legge ancora.
var movimento := 1.0

## La tempesta adesso, 0-1 (umore di lei compreso), e quella voluta dalla zona.
var forza := 0.3
var forza_voluta := 0.3
var u := 0.0
var gradi := 0.0
var beccheggio := 0.0
## Quanto sale e scende (m): solo per il mare fuori dagli oblò.
var sussulto := 0.0
var giu := Vector3.DOWN
var tempo := 0.0
## 1 di regola, 0 mentre il mare trattiene il fiato: chi ha un orologio suo ci moltiplica il delta.
var ritmo := 1.0
## La zona in cui è il giocatore, e quello che dice dell'aria (polvere, fiato, foschia 0-1), della pioggia e dei muri.
var zona: ZonaNave = null
var aria := ARIA
var pioggia := 1.0
var bagnato := 0.0
var _bagnato_ora := 0.0        # i muri si bagnano e si asciugano piano, mai di colpo sotto gli occhi
## I granelli e il fiato attorno a chi guarda.
var aria_vicina: AriaVicina
## Il lampo adesso (0-1 e oltre, «riduci lampi» già dentro) e da dove viene (unitario, verso il fulmine).
var lampo_adesso := 0.0
var lampo_verso := Vector3.UP
## Dove tira lei, e quanto è vicina (0-1).
var richiamo := Vector3.ZERO
var richiamo_quanto := 0.0
## Un nodo da cui tira lei per forza (una scena scritta): vale finché non torna null.
var richiamo_di: Node3D = null

var _forza_passo := 0.05
var _forza_base := 0.3
var _umore := 0.0
var _umore_t := 0.0
var _fermo := false
var _du := 0.0
var _zone: Array[ZonaNave] = []
var _appesi: Array[Appeso] = []
## Da dove si guarda (Appeso: quanto si deve spostare una cosa perché si veda).
var occhi := Vector3.ZERO
var _vicini: Array[Appeso] = []
var _giro_t := 0.0
var _spinte: Array = []        # [gradi, secondi, passati]
var _impulsi: Array = []       # [inizio, picco, decadimento, giro d'azimut]
var _lampo_t := 0.0
var _lampo_az := 0.0
var _lampo_el := 1.0
var _lampo_altrui := -1000
var _prossimo := 12.0
var _da_svelare: Array = []    # [riferimento al nodo, secondi]
var _svelati: Array = []       # [riferimento al nodo, secondi rimasti]
var _tuoni: Array = []         # [secondi, forza, km]
var _colpi: Array = []         # [secondi, gradi, forza]
var _quiete := 0.0             # 0 di regola, 1 tutto fermo
var _quiete_s := 0.0           # in quanti secondi ci arriva (0: non chiesta)
var _quiete_di := 0
var _onda_t := NAN
var _onda_lato := 1
var _onda_i := 0
var _onda_ultima := -INF
var _divieti := {}
var _fiato_t := 0.0
var _meta := Vector3.INF
var _meta_t := 0.0
var _caso := RandomNumberGenerator.new()


static func registra_globali() -> void:
	for g in GLOBALI:
		if not ProjectSettings.has_setting("shader_globals/" + String(g[0])):
			RenderingServer.global_shader_parameter_add(g[0], g[1], g[2])


func _enter_tree() -> void:
	process_priority = -950
	registra_globali()


func _ready() -> void:
	_caso.seed = 7
	attiva = not OS.get_cmdline_args().has("--script")
	aria_vicina = AriaVicina.new()
	add_child(aria_vicina)
	_collega_regista.call_deferred()


# --- Il moto ---------------------------------------------------------------------------------

## Da -1 a 1, al tempo [param t] (di regola adesso). Sempre lo stesso numero per lo stesso tempo.
func angolo(t := NAN) -> float:
	if is_nan(t):
		t = tempo
	return (0.72 + 0.28 * sin(TAU * t / 53.0)) * (0.88 * sin(TAU * t / CULLA) + 0.12 * sin(TAU * t / 7.3 + 1.3))


## Come sarà la nave fra [param secondi]: i bambini si inclinano prima di lei.
func fra(secondi: float) -> float:
	return angolo(tempo + secondi) if attiva and is_nan(_onda_t) else u


## I gradi veri a un estremo, con la tempesta [param f].
static func ampiezza(f: float) -> float:
	return 0.35 + 3.15 * pow(clampf(f, 0.0, 1.0), 1.25)


## La tempesta va a [param v] (0-1) in [param secondi].
func imposta_forza(v: float, secondi := 20.0) -> void:
	forza_voluta = clampf(v, 0.0, 1.0)
	_forza_passo = absf(forza_voluta - _forza_base) / maxf(secondi, 0.001)
	if secondi <= 0.0:
		_forza_base = forza_voluta
		forza = _forza_base


## L'umore del mare: [param quanto] in più (o in meno) per [param secondi], poi passa.
func umore(quanto: float, secondi := 20.0) -> void:
	_umore = quanto
	_umore_t = secondi


## Il mare colpisce lo scafo: la nave si sposta di [param quanti] gradi e torna, in [param secondi].
func spinta(quanti: float, secondi: float) -> void:
	_spinte.append([quanti, maxf(secondi, 0.1), 0.0])


## L'hai spruzzata: fra 1,2 e 2 secondi il mare colpisce la nave, e per 20 s la tempesta è più forte.
func respinta() -> void:
	_colpi.append([_caso.randf_range(1.2, 2.0), 1.6 * (1.0 if u >= 0.0 else -1.0), 0.8])
	umore(0.15, 20.0)


## Tutto fermo al tempo [param t]: stesso scatto ogni volta. Accende la nave.
func ferma(t: float) -> void:
	_fermo = true
	tempo = t
	attiva = true
	forza = _forza_base
	_assesta()


## Tutto fermo il più vicino possibile a [param valore] di [member u]: -1, 0 e 1 sono i tre scatti di ogni zona.
func ferma_a(valore: float) -> void:
	var meglio := 0.0
	for i in 5300:
		if absf(angolo(i * 0.1) - valore) < absf(angolo(meglio) - valore):
			meglio = i * 0.1
	ferma(meglio)


func riparti() -> void:
	_fermo = false
	_quiete = 0.0
	_quiete_s = 0.0


## In [param secondi] tutto torna a piombo e si ferma: forza, rollio, cose appese, pioggia; niente fulmini né onde. Ci resta
## finché la scena non si ricarica (o fino a [method riparti]). Le [method spinta] si sentono ancora.
func quiete(secondi := 0.4) -> void:
	_quiete_s = maxf(secondi, 0.01)
	_quiete_di = _scena()
	_onda_t = NAN
	_tuoni.clear()
	_impulsi.clear()
	_colpi.clear()
	_umore_t = 0.0


func in_quiete() -> bool:
	return _quiete_s > 0.0


## Cambia quando la scena o il giocatore non sono più quelli.
func _scena() -> int:
	var s := get_tree().current_scene
	return (s.get_instance_id() if s else 0) ^ (GameState.player.get_instance_id() if is_instance_valid(GameState.player) else 0)


func _assesta() -> void:
	for a in _appesi:
		a.assesta(self)


func _calcola() -> void:
	if not attiva:
		u = 0.0
		gradi = 0.0
		beccheggio = 0.0
		sussulto = 0.0
		giu = Vector3.DOWN
		return
	var a := ampiezza(forza)
	u = angolo()
	gradi = a * u
	sussulto = 0.3 * forza * sin(TAU * tempo / 8.3 + 0.7)
	if not is_nan(_onda_t):
		var c := _curva_onda(_onda_t)
		var peso := smoothstep(-3.0, -1.6, _onda_t) * (1.0 - smoothstep(3.8, 6.0, _onda_t))
		gradi = lerpf(gradi, ONDA_GRADI * c * _onda_lato, peso)
		u = lerpf(u, clampf(c, -1.0, 1.0) * _onda_lato, peso)
		sussulto += 0.7 * (smoothstep(-2.0, 0.0, _onda_t) - 2.0 * smoothstep(0.0, 0.5, _onda_t) + smoothstep(1.5, 5.0, _onda_t))
	var viva := 1.0 - _quiete
	gradi *= viva
	u *= viva
	sussulto *= viva
	for s in _spinte:
		var k: float = s[2] / s[1]
		gradi += s[0] * sin(PI * pow(k, 0.55)) * (1.0 - k)
	var visibile := lerpf(1.0 / 3.0, 1.0, movimento)
	gradi *= visibile
	beccheggio = 0.22 * a * sin(TAU * tempo / 13.9 + 0.4) * visibile * viva
	giu = Vector3(tan(deg_to_rad(gradi)), -1.0, tan(deg_to_rad(beccheggio))).normalized()


func _process(delta: float) -> void:
	_giro_t -= delta
	_bagnato_ora = bagnato if _fermo else move_toward(_bagnato_ora, bagnato, delta * 0.06)
	if _giro_t <= 0.0:
		_giro_t = 0.25
		_guarda_intorno()
	if not _fermo:
		_muovi_fiato(delta)
		var dt := delta * ritmo
		tempo += dt
		if _quiete_s > 0.0:
			_quiete = move_toward(_quiete, 1.0, dt / _quiete_s)
		_muovi_forza(dt)
		_muovi_spinte(dt)
		if not is_nan(_onda_t):
			_muovi_onda(dt)
		var prima := u
		_calcola()
		_cerca_estremo(prima, dt)
		_meta_t = maxf(_meta_t - dt, 0.0)
		var cam := _camera()
		if cam:
			occhi = cam.global_position
		for a in _vicini:
			a.muovi(self, dt, _quiete)
	else:
		_calcola()
	if richiamo_di and is_instance_valid(richiamo_di) and richiamo_di.is_inside_tree():
		richiamo = richiamo_di.global_position
		richiamo_quanto = 1.0
	_muovi_fulmine(delta)
	_scrivi()


func _muovi_forza(dt: float) -> void:
	_forza_base = move_toward(_forza_base, forza_voluta, _forza_passo * dt)
	_umore_t = maxf(_umore_t - dt, 0.0)
	var canto := -0.1 if _canta else 0.0
	if _quiete_s > 0.0:
		forza = minf(forza, 1.0 - _quiete)
		return
	var voluta := clampf(_forza_base + (_umore if _umore_t > 0.0 else 0.0) + canto, 0.0, 1.0)
	forza = move_toward(forza, voluta, maxf(_forza_passo, 0.08) * dt)


func _muovi_spinte(dt: float) -> void:
	for i in range(_colpi.size() - 1, -1, -1):
		_colpi[i][0] -= dt
		if _colpi[i][0] <= 0.0:
			spinta(_colpi[i][1], 2.4)
			colpo.emit(_colpi[i][2])
			_colpi.remove_at(i)
	for i in range(_spinte.size() - 1, -1, -1):
		_spinte[i][2] += dt
		if _spinte[i][2] >= _spinte[i][1]:
			_spinte.remove_at(i)


func _cerca_estremo(prima: float, dt: float) -> void:
	if dt <= 0.0 or not attiva:
		return
	var d := u - prima
	if prima < 0.0 and u >= 0.0 and _quiete == 0.0:
		zero.emit()
	if d * _du < 0.0 and absf(u) > 0.2 and signf(_du) == signf(u):
		estremo.emit(1 if u > 0.0 else -1, u)
	if d != 0.0:
		_du = d


# --- Le stanze -------------------------------------------------------------------------------

func entra_in_zona(z: ZonaNave, subito := false) -> void:
	if z not in _zone:
		_zone.append(z)
	_scegli_zona(subito)


func esce_da_zona(z: ZonaNave) -> void:
	_zone.erase(z)
	_scegli_zona(false)


## La ZonaNave della stanza vince; se non c'è, la tempesta e l'aria le dà la tabella col nome della ZonaRegista.
func _collega_regista() -> void:
	Regista.zona_cambiata.connect(func(z: ZonaRegista):
		if zona == null and z and ZONE.has(z.id):
			imposta_forza(ZONE[z.id][0])
			aria = ZONE[z.id][1])


func _scegli_zona(subito: bool) -> void:
	var meglio: ZonaNave = null
	for z in _zone:
		if is_instance_valid(z) and (meglio == null or z.volume() < meglio.volume()):
			meglio = z
	if meglio == null:
		if zona:
			zona = null      # (la tempesta resta com'era: fra due zone non c'è mai un salto)
			aria = ARIA
			pioggia = 1.0
			bagnato = 0.0
		return
	if meglio == zona:
		return
	zona = meglio
	aria = zona.aria
	pioggia = zona.pioggia
	bagnato = zona.bagnato
	if subito:
		_bagnato_ora = bagnato
	if zona.forza >= 0.0:
		imposta_forza(zona.forza, 0.0 if subito else zona.secondi)


# --- Le cose appese --------------------------------------------------------------------------

## Appende [param nodo] a [param perno] (nel mondo): da qui pende con la nave. [param lungo] è la distanza dal perno al
## peso (m): decide quanto è pigro. [param limite] in gradi. Le luci appese escono dalla cottura e dal VoxelGI.
func appendi(nodo: Node3D, perno: Vector3, lungo: float, limite := 9.0) -> Appeso:
	var a := Appeso.new(nodo, perno, lungo, limite)
	_appesi.append(a)
	_giro_t = 0.0
	if _fermo:
		a.assesta(self)
	return a


## Lo rimette dov'era e lo dimentica.
func stacca(a: Appeso) -> void:
	a.rimetti()
	_appesi.erase(a)
	_vicini.erase(a)


## Una cosa sola fuori tempo, per [param secondi]: è lei. &"ferma" si raddrizza e resta, &"contro" pende al rovescio,
## &"verso" pende verso di lei (o verso la meta di [method indica]), &"doppio" va al doppio.
func sfasa(a: Appeso, come: StringName, secondi: float) -> void:
	if a:
		a.sfasa(come, secondi)


## Chi si è perso: per 75 s la lampada più vicina alla meta pende verso [param punto], e i fulmini vengono da lì.
func indica(punto: Vector3) -> void:
	_meta = punto
	_meta_t = 75.0
	var cam := _camera()
	var meglio: Appeso = null
	for a in _vicini:
		if a.vivo() and (cam == null or cam.global_position.distance_to(a.dove()) < 14.0) \
				and (meglio == null or a.dove().distance_to(punto) < meglio.dove().distance_to(punto)):
			meglio = a
	sfasa(meglio, &"verso", 75.0)


## Il punto verso cui pende chi è sfasato &"verso".
func attrazione() -> Vector3:
	return _meta if _meta_t > 0.0 else richiamo


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


var _canta := false


## Quattro volte al secondo: gli appesi vicini, e lei.
func _guarda_intorno() -> void:
	if _quiete_s > 0.0 and _scena() != _quiete_di:
		_quiete = 0.0
		_quiete_s = 0.0
	var cam := _camera()
	_appesi = _appesi.filter(func(a: Appeso) -> bool: return a.vivo())
	_vicini.clear()
	if cam:
		var p := cam.global_position
		for a in _appesi:
			if a.vicino(p, APPESI_RAGGIO):
				_vicini.append(a)
		if _vicini.size() > APPESI_INSIEME:
			_vicini.sort_custom(func(a: Appeso, b: Appeso) -> bool:
				return a.dove().distance_squared_to(p) < b.dove().distance_squared_to(p))
			_vicini.resize(APPESI_INSIEME)
	richiamo_quanto = 0.0
	_canta = false
	for n in get_tree().get_nodes_in_group(&"lei_nell_acqua"):
		var q := float(n.get(&"vicinanza"))
		if q > richiamo_quanto:
			richiamo_quanto = q
			richiamo = n.get(&"punto_luce")
			_canta = q > 0.05
		if n.has_signal(&"respinta") and not n.is_connected(&"respinta", respinta):
			n.connect(&"respinta", respinta)


# --- I fulmini -------------------------------------------------------------------------------

## Un fulmine a [param km]: subito il lampo, dopo 2,9 s per km il tuono. Radente: basso, da ovest, entra dagli oblò.
## [param azimut] in radianti, 0 verso +Z; NAN sceglie da sé (verso la meta, se qualcuno si è perso).
## [param elevazione] (radianti) e [param lungo] (secondi) fermano altezza e durata, con un impulso solo: per le scene scritte.
## Con [param km] negativo il tuono non arriva.
func fulmine(quanto: float, km: float, radente := false, azimut := NAN, elevazione := NAN, lungo := 0.0) -> void:
	if _quiete_s > 0.0:
		return
	var riduci: bool = Grafica.valore("riduci_lampi")
	if is_nan(azimut):
		azimut = _caso.randf() * TAU
		if radente:
			azimut = -PI * 0.5 + _caso.randf_range(-0.35, 0.35)
		elif _meta_t > 0.0 and _camera():
			var v := _meta - _camera().global_position
			azimut = atan2(v.x, v.z)
	_lampo_t = 0.0
	_lampo_az = azimut
	_lampo_el = deg_to_rad(21.0 if radente else _caso.randf_range(48.0, 72.0))
	if not is_nan(elevazione):
		_lampo_el = elevazione
	_impulsi.clear()
	# (al più tre impulsi, e mai più di tre al secondo)
	var t := 0.0
	for k in (1 if riduci or lungo > 0.0 else _caso.randi_range(2, 3)):
		var picco := _caso.randf_range(0.75, 1.0) * quanto * (1.0 if k == 0 else _caso.randf_range(0.6, 1.0))
		_impulsi.append([t, picco, lungo if lungo > 0.0 else (0.35 if riduci else _caso.randf_range(0.05, 0.11)), _caso.randf_range(-0.12, 0.12) if k else 0.0])
		t += _caso.randf_range(0.34, 0.5) if k else _caso.randf_range(0.12, 0.24)
	if km >= 0.0:
		_tuoni.append([km * TUONO_S_PER_KM, clampf(quanto / (0.6 + km * 0.5), 0.1, 1.5), km])
	for s in _da_svelare:
		var n: Node3D = s[0].get_ref()
		if n:
			n.visible = true
			_svelati.append([s[0], s[1]])
	_da_svelare.clear()
	lampo_verso = _verso(_lampo_az)
	lampo.emit(quanto, lampo_verso)


## [param nodo] si vede solo nel primo impulso del prossimo fulmine, per [param secondi]. Fino ad allora è nascosto.
func svela(nodo: Node3D, secondi := 0.12) -> void:
	nodo.visible = false
	_da_svelare.append([weakref(nodo), secondi])


## Per chi disegna un lampo suo (la Tempesta di oggi): gli shader e gli altri lo vedono come quello della nave.
func segna_lampo(intensita: float, verso: Vector3) -> void:
	_lampo_altrui = Engine.get_process_frames()
	lampo_adesso = intensita
	lampo_verso = verso


func _verso(az: float) -> Vector3:
	return Vector3(sin(az) * cos(_lampo_el), sin(_lampo_el), cos(az) * cos(_lampo_el))


func _muovi_fulmine(delta: float) -> void:
	for i in range(_tuoni.size() - 1, -1, -1):
		_tuoni[i][0] -= delta
		if _tuoni[i][0] <= 0.0:
			var t: Array = _tuoni[i]
			_tuoni.remove_at(i)
			tuono.emit(t[1], t[2])
	for i in range(_svelati.size() - 1, -1, -1):
		_svelati[i][1] -= delta
		if _svelati[i][1] <= 0.0:
			var n: Node3D = _svelati[i][0].get_ref()
			if n:
				n.visible = false
			_svelati.remove_at(i)
	if _impulsi.is_empty():
		if Engine.get_process_frames() - _lampo_altrui > 1:
			lampo_adesso = 0.0
		if fulmini_da_soli and attiva and _quiete_s == 0.0 and not _fermo and ritmo > 0.5:
			_prossimo -= delta
			if _prossimo <= 0.0:
				_prossimo = lerpf(28.0, 7.0, forza) * _caso.randf_range(0.7, 1.3)
				var km := maxf(lerpf(5.0, 0.3, forza) * _caso.randf_range(0.7, 1.3), 0.2)
				fulmine(1.0, km, radenti > 0 and _caso.randi() % radenti == 0)
		return
	_lampo_t += delta
	var i := 0.0
	var az := _lampo_az
	for p in _impulsi:
		if _lampo_t >= p[0]:
			var dt: float = _lampo_t - p[0]
			var v: float = p[1] * clampf(dt / 0.012, 0.0, 1.0) * exp(-dt / p[2])
			if v > i * 0.6:
				az = _lampo_az + p[3]
			i += v
	lampo_adesso = i * Grafica.fattore_lampi()
	lampo_verso = _verso(az + _lampo_t * 0.03)
	if _lampo_t > float(_impulsi[-1][0]) + 0.8:
		_impulsi.clear()
		lampo_adesso = 0.0


# --- La grande onda --------------------------------------------------------------------------

## Il mare che passa sopra la cupola: da 0 (entra) a 1 (è uscito), -1 quando non c'è.
func onda_sopra() -> float:
	if is_nan(_onda_t) or _onda_t <= ONDA_PASSA.x or _onda_t >= ONDA_PASSA.y:
		return -1.0
	return inverse_lerp(ONDA_PASSA.x, ONDA_PASSA.y, _onda_t)


## Da che parte arriva: 1 da +X, -1 da -X.
func onda_lato() -> int:
	return _onda_lato


## La grande onda sta passando.
func in_onda() -> bool:
	return not is_nan(_onda_t)


## Se adesso si può ([method grande_onda]).
func puo_grande_onda() -> bool:
	if not onde_grandi or not attiva or _quiete_s > 0.0 or _fermo or not is_nan(_onda_t) or not _divieti.is_empty() \
			or tempo - _onda_ultima < ONDA_INTERVALLO:
		return false
	for n in get_tree().get_nodes_in_group(&"lei_nell_acqua"):
		if int(n.get(&"fase")) not in [0, 8]:   # AcquaDiLei.Fase.LONTANA e CALMA
			return false
	return true


## Parte la grande onda (9 s: tre di annuncio, poi il vuoto e il colpo). [param lato] -1 o 1, 0 dove pende già.
## Falso se non si può: lei è vicina, un divieto ([method vieta_onda]), o meno di sei minuti dall'ultima.
func grande_onda(lato := 0) -> bool:
	if not puo_grande_onda():
		return false
	_onda_lato = lato if lato != 0 else (1 if u >= 0.0 else -1)
	_onda_t = -3.0
	_onda_i = 0
	_onda_ultima = tempo
	return true


## Su scale, scivoli e gommoni niente onda: vieta(chi, true) salendo, false scendendo.
func vieta_onda(chi: StringName, vietata: bool) -> void:
	if vietata:
		_divieti[chi] = true
	else:
		_divieti.erase(chi)


## Da 1 (tutta dalla sua parte) a -1,35 (il colpo dall'altra), poi si smorza.
static func _curva_onda(t: float) -> float:
	if t < 0.0:
		return smoothstep(-3.0, -1.2, t)
	if t < 0.9:
		return lerpf(1.0, -1.35, smoothstep(0.0, 0.9, t))
	return -1.35 * exp(-(t - 0.9) * 0.55) * cos((t - 0.9) * 1.25)


func _muovi_onda(dt: float) -> void:
	while _onda_i < ONDA_FASI.size() and _onda_t >= ONDA_FASI[_onda_i][0]:
		var f: Array = ONDA_FASI[_onda_i]
		_onda_i += 1
		onda.emit(f[1], (ONDA_FASI[_onda_i][0] - f[0]) if _onda_i < ONDA_FASI.size() else 0.0)
		if f[1] == &"colpo":
			colpo.emit(1.0)
	_onda_t += dt
	if _onda_i >= ONDA_FASI.size():
		_onda_t = NAN


# --- Il mare trattiene il fiato --------------------------------------------------------------

## Pioggia, onde, lampade, acqua: tutto si ferma in quattro decimi e resta fermo [param secondi]; poi ricade insieme.
func trattieni(secondi: float) -> void:
	if fiato and attiva and _fiato_t <= 0.0:
		_fiato_t = secondi
		fiato_mare.emit(true)


## Il mare ricade adesso.
func lascia_andare() -> void:
	_fiato_t = minf(_fiato_t, 0.001)


func _muovi_fiato(delta: float) -> void:
	if _fiato_t > 0.0:
		_fiato_t -= delta
		ritmo = move_toward(ritmo, 0.0, delta / FIATO_FERMA)
		if _fiato_t <= 0.0:
			fiato_mare.emit(false)
	elif ritmo < 1.0:
		ritmo = move_toward(ritmo, 1.0, delta / FIATO_RIPARTE)
	else:
		return
	WaterManager.time_running = ritmo > 0.5


# --- Agli shader -----------------------------------------------------------------------------

func _scrivi() -> void:
	RenderingServer.global_shader_parameter_set("nave_giu", Vector4(giu.x, giu.y, giu.z, forza))
	RenderingServer.global_shader_parameter_set("nave_moto", Vector4(deg_to_rad(gradi), deg_to_rad(beccheggio), sussulto, tempo))
	RenderingServer.global_shader_parameter_set("nave_lampo", lampo_adesso)
	RenderingServer.global_shader_parameter_set("nave_lampo_dir", lampo_verso)
	RenderingServer.global_shader_parameter_set("nave_acqua",
			Vector4(pioggia * lerpf(0.55, 1.0, forza) * (1.0 - _quiete) if pioggia_dentro else 0.0, _bagnato_ora, forza, 1.0 - ritmo))
	RenderingServer.global_shader_parameter_set("nave_richiamo", Vector4(richiamo.x, richiamo.y, richiamo.z, richiamo_quanto))
	var o := Vector4.ZERO
	if not is_nan(_onda_t):
		o = Vector4(smoothstep(0.6, 1.0, _onda_t) * (1.0 - smoothstep(1.6, 2.6, _onda_t)), onda_sopra(), _onda_lato, 1.0)
	RenderingServer.global_shader_parameter_set("nave_onda", o)
