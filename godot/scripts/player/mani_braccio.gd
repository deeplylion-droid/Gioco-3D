class_name BraccioMano
extends Node3D
## Un braccio del giocatore: spalla, gomito, polso (due ossa, soluzione esatta) e cinque dita.
## Si posa a mano ogni fotogramma, senza SkeletonModifier3D: la posa letta è sempre quella disegnata.
## La cornice della mano, uguale per le due mani: origine nel polso, -Z verso le dita, +Y il dorso. Per la sinistra il
## pollice sta a +X, per la destra a -X.
## Tutte le trasformazioni sono nello spazio di questo nodo (la camera), se non è scritto «mondo».

const L_BRACCIO := 0.28
const L_AVAMBRACCIO := 0.255
const PORTATA := 0.522
## Di quanto il busto si può sporgere (m) senza che la spalla entri nella vista.
const SPORGE_SEMPRE := 0.06
const DITA: Array[StringName] = [&"pollice", &"indice", &"medio", &"anulare", &"mignolo"]
## Le dita non si muovono insieme: ognuna parte un po' dopo e con la sua molla.
const RITARDO := [0.030, 0.0, 0.012, 0.026, 0.040]
const FREQ := [4.6, 5.4, 5.0, 4.6, 4.2]

var sinistra := true
var skel: Skeleton3D
var spalla := Vector3(0.19, -0.23, 0.04)
## Verso dove guarda il gomito.
var polo := Vector3(0.5, -1.0, 0.25)
## Dove sta il polso adesso (nello spazio di questo nodo) e la rotazione della mano.
var polso := Transform3D.IDENTITY
## Le dita: i numeri di adesso e la meta.
var dita := PackedFloat32Array()
var dita_meta := PackedFloat32Array()
## Quanto le dita sono svelte (1 = normale).
var svelte := 1.0
## Tremito delle dita (0-1) e quanto sono immerse o fredde.
var tremito := 0.0
## Gradi in più (o in meno) per dito: la presa che si stringe o cede (PauraMani).
var stringe := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
## 0-1: l'indice tira il grilletto.
var grilletto := 0.0
## Il gomito e la spalla veri dell'ultimo fotogramma (per le prove).
var gomito := Vector3.ZERO
var spalla_vera := Vector3.ZERO
## Vero se il bersaglio è troppo lontano e la mano si è fermata prima.
var corto := false
## Le tangenti di mezzo campo visivo, orizzontale e verticale (le aggiorna Corpo: il campo si cambia dalle opzioni).
var campo := Vector2(1.38, 0.78)

var _vel := PackedFloat32Array()
var _cambio := PackedFloat32Array()
var _meta_vera := PackedFloat32Array()
var _ossa := {}
var _rest := {}
var _rest_g := {}
var _t := 0.0


func prepara(modello: Node3D, a_sinistra: bool) -> void:
	sinistra = a_sinistra
	add_child(modello)
	skel = modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# lo scheletro sta nell'origine di questo nodo, qualunque cosa ci abbia messo l'importatore
	var n: Node = skel
	while n != self:
		(n as Node3D).transform = Transform3D.IDENTITY
		n = n.get_parent()
	for i in skel.get_bone_count():
		var nome := StringName(skel.get_bone_name(i))
		_ossa[nome] = i
		_rest[nome] = skel.get_bone_rest(i)
		_rest_g[nome] = skel.get_bone_global_rest(i)
	if not sinistra:
		spalla.x = absf(spalla.x)
		polo.x = absf(polo.x)
	else:
		spalla.x = -absf(spalla.x)
		polo.x = -absf(polo.x)
	dita = PoseMani.posa(&"riposo").duplicate()
	dita_meta = dita.duplicate()
	_meta_vera = dita.duplicate()
	_vel.resize(PoseMani.NUMERI)
	_cambio.resize(5)


func osso(nome: StringName) -> int:
	return _ossa.get(nome, -1)


func posa(nome: StringName) -> void:
	posa_numeri(PoseMani.posa(nome))


func posa_numeri(p: PackedFloat32Array) -> void:
	if p == dita_meta:
		return
	dita_meta = p.duplicate()
	for k in 5:
		_cambio[k] = RITARDO[k]


## Mette subito le dita nella posa (inizio di una scena).
func posa_subito(nome: StringName) -> void:
	dita_meta = PoseMani.posa(nome).duplicate()
	dita = dita_meta.duplicate()
	_meta_vera = dita.duplicate()
	_vel.fill(0.0)


func _dita(dt: float) -> void:
	_t += dt
	for n in PoseMani.NUMERI:
		var k := 0 if n < 5 else 1 + (n - 5) / 4
		if _cambio[k] <= 0.0:
			_meta_vera[n] = dita_meta[n]
		# molla quasi critica: la punta arriva un filo dopo la nocca
		var falange := (n if n > 0 else 0) if k == 0 else (n - 5) % 4
		var w: float = TAU * FREQ[k] * svelte * (1.0 - 0.07 * falange)
		var z := 0.82
		var wd := w * sqrt(1.0 - z * z)
		var e := exp(-z * w * dt)
		var d := dita[n] - _meta_vera[n]
		var b := (_vel[n] + d * z * w) / wd
		var c := cos(wd * dt)
		var s := sin(wd * dt)
		dita[n] = _meta_vera[n] + (d * c + b * s) * e
		_vel[n] = ((b * wd - d * z * w) * c - (d * wd + b * z * w) * s) * e
	for k in 5:
		_cambio[k] = maxf(0.0, _cambio[k] - dt * svelte)


func passo(dt: float) -> void:
	_dita(dt)
	_risolvi()


## La bocca della manica (13 cm attorno alla spalla) entrerebbe nella vista.
func _si_vede(q: Vector3) -> bool:
	return q.z < -0.02 and absf(q.y) < campo.y * -q.z + 0.13 and absf(q.x) < campo.x * -q.z + 0.13


func _risolvi() -> void:
	if skel == null:
		return
	var b := polso.origin
	corto = false
	# la spalla non si vede mai: se il bersaglio è lontano il busto si sporge
	var s := spalla
	var v := b - s
	if v.length() > PORTATA:
		s = b - v.normalized() * PORTATA
		# oltre si vedrebbe la manica aperta: la mano resta indietro finché il corpo non ci arriva
		var quanto := s.distance_to(spalla)
		if quanto > SPORGE_SEMPRE and _si_vede(s):
			corto = true
			var dir_ := v.normalized()
			var ok := SPORGE_SEMPRE
			for i in 8:
				var m := (ok + quanto) * 0.5
				if _si_vede(spalla + dir_ * m):
					quanto = m
				else:
					ok = m
			s = spalla + dir_ * ok
			b = s + dir_ * PORTATA
	elif v.length() < 0.10:
		s = b - (v.normalized() if v.length() > 0.001 else Vector3.FORWARD) * 0.10
	spalla_vera = s
	v = b - s
	var d := v.length()
	var dir := v / d
	var a := (L_BRACCIO * L_BRACCIO - L_AVAMBRACCIO * L_AVAMBRACCIO + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, L_BRACCIO * L_BRACCIO - a * a))
	var p := polo - dir * polo.dot(dir)
	if p.length() < 0.001:
		p = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	gomito = s + dir * a + p.normalized() * h
	# il rollio dell'avambraccio segue la mano per metà: il resto lo fa l'osso di torsione
	var dorso := polso.basis.y.normalized()
	var su_av := _proietta(dorso, (b - gomito).normalized(), p)
	var su_br := _proietta(su_av, (gomito - s).normalized(), p)
	var g_br := _base_osso(s, (gomito - s).normalized(), su_br)
	var neutro := _proietta(-p.normalized() * 0.4 + su_av, (b - gomito).normalized(), p)
	var g_av := _base_osso(gomito, (b - gomito).normalized(), neutro)
	skel.set_bone_pose_position(_ossa[&"braccio"], g_br.origin)
	skel.set_bone_pose_rotation(_ossa[&"braccio"], g_br.basis.get_rotation_quaternion())
	_metti(&"avambraccio", g_br, g_av)
	var meta: Vector3 = g_av * ((_rest[&"torsione"] as Transform3D).origin)
	var g_to := _base_osso(meta, (b - gomito).normalized(), su_av)
	_metti(&"torsione", g_av, g_to)
	var g_ma := Transform3D(polso.basis.orthonormalized() * (_rest_g[&"mano"] as Transform3D).basis, b)
	_metti(&"mano", g_av, g_ma)
	var seg := 1.0 if sinistra else -1.0
	for k in 5:
		var tr := 0.0
		var st := stringe[k]
		if tremito > 0.0:
			tr = tremito * (sin(_t * TAU * (8.6 + k * 0.35) + k * 1.9) * 1.5 + sin(_t * TAU * 11.3 + k * 2.7) * 0.7)
		if k == 0:
			_ruota(&"pollice_1", Vector3(-dita[0] - tr * 0.5 - st * 0.4, dita[2] * seg, dita[1] * seg))
			_ruota(&"pollice_2", Vector3(-dita[3] - st * 0.5, 0.0, 0.0))
			_ruota(&"pollice_3", Vector3(-dita[4], 0.0, 0.0))
		else:
			var i := 5 + (k - 1) * 4
			var nome: String = DITA[k]
			if k == 1 and grilletto > 0.0:
				_ruota(&"indice_1", Vector3(-dita[i] - 4.0 * grilletto, 0.0, dita[i + 1] * seg))
				_ruota(&"indice_2", Vector3(-dita[i + 2] - 17.0 * grilletto, 0.0, 0.0))
				_ruota(&"indice_3", Vector3(-dita[i + 3] - 9.0 * grilletto, 0.0, 0.0))
				continue
			_ruota(StringName(nome + "_1"), Vector3(-dita[i] - tr - st * 0.5, 0.0, dita[i + 1] * seg))
			_ruota(StringName(nome + "_2"), Vector3(-dita[i + 2] - tr * 0.6 - st, 0.0, 0.0))
			_ruota(StringName(nome + "_3"), Vector3(-dita[i + 3], 0.0, 0.0))


func _ruota(nome: StringName, gradi: Vector3) -> void:
	var r: Transform3D = _rest[nome]
	var q := Basis(Vector3.BACK, deg_to_rad(gradi.z)) * Basis(Vector3.UP, deg_to_rad(gradi.y)) * Basis(Vector3.RIGHT, deg_to_rad(gradi.x))
	skel.set_bone_pose_rotation(_ossa[nome], (r.basis * q).get_rotation_quaternion())


func _metti(nome: StringName, padre: Transform3D, globale: Transform3D) -> void:
	var l := padre.affine_inverse() * globale
	skel.set_bone_pose_position(_ossa[nome], l.origin)
	skel.set_bone_pose_rotation(_ossa[nome], l.basis.get_rotation_quaternion())


static func _proietta(v: Vector3, asse: Vector3, riserva: Vector3) -> Vector3:
	var q := v - asse * v.dot(asse)
	if q.length() < 0.05:
		q = riserva - asse * riserva.dot(asse)
	return q.normalized() if q.length() > 0.0001 else asse.cross(Vector3.RIGHT).normalized()


## Le ossa del braccio hanno +Y lungo l'osso e +Z verso il dorso.
static func _base_osso(o: Vector3, asse: Vector3, su: Vector3) -> Transform3D:
	var x := asse.cross(su).normalized()
	return Transform3D(Basis(x, asse, x.cross(asse).normalized()), o)


## La punta di un dito, nello spazio di questo nodo (prove, impronte, gocce).
func punta(k: int) -> Vector3:
	var g := skel.get_bone_global_pose(_ossa[StringName(String(DITA[k]) + "_3")])
	return g * Vector3(0.0, 0.021, 0.0)


func centro_palmo() -> Vector3:
	return polso * Vector3(0.0, -0.012, -0.055)
