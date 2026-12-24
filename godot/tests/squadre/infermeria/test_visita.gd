extends Node
## «La visita» (MorteVisita, SottoLePozze): la presa nelle pozze fa partire la scena; a 4,4 s l'iride di lei è vicino al
## centro dello schermo e alta fra il 20 e il 36 % (scatti alla mano); la fauce si apre solo alla fine; una traccia sola di
## suono; dalla seconda morte allo stesso checkpoint dura 1,1 s; dopo la ripartenza la camera è quella del giocatore.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/infermeria/test_visita.gd

var _ok := 0
var _no := 0
var g: Player
var e: EnigmaPozze


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	print(("  ok  " if vero else "  NO  ") + cosa)
	if vero:
		_ok += 1
	else:
		_no += 1


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	GestiPozze.cerca_a_tentoni = false   # (qui la presa deve arrivare da ferma: mosca cieca ha il suo test)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	add_child(poz)
	e = poz.get_node(^"EnigmaPozze") as EnigmaPozze
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.camera.make_current()
	var acqua := e.lei.acqua
	acqua.prima_volta_dimostrativa = false
	acqua.avviso = 1.0
	acqua.spegnimento = 0.2
	acqua.silenzio = 0.2
	acqua.pausa_dopo = 0.1
	e.lei.prima_attesa = 1000.0
	check(acqua.get_node_or_null(^"SottoLePozze") != null and not (acqua.get_node(^"SottoLePozze") as Node3D).visible, "il set c'è, nascosto")
	print("1. La prima morte")
	var v := await _presa(false)
	check(v != null and GameState.last_death_cause == &"medusa_sotto", "la presa fa partire «La visita»")
	if v == null:
		_fine()
		return
	check(int(Audio.conteggio.get(&"lei_visita", 0)) == 1 and int(Audio.conteggio.get(&"morso", 0)) == 0 and int(Audio.conteggio.get(&"stinger_morte", 0)) == 0,
		"una traccia sola di suono")
	await _fino(v, 1.0)
	check(g.camera.global_position.y > -1.0, "a 1 s sei ancora sul grigliato (%.2f m)" % g.camera.global_position.y)
	await _fino(v, 1.6)
	check(g.camera.global_position.y < -35.0 and (acqua.get_node(^"SottoLePozze") as Node3D).visible, "poi sotto, nel mare")
	await _fino(v, 4.4)
	var occhio := AcquaDiLei._lei.get_eye_position()
	var d := g.camera.global_position.distance_to(occhio)
	var a := rad_to_deg((-g.camera.global_basis.z).angle_to(occhio - g.camera.global_position))
	check(absf(d - 1.05) < 0.12, "a 4,4 s il suo occhio è a %.2f m" % d)
	check(a < 9.0, "vicino al centro dello schermo (%.1f gradi)" % a)
	var gola := AcquaDiLei._lei.find_child("Medusa_Strappo", true, false) as MeshInstance3D
	check(_fauce(gola) < 0.05, "la fauce è chiusa")
	await _fino(v, 6.2)
	check(_fauce(gola) > 0.8, "a 6,2 s è spalancata (%.2f)" % _fauce(gola))
	d = g.camera.global_position.distance_to(AcquaDiLei._lei.get_eye_position())
	check(d < 0.75, "e ti è addosso (%.2f m)" % d)
	await _fino(v, 6.4)
	check(v.nero > 0.99, "poi nero")
	var seq: Node = GameState.get(&"_death_sequence")
	seq.free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(is_equal_approx(g.camera.far, float(_far)) and g.camera.environment == null, "tolta la scena, la camera è com'era")
	_fine()


var _far := 0.0


## Quanto è aperta la fauce: la più grande delle blend shape dello strappo.
func _fauce(m: MeshInstance3D) -> float:
	var k := 0.0
	for i in m.get_blend_shape_count():
		k = maxf(k, m.get_blend_shape_value(i))
	return k


func _fino(v: MorteVisita, t: float) -> void:
	while is_instance_valid(v) and v.t < t:
		await get_tree().process_frame


func _presa(_breve: bool) -> MorteVisita:
	_far = g.camera.far
	g.teleport(e.to_global(Vector3(0, 0.05, 3.42)), 0.0, 0.0)
	await get_tree().physics_frame
	if not e.lei.acqua.chiama(e.lei.uscita_di(e.get_node(^"Pozza_2_4") as WaterTank)):
		return null
	for i in 900:
		await get_tree().physics_frame
		if GameState.is_dying:
			break
	var seq: Node = GameState.get(&"_death_sequence")
	return seq.get(&"_visita") as MorteVisita if seq else null


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
