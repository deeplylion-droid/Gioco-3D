extends Node
## La caccia che cambia ritmo (BattitoCaccia): 200 semi a secco, poi due corse vere nel tunnel. Non ti prende mai se rispondi; se ti fermi
## mentre veglia, carica; con la mossa fissa è la caccia di prima (la prova test_tunnel_carica.gd).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_battito_caccia.gd

var _ok := 0
var _no := 0
var sala: SalaSottomarino
var b: Node3D
var preso := false
var veglie := 0.0
var carica_da := -1.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_a_secco()
	Regista.attivo = true
	sala = SalaSottomarino.new()
	get_tree().root.add_child(sala)
	sala.costruisci()
	b = Node3D.new()
	add_child(b)
	sala.bersaglio = b
	sala.giocatore_preso.connect(func(): preso = true)
	sala.lei_carica.connect(func(): carica_da = 0.0)
	for seme in [3, 11]:
		await _corsa(seme)
	check(veglie > 5.0, "nelle due corse almeno una veglia (%.1f s)" % veglie)
	await _fermo()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


func _a_secco() -> void:
	var uguali := 0
	var prime := 0
	var doppie := 0
	var viste := {}
	for seme in 200:
		var c := BattitoCaccia.new(false, 15.0, seme)
		var quota := 0.0
		c.prossima(quota)
		for i in 14:
			quota = i / 14.0
			viste[c.mossa] = int(viste.get(c.mossa, 0)) + 1
			if c.mossa == BattitoCaccia.Mossa.VEGLIA:
				var t := 0.0
				while not c.carica_adesso(0.1, 5.8) and c.perde_terreno(0.0, quota, 10.0) == 0.0 and t < 20.0:
					t += 0.1
				while c.perde_terreno(0.1, quota, 10.0) > 0.0:
					pass
			else:
				c.carica_adesso(0.1, 5.8)
				c.prossima(quota)
		prime += int(c.storia[0] == BattitoCaccia.Mossa.CARICA)
		for i in range(1, c.storia.size()):
			uguali += int(c.storia[i] == c.storia[i - 1])
		doppie = maxi(doppie, c.storia.count(BattitoCaccia.Mossa.DOPPIA))
	check(uguali == 0, "mai due uguali di fila in 200 fughe (%d)" % uguali)
	check(prime == 200, "la prima è sempre la carica di sempre")
	check(doppie <= 2 and viste.size() == 3, "le doppie al più due, e si vedono tutte e tre %s" % viste)
	var f := BattitoCaccia.new(true, 15.0)
	f.prossima(0.3)
	check(f.carica_adesso(0.1, 5.8) and f.avvicinamento == 15.0 and f.storia.is_empty(), "fissa: la caccia di prima")


## Una fuga intera a 5,8 m/s, rispondendo a ogni carica dopo 1,2 s.
func _corsa(seme: int) -> void:
	sala.battito = BattitoCaccia.new(false, sala.avvicinamento, seme)
	sala.lei_tunnel.via()
	preso = false
	carica_da = -1.0
	var s := 30.0
	b.global_position = _banchina(s)
	sala._s_bersaglio = s
	sala.insegui_da(s - 18.0)
	var minimo := INF
	var veglia := 0.0
	var t := 0.0
	while t < 75.0 and not preso and s < sala.lunghezza() - 60.0:
		var dt := await _passo()
		t += dt
		s += 5.8 * dt
		b.global_position = _banchina(s)
		var gap := sala._s_bersaglio - sala.lei_s
		if sala.lei_stato == SalaSottomarino.Lei.INSEGUE:
			minimo = minf(minimo, gap)
			if gap < sala.distanza_min + 0.4 and sala.battito.mossa == BattitoCaccia.Mossa.VEGLIA:
				veglia += dt
		if carica_da >= 0.0:
			carica_da += dt
			if carica_da > 1.2:
				carica_da = -1.0
				sala.respingi()
	print("  corsa %d: %.0f s, mosse %s, a otto metri cantando %.1f s" % [seme, t, sala.battito.storia, veglia])
	check(not preso and minimo > sala.distanza_min - 0.6, "corsa %d: chi risponde non è mai preso (minimo %.1f m)" % [seme, minimo])
	check(sala.battito.storia.size() >= 3, "corsa %d: il ritmo cambia" % seme)
	veglie += veglia


func _fermo() -> void:
	sala.battito = BattitoCaccia.new(false, sala.avvicinamento, 1)
	sala.lei_tunnel.via()
	preso = false
	b.global_position = _banchina(100.0)
	sala._s_bersaglio = 100.0
	sala.insegui_da(82.0)
	sala.battito.mossa = BattitoCaccia.Mossa.VEGLIA
	carica_da = -1.0
	var t := 0.0
	while t < 25.0 and carica_da < 0.0:
		t += await _passo()
	check(carica_da >= 0.0 and not preso, "chi si ferma mentre veglia: carica (dopo %.1f s)" % t)


func _banchina(s: float) -> Vector3:
	var p := sala.punto(s) + sala.destra(s) * -(sala.canale + sala.banchina * 0.5)
	return Vector3(p.x, sala.piano, p.z)


func _passo() -> float:
	await get_tree().process_frame
	return get_process_delta_time()


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
