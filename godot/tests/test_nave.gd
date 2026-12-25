extends Node
## L'autoload Nave: un respiro solo, stesso tempo stesso angolo, appesi, zone, fulmine, grande onda, fiato.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_nave.gd

var _ok := 0
var _no := 0
var mondo: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	check(not Nave.attiva and Nave.u == 0.0 and Nave.giu == Vector3.DOWN, "nei test parte spenta e a piombo")
	mondo = Node3D.new()
	add_child(mondo)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.make_current()
	Nave.attiva = true
	_formula()
	await _appesi()
	await _estremi()
	await _zone()
	await _fulmine()
	await _onda()
	await _fiato()
	await _culla()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _formula() -> void:
	print("La formula")
	var massimo := 0.0
	for i in 72000:
		massimo = maxf(massimo, absf(Nave.angolo(i * 0.1)))
	check(massimo <= 1.0 and massimo > 0.9, "due ore: mai oltre 1 (massimo %.3f)" % massimo)
	check(Nave.angolo(1234.5) == Nave.angolo(1234.5), "stesso tempo, stesso angolo")
	Nave.imposta_forza(1.0, 0.0)
	Nave.ferma_a(1.0)
	check(Nave.gradi > 3.2 and Nave.gradi <= 3.51 and Nave.giu.x > 0.05, "a tempesta piena %.2f gradi" % Nave.gradi)
	Nave.ferma_a(-1.0)
	check(Nave.giu.x < -0.05, "e dall'altra parte")
	Nave.riparti()


func _appesi() -> void:
	print("Le cose appese")
	Nave.imposta_forza(1.0, 0.0)
	var girato := Node3D.new()
	girato.rotation.y = 1.1
	mondo.add_child(girato)
	var l := MeshInstance3D.new()
	girato.add_child(l)
	l.global_position = Vector3(2, 1, 0)
	var com_era := l.transform
	var a := Nave.appendi(l, Vector3(2, 2, 0), 1.0)
	Nave.ferma_a(1.0)
	await _passi(2)
	check(l.global_position.x > 2.08 and absf(l.global_position.z) < 0.05, "pende con la nave, anche in un genitore girato")
	check(absf(l.global_position.distance_to(Vector3(2, 2, 0)) - 1.0) < 0.001, "la distanza dal perno non cambia")
	Nave.riparti()
	var limite := true
	for i in 1500:
		await _passi(1)
		limite = limite and a.pende.length() <= a.limite + 0.0001
	check(limite, "mai oltre il limite in 25 secondi")
	Nave.sfasa(a, &"ferma", 4.0)
	await _passi(180)
	check(absf(l.global_position.x - 2.0) < 0.02, "sfasata «ferma»: a piombo con la stanza (%.3f)" % (l.global_position.x - 2.0))
	Nave.stacca(a)
	check(l.transform.is_equal_approx(com_era), "staccata: com'era")
	Nave.appendi(l, Vector3(2, 2, 0), 1.0)
	girato.free()
	await _passi(30)
	check(Nave._appesi.is_empty(), "il nodo morto si dimentica")


func _estremi() -> void:
	print("I fine corsa")
	var conta := [0, true]
	var f := func(lato: int, u: float):
		conta[0] += 1
		conta[1] = conta[1] and signf(u) == signf(lato)
	Nave.estremo.connect(f)
	await _passi(60 * 60)
	Nave.estremo.disconnect(f)
	check(conta[0] >= 7 and conta[0] <= 14 and conta[1], "in un minuto %d fine corsa, dal lato giusto" % conta[0])


func _zone() -> void:
	print("Le zone")
	var p := CharacterBody3D.new()
	mondo.add_child(p)
	var vecchio: Variant = GameState.player
	GameState.player = p as Node as Player
	if GameState.player == null:
		p.free()
		p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
		mondo.add_child(p)
		GameState.player = p
	p.global_position = Vector3(0, 0, 0)
	var grande := ZonaNave.crea(&"grande", Vector3.ZERO, Vector3(20, 10, 20), 0.8, 0.4)
	mondo.add_child(grande)
	check(Nave.zona == grande and is_equal_approx(Nave.forza, 0.8), "il giocatore c'è già: vale subito")
	var piccola := ZonaNave.crea(&"piccola", Vector3.ZERO, Vector3(4, 4, 4), 0.2, 0.9)
	mondo.add_child(piccola)
	check(Nave.zona == piccola and is_equal_approx(Nave.aria, 0.9), "di due vale la più piccola")
	piccola.free()
	check(Nave.zona == grande, "tolta, torna l'altra")
	grande.free()
	check(Nave.zona == null, "e poi nessuna")
	GameState.player = vecchio
	p.free()
	await _passi(2)


func _fulmine() -> void:
	print("Il fulmine")
	var visto := [0.0, 0.0, 0]
	var ombra := Node3D.new()
	mondo.add_child(ombra)
	Nave.svela(ombra)
	check(not ombra.visible, "quello che si svela prima è nascosto")
	Nave.tuono.connect(func(_f: float, km: float): visto[0] = km, CONNECT_ONE_SHOT)
	Nave.fulmine(1.0, 1.0, true)
	check(ombra.visible, "nel primo impulso si vede")
	check(Nave.lampo_verso.x < -0.7 and Nave.lampo_verso.y < 0.4, "il radente viene basso da ovest")
	var prima := 0.0
	var picchi := 0
	for i in 60:
		await _passi(1)
		visto[1] = maxf(visto[1], Nave.lampo_adesso)
		if Nave.lampo_adesso > prima + 0.05:
			picchi += 1 if visto[2] == 0 else 0
			visto[2] = 1
		else:
			visto[2] = 0
		prima = Nave.lampo_adesso
	check(visto[1] > 0.5, "si accende (%.2f)" % visto[1])
	check(picchi <= 3, "al più tre impulsi in un secondo (%d)" % picchi)
	check(not ombra.visible, "dopo, niente")
	check(visto[0] == 0.0, "il tuono non è ancora arrivato")
	await _passi(130)
	check(visto[0] == 1.0 and Nave.lampo_adesso < 0.02, "arriva dopo 2,9 s per km (km %.1f, lampo %.3f)" % [visto[0], Nave.lampo_adesso])


func _onda() -> void:
	print("La grande onda")
	Nave.onde_grandi = true
	Nave.imposta_forza(0.3, 0.0)
	Nave.vieta_onda(&"scala", true)
	check(not Nave.grande_onda(), "sulla scala no")
	Nave.vieta_onda(&"scala", false)
	var fasi: Array = []
	var f := func(fase: StringName, _tra: float): fasi.append(fase)
	Nave.onda.connect(f)
	check(Nave.grande_onda(1), "adesso sì")
	check(not Nave.grande_onda(1), "due insieme no")
	var massimo := 0.0
	var minimo := 0.0
	var salto := 0.0
	var sopra := 0
	var prima: float = Nave.gradi
	for i in 60 * 10:
		await _passi(1)
		sopra += 1 if Nave.onda_sopra() >= 0.0 else 0
		massimo = maxf(massimo, Nave.gradi)
		minimo = minf(minimo, Nave.gradi)
		salto = maxf(salto, absf(Nave.gradi - prima))
		prima = Nave.gradi
	Nave.onda.disconnect(f)
	check(fasi == [&"annuncio", &"vuoto", &"colpo", &"coda", &"fine"], "le fasi, in ordine")
	check(massimo > 5.0 and minimo < -6.0, "da una parte e poi dall'altra (%.1f, %.1f)" % [massimo, minimo])
	check(sopra > 54 and sopra < 78, "sopra la cupola passa e se ne va, circa un secondo (%d fotogrammi su 60)" % sopra)
	check(salto < 0.5, "senza scatti (%.2f gradi in un fotogramma)" % salto)
	check(absf(Nave.u - Nave.angolo()) < 0.001, "poi torna in fase")
	check(not Nave.grande_onda(), "non due in sei minuti")


func _fiato() -> void:
	print("Il mare trattiene il fiato")
	Nave.trattieni(2.0)
	await _passi(40)
	var t: float = Nave.tempo
	var w: float = WaterManager.time
	await _passi(60)
	check(Nave.tempo == t and WaterManager.time == w and Nave.ritmo == 0.0, "tutto fermo, anche l'acqua")
	await _passi(60)
	check(Nave.tempo > t and WaterManager.time > w and Nave.ritmo == 1.0, "e poi riparte da dov'era")


	var lei := Node3D.new()
	mondo.add_child(lei)
	lei.position = Vector3(3, 1, 0)
	Regista.azzera()
	check(SalaNave.trattieni_il_fiato(lei, 1.0), "la scena parte")
	check(not SalaNave.trattieni_il_fiato(lei, 1.0), "e non due volte")
	await _passi(40)
	check(Nave.ritmo == 0.0 and Nave.richiamo == lei.position and Nave.richiamo_quanto == 1.0, "tutto fermo, il rosa viene da lei")
	await _passi(80)
	check(get_tree().root.get_node_or_null(^"FiatoDelMare") == null and Nave.richiamo_di == null and Nave.ritmo == 1.0, "si libera da sé")
	check(not SalaNave.trattieni_il_fiato(lei), "una volta sola per partita")


func _culla() -> void:
	print("La culla e la quiete")
	var quando: Array[float] = []
	var f := func(): quando.append(Nave.tempo)
	Nave.zero.connect(f)
	await _passi(60 * 55)
	Nave.zero.disconnect(f)
	var peggio := 0.0
	for i in range(1, quando.size()):
		peggio = maxf(peggio, absf(quando[i] - quando[i - 1] - Nave.CULLA))
	check(quando.size() in [5, 6] and peggio < 0.6, "un battito ogni 10,7 s (%d, scarto %.2f s)" % [quando.size(), peggio])
	var l := Node3D.new()
	mondo.add_child(l)
	var a := Nave.appendi(l, Vector3(0, 1, 0), 3.0)
	Nave.imposta_forza(0.9, 0.0)
	await _passi(200)
	Nave.quiete(0.4)
	await _passi(30)
	check(Nave.gradi == 0.0 and Nave.u == 0.0 and Nave.forza == 0.0 and Nave.giu == Vector3.DOWN, "in quattro decimi tutto a piombo")
	check(a.pende.length() < 0.0005 and a.velocita.length() < 0.0005, "anche le cose appese, ferme")
	Nave.fulmine(1.0, 0.1)
	await _passi(120)
	check(Nave.lampo_adesso == 0.0 and Nave.gradi == 0.0, "niente fulmini, e ci resta")
	Nave.spinta(2.0, 1.0)
	await _passi(12)
	check(Nave.gradi > 0.8, "il colpo si sente (%.1f gradi)" % Nave.gradi)
	await _passi(60)
	check(Nave.gradi == 0.0, "e finisce")
	Nave.riparti()


func _passi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_no += 1
		print("  NO  ", cosa)
