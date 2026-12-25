extends Node
## La bambola alle spalle (jilly-mente) nella sala vera a luci accese, dagli occhi del giocatore: com'è, voltata, il tocco.
## Uso: scatti_bambola.gd <cartella> [prima,voltata,lato,tocco] [preset] [raggio]

const PARTI := ["Sala/Architettura", "Sala/VascaCentrale", "Sala/Luci", "Sala/Cupola", "Sala/PavimentiBagnati", "Vasca"]
var _s := preload("res://tests/collaudo/parti_sala.gd").new()
var _out := ""
var _preset := "alto"


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[1]
	var quali := a[2].split(",") if a.size() > 2 else PackedStringArray(["prima", "voltata", "lato", "tocco"])
	_preset = a[3] if a.size() > 3 else "alto"
	_s.raggio = float(a[4]) if a.size() > 4 else 9.0
	DirAccess.make_dir_recursive_absolute(_out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(_preset)
	RenderingServer.render_loop_enabled = false
	await _s.carica(get_tree(), PARTI)
	var p := _s.giocatore
	p.add_item(&"zaino_pompa", 1, "")
	p.water_pack.set_equipped(true, false)
	p.camera.make_current()
	BambolaAlleSpalle.acceso = true
	var b := BambolaAlleSpalle.new()
	_s.sempre.append(b)
	_s.radice.add_child(b)
	await _fisica(60)
	var qui := Vector3(0.4, 0.05, 6.0)
	var lei := Vector3(0.0, 1.5, 9.0)
	print("pronto, memoria %d MB" % (OS.get_static_memory_usage() / 1048576))
	for nome in quali:
		if nome == "prima":
			p.teleport(qui)
			await _fisica(5)
			await _guarda(lei, nome)
			continue
		if b.stato == BambolaAlleSpalle.Stato.FERMA:
			p.teleport(qui)
			await _fisica(3)
			p.look_at_point(Vector3(0.4, 1.6, -20))
			b._t = 19.5
			await _fisica(60)
			print("stato ", b.stato, " occhio a %.2f m" % b.bambola.get_eye_position().distance_to(p.camera.global_position))
		match nome:
			"voltata":
				await _guarda(lei, nome)
			"lato":
				p.teleport(Vector3(-3.0, 0.05, 6.2))
				await _fisica(5)
				await _guarda(Vector3(0.2, 1.3, 9.0), nome)
			"tocco":
				p.teleport(qui)
				await _fisica(3)
				p.look_at_point(lei)
				await _fisica(30)
				p.look_at_point(Vector3(1.0, 1.5, -20))
				_s.accendi(p.camera.global_position, p.camera.global_position)
				b._t = 8.8
				await _fisica(20)
				var c := b.find_child("CeLHai", true, false) as CeLHai
				for t: float in [1.0, 2.1, 2.5]:
					while is_instance_valid(c) and c._t < t:
						await get_tree().process_frame
					await _foto("tocco_%.1f" % t)
	get_tree().quit()


func _guarda(dove: Vector3, nome: String) -> void:
	_s.giocatore.look_at_point(dove)
	print("accese ", _s.accendi(_s.giocatore.camera.global_position, dove))
	await _fisica(40)
	_s.giocatore.look_at_point(dove)
	await _foto(nome)


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [nome, _preset]))
	RenderingServer.render_loop_enabled = false
	print("salvato ", nome, " ", _preset)
