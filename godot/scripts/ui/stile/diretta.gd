class_name Diretta
extends Node
## Per chi trasmette (interfaccia, punto 11): un angolo di 320 × 180 che resta libero per la webcam (le voci, le didascalie,
## la firma del salvataggio e gli adesivi si spostano), i picchi limitati a -6 dB, e «Torno subito», la pausa a schermo
## intero senza voci. Il gioco non scrive mai sullo schermo nomi, cartelle o percorsi del computer.

enum { NO, BASSO_SINISTRA, BASSO_DESTRA, ALTO_SINISTRA, ALTO_DESTRA }

const ANGOLO := Vector2(320, 180)
const PICCO_DB := -6.0

var _limite: AudioEffectHardLimiter


func _ready() -> void:
	name = "Diretta"
	Preferenze.segui(self, _applica)


static func angolo() -> int:
	return int(Preferenze.valore(&"diretta"))


static func accesa() -> bool:
	return angolo() != NO


## Il rettangolo da lasciare libero in uno schermo grande [param s] (vuoto se la diretta è spenta).
static func libero(s: Vector2) -> Rect2:
	match angolo():
		BASSO_SINISTRA: return Rect2(Vector2(0, s.y - ANGOLO.y), ANGOLO)
		BASSO_DESTRA: return Rect2(s - ANGOLO, ANGOLO)
		ALTO_SINISTRA: return Rect2(Vector2.ZERO, ANGOLO)
		ALTO_DESTRA: return Rect2(Vector2(s.x - ANGOLO.x, 0), ANGOLO)
	return Rect2()


func _applica() -> void:
	if accesa() == (_limite != null):
		return
	if _limite == null:
		_limite = AudioEffectHardLimiter.new()
		_limite.ceiling_db = PICCO_DB
		AudioServer.add_bus_effect(0, _limite)
	else:
		_togli()


func _togli() -> void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) == _limite:
			AudioServer.remove_bus_effect(0, i)
			break
	_limite = null


func _exit_tree() -> void:
	if _limite:
		_togli()
