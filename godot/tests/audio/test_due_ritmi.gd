extends Node
## La caccia: i colpi di lei ogni 2,6 m che fa lei, agganciati ai tuoi passi quando è a meno di 8 m. E l'orchestra della nave.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/audio/test_due_ritmi.gd
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	_ok += int(c)
	_ko += int(not c)
	print("  ok  " if c else "  FALLITO ", m)


func _corri(r, secondi: float, dietro: float) -> Array:
	var x := 0.0
	var tuoi := 0
	var insieme := 0
	var strada_tua := 0.0
	r.colpi = 0
	for i in int(secondi * 60.0):
		x += 5.4 / 60.0
		strada_tua += 5.4 / 60.0
		r.aggiorna(Audio, 1.0 / 60.0, Vector3(x - dietro, 0, 0), Vector3(x, 0, 0))
		if strada_tua >= 1.3:
			strada_tua -= 1.3
			tuoi += 1
			var prima: int = r.colpi
			r.tuo_passo(Audio, Vector3(x - dietro, 0, 0), Vector3.RIGHT)
			insieme += r.colpi - prima
	return [r.colpi, tuoi, insieme, x]


func _run() -> void:
	Audio.salva_su_disco = false
	seed(3)
	print("Due ritmi")
	var r = Audio.DueRitmi.new()
	var c := _corri(r, 20.0, 16.0)
	check(absf(c[3] / c[0] - 2.6) < 0.26, "lontana: un colpo ogni %.2f m che fa lei (2,6)" % (c[3] / c[0]))
	check(c[2] == 0, "e mai sui tuoi passi")
	_corri(r, 3.2, 6.0)
	c = _corri(r, 10.0, 6.0)
	check(c[2] >= c[1] * 0.95 and c[0] == c[2], "vicina: ogni tuo passo ha sotto il suo (%d su %d)" % [c[2], c[1]])

	print("L'orchestra")
	var o: Node = Audio.orchestra
	var mondo := Node3D.new()
	get_tree().root.add_child(mondo)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.make_current()
	var g := CharacterBody3D.new()
	mondo.add_child(g)
	Audio._giocatore = g
	var lampade: Array = []
	for i in 4:
		var l: AudioLoop = Audio.crea_loop(&"neon_ronzio_loop", mondo)
		l.position = Vector3(i * 2.0, 2, 3)
		l.volume = 0.8
		lampade.append(l)
	for q: Array in [[1.0, 0], [4.0, 1], [6.0, 2], [8.0, 3]]:
		o.tensione_prova = q[0]
		for i in 40:
			await get_tree().process_frame
		check(o._presi.size() == q[1], "tensione %.0f: %d ronzii intonati" % [q[0], o._presi.size()])
	for i in 60 * 9:
		await get_tree().process_frame
	var toni := []
	for x: Array in o._presi:
		toni.append(43.35 + 12.0 * log(x[0].player.pitch_scale) / log(2.0))
	check(absf(toni[0] - 43.0) < 0.1 and absf(toni[1] - 47.0) < 0.1 and absf(toni[2] - 44.0) < 0.1, "dopo otto secondi sono sol, si e la bemolle (%s)" % [toni])
	o.tensione_prova = 9.5
	for i in 120:
		await get_tree().process_frame
	check(o._presi.is_empty() and lampade.all(func(l): return not l.is_suonando()), "in cima tutto smette, anche i ronzii di sempre")
	o.tensione_prova = 0.0
	for i in 60:
		await get_tree().process_frame
	check(lampade.all(func(l): return l.is_suonando()), "e poi tornano")

	print("I bambini")
	var b: Node = Audio.bimbi
	b.pastello(Vector3(0, 1, -4), 30.0)
	for i in 120:
		await get_tree().process_frame
	check(b.righe == 0, "fermo tu, fermo il pastello")
	g.velocity = Vector3(2, 0, 0)
	for i in 300:
		await get_tree().process_frame
	var fatte: int = b.righe
	check(fatte >= 2, "cammini, e gratta (%d righe)" % fatte)
	g.velocity = Vector3.ZERO
	for i in 200:
		await get_tree().process_frame
	check(b.righe == fatte, "ti fermi, si ferma")
	check(b.risatina(Vector3.ZERO) and not b.risatina(Vector3.ZERO), "una risatina ogni sei minuti al massimo")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Audio.ferma_tutto()
	get_tree().quit(1 if _ko else 0)
