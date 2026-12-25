extends Node
## Il cronometro degli interni: un giocatore automatico fa la strada nuova a passo umano, con le soste, e stampa a che secondo
## succede ogni cosa. Serve per la riga del tempo (docs/visione/consegne/interni.md): ogni 30 s ne deve succedere una.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/interni/cronometro_interni.gd
## Quello che mette il Regista (orme, radio, fischietto, grata) c'è solo dentro la sala: qui non si vede.

const PASSO := 1.9          # m/s: chi gioca la prima volta guarda in giro (la camminata piena è 3,4)
## [x, y di Blender, sosta in s, gesto, guarda verso x, y]
const STRADA := [
	[14.5, 1.3, 5.0, "", 0, 1.3], [11.0, 1.3, 5.0, "", 10.6, -0.2], [11.5, 1.6, 3.0, "carta", 11.5, 2.6], [9.0, 1.3, 2.0, "", 8.6, 2.6], [5.0, 1.3, 1.0, "", 0, 1.3],
	[0.9, 1.3, 2.0, "volantino", 0, 1.3], [0.9, 1.3, 3.0, "", 3.3, 1.3], [-0.95, 1.4, 2.0, "", -0.95, 12], [-0.95, 4.6, 4.0, "", -0.95, 12],
	[-0.95, 7.4, 3.0, "storta", 0, 7.4], [0.5, 7.5, 6.0, "", 2.4, 9.2], [1.0, 8.2, 5.0, "", 2.4, 9.2],
	[-0.95, 7.5, 3.0, "", 0.5, 7.5], [-0.95, 9.6, 3.0, "maniglia", -1.8, 9.6], [-0.95, 12.1, 1.0, "", 2, 12.2], [1.2, 12.0, 6.0, "", 1.75, 12.7], [3.5, 12.0, 6.0, "", 7, 13.5],
	[6.0, 12.0, 8.0, "", 7, 14], [7.0, 9.0, 5.0, "", 9, 3], [8.6, 4.2, 2.5, "specchio", 9.2, 3], [8.6, 4.2, 3.0, "", 9.3, 6], [8.6, 4.2, 4.0, "", 9.2, 3],
	[8.2, 6.0, 5.0, "", 10.5, 6], [10.0, 8.6, 1.0, "", 14, 8.6], [12.3, 8.0, 7.0, "", 12.3, 6.6], [13.6, 8.43, 2.5, "regalo", 14.7, 8.16],
	[13.6, 8.43, 3.0, "zaino", 14.7, 8.16], [11.8, 8.6, 1.0, "", 9, 8.6], [10.3, 8.6, 5.0, "", 9.35, 5.7], [9.7, 10.6, 1.0, "", 9.7, 15],
	[9.7, 11.8, 8.0, "", 9.7, 13.2], [9.7, 15.8, 6.0, "pulsante", 11, 15.5], [9.7, 18.3, 2.0, "", 9.7, 20.6], [9.7, 18.8, 9.0, "turbina", 9.7, 20.6],
	[9.7, 22.4, 3.0, "", 9.7, 26]]

var level: Node3D
var p: Player
var t0 := 0
var ultimo := 0.0
var vuoto := 0.0


func _ready() -> void:
	_run.call_deferred()


func _ora() -> float:
	return (Engine.get_physics_frames() - t0) / 60.0


func segna(t: String) -> void:
	var o := _ora()
	if o - ultimo > 0.4:
		vuoto = maxf(vuoto, o - ultimo)
	print("RIGA %5.1f  (+%4.1f)  %s" % [o, o - ultimo, t])
	ultimo = o


func _uno(s: Signal, t: String) -> void:
	# il numero di argomenti cambia da segnale a segnale
	s.connect(func(_a = null, _b = null, _c = null): segna(t if _a == null else "%s %s" % [t, _a]), CONNECT_ONE_SHOT if not t.begins_with("*") else 0)


func _run() -> void:
	Game.pause_on_focus_loss = false
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 5:
		await get_tree().physics_frame
	level = get_tree().current_scene as Node3D
	p = GameState.player
	var n := func(q: String) -> Node: return level.get_node(NodePath(q))
	_uno(n.call("CorridoioVivo").torto, "il corridoio si torce, arriva la lama d'acqua")
	_uno(n.call("PortaStagnaOvest").aperta_del_tutto, "la porta stagna si apre")
	_uno(n.call("Stoffa").scambiato, "* scambio")
	_uno(n.call("PorteMare").clac, "le porte seguono il mare")
	_uno(n.call("PorteMare").storta_aperta, "la porta storta si apre")
	_uno(n.call("Tocca").toccato, "* tocca")
	_uno(n.call("DocceNote").rubinetto_chiuso, "* rubinetto chiuso")
	_uno(n.call("DocceNote").nota, "le cinque note")
	_uno(n.call("Specchio").girati, "nello specchio si sono girati")
	_uno(n.call("Regalo").scartato, "il regalo è scartato")
	_uno(n.call("SemiRacconto").seme, "* seme")
	_uno(n.call("SeiSullaPanca").si_girano, "I SEI SI GIRANO")
	_uno(n.call("SeiSullaPanca").vuoti, "gli asciugamani cadono vuoti")
	_uno(n.call("VaschettaLuce").morta, "la lampada muore, resta la medusina")
	var ser := level.get_node(^"Meccanismi/Saracinesca") as Saracinesca
	_uno(ser.inceppata, "la serranda si inceppa")
	_uno(ser.tenuta_dalle_mani, "otto dita la tengono")
	_uno(ser.caduta, "la serranda cade")
	t0 = Engine.get_physics_frames()
	var sbattuto := false
	for s in STRADA:
		var a := Vector3(s[0], 0, -s[1])
		var da := p.global_position
		var lungo := Vector2(a.x - da.x, a.z - da.z).length()
		for k in ceili(lungo / PASSO * 60.0):
			var q := da.lerp(a, minf(1.0, (k + 1) / (lungo / PASSO * 60.0)))
			p.teleport(Vector3(q.x, da.y, q.z), atan2(da.x - a.x, da.z - a.z), 0.0)
			await get_tree().physics_frame
			if not sbattuto and level.get(&"_armadietto_fatto"):
				sbattuto = true
				segna("l'armadietto sbatte")
		var mira := Vector3(s[4], 1.3, -s[5])
		p.teleport(a, atan2(a.x - mira.x, a.z - mira.z), 0.0)
		_gesto(s[3])
		for k in int(s[2] * 60.0):
			await get_tree().physics_frame
	print("RIGA %5.1f  fine; vuoto più lungo %.1f s" % [_ora(), vuoto])
	Game.esci(0)


func _gesto(g: String) -> void:
	match g:
		"carta", "maniglia":
			for c in level.get_node(^"Tocca").get_children():
				if c is Interactable and c.global_position.distance_to(p.get_eye_position()) < 2.6:
					(c as Interactable).interact(p)
					break
		"volantino":
			level.get_node(^"PortaStagnaOvest").call(&"interact", p)
		"storta":
			segna("spinge la porta storta: i due grandi nel letto, la foto")
			level.get_node(^"PorteMare").call(&"spalanca")
		"specchio":
			level.get_node(^"Specchio").call(&"interact", p)
		"regalo":
			level.get_node(^"Regalo").call(&"interact", p)
		"zaino":
			(level.get_node(^"Zaino").find_child("Prendi", true, false) as Interactable).interact(p)
		"pulsante":
			segna("il pulsante dietro il vetro rotto")
			level.get_node(^"Meccanismi/PulsanteTornello").set(&"powered", true)
		"turbina":
			_gira_turbina()


func _gira_turbina() -> void:
	var tu := level.get_node(^"Meccanismi/TurbinaSaracinesca") as Turbine
	for i in 60 * 8:
		tu._on_water_hit(8.0 / 60.0, tu.global_position, Vector3.FORWARD)
		await get_tree().physics_frame
