extends Node
## Collaudo 0.5.0 (unione d7bad508): una morte e una ripartenza in ogni zona nuova, più F9 e Continua, nel gioco vero
## senza schermo. RP:. Zone (argomento, separate da virgola): fiume (sulla ciambella con lo squalo che segue), corridoio
## (il corridoio del fiume davanti al foglio DF), pozze (tolto un colore), sala_buio (con la luce che gira), tunnel.
## Per ognuna: F9; cosa c'è (lo squalo, i bambini visti di sfuggita e il loro stato, lei e la sua luce, i pastelli, le
## pozze, il checkpoint); la morte (GameState.kill_player); la ripartenza: in quanti secondi, schermo libero, il giocatore
## si muove col tasto avanti, e di nuovo cosa c'è (niente rimasto dallo stato di prima). Poi Continua: salvataggio su disco,
## titolo, Continua, le stesse verifiche.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/ripartenze_050.gd <zone>

const TITOLO := "res://scenes/ui/menu_principale.tscn"
var difetti: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _difetto(s: String) -> void:
	difetti.append(s)
	print("RP: DIFETTO " + s)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secondi(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().physics_frame


func _arriva(vecchio: int, massimo := 600.0) -> float:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < massimo * 1000.0:
		await get_tree().process_frame
		var s := get_tree().current_scene
		var g := GameState.player
		if s and String(s.name) != "Caricamento" and s.scene_file_path != TITOLO and g and is_instance_valid(g) and g.get_instance_id() != vecchio \
				and g.is_inside_tree() and not GameState.is_dying and not GameState.is_restoring() and g.input_enabled:
			return (Time.get_ticks_msec() - t) / 1000.0
	return -1.0


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var zone := (a[1] if a.size() > 1 else "fiume,corridoio,pozze,sala_buio,tunnel").split(",")
	Game.pause_on_focus_loss = false
	for z in zone:
		await _zona(z)
	print("RP: difetti %d" % difetti.size())
	for d in difetti:
		print("RP:   " + d)
	print("RP: finito")
	Game.esci(0)


func _f9(id: String) -> bool:
	GameState.save_to_disk = true
	for f in [GameState.SAVE_PATH, GameState.SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	GameState.reset_progress()
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITOLO:
		get_tree().change_scene_to_file(TITOLO)
		await _fisica(60)
	print("RP: F9 %s: %s" % [id, MenuProva.parti(get_tree(), id)])
	var s := await _arriva(0)
	print("RP: %s: arrivato in %.1f s" % [id, s])
	return s >= 0.0


## Cosa c'è adesso: [descrizione, dizionario per il confronto].
func _cosa_ce() -> Array:
	var level := get_tree().current_scene
	var d := {}
	var sq := level.find_children("*", "SqualoFiume", true, false)
	for s in sq:
		d["squalo"] = "%s %s" % [SqualoFiume.Stato.find_key((s as SqualoFiume).stato), (s as SqualoFiume).squalo.visible if (s as SqualoFiume).squalo else "-"]
	for b in level.find_children("*", "BambinoSfuggita", true, false):
		var bs := b as BambinoSfuggita
		d["bimbo " + String(bs.name)] = "%s %s" % [BambinoSfuggita.Stato.find_key(bs.stato), bs.bambino.is_visible_in_tree() if bs.bambino else "-"]
	var l := AcquaDiLei._luce
	d["luce di lei"] = l != null and is_instance_valid(l) and l.is_visible_in_tree() and l.light_energy > 0.01
	var lq := AcquaDiLei._lei
	d["lei"] = lq != null and is_instance_valid(lq) and lq.is_visible_in_tree()
	var pastelli := 0
	for n in level.find_children("Pastello*", "Node3D", true, false):
		if (n as Node3D).is_visible_in_tree():
			pastelli += 1
	d["pastelli visibili"] = pastelli
	var e := level.find_child("EnigmaPozze", true, false) as EnigmaPozze
	if e:
		d["pozze tolti"] = str(e.tolti)
		d["pozze riempiendo"] = str(e.riempiendo)
	var fl := level.find_child("FiumeLento", true, false) as FiumeLento
	if fl:
		d["fiume a bordo"] = fl.a_bordo()
	d["checkpoint"] = String(GameState.snapshot.get("checkpoint", ""))
	return [str(d), d]


func _prepara(z: String) -> void:
	var level := get_tree().current_scene
	var p := GameState.player
	match z:
		"fiume":
			var ris := level.get_node_or_null(^"Risalita")
			if ris and ris.has_method(&"carica_subito"):
				ris.call(&"carica_subito")
			var fl: FiumeLento = null
			for i in 6000:
				await get_tree().process_frame
				fl = level.find_child("FiumeLento", true, false) as FiumeLento
				if fl and fl.squalo:
					break
			var mk: Node3D = null
			for n in level.find_children("Imbarco", "Marker3D", true, false):
				mk = n
			if mk:
				p.teleport(mk.global_position, 0.0, 0.0)
			await _fisica(3)
			fl.sali(p)
			for i in 60 * 120:
				await get_tree().physics_frame
				if (fl.squalo as SqualoFiume).stato != SqualoFiume.Stato.ASSENTE:
					break
			await _secondi(2.0)
		"corridoio":
			var ris := level.get_node_or_null(^"Risalita")
			if ris and ris.has_method(&"carica_subito"):
				ris.call(&"carica_subito")
			var df: Node3D = null
			for i in 6000:
				await get_tree().process_frame
				df = level.find_child("StoriaDF", true, false) as Node3D
				if df:
					break
			if df:
				var piedi := df.global_position - Vector3.UP * (df as DisegnoBambino).altezza + df.global_basis.z * 3.0
				p.teleport(piedi, atan2(df.global_basis.z.x, df.global_basis.z.z), 0.0)
			await _secondi(4.0)
		"pozze":
			var e := level.find_child("EnigmaPozze", true, false) as EnigmaPozze
			if not p.has_item(&"zaino_pompa"):
				p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
			p.water_pack.set_equipped(true, false)
			var c: String = EnigmaPozze.GIUSTI[0]
			var t: WaterTank = null
			for u: WaterTank in e.pozze_del_colore(c):
				if t == null or u.position.z > t.position.z:
					t = u
			var dove := e.to_global(Vector3(t.position.x, 0.0, e.passo * 2.5 + 0.6))
			p.teleport(dove + Vector3.UP * 0.05)
			await _fisica(3)
			p.look_at_point(Vector3(t.global_position.x, t.get_surface_global_y(), t.global_position.z))
			Input.action_press(&"suck")
			await _fisica(30)
			Input.action_release(&"suck")
			await _secondi(8.0)
		"sala_buio":
			p.teleport(p.global_position + Vector3(0, 0, -2.5))
			await _secondi(8.0)
		_:
			await _secondi(3.0)


func _zona(z: String) -> void:
	var id := "fiume" if z == "corridoio" else z
	if not await _f9(id):
		_difetto("%s: F9 non arriva" % z)
		return
	await _prepara(z)
	var prima: Array = _cosa_ce()
	print("RP: %s: prima della morte: %s" % [z, prima[0]])
	var p := GameState.player
	var v := p.get_instance_id()
	var cp := String(GameState.snapshot.get("checkpoint", ""))
	GameState.kill_player(&"prova")
	var s := await _arriva(v, 300.0)
	await _verifica(z, "dopo la morte", s, cp)
	# Continua
	GameState._write_disk()
	var salvato := String(GameState.salvataggio().get("checkpoint", ""))
	GameState.reset_progress()
	get_tree().change_scene_to_file(TITOLO)
	await _fisica(90)
	var tt := get_tree().current_scene
	var voci: Array = tt.call(&"voci") if tt and tt.has_method(&"voci") else []
	if voci.is_empty():
		_difetto("%s: nel titolo non c'è Continua" % z)
		return
	var v2 := GameState.player.get_instance_id() if GameState.player and is_instance_valid(GameState.player) else 0
	(voci[0] as Button).pressed.emit()
	var s2 := await _arriva(v2, 600.0)
	await _verifica(z, "dopo Continua", s2, salvato)


func _verifica(z: String, quando: String, s: float, cp: String) -> void:
	if s < 0:
		_difetto("%s %s: il giocatore non riparte" % [z, quando])
		return
	var t := Time.get_ticks_msec()
	while not Dissolvenza.schermo_libero(get_tree()) and Time.get_ticks_msec() - t < 20000:
		await get_tree().process_frame
	var libero := Dissolvenza.schermo_libero(get_tree())
	var p := GameState.player
	var da := p.global_position
	Input.action_press(&"move_forward")
	await _fisica(40)
	Input.action_release(&"move_forward")
	var mosso := AcquaDiLei._in_pianta(da, p.global_position)
	await _secondi(1.0)
	var dopo: Array = _cosa_ce()
	print("RP: %s %s: in %.1f s, schermo libero %s dopo %.1f s, col tasto avanti si muove di %.2f m, checkpoint %s (prima %s); cosa c'è: %s" % [z, quando, s,
			libero, (Time.get_ticks_msec() - t) / 1000.0, mosso, GameState.snapshot.get("checkpoint", ""), cp, dopo[0]])
	if not libero:
		_difetto("%s %s: schermo non libero dopo 20 s" % [z, quando])
	if mosso < 0.3:
		_difetto("%s %s: il giocatore non si muove (%.2f m)" % [z, quando, mosso])
	var d: Dictionary = dopo[1]
	if bool(d.get("luce di lei", false)) and z != "sala_buio" and z != "pozze":
		_difetto("%s %s: la luce di lei accesa subito" % [z, quando])
	if String(d.get("squalo", "ASSENTE")).begins_with("SEGUE") or String(d.get("squalo", "")).ends_with("true"):
		_difetto("%s %s: lo squalo è rimasto (%s)" % [z, quando, d["squalo"]])
	if z == "pozze" and String(d.get("pozze tolti", "[]")) != "[]":
		_difetto("%s %s: le pozze non sono piene (tolti %s)" % [z, quando, d["pozze tolti"]])
