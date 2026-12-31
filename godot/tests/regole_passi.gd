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
	var alza := 0.0
	for i in int(secondi * 60.0):
		if fatto.call():
			si = true
			break
		if is_instance_valid(cosa) and p:
			guarda(cosa.global_position)
			# (nella 0.6.1 l'acqua cade prima di dove si guarda: si alza la mira finché non arriva lì, come fa chi gioca)
			var z := p.water_pack
			if z.is_spraying and i % 6 == 0 and z.hit_collider:
				var occhi := p.get_eye_position()
				var a := cosa.global_position - occhi
				var b: Vector3 = z.hit_point - occhi
				alza = clampf(alza + 0.5 * (atan2(a.y, Vector2(a.x, a.z).length()) - atan2(b.y, Vector2(b.x, b.z).length())), -0.05, 0.5)
			p.set_look(p.yaw, p.pitch + alza)
			if i % 30 == 0 and OS.get_environment("REGOLE_DEBUG") != "":
				print("    getto: %.1f l, spruzza %s, arriva su %s in %s, bersaglio %s, alza %.3f, energia %s" % [z.tank_amount, z.is_spraying, z.hit_collider.name if z.hit_collider is Node else "-", z.hit_point.snapped(Vector3.ONE * 0.01), cosa.global_position.snapped(Vector3.ONE * 0.01), alza, cosa.get(&"energy")])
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
