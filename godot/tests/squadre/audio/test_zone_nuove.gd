extends Node
## L'audio delle zone della 0.8.0: la sigla dello show in tre voci in passo, che finisce al posto vuoto; la corsa negli scarichi (vento con
## la velocità, un giunto ogni 2,4 m, secco sopra gli 8 m/s); ogni suono di lei e dei bambini ha la sua didascalia, che non svela niente.
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	_ok += int(c)
	_ko += int(not c)
	print("  ok  " if c else "  FALLITO ", m)


func _run() -> void:
	Audio.salva_su_disco = false
	print("La sigla in tre voci")
	var casse := []
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		casse.append(n)
	var s = Audio.SiglaVoci.new()
	add_child(s)
	var fine := [0]
	s.finita.connect(func(): fine[0] += 1)
	s.comincia(casse)
	check(s._p.size() == 3, "tre lettori, uno per cassa")
	var l: float = s._p[0].stream.get_length()
	check(s._p.all(func(p): return is_equal_approx(p.stream.get_length(), l)), "lunghe uguali (%.2f s)" % l)
	s.cassa(1, true)
	for i in 30:
		await get_tree().process_frame
	check(s._p[1].volume_db > -0.1 and s._p[0].volume_db < -50.0, "suona solo la cassa accesa")
	for i in 60 * 17 + 4:
		await get_tree().process_frame
	check(fine[0] == 1 and absf(s.tempo - 17.5) < 0.1, "a 17,5 s il posto vuoto")

	print("Gli scarichi")
	var c: Node = Audio.corsa
	for i in 600:
		c.va(6.0)
		await get_tree().process_frame
	check(absi(c.giunti - 25) <= 1, "60 metri, %d giunti" % c.giunti)
	check(int(Audio.conteggio.get(&"giunto_tubo", 0)) > 20 and not Audio.conteggio.has(&"giunto_veloce"), "piano: tonfi")
	var piano: float = c._vento.volume
	for i in 120:
		c.va(14.0)
		await get_tree().process_frame
	check(int(Audio.conteggio.get(&"giunto_veloce", 0)) >= 10, "svelto: colpi secchi")
	check(c._vento.volume > piano * 2.0, "e il vento cresce")
	for i in 90:
		await get_tree().process_frame
	check(c._vento.volume == 0.0, "nessuno lo chiama: muore")

	print("Didascalie")
	var senza := []
	for nome: StringName in Audio.Catalogo.SUONI:
		if (String(nome).begins_with("lei_") or String(nome).begins_with("bimb")) \
				and not String(nome).ends_with("_loop") and not Didascalie.SUONI.has(nome):
			senza.append(nome)
	check(senza.is_empty(), "ogni suo suono si legge %s" % [senza])
	check(Didascalie.SUONI.has(&"lei_firma"), "e la firma, che avvisa")
	var svela := []
	for nome in Didascalie.SUONI:
		for parola in ["giusta", "sbagliata", "settima", "sotto la pioggia"]:
			if String(Didascalie.SUONI[nome][0]).contains(parola):
				svela.append(nome)
	check(svela.is_empty(), "nessuna svela la settima nota %s" % [svela])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Audio.ferma_tutto()
	get_tree().quit(1 if _ko else 0)
