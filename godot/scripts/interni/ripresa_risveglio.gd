class_name RipresaRisveglio
extends RefCounted
## Il risveglio visto dagli occhi: sei su un fianco, la guancia in un velo d'acqua, e l'acqua taglia lo schermo dall'alto
## in basso. Va e viene con la nave. Un quarto di secondo prima di ogni lampo ti copre l'occhio; si ritira, ed è più vicino.
## Qui stanno le curve (altezza, rollio, campo, fuoco) e quello che succede sul vetro; la posizione vera, coi 24 cm dalla
## pelle dello squalo, resta a RisveglioSqualo. Tempi da mostro_squalo_A_rig.json.
## Ritorno: RipresaRisveglio.accesa = false (25 cm da terra, 25° di rollio, niente acqua).

static var accesa := true

const RAPPORTO_NAVE := 2.8      # ogni quanto respira l'acqua (s)
const OCCHI := 0.06             # l'occhio a terra (m)
const FIANCO := 78.0
## L'acqua sporca del corridoio, col rosso delle lampade dentro.
const TINTA := Color(0.34, 0.30, 0.27)

var _tempi: Dictionary
var _fatti := {}


func _init(tempi: Dictionary) -> void:
	_tempi = tempi


func _t(nome: String, serie: float) -> float:
	return float(_tempi.get(nome, serie))


## L'altezza degli occhi finché non è in ginocchio (m): due strappi, e in mezzo la mano scivola e si torna giù di 7 cm.
func altezza(t: float) -> float:
	var luce := _t("luce", 2.4)
	var h := lerpf(OCCHI, 0.42, _su(t, luce + 0.05, luce + 0.34))
	h -= 0.07 * _su(t, luce + 0.36, luce + 0.46) * (1.0 - _su(t, luce + 0.52, luce + 0.62))
	return lerpf(h, 0.72, _su(t, luce + 0.55, luce + 0.9))


func rollio(t: float) -> float:
	var luce := _t("luce", 2.4)
	var r := lerpf(FIANCO, 30.0, _su(t, luce + 0.05, luce + 0.36))
	r += 9.0 * _su(t, luce + 0.36, luce + 0.46) * (1.0 - _su(t, luce + 0.50, luce + 0.64))
	r = lerpf(r, 8.0, _su(t, luce + 0.55, luce + 0.9))
	return lerpf(r, 0.0, _su(t, luce + 1.0, _t("apre", 5.0) - 0.1))


## La bocca si apre: il campo si stringe, accelerando; il morso lo spalanca in due fotogrammi, e torna in mezzo secondo.
func campo(t: float, base: float) -> float:
	var apre := _t("apre", 5.0) - 0.1
	var morso := _morso()
	if t < morso:
		return lerpf(base, 50.0, pow(clampf((t - apre) / 0.5, 0.0, 1.0), 2.0))
	if t < morso + 0.034:
		return lerpf(50.0, 72.0, (t - morso) / 0.034)
	return lerpf(72.0, base, _su(t, morso + 0.034, morso + 0.55))


## Il fuoco sui denti: dietro non c'è più niente. 0: nitido.
func fuoco(t: float) -> float:
	var apre := _t("apre", 5.0) - 0.1
	return 0.5 if t > apre and t < _morso() + 0.2 else 0.0


## L'ultimo morso, quello a bocca chiusa a un palmo dalla faccia.
func _morso() -> float:
	var m: Array = _tempi.get("morsi", [])
	return float(m[-1][0]) if not m.is_empty() else 7.6


## Dove arriva l'acqua sull'occhio (-1 fuori, 1 sotto).
func quota(t: float) -> float:
	var q := -0.38 + 0.22 * sin(TAU * t / RAPPORTO_NAVE - 1.2)
	for l: Array in _tempi.get("lampi", []):
		var x := float(l[0])
		q = lerpf(q, 0.95, _su(t, x - 0.75, x - 0.27) * (1.0 - _su(t, x - 0.22, x + 0.03)))
	return lerpf(q, -1.0, _su(t, _t("luce", 2.4) + 0.05, _t("luce", 2.4) + 0.4))


## Quello che succede sul vetro all'istante [param t]. [param porta] è dietro la porta tagliafuoco, dov'è lei davvero.
func vetro(t: float, porta: Vector3) -> void:
	var luce := _t("luce", 2.4)
	var richiamo := _t("richiamo", 8.4)
	_una(0.0, t, func(): Lente.palpebre(1.0, 0.0))
	_una(0.1, t, func(): Lente.palpebre(0.0, 0.5))
	if t < luce + 0.45:
		var r := deg_to_rad(rollio(t))
		Lente.pelo(quota(t), Vector2(sin(r), -cos(r)), 0.0, TINTA)
	_una(luce + 0.45, t, func(): Lente.pelo_via(0.0))
	_una(luce + 0.2, t, func(): GocceOcchi.bagna(18, 1.3))
	_una(_morso(), t, func():
		RegiaCamera.colpo(Vector3.BACK, 1.2, 2.0)      # (3 cm col bagnino superavano i 5 cm per fotogramma)
		GocceOcchi.bagna(4))
	# Lei chiama. Le gocce si fermano. Poi vanno, tutte, verso la porta in fondo: la prima lezione, muta.
	_una(richiamo, t, func(): Percezione.trattieni(1.0))
	if t > richiamo + 0.55 and t < _t("porta", 13.9) + 0.4:
		Percezione.chiama(porta, 1.0)
	_una(_t("porta", 13.9) + 0.4, t, func(): Percezione.libera())


## La scena è finita, o si è interrotta: niente resta sul vetro.
func fine() -> void:
	Percezione.libera()
	Lente.pelo_via(0.0)
	Lente.palpebre(0.0, 0.0)
	RegiaCamera.fuoco_via(0.3)


func _una(quando: float, t: float, fai: Callable) -> void:
	if t >= quando and not _fatti.has(quando):
		_fatti[quando] = true
		fai.call()


static func _su(t: float, da: float, a: float) -> float:
	return smoothstep(da, a, t)
