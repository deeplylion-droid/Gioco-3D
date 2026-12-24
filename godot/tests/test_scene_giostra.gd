extends Node
## I teatrini della giostra del fiume (ScenaGiostra: Colazione, Bagnetto, Festa; docs/visione/reparti/risalita_fiume.md, 4 e 7),
## nel fiume vero, allo svelto (si salta da un punto all'altro): al primo giro ogni scena si accende prima di arrivarci (Colazione e Bagnetto si vedono passando), alla Festa la
## corrente si ferma lì davanti e poi riparte, e la scena si spegne passata; alla Festa le sagome sono sette, poi sei, e il
## cappellino finisce in acqua; dal secondo giro niente fermate, e al settimo posto c'è un grande; dal terzo i pupazzi stanno
## sull'orlo dell'acqua. Dopo un morso si riparte dall'ultima scena passata.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_scene_giostra.gd

const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
var _ok := 0
var _ko := 0
var fl: FiumeLento
var casa: Node3D


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok   ", cosa)
	else:
		_ko += 1
		printerr("  FAIL ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _fino(cond: Callable, secondi: float) -> bool:
	for i in int(secondi * 60.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _run() -> void:
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(SCENA)
	await _passi(5)
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	casa = get_tree().current_scene.get_node(^"Fiume")
	fl = casa.fiume
	fl.squalo_attivo = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passi(10)
	fl.sali(GameState.player)
	await _passi(10)
	for giro in [0, 1, 2]:
		print("giro %d" % (giro + 1))
		fl.giri = giro
		fl._fatte.clear()
		for nome: String in ["Colazione", "Bagnetto", "Festa"]:
			var sc: ScenaGiostra = casa.scene[nome]
			fl.tratto = fl.get_node(NodePath(sc.tratto))
			fl.s = sc.s_da - 5.0
			fl.v = 2.0
			await _passi(3)
			var accesa := await _fino(func() -> bool: return sc.viva, 6.0)
			var sosta: bool = giro == 0 and sc.durata > 0.0
			var ferma := await _fino(func() -> bool: return sc.ferma, 8.0) if sosta else false
			if sosta:
				var c := sc.to_local(fl.ciambella())
				check(accesa and ferma and absf(c.x) < 0.5, "%s: accesa, e la corrente si ferma davanti (%.1f m)" % [nome, c.x])
				if nome == "Festa":
					var fe := sc as FestaGiostra
					check(fe._pupazzi.size() == 6 and fe._lui.is_visible_in_tree(), "alla Festa sono in sette")
					await _fino(func() -> bool: return fe._cappello_acqua.visible, 9.0)
					check(not fe._lui.is_visible_in_tree() and fe._cappello_acqua.visible, "clac: sei, e un cappellino nell'acqua")
				check(await _fino(func() -> bool: return not sc.ferma, sc.durata + 1.0), "e riparte")
			else:
				await _passi(60)
				check(accesa and not sc.ferma and fl.v > 1.0, "%s: niente fermata" % nome)
				if giro > 0:
					check((sc.get("_grande") as Node3D).is_visible_in_tree(), "al settimo posto c'è un grande")
				if giro == 2:
					var p := sc._pupazzi[0]
					check(absf(sc.to_local(p.global_position).z + 1.2) < 0.5, "i pupazzi sull'orlo dell'acqua (%.1f)" % sc.to_local(p.global_position).z)
			check(await _fino(func() -> bool: return not sc.viva, 14.0) and sc._luci.all(func(l: Light3D) -> bool: return l.light_energy < 0.01 or not l.visible) or await _fino(func() -> bool: return sc._luci.all(func(l: Light3D) -> bool: return not l.visible), 1.0),
				"%s: passata, si spegne" % nome)
	check(fl.ripresa_tratto == fl.get_node(^"Giusto2") and fl.ripresa_s > 15.0, "dopo un morso si riparte dall'ultima scena passata (%s, %.0f m)" % [fl.ripresa_tratto.name if fl.ripresa_tratto else &"-", fl.ripresa_s])
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
