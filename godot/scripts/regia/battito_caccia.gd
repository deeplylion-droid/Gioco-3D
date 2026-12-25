class_name BattitoCaccia
extends RefCounted
## La caccia del tunnel che cambia ritmo (visione 3.8): che cosa farà lei la prossima volta che arriva a otto metri.
##   CARICA   smette di cantare e carica, com'è sempre stata. La prima di ogni partita è questa: è quella che insegna
##   DOPPIA   carica; respinta, è di nuovo lì dopo quattro secondi. Una per metà del tunnel
##   VEGLIA   resta a otto metri e continua a cantare, dieci secondi, senza caricare; poi si lascia indietro. Se ti fermi, carica
## Mai due uguali di fila, e l'avvicinamento non dura mai lo stesso. La lingua non cambia: quando smette di cantare, carica;
## finché canta, no. La finestra per girarsi e gli otto metri sono sempre quelli di [SalaSottomarino].
## Spenta ([member fissa]) è la caccia della 0.4.0: ogni volta CARICA, avvicinamento costante. Così la vedono i test di prima.

enum Mossa { CARICA, DOPPIA, VEGLIA }

const AVVICINA := Vector2(9.0, 20.0)
const TORNA_SUBITO := 4.0
const VEGLIA_DURA := 10.0
## Fermo da tanti secondi durante la veglia: carica.
const FERMO := 1.5
## Dopo la veglia si lascia indietro in tanti secondi.
const SI_ALLONTANA := 3.0

var fissa := true
var mossa := Mossa.CARICA
## Quanto dura questo avvicinamento (s).
var avvicinamento := 15.0
## Le mosse fatte, in ordine (per le prove).
var storia: Array[int] = []
var _r := RandomNumberGenerator.new()
var _veglia := 0.0
var _via := 0.0
var _fermo := 0.0
var _doppie := {}
var _seconda := false


func _init(fissa_: bool, normale: float, seme := 0) -> void:
	fissa = fissa_
	avvicinamento = normale
	_r.seed = seme


## Da capo, con lei che riparte lontana. [param quota] 0-1: a che punto del tunnel è il giocatore.
func prossima(quota: float) -> void:
	_veglia = 0.0
	_via = 0.0
	_fermo = 0.0
	if fissa:
		return
	if mossa == Mossa.DOPPIA and not _seconda and not storia.is_empty() and storia[-1] == Mossa.DOPPIA:
		# (respinta dalla prima delle due: eccola di nuovo)
		_seconda = true
		avvicinamento = TORNA_SUBITO
		return
	_seconda = false
	avvicinamento = _r.randf_range(AVVICINA.x, AVVICINA.y)
	if storia.is_empty() or storia[-1] != Mossa.CARICA:
		mossa = Mossa.CARICA
		return
	var meta := int(quota >= 0.5)
	if not _doppie.has(meta) and _r.randf() < 0.45:
		mossa = Mossa.DOPPIA
		_doppie[meta] = true
	else:
		mossa = Mossa.VEGLIA


## È a otto metri sulla banchina: vero se deve caricare adesso.
func carica_adesso(delta: float, velocita: float) -> bool:
	if fissa:
		return true
	if _via > 0.0:
		return false
	if mossa != Mossa.VEGLIA:
		if not _seconda:
			storia.append(mossa)
		return true
	if _veglia == 0.0:
		storia.append(mossa)
	_veglia += delta
	_fermo = _fermo + delta if velocita < 0.6 else 0.0
	if _fermo >= FERMO:
		return true
	if _veglia >= VEGLIA_DURA:
		_via = SI_ALLONTANA
	return false


## Mentre si lascia indietro dopo la veglia: di quanti metri al secondo perde terreno (0: non è quel momento).
func perde_terreno(delta: float, quota: float, metri: float) -> float:
	if _via <= 0.0:
		return 0.0
	_via -= delta
	if _via <= 0.0:
		prossima(quota)
	return metri / SI_ALLONTANA
