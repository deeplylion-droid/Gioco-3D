extends Node
## Quanti pezzi si disegnano nelle zone di scena, ramo per ramo: mesh, MultiMesh, materiali diversi, triangoli, luci e luci con ombra.
## (le chiamate di disegno vere, dagli occhi del giocatore, le stampa scatti_scena.gd)
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/scena/conta_scena.gd [zona=vasca]

var r: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var solo := ""
	for a in OS.get_cmdline_user_args().slice(1):
		if a.begins_with("zona="):
			solo = a.substr(5)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	r = Node3D.new()
	r.name = "ProvaConta"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	if solo in ["", "quinte"]:
		var q := (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as Node3D
		q.position = QuinteShow.ORIGINE
		await _zona("quinte", q)
	if solo in ["", "vasca"]:
		var v := VascaShow.new()
		v.set(&"spettacolo", false)
		v.position = VascaShow.POSTO_NEL_MONDO
		await _zona("vasca", v)
	if solo in ["", "labirinto"]:
		var l := LabirintoCieli.new()
		r.add_child(l)
		await l.costruisci()
		await _conta("labirinto", l)
		l.free()
	if solo in ["", "deposito"]:
		GameState.snapshot["order"] = 150
		var d := DepositoARichiesta.new()
		r.add_child(d)
		var da := Time.get_ticks_msec()
		while not AttesaZone.e_pronta(DepositoARichiesta.ZONA) and Time.get_ticks_msec() - da < 60000:
			await get_tree().process_frame
		await _conta("deposito", d)
	print("CONTA: finito")
	get_tree().quit()


func _zona(nome: String, n: Node3D) -> void:
	r.add_child(n)
	await _conta(nome, n)
	n.queue_free()
	for i in 4:
		await get_tree().physics_frame


func _conta(nome: String, n: Node3D) -> void:
	for i in 40:
		await get_tree().physics_frame
	print("ZONA %s: %s" % [nome, _di(n)])
	_rami(n, 1)


func _rami(n: Node, livello: int) -> void:
	var righe := []
	for c in n.get_children():
		var q := c.find_children("*", "GeometryInstance3D", true, false).size() + int(c is GeometryInstance3D)
		if q >= 6:
			righe.append([q, c])
	righe.sort_custom(func(a, b): return a[0] > b[0])
	var resto := []
	for c in n.get_children():
		var q := c.find_children("*", "GeometryInstance3D", true, false).size() + int(c is GeometryInstance3D)
		if q > 0 and q < 6:
			resto.append("%s %d" % [c.name, q])
	if not resto.is_empty() and livello <= 3:
		print("   ".repeat(livello), "piccoli: ", ", ".join(resto))
	for x: Array in righe.slice(0, 14):
		print("   ".repeat(livello), (x[1] as Node).name, ": ", _di(x[1]))
		if x[0] >= 25 and livello < 3:
			_rami(x[1], livello + 1)
		# i pezzi sciolti figli diretti, per nome
		if livello <= 3:
			var nomi := {}
			for m in (x[1] as Node).get_children():
				if m is MeshInstance3D:
					var nn := String(m.name).rstrip("0123456789")
					nomi[nn] = int(nomi.get(nn, 0)) + 1
			var elenco := []
			for k in nomi:
				if nomi[k] >= 3:
					elenco.append("%s %d" % [k, nomi[k]])
			if not elenco.is_empty():
				print("   ".repeat(livello + 1), "sciolti: ", ", ".join(elenco))


func _di(n: Node) -> String:
	var mesh := 0
	var multi := 0
	var tri := 0
	var mat := {}
	var ombra := 0
	var tutti := n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		tutti.append(n)
	for g: GeometryInstance3D in tutti:
		if not g.is_visible_in_tree():
			continue
		var me: Mesh = null
		var volte := 1
		if g is MeshInstance3D:
			mesh += 1
			me = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			multi += 1
			me = (g as MultiMeshInstance3D).multimesh.mesh
			volte = (g as MultiMeshInstance3D).multimesh.instance_count
		if me:
			for s in me.get_surface_count():
				tri += (me.get_faces().size() / 3 * volte) if s == 0 else 0
				var m := g.material_override if g.material_override else (g as MeshInstance3D).get_active_material(s) if g is MeshInstance3D else me.surface_get_material(s)
				mat[m] = true
		ombra += int(g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var luci := n.find_children("*", "Light3D", true, false)
	var con := luci.filter(func(l: Light3D): return l.shadow_enabled)
	return "%d mesh + %d multimesh, %d materiali, %d k triangoli, %d fanno ombra; luci %d, con ombra %d" % [mesh, multi, mat.size(), tri / 1000, ombra, luci.size(), con.size()]
