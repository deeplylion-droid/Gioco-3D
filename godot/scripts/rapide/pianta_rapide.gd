class_name PiantaRapide
extends RefCounted
## La pianta delle rapide (assets/rapide/pianta.json, scritta da assets_src/rapide/pianta.py): la stessa per la roccia, per il
## gioco e per i test. Tutto in coordinate R: origine sulla soglia della porta, x est, z sud, y su.

const FILE := "res://assets/rapide/pianta.json"
## Dove sta R nella sala principale (senza rotazione).
const ORIGINE := Vector3(9.4, -5.425, 52.96)

## Quanto sale la mano sopra il pelo, sulla riva di una pozza (m).
const ALTA := 1.0

static var _d := {}


static func dati() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _d


static func centro() -> Vector2:
	return Vector2(dati()["C"][0], dati()["C"][1])


## Il punto ad angolo [param gradi] e raggio [param r] attorno al vulcano.
static func pol(gradi: float, r: float, y := 0.0) -> Vector3:
	var c := centro()
	return Vector3(c.x + r * cos(deg_to_rad(gradi)), y, c.y + r * sin(deg_to_rad(gradi)))


## I punti di una strada (CUBO, ALTA, BASSA, GOLA) coi piedi a terra.
static func strada(nome: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in dati()[nome]:
		out.append(Vector3(q["p"][0], q["y"], q["p"][1]))
	return out


## Lo scoglio [param nome]: la sua cima.
static func scoglio(nome: String) -> Vector3:
	for s in ["CUBO", "ALTA", "BASSA", "GOLA"]:
		for q in dati()[s]:
			if q["n"] == nome:
				return Vector3(q["p"][0], q["y"], q["p"][1])
	return Vector3.ZERO


## Le pozze di lei: nome -> {centro (sul pelo), semi (x, z), quadrata}.
static func pozze() -> Dictionary:
	var out := {}
	for k in ["D1", "D2"]:
		var q: Dictionary = dati()["FONDE"][k]
		out[StringName(k)] = {"centro": Vector3(q["c"][0], q["pelo"], q["c"][1]), "semi": Vector2(q["r"][0], q["r"][1]), "quadrata": false}
	for k in dati()["PICC"]:
		var q: Dictionary = dati()["PICC"][k]
		out[StringName(k)] = {"centro": Vector3(q["c"][0], q["pelo"], q["c"][1]), "semi": Vector2(0.5, 0.5), "quadrata": true}
	return out


## Quanto [param p] è lontano (in pianta) dal bordo della pozza più vicina: è lo stesso conto dello shader della roccia e della
## presa. Meno di [constant PRESA]: ci arriva. Più di BAGNATO: asciutto.
static func dal_bordo(p: Vector3, quali: Dictionary = {}) -> float:
	var meglio := INF
	var tutte: Dictionary = quali if not quali.is_empty() else pozze()
	for k in tutte:
		# (la mano sale al più di un metro sopra il pelo: la cengia sta più su)
		if p.y < tutte[k]["centro"].y + ALTA:
			meglio = minf(meglio, dal_bordo_di(p, tutte[k]))
	return meglio


static func dal_bordo_di(p: Vector3, q: Dictionary) -> float:
	var v := Vector2(p.x - q["centro"].x, p.z - q["centro"].z)
	var s: Vector2 = q["semi"]
	if q["quadrata"]:
		var b := v.abs() - s
		return b.max(Vector2.ZERO).length() + minf(maxf(b.x, b.y), 0.0)
	var e := v / s
	var l := e.length()
	return signf(l - 1.0) * v.distance_to(e / maxf(l, 0.001) * s)


## Il pelo della laguna in quel punto (NAN fuori dalla laguna).
static func pelo_laguna(p: Vector3) -> float:
	var l: Dictionary = dati()["laguna"]
	var c := centro()
	var a := rad_to_deg(atan2(p.z - c.y, p.x - c.x))
	if a <= float(l["da"]) or a >= float(l["fino"]) or Vector2(p.x, p.z).distance_to(c) < 8.2 or p.x < 11.5:
		return NAN
	return float(l["a"]) if a < float(l["soglia"]) else float(l["b"])


## Fin dove arriva lei: vero se chi ha i piedi in [param p] sta sulla roccia scura (o in acqua).
static func bagnato(p: Vector3, quali: Dictionary = {}) -> bool:
	var y := pelo_laguna(p)
	if not is_nan(y):
		return p.y < y + float(dati()["laguna"]["mano"])
	return dal_bordo(p, quali) < float(dati()["BAGNATO"])
