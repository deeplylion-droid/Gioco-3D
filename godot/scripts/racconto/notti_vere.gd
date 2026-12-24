class_name NottiVere
extends RefCounted
## Le notti vere: quante ne sono passate dal 12 agosto 1997 all'orologio del computer.
##
## Lo stesso numero ovunque: le tacche sul muro della camera delle onde, la riga del riepilogo («Ti hanno aspettato 10.726
## notti»), gli anni nelle candeline della torta. Nessuno lo ricalcola: si chiama [method quante].
## Resta fermo per tutta la partita anche se passa mezzanotte, così muro e riepilogo dicono la stessa cosa.
## Se l'orologio è assurdo (prima della build, o un secolo avanti) vale il giorno della build.

const PRIMA_NOTTE := {"year": 1997, "month": 8, "day": 12}
const GIORNO_BUILD := {"year": 2026, "month": 12, "day": 24}
const ANNO_ASSURDO := 2100
## Le candeline di quella sera.
const CANDELINE_ALLORA := 5

static var _oggi := {}


## Il giorno che vale per questa partita.
static func oggi() -> Dictionary:
	if _oggi.is_empty():
		_oggi = valida(Time.get_date_dict_from_system())
	return _oggi


## Il giorno [param data] se è credibile, se no quello della build. Un giorno di scarto è ammesso (fusi orari).
static func valida(data: Dictionary) -> Dictionary:
	if int(data.get("year", 0)) >= ANNO_ASSURDO or _giorno(data) < _giorno(GIORNO_BUILD) - 1:
		return GIORNO_BUILD
	return {"year": int(data.year), "month": int(data.month), "day": int(data.day)}


## Le notti passate. Senza argomento: quelle di oggi.
static func quante(data := {}) -> int:
	return _giorno(oggi() if data.is_empty() else valida(data)) - _giorno(PRIMA_NOTTE)


## Gli anni compiuti da quella sera.
static func anni(data := {}) -> int:
	var d := oggi() if data.is_empty() else valida(data)
	var n := int(d.year) - int(PRIMA_NOTTE.year)
	if int(d.month) * 100 + int(d.day) < int(PRIMA_NOTTE.month) * 100 + int(PRIMA_NOTTE.day):
		n -= 1
	return n


## Quante candeline ci sono sulla torta di sale.
static func candeline(data := {}) -> int:
	return CANDELINE_ALLORA + anni(data)


## Il numero scritto come si scrive: «10.726» in italiano, «10,726» in inglese.
static func scritto(n := -1, lingua := "") -> String:
	var s := str(quante() if n < 0 else n)
	var punto := "," if (lingua if lingua != "" else TranslationServer.get_locale()).begins_with("en") else "."
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, punto)
		i -= 3
	return s


## Solo per le prove: ferma il giorno su [param data] (vuoto: torna all'orologio).
static func ferma(data := {}) -> void:
	_oggi = {} if data.is_empty() else valida(data)


static func _giorno(d: Dictionary) -> int:
	if not d.has("year"):
		return 0
	return int(Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day, "hour": 0, "minute": 0, "second": 0})) / 86400
