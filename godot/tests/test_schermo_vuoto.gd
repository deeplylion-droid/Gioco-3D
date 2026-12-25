extends Node
## Lo schermo vuoto (build di stupore, interfaccia 4). Un giocatore finto che non fa niente: a riposo lo schermo non ha
## niente, e ogni aiuto arriva nei tempi scritti, uno alla volta, non più di due volte, mai a chi il gesto lo sa. L'invito
## sta sull'oggetto le prime due volte. Il punto solo con la pompa. La firma del cubo quando salva. A comandi bloccati
## niente. «Mai» e «Tutti» fanno quello che dicono.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_schermo_vuoto.gd

const PLAYER := "res://scenes/player/player.tscn"

var _ok := 0
var _ko := 0
var _p: Player
var _h: Hud
var _scena: Node3D


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _aspetta(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


## Quello che si vede dell'HUD adesso.
func _visibili() -> Array:
	var out := []
	for n in _h.find_children("*", "Control", true, false):
		var c := n as Control
		if (c is TextureRect or c is Label or c is ColorRect or c is ProgressBar or c is PanelContainer) and c.is_visible_in_tree():
			if c is Label and (c as Label).text == "":
				continue
			var a := 1.0
			var q: Node = c
			while q is CanvasItem:
				a *= (q as CanvasItem).modulate.a
				q = q.get_parent()
			if a > 0.01:
				out.append(String(c.name) if not c is DisegnoPastello else (c as DisegnoPastello).nome)
	return out


func _aspetta_aiuto(g: StringName, massimo: float) -> float:
	for i in int(massimo * 60.0):
		await get_tree().physics_frame
		if _h.aiuti.mostrato == g:
			return i / 60.0
	return -1.0


func _run() -> void:
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	_scena = Node3D.new()
	get_tree().root.add_child(_scena)
	get_tree().current_scene = _scena
	_muro(Vector3(0, -0.25, 0), Vector3(600, 0.5, 600))
	_p = (load(PLAYER) as PackedScene).instantiate()
	_scena.add_child(_p)
	_p.global_position = Vector3(0, 0.02, 0)
	await _aspetta(0.5)
	_h = _p.get_node(^"HUD")
	check(_h.layer == 60, "l'HUD è al livello 60, sopra la lente")
	check(_visibili().is_empty(), "appena entrato lo schermo è vuoto %s" % str(_visibili()))

	print("Non fa niente")
	var t := await _aspetta_aiuto(&"guarda", 8.0)
	check(t > 4.0 and t < 5.5, "dopo 5 s fermo: guarda (%.1f s)" % (t + 0.5))
	await _aspetta(0.6)
	check(_visibili() == ["guarda", "mouse"] or "guarda" in _visibili(), "si vede il disegno, col mouse %s" % str(_visibili()))
	_p.set_look(_p.yaw + 1.2, 0.0)
	await _aspetta(0.5)
	check(_h.aiuti.mostrato == &"" and Aiuti.imparato(&"guarda"), "appena si guarda intorno se ne va")
	await _aspetta(0.5)
	check(_visibili().is_empty(), "e lo schermo torna vuoto %s" % str(_visibili()))
	t = await _aspetta_aiuto(&"cammina", 20.0)
	check(t > 3.0 and t < 13.0, "poi, dopo un riposo, cammina (%.1f s)" % t)
	Input.action_press(&"move_forward")
	await _aspetta(1.2)
	check(Aiuti.imparato(&"cammina") and _h.aiuti.mostrato != &"cammina", "cammina, e se ne va")
	t = await _aspetta_aiuto(&"corri", 20.0)
	check(t > 3.0 and t < 14.0, "sempre dritto senza correre: corri (%.1f s)" % t)
	Input.action_press(&"sprint")
	await _aspetta(0.6)
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	check(_h.aiuti.mostrato == &"", "corre, e se ne va")

	print("Una serranda bassa e un salto")
	_p.teleport(Vector3(0, 0.02, 0), 0.0)
	var serranda := _muro(Vector3(0, 2.2, -1.1), Vector3(4, 2.4, 0.2))
	Input.action_press(&"move_forward")
	t = await _aspetta_aiuto(&"abbassati", 18.0)
	check(t > 1.5, "davanti alla serranda bassa: abbassati (%.1f s)" % t)
	_h.aiuti.call(&"_via", 0.0)
	Input.action_release(&"move_forward")
	Input.action_press(&"crouch")
	await _aspetta(0.4)
	Input.action_release(&"crouch")
	check(Aiuti.imparato(&"abbassati"), "si abbassa: imparato")
	serranda.queue_free()
	await _aspetta(0.4)
	var gradino := _muro(Vector3(0, 0.35, -1.2), Vector3(4, 0.7, 0.6))
	Input.action_press(&"move_forward")
	t = await _aspetta_aiuto(&"salta", 18.0)
	check(t > 1.5, "davanti a un gradino alto: salta (%.1f s)" % t)
	Input.action_press(&"jump")
	await _aspetta(0.2)
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	check(_h.aiuti.mostrato == &"" and Aiuti.imparato(&"salta"), "salta: imparato")
	gradino.queue_free()

	print("Uno alla volta, e non più di due")
	Interfaccia.memoria.clear()
	Interfaccia.gesto_imparato(&"guarda")
	_p.teleport(Vector3(5, 0.02, 5), 0.0)
	_h.aiuti.set(&"_strada", 0.0)
	var viste := 0
	for k in 3:
		_h.aiuti.set(&"_riposo", 0.0)
		(_h.aiuti.get(&"_da") as Dictionary)[&"cammina"] = 10.0
		await _aspetta(0.1)
		if _h.aiuti.mostrato == &"cammina":
			viste += 1
		_h.aiuti.call(&"_via", 0.0)
	check(viste == 2, "lo stesso aiuto non torna più di due volte (%d)" % viste)
	Aiuti.chiedi(&"sdraiati")
	_h.aiuti.set(&"_riposo", 0.0)
	await _aspetta(0.2)
	check(_h.aiuti.mostrato == &"sdraiati", "una zona chiede il suo gesto")
	Aiuti.fatto(&"sdraiati")
	await _aspetta(0.5)
	check(_visibili().is_empty(), "e quando è fatto se ne va")

	print("L'invito sull'oggetto")
	var porta := Interactable.new()
	porta.prompt = "Apri"
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(0.4, 0.4, 0.2)
	porta.add_child(cs)
	_scena.add_child(porta)
	porta.global_position = _p.get_eye_position() + Vector3(0.12, -0.08, -1.4)
	_p.look_at_point(porta.global_position + Vector3(-0.1, 0.06, 0))
	for giro in 3:
		await _aspetta(0.5)
		if giro < 2:
			var v := _visibili()
			check("aprire" in v and v.size() <= 3, "la volta %d il disegno è sulla maniglia %s" % [giro + 1, str(v)])
			var box := _h.get(&"_comando") as Control
			var dove := get_viewport().get_camera_3d().unproject_position(porta.global_position)
			check((box.position + box.size * 0.5).distance_to(dove) < 4.0, "proprio lì, non al centro dello schermo")
			check(_h.tasto_mostrato() == "E", "col suo tasto (%s)" % _h.tasto_mostrato())
		else:
			check(not "aprire" in _visibili(), "la terza lo sai già %s" % str(_visibili()))
		Input.action_press(&"interact")
		await _aspetta(0.1)
		Input.action_release(&"interact")
	porta.queue_free()
	await _aspetta(0.3)

	print("Il punto, il salvataggio, i comandi bloccati")
	check(not (_h.get(&"_puntino") as Control).visible, "a riposo nessun punto")
	_h.set(&"_punto_t", 0.6)
	await _aspetta(0.1)
	check((_h.get(&"_puntino") as Control).visible, "con la pompa in uso il punto c'è")
	await _aspetta(0.8)
	check(_visibili().is_empty(), "poi se ne va %s" % str(_visibili()))
	Hud.segno(&"orecchio", 0.4)
	await _aspetta(0.2)
	check(_visibili() == ["orecchio"], "un segno al centro, da solo %s" % str(_visibili()))
	await _aspetta(0.8)
	GameState.checkpoint_reached.emit("x")
	await _aspetta(0.6)
	check(_visibili() == ["salvato"], "ha salvato: la firma del cubo %s" % str(_visibili()))
	await _aspetta(2.6)
	check(_visibili().is_empty(), "e dopo un attimo più niente")
	Aiuti.chiedi(&"siediti")
	_h.aiuti.set(&"_riposo", 0.0)
	await _aspetta(0.6)
	_p.input_enabled = false
	GameState.checkpoint_reached.emit("y")
	await _aspetta(1.0)
	check(_visibili().is_empty(), "a comandi bloccati, zero %s" % str(_visibili()))
	_h.set(&"_salvato_t", -1.0)
	_p.input_enabled = true
	Aiuti.fatto(&"siediti")

	print("Le opzioni")
	_h.show_message("Raccolto: prova")
	_h.mostra_cartello(Hud.CARTELLO_COMANDI, 5.0)
	await _aspetta(0.2)
	check(_visibili().is_empty(), "niente messaggi e niente cartelli %s" % str(_visibili()))
	Preferenze.imposta(&"aiuti", 0)
	Interfaccia.memoria.clear()
	(_h.aiuti.get(&"_da") as Dictionary)[&"cammina"] = 50.0
	_h.aiuti.set(&"_riposo", 0.0)
	await _aspetta(1.0)
	check(_visibili().is_empty(), "«Aiuti: mai» è mai")
	Preferenze.imposta(&"aiuti", 2)
	_h.show_message("Raccolto: prova")
	_h.mostra_cartello(Hud.CARTELLO_COMANDI, 5.0)
	await _aspetta(0.2)
	check(_h.cartello() != null and _h.rettangolo_messaggio().size.x > 0.0, "«Aiuti: tutti» rimette cartelli e messaggi")
	Preferenze.imposta(&"mirino", 2)
	await _aspetta(0.1)
	check((_h.get(&"_puntino") as Control).visible, "«Mirino: sempre» rimette il punto")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _muro(dove: Vector3, misure: Vector3) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Layers.WORLD
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = misure
	corpo.add_child(c)
	_scena.add_child(corpo)
	corpo.global_position = dove
	return corpo
