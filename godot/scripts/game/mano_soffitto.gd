class_name ManoSoffitto
extends Node
## L'ombra della mano di lei sul soffitto delle pozze (squadra infermeria; idea del direttore creativo). La luce viene da
## sotto e lei sta fra la luce e il pelo: sui quadrati di colore passa la sua mano, enorme, con le dita che si aprono e si
## chiudono piano. Parte sempre da dove nuota: chi guarda in su sa dov'è.
## - Nuota: la mano va avanti a lei, a tentoni, un quadrato per volta.
## - Ti cerca (l'avviso, l'uscita, mosca cieca): si allunga verso di te e si ferma sopra la tua testa. Se torna giù, si ritira.
## Dove un colore è stato tolto non c'è luce, e quindi nemmeno ombra. È solo un disegno nello shader (pozze_luce.gdshaderinc,
## pozze_mano): non cambia niente della presa. Ritorno: [member attiva] falso prima di costruire la stanza.

static var attiva := true

## Il soffitto allarga la griglia di tanto (3,6 m * apertura).
const LARGO := 1.342
## Da polso a punta del medio (m), e quanto lontano arriva il braccio dalla luce.
const LUNGA := 2.35
const BRACCIO := 2.6
## Fin dove arrivano le dita (m dal centro): oltre non c'è luce che le disegni.
const FINO := 2.75
const OSSI := 17
## Le fasi in cui viene da te.
const CERCA := [AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO, AcquaDiLei.Fase.ESCE, AcquaDiLei.Fase.SU]
## Le dita dal pollice al mignolo: [radice (x di lato, y avanti dal polso), angolo in gradi, lunghezza], in frazioni di LUNGA.
const DITA := [[Vector2(-0.17, 0.20), -52.0, 0.36], [Vector2(-0.15, 0.47), -13.0, 0.47], [Vector2(-0.045, 0.51), -3.0, 0.53],
		[Vector2(0.06, 0.49), 8.0, 0.49], [Vector2(0.155, 0.43), 20.0, 0.38]]

var forza := 0.0
## Il polso e la punta del medio, nella griglia (per le prove).
var polso := Vector2.ZERO
var punta := Vector2.ZERO
## Dove guarda la mano (radianti, 0 = +Y della pianta).
var verso := 0.0
var su_di_te := false

var _enigma: EnigmaPozze
var _mat: Array = []
var _t := 0.0
var _palmo := Vector2.ZERO
var _ossi := PackedVector4Array()
var _raggi := PackedVector2Array()
var _scritta := false


func prepara(e: EnigmaPozze, materiali: Array) -> void:
	_enigma = e
	_mat = materiali
	_ossi.resize(OSSI)
	_raggi.resize(OSSI)


func _process(delta: float) -> void:
	_t += delta
	var a: AcquaDiLei = _enigma.lei.acqua if _enigma.lei else null
	var qui := a != null and AcquaDiLei.chi_la_usa() == a and is_instance_valid(AcquaDiLei._luce) and AcquaDiLei._luce.visible \
			and (a.in_giro() or a.fase in CERCA)
	# (nel silenzio la sua luce muore ma le pozze no: l'ombra resta, ferma)
	forza = move_toward(forza, 1.0 if qui else 0.0, delta / (1.1 if qui else 0.7))
	if forza <= 0.0:
		if _scritta:
			_scritta = false
			_scrivi_dove(Vector4.ZERO)
		return
	if qui:
		_muovi(a, delta)
	_posa(delta)


func _muovi(a: AcquaDiLei, delta: float) -> void:
	var l := _enigma.to_local(AcquaDiLei._luce.global_position)
	var luce := Vector2(l.x, l.z) * LARGO
	var g := GameState.player
	var te := Vector2.INF
	if g and is_instance_valid(g) and g.is_inside_tree():
		var q := _enigma.to_local(g.global_position)
		te = Vector2(q.x, q.z).clamp(Vector2(-FINO, -FINO), Vector2(FINO, FINO))
	# (la fase, non in_giro(): il giro della sua luce resta aperto anche mentre ti cerca)
	su_di_te = a.fase in CERCA and te != Vector2.INF
	var meta: Vector2
	if su_di_te:
		# sopra di te, coi polpastrelli; mentre tasta si sposta di mezzo quadrato e torna
		meta = te
		# (la sua luce è già sotto di te: il braccio attraversa la stanza da lontano, se no resterebbe contro il muro)
		luce = te - te.normalized() * (LUNGA + 1.4) if te.length() > 0.5 else luce
		if a.fase == AcquaDiLei.Fase.SU:
			meta += Vector2(sin(_t * 1.9), cos(_t * 1.3)) * 0.35
	else:
		# a tentoni davanti a lei: un quadrato, si ferma, un altro
		var passo := floorf(_t / 1.4)
		var k := smoothstep(0.0, 0.45, fposmod(_t, 1.4) / 1.4)
		var ang := lerpf(sin(passo * 2.4) * 2.6, sin((passo + 1.0) * 2.4) * 2.6, k)
		meta = (luce + Vector2(sin(ang), cos(ang)) * 2.1).clamp(Vector2(-FINO, -FINO), Vector2(FINO, FINO))
	if forza < 0.05 and not _scritta:
		_palmo = luce
	# il palmo sta indietro rispetto alla meta, dalla parte della luce, e non più lontano del braccio
	var d := meta - luce
	var dir := d.normalized() if d.length() > 0.15 else Vector2(sin(verso), cos(verso))
	var vuole := luce + dir * clampf(d.length() - LUNGA * 0.72, 0.15, BRACCIO)
	_palmo = _palmo.lerp(vuole, 1.0 - exp(-delta * (2.8 if su_di_te else 2.2)))
	var guarda := meta - _palmo
	if guarda.length() > 0.2:
		verso = lerp_angle(verso, atan2(guarda.x, guarda.y), 1.0 - exp(-delta * 2.0))
	_gomito = _gomito.lerp(luce, 1.0 - exp(-delta * 2.8)) if _scritta else luce
	polso = _palmo


var _gomito := Vector2.ZERO


## Gli ossi: l'avambraccio dalla luce al polso, il palmo, tre falangi per dito. Le dita si piegano una dopo l'altra (viste
## da sotto una falange piegata è solo più corta).
func _posa(_delta: float) -> void:
	var av := Vector2(sin(verso), cos(verso))
	var lato := Vector2(av.y, -av.x)
	var n := 0
	# il braccio sottile, che si perde verso di lei
	_osso(n, _gomito, polso, 0.085, 0.12)
	n += 1
	for q in [[Vector2(0.0, 0.0), Vector2(-0.075, 0.42), 0.095, 0.135], [Vector2(0.0, 0.02), Vector2(0.075, 0.40), 0.095, 0.125]]:
		_osso(n, polso + (lato * q[0].x + av * q[0].y) * LUNGA, polso + (lato * q[1].x + av * q[1].y) * LUNGA, float(q[2]) * LUNGA * 0.8, float(q[3]) * LUNGA * 0.8)
		n += 1
	var apre := 0.5 + 0.5 * sin(_t * 1.15)
	for i in DITA.size():
		var r: Vector2 = DITA[i][0]
		var piega := clampf(0.5 + 0.5 * sin(_t * 1.15 - i * 0.55), 0.0, 1.0)
		var ang := deg_to_rad(float(DITA[i][1]) * (0.75 + 0.5 * apre))
		var p := polso + (lato * r.x + av * r.y) * LUNGA
		var tratti := 2 if i == 0 else 3
		var quanto: float = DITA[i][2] * LUNGA / tratti
		for k in tratti:
			# (ogni falange un po' più girata verso il medio e più corta quando si chiude)
			var b := ang * (1.0 - 0.22 * k) + 0.05 * sin(_t * 0.8 + i * 2.0 + k)
			var dir := (av * cos(b) + lato * sin(b))
			var q := p + dir * quanto * lerpf(1.0, 0.86 - 0.2 * k, piega)
			var spessa := (0.047 if i > 0 else 0.055) * LUNGA * (1.0 - 0.17 * k)
			_osso(n, p, q, spessa, spessa * 0.80)
			p = q
			n += 1
		if i == 2:
			punta = p
	var centro := (_gomito + punta) * 0.5
	for m: ShaderMaterial in _mat:
		m.set_shader_parameter(&"mano_ossi", _ossi)
		m.set_shader_parameter(&"mano_raggi", _raggi)
	_scritta = true
	_scrivi_dove(Vector4(centro.x, centro.y, smoothstep(0.0, 1.0, forza), _gomito.distance_to(punta) * 0.5 + 1.1))


func _osso(i: int, a: Vector2, b: Vector2, ra: float, rb: float) -> void:
	if i < OSSI:
		_ossi[i] = Vector4(a.x, a.y, b.x, b.y)
		_raggi[i] = Vector2(ra, rb)


func _scrivi_dove(v: Vector4) -> void:
	for m: ShaderMaterial in _mat:
		m.set_shader_parameter(&"mano_dove", v)
