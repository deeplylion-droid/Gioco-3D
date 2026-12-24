extends Node
## La conta della torre, senza schermo: nella torre vera, dieci colpi, il buio che scende dall'alto, il nono che lascia la
## bocca e il pozzo; chi imbocca il tubo la ferma; dal terzo colpo si arriva sempre in tempo a passo normale.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/torre/test_conta.gd

var _ko := 0


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	var torre: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	torre.oblo_lei = false
	torre.conta = true
	add_child(torre)
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await get_tree().physics_frame
	# (sul bordo della vasca del fondo, lontano dalla bocca)
	p.teleport(torre.global_transform * SalaTorre.b([33.0, 13.0, -19.9]))
	var c := torre.conta_nodo
	ok(c != null, "la conta c'è")
	if c == null:
		get_tree().quit(1)
		return
	var tempi: Array[float] = []
	var accese: Array[int] = []
	var t := [0.0]
	c.colpo.connect(func(_n: int): tempi.append(t[0]))
	var luci := torre.get_node(^"Luci").find_children("*", "Light3D", true, false).filter(func(l): return l.light_energy > 0.0 and l.is_visible_in_tree())
	print("   luci della torre accese prima: ", luci.size())
	c.comincia()
	var fine := [false]
	c.finita.connect(func(): fine[0] = true)
	while t[0] < 25.0 and not fine[0]:
		await get_tree().physics_frame
		t[0] += 1.0 / 60.0
		if tempi.size() > accese.size() and t[0] > tempi[-1] + 0.4:
			accese.append(luci.filter(func(l): return l.visible and l.light_energy > 0.01).size())
	print("   colpi a ", tempi.map(func(x): return snappedf(x, 0.01)), " luci accese dopo ognuno ", accese)
	ok(tempi.size() == 10, "dieci colpi")
	var cala := true
	for i in range(1, accese.size()):
		cala = cala and accese[i] <= accese[i - 1]
	ok(cala and accese.size() == 10 and accese[2] < luci.size() and accese[9] == 0, "il buio scende fino in fondo")
	ok(torre._lei.all(func(l): return l.visible and l.light_energy > 0.0), "il rosa del pozzo resta")
	ok(fine[0] and GameState.is_dying, "chi resta lì, dopo l'avviso intero, viene preso")
	# dal terzo colpo alla presa, contro la strada più lunga del fondo (tutta la pianta, 20 m) a passo normale
	ok(t[0] - tempi[2] > 20.0 / p.walk_speed, "dal terzo colpo c'è tempo a passo normale (%.1f s)" % (t[0] - tempi[2]))
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)
