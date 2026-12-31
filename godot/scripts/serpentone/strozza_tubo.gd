class_name StrozzaTubo
extends SkeletonModifier3D
## Lei nel tubo (docs/visione/reparti/torre_inseguimento.md, intervento 2): è una medusa, si strizza. Ogni osso si
## calcola lungo la linea del tubo: distesa in avanti, la testa alzata verso di te, la campana schiacciata dietro come un
## tappo di gelatina, le mani che si tirano avanti sulle pareti una alla volta, due nastri che strisciano avanti
## attaccati alla plastica e gli altri dietro. Niente esce mai da [constant R_MAX] dall'asse.
## In fondo allo scivolo ([constant Modo.APERTE]) è dritta, china in avanti, a braccia aperte.
##
## Si lavora nello spazio della mesh ferma (le pose "bind" della pelle): per ogni osso si dice dove va il suo pezzo di
## mesh, e la posa ne viene da sola.

enum Modo { TUBO, APERTE }

const R_MAX := 0.70
## Quote della mesh ferma (m): il collo e il perno della testa.
const Y_COLLO := 3.51
const DITA := ["pollice", "indice", "medio", "anulare", "mignolo"]
## I due nastri che strisciano avanti, attaccati alla parete; gli altri vanno indietro.
const AVANTI := [2, 5]
## I due tentacoli che le si incrociano sul petto, nella posa delle condotte («incombe»): a braccia aperte la coprono anche qui. Per ogni
## loro osso, dalla radice alla punta, il pezzo del busto che segue.
const SUL_PETTO := [1, 6]
const SEGUE := ["campana", "colonna_1", "colonna_1", "colonna_2", "petto", "colonna_2", "campana", "campana", "campana", "campana"]

var modo := Modo.TUBO
var binario: BinarioTubo
## Dove sta la sua testa lungo il tubo (m) e in quale pezzo del binario.
var s := 0.0
var pezzo := 1
## In avanti lungo il tubo (+1) o girata verso chi arriva (-1): in fondo guarda te che scendi.
var verso := 1.0
## La bracciata: fase (0-1 per giro), quanto allunga le mani (0-1) e lo scatto (0-1: tutte e due le mani avanti).
var fase := 0.0
var allungo := 1.0
var scatto := 0.0
## 0-1: chiude le mani sul viso (il getto).
var respinta := 0.0
## TUBO: quanto sta di lato (m, a sinistra): nel tubo accanto.
var fianco := 0.0
## Il canticchiare: la testa dondola.
var dondolo := 0.0
## APERTE: dove sta (il punto sotto il collo) e come è girata (Z verso chi guarda), quanto apre le braccia, quanto
## chiama con le dita e quanto stringe (l'abbraccio).
var posto := Transform3D.IDENTITY
var apertura := 1.0
var chiama := 0.0
var stringe := 0.0
## APERTE: quanto si sporge verso di te (0-1).
var protesa := 0.0
## APERTE: le mani guidate da fuori (il saluto alla grata): quanto (0-1), e per .L e .R polso, dita e dorso nel mondo.
var guida := 0.0
var guida_polso := [Vector3.ZERO, Vector3.ZERO]
var guida_dir := [Vector3.UP, Vector3.UP]
var guida_dorso := [Vector3.BACK, Vector3.BACK]
## Le dita piegate (rad per falange) per .L e .R, e l'indice destro teso (0-1).
var guida_dita := [0.1, 0.1]
var indica := 0.0
## APERTE: la campana spalancata come un ombrello (0-1).
var ombrello := 0.0
## APERTE: in posa per la foto ricordo (0-1): dritta, la testa piegata contro la tua.
var foto := 0.0
## APERTE: la testa in su (rad).
var testa_su := 0.0
var tempo := 0.0
## Dove guarda l'occhio (nel mondo).
var bersaglio := Vector3.ZERO
const OCCHIO_MAX := 0.55   # rad

var _sk: Skeleton3D
var _bind: Array[Transform3D] = []
var _genitore := PackedInt32Array()
var _nome: PackedStringArray = []
var _i := {}
var _catene: Array = []
var _d: Array[Transform3D] = []
var _incrocio := {}            # osso dei due tentacoli -> [osso del busto, dove sta rispetto a lui]


func _ready() -> void:
	_prepara()


func _prepara() -> bool:
	_sk = get_skeleton()
	if _sk == null:
		return false
	var n := _sk.get_bone_count()
	_bind.resize(n)
	_d.resize(n)
	for i in n:
		_nome.append(_sk.get_bone_name(i))
		_i[_nome[i]] = i
		_genitore.append(_sk.get_bone_parent(i))
		_bind[i] = _sk.get_bone_global_rest(i)
	# (le mesh stanno accanto allo scheletro, non sotto)
	var trovati := 0
	for m in _sk.get_parent().find_children("*", "MeshInstance3D", true, false):
		var pelle := (m as MeshInstance3D).skin
		if pelle == null:
			continue
		for k in pelle.get_bind_count():
			var o := pelle.get_bind_bone(k)
			if o < 0:
				o = _sk.find_bone(pelle.get_bind_name(k))
			if o >= 0:
				_bind[o] = pelle.get_bind_pose(k).affine_inverse()
				trovati += 1
	if trovati == 0:
		push_error("StrozzaTubo: nessuna pelle vicino allo scheletro")
	for t in range(1, 26):
		var c := PackedInt32Array()
		for k in range(1, 11):
			var o: int = _i.get("tentacolo_%02d_%02d" % [t, k], -1)
			if o >= 0:
				c.append(o)
		if not c.is_empty():
			_catene.append([t, c])
	_leggi_l_incrocio()
	# un osso tiene posizione, giro e scala: sotto la campana allargata a ombrello, che tira solo di lato, il busto diventava un terzo più largo e
	# i due tentacoli sul petto finivano a più di un metro. Si attaccano un gradino più su, dove restano com'è lei
	for nome: String in ["colonna_1"] + SUL_PETTO.map(func(t: int) -> String: return "tentacolo_%02d_01" % t):
		var o: int = _i[nome]
		var c := _genitore[o]
		_sk.set_bone_rest(o, _sk.get_bone_rest(c) * _sk.get_bone_rest(o))
		_sk.set_bone_parent(o, _genitore[c])
		_genitore[o] = _genitore[c]
	return true


## Dove stanno i due tentacoli sul petto: si legge una volta dalla clip, rispetto al busto.
func _leggi_l_incrocio() -> void:
	var a := (load(MedusaAffacciata.ANIMAZIONI_INSEGUIMENTO) as AnimationLibrary).get_animation(&"incombe")
	var locale: Array[Transform3D] = []
	for i in _nome.size():
		locale.append(_sk.get_bone_rest(i))
	for k in a.get_track_count():
		var o: int = _i.get(String(a.track_get_path(k).get_concatenated_subnames()), -1)
		if o < 0:
			continue
		if a.track_get_type(k) == Animation.TYPE_POSITION_3D:
			locale[o].origin = a.position_track_interpolate(k, 0.0)
		elif a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
			locale[o].basis = Basis(a.rotation_track_interpolate(k, 0.0))
	var pezzi: Array[Transform3D] = []
	for i in locale.size():
		if _genitore[i] >= 0:
			locale[i] = locale[_genitore[i]] * locale[i]
		pezzi.append(locale[i] * _bind[i].affine_inverse())
	for c: Array in _catene:
		if c[0] in SUL_PETTO:
			for k in (c[1] as PackedInt32Array).size():
				var b: int = _i[SEGUE[k]]
				_incrocio[c[1][k]] = [b, pezzi[b].affine_inverse() * pezzi[c[1][k]]]


func _process_modification_with_delta(_delta: float) -> void:
	if _sk == null and not _prepara():
		return
	if modo == Modo.TUBO and binario == null:
		return
	if modo == Modo.TUBO:
		_corpo_tubo()
	else:
		_corpo_aperte()
	_occhio()
	var inv := _sk.global_transform.affine_inverse()
	var glob: Array[Transform3D] = []
	glob.resize(_d.size())
	for i in _d.size():
		glob[i] = inv * _d[i] * _bind[i]
		var g := _genitore[i]
		_sk.set_bone_pose(i, glob[i] if g < 0 else glob[g].affine_inverse() * glob[i])


## L'occhio punta il bersaglio, al più OCCHIO_MAX fuori dal viso.
func _occhio() -> void:
	var o: int = _i["occhio"]
	var centro: Vector3 = _d[o] * _bind[o].origin
	var di := (_d[o].basis * _bind[o].basis.y).normalized()
	var df := (bersaglio - centro).normalized()
	var a := di.angle_to(df)
	if a < 0.001 or a > 3.0:
		return
	var asse := di.cross(df).normalized()
	_d[o] = _porta(_bind[o].origin, centro, Basis(asse, minf(a, OCCHIO_MAX)) * _d[o].basis)


## Il pezzo di mesh intorno a [param b] (spazio fermo) portato in [param dove], girato (e scalato) da [param r].
static func _porta(b: Vector3, dove: Vector3, r: Basis) -> Transform3D:
	return Transform3D(r, dove - r * b)


func _t(x: float) -> Basis:
	var f := binario.telaio(x, pezzo)
	return f if verso > 0.0 else Basis(-f.x, f.y, -f.z)


func _p(x: float, lato: float, su: float) -> Vector3:
	var f := _t(x)
	return _asse(x) + f.x * lato + f.y * su


func _asse(x: float) -> Vector3:
	return binario.punto(x, pezzo) - binario.telaio(x, pezzo).x * fianco


# --- nel tubo -------------------------------------------------------------------------------------------

func _corpo_tubo() -> void:
	var f := _t(s)
	var av := -f.z
	# sdraiata a pancia in giù: X della mesh a sinistra, Y (la testa) avanti, Z (il davanti) in basso
	var respiro := sin(tempo * 1.7)
	var bob := sin(fase * TAU) * 0.03
	for i in _d.size():
		var nome := _nome[i]
		if nome.begins_with("tentacolo") or nome.ends_with(".L") or nome.ends_with(".R"):
			continue
		var b := _bind[i].origin
		match nome:
			"testa", "mascella", "occhio":
				pass
			"collo":
				var fc := _t(s - 0.24 * verso)
				_d[i] = _porta(b, _p(s - 0.24 * verso, bob, -0.30), Basis(-fc.x, (fc.y - fc.z).normalized(), (-fc.z - fc.y).normalized()))
			_:
				var x := s - (0.38 + Y_COLLO - b.y) * verso
				var ft := _t(x)
				var prona := Basis(-ft.x, -ft.z, -ft.y)
				var su := -0.26
				if nome == "colonna_1" or nome == "colonna_2":
					su = -0.17
				if nome == "campana" or nome == "radice":
					su = 0.0
					# la campana riempie il tubo e si allunga: pompa a ogni bracciata
					var stretta := 0.88 + 0.03 * sin(fase * TAU * 2.0)
					prona = prona * Basis.from_scale(Vector3(stretta, 1.45 - 0.12 * sin(fase * TAU * 2.0), stretta))
					x = s - (0.38 + Y_COLLO - 2.69) * verso
				_d[i] = _porta(Vector3(0.0, b.y, 0.0) if su == 0.0 else b, _p(x, bob * 0.5, su), prona)
	# la testa: dritta, il viso avanti; dondola piano quando canticchia
	var it: int = _i["testa"]
	var gira := Basis(av, dondolo * 0.16 * sin(tempo * 2.4) + bob * 1.5) * Basis(f.x, 0.05 * respiro - 0.12 * scatto + 0.35 * respinta)
	var rt := gira * Basis(-f.x, f.y, av)
	_d[it] = _porta(_bind[it].origin, _p(s - (0.06 - 0.10 * scatto) * verso, bob, -0.33), rt)
	for nome in ["mascella", "occhio"]:
		_d[_i[nome]] = _d[it]
	for lato in [1, -1]:
		_braccio_tubo(lato)
	for c in _catene:
		_nastro_tubo(int(c[0]), c[1])


func _braccio_tubo(lato: int) -> void:
	# (mesh .L = +X, che nel tubo sta alla sua sinistra: -x del telaio)
	var suf := ".L" if lato > 0 else ".R"
	var u := fposmod(fase + (0.0 if lato > 0 else 0.5), 1.0)
	var avanti: float
	var stacco := 0.0
	if u < 0.68:
		avanti = lerpf(0.52, -0.02, smoothstep(0.0, 1.0, u / 0.68))
	else:
		var k := (u - 0.68) / 0.32
		avanti = lerpf(-0.02, 0.52, smoothstep(0.0, 1.0, k))
		stacco = sin(k * PI)
	avanti = lerpf(0.15, avanti, allungo)
	avanti = lerpf(avanti, 0.62, scatto)
	var x := s + avanti * verso
	var f := _t(x)
	# una mano più alta e una più bassa sulla parete
	var a := (1.95 if lato > 0 else 1.45) + 0.18 * sin(fase * TAU + lato)
	var rad := f.x * (-lato * sin(a)) - f.y * cos(a)
	var r := 0.655 - 0.17 * stacco
	var polso := _asse(x) + rad * r
	var su_parete := (f.y - rad * f.y.dot(rad)).normalized()
	var dir := (-f.z * 0.92 + su_parete * 0.25).normalized()
	if respinta > 0.0:
		# le mani tornano davanti al viso
		var viso := _p(s + 0.42 * verso, -lato * 0.16, 0.0)
		polso = polso.lerp(viso, respinta)
		dir = dir.slerp((_t(s).y * 0.9 + _t(s).x * lato * 0.35).normalized(), respinta).normalized()
		rad = rad.slerp(_t(s).z, respinta).normalized()
	_braccio(suf, polso, -f.x * lato * 0.8 - f.y * 0.5, dir, -rad, 0.10 + 0.35 * stacco, 0.30, true)


## Il braccio a due ossa: [param polso] nel mondo, [param polo] dove punta il gomito, [param dir] le dita, [param dorso]
## il dorso della mano; [param piega] le dita piegate (rad per falange), [param apre] quanto si aprono a ventaglio.
func _braccio(suf: String, polso: Vector3, polo: Vector3, dir: Vector3, dorso: Vector3, piega: float, apre: float, nel_tubo := false) -> void:
	var ip: int = _i["petto"]
	var ic: int = _i["clavicola" + suf]
	var ib: int = _i["braccio" + suf]
	var ia: int = _i["avambraccio" + suf]
	var im: int = _i["mano" + suf]
	_d[ic] = _d[ip]
	var spalla: Vector3 = _d[ip] * _bind[ib].origin
	var scala := _d[ip].basis.get_scale().x
	var l1 := _bind[ib].origin.distance_to(_bind[ia].origin) * scala
	var l2 := _bind[ia].origin.distance_to(_bind[im].origin) * scala
	var v := polso - spalla
	var dist := v.length()
	# (se non ci arriva la spalla la segue: è di gelatina)
	if dist > (l1 + l2) * 0.98:
		spalla = polso - v / dist * (l1 + l2) * 0.98
		dist = (l1 + l2) * 0.98
		_d[ic] = _porta(_bind[ib].origin, spalla, _d[ip].basis)
	dist = maxf(dist, absf(l1 - l2) + 0.02)
	var dv := (polso - spalla).normalized()
	var c := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var perp := (polo - dv * polo.dot(dv)).normalized()
	var gomito := spalla + dv * l1 * c + perp * l1 * sqrt(1.0 - c * c)
	if nel_tubo:
		# il gomito non buca la plastica
		var x := s - 0.1 * verso
		var asse := _asse(x)
		var t := binario.tangente(x, pezzo)
		var o := gomito - asse
		o -= t * o.dot(t)
		if o.length() > 0.66:
			gomito -= o * (1.0 - 0.66 / o.length())
	_d[ib] = _tira(ib, ia, _d[ic].basis, spalla, gomito)
	_d[ia] = _tira(ia, im, _d[ib].basis.orthonormalized() * scala, gomito, polso)
	# la mano: Y dell'osso lungo le dita, Z sul dorso
	dorso = (dorso - dir * dorso.dot(dir)).normalized()
	var bm := Basis(dir.cross(dorso), dir, dorso)
	_d[im] = _porta(_bind[im].origin, polso, bm * _bind[im].basis.orthonormalized().inverse() * scala)
	var sx := 1.0 if suf == ".L" else -1.0
	for k in 5:
		var nome: String = DITA[k]
		var i1: int = _i[nome + "_1" + suf]
		var base: Vector3 = _d[im] * _bind[i1].origin
		# il ventaglio: il pollice largo, le altre dita a raggiera
		var ang := (0.95 if k == 0 else (k - 2.4) * -0.28 * (apre / 0.30)) * sx
		var dd := dir.rotated(dorso, -ang)
		var pg := piega * (0.5 if k == 0 else 1.0)
		if indica > 0.0 and suf == ".R":
			pg = lerpf(pg, 0.0 if k == 1 else 1.15, indica)
		# (ogni dito a modo suo: chiama con le dita, una dopo l'altra)
		if chiama > 0.0 and k > 0:
			pg += chiama * 0.75 * (0.5 + 0.5 * sin(tempo * 5.0 - k * 0.7))
		var asse_p := dorso.cross(dd).normalized()
		for j in 3:
			var o: int = _i["%s_%d%s" % [nome, j + 1, suf]]
			dd = dd.rotated(asse_p, -pg if j > 0 else -pg * 0.5)
			var z := (dorso - dd * dorso.dot(dd)).normalized()
			var bd := Basis(dd.cross(z), dd, z)
			_d[o] = _porta(_bind[o].origin, base, bd * _bind[o].basis.orthonormalized().inverse() * scala)
			if j < 2:
				base = _d[o] * _bind[_i["%s_%d%s" % [nome, j + 2, suf]]].origin


## Il pezzo dell'osso [param a] teso da [param da] a [param fino] (dove comincia l'osso [param b]), col giro minimo da
## [param base].
func _tira(a: int, b: int, base: Basis, da: Vector3, fino: Vector3) -> Transform3D:
	var di := (base * (_bind[b].origin - _bind[a].origin)).normalized()
	var df := (fino - da).normalized()
	return _porta(_bind[a].origin, da, Basis(Quaternion(di, df)) * base)


func _nastro_tubo(t: int, c: PackedInt32Array) -> void:
	var ra := _bind[c[0]].origin
	var ang0 := atan2(ra.x, -ra.z)              # intorno alla campana
	var davanti := AVANTI.has(t)
	var xr := s - (0.38 + Y_COLLO - 2.69 + 0.30) * verso
	var x := xr
	var punti := PackedVector3Array()
	for k in c.size() + 1:
		var a := ang0 + sin(tempo * 1.1 + t * 1.7 + k * 0.55) * 0.10 * k * 0.35
		if davanti:
			# avanti: esce dalla campana, si apre sulla parete e striscia fin davanti alla testa. Mai sul fondo (l'acqua) né
			# davanti al viso
			a = _angolo_avanti(t) + sin(tempo * 1.3 + t * 2.1 + k * 0.6) * 0.07 * minf(k, 3.0)
		var r := lerpf(0.52 if davanti else 0.40, 0.752 if davanti else R_MAX - 0.03, smoothstep(0.0, 1.5, k))
		var fx := _t(x)
		punti.append(_asse(x) + (fx.x * sin(a) - fx.y * cos(a)) * r)
		if k < c.size():
			var seg := 0.38 if k + 1 >= c.size() else _bind[c[k]].origin.distance_to(_bind[c[k + 1]].origin)
			x += seg * (0.97 if davanti else -0.97) * verso
	for k in c.size():
		var o := c[k]
		var df := (punti[k + 1] - punti[k]).normalized()
		var fx := _t(xr)
		# la faccia larga del nastro sulla parete
		var asse := _asse(xr if k == 0 else _s_di(punti[k], xr, davanti, k))
		var fuori := (punti[k] - asse)
		fuori = (fuori - df * fuori.dot(df)).normalized()
		var y0 := _bind[o].basis.y.normalized()
		var rag := Vector3(ra.x, 0.0, ra.z).normalized()
		rag = (rag - y0 * rag.dot(y0)).normalized()
		var da := Basis(y0.cross(rag), y0, rag)
		# (davanti più stretti: devono lasciar vedere il viso)
		var largo := lerpf(0.75, 0.22, minf(k / 8.0, 1.0)) * (1.0 + 0.25 * sin(k * 1.9 + t)) if davanti else 0.8
		var a_ := Basis(df.cross(fuori) * largo, df, fuori * largo)
		_d[o] = _porta(_bind[o].origin, punti[k], a_ * da.inverse())


func _s_di(_punto: Vector3, xr: float, davanti: bool, k: int) -> float:
	return xr + k * 0.37 * verso * (1.0 if davanti else -1.0)


## I due nastri davanti: uno a destra in alto, uno a sinistra.
func _angolo_avanti(t: int) -> float:
	var k := AVANTI.find(t)
	return [2.2, 4.75][k]


# --- in fondo, a braccia aperte -------------------------------------------------------------------------

func _corpo_aperte() -> void:
	var f := posto.basis              # x a destra di lei (mesh +X), y in alto, z verso chi guarda
	var perno := Vector3(0.0, 2.69, 0.0)
	var respiro := sin(tempo * 1.5)
	for i in _d.size():
		var b := _bind[i].origin
		var nome := _nome[i]
		if nome.begins_with("tentacolo"):
			continue
		# china in avanti dalla vita: più si sale più ci si piega
		var k := smoothstep(2.5, 3.6, b.y)
		var piega := Basis(Vector3.RIGHT, (0.34 + 0.02 * respiro) * k * (1.0 - foto * 0.35))
		if nome == "campana" and ombrello > 0.0:
			piega = piega * Basis.from_scale(Vector3(1.0 + 0.95 * ombrello, 1.0 - 0.18 * ombrello, 1.0 + 0.95 * ombrello))
		_d[i] = posto * _porta(perno, perno + Vector3(0.0, 0.012 * respiro, 0.0), piega)
	var it: int = _i["testa"]
	var collo: Vector3 = _d[_i["collo"]] * _bind[it].origin
	# la testa si raddrizza verso di te e si piega di lato, come si fa coi piccoli
	var rt := f * Basis(Vector3.BACK, lerpf(0.30 + 0.05 * sin(tempo * 1.1), -0.26, foto)) * Basis(Vector3.RIGHT, 0.04 - testa_su)
	_d[it] = _porta(_bind[it].origin, collo, rt)
	for nome in ["mascella", "occhio"]:
		_d[_i[nome]] = _d[it]
	for lato in [1.0, -1.0]:
		var suf := ".L" if lato > 0.0 else ".R"
		var spalla: Vector3 = posto.affine_inverse() * (_d[_i["petto"]] * _bind[_i["braccio" + suf]].origin)
		# da lontano deve stare tutta nel tondo della bocca: gomiti larghi, mani alte; da vicino si apre verso di te
		var onda := 0.04 * sin(tempo * 1.5 + lato)
		var largo := Vector3(0.66 * lato, 0.44 + onda, 0.30).lerp(Vector3(0.78 * lato, 0.24 + onda, 0.60), protesa)
		var stretto := Vector3(0.02 * lato, -0.02, 0.95)
		var chiuso := Vector3(0.20 * lato, -0.35, 0.45)
		var m := chiuso.lerp(largo, apertura).lerp(stretto, stringe)
		var dir := Vector3(0.62 * lato, 0.72, 0.25).lerp(Vector3(0.72 * lato, 0.40, 0.55), protesa).lerp(Vector3(-0.8 * lato, 0.1, 0.5), stringe).normalized()
		# i palmi verso di te, un poco in su
		var dorso := Vector3(0.30 * lato, 0.10, -0.90).lerp(Vector3(0.5 * lato, 0.0, 0.8), stringe).normalized()
		var g := 0 if lato > 0.0 else 1
		var pw: Vector3 = (posto * (spalla + m)).lerp(guida_polso[g], guida)
		var dw: Vector3 = (f * dir).lerp(guida_dir[g], guida).normalized()
		var ow: Vector3 = (f * dorso).lerp(guida_dorso[g], guida).normalized()
		_braccio(suf, pw, f * Vector3(1.0 * lato, -0.35, 0.1), dw, ow, lerpf(0.10, guida_dita[g], guida), 0.34)
	# i tentacoli pendono e fluttuano
	var id: int = _i["campana"]
	for c in _catene:
		var ossa: PackedInt32Array = c[1]
		var t := int(c[0])
		if t in SUL_PETTO:
			for o in ossa:
				var segue: Transform3D = _d[_incrocio[o][0]]
				var qui: Transform3D = _incrocio[o][1]
				# (la campana aperta a ombrello li porta con sé, senza allargarli)
				_d[o] = _porta(_bind[o].origin, segue * qui * _bind[o].origin, segue.basis.orthonormalized() * qui.basis)
			continue
		var d: Transform3D = _d[id]
		for k in ossa.size():
			var o := ossa[k]
			var ond := 0.045 * minf(k, 4.0)
			var giro := Basis(Vector3.RIGHT, sin(tempo * 0.9 + t * 1.3 + k * 0.7) * ond) * Basis(Vector3.BACK, cos(tempo * 0.7 + t * 2.1 + k * 0.6) * ond)
			var qui: Vector3 = d * _bind[o].origin
			d = _porta(_bind[o].origin, qui, d.basis.orthonormalized() * giro)
			_d[o] = d
