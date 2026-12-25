extends Node
## Il mare fuori (MareFuori) è acceso in ogni punto delle vetrate, anche arrivandoci con un salto (la ripartenza da un
## checkpoint, F9): se no oltre il vetro si vede il cielo. E lontano dalle vetrate è spento.
var _ok := 0
var _no := 0


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  ok    " if v else "  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


## I punti (s, di lato) dove i triangoli della mesh [param nome] del mare fuori stanno sotto la volta o fra i muri.
func _dentro(sala: SalaSottomarino, nome: String) -> Array:
	var m := sala.mare.find_child(nome, true, false) as MeshInstance3D
	if m == null:
		return ["manca"]
	var visti := {}
	var f := m.mesh.get_faces()
	for i in range(0, f.size(), 3):
		for k in 3:
			var a := sala.to_local(m.to_global(f[i + k]))
			var b := sala.to_local(m.to_global(f[i + (k + 1) % 3]))
			var n := ceili(a.distance_to(b) / 0.2)
			for j in n + 1:
				var q := a.lerp(b, float(j) / maxi(n, 1))
				if q.y > sala.chiave or q.y < sala.piano:
					continue
				var pr := sala.proietta_vicino(q, sala.lunghezza() * 0.5, sala.lunghezza())
				var u := absf(float(pr[1]))
				var s := float(pr[0])
				if s <= 0.01 or s >= sala.lunghezza() - 0.01 or u >= sala.muro:
					continue
				# (nelle vetrate il piedino delle staffe finisce nell'anima della costola, profonda 8 cm: da dentro non si vede)
				var anima := 0.07 if SalaSottomarino.di_vetro(s) else 0.0
				if q.y < sala.imposta + (sala.chiave - sala.imposta) * sqrt(1.0 - pow(u / sala.muro, 2.0)) - anima:
					visti[Vector2i(roundi(s), roundi(float(pr[1])))] = true
	return visti.keys()


func _run() -> void:
	Game.pause_on_focus_loss = false
	var sala := SalaSottomarino.new()
	get_tree().root.add_child(sala)
	sala._coda = sala._passi()
	while not sala._coda.is_empty():
		var c: Callable = sala._coda.pop_front()
		if c.get_method() == &"_mare_fuori" or c.get_object() is MareFuori:
			c.call()
	sala.set_process(false)
	var cam := Camera3D.new()
	get_tree().root.add_child(cam)
	cam.make_current()
	var spenti: Array = []
	var saltati: Array = []
	for v in SalaSottomarino.vetrate:
		var s := float(v[0]) - 15.0
		while s < float(v[1]) + 5.0:
			for u: float in [-7.4, -5.0, 0.0, 5.0]:
				# (dall'ingresso, dal fondo e dal ramo accanto: ogni volta un salto)
				for da: float in [0.0, 260.0, 540.0]:
					sala.mare._s = da
					cam.global_position = sala._al(sala.punto(s), sala.destra(s), Vector2(u, sala.piano + 1.6))
					sala.mare._process(0.016)
					saltati.append(s)
					if not sala.mare.visible:
						spenti.append([s, u, da])
			s += 4.0
	check(spenti.is_empty(), "acceso in %d arrivi con un salto (spento in %d: %s)" % [saltati.size(), spenti.size(), spenti.slice(0, 4)])
	for s: float in [110.0, 340.0]:
		cam.global_position = sala._al(sala.punto(s), sala.destra(s), Vector2(-5.0, sala.piano + 1.6))
		sala.mare._process(0.016)
		check(not sala.mare.visible, "spento lontano dalle vetrate (s %.0f)" % s)
	for nome in ["Tiranti", "Ala"]:
		var dentro := _dentro(sala, nome)
		check(dentro.is_empty(), "%s: niente entra nel tunnel (%s)" % [nome, dentro])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
