class_name StradaFalsi
extends Node3D
## La strada dei disegni falsi: la pianta (4 x 9 celle, risalita_fiume.md 10), dove stanno i fogli e che cosa succede a chi sbaglia.
## I muri, la griglia e l'acqua li fa la scena: li chiede a [method muri] e a [method buche]. Coordinate della zona del fiume.
##
## Sbagliare non è un vicolo: è un anello che passa sul bordo di una buca e rientra prima dello stesso incrocio, dove un foglio è cambiato.
## La quinta che chiude il rientro si apre, alle spalle, quando si è arrivati all'incrocio: prima si vede una strada sola.

## La quinta di rientro dell'anello [param n] si apre, una volta sola: nessuno la sta guardando.
signal quinta(n: int)
## È sul bordo della buca dell'incrocio [param n].
signal sbagliato(n: int)
## Chi gioca è appena entrato in questa cella.
signal entrato(dove: Vector2i)
## È uscito in fondo alla colonna A, verso la porta.
signal uscito

const ORIGINE := Vector2(-41.0, -5.5)
const LATO := Vector2(10.35 / 4.0, 23.1 / 9.0)
const COLONNE := 4
const RIGHE := 9
## Larghezza dei varchi fra due celle, e quota del centro dei fogli.
const VARCO := 1.40
const ALTEZZA_FOGLI := 1.15
## La strada giusta, cella per cella (colonna 0-3 = A-D, riga 1-9 da sud a nord).
const GIUSTA: Array[Vector2i] = [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6),
	Vector2i(3, 7), Vector2i(3, 8), Vector2i(2, 8), Vector2i(2, 9), Vector2i(1, 9), Vector2i(0, 9), Vector2i(0, 8), Vector2i(0, 7), Vector2i(0, 6),
	Vector2i(0, 5), Vector2i(0, 4), Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1)]
## Gli incroci: la cella, l'anello sbagliato (la seconda cella è quella della buca) e dove rientra.
const INCROCI := {
	1: {"cella": Vector2i(2, 2), "anello": [Vector2i(3, 2), Vector2i(3, 1)], "rientro": Vector2i(2, 1)},
	2: {"cella": Vector2i(2, 4), "anello": [Vector2i(1, 4), Vector2i(1, 3)], "rientro": Vector2i(2, 3)},
	3: {"cella": Vector2i(3, 6), "anello": [Vector2i(2, 6), Vector2i(2, 5)], "rientro": Vector2i(3, 5)},
	4: {"cella": Vector2i(2, 8), "anello": [Vector2i(2, 7)], "rientro": Vector2i(3, 7)},
}
## Il bambino col cubo, dietro la grata del quarto incrocio.
const CUBO := Vector2i(1, 8)
## [incrocio]: verso della parete dei fogli (dove guarda chi arriva), posto del vero e del falso lungo la parete (+ a destra di chi guarda).
const FOGLI := {1: [Vector2i(0, 1), -0.99, 0.97], 2: [Vector2i(0, 1), 0.55, -0.55], 3: [Vector2i(0, 1), -0.99, -0.99], 4: [Vector2i(-1, 0), 0.97, -0.97]}

var falsi: DisegniFalsi
var dove := Vector2i(-1, -1)
var _aperte := {}
var _volute := {}
var _anello := 0
var _buca := 0


static func centro(c: Vector2i) -> Vector3:
	return Vector3(ORIGINE.x + (c.x + 0.5) * LATO.x, 0.0, ORIGINE.y - (c.y - 0.5) * LATO.y)


static func cella(p: Vector3) -> Vector2i:
	var c := Vector2i(floori((p.x - ORIGINE.x) / LATO.x), floori((ORIGINE.y - p.z) / LATO.y) + 1)
	return c if c.x >= 0 and c.x < COLONNE and c.y >= 1 and c.y <= RIGHE else Vector2i(-1, -1)


static func celle() -> Array[Vector2i]:
	var out := GIUSTA.duplicate()
	for n: int in INCROCI:
		for c: Vector2i in INCROCI[n].anello:
			out.append(c)
	return out


## Che cosa c'è fra due celle vicine: &"varco", &"quinta" (il rientro, con l'incrocio in [method quinta_di]), &"grata" o &"muro".
static func fra(a: Vector2i, b: Vector2i) -> StringName:
	for i in GIUSTA.size() - 1:
		if _coppia(a, b, GIUSTA[i], GIUSTA[i + 1]):
			return &"varco"
	for n: int in INCROCI:
		var prima: Vector2i = INCROCI[n].cella
		for c: Vector2i in INCROCI[n].anello:
			if _coppia(a, b, prima, c):
				return &"varco"
			prima = c
		if _coppia(a, b, prima, INCROCI[n].rientro):
			return &"quinta"
	if _coppia(a, b, CUBO, INCROCI[4].cella):
		return &"grata"
	# si entra da sud nella prima cella e si esce a sud dall'ultima
	if _coppia(a, b, GIUSTA[0], GIUSTA[0] - Vector2i(0, 1)) or _coppia(a, b, GIUSTA[-1], GIUSTA[-1] - Vector2i(0, 1)):
		return &"varco"
	return &"muro"


static func _coppia(a: Vector2i, b: Vector2i, c: Vector2i, d: Vector2i) -> bool:
	return (a == c and b == d) or (a == d and b == c)


## I lati delle celle, ognuno una volta: {centro, lungo (m), per_x (corre lungo x), tipo, incrocio}.
static func muri() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var visti := {}
	var tutte := celle()
	tutte.append(CUBO)
	for c in tutte:
		for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var d := c + v
			var chiave := [mini(c.x, d.x), mini(c.y, d.y), v.x != 0]
			if visti.has(chiave):
				continue
			visti[chiave] = true
			out.append({"centro": (centro(c) + centro(d)) * 0.5, "lungo": LATO.y if v.x != 0 else LATO.x, "per_x": v.x == 0,
					"tipo": fra(c, d), "incrocio": quinta_di(c, d)})
	return out


static func quinta_di(a: Vector2i, b: Vector2i) -> int:
	for n: int in INCROCI:
		if _coppia(a, b, INCROCI[n].anello[-1], INCROCI[n].rientro):
			return n
	return 0


## Le buche nella griglia: {incrocio, centro, misura}. Stanno nell'angolo opposto ai due varchi: si passa sul bordo, mai sopra.
static func buche() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: int in INCROCI:
		var a: Array = INCROCI[n].anello
		var c: Vector2i = a[-1]
		var prima: Vector2i = a[-2] if a.size() > 1 else INCROCI[n].cella
		var via: Vector2i = (prima - c) + ((INCROCI[n].rientro as Vector2i) - c)
		var m := Vector2(1.0, 1.0)
		var p := centro(c) - Vector3(via.x * (LATO.x * 0.5 - m.x * 0.5 - 0.15), 0.0, -via.y * (LATO.y * 0.5 - m.y * 0.5 - 0.15))
		out.append({"incrocio": n, "centro": p, "misura": m})
	return out


## Dove sta un foglio dell'incrocio [param n]: origine sulla mezzeria della parete, +Z verso chi guarda. [param mezzo]: mezzo spessore del muro.
static func posto(n: int, vero: bool, mezzo := 0.04) -> Transform3D:
	var f: Array = FOGLI[n]
	var v: Vector2i = f[0]
	var c := centro(INCROCI[n].cella)
	var fuori := Vector3(-v.x, 0.0, v.y)
	var base := Basis(Vector3.UP, atan2(fuori.x, fuori.z))
	var mezza_cella := LATO.x * 0.5 if v.x != 0 else LATO.y * 0.5
	return Transform3D(base, c - fuori * (mezza_cella - mezzo) + base.x * float(f[1] if vero else f[2]) + Vector3.UP * ALTEZZA_FOGLI)


## Mette i fogli. [param boccaporti]: incrocio -> Node3D, i punti d'uscita di lei. [param posti]: incrocio -> [vero, falso], i Node3D dove
## vanno i fogli; senza, [method posto].
func prepara(acqua: AcquaDiLei, boccaporti: Dictionary, posti := {}) -> void:
	falsi = DisegniFalsi.new()
	falsi.name = "Falsi"
	falsi.acqua = acqua
	add_child(falsi)
	for n: int in INCROCI:
		var p: Array[Transform3D] = [global_transform * posto(n, true), global_transform * posto(n, false)]
		if posti.has(n):
			p = [(posti[n][0] as Node3D).global_transform, (posti[n][1] as Node3D).global_transform]
		falsi.incrocio(n, p[0], p[1], boccaporti.get(n) as Node3D)


func _physics_process(_delta: float) -> void:
	var g := GameState.player
	if g and is_instance_valid(g):
		passo(to_local(g.global_position))


## Chi gioca è in [param p] (coordinate della zona).
func passo(p: Vector3) -> void:
	var c := cella(p)
	if c != dove:
		var prima := dove
		dove = c
		_cambia(prima, c)
	for n: int in _volute:
		if not _aperte.get(n, false) and not Vista.vede_scatola(_scatola_quinta(n)):
			_aperte[n] = true
			quinta.emit(n)
	# il foglio cambia appena non lo si vede, dalla buca in poi
	if _buca > 0 and falsi:
		falsi.tornato(_buca)
		if not falsi.incroci[_buca].da_cambiare:
			_buca = 0


func _cambia(prima: Vector2i, c: Vector2i) -> void:
	if c == Vector2i(-1, -1):
		if prima == GIUSTA[-1]:
			uscito.emit()
		return
	entrato.emit(c)
	for n: int in INCROCI:
		var i: Dictionary = INCROCI[n]
		var anello: Array = i.anello
		if c == i.cella:
			_volute[n] = true
			_anello = 0
		if prima == i.cella and c == anello[0]:
			_anello = n
		if _anello == n and c == anello[-1]:
			_anello = 0
			_buca = n
			sbagliato.emit(n)
			if falsi:
				falsi.entrato_sbagliato(n)


func _scatola_quinta(n: int) -> AABB:
	var a := centro(INCROCI[n].anello[-1])
	var b := centro(INCROCI[n].rientro)
	var per_x := absf(a.z - b.z) > 0.1
	var m := Vector3(LATO.x if per_x else 0.2, 2.7, 0.2 if per_x else LATO.y)
	return global_transform * AABB((a + b) * 0.5 - Vector3(m.x, 0.0, m.z) * 0.5, m)
