extends Node
## Le quattro mosse del tunnel scelte da come scappi (jilly-mente, 8): duecento fughe finte di quattro tipi.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_occhio_fuga.gd

var _ok := 0
var _ko := 0


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


## Una fuga: [quanto si volta (0-1), ritardo del getto (s), metri, quota di colpi a vuoto] -> le mosse ricevute.
func _fuga(tipo: Array, seme: int) -> Array[StringName]:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var f := OcchioFuga.new()
	var out: Array[StringName] = []
	for giro in 7:
		for i in 150:
			f.passo(0.1, 170.0 if r.randf() < tipo[0] else 10.0, tipo[2] + r.randf_range(-1.5, 1.5))
		out.append(f.scegli())
		f.silenzio()
		for i in int(maxf(tipo[1] + r.randf_range(-0.15, 0.15), 0.05) * 60.0):
			f.passo(1.0 / 60.0, 170.0, 8.0)
		f.getto(r.randf() >= tipo[3])
	return out


func _ready() -> void:
	var tipi := {&"sotto": [0.0, 1.8, 9.0, 0.2], &"doppia": [0.35, 0.3, 9.0, 0.4], &"veglia": [0.35, 1.9, 17.0, 0.2], &"carica": [0.35, 1.9, 9.0, 0.2]}
	for attesa: StringName in tipi:
		var conta := {}
		var doppie := 0
		for s in 50:
			var m := _fuga(tipi[attesa], s)
			# (la prima no: non ti ha ancora visto sparare)
			for i in range(1, m.size()):
				conta[m[i]] = int(conta.get(m[i], 0)) + 1
				if m[i] == m[i - 1]:
					doppie += 1
		# (la carica è per tutti, una volta sì e una no: conta quale speciale arriva fra una carica e l'altra)
		var tutte := 0
		var altre := 0
		for k: StringName in conta:
			tutte += conta[k]
			if k != attesa and k != &"carica":
				altre = maxi(altre, conta[k])
		var sue := int(conta.get(attesa, 0))
		check(sue >= tutte * 0.4 and (sue > altre * 2 or attesa == &"carica"), "chi scappa da «%s» la riceve almeno due volte su cinque %s" % [attesa, conta])
		check(doppie == 0, "       mai due uguali di fila")
	var f := OcchioFuga.new()
	check(f.scegli() == &"carica", "all'inizio non ti conosce: carica")
	f.mossa_fissa = &"carica"
	f.passo(60.0, 0.0, 9.0)
	check(f.scegli() == &"carica" and f.scegli() == &"carica", "mossa_fissa: sempre quella")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
