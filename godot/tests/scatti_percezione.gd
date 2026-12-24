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
