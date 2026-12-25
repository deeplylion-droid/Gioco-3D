extends RefCounted
## I passi della strada vera, gli stessi per test_strada, test_presa_vera e test_strada_080: si cammina col tasto avanti e lo
## sguardo, si preme E guardando la cosa, si spruzza col tasto del getto. Niente teletrasporti qui dentro.
## Chi lo usa: const PASSI := preload("res://tests/strada_passi.gd"); var s := PASSI.new(self, check)

var chi: Node
var check: Callable
var p: Player:
	get:
		return GameState.player if GameState.player and is_instance_valid(GameState.player) else null


func _init(nodo: Node, controlla: Callable) -> void:
	chi = nodo
	check = controlla


func passi(n: int) -> void:
	for i in n:
		await chi.get_tree().physics_frame


## Aspetta che [param f] sia vera, al più [param secondi] di gioco. Vero se è successo.
func finche(f: Callable, secondi: float) -> bool:
	for i in int(secondi * 60.0):
		if f.call():
			return true
		await chi.get_tree().physics_frame
	return f.call()


func guarda(q: Vector3) -> void:
	p.look_at_point(q)


## Preme E guardando [param cosa], finché [param fatto] non è vera (chi gioca ci riprova), al più [param volte].
func usa(cosa: Node3D, fatto: Callable, volte := 3, pausa := 60) -> bool:
	for k in volte:
		if fatto.call():
			return true
		if cosa and is_instance_valid(cosa):
			guarda((cosa as Interactable).centro() if cosa is Interactable else cosa.global_position)
		await passi(4)
		Input.action_press(&"interact")
		await passi(2)
		Input.action_release(&"interact")
		for i in pausa:
			if fatto.call():
				return true
			await passi(1)
	return fatto.call()


## Il getto tenuto su [param cosa] finché [param fatto] non è vera.
func spruzza(cosa: Node3D, fatto: Callable, secondi := 6.0) -> bool:
	Input.action_press(&"spray")
	var si := false
	for i in int(secondi * 60.0):
		if fatto.call():
			si = true
			break
		if is_instance_valid(cosa):
			guarda(cosa.global_position)
		await passi(1)
	Input.action_release(&"spray")
	return si or fatto.call()


func cammina(t: Vector3, secondi := 15.0, vicino := 0.3) -> bool:
	Input.action_press(&"move_forward")
	var arrivato := false
	var fermo := 0
	var prima := p.global_position
	for i in int(secondi * 60.0):
		if p == null:
			break
		var d := t - p.global_position
		if Vector2(d.x, d.z).length() < vicino:
			arrivato = true
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		await chi.get_tree().physics_frame
		if i % 60 == 59 and p:
			fermo = fermo + 1 if p.global_position.distance_to(prima) < 0.05 else 0
			prima = p.global_position
			if fermo >= 3:
				break
	Input.action_release(&"move_forward")
	return arrivato


## Per tutti i punti. Se si ferma dice dove, e chi lo ha fermato.
func vai(nome: String, punti: Array, secondi := 15.0) -> bool:
	for k in punti.size():
		if not await cammina(punti[k], secondi):
			check.call(false, "%s: fermo in %s andando verso il punto %d %s%s" % [nome, p.global_position.snapped(Vector3.ONE * 0.01) if p else "(morto)",
				k, (punti[k] as Vector3).snapped(Vector3.ONE * 0.01), contro_chi()])
			return false
	check.call(true, nome)
	return true


## Che cosa tocca il giocatore di lato, adesso.
func contro_chi() -> String:
	if p == null:
		return ""
	var nomi := {}
	for k in p.get_slide_collision_count():
		var c := p.get_slide_collision(k)
		if absf(c.get_normal().y) < 0.6 and c.get_collider() is Node:
			nomi[String((c.get_collider() as Node).get_path()).trim_prefix("/root/SalaPrincipale/")] = true
	return ", contro " + ", ".join(nomi.keys()) if not nomi.is_empty() else ""


## Lo zaino-pompa sulla rastrelliera: il primo E tira il fiocco, il secondo lo prende.
func prendi_zaino(sala: Node) -> void:
	var z := sala.find_children("*", "PackPickup", true, false)
	if z.is_empty():
		check.call(false, "nello stanzino non c'è lo zaino-pompa")
		return
	var preso := func() -> bool: return p.water_pack.equipped and p.has_item(&"zaino_pompa")
	var regalo := (z[0] as Node).get_node_or_null(^"../../Regalo") as Interactable
	if regalo and regalo.enabled:
		await usa(regalo, func() -> bool: return not is_instance_valid(regalo) or not regalo.enabled, 1, 10)
		await finche(func() -> bool: return is_instance_valid(z[0]) and (z[0] as Interactable).enabled, 4.0)
	await usa(z[0] as Node3D, preso, 2)
	check.call(preso.call(), "nello stanzino si scioglie il fiocco e si prende lo zaino-pompa (in %s, la mano su %s)" % [
			p.global_position.snapped(Vector3.ONE * 0.01), p.interactor.current])


## Dal magazzino col lettore (la tessera in tasca) alla serranda aperta: l'agnellino la ruba, lo scivolo, il canyon, la parete dei
## peluche, il covo, l'argano e il montacarichi mentre lei conta, il lettore.
func deposito(sala: Node) -> void:
	var d := sala.get_node(^"Risalita/Deposito") as DepositoARichiesta
	var let := sala.get_node(^"Tecnici/Logica/LettoreTessera") as LettoreTessera
	var tessere := func() -> int: return int(p.inventory.get(&"keycard", 0))
	check.call(await finche(func() -> bool: return AttesaZone.e_pronta(DepositoARichiesta.ZONA), 90.0), "il deposito si costruisce mentre si gioca")
	await vai("fino al lettore", [Vector3(-15.1, 0, 23.5), Vector3(-15.8, 0, 21.6)])
	await passi(5)
	check.call(d.tessera.stato == TesseraRubata.Stato.RUBATA and tessere.call() == 0, "l'agnellino ruba la tessera davanti al lettore")
	check.call(await finche(func() -> bool: return d.scivolo.aperto and d.tessera._corpo == null, 10.0), "sparisce nella bocca dello scivolo, che resta aperta")
	await vai("fino alla bocca dello scivolo", [Vector3(-15.1, 0, 24.0), Vector3(-15.1, 0, 28.3), Vector3(-17.2, 0, 28.8)])
	await cammina(Vector3(-19.0, 0, 28.8), 4.0)
	await finche(func() -> bool: return p.binario == null and p.is_on_floor() and p.global_position.y < -1.0, 12.0)
	await passi(40)
	check.call(absf(p.global_position.y - DepositoPremi.PIANO) < 0.1, "giù per lo scivolo dei pacchi, in piedi nel deposito (%s)" % p.global_position.snapped(Vector3.ONE * 0.01))
	await vai("il canyon e la sala fino alla parete dei premi", [Vector3(-26.1, 0, 28.8), Vector3(-26.1, 0, 26.0), Vector3(-28.8, 0, 26.0), Vector3(-28.8, 0, 29.1),
		Vector3(-31.4, 0, 29.2), Vector3(-32.95, 0, 28.75), Vector3(-34.4, 0, 29.2), Vector3(-35.45, 0, 29.1)])
	var parete := d.stanza.premi
	var lui := parete.parete.bambino.global_position + Vector3.UP * 0.5
	await cammina(Vector3(-35.35, 0, clampf(lui.z, 23.6, 29.3)))
	for i in 420:
		if parete.risolta:
			break
		guarda(lui)
		await passi(1)
	await passi(200)
	check.call(parete.risolta, "fra i peluche si trova lui guardandolo: scappa e la tenda cade")
	await vai("nel covo", [Vector3(-35.4, 0, 26.0), Vector3(-38.6, 0, 26.0)])
	var covo := d.stanza.covo
	var presa := covo.cassetta.get_node_or_null(^"TesseraRitrovata") as Pickup
	if p.water_pack.tank_amount < 3.0:
		print("  (scorciatoia: nella tanica non c'era acqua, 6 litri)")
		p.water_pack.set_tank_amount(6.0)
	await spruzza(covo.paletta, func() -> bool: return covo.e_scesa() or presa.enabled, 6.0)
	check.call(await finche(func() -> bool: return covo.e_scesa() and presa.enabled, 6.0), "un getto sulla paletta e la cassetta scende")
	await vai("in fondo alla rulliera", [Vector3(-39.0, 0, 23.9)])
	await usa(presa, func() -> bool: return tessere.call() == 1)
	check.call(d.tessera.stato == TesseraRubata.Stato.RIPRESA and tessere.call() == 1, "la tessera ripresa con E")
	await passi(200)
	var conta := (d.stanza.get_node(^"ContaDeposito") as ContaDeposito).conta
	await finche(func() -> bool: return conta.fase == ContaLei.Fase.CONTA, 30.0)
	await vai("mentre lei conta, fino all'argano", [Vector3(-38.4, 0, 21.5), Vector3(-34.6, 0, 21.3), Vector3(-33.35, 0, 21.3)])
	await usa(d.argano, func() -> bool: return d.montacarichi.stato != Montacarichi.Stato.FERMO_SU)
	check.call(d.montacarichi.stato == Montacarichi.Stato.SCENDE, "l'argano fa scendere il montacarichi")
	await vai("dietro il riparo", [Vector3(-32.0, 0, 21.55)])
	Input.action_press(&"crouch")
	await finche(func() -> bool: return d.montacarichi.stato == Montacarichi.Stato.FERMO_GIU, 45.0)
	Input.action_release(&"crouch")
	check.call(d.montacarichi.stato == Montacarichi.Stato.FERMO_GIU and not GameState.is_dying, "il montacarichi è giù e dietro il riparo lei non ti trova")
	await finche(func() -> bool: return conta.fase == ContaLei.Fase.CONTA, 30.0)
	await vai("fino al montacarichi", [Vector3(-29.0, 0, 21.5), Vector3(-27.7, 0, 22.0), Vector3(-27.6, 0, 23.2), Vector3(-23.0, 0, 23.2),
		Vector3(-21.4, 0, 21.5), Vector3(-19.45, 0, 21.5)])
	await finche(func() -> bool: return d.montacarichi.stato == Montacarichi.Stato.FERMO_SU, 25.0)
	await passi(70)
	check.call(absf(p.global_position.y) < 0.1, "il montacarichi porta su (y %.2f)" % p.global_position.y)
	await vai("dal montacarichi al lettore", [Vector3(-16.6, 0, 21.5), Vector3(-16.3, 0, 21.3)])
	await usa(let, func() -> bool: return let.aperto)
	check.call(let.aperto, "la tessera nel lettore col tasto E: verde")
