extends Node
## Gli effetti sopra una zona vera (gli interni, leggeri), dagli occhi del giocatore: il risveglio con l'acqua sull'occhio,
## le gocce che vanno da lei, l'alone, lei vicina, la caduta, la presa col glitch.
## Uso (sotto il render.lock): come scatti_finitura.gd, poi <cartella> <cosa separata da virgole>
##   risveglio: -1 · 0,5 · 1,3 · 2,1 · 3,0 · 7,6 · 8,8 (la scena vera, coi suoi tempi)
##   gocce: calma, lei a sinistra, silenzio · alone · vicina · caduta

var cartella := ""
var cosa := PackedStringArray()
var livello: Node
var p: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.set_meta(&"precarica_torre_spento", true)
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	cosa = a[2].split(",")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "medio")
	seed(4)
	if cosa.has("presa"):
		await _presa()
		get_tree().quit()
		return
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await _frames(6)
	get_tree().paused = false
	livello = get_tree().current_scene
	p = GameState.player
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	if cosa.has("risveglio"):
		await _risveglio()
	p.teleport(Vector3(21.2, 0.0, -1.35), 0.0, 0.0)
	p.look_at_point(Vector3(9.0, 1.25, -1.05))
	await _frames(4)
	if cosa.has("gocce"):
		await _gocce()
	if cosa.has("alone"):
		await _alone()
	if cosa.has("vicina"):
		await _vicina()
	if cosa.has("caduta"):
		await _caduta()
	get_tree().quit()


## La scena vera a passi lunghi (il renderer software è lento): fra uno scatto e l'altro si avanza a mano.
func _risveglio() -> void:
	livello.call(&"fai_risveglio", p, true)
	var s: RisveglioSqualo = livello.find_children("*", "RisveglioSqualo", true, false)[0]
	s.set_process(false)
	s._in_attesa = false
	for t: float in [0.5, 1.05, 1.36, 2.12, 2.72, 3.0, 5.2, 7.62, 8.8, 9.9]:
		while s._t < t - 0.001:
			s._process(1.0 / 60.0)
			RegiaCamera.attiva._process(1.0 / 60.0)
			Lente.attiva._process(1.0 / 60.0)
			Percezione.attiva._process(1.0 / 60.0)
			GocceOcchi.attive.passo(1.0 / 60.0)
		get_tree().paused = true
		await _salva("risveglio_%04d" % int(t * 100))
		get_tree().paused = false
	s._termina()
	Lente.azzera()


func _gocce() -> void:
	GocceOcchi.asciuga()
	GocceOcchi.bagna(20)
	await _passa(1.0)
	await _salva("gocce_1_calma")
	Percezione.chiama(p.camera.global_position - p.camera.global_basis.x * 6.0 - p.camera.global_basis.z, 1.0)
	await _passa(1.0)
	await _salva("gocce_2_lei_a_sinistra")
	Percezione.verso_di_te(true)
	await _passa(1.4)
	await _salva("gocce_3_verso_di_te")
	Percezione.libera()
	GocceOcchi.asciuga()


func _alone() -> void:
	var l := OmniLight3D.new()
	l.light_color = AcquaDiLei.ROSA
	l.light_energy = 2.6
	l.omni_range = 4.5
	livello.add_child(l)
	l.global_position = Vector3(14.5, 0.25, -1.9)
	await _frames(3)
	await _salva("alone_senza")
	AloneDiLei.su(l)
	await _frames(3)
	await _salva("alone_con")
	l.queue_free()


func _vicina() -> void:
	Percezione.attiva.set_process(false)
	for q: float in [0.0, 1.0]:
		LutViva.lei(q)
		Lente.lati(q * Percezione.LATI_MAX)
		await _frames(3)
		await _salva("vicina_%d" % int(q))
	LutViva.lei(0.0)
	Lente.lati(0.0)
	Percezione.attiva.set_process(true)


func _caduta() -> void:
	var seq: DeathSequence = (load("res://scenes/ui/death_sequence.tscn") as PackedScene).instantiate()
	seq.cause = &"caduta"
	add_child(seq)
	seq.set_process(false)
	for t: float in [0.2, 0.42, 0.7, 0.95]:
		while seq.elapsed < t - 0.001:
			seq._process(1.0 / 60.0)
			RegiaCamera.attiva._process(1.0 / 60.0)
			Lente.attiva._process(1.0 / 60.0)
		get_tree().paused = true
		await _salva("caduta_%03d" % int(t * 100))
		get_tree().paused = false
	seq.queue_free()
	RegiaCamera.azzera()
	Lente.azzera()


## La presa con la fauce, su un palco vuoto (lei è alta: negli interni non ci sta). La scena vera avanzata a mano.
func _presa() -> void:
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres")
	add_child(we)
	for x: Array in [[Vector3(0, -0.5, 0), Vector3(30, 1, 30)], [Vector3(0, 5, -9), Vector3(30, 12, 1)]]:
		var c := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = x[1]
		cs.shape = b
		c.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = x[1]
		mi.mesh = bm
		mi.material_override = load("res://addons/grafica/sala/pavimento.tres") if ResourceLoader.exists("res://addons/grafica/sala/pavimento.tres") else StandardMaterial3D.new()
		c.add_child(mi)
		add_child(c)
		c.position = x[0]
	for x: Array in [[Vector3(-5, 4, -7), Color(1, 0.12, 0.08), 6.0], [Vector3(6, 5, -5), Color(0.4, 0.6, 1.0), 4.0], [Vector3(1.0, 3.6, 0.2), AcquaDiLei.ROSA, 3.0]]:
		var l := OmniLight3D.new()
		l.light_color = x[1]
		l.light_energy = x[2]
		l.omni_range = 10.0
		add_child(l)
		l.position = x[0]
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	p.global_position = Vector3(0, 0, 2.6)
	var lei := MedusaAffacciata.new()
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	lei.animazione = &"inseguimento/incombe"
	add_child(lei)
	lei.global_position = Vector3(0, 0, 0)
	LutViva.grado(&"sala_buio", 0.0)
	p.set_look(0.9, 0.05)          # non la stai guardando: è lei che ti gira il viso
	await _frames(10)
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	var ap := lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.play(&"inseguimento/presa", 0.0)
	lei.attacca(0.7, &"")
	lei.set_process(false)
	lei.add_to_group(&"medusa_che_prende")
	GameState.is_dying = true
	var seq: DeathSequence = (load("res://scenes/ui/death_sequence.tscn") as PackedScene).instantiate()
	seq.cause = &"medusa"
	add_child(seq)
	seq.set_process(false)
	var glitch := seq.find_children("*", "JumpscareGlitch", true, false)[0] as JumpscareGlitch
	glitch.set_process(false)
	for t: float in [0.02, 0.35, 0.6, 0.95, 1.02, 1.14, 1.3, 1.45]:
		while seq.elapsed < t - 0.001:
			ap.advance(1.0 / 60.0)
			lei._process(1.0 / 60.0)
			seq._process(1.0 / 60.0)
			glitch._process(1.0 / 60.0)
			RegiaCamera.attiva._process(1.0 / 60.0)
			Lente.attiva._process(1.0 / 60.0)
		get_tree().paused = true
		await _salva("presa_%03d" % int(t * 100))
		get_tree().paused = false


## [param secondi] di gocce e percezione, senza disegnare.
func _passa(secondi: float) -> void:
	for i in int(secondi * 60.0):
		Percezione.attiva._process(1.0 / 60.0)
		GocceOcchi.attive.passo(1.0 / 60.0)
	await get_tree().process_frame


func _salva(nome: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cartella.path_join(nome + ".png"))
	print("salvato ", nome, " ", Time.get_ticks_msec() / 1000, " s")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
