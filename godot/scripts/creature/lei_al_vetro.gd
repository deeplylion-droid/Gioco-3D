class_name LeiAlVetro
extends RefCounted
## DA PARTE, non montato: nella stazione «Bussa col tuo ritmo» è di scripts/regia/colpo_bussa.gd. Non montarli insieme, se no
## bussano in due. Qui resta il carattere (contenta, impaziente, annoiata), se serve quando arriva a disegnare.
## «Bussa col tuo ritmo» (stazione, colpo 10): come risponde lei. Solo il carattere, niente nodi: chi monta la scena le dice
## quando suoni e fa quello che lei ordina.
##   var l := LeiAlVetro.new()
##   l.comincia_suono()  /  l.finisce_suono()       (WaterPack.suck_started / suck_stopped)
##   for o in l.passo(delta):                       o.verbo:
##     &"toc"          o.lungo, o.forza (0-1), o.tono (volte); o.fra (s, se c'è): non subito, fra tanto. Un colpo sul vetro
##     &"umore"        o.quale: &"ascolta" &"curiosa" &"contenta" &"aspetta" &"impaziente" &"annoiata"
##     &"alle_spalle"  o.frase: il tuo ultimo ritmo (vero = lungo), da battere dalla porta asciutta dietro di te. È finita
## È curiosa: la prima volta ci pensa su, e sbaglia l'ultimo colpo. Impara in fretta: la seconda è giusta, la terza aggiunge un
## colpo suo, la quarta comincia prima che tu abbia finito. E si annoia di aspettare: un colpetto, il tuo ritmo di fretta, la mano
## aperta sul vetro, poi più niente. Quando ha giocato abbastanza e tu ti fermi, dopo sei secondi risponde da dietro.

const LUNGO := 0.45              # da qui un suono è lungo (s)
const FRASE_FINITA := 1.1        # silenzio dopo il quale la tua frase è finita
const MASSIMO := 6               # colpi che tiene a mente
## Quanto ci pensa prima di rispondere, giro per giro (s).
const CI_PENSA: Array[float] = [2.4, 1.3, 0.6, 0.0]
## Se non suoni: dopo quanto si fa sentire, la prima, la seconda, la terza volta. Poi smette.
const PAZIENZA: Array[float] = [14.0, 7.0, 5.0]
## Dopo due giri riusciti, fermo così a lungo: la risposta arriva alle tue spalle.
const ALLE_SPALLE := 6.0
const GIRI_MASSIMI := 5
const DOPO_LUNGO := 0.62
const DOPO_CORTO := 0.32

enum Fase { ASPETTA, ASCOLTA, PENSA, RISPONDE, FINITA }
var fase := Fase.ASPETTA
var giri := 0
var noia := 0
var umore: StringName = &"ascolta"
## La frase di adesso e l'ultima intera (vero = lungo).
var frase: Array[bool] = []
var ultima: Array[bool] = []

var _t := 0.0
var _suona := -1.0
var _coda: Array[Dictionary] = []      # [fra quanto, toc]
var _anticipata := false
var _fuori: Array[Dictionary] = []


func comincia_suono() -> void:
	if fase == Fase.FINITA:
		return
	_suona = 0.0
	# (se stavi solo aspettando, o se la interrompi: ti sta a sentire)
	if fase != Fase.ASCOLTA:
		_coda.clear()
		frase.clear()
		_anticipata = false
		noia = 0
		_metti(Fase.ASCOLTA)
		_umore(&"ascolta")


func finisce_suono() -> void:
	if fase != Fase.ASCOLTA or _suona < 0.0:
		return
	if frase.size() < MASSIMO:
		frase.append(_suona >= LUNGO)
	_suona = -1.0
	_t = 0.0
	# (dalla quarta volta sa già come va a finire: batte l'ultimo colpo insieme a te)
	if giri >= 3 and not _anticipata and ultima.size() > 1 and frase.size() == ultima.size() - 1 and frase == ultima.slice(0, -1):
		_anticipata = true
		_toc(ultima[-1], 0.8)


func passo(dt: float) -> Array[Dictionary]:
	if fase != Fase.FINITA:
		_vive(dt)
	# (anche quello che ha deciso mentre suonavi, fra un passo e l'altro)
	var o := _fuori
	_fuori = []
	return o


func _vive(dt: float) -> void:
	_t += dt
	match fase:
		Fase.ASPETTA:
			_aspetta()
		Fase.ASCOLTA:
			if _suona >= 0.0:
				_suona += dt
				_t = 0.0
			elif _t >= FRASE_FINITA:
				_capisce()
		Fase.PENSA:
			if _t >= CI_PENSA[mini(giri, CI_PENSA.size() - 1)]:
				_prepara_la_risposta()
		Fase.RISPONDE:
			while not _coda.is_empty() and _t >= float(_coda[0].quando):
				var c: Dictionary = _coda.pop_front()
				_toc(c.lungo, c.forza, c.tono)
			if _coda.is_empty() and _t > 0.5:
				giri += 1
				_umore(&"contenta" if giri >= 2 else &"aspetta")
				_metti(Fase.ASPETTA)


func _metti(f: Fase) -> void:
	fase = f
	_t = 0.0


func _umore(u: StringName) -> void:
	if u != umore:
		umore = u
		_fuori.append({"verbo": &"umore", "quale": u})


func _toc(lungo: bool, forza := 0.6, tono := 1.0) -> void:
	_fuori.append({"verbo": &"toc", "lungo": lungo, "forza": forza, "tono": tono})


func _capisce() -> void:
	if frase.is_empty():
		_metti(Fase.ASPETTA)
		return
	ultima = frase.duplicate()
	_metti(Fase.PENSA)
	_umore(&"curiosa")


func _prepara_la_risposta() -> void:
	var r := ultima.duplicate()
	if giri == 0:
		# (l'ultimo colpo lo sbaglia; con un colpo solo non c'è niente da sbagliare)
		if r.size() > 1:
			r[-1] = not r[-1]
	elif giri == 2:
		r.append(false)
	_batti(r, 1.25 if giri == 0 else 1.0, 0.5 if giri == 0 else 0.65)
	_metti(Fase.RISPONDE)


func _batti(r: Array[bool], lentezza: float, forza: float) -> void:
	_coda.clear()
	var q := 0.0
	for i in r.size():
		_coda.append({"quando": q, "lungo": r[i], "forza": forza, "tono": 1.0 + 0.02 * i})
		q += (DOPO_LUNGO if r[i] else DOPO_CORTO) * lentezza


## Aspetta te. Non per sempre.
func _aspetta() -> void:
	if giri >= 2 and (_t >= ALLE_SPALLE or giri >= GIRI_MASSIMI and _t >= 1.5):
		_alle_spalle()
		return
	if giri >= 2:
		return
	if noia >= PAZIENZA.size():
		if _t >= ALLE_SPALLE:
			_alle_spalle()
		return
	if _t < PAZIENZA[noia]:
		return
	match noia:
		0:
			# (un colpetto: e allora?)
			_toc(false, 0.35)
			_umore(&"aspetta")
		1:
			_umore(&"impaziente")
			var r := ultima if not ultima.is_empty() else ([true, false] as Array[bool])
			_batti(r, 0.6, 0.8)
			for c in _coda:
				_toc(c.lungo, c.forza, 1.05)
				_fuori[-1]["fra"] = c.quando
			_coda.clear()
		2:
			# (la mano aperta, una volta sola; poi non si sente più niente)
			_toc(true, 1.0, 0.7)
			_umore(&"annoiata")
	noia += 1
	_t = 0.0


func _alle_spalle() -> void:
	_umore(&"annoiata" if giri < 2 else &"contenta")
	_fuori.append({"verbo": &"alle_spalle", "frase": ultima.duplicate() if not ultima.is_empty() else ([true, false, true] as Array[bool])})
	fase = Fase.FINITA
