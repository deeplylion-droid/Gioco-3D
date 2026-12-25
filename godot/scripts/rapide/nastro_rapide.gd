class_name NastroRapide
extends AudioStreamPlayer3D
## Una cassetta di uccelli tropicali che gira da trent'anni dentro il totem. A ogni scatto del sole rallenta di un soffio: all'inizio
## sono pappagalli, alla fine sono uomini che si lamentano. Nel momento prima torna perfetta; quando il sole cade si ferma a metà di
## una parola. (Il suono: assets_src/rapide/uccelli.py)

const LENTO := 0.62

var zona: RapideGioco
var _v := 1.0


func prepara(z: RapideGioco) -> void:
	zona = z
	stream = load("res://assets/rapide/uccelli_nastro_loop.ogg")
	(stream as AudioStreamOggVorbis).loop = true
	bus = &"Ambiente"
	unit_size = 9.0
	max_distance = 48.0
	volume_db = -9.0
	position = Vector3(19.9, 2.4, -6.2)


## Quanto va il nastro adesso: 1 giusto, 0 fermo.
func vuole() -> float:
	match zona.giro.fase:
		GiroRapide.Fase.NIENTE:
			return lerpf(1.0, LENTO, zona.sole.ora())
		GiroRapide.Fase.BELLO:
			return 1.0
		GiroRapide.Fase.GIRO:
			return 1.0 if zona.giro.t > GiroRapide.SPINTA + 0.8 else 0.0
	return 0.0


func _process(delta: float) -> void:
	if zona == null:
		return
	var q := vuole()
	# (si ferma in mezzo secondo, come una testina a cui manca la corrente; per il resto cambia piano)
	_v = move_toward(_v, q, delta * (2.2 if q < 0.1 or _v < 0.55 else 0.35))
	var suona := _v > 0.06 and zona.is_visible_in_tree()
	if suona != playing:
		if suona:
			play(randf() * 8.0)
		else:
			stop()
	if suona:
		# (un nastro vecchio non va mai dritto)
		pitch_scale = maxf(_v * (1.0 + 0.012 * sin(Time.get_ticks_msec() * 0.0042) + 0.006 * sin(Time.get_ticks_msec() * 0.013)), 0.05)
