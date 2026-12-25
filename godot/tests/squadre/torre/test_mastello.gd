extends Node
## CI: {"nome": "Torre: il mastello a -12 riempie la tanica fra i due salti col getto (0.8.0)"}
## La strada vera, coi litri contati: si parte da -9 con la tanica piena, si salta col getto, sulla pedana a -12 si va al mastello e si
## aspira col gesto di sempre fino all'orlo, si salta da -12 e si arriva a -15. E il mastello non sta dove si atterra né davanti
## all'imbocco, non finisce, e intanto la conta non parte.

var _ko := 0
var torre: SalaTorre
var p: Player


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	get_tree().current_scene = self
	torre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	torre.oblo_lei = false
	add_child(torre)
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	for i in 4:
		await get_tree().physics_frame
	var m := torre.get_node_or_null(^"Mastello") as MastelloTorre
	ok(m != null, "il mastello c'è")
	var arrivo := SalaTorre.b(torre.dati["tratti"][3]["a"])
	var imbocco := SalaTorre.b(torre.dati["tratti"][4]["entrata"])
	var qui := m.global_position
	ok(Vector2(qui.x - arrivo.x, qui.z - arrivo.z).length() > 3.0, "lontano da dove si atterra (%.1f m)" % Vector2(qui.x - arrivo.x, qui.z - arrivo.z).length())
	ok(Vector2(qui.x - imbocco.x, qui.z - imbocco.z).length() > 1.6, "non davanti all'imbocco (%.1f m)" % Vector2(qui.x - imbocco.x, qui.z - imbocco.z).length())
	p.water_pack.set_tank_amount(p.water_pack.tank_capacity)
	ok(await _salta(3), "da -9 si arriva sulla pedana a -12")
	var resta := p.water_pack.tank_amount
	print("   dopo il primo salto restano %.1f litri su %.0f" % [resta, p.water_pack.tank_capacity])
	# a piedi dal punto dove si atterra, attorno al traliccio, fino al mastello
	for meta in [[23.2, 19.0], [24.2, 18.7], [26.6, 18.75]]:
		await _cammina(SalaTorre.b([meta[0], meta[1], -12.0]))
	var testa := p.get_eye_position()
	var mira := qui + Vector3.UP * 0.66 - testa
	p.set_look(atan2(-mira.x, -mira.z), atan2(mira.y, Vector2(mira.x, mira.z).length()))
	Input.action_press(&"suck")
	var t := 0.0
	while t < 8.0 and p.water_pack.tank_amount < p.water_pack.tank_capacity - 0.05:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release(&"suck")
	ok(p.water_pack.tank_amount > p.water_pack.tank_capacity - 0.1, "la tanica si riempie in %.1f s (da %.1f litri)" % [t, resta])
	ok(m.can_give_water(), "e il mastello ne ha ancora")
	ok(torre.conta_nodo.n == 0 and not torre.conta_nodo.in_corso, "la conta non è ancora partita")
	await _cammina(SalaTorre.b([27.6, 19.9, -12.0]))
	await _cammina(imbocco)
	ok(await _salta(4, false), "da -12 si arriva sulla pedana a -15")
	print("   dopo il secondo salto restano %.1f litri" % p.water_pack.tank_amount)
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)


func _cammina(meta: Vector3) -> void:
	Input.action_press(&"move_forward")
	for i in 60 * 8:
		var d := Vector2(meta.x - p.global_position.x, meta.z - p.global_position.z)
		if d.length() < 0.35:
			break
		p.set_look(atan2(-d.x, -d.y), 0.0)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	var d := Vector2(meta.x - p.global_position.x, meta.z - p.global_position.z)
	if d.length() > 0.6:
		print("   (fermo a %s, volevo %s)" % [p.global_position.snapped(Vector3.ONE * 0.1), meta.snapped(Vector3.ONE * 0.1)])
	for i in 10:
		await get_tree().physics_frame


## Il tratto [param k] col getto in basso negli ultimi metri, come test_torre. Vero se si arriva in piedi sulla pedana dopo.
func _salta(k: int, metti := true) -> bool:
	var tr: Dictionary = torre.dati["tratti"][k]
	var avanti := SalaTorre.b(tr["verso"])
	var decollo := SalaTorre.b(tr["a"])
	var quota := float(torre.dati["checkpoint"][k + 1]["pos"][2])
	if metti:
		p.teleport(SalaTorre.b(tr["entrata"]) + Vector3.UP * 0.2)
	p.set_look(atan2(-avanti.x, -avanti.z), 0.0)
	Input.action_press(&"move_forward")
	var getto := false
	var arrivato := false
	for i in 60 * 12:
		await get_tree().physics_frame
		if p.is_sliding and Vector2(p.velocity.x, p.velocity.z).length() > 2.5:
			Input.action_release(&"move_forward")
		if not getto and p.is_sliding and Vector2(p.global_position.x - decollo.x, p.global_position.z - decollo.z).length() < 3.0:
			getto = true
			p.set_look(p.yaw, deg_to_rad(-80.0))
			Input.action_press(&"spray")
		if p.global_position.y < quota - 1.0:
			break
		if getto and p.is_on_floor() and not p.is_sliding:
			arrivato = absf(p.global_position.y - quota) < 0.6
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"spray")
	p.set_look(p.yaw, 0.0)
	return arrivato
