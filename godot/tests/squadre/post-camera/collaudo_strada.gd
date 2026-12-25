extends Node
## Collaudo di una zona nuova: la strada vista dagli occhi del giocatore vero, con la zona che gira come nel gioco. Non accende
## niente a mano: mette il giocatore su ogni punto, lascia passare un po' di tempo e scatta avanti e indietro.
## Uso (render.lock): ... --script res://tests/run.gd -- res://tests/squadre/post-camera/collaudo_strada.gd <cartella> <zona> <stato> [preset] [filtro]
## Zone: rapide (giorno, notte, dopo), labirinto (strada, anelli, fogli, lei), infermeria (chiusa, pozze).

var cartella := ""
var p: Player
var filtro := ""


func _ready() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[4] if a.size() > 4 else "alto")
	filtro = a[5] if a.size() > 5 else ""
	seed(8)
	match a[2]:
		"rapide":
			await _rapide(a[3])
		"labirinto":
			await _labirinto(a[3])
		"infermeria":
			await _infermeria(a[3])
	get_tree().quit()


func _livello() -> Node3D:
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	r.add_child(we)
	return r


func _giocatore(r: Node3D, dove: Vector3) -> void:
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.teleport(dove, 0.0, 0.0)
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false


func _rapide(stato: String) -> void:
	var r := _livello()
	var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	if z.sole == null:
		await z.pronta
	_giocatore(r, Vector3(1.5, 0.1, 0))
	if stato == "notte":
		z.sole.metti(-3.4, 1.0)
		z.giro._notte(9.0)
		for k in z.vasche:
			if String(k).begins_with("P"):
				(z.vasche[k] as WaterTank).fill = 0.0
	elif stato == "dopo":
		z.load_state({"progresso": 8, "giro": true, "traghetto": true, "lezione": true, "orma": true, "lampi": 3, "sesto": true, "agnellino": true})
	await _f(6)
	var strada: Array[Vector3] = [Vector3(0.6, 0, 0), Vector3(2.6, 0, 0.6), Vector3(3.0, 0.1, 3.2), Vector3(6.2, 0.5, 3.2), Vector3(9.0, 0.6, 1.8)]
	var nomi: Array[String] = ["ingresso", "gomito_in", "galleria", "bocca", "pedana"]
	for s in ["CUBO", "ALTA", "BASSA", "GOLA"]:
		for q in PiantaRapide.dati()[s]:
			nomi.append(s.left(1) + "_" + String(q["n"]))
			strada.append(Vector3(q["p"][0], q["y"], q["p"][1]))
	if stato == "dopo":
		nomi.assign(["cima", "balcone", "porta_u", "terrazza"])
		strada.assign([Vector3(4.0, 3.62, -8.6), Vector3(4.6, 3.62, -3.2), Vector3(1.6, 3.62, -6.2), Vector3(7.0, 3.62, -8.0)])
	for i in strada.size():
		if filtro != "" and not ("%s_%02d_%s" % [stato, i, nomi[i]]).contains(filtro):
			continue
		var qui := strada[i]
		var poi: Vector3 = strada[mini(i + 1, strada.size() - 1)]
		if poi == qui or poi.distance_to(qui) > 14.0:
			poi = qui + (qui - strada[maxi(i - 1, 0)])
		p.teleport(qui + Vector3.UP * 0.06, 0.0, 0.0)
		p.look_at_point(poi + Vector3.UP * 1.0)
		await _f(10)
		await _salva("%s_%02d_%s" % [stato, i, nomi[i]])
		if i % 3 == 1:
			p.look_at_point(p.get_eye_position() * 2.0 - (poi + Vector3.UP * 1.6))
			await _f(4)
			await _salva("%s_%02d_%s_indietro" % [stato, i, nomi[i]])


## Il labirinto dei cieli, con gli innesti di racconto e lei che gira dove la manda il gioco. Le mesh a più di 24 m dal labirinto si
## tolgono (il capannone intero non entra in memoria): non si accende niente.
func _labirinto(stato: String) -> void:
	var r := _livello()
	GameState.luci = GameState.Luci.BLACKOUT
	LabirintoCieli.attivo = true
	var fiume := (load("res://scenes/risalita/fiume.tscn") as PackedScene).instantiate() as Node3D
	r.add_child(fiume)
	for i in 5:
		await get_tree().physics_frame
	var mezzo := Vector3(-36.0, 1.0, -15.0)
	for g: GeometryInstance3D in fiume.find_children("*", "GeometryInstance3D", true, false):
		var b := fiume.global_transform.affine_inverse() * g.global_transform * g.get_aabb()
		if b.size != Vector3.ZERO and mezzo.distance_to(mezzo.clamp(b.position, b.end)) > 24.0:
			if g is MeshInstance3D:
				(g as MeshInstance3D).mesh = ArrayMesh.new()
			elif g is MultiMeshInstance3D:
				(g as MultiMeshInstance3D).multimesh = null
	_giocatore(r, fiume.to_global(Vector3(-34.5, 0.1, -2.2)))
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	await _f(8)
	var lab := fiume.find_children("*", "LabirintoCieli", true, false)[0] as LabirintoCieli
	print("LAB incroci %d, lei %s, visibili %s" % [lab.incroci.size(), lab.lei, lab.incroci.map(func(n): return n.get_children().map(func(c): return "%s%s" % [c.name, "" if not (c is Node3D) or c.visible else "(nascosto)"]))])
	match stato:
		"strada":
			await _guarda("strada_00_scala", fiume.to_global(Vector3(-34.5, 0.05, -2.2)), fiume.to_global(LabirintoCieli.centro("C1") + Vector3.UP * 1.2), 8)
			await _celle("strada", LabirintoCieli.STRADA, fiume)
			var giu := fiume.to_global(Vector3(-40.1, 0.05, -3.0))
			await _guarda("strada_99_porta", giu, giu + Vector3(-0.3, 1.2, 3.0), 8)
		"anelli":
			for i in 4:
				await _celle("anello%d" % (i + 1), LabirintoCieli.ANELLI[i], fiume)
		"lei":
			# (il bambino dietro la grata del quarto incrocio; poi il giro di lei sotto la griglia, da fermi: tempo svelto fra uno scatto e l'altro)
			var b := lab.incroci[3].get_node(^"Bambino") as Node3D
			var c8 := fiume.to_global(LabirintoCieli.centro("C8") + Vector3.UP * 0.05)
			await _guarda("lei_00_bambino", c8, b.global_position + Vector3.UP * 0.4, 8)
			for cella: String in ["D5", "D1", "B3", "D8", "A4"]:
				var i := LabirintoCieli.STRADA.find(cella)
				var poi := LabirintoCieli.centro(LabirintoCieli.STRADA[i + 1]) if i >= 0 else LabirintoCieli.centro({"D1": "C1", "B3": "C3"}[cella])
				# (nelle celle col boccaporto ci si sposta dall'altra parte: dentro il cordolo si cadrebbe fuori dal mondo)
				var buca: Vector2 = LabirintoCieli.BOCCAPORTI.get(cella, Vector2.ZERO)
				p.teleport(fiume.to_global(LabirintoCieli.centro(cella) + Vector3(-buca.x, 0.05, -buca.y)), 0.0, 0.0)
				p.look_at_point(fiume.to_global(poi + Vector3.UP * 0.2))
				# (il giro cominciato dov'ero prima finisce, e lei ricomincia da qui)
				Engine.time_scale = 9.0
				await _f(100 if cella == "D5" else 24)
				for k in 2:
					Engine.time_scale = 9.0
					await _f(9)
					Engine.time_scale = 1.0
					await _f(2)
					await _salva("lei_%s_%d" % [cella, k])
					print("lei fase %s in_giro %s energia %.2f a %s" % [lab.lei.fase, lab.lei.in_giro(), AcquaDiLei._luce.light_energy if AcquaDiLei._luce else -1.0, lab.lei.punto_luce.snappedf(0.1)])
		"fogli":
			for n in lab.incroci:
				for m: Marker3D in n.find_children("*", "Marker3D", true, false):
					var a := m.global_position + m.global_basis.z * 0.9
					a.y = fiume.to_global(Vector3(0, LabirintoCieli.PALCO, 0)).y + 0.05
					await _guarda("%s_%s" % [n.name, m.name], a, m.global_position, 6)
					# (di taglio, a mezzo metro: si vede se sta staccato)
					var t := m.global_position + m.global_basis.z * 0.12 + m.global_basis.x * 0.7
					t.y = a.y
					await _guarda("%s_%s_taglio" % [n.name, m.name], t, m.global_position, 4)


## L'infermeria da sola, al buio della risalita. Stati: chiusa (com'è quando si entra), pozze (il pulsante premuto).
func _infermeria(stato: String) -> void:
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var we := WorldEnvironment.new()
	we.environment = RiscaldamentoShader.ambiente()
	r.add_child(we)
	var inf := (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	r.add_child(inf)
	_giocatore(r, Vector3(1.6, 0.05, 2.6))
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	if stato == "pozze":
		(inf.get(&"interruttore") as WaterButton).powered = true
	await _f(60)
	var viste := {
		"ingresso": [Vector3(1.6, 0, 2.6), Vector3(-0.5, 1.0, -2.5)], "indietro": [Vector3(-1.0, 0, -0.5), Vector3(1.7, 1.2, 3.2)],
		"lettino": [Vector3(1.2, 0, 0.6), Vector3(2.75, 0.7, 2.1)], "armadietto": [Vector3(1.5, 0, 0.1), Vector3(3.2, 1.1, 0.35)],
		"lavandino": [Vector3(-0.6, 0, 1.6), Vector3(-0.6, 0.8, 3.2)], "soccorso": [Vector3(-1.8, 0, 0.5), Vector3(-3.2, 1.2, 0.35)],
		"schedario": [Vector3(-1.4, 0, -0.4), Vector3(-3.0, 0.8, -1.1)], "cassaforte": [Vector3(2.2, 0, -0.7), Vector3(3.2, 1.3, -1.05)],
		"porta_nord": [Vector3(-1.4, 0, -1.2), Vector3(-2.2, 1.1, -3.2)], "negatoscopio": [Vector3(0.5, 0, -1.6), Vector3(0.5, 1.5, -3.2)],
		"attesa": [Vector3(0.4, 0, -0.2), Vector3(-1.0, 0.5, 1.2)], "soffitto": [Vector3(1.2, 0, 0.9), Vector3(1.6, 2.9, 2.6)],
	}
	for n: String in viste:
		if filtro == "" or n in filtro.split(","):
			await _guarda("inf_%s_%s" % [stato, n], (viste[n][0] as Vector3) + Vector3.UP * 0.05, viste[n][1], 10)


func _celle(nome: String, celle: Array, casa: Node3D) -> void:
	for i in celle.size():
		if filtro != "" and not String(celle[i]).contains(filtro):
			continue
		var qui := LabirintoCieli.centro(celle[i])
		if LabirintoCieli.BOCCAPORTI.has(celle[i]):
			var b: Vector2 = LabirintoCieli.BOCCAPORTI[celle[i]]
			qui -= Vector3(b.x, 0, b.y)
		var poi := LabirintoCieli.centro(celle[i + 1]) if i + 1 < celle.size() else qui * 2.0 - LabirintoCieli.centro(celle[i - 1])
		await _guarda("%s_%02d_%s" % [nome, i, celle[i]], casa.to_global(qui + Vector3.UP * 0.05), casa.to_global(poi + Vector3.UP * 1.35), 8)


func _guarda(nome: String, dove: Vector3, mira: Vector3, attesa: int) -> void:
	p.teleport(dove, 0.0, 0.0)
	p.look_at_point(mira)
	await _f(attesa)
	await _salva(nome)


func _salva(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	print("salvato %s %d s, a %s" % [nome, Time.get_ticks_msec() / 1000, p.global_position.snappedf(0.01)])


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
