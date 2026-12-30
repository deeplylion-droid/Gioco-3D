extends Node
## L'audio delle zone nuove nel missaggio della 0.6.1: la corsa negli scarichi (vento con la velocità, un giunto ogni 2,4 m, secco sopra gli
## 8 m/s), che fuori dal tubo dorme; il nastro degli uccelli; la conta; i quadri; quanto si alzano i suoni nuovi.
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
	var casse := []
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		casse.append(n)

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

	c.modo(&"vetro")
	var prima: int = c.giunti
	var suonati: int = int(Audio.conteggio.get(&"giunto_veloce", 0)) + int(Audio.conteggio.get(&"giunto_tubo", 0))
	for i in 120:
		c.va(14.0)
		await get_tree().process_frame
	check(c.giunti > prima and int(Audio.conteggio.get(&"giunto_veloce", 0)) + int(Audio.conteggio.get(&"giunto_tubo", 0)) == suonati, "nel vetro i giunti tacciono")
	check(c._vento.volume == 0.0 and c._pioggia.volume == 1.0, "nel vetro resta solo la pioggia")
	check(c._pioggia.player.bus == &"Interfaccia", "che il quadro non abbassa")
	for i in 30:
		await get_tree().process_frame
	check(c._modo == &"tubo" and c._pioggia.volume == 0.0, "fuori dal tubo torna tutto da solo")
	for i in 150:
		await get_tree().process_frame
	check(not c.is_processing(), "e dorme")

	print("Il nastro degli uccelli")
	var nastro = Audio.NastroUccelli.new()
	casse[0].add_child(nastro)
	await get_tree().process_frame
	nastro.ora(1.0)
	for i in 120:
		await get_tree().process_frame
	check(absf(nastro._p.pitch_scale - 0.62) < 0.01, "al tramonto gira a 0,62")
	nastro.cade()
	for i in 60:
		await get_tree().process_frame
	check(not nastro.gira(), "il sole cade: si pianta")
	nastro.tamburi()
	for i in 120:
		await get_tree().process_frame
	check(nastro.gira() and absf(nastro._p.pitch_scale - 1.0) < 0.01, "nel nero riparte, coi tamburi")
	nastro.queue_free()

	print("La conta")
	var conta = Audio.ContaLei.new()
	add_child(conta)
	var note := []
	var chiusa := [0]
	conta.nota.connect(func(k): note.append(k))
	conta.finita.connect(func(): chiusa[0] += 1)
	for giro: Array in [[10, 12.0], [6, 5.0]]:
		note.clear()
		conta.comincia(casse[1], giro[0], giro[1])
		var f := 0
		while conta.conta() and f < 2000:
			f += 1
			await get_tree().process_frame
		check(note.size() == giro[0] and absf(f / 60.0 - giro[1]) < 0.1, "%d note in %.1f s" % [note.size(), f / 60.0])
		check(Audio.ultimo_suono == &"lei_conta_ultima", "l'ultima è quella giusta")
	conta.comincia(casse[1])
	conta.ferma()
	for i in 60:
		await get_tree().process_frame
	check(chiusa[0] == 2, "fermata a metà non finisce")

	print("I quadri")
	var bus := func(b: StringName) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b))
	var amb: float = bus.call(&"Ambiente")
	var eff: float = bus.call(&"Effetti")
	Audio.quadro(&"fonendoscopio", 0.2)
	for i in 90:
		await get_tree().process_frame
	check(bus.call(&"Ambiente") < amb - 17.0 and bus.call(&"Effetti") < eff - 17.0, "il mondo si allontana (%.1f, %.1f dB)" % [bus.call(&"Ambiente") - amb, bus.call(&"Effetti") - eff])
	check(Audio._lpf_attuale < 600.0, "dietro la stoffa (%.0f Hz)" % Audio._lpf_attuale)
	Audio.quadro(&"fonendoscopio", 0.2, false)
	for i in 180:
		await get_tree().process_frame
	check(absf(bus.call(&"Ambiente") - amb) < 0.1 and absf(bus.call(&"Effetti") - eff) < 0.1 and Audio._quadri.is_empty(), "e torna")

	print("I suoni nuovi")
	var senza := []
	for db: float in Audio.ALZA:
		for nome: StringName in Audio.ALZA[db]:
			if not Audio.Catalogo.SUONI.has(nome):
				senza.append(nome)
	check(senza.is_empty(), "tutti nel catalogo %s" % [senza])
	var pl := Audio.suona(&"lei_conta_ultima", casse[0]) as AudioStreamPlayer3D
	check(is_equal_approx(pl.volume_db, float(Audio.taratura(&"lei_conta_ultima")[1]) + 6.0), "lei è alzata di 6 dB (%.1f)" % pl.volume_db)
	check(Audio.alza(&"lei_urlo") == 0.0 and Audio.alza(&"passo_piastrelle") == 0.0, "quelli della 0.6.1 no")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Audio.ferma_tutto()
	get_tree().quit(1 if _ko else 0)
