extends Node
## «Bussa col tuo ritmo» (jilly-mente): il carattere di lei al vetro della stazione. Giocatori finti che suonano lunghi e corti:
## la prima risposta è lenta e sbaglia l'ultimo colpo, la seconda è giusta e più svelta, la terza aggiunge un colpo, la quarta
## arriva insieme a te; poi alle spalle. Chi non suona la annoia. Non resta mai bloccata. E la seconda fuga dipende dalle sfide.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_lei_al_vetro.gd

const DT := 1.0 / 30.0
const R := preload("res://scripts/game/stato_lei.gd")
var _ok := 0
var _ko := 0
var _l: LeiAlVetro
var _ordini: Array[Dictionary] = []
var _ora := 0.0


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func _nuova() -> void:
	_l = LeiAlVetro.new()
	_ordini.clear()
	_ora = 0.0


func _passa(s: float) -> void:
	for i in int(round(s / DT)):
		_ora += DT
		for o in _l.passo(DT):
			o["ora"] = _ora
			_ordini.append(o)


## Suona [param f] (vero = lungo). Torna quando ha finito.
func _suona(f: Array) -> float:
	for x: bool in f:
		_l.comincia_suono()
		_passa(0.8 if x else 0.2)
		_l.finisce_suono()
		_passa(0.35)
	return _ora - 0.35


func _toc(da: float) -> Array:
	return _ordini.filter(func(o: Dictionary) -> bool: return o.verbo == &"toc" and o.ora >= da).map(func(o: Dictionary) -> bool: return o.lungo)


func _primo(da: float) -> float:
	for o in _ordini:
		if o.verbo == &"toc" and o.ora >= da:
			return o.ora
	return INF


func _ready() -> void:
	var f := [true, false, true]
	print("Chi gioca")
	_nuova()
	var attese: Array[float] = []
	var risposte := []
	for giro in 3:
		var fine := _suona(f)
		_passa(5.5)
		attese.append(_primo(fine) - fine)
		risposte.append(_toc(fine))
	check(risposte[0] == [true, false, false], "la prima volta sbaglia l'ultimo colpo %s" % [risposte[0]])
	check(risposte[1] == f, "la seconda è giusta")
	check(risposte[2] == f + [false], "la terza aggiunge un colpo suo %s" % [risposte[2]])
	check(attese[0] > attese[1] and attese[1] > attese[2], "e ci pensa sempre meno (%.1f, %.1f, %.1f s)" % [attese[0], attese[1], attese[2]])
	check(_l.umore == &"contenta" and _l.fase != LeiAlVetro.Fase.FINITA, "è contenta, e aspetta te")
	var ora := _ora
	_suona([true, false])
	check(_toc(ora) == [true], "la quarta batte l'ultimo colpo prima di te")
	_passa(20.0)
	var fine2 := _ordini.filter(func(o: Dictionary) -> bool: return o.verbo == &"alle_spalle")
	check(fine2.size() == 1 and _l.fase == LeiAlVetro.Fase.FINITA, "ti fermi: la risposta arriva alle tue spalle, una volta sola")
	check(fine2[0].frase == [true, false], "ed è il tuo ritmo")

	print("Chi non suona")
	_nuova()
	_passa(60.0)
	check(_l.umore == &"annoiata" and _l.fase == LeiAlVetro.Fase.FINITA, "si annoia, e finisce lo stesso (%.0f s)" % (_ordini[-1].ora as float))
	var forze := _ordini.filter(func(o: Dictionary) -> bool: return o.verbo == &"toc").map(func(o: Dictionary) -> float: return o.forza)
	check(forze[0] < 0.5 and forze[-1] == 1.0, "comincia piano, finisce con la mano aperta %s" % [forze])

	print("Chi suona a caso")
	var bloccate := 0
	var lunghe := 0.0
	for seme in 200:
		var g := RandomNumberGenerator.new()
		g.seed = seme
		_nuova()
		while _ora < 240.0 and _l.fase != LeiAlVetro.Fase.FINITA:
			if g.randf() < 0.6:
				var q := []
				for i in g.randi_range(1, 9):
					q.append(g.randf() < 0.5)
				_suona(q)
			_passa(g.randf_range(0.0, 9.0))
		if _l.fase != LeiAlVetro.Fase.FINITA:
			bloccate += 1
		lunghe = maxf(lunghe, _ora)
	check(bloccate == 0, "duecento giocatori a caso: finisce sempre (al più tardi a %.0f s)" % lunghe)

	print("La seconda fuga")
	R.azzera()
	var buono := Lei.seconda_fuga()
	for i in 8:
		R.sfidata()
	var sfidante := Lei.seconda_fuga()
	check(not buono.canta and buono.distanza_max == 18.0 and sfidante.distanza_max == 12.0, "chi l'ha sfidata la trova più vicina (18 m, 12 m), e non canta per nessuno")
	var salvato := R.salva()
	R.azzera()
	R.carica(salvato)
	check(is_equal_approx(Lei.sfida(), 1.0), "le sfide si salvano")
	R.azzera()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
