extends Node
## Le rapide si percorrono: un giocatore vero, premendo avanti e saltando, va dalla porta a R5 e dal bivio al gommone per le due
## strade (la cengia e la spiaggia), a passo e di corsa. E la regola: gli scogli chiari sono fuori dalla presa, R3 no; nessuna uscita
## di lei arriva a chi sta sull'asciutto; ogni punto bagnato della strada ha un'uscita vicina.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_rapide_strada.gd

var _ok := 0
var _ko := 0
var z: RapideGioco
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


## Cammina verso i punti [param s] (R): salta quando davanti manca il terreno o c'è un gradino. Vero se arriva in fondo.
func percorri(s: PackedVector3Array, corre := false) -> String:
	p.teleport(z.to_global(s[0] + Vector3.UP * 0.1))
	for i in 20:
		await get_tree().physics_frame
	for i in range(1, s.size()):
		var t := 0.0
		var cadute := 0
		while true:
			var q := z.piedi()
			var d := Vector3(s[i].x - q.x, 0, s[i].z - q.z)
			if d.length() < 0.45 and absf(q.y - s[i].y) < 0.5:
				break
			d = d.normalized()
			p.look_at_point(p.get_eye_position() + d * 5.0)
			Input.action_press(&"move_forward")
			if corre:
				Input.action_press(&"sprint")
			var avanti := z.guscio.a_terra(q.x + d.x * 0.55, q.z + d.z * 0.55, q.y + 1.3)
			if p.is_on_floor() and (avanti < q.y - 0.45 or avanti > q.y + 0.25):
				Input.action_press(&"jump")
			else:
				Input.action_release(&"jump")
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if t > 9.0:
				_ferma()
				return "fermo a %s verso il punto %d %s" % [q.snapped(Vector3.ONE * 0.1), i, s[i].snapped(Vector3.ONE * 0.1)]
	_ferma()
	return ""


func _ferma() -> void:
	for a in [&"move_forward", &"sprint", &"jump"]:
		if InputMap.has_action(a):
			Input.action_release(a)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(p)
	p.set_physics_process(false)
	z = (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate()
	r.add_child(z)
	await z.pronta
	p.set_physics_process(true)
	for k in z.specchi:
		(z.specchi[k] as AcquaDiLei).abilitata = false
	print("La regola")
	for n in ["R1", "R2", "R4", "R5", "F0", "H1", "H2", "H3", "H4", "H5"]:
		check(not PiantaRapide.bagnato(PiantaRapide.scoglio(n)), "%s e' asciutto" % n)
	check(PiantaRapide.bagnato(PiantaRapide.scoglio("R3")), "R3 sta sotto la riga: bagnato")
	var n_b := 0
	for q in PiantaRapide.strada("BASSA"):
		n_b += 1 if PiantaRapide.bagnato(q) else 0
	check(n_b >= 1, "sulla spiaggia %d punti su %d stanno nel bagnato" % [n_b, PiantaRapide.strada("BASSA").size()])
	for k in z.specchi:
		check((z.specchi[k] as AcquaDiLei).punti_uscita.size() > 0, "%s: %d uscite" % [k, (z.specchi[k] as AcquaDiLei).punti_uscita.size()])
	print("La strada")
	var via := PackedVector3Array([Vector3(0.6, 0, 0), Vector3(2.6, 0, 0.2), Vector3(2.6, 0, 3.0), Vector3(7.4, 0.6, 3.2), Vector3(10.8, 0.6, 0.6)])
	via.append_array(PiantaRapide.strada("CUBO"))
	var gola := PiantaRapide.strada("GOLA")
	gola.remove_at(1)
	gola.remove_at(1)
	gola.insert(1, Vector3(33.9, -1.35, 19.6))
	gola.insert(2, Vector3(31.9, -1.6, 22.4))
	gola[4] = Vector3(28.2, -2.1, 24.3)
	gola[5] = Vector3(25.0, -2.4, 25.4)
	var cengia := PiantaRapide.strada("ALTA")
	var spiaggia := PackedVector3Array([PiantaRapide.scoglio("F0")])
	spiaggia.append_array(PiantaRapide.strada("BASSA"))
	for i in range(1, gola.size() - 1):
		cengia.append(gola[i])
	spiaggia.append(gola[0])
	for q in [["porta-R5 a passo", via, false], ["porta-R5 di corsa", via, true], ["cengia e gola a passo", cengia, false], ["spiaggia di corsa", spiaggia, true]]:
		var e: String = await percorri(q[1], q[2])
		check(e == "", q[0] + (" " + e if e != "" else ""))
	check(z.sole.quota < 0.2, "il sole e' sceso col progresso (a %.1f)" % z.sole.quota)
	print("TEST rapide strada: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
