extends Node
## Collaudo 0.6.0 (9682c6c7), punto 6: le attese corrette (attese a fotogrammi che non si rompono se il nodo esce
## dall'albero a metà) nel gioco vero, senza schermo: per ogni zona (risalita, torre, inseguimento, tunnel) F9 e una morte
## nei primi fotogrammi col giocatore vivo, mentre la zona si prepara (AttesaZone non pronta, o la costruzione a pezzi
## in corso); poi la ripartenza fino a zona pronta. Dopo: lei al suo posto (gli ObloLei della zona e la loro lei, la lei
## del tunnel e il suo timer, la fossa). Gli errori si contano dal log (SCRIPT ERROR). AM:.
## Uso: godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/attese_morti.gd [zone]

const TITOLO := "res://scenes/ui/menu_principale.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _vivo(vecchio: int) -> bool:
	var s := get_tree().current_scene
	var g := GameState.player
	return s != null and String(s.name) != "Caricamento" and s.scene_file_path != TITOLO and g != null and is_instance_valid(g) \
			and g.get_instance_id() != vecchio and g.is_inside_tree() and not GameState.is_dying and not GameState.is_restoring()


func _stato_zone() -> String:
	var out := []
	for z in [&"risalita", &"torre", &"tunnel"]:
		out.append("%s %s%s" % [z, "pronta" if AttesaZone.e_pronta(z) else "no", " (attesa)" if AttesaZone.in_attesa(z) else ""])
	var s := get_tree().current_scene
	var tun := s.get(&"sala_sottomarino") as Node if s else null
	if tun:
		out.append("tunnel costruendo %s" % tun.get(&"_costruendo"))
	return ", ".join(PackedStringArray(out))


func _lei() -> String:
	var s := get_tree().current_scene
	if s == null:
		return "-"
	var oblo := s.find_children("*", "ObloLei", true, false)
	var visti := []
	for o in oblo:
		var l := o.get(&"lei") as Node3D if &"lei" in o else null
		visti.append("%s:%s" % [o.name, (l.global_position.snappedf(0.1) if l and is_instance_valid(l) else "senza lei")])
	var tun := s.get(&"sala_sottomarino") as Node if s else null
	var lt := tun.get(&"lei_tunnel") as Node3D if tun and &"lei_tunnel" in tun else null
	return "oblò %d %s; lei del tunnel %s" % [oblo.size(), visti.slice(0, 6), (lt.global_position.snappedf(0.1) if lt and is_instance_valid(lt) else "-")]


func _zona(id: String) -> void:
	GameState.reset_progress()
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITOLO:
		get_tree().change_scene_to_file(TITOLO)
		await _fisica(60)
	print("AM: ===== F9 %s: %s" % [id, MenuProva.parti(get_tree(), id)])
	for i in 60 * 600:
		await get_tree().process_frame
		if _vivo(0):
			break
	print("AM: %s: vivo, %s" % [id, _stato_zone()])
	# la morte subito, a metà preparazione
	var v := GameState.player.get_instance_id()
	await get_tree().process_frame
	print("AM: %s: muore adesso: %s" % [id, _stato_zone()])
	GameState.kill_player(&"prova")
	for i in 60 * 600:
		await get_tree().process_frame
		if _vivo(v):
			break
	print("AM: %s: ripartito, %s" % [id, _stato_zone()])
	# fino alla zona pronta (al più 120 s)
	for i in 60 * 120:
		await get_tree().process_frame
		var tutte := true
		for z in [&"risalita", &"torre", &"tunnel"]:
			if AttesaZone.in_attesa(z):
				tutte = false
		if tutte and i > 60 * 5:
			break
	await _fisica(60 * 3)
	print("AM: %s: dopo, %s; %s" % [id, _stato_zone(), _lei()])


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	var zone := (a[1] if a.size() > 1 else "risalita,torre,inseguimento,tunnel").split(",")
	for z in zone:
		await _zona(z)
	print("AM: finito")
	Game.esci(0)
