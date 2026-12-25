extends Node
## Scatti delle mani dagli occhi del giocatore (e da vicino) nel livello di prova, con tre luci diverse.
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 960x540 \
##   --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_mani.gd <cartella> <passi separati da virgole>
## Passi: riposo, mira, corsa, spara, polso, dorso, aperta, buio, vicino:<nome della posa>, luce:<neutra|rossa|rosa|buio>

const LEVEL := "res://scenes/test/test_level.tscn"

var cart := ""
var p: Player
var c: Corpo
var _amb: Environment


func _ready() -> void:
	_run.call_deferred()


## I fotogrammi sono contati a 60 al secondo: con --fixed-fps 12 se ne aspetta un quinto (llvmpipe è lento).
func _frames(n: int) -> void:
	for i in maxi(2, int(ceil(n * float(Engine.get_meta(&"passo_scatti", 1.0))))):
		await get_tree().process_frame


func _scatto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join(nome + ".png"))
	print("T SCATTO ", nome, " ", Time.get_ticks_msec())


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	if OS.get_environment("SCATTI_FPS") != "":
		Engine.set_meta(&"passo_scatti", float(OS.get_environment("SCATTI_FPS")) / 60.0)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	if a.size() > 3:
		Grafica.applica_preset(a[4] if a.size() > 4 else "alto")
		get_tree().change_scene_to_file(LEVEL if a[3] == "livello" else a[3])
	else:
		Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
		_stanza()
	print("T caricata ", Time.get_ticks_msec())
	await _frames(12)
	print("T dodici fotogrammi ", Time.get_ticks_msec())
	p = GameState.player
	for i in 200:
		if p:
			break
		await get_tree().process_frame
		p = GameState.player
	p.input_enabled = true
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(14.0)
	c = Corpo.di(p)
	get_tree().paused = false
	if a.size() <= 3:
		p.teleport(Vector3(0.0, 0.0, 2.0), 0.0, -0.05)
	await _frames(10)
	var luce := "neutra"
	var n := 0
	for passo in a[2].split(","):
		n += 1
		var v := passo.split(":")
		var nome := "%02d_%s_%s" % [n, luce, passo.replace(":", "-").replace(";", "_")]
		match v[0]:
			"luce":
				luce = v[1]
				_luci(luce)
				await _frames(3)
			"riposo":
				c.lancia(Corpo.Lancia.RIPOSO)
				await _frames(50)
				await _scatto(nome)
			"mira":
				c.lancia(Corpo.Lancia.MIRA)
				await _frames(40)
				await _scatto(nome)
			"corsa":
				c.lancia(Corpo.Lancia.CORSA)
				await _frames(50)
				await _scatto(nome)
			"spara":
				c.lancia(Corpo.Lancia.AUTO)
				Input.action_press("spray")
				await _frames(25)
				await _scatto(nome)
				Input.action_release("spray")
			"polso", "dorso":
				c.lancia(Corpo.Lancia.AUTO)
				c.segno_vai(float(v[1]) if v.size() > 1 else 0.04, 0.1)
				c.mano(0).vai(c._davanti_polso(v[0] == "dorso"), &"difesa", 0.5, true)
				await _frames(60)
				await _scatto(nome)
			"posa":
				c.mano(0).posa(StringName(v[1]))
				await _frames(40)
				await _scatto(nome)
			"vista":
				var q := v[1].split_floats(";")
				p.teleport(Vector3(q[0], q[1], q[2]), 0.0, 0.0)
				p.look_at_point(Vector3(q[3], q[4], q[5]))
				await _frames(20)
			"tecnici":
				var look := get_tree().current_scene.find_child("LuciTecnici", true, false) as LookTecnici
				if look:
					look.imposta_stato(LookTecnici.Stato.BLACKOUT if v[1] == "blackout" else LookTecnici.Stato.PRIMA_DEL_RISVEGLIO)
			"ombra":
				# una lampada bassa alle spalle: l'ombra del corpo davanti
				_luci("buio")
				c.ombra.segue = p
				c.ombra.solo_ombra = true
				var o := OmniLight3D.new()
				o.add_to_group(&"luce_prova")
				o.light_color = Color(1.0, 0.25, 0.12)
				o.light_energy = 9.0
				o.omni_range = 12.0
				o.shadow_enabled = true
				get_tree().current_scene.add_child(o)
				o.global_position = p.global_position + p.get_aim_basis() * Vector3(0.35, 0.0, 1.5) + Vector3.UP * 2.3
				p.pitch = -0.42
				if v.size() > 1:
					Input.action_press("move_forward")
				await _frames(24)
				await _scatto(nome)
				Input.action_release("move_forward")
			"fuori":
				c.ombra.segue = null
				c.ombra.global_position = Vector3(0, 0, 1.0)
				c.ombra.solo_ombra = false
				c.ombra.posa(StringName(v[1]), float(v[2]) if v.size() > 2 else 0.5)
				var q3 := Camera3D.new()
				q3.fov = 38.0
				q3.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
				add_child(q3)
				q3.global_position = c.ombra.global_position + Vector3(1.5, 1.4, -2.9)
				q3.look_at(c.ombra.global_position + Vector3.UP * 0.9)
				q3.make_current()
				await _frames(6)
				await _scatto(nome)
				p.camera.make_current()
				q3.queue_free()
			"foto":
				GestiMani.forza_nei_test = true
				p.teleport(Vector3(0.0, 0.0, 1.0), 0.0, -0.05)
				var f := (load("res://scenes/props/polaroid.tscn") as PackedScene).instantiate() as Node3D
				f.set(&"snap_to_surface", false)
				f.set(&"photo", int(v[1]) if v.size() > 1 else 3)
				f.set(&"ferma", true)
				get_tree().current_scene.add_child(f)
				f.global_position = Vector3(0.0, 0.8, 0.3)
				await _frames(6)
				FotoInMano.comincia(c, f)
				f.visible = false
				await _frames(60)
				await _scatto(nome)
				for q4 in c.get_children():
					if q4 is FotoInMano:
						q4.free()
				await _frames(40)
			"impronta":
				# impronta:<secondi dopo>  una sola, bagnata, dal passo di chi si ferma a guardarla
				c._fermo = 9.0
				c.bagnato = 1.0
				p.teleport(Vector3(-0.94, 0.0, 3.6), 0.0, -0.12)
				Input.action_press("crouch")
				Input.action_press("move_forward")
				for q6 in 40:
					await get_tree().process_frame
					if c.strada._attaccata and c.mano(0).quanto >= 1.0:
						break
				Input.action_release("move_forward")
				Input.action_release("crouch")
				c.strada._stacca(0.3)
				var li := c.strada._punto
				p.teleport(Vector3(-0.75, 0.0, li.z + 0.45), 0.6, -0.3)
				c.strada._pausa = 99.0
				p.look_at_point(li)
				if v.size() > 1:
					for d6 in c.strada._decal:
						(d6.get_meta(&"asciuga") as Tween).custom_step(float(v[1]))
				await _frames(30)
				await _scatto(nome)
			"orecchio":
				# orecchio:<fotogrammi;fotogrammi>
				preload("res://scripts/game/stato_storia.gd").mano_orecchio = false
				c.timore._canta = true
				c.timore._guarda = 99.0
				c.timore._ascolta = 99.0
				Lei.vicinanza = 1.0
				var tq := 0.0
				for q7 in v[1].split_floats(";"):
					while tq < q7:
						await get_tree().process_frame
						tq += 1.0 / float(Engine.get_meta(&"passo_scatti", 1.0))
					await _scatto("%s_%03d" % [nome, int(q7)])
			"corpo":
				# corpo:<trema|mano_vuota|avvisa|scrolla|a_vuoto>:<fotogrammi;fotogrammi>  i momenti in cui il corpo ti tradisce
				if v[1] == "trema":
					c.prese.ti_riporta()
				else:
					c.tradisce.call(StringName(v[1]))
				var tc := 0.0
				for q8 in v[2].split_floats(";"):
					while tc < q8:
						await get_tree().process_frame
						tc += 1.0 / float(Engine.get_meta(&"passo_scatti", 1.0))
					await _scatto("%s_%03d" % [nome, int(q8)])
				c.tradisce.smetti(0.1)
				await _frames(20)
			"campo":
				Grafica.imposta("fov", float(v[1]))
				await _frames(4)
			"cede":
				c.timore.si_spegne()
				await _frames(16)
				await _scatto(nome + "_cede")
				await _frames(50)
				await _scatto(nome + "_stringe")
			"gesto":
				# gesto:<nome>:<fotogrammi;fotogrammi>  la cosa vera, a portata di mano davanti a una parete
				await _gesto(StringName(v[1]), v[2].split_floats(";"), nome)
			"muro":
				c._fermo = 9.0
				p.teleport(Vector3(-0.94, 0.0, 3.6), 0.0, -0.12)
				Input.action_press("crouch")
				Input.action_press("move_forward")
				for q5 in 26:
					await get_tree().process_frame
					await get_tree().process_frame
					if c.strada._attaccata and c.mano(0).quanto >= 1.0:
						break
					if c.strada._attaccata and c.mano(0).quanto >= 1.0:
						break
				await _scatto(nome)
				c.bagnato = 1.0
				c.segno_vai(0.5, 0.1)
				await _frames(20)
				c.strada._impronta()
				Input.action_release("move_forward")
				Input.action_release("crouch")
				c.strada._stacca(0.3)
				p.teleport(p.global_position + Vector3(0.5, 0, 0.5), 0.5, -0.45)
				await _frames(20)
				await _scatto(nome + "_impronta")
				c.segno_riposo()
				await _frames(40)
			"scala":
				var l := Ladder.new()
				l.height = 2.6
				get_tree().current_scene.add_child(l)
				l.global_position = Vector3(0.0, 0.0, -3.25)
				p.teleport(Vector3(0.0, 0.0, -2.5), 0.0, 0.0)
				await _frames(8)
				Input.action_press("move_forward")
				await _frames(26)
				await _scatto(nome)
				Input.action_release("move_forward")
				await _frames(10)
				await _scatto(nome + "_ferma")
				p.teleport(Vector3(0.0, 0.0, 2.0), 0.0, 0.0)
				l.queue_free()
				await _frames(20)
			"tanica":
				p.water_pack.set_tank_amount(0.0)
				p.water_pack._add_water(16.0, {WaterMix.VIVA: 1.0})
				await _frames(20)
				await _scatto(nome + "_accesa")
				Input.action_press("copri")
				await _frames(40)
				await _scatto(nome + "_coperta")
				Input.action_release("copri")
				await _frames(30)
			"vecchio":
				Corpo.attivo = false
				p.water_pack.lance_rig.call(&"mostra_mani", true)
				await _frames(20)
				await _scatto(nome)
				Corpo.attivo = true
				p.water_pack.lance_rig.call(&"mostra_mani", false)
				await _frames(10)
			"presa":
				c.prese.comincia(StringName(v[1]))
				await _frames(34)
				await _scatto(nome)
				c.prese.tipo = &""
				c.paura = 0.0
				for lt in 2:
					c.mano(lt).a_casa_subito()
				await _frames(10)
			"riporta":
				c.prese.ti_riporta()
				await _frames(50)
				await _scatto(nome)
				await _frames(130)
			"ferma":
				c.lancia(Corpo.Lancia.AUTO)
				await _frames(100)
				await _scatto(nome.substr(0, 12))
			"bagnato":
				c.bagnato = float(v[1])
			"lascia":
				c.mano(0).lascia(0.2)
				await _frames(20)
			"vicino":
				await _vicino(nome)
	print("FINE")
	get_tree().quit()


## Una stanza piccola di lamiera e piastrelle: si carica in pochi secondi e basta per giudicare le mani.
func _stanza() -> void:
	var r := Node3D.new()
	r.name = "Stanza"
	var corrente := get_tree().current_scene
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	if corrente and corrente != self:
		corrente.queue_free()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.012, 0.015)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.85, 1.0)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	r.add_child(we)
	for m in [[Vector3(4, 0.2, 9), Vector3(0, -0.1, 0), Color(0.16, 0.17, 0.17), 0.25], [Vector3(4, 0.2, 9), Vector3(0, 2.7, 0), Color(0.12, 0.12, 0.12), 0.7],
			[Vector3(0.2, 2.8, 9), Vector3(-1.6, 1.3, 0), Color(0.25, 0.27, 0.25), 0.4], [Vector3(0.2, 2.8, 9), Vector3(1.6, 1.3, 0), Color(0.25, 0.27, 0.25), 0.4],
			[Vector3(4, 2.8, 0.2), Vector3(0, 1.3, -3.4), Color(0.22, 0.10, 0.07), 0.5]]:
		var b := StaticBody3D.new()
		b.collision_layer = Layers.WORLD
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = m[0]
		cs.shape = bs
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = m[0]
		mi.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = m[2]
		mt.roughness = m[3]
		mi.material_override = mt
		b.add_child(mi)
		b.position = m[1]
		r.add_child(b)
	var l := OmniLight3D.new()
	l.position = Vector3(-0.7, 2.4, 0.4)
	l.light_energy = 6.0
	l.light_color = Color(1.0, 0.93, 0.82)
	l.omni_range = 7.0
	l.shadow_enabled = true
	r.add_child(l)
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(pl)


func _luci(q: String) -> void:
	for l in get_tree().root.find_children("*", "Light3D", true, false):
		if not c.is_ancestor_of(l):
			(l as Light3D).visible = q == "neutra"
	for w in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if _amb == null:
			_amb = (w as WorldEnvironment).environment
		var e := _amb.duplicate() as Environment
		if q != "neutra":
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = {"rossa": Color(0.5, 0.18, 0.15), "blu": Color(0.25, 0.4, 0.7), "buio": Color(0.3, 0.4, 0.5)}.get(q, Color.WHITE)
			e.ambient_light_energy = {"rossa": 0.25, "blu": 0.35, "buio": 0.05}.get(q, 0.1)
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color.BLACK
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		(w as WorldEnvironment).environment = e
	for x in get_tree().get_nodes_in_group(&"luce_prova"):
		x.free()
	if q in ["rossa", "blu"]:
		var o := OmniLight3D.new()
		o.add_to_group(&"luce_prova")
		o.light_color = Color(1.0, 0.16, 0.08) if q == "rossa" else Color(0.45, 0.65, 1.0)
		o.light_energy = 7.0
		o.omni_range = 7.0
		o.shadow_enabled = true
		get_tree().current_scene.add_child(o)
		o.global_position = p.global_position + (Vector3(-1.1, 2.4, -1.4) if q == "rossa" else Vector3(1.4, 2.3, 0.9))


func _vicino(nome: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.01
	add_child(cam)
	for lato in 2:
		var ctr: Vector3 = c.global_transform * c.braccia[lato].centro_palmo()
		var b := p.camera.global_basis
		var k := 0
		for d in [Vector3(-0.30, 0.10, 0.10), Vector3(0.30, 0.12, 0.05), Vector3(0.0, 0.05, -0.32), Vector3(0.05, 0.34, 0.05)]:
			cam.global_position = ctr + b * (d as Vector3)
			cam.look_at(ctr, b.y)
			cam.make_current()
			await _frames(3)
			await _scatto("%s_%d%d" % [nome, lato, k])
			k += 1
	p.camera.make_current()
	cam.queue_free()


const COSE := {
	&"carta": ["corridoio", "striscia_viva", Vector3(0, 1.95, 1.02)],
	&"maniglia": ["../interni/cabine", "maniglia_W096", Vector3(0, 1.05, 1.05)],
	&"fischietto": ["stanzino", "fischietto_1", Vector3(0, 1.32, 1.12)],
	&"fiocco": ["stanzino", "regalo", Vector3(0, 0.55, 1.0)],
	&"paperella": ["spogliatoi", "paperella_spogliatoi", Vector3(0, 0.0, 1.15)],
	&"volantino": ["corridoio", "porta_stagna_ovest_volantino", Vector3(0, 1.1, 1.06)],
	&"specchio": ["", "", Vector3(0, 1.45, 1.0)],
	&"tessera": ["", "", Vector3(0, 1.3, 1.02)],
}


func _gesto(tipo: StringName, quando: PackedFloat64Array, nome: String) -> void:
	GestiMani.forza_nei_test = true
	c.lancia(Corpo.Lancia.AUTO)
	var dati: Array = COSE[tipo]
	var tutto := Node3D.new()
	get_tree().current_scene.add_child(tutto)
	var parete := MeshInstance3D.new()
	parete.mesh = BoxMesh.new()
	(parete.mesh as BoxMesh).size = Vector3(4, 3, 0.1)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.42, 0.46, 0.42)
	mp.roughness = 0.7
	parete.material_override = mp
	tutto.add_child(parete)
	parete.position = Vector3(0, 1.5, 0.95 if tipo != &"fischietto" else 1.0)
	var su: Node3D = null
	if dati[0] != "":
		var scena := (load(("res://assets/ambienti_interni/%s.gltf" % dati[0]).simplify_path()) as PackedScene).instantiate()
		su = scena.find_child(dati[1], true, false) as Node3D
		su.get_parent().remove_child(su)
		su.owner = null
		scena.free()
		tutto.add_child(su)
		su.transform = Transform3D(Basis.IDENTITY, dati[2])
	var o: Interactable
	if tipo == &"tessera":
		var l := LettoreTessera.new()
		var asp := (load("res://scripts/risalita/lettore_vero.gd") as Script).new() as Node3D
		l.mostra_segnaposto = false
		l.aspetto = asp
		l.add_child(asp)
		o = l
		p.call(&"add_item", &"keycard", 1, "Keycard")
	else:
		o = Interactable.new()
		o.gesto = tipo
	if tipo in [&"volantino", &"maniglia"]:
		su.rotation.y = -PI * 0.5
		su.set_meta(&"asse", Vector3.RIGHT)
		su.set_meta(&"raggio", 0.17)
	o.mano_su = su
	tutto.add_child(o)
	o.position = dati[2] as Vector3
	var riposo := su.transform if su else Transform3D.IDENTITY
	o.interacted.connect(func(_b: Node) -> void:
		if su == null:
			return
		var tw := su.create_tween()
		match tipo:
			&"carta":
				tw.tween_property(su, ^"position", riposo.origin + Vector3(0, -0.34, 0.05), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			&"maniglia":
				tw.tween_property(su, ^"rotation:x", 0.42, 0.10)
				tw.tween_property(su, ^"rotation:x", 0.0, 0.16)
			&"volantino":
				tw.tween_method(func(k: float) -> void: su.transform = riposo * Transform3D(Basis(Vector3.RIGHT, k), Vector3.ZERO), 0.0, TAU * 0.75, 1.5)
			&"paperella":
				su.visible = false
	)
	p.teleport(Vector3(0.05, 0.0, 1.95), 0.0, 0.0)
	var mira := o.global_position - Vector3(0, 0.28 if tipo == &"carta" else 0.0, 0)
	p.look_at_point(mira)
	await _frames(20)
	c.gesti.esegui(o, mira, Vector3.BACK)
	var t := 0.0
	for q in quando:
		while t < q:
			await get_tree().process_frame
			t += 1.0 / float(Engine.get_meta(&"passo_scatti", 1.0))
		await _scatto("%s_%03d" % [nome, int(q)])
	await _frames(60)
	tutto.queue_free()
	await _frames(3)
