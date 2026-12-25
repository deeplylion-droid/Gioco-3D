extends Node
## La strada dei disegni falsi, senza muri: la giusta è tutta collegata; ogni errore passa dalla buca e rientra prima del suo incrocio; nessun
## anello fa saltare un incrocio; le frecce dei fogli dicono la strada vera; dalle buche si passa di lato.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_strada_falsi.gd

var _male := 0


func _ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  NO    ", cosa)
	if not c:
		_male += 1


func _ready() -> void:
	_run.call_deferred()


func _vicine(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if c + v in StradaFalsi.celle() and StradaFalsi.fra(c, c + v) in [&"varco", &"quinta"]:
			out.append(c + v)
	return out


func _arriva(da: Vector2i, a: Vector2i, senza: Vector2i) -> bool:
	var pila: Array[Vector2i] = [da]
	var visti := {da: true}
	while not pila.is_empty():
		var c: Vector2i = pila.pop_back()
		if c == a:
			return true
		for v in _vicine(c):
			if v != senza and not visti.has(v):
				visti[v] = true
				pila.append(v)
	return false


## Da che parte sta [param a] per chi è in [param c] e guarda verso [param v]: &"su", &"destra", &"sinistra".
func _parte(c: Vector2i, v: Vector2i, a: Vector2i) -> StringName:
	var d := a - c
	return &"su" if d == v else &"destra" if d == Vector2i(v.y, -v.x) else &"sinistra" if d == Vector2i(-v.y, v.x) else &"dietro"


func _run() -> void:
	var s := StradaFalsi
	var fine: Vector2i = s.GIUSTA[-1]
	_ok(s.GIUSTA.size() == 21 and _arriva(s.GIUSTA[0], fine, Vector2i(-9, -9)), "si arriva in fondo")
	# i fogli che ci sono in assets_src/scarabocchi/racconto.py (FOGLI)
	var frecce := {1: [&"su", &"destra"], 2: [&"destra", &"sinistra"], 3: [&"su", &"sinistra"], 4: [&"destra", &"sinistra"]}
	for n: int in s.INCROCI:
		var i: Dictionary = s.INCROCI[n]
		_ok(not _arriva(s.GIUSTA[0], fine, i.cella), "J%d non si salta" % n)
		var k: int = s.GIUSTA.find(i.cella)
		var v: Vector2i = s.GIUSTA[k] - s.GIUSTA[k - 1]
		_ok(v == s.FOGLI[n][0], "J%d: i fogli sono in faccia a chi arriva" % n)
		_ok(_parte(i.cella, v, s.GIUSTA[k + 1]) == frecce[n][0] and _parte(i.cella, v, i.anello[0]) == frecce[n][1], "J%d: le frecce" % n)
		_ok(s.GIUSTA.find(i.rientro) < k, "J%d: si rientra prima" % n)
		for vero: bool in [true, false]:
			var t := s.posto(n, vero)
			_ok(s.cella(t.origin) == i.cella and t.basis.z.dot(Vector3(-v.x, 0, v.y)) > 0.99, "J%d: foglio nella sua cella, girato bene" % n)
	for b in s.buche():
		var i: Dictionary = s.INCROCI[b.incrocio]
		var c := s.centro(i.anello[-1])
		var q: Vector3 = b.centro
		var largo := minf(s.LATO.x, s.LATO.y) * 0.5 + absf(q.x - c.x) - 0.5
		_ok(s.cella(q) == i.anello[-1] and largo > 1.2, "J%d: accanto alla buca restano %.2f m" % [b.incrocio, largo])
	var conta := {}
	for m in s.muri():
		conta[m.tipo] = conta.get(m.tipo, 0) + 1
	_ok(conta[&"quinta"] == 4 and conta[&"grata"] == 1, "i lati: %s" % conta)

	# una partita: a ogni incrocio prima si sbaglia, poi si va giusti
	var g := StradaFalsi.new()
	add_child(g)
	g.set_physics_process(false)
	g.prepara(null, {})
	var errori: Array[int] = []
	var quinte: Array[int] = []
	var cambiati: Array[int] = []
	var usciti := [0]
	g.sbagliato.connect(func(n: int): errori.append(n))
	g.quinta.connect(func(n: int): quinte.append(n))
	g.falsi.cambiato.connect(func(n: int): cambiati.append(n))
	g.uscito.connect(func(): usciti[0] += 1)
	for c in s.GIUSTA:
		g.passo(s.centro(c))
		for n: int in s.INCROCI:
			if c == s.INCROCI[n].cella:
				for a: Vector2i in s.INCROCI[n].anello:
					g.passo(s.centro(a))
					g.passo(s.centro(a) + Vector3(0.2, 0, 0))
				var k: int = s.GIUSTA.find(s.INCROCI[n].rientro)
				while s.GIUSTA[k] != c:
					g.passo(s.centro(s.GIUSTA[k]))
					k += 1
				g.passo(s.centro(c))
	g.passo(s.centro(fine) + Vector3(0, 0, 3))
	_ok(errori == [1, 2, 3, 4] and cambiati == [1, 2, 3, 4], "ogni errore cambia il suo foglio, una volta: %s %s" % [errori, cambiati])
	_ok(quinte == [1, 2, 3, 4] and usciti[0] == 1, "le quinte si aprono una volta e si esce: %s" % [quinte])
	print("test_strada_falsi: ", "OK" if _male == 0 else "%d NO" % _male)
	get_tree().quit(1 if _male else 0)
