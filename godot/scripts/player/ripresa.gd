class_name Ripresa
extends Resource
## Un'inquadratura guidata, a chiavi: la usano il risveglio, la presa, la caduta e il finale, tutti con la stessa mano.
## Ogni chiave è un dizionario; quello che manca resta come nella chiave di prima:
##   t        secondi
##   pos      Vector3, nello spazio di [param rif] (o del mondo)
##   guarda   Vector3, il punto guardato, stesso spazio
##   campo    gradi, verticale
##   rollio   gradi (positivo: la testa cade sulla spalla sinistra)
##   fuoco    metri (0: tutto nitido)
##   curva    come si ARRIVA a questa chiave: &"morbida" (di serie), &"svelta" (parte di scatto e si posa), &"cade"
##            (accelera), &"dritta", &"taglio" (salta)
## Le posizioni passano per i punti con una Catmull-Rom, come nello spot, ma solo con curva &"morbida".
##
##   var r := Ripresa.da([{"t": 0.0, "pos": a, "guarda": b, "campo": 62.0}, {"t": 1.1, "pos": c, "curva": &"svelta"}])
##   r.applica(&"finale", t, rif)       # ogni fotogramma: posa, campo e fuoco, attraverso RegiaCamera
##   RegiaCamera.lascia(&"finale", 0.5)

const MANCA := {"pos": Vector3.ZERO, "guarda": Vector3.FORWARD, "campo": 0.0, "rollio": 0.0, "fuoco": 0.0}

@export var chiavi: Array[Dictionary] = []


static func da(elenco: Array) -> Ripresa:
	var r := Ripresa.new()
	for k: Dictionary in elenco:
		r.chiavi.append(k)
	r.completa()
	return r


## Riempie i valori che mancano con quelli della chiave di prima.
func completa() -> void:
	var prima := MANCA.duplicate()
	for k in chiavi:
		for campo in MANCA:
			if k.has(campo):
				prima[campo] = k[campo]
			else:
				k[campo] = prima[campo]


func durata() -> float:
	return float(chiavi[-1]["t"]) if not chiavi.is_empty() else 0.0


## I valori al tempo [param t]: pos, guarda, campo, rollio, fuoco.
func a(t: float) -> Dictionary:
	if t <= float(chiavi[0]["t"]):
		return chiavi[0]
	if t >= durata():
		return chiavi[-1]
	var i := 0
	while i < chiavi.size() - 2 and t >= float(chiavi[i + 1]["t"]):
		i += 1
	var k0: Dictionary = chiavi[i]
	var k1: Dictionary = chiavi[i + 1]
	var u := clampf((t - float(k0["t"])) / maxf(float(k1["t"]) - float(k0["t"]), 1e-4), 0.0, 1.0)
	var morbida := false
	match StringName(k1.get("curva", &"morbida")):
		&"svelta":
			u = 1.0 - pow(1.0 - u, 3.0)
		&"cade":
			u = u * u * u
		&"taglio":
			u = 0.0
		&"dritta":
			pass
		_:
			u = u * u * (3.0 - 2.0 * u)
			morbida = true
	var out := {}
	for campo in ["campo", "rollio", "fuoco"]:
		out[campo] = lerpf(k0[campo], k1[campo], u)
	for campo in ["pos", "guarda"]:
		if morbida:
			var p: Vector3 = chiavi[maxi(i - 1, 0)][campo]
			var d: Vector3 = chiavi[mini(i + 2, chiavi.size() - 1)][campo]
			out[campo] = (k0[campo] as Vector3).cubic_interpolate(k1[campo], p, d, u)
		else:
			out[campo] = (k0[campo] as Vector3).lerp(k1[campo], u)
	return out


## Posa la camera del giocatore al tempo [param t] (RegiaCamera), con le chiavi nello spazio di [param rif].
func applica(nome: StringName, t: float, rif := Transform3D.IDENTITY, secondi := 0.0) -> void:
	var v := a(t)
	RegiaCamera.scena(nome, posa(rif * (v["pos"] as Vector3), rif * (v["guarda"] as Vector3), v["rollio"]), v["campo"], secondi)
	if float(v["fuoco"]) > 0.0:
		RegiaCamera.fuoco(v["fuoco"], 1.0, 0.0)


## Una posa che guarda [param guarda] da [param pos], con la testa piegata di [param rollio] gradi.
static func posa(pos: Vector3, guarda: Vector3, rollio := 0.0) -> Transform3D:
	var d := (guarda - pos).normalized()
	if d.length_squared() < 0.5:
		d = Vector3.FORWARD
	var su := Vector3.UP if absf(d.y) < 0.995 else Vector3.FORWARD
	return Transform3D(Basis.looking_at(d, su) * Basis(Vector3.BACK, deg_to_rad(rollio)), pos)
