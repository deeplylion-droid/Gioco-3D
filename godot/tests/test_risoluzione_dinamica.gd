extends Node
## La risoluzione che si adatta da sola (RisoluzioneDinamica), con tempi finti della scheda video: scende dopo 4 s sopra i 19 ms e mai sotto
## 0,77, gli effetti non li tocca, risale quando a risoluzione piena il fotogramma ci starebbe, mai due cambi in 15 s, non balla avanti e
## indietro, non conta i caricamenti, aspetta un momento in cui non si nota ma al più 6 s, e non tocca né salva le scelte del giocatore.
## Senza schermo: non misura pipeline né scatti.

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
	check(r.gradini.size() == 3, "dall'alto: 0,85 e 0,77, e basta (%d gradini)" % (r.gradini.size() - 1))
	_gioca(4.0, 30.0)
	check(r.gradino == 0, "sopra i 19 ms da meno di 4 s: resta")
	_gioca(3.0, 30.0)
	check(r.gradino == 1 and is_equal_approx(get_viewport().scaling_3d_scale, 0.85), "poi scende a 0,85 (a %s s)" % [_cambi])
	check(get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR, "con FSR 1")
	_gioca(10.0, 30.0)
	check(r.gradino == 1, "mai due cambi in 15 s")
	_gioca(120.0, 30.0)
	check(r.gradino == 2 and is_equal_approx(get_viewport().scaling_3d_scale, 0.77) and int(Grafica.in_uso("nebbia")) == 1 and int(Grafica.in_uso("ssr")) == 2
			and int(Grafica.in_uso("ssil")) == 2, "se non basta mai si ferma a 0,77: nebbia, riflessi e luce rimbalzata restano")
	check(_cambi[1][1] - _cambi[0][1] >= 15.0, "fra un cambio e l'altro almeno 15 s (%s)" % [_cambi])
	check(String(Grafica.valore("preset")) == "alto" and is_equal_approx(float(Grafica.valore("scala_rendering")), 1.0), "le scelte del giocatore restano le sue")

	print("Risale")
	check(is_equal_approx(r.previsto(10.0), 10.0 * pow(0.85 / 0.77, 2.0)), "un fotogramma da 10 ms al gradino sopra ne costerebbe %.1f" % r.previsto(10.0))
	_gioca(12.0, 11.0)
	check(r.gradino == 2, "ci starebbe da meno di 12 s: resta")
	_gioca(4.0, 11.0)
	check(r.gradino == 1, "poi risale di un gradino")
	_gioca(40.0, 10.5)
	check(r.gradino == 0 and is_equal_approx(get_viewport().scaling_3d_scale, 1.0)
			and get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "e torna a quello che aveva scelto il giocatore")

	print("Non balla")
	_da_capo()
	_gioca(300.0, 17.0)
	check(_cambi.is_empty(), "a 17 ms non succede niente")
	# una scheda che a risoluzione piena fa 21 ms, e ridotta quanto i punti in meno: a piena risoluzione non ci sta, e lo sa senza provare
	_gioca(600.0, func() -> float: return 21.0 * [1.0, 0.7225, 0.5929][r.gradino])
	check(_cambi.size() == 1 and r.gradino == 1, "ci sta solo a 0,85: scende una volta e resta lì (%d cambi in dieci minuti)" % _cambi.size())
	# e una su cui il conto sbaglia (ridotta costa molto meno): riprova, ma sempre più di rado
	_da_capo()
	_gioca(600.0, func() -> float: return 25.0 if r.gradino == 0 else 9.0)
	check(_cambi.size() <= 8, "dove il conto sbaglia, in dieci minuti %d cambi (al più 8)" % _cambi.size())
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
	Grafica.applica_preset("medio")
	check(r.gradini.size() == 2, "nel medio, che è già a 0,85, resta solo lo 0,77")
	Grafica.applica_preset("alto")
	r._vai(2)
	Grafica.imposta("risoluzione_dinamica", false)
	r._process(D)
	check(r.gradino == 0 and Grafica.riduzione.is_empty(), "spenta dalle opzioni, torna subito com'era")
	Grafica.imposta("risoluzione_dinamica", true)
	r.free()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
