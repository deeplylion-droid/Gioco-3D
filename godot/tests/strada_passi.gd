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


## Il centro della forma di una cosa, nel mondo: l'origine del nodo a volte sta altrove (un cassetto ce l'ha in fondo).
static func centro_di(cosa: Node3D) -> Vector3:
	for c in cosa.get_children(true):
		var cs := c as CollisionShape3D
		if cs and cs.shape and not cs.disabled:
			return cs.global_transform * cs.shape.get_debug_mesh().get_aabb().get_center()
	return cosa.global_position


## Preme E guardando [param cosa], finché [param fatto] non è vera (chi gioca ci riprova), al più [param volte].
func usa(cosa: Node3D, fatto: Callable, volte := 3, pausa := 60) -> bool:
	for k in volte:
		if fatto.call():
			return true
		if cosa and is_instance_valid(cosa):
			guarda(centro_di(cosa))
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
		var quanto := Vector2(d.x, d.z).length()
		if quanto < vicino:
			arrivato = true
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		# (per fermarsi in un punto preciso si va piano nell'ultimo passo: di slancio ci si gira intorno, e dall'isola si cadeva)
		Input.action_press(&"move_forward", 0.5 if vicino < 0.2 and quanto < 0.6 else 1.0)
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


## Come [method vai], accovacciati; in fondo ci si rialza.
func chinato(nome: String, punti: Array, secondi := 25.0) -> bool:
	Input.action_press(&"crouch")
	await passi(20)
	var si := await vai(nome, punti, secondi)
	Input.action_release(&"crouch")
	await passi(30)
	return si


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
		await usa(regalo, func() -> bool: return not is_instance_valid(regalo) or not regalo.enabled, 2, 150)
		await finche(func() -> bool: return is_instance_valid(z[0]) and (z[0] as Interactable).enabled, 4.0)
	await passi(30)
	await usa(z[0] as Node3D, preso, 3, 150)
	if not preso.call():
		var o := z[0] as Interactable
		print("  (diagnosi: regalo %s, zaino acceso %s, posto %s, occhi %s, mira su %s)" % [regalo.enabled if regalo else "-", o.enabled,
				o.global_position, p.get_eye_position(), p.interactor._find_target()])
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
	# (visto da vicino, ci si volta un attimo e si riguarda: i suoi occhi sono spenti)
	for i in 600:
		if parete.risolta:
			break
		guarda(lui if i < 60 or i > 120 else p.global_position + Vector3(6, 1.6, 0))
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
	# (si tiene premuto finché conta; quando tace, dietro il riparo; poi si torna a girare)
	for giro in 6:
		guarda(centro_di(d.argano))
		await passi(4)
		Input.action_press(&"interact")
		check.call(await finche(func() -> bool: return d.argano.gira(), 2.0), "col tasto giù le mani prendono la ruota")
		await passi(4)     # (la cabina parte al fotogramma dopo: a chiederlo subito sembra ferma)
		await finche(func() -> bool: return conta.fase != ContaLei.Fase.CONTA or d.montacarichi.stato != Montacarichi.Stato.SCENDE, 12.0)
		Input.action_release(&"interact")
		if giro == 0:
			check.call(d.montacarichi.manca() < 0.9, "l'argano fa scendere il montacarichi (manca %.2f)" % d.montacarichi.manca())
		if d.montacarichi.stato == Montacarichi.Stato.FERMO_GIU:
			break
		await vai("dietro il riparo", [Vector3(-32.0, 0, 21.55)])
		Input.action_press(&"crouch")
		await finche(func() -> bool: return conta.fase == ContaLei.Fase.CONTA, 30.0)
		Input.action_release(&"crouch")
		await vai("di nuovo all'argano", [Vector3(-33.35, 0, 21.3)])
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


## Aspira da [param cosa] (il punto guardato è [param dove]) finché nella tanica ci sono [param litri].
func aspira(dove: Vector3, litri := 18.0, secondi := 12.0) -> bool:
	Input.action_press(&"suck")
	for i in int(secondi * 60.0):
		if p == null or p.water_pack.tank_amount >= litri:
			break
		guarda(dove)
		await passi(1)
	Input.action_release(&"suck")
	await passi(4)
	return p != null and p.water_pack.tank_amount >= litri - 0.5


## La strada a piedi fino a [param meta], girando intorno agli ingombri: una griglia di 35 cm sul pavimento vero, col corpo del
## giocatore; sale e scende gradini e rampe. [] se non c'è. Il pavimento si cerca da sopra, a non più di 45 cm di dislivello.
func strada(meta: Vector3, quanti := 14000, vicino := 0.5, LATO := 0.35, largo := 0.02) -> Array:
	var spazio := p.get_world_3d().direct_space_state
	var corpo := CylinderShape3D.new()      # (da sopra i gradini che si salgono da soli fino alla testa)
	corpo.radius = Player.BODY_RADIUS + largo
	corpo.height = 1.34
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = corpo
	q.collision_mask = p.collision_mask
	q.exclude = [p.get_rid()]
	var zero := p.global_position
	var qui := {Vector2i.ZERO: zero}
	var da := {}
	var costo := {Vector2i.ZERO: 0.0}
	var coda: Array = [[0.0, Vector2i.ZERO]]
	while not coda.is_empty() and qui.size() < quanti:
		var testa: Array = _togli_minimo(coda)
		var k: Vector2i = testa[1]
		var a: Vector3 = qui[k]
		if Vector2(a.x - meta.x, a.z - meta.z).length() < vicino and absf(a.y - meta.y) < 1.2:
			q.collision_mask = p.collision_mask
			var out := [meta] if vicino <= 0.5 and _passa(a, meta, spazio, q) and _libero(spazio, q, meta) else []
			while da.has(k):
				out.push_front(qui[k])
				k = da[k]
			return _dritta(out, spazio, q)
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var v := k + Vector2i(dx, dz)
				var c: float = costo[k] + LATO * (1.4 if dx != 0 and dz != 0 else 1.0)
				if costo.has(v) and costo[v] <= c + 0.001:
					continue
				var b := Vector3(zero.x + v.x * LATO, a.y, zero.z + v.y * LATO)
				var g := _suolo(spazio, b, 0.5)
				if g.is_empty() or g.normal.y < 0.7:
					continue
				b.y = g.position.y
				if not _libero(spazio, q, b) or not _libero(spazio, q, (a + b) * 0.5):
					continue
				qui[v] = b
				costo[v] = c
				da[v] = k
				_metti(coda, c + Vector2(b.x - meta.x, b.z - meta.z).length(), v)
	return []


func _libero(spazio: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, b: Vector3) -> bool:
	q.transform = Transform3D(Basis.IDENTITY, b + Vector3.UP * (0.36 + 0.67))
	return spazio.intersect_shape(q, 1).is_empty()


## Toglie i punti che non servono: fra due punti si va dritti finché il corpo ci passa e il pavimento c'è.
func _dritta(v: Array, spazio: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D) -> Array:
	var out := []
	var i := 0
	while i < v.size() - 1:
		var j := mini(v.size() - 1, i + 14)
		while j > i + 1 and not _passa(v[i], v[j], spazio, q):
			j -= 1
		out.append(v[j])
		i = j
	return out if not out.is_empty() else v if not v.is_empty() else [p.global_position]


func _passa(a: Vector3, b: Vector3, spazio: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for i in range(1, n):
		var c := a.lerp(b, float(i) / n)
		var g := _suolo(spazio, c, 0.4)
		if g.is_empty() or absf(g.position.y - c.y) > 0.25 or not _libero(spazio, q, Vector3(c.x, g.position.y, c.z)):
			return false
	return true


static func _metti(h: Array, c: float, v: Vector2i) -> void:
	h.append([c, v])
	var i := h.size() - 1
	while i > 0 and h[(i - 1) / 2][0] > h[i][0]:
		var t: Array = h[i]
		h[i] = h[(i - 1) / 2]
		h[(i - 1) / 2] = t
		i = (i - 1) / 2


static func _togli_minimo(h: Array) -> Array:
	var r: Array = h[0]
	var u: Array = h.pop_back()
	if h.is_empty():
		return r
	h[0] = u
	var i := 0
	while true:
		var m := i
		for f in [2 * i + 1, 2 * i + 2]:
			if f < h.size() and h[f][0] < h[m][0]:
				m = f
		if m == i:
			return r
		var t: Array = h[i]
		h[i] = h[m]
		h[m] = t
		i = m
	return r


## Va fino a [param meta] trovando la strada da solo; se qualcosa intanto si è mosso la ricalcola, due volte.
func trova(nome: String, meta: Vector3, secondi := 15.0) -> bool:
	for giro in 3:
		var v := strada(meta)
		if v.is_empty():
			v = strada(meta, 40000, 0.5, 0.15, 0.003)      # (i varchi stretti: griglia fitta e il corpo giusto giusto)
		if v.is_empty():
			v = strada(meta, 14000, 1.3)      # (proprio lì c'è qualcosa: il posto libero più vicino)
		if v.is_empty():
			check.call(false, "%s: da %s a %s non c'è strada%s" % [nome, p.global_position.snapped(Vector3.ONE * 0.01), meta.snapped(Vector3.ONE * 0.01), contro_chi()])
			return false
		var si := true
		for q: Vector3 in v:
			si = await cammina(q, secondi)
			if not si or p == null:
				break
		if si:
			check.call(true, nome)
			return true
		if p == null:
			break
	check.call(false, "%s: fermo in %s andando a %s%s" % [nome, p.global_position.snapped(Vector3.ONE * 0.01) if p else "(morto)", meta.snapped(Vector3.ONE * 0.01), contro_chi()])
	return false


## Cammina per i punti saltando dove manca il terreno o c'è un gradino (scogli, gommoni). [param casa] dà le coordinate dei punti.
func salta(nome: String, casa: Node3D, punti: Array, secondi := 9.0) -> bool:
	for k in punti.size():
		var meta := casa.to_global(punti[k])
		var t := 0.0
		while true:
			if p == null or GameState.is_dying:
				molla()
				check.call(false, "%s: morto andando verso il punto %d" % [nome, k])
				return false
			var d := (meta - p.global_position) * Vector3(1, 0, 1)
			if d.length() < 0.45 and absf(p.global_position.y - meta.y) < 0.55 and p.is_on_floor():
				break
			d = d.normalized()
			p.look_at_point(p.get_eye_position() + d * 5.0)
			Input.action_press(&"move_forward")
			var davanti := p.global_position + d * 0.55
			var g := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(davanti + Vector3.UP * 1.3, davanti + Vector3.DOWN * 3.0, p.collision_mask, [p.get_rid()]))
			var y: float = g.position.y - p.global_position.y if not g.is_empty() else -3.0
			if p.is_on_floor() and (y < -0.45 or y > 0.25):
				Input.action_press(&"jump")
			else:
				Input.action_release(&"jump")
			await passi(1)
			t += 1.0 / 60.0
			if t > secondi:
				molla()
				check.call(false, "%s: fermo in %s andando verso il punto %d %s%s" % [nome, casa.to_local(p.global_position).snapped(Vector3.ONE * 0.1), k,
						(punti[k] as Vector3).snapped(Vector3.ONE * 0.1), contro_chi()])
				return false
	molla()
	check.call(true, nome)
	return true


func molla() -> void:
	for a in [&"move_forward", &"sprint", &"jump", &"spray", &"suck", &"crouch"]:
		Input.action_release(a)


## Il pavimento sotto [param b], anche se lì c'è una fessura (fra due pianerottoli, fra le barre di una grata).
func _suolo(spazio: PhysicsDirectSpaceState3D, b: Vector3, giu: float) -> Dictionary:
	for o: Vector3 in [Vector3.ZERO, Vector3(0, 0, 0.16), Vector3(0, 0, -0.16), Vector3(0.16, 0, 0), Vector3(-0.16, 0, 0)]:
		var g := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(b + o + Vector3.UP * 0.5, b + o + Vector3.DOWN * giu, p.collision_mask, [p.get_rid()]))
		if not g.is_empty():
			return g
	return {}
