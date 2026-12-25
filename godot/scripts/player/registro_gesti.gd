class_name RegistroGesti
extends Node
## Come ti muovi tu: lo sguardo, le esitazioni, il doppio colpo nervoso. Trenta campioni al secondo, sempre gli ultimi
## dodici secondi; quando succede qualcosa di tuo si tiene una clip, e lei poi la rifà (ImitaGesti).
##
##   RegistroGesti.tieni(&"primo_zaino", 8.0)     # fra 8 s mette via gli 8 s che stanno per cominciare
##                                                # (il terzo numero: comincia fra tanti s)
##   RegistroGesti.tieni_adesso(&"girata", 1.2)   # mette via gli ultimi 1,2 s
##   RegistroGesti.la_piu_mossa()                 # la clip da rifare, o {} se sei stato sempre fermo: allora niente scena
## Una clip è {nome, dt, n, yaw, pitch, occhi, getto, aspira, passo, mossa}; al più tre, e si salvano coi checkpoint.
## Non si spiega mai a nessuno: né sullo schermo né nelle note della build.

const HZ := 30.0
const SECONDI := 12.0
const QUANTE := 3
## Sotto questo «quanto ti sei mosso» (radianti al secondo di sguardo, più i getti) la clip non vale.
const FERMA := 0.12
const CAMPI := [&"yaw", &"pitch", &"occhi", &"getto", &"aspira", &"passo"]

static var clip: Array[Dictionary] = []
static var _attuale: RegistroGesti

var _p: Player
var _dati := {}
var _i := 0
var _n := 0
var _t := 0.0
var _attese: Array = []


func _init(p: Player) -> void:
	name = "RegistroGesti"
	_p = p
	for c in CAMPI:
		var a := PackedFloat32Array()
		a.resize(int(HZ * SECONDI))
		_dati[c] = a


func _ready() -> void:
	_attuale = self
	add_to_group(&"persist")
	if not get_tree().node_added.is_connected(LeiTiRifa.aggancia_a):
		get_tree().node_added.connect(LeiTiRifa.aggancia_a)


func _physics_process(delta: float) -> void:
	for a: Array in _attese.duplicate():
		a[1] -= delta
		if a[1] <= 0.0:
			_attese.erase(a)
			tieni_adesso(a[0], a[2])
	_t += delta
	if _t < 1.0 / HZ - 0.0001:
		return
	_t -= 1.0 / HZ
	var z := _p.water_pack
	var v := [_p.yaw, _p.pitch, _p._eye_height, z.flow if z and z.is_spraying else 0.0, 1.0 if z and z.is_sucking else 0.0,
			Vector2(_p.velocity.x, _p.velocity.z).length()]
	for k in CAMPI.size():
		_dati[CAMPI[k]][_i] = v[k]
	_i = (_i + 1) % int(HZ * SECONDI)
	_n = mini(_n + 1, int(HZ * SECONDI))


static func tieni(nome: StringName, secondi: float, tra := 0.0) -> void:
	if is_instance_valid(_attuale):
		_attuale._attese.append([nome, secondi + tra, secondi])


static func tieni_adesso(nome: StringName, secondi: float) -> void:
	if not is_instance_valid(_attuale):
		return
	var c := _attuale._ritaglia(secondi)
	if c.n < 10:
		return
	c.nome = String(nome)
	for i in clip.size():
		if clip[i].nome == c.nome:
			clip[i] = c
			return
	clip.append(c)
	if clip.size() > QUANTE:
		# (se ne va la più ferma)
		var peggio := 0
		for i in clip.size():
			if clip[i].mossa < clip[peggio].mossa:
				peggio = i
		clip.remove_at(peggio)


static func la_piu_mossa(nome: StringName = &"") -> Dictionary:
	var r := {}
	for c in clip:
		if (nome == &"" or c.nome == String(nome)) and c.mossa >= FERMA and (r.is_empty() or c.mossa > r.mossa):
			r = c
	return r


## Come ti muovevi [param fa] secondi fa: {yaw, pitch, getto, passo}, per chi ti copia dal vivo. {} se non c'è.
static func quando(fa: float) -> Dictionary:
	if not is_instance_valid(_attuale) or _attuale._n < 2:
		return {}
	var giro := int(HZ * SECONDI)
	var k := posmod(_attuale._i - 1 - clampi(int(fa * HZ), 0, _attuale._n - 1), giro)
	return {"yaw": _attuale._dati[&"yaw"][k], "pitch": _attuale._dati[&"pitch"][k], "getto": _attuale._dati[&"getto"][k], "passo": _attuale._dati[&"passo"][k]}


static func azzera() -> void:
	clip.clear()


func _ritaglia(secondi: float) -> Dictionary:
	var n := mini(int(secondi * HZ), _n)
	var c := {"dt": 1.0 / HZ, "n": n}
	var giro := int(HZ * SECONDI)
	for campo: StringName in CAMPI:
		var a := PackedFloat32Array()
		a.resize(n)
		for k in n:
			a[k] = _dati[campo][posmod(_i - n + k, giro)]
		c[String(campo)] = a
	# lo sguardo diventa continuo (niente salti a 180 gradi) e parte da zero: conta il gesto, non dove guardavi
	var y: PackedFloat32Array = c.yaw
	var mossa := 0.0
	for k in range(1, n):
		y[k] = y[k - 1] + wrapf(y[k] - y[k - 1], -PI, PI)
		mossa += absf(y[k] - y[k - 1]) + absf(c.pitch[k] - c.pitch[k - 1])
		mossa += 0.15 if (c.getto[k] > 0.0) != (c.getto[k - 1] > 0.0) else 0.0
	var medio := 0.0
	for v in y:
		medio += v / maxf(n, 1)
	for k in n:
		y[k] -= medio
	c.yaw = y
	c.mossa = mossa / maxf(n / HZ, 0.1)
	return c


# --- Checkpoint -----------------------------------------------------------------------------------------------------

func save_state() -> Dictionary:
	var r := []
	for c in clip:
		var d := {"nome": c.nome, "dt": c.dt, "n": c.n, "mossa": c.mossa}
		for campo: StringName in CAMPI:
			# (al millesimo: 12 KB in tutto)
			var a := []
			for v: float in c[String(campo)]:
				a.append(snappedf(v, 0.001))
			d[String(campo)] = a
		r.append(d)
	return {"clip": r}


func load_state(d: Dictionary) -> void:
	clip.clear()
	for c: Dictionary in d.get("clip", []):
		var k := {"nome": String(c.nome), "dt": float(c.dt), "n": int(c.n), "mossa": float(c.mossa)}
		for campo: StringName in CAMPI:
			k[String(campo)] = PackedFloat32Array(c[String(campo)])
		clip.append(k)
