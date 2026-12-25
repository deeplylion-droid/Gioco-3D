extends Node
## CI: {"nome": "Torre: la conta è giusta e stretta (0.8.0)"}
## La conta col giocatore che corre davvero, nella torre vera, dall'ultima pedana alta alla bocca del serpente: chi corre
## sente almeno sette colpi e non viene preso; chi cammina, e chi riparte dal checkpoint a -15, arriva; chi si ferma no.
## La strada davanti resta accesa. Stampa i tempi (servono a [constant ContaTorre.MANCA]).
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/torre/test_conta_corsa.gd

var _ko := 0
var torre: SalaTorre
var p: Player


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	get_tree().current_scene = self     # (le mani cercano la scena)
	torre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	torre.oblo_lei = false
	add_child(torre)
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await get_tree().physics_frame
	for giro in [["chi corre senza sbagliare", 4, true, 7, 0.0], ["chi cammina", 4, false, 8, 0.0], ["chi corre ed esita", 4, true, 9, 0.9],
			["chi riparte da -15", 5, true, 3, 0.0], ["chi riparte da -15 ed esita", 5, true, 4, 0.9]]:
		var r := await _corri(giro[1], giro[2], giro[4])
		print("   ", giro[0], ": ", r)
		ok(r["arrivato"], "%s arriva alla bocca (%.1f s)" % [giro[0], r["t"]])
		ok(r["colpi"] >= giro[3], "%s ha il buio addosso: %d colpi" % [giro[0], r["colpi"]])
	var c := _nuova()
	p.teleport(SalaTorre.b([33.0, 13.0, -19.9]))
	c.comincia()
	var preso := [false]
	c.finita.connect(func(): preso[0] = true)
	var t := 0.0
	while t < 25.0 and not preso[0]:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok(preso[0], "chi resta fermo viene preso (%.1f s)" % t)
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)


## Una conta nuova al posto di quella finita (nel gioco si ricarica la sala). Senza la presa: qui conta solo "finita".
func _nuova() -> ContaTorre:
	if torre.conta_nodo:
		torre.conta_nodo.free()
	var c := ContaTorre.new()
	c.torre = torre
	torre.add_child(c)
	torre.conta_nodo = c
	return c


## [param esita]: secondi fermo a guardarsi attorno a ogni punto della strada raggiunto a piedi.
func _corri(k: int, corre: bool, esita: float) -> Dictionary:
	var c := _nuova()
	var finita := [false]
	c.finita.connect(func(): finita[0] = true)
	var tratti: Array = torre.dati["tratti"]
	p.teleport(SalaTorre.b(tratti[k]["entrata"]) + Vector3.UP * 0.2)
	p.water_pack.set_tank_amount(20.0)
	for i in 10:
		await get_tree().physics_frame
	# i punti della strada: ingresso e discesa di ogni tratto, poi i gradini e la bocca
	var strada: Array = []
	for j in range(k, 6):
		if j == 5 and k < 5:
			strada.append([SalaTorre.b([34.7, 21.6, -15.0]), 5, false])     # intorno al traliccio della pedana a -15
			strada.append([SalaTorre.b([34.8, 18.7, -15.0]), 5, false])
		strada.append([SalaTorre.b(tratti[j]["entrata"]), j, false])
		strada.append([SalaTorre.b(tratti[j]["a"]), j, tratti[j]["salti"][-1] == "getto"])
	strada.append([SalaTorre.b([37.0, 17.4, -19.0]), 6, false])
	strada.append([SalaTorre.b([39.6, 17.4, -18.3]), 6, false])
	Input.action_press(&"move_forward")
	if corre:
		Input.action_press(&"sprint")
	var i := 0
	var t := 0.0
	var quote := {}
	var da := -1.0
	var getto := false
	var fermo := 0.0
	var contro := 0
	var rimesso := false
	while t < 40.0 and not finita[0] and not c._chiusa:
		var m: Vector3 = strada[i][0]
		var q := p.global_position
		var d := Vector2(m.x - q.x, m.z - q.z)
		if d.length() < (0.25 if i == strada.size() - 2 else 0.7) and not getto and i < strada.size() - 1:
			i += 1
			fermo = esita if p.is_on_floor() and not p.is_sliding and i > 1 and not rimesso else 0.0
			continue
		# (un salto storto lascia di lato alla bocca, contro il bordo: chi gioca lo vede e si rimette in mezzo, questa prova spingeva e basta)
		contro = contro + 1 if i == strada.size() - 1 and fermo <= 0.0 and absf(m.z - q.z) > 0.4 and Vector2(p.velocity.x, p.velocity.z).length() < 0.6 else 0
		if contro > 20:
			contro = 0
			rimesso = true
			i -= 1
			continue
		if fermo > 0.0:
			fermo -= 1.0 / 60.0
			Input.action_release(&"move_forward")
		elif not getto:
			Input.action_press(&"move_forward")
		# col getto in basso si resta girati com'era lo scivolo finché non si atterra (come fa test_torre)
		if strada[i][2] and p.is_sliding and d.length() < 3.0 and not getto:
			getto = true
			p.set_look(p.yaw, deg_to_rad(-80.0))
			Input.action_press(&"spray")
			Input.action_release(&"move_forward")
		if getto and p.is_on_floor() and not p.is_sliding:
			getto = false
			Input.action_release(&"spray")
			Input.action_press(&"move_forward")
			i = maxi(i, strada.find(strada[i]) + (1 if strada[i][2] else 0))
		if not getto:
			p.set_look(atan2(-d.x, -d.y), 0.0)
		# (l'ultimo gradino della bocca si salta)
		if i >= strada.size() - 2 and p.is_on_floor() and Engine.get_physics_frames() % 40 == 0:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if OS.has_environment("PASSI") and Engine.get_physics_frames() % 30 == 0:
			print("   passo %.1f i%d " % [t, i], q.snapped(Vector3.ONE * 0.1), " v ", p.velocity.snapped(Vector3.ONE * 0.1), " muro ", p.is_on_wall(), " getto ", getto, " scivola ", p.is_sliding, " ", p.get_last_slide_collision().get_collider() if p.get_last_slide_collision() else "")
		if c.in_corso and da < 0.0:
			da = t
		for y in [-13.6, -15.0, -17.6, -19.0]:
			if q.y < y and not quote.has(y):
				quote[y] = snappedf(t, 0.1)
	for a in [&"move_forward", &"sprint", &"spray", &"jump"]:
		Input.action_release(a)
	return {"arrivato": c._chiusa and not finita[0], "t": snappedf(t, 0.1), "colpi": c.n, "comincia": snappedf(da, 0.1), "quote": quote, "punto": i, "dove": p.global_position.snapped(Vector3.ONE * 0.1)}
