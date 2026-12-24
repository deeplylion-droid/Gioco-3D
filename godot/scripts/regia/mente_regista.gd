class_name MenteRegista
extends RefCounted
## La testa del Regista, senza scena: ogni passo legge come va e risponde con degli ordini. La usa regista.gd; le prove le
## fanno giocare 200 partite finte (tests/test_regista_mente.gd).
##
## Lettura (Dictionary): zona, voluta (0-10), blocco (comanda una regola, una scena, si legge, si è morti), riposo, paura
## (0-1), noia (0-1), colpo_vicino (un colpo sta per arrivare), pronti (gli id che adesso potrebbero partire).
## Ordini: {cosa: &"attesa" | &"evento" | &"respiro" | &"quiete", id, secondi}.
##
## Il ciclo: QUIETE, poi ATTESA (la nave tace, 8-40 s), poi l'evento o niente, poi RESPIRO. Nel dubbio, niente.

enum Stato { QUIETE, ATTESA, RESPIRO }

var stato := Stato.QUIETE
var tempi: Dictionary
var catalogo: Dictionary          # id -> {famiglia, forza, zona, finta, attivo}
var caso := RandomNumberGenerator.new()
## Id già successi in questa partita e quante volte; quelli delle partite prima (preferisce gli altri).
var visti := {}
var visti_prima := {}
var ultima_famiglia: StringName = &""
var tempo := 0.0
var ultimo_evento := -1000.0
var ultimo_colpo := -1000.0
var tensione := 0.0

var _stato_t := 0.0
var _durata := 0.0
var _scelto: StringName = &""
var _prossimo := 90.0             # quanto tempo libero prima del prossimo evento
var _libero := 0.0                # tempo libero dall'ultimo evento


func _init(dati_tempi: Dictionary, dati_eventi: Dictionary, seme: int) -> void:
	tempi = dati_tempi
	catalogo = dati_eventi
	caso.seed = seme
	_prossimo = _tira_intervallo()


func passo(dt: float, l: Dictionary) -> Array[Dictionary]:
	var ordini: Array[Dictionary] = []
	tempo += dt
	_stato_t += dt
	_tensione(dt, l)
	var bloccato: bool = l.get("blocco", false) or l.get("riposo", false)
	match stato:
		Stato.QUIETE:
			if not bloccato:
				_libero += dt
				if not l.get("colpo_vicino", false) and _tocca(l):
					_scelto = _scegli(l.get("pronti", []))
					if _scelto != &"":
						_durata = _attesa_per(_scelto, float(l.get("paura", 0.0)), float(l.get("noia", 0.0)))
						_vai(Stato.ATTESA)
						ordini.append({"cosa": &"attesa", "id": _scelto, "secondi": _durata})
		Stato.ATTESA:
			if bloccato or l.get("colpo_vicino", false):
				# una regola o un colpo passano davanti: l'attesa si scioglie e basta
				_vai(Stato.QUIETE)
				ordini.append({"cosa": &"quiete"})
			elif _stato_t >= _durata:
				var pronti: Array = l.get("pronti", [])
				if not _scelto in pronti:
					var altro := _scegli(pronti)
					if altro != &"":
						_scelto = altro
				if _scelto in pronti:
					ordini.append({"cosa": &"evento", "id": _scelto})
				elif _stato_t >= float(tempi["attesa"][1]):
					# non si è più presentata l'occasione: è stato un silenzio, ed è servito
					_libero = 0.0
					_prossimo = _tira_intervallo() * 0.5
					_vai(Stato.QUIETE)
					ordini.append({"cosa": &"quiete"})
		Stato.RESPIRO:
			if _stato_t >= _durata:
				_vai(Stato.QUIETE)
				ordini.append({"cosa": &"quiete"})
	return ordini


## L'evento è partito davvero (anche uno chiesto da altri, fuori catalogo).
func successo(id: StringName, forza := -1) -> void:
	var e: Dictionary = catalogo.get(id, {})
	var f := forza if forza >= 0 else int(e.get("forza", 2))
	visti[id] = int(visti.get(id, 0)) + 1
	ultima_famiglia = StringName(e.get("famiglia", ""))
	ultimo_evento = tempo
	_libero = 0.0
	_prossimo = _tira_intervallo()
	_durata = float(tempi["respiro"][clampi(f, 0, 3)])
	_scelto = &""
	_vai(Stato.RESPIRO)


## Un colpo chiede di partire: mai due vicini, mai addosso a un evento appena successo.
func puo_colpire() -> bool:
	return tempo - ultimo_colpo >= float(tempi["dopo_colpo"]) and not (stato == Stato.RESPIRO and tempo - ultimo_evento < 15.0)


func colpito(id: StringName) -> void:
	successo(id, 3)
	ultimo_colpo = tempo
	ultima_famiglia = &""
	_durata = float(tempi["dopo_colpo"])


## Dopo una morte: un po' di grazia. Il tempo e la memoria restano.
func grazia() -> void:
	_durata = float(tempi["grazia_morte"])
	_scelto = &""
	_vai(Stato.RESPIRO)


## Quanto manca alla fine del respiro (0 se non sta respirando).
func respiro_rimasto() -> float:
	return maxf(0.0, _durata - _stato_t) if stato == Stato.RESPIRO else 0.0


func _vai(s: Stato) -> void:
	stato = s
	_stato_t = 0.0


func _tira_intervallo() -> float:
	return caso.randf_range(float(tempi["fra_eventi"][0]), float(tempi["fra_eventi"][1]))


## Tocca a un evento? Chi si spaventa da solo aspetta di più, chi si annoia di meno; dove la zona vuole calma, di più.
func _tocca(l: Dictionary) -> bool:
	var paura := float(l.get("paura", 0.0))
	var noia := float(l.get("noia", 0.0))
	if paura > 0.6:
		return false
	var calma := clampf((4.0 - float(l.get("voluta", 4.0))) / 4.0, 0.0, 1.0)
	var serve := _prossimo * (1.0 + 0.8 * paura + 0.3 * calma)
	serve = lerpf(serve, float(tempi["fra_eventi"][0]), noia)
	return _libero >= serve


func _attesa_per(id: StringName, paura: float, noia: float) -> float:
	var forza := int((catalogo.get(id, {}) as Dictionary).get("forza", 2))
	var lungo := lerpf(float(tempi["attesa"][0]), float(tempi["attesa"][1]), [0.0, 0.05, 0.3, 0.6][clampi(forza, 0, 3)])
	var s := lungo * caso.randf_range(0.8, 1.25) * (1.0 + 0.6 * paura)
	if noia > 0.7:
		s = minf(s, float(tempi["attesa_annoiato"]))
	return clampf(s, float(tempi["attesa"][0]), float(tempi["attesa"][1]))


## Uno fra i pronti: mai la famiglia di prima, mai due volte un evento di forza 2 o 3, meglio uno mai visto nemmeno
## nelle partite prima.
func _scegli(pronti: Array) -> StringName:
	var pesi := PackedFloat32Array()
	var chi: Array[StringName] = []
	for id: StringName in pronti:
		var e: Dictionary = catalogo.get(id, {})
		if e.is_empty() or not e.get("attivo", true) or e.get("fisso", false):
			continue
		if StringName(e.get("famiglia", "")) == ultima_famiglia:
			continue
		var gia := int(visti.get(id, 0))
		if gia > 0 and (int(e.get("forza", 2)) >= 2 or gia >= 3):
			continue
		chi.append(id)
		pesi.append((0.35 if visti_prima.has(id) else 1.0) * (0.5 if gia > 0 else 1.0))
	return chi[caso.rand_weighted(pesi)] if not chi.is_empty() else &""


## La tensione vera: insegue quella voluta (sale in fretta, scende piano), la spingono la paura e quello che succede.
func _tensione(dt: float, l: Dictionary) -> void:
	var meta := float(l.get("voluta", 4.0)) + float(l.get("paura", 0.0)) * 1.5
	if stato == Stato.ATTESA:
		meta += 1.0
	elif stato == Stato.RESPIRO:
		meta -= 0.7
	meta = clampf(meta, 0.0, 10.0)
	tensione += (meta - tensione) * (1.0 - exp(-dt / (4.0 if meta > tensione else 12.0)))


func save_state() -> Dictionary:
	return {"tempo": tempo, "ultimo_colpo": ultimo_colpo, "famiglia": String(ultima_famiglia)}


func load_state(d: Dictionary) -> void:
	tempo = float(d.get("tempo", 0.0))
	ultimo_colpo = float(d.get("ultimo_colpo", -1000.0))
	ultima_famiglia = StringName(d.get("famiglia", ""))
	ultimo_evento = tempo
