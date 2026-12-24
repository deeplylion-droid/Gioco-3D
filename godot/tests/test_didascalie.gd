extends Node
## Le didascalie (interfaccia, punto 9): ogni suono di pericolo ha la sua, in due lingue, i nomi esistono nel catalogo, la
## parte da cui arriva è giusta nelle otto direzioni, e un rumore non caccia mai un pericolo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_didascalie.gd

## Prefissi dei suoni di chi ti può prendere: ognuno deve avere la sua riga, o stare qui sotto col perché.
const PERICOLI := ["lei_", "squalo_", "medusa_", "morso"]
const SENZA := {
	&"lei_canto_prima_lontano": "è la metà lontana dello stesso canto: lo scrive quella vicina",
	&"lei_insegue_sb1": "strato della stessa uscita",
	&"lei_tunnel_fiato_loop": "un giro continuo sotto il canto, che si scrive",
	&"medusa_presenza_loop": "un giro continuo: la medusa si vede",
}

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _run() -> void:
	Game.pause_on_focus_loss = false
	var senza := []
	for n: StringName in (load("res://addons/audio/catalogo.gd") as GDScript).SUONI:
		for p: String in PERICOLI:
			if String(n).begins_with(p) and not Didascalie.SUONI.has(n) and not SENZA.has(n):
				senza.append(n)
	check(senza.is_empty(), "ogni suono di pericolo ha la sua didascalia %s" % [senza])
	Lingua.imposta("en")
	var uguali := []
	for n: StringName in Didascalie.SUONI:
		var it := String(Didascalie.SUONI[n][0])
		if Lingua.t(it) == it:
			uguali.append(it)
	for d: String in Didascalie.DOVE:
		if Lingua.t(d) == d:
			uguali.append(d)
	Lingua.imposta("it")
	check(uguali.is_empty(), "tutte in inglese %s" % [uguali])

	get_tree().change_scene_to_file("res://tests/scene/prova_vuota.tscn")
	for i in 5:
		await get_tree().process_frame
	var g := GameState.player
	if not is_instance_valid(g):
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		get_tree().current_scene.add_child(g)
		GameState.player = g
	for i in 5:
		await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	var base := cam.global_basis
	var o := cam.global_position
	var giuste := true
	for i in 8:
		var a := i * PI / 4.0
		giuste = giuste and Didascalie.parte_di(g, o + (-base.z * cos(a) + base.x * sin(a)) * 5.0) == i
	check(giuste, "le otto direzioni, in senso orario da davanti")
	var d := Game.get_node(^"Interfaccia/Didascalie") as Didascalie
	Audio.suono_partito.emit(&"lei_urlo", null)
	check(d.scritte().is_empty(), "spente di serie")
	Preferenze.imposta(&"didascalie", 1)
	Audio.suono_partito.emit(&"tuono_lontano", null)
	check(d.scritte().is_empty(), "«solo i pericoli»: il tuono non si scrive")
	Audio.suono_partito.emit(&"lei_urlo", o + base.z * 4.0)
	check(d.scritte() == PackedStringArray(["urlo, dietro"]), "%s" % [d.scritte()])
	Audio.suono_partito.emit(&"lei_urlo", o - base.z * 4.0)
	check(d.scritte() == PackedStringArray(["urlo, davanti"]), "lo stesso suono sposta la riga, non ne aggiunge %s" % [d.scritte()])
	Preferenze.imposta(&"didascalie", 2)
	Audio.suono_partito.emit(&"tuono_lontano", null)
	Audio.suono_partito.emit(&"morso", null)
	check(d.scritte() == PackedStringArray(["urlo, davanti", "un morso"]), "due righe: il pericolo caccia il tuono %s" % [d.scritte()])
	Audio.suono_partito.emit(&"nave_gemito", null)
	check(d.scritte().size() == 2 and not d.scritte().has("la nave geme"), "il tuono non caccia i pericoli")
	var prima := Audio.suona(&"morso")
	check(prima != null, "il segnale parte da Audio.suona")
	await get_tree().create_timer(4.5).timeout
	check(d.scritte().is_empty(), "poi si cancellano")
	Preferenze.imposta(&"didascalie", 0)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
