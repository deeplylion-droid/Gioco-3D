extends Node
## La risoluzione che si adatta da sola (RisoluzioneDinamica), con tempi finti della scheda video: scende dopo 4 s sopra i 22 ms,
## risale dopo 40 s sotto i 10, mai due cambi in 15 s, non balla avanti e indietro, non conta i caricamenti, aspetta un momento in
## cui non si nota ma al più 6 s, e non tocca né salva le scelte del giocatore. Senza schermo: non misura pipeline né scatti.

const D := 1.0 / 60.0
var _ok := 0
var _ko := 0
var r: RisoluzioneDinamica
var _t := 0.0
var _cambi: Array = []


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


## [param secondi] di gioco con la scheda a [param ms].
func _gioca(secondi: float, ms: Variant, momento := true) -> void:
	for i in roundi(secondi / D):
		_t += D
		r.passo(D, ms.call() if ms is Callable else float(ms), momento)


func _da_capo(preset := "alto") -> void:
	if r:
		r.free()
	Grafica.riduci({})
	Grafica.applica_preset(preset)
	r = RisoluzioneDinamica.new()
	add_child(r)
	r.set_process(false)
	_t = 0.0
	_cambi = []
	r.cambiato.connect(func(g: int) -> void: _cambi.append([g, snappedf(_t, 0.1)]))


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.risoluzione_dinamica.set_process(false)

	print("Scende")
	_da_capo()
	check(r.gradini.size() == 7, "dall'alto: tre scale, poi SSIL, riflessi e nebbia (%d gradini)" % (r.gradini.size() - 1))
	_gioca(4.0, 30.0)
	check(r.gradino == 0, "sopra i 22 ms da meno di 4 s: resta")
	_gioca(3.0, 30.0)
	check(r.gradino == 1 and is_equal_approx(get_viewport().scaling_3d_scale, 0.85), "poi scende a 0,85 (a %s s)" % [_cambi])
	check(get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR, "con FSR 1")
	_gioca(10.0, 30.0)
	check(r.gradino == 1, "mai due cambi in 15 s")
	_gioca(120.0, 30.0)
	check(r.gradino == 6 and int(Grafica.in_uso("nebbia")) == 0 and int(Grafica.in_uso("ssr")) == 1 and int(Grafica.in_uso("ssil")) == 0,
			"se non basta mai arriva in fondo, e si ferma lì")
	var fra := []
	for i in range(1, _cambi.size()):
		fra.append(_cambi[i][1] - _cambi[i - 1][1])
	check(fra.min() >= 15.0, "fra un cambio e l'altro almeno 15 s (%s)" % [fra])
	check(String(Grafica.valore("preset")) == "alto" and is_equal_approx(float(Grafica.valore("scala_rendering")), 1.0)
			and int(Grafica.valore("nebbia")) == 1, "le scelte del giocatore restano le sue")

	print("Risale")
	_gioca(38.0, 8.0)
	check(r.gradino == 6, "sotto i 10 ms da meno di 40 s: resta")
	_gioca(8.0, 8.0)
	check(r.gradino == 5, "poi risale di un gradino")
	_gioca(260.0, 8.0)
	check(r.gradino == 0 and is_equal_approx(get_viewport().scaling_3d_scale, 1.0)
			and get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "e torna a quello che aveva scelto il giocatore")

	print("Non balla")
	_da_capo()
	_gioca(300.0, 16.0)
	check(_cambi.is_empty(), "a 16 ms non succede niente")
	# una scheda che a risoluzione piena fa 25 ms e ridotta 9: senza riposo farebbe su e giù per sempre
	_gioca(600.0, func() -> float: return 25.0 if r.gradino == 0 else 9.0)
	check(_cambi.size() <= 6, "a cavallo fra due gradini, in dieci minuti %d cambi (al più 6)" % _cambi.size())
	_da_capo()
	_gioca(60.0, func() -> float: return 60.0 if fmod(_t, 3.0) < 0.1 else 14.0)
	check(_cambi.is_empty(), "qualche fotogramma lungo ogni tanto non conta")

	print("Il momento")
	_da_capo()
	_gioca(9.0, 30.0, false)
	check(r.gradino == 0, "senza un buon momento aspetta")
	_gioca(4.0, 30.0, false)
	check(r.gradino == 1, "ma al più 6 s")

	print("Quando non si misura")
	_da_capo()
	_gioca(60.0, 0.0)
	check(_cambi.is_empty(), "se il driver non dà il tempo non fa niente")
	var lecito := [true]
	r.lecito_finto = func() -> bool: return lecito[0]
	r.ms_finti = func() -> float: return 40.0
	r.momento_finto = func() -> bool: return true
	for i in roundi(3.5 / D):
		r._process(D)
	lecito[0] = false        # un caricamento
	for i in roundi(20.0 / D):
		r._process(D)
	lecito[0] = true
	for i in roundi(3.5 / D):
		r._process(D)
	check(r.gradino == 0, "un caricamento in mezzo non conta, e dopo si ricomincia da zero")
	for i in roundi(3.0 / D):
		r._process(D)
	check(r.gradino == 1, "poi, se è lenta davvero, scende")
	Grafica.imposta("sensibilita_mouse", 1.1)
	check(r.gradino == 1, "cambiare il mouse non c'entra")
	Grafica.imposta("ssao", 1)
	check(r.gradino == 0 and Grafica.riduzione.is_empty(), "il giocatore cambia la qualità: si riparte dalla sua scelta")
	Grafica.applica_preset("basso")
	check(r.gradini.size() == 1, "nel basso non c'è più niente da abbassare")
	Grafica.applica_preset("alto")
	r._vai(2)
	Grafica.imposta("risoluzione_dinamica", false)
	r._process(D)
	check(r.gradino == 0 and Grafica.riduzione.is_empty(), "spenta dalle opzioni, torna subito com'era")
	Grafica.imposta("risoluzione_dinamica", true)
	r.free()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
