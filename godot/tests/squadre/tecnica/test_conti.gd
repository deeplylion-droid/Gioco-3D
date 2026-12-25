extends Node
## CI: {"nome": "I conti: quanto pesa ogni zona rispetto alla 0.6.1 e ai suoi tetti"}
## Per ogni zona triangoli, disegni, particelle, luci, ombre, luci nel rimbalzo, texture, rimbalzo e shader (Bilancio), accanto alla
## 0.6.1 (docs/tecnico/conti_0601.json). Il tetto di una voce è quello scritto in docs/visione/bilanci/<zona>.json, coi tetti
## decisi e il perché; se non c'è, la 0.6.1 più il MARGINE. Sopra il tetto è rosso, sopra l'80% dello spazio è un avviso.
## Con «scrivi=<file.json>» scrive i conti e basta (così è nato conti_0601.json).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/tecnica/test_conti.gd

const BASE := "../docs/tecnico/conti_0601.json"
const BILANCI := "../docs/visione/bilanci/"
const MARGINE := 1.25
## Sotto questi numeri una voce non sfora: più 25% di tre ombre non vuol dire niente.
const MINIMI := {"triangoli": 100000, "disegni": 100, "particelle": 500, "luci": 4, "ombre": 2, "luci_nel_rimbalzo": 28, "texture_mb": 30,
		"rimbalzo_mb": 10, "shader": 8}

var _conti := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"risalita_subito", true)
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	await _frames(30)
	var sala := get_tree().current_scene
	var ris := sala.get_node(^"Risalita")
	ris.call(&"carica_subito")
	for i in 60 * 60:
		await get_tree().process_frame
		if ris.get(&"fiume") and ris.get(&"infermeria") and ris.get(&"pozze"):
			break
	await _frames(10)
	var interni := sala.get_node(^"Interni")
	var tecnici := sala.get_node(^"Tecnici")
	_conta(&"sala", sala, [interni, tecnici, ris, GameState.player])
	_conta(&"interni", interni)
	_conta(&"tecnici", tecnici)
	for z in [&"fiume", &"infermeria", &"pozze"]:
		_conta(z, ris.get(z))
	# (da lontano il deposito non si disegna: per contarlo si accende)
	(ris.get_node(^"Deposito/Zona") as Node3D).visible = true
	_conta(&"deposito", ris.get_node(^"Deposito"))
	sala.queue_free()
	await _frames(3)
	var torre := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(torre)
	await _frames(10)
	var condotte: Node = torre.get(&"inseguimento")
	_conta(&"torre", torre, [condotte])
	_conta(&"condotte", condotte)
	torre.queue_free()
	await _frames(3)
	var tunnel := SalaSottomarino.new()
	get_tree().root.add_child(tunnel)
	tunnel.costruisci()
	await _frames(10)
	_conta(&"tunnel", tunnel)
	tunnel.queue_free()
	await _frames(3)
	var rapide := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	get_tree().root.add_child(rapide)
	if rapide.tubo == null or rapide.tubo.linea.is_empty():
		await rapide.pronta
	await _frames(10)
	_conta(&"rapide", rapide)
	rapide.queue_free()
	var menu := (load("res://scenes/ui/menu_principale.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	await _frames(10)
	_conta(&"menu", menu)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scrivi="):
			FileAccess.open(a.trim_prefix("scrivi="), FileAccess.WRITE).store_string(JSON.stringify(_conti, "\t") + "\n")
			print("scritto ", a)
			get_tree().quit()
			return
	_confronta()


func _conta(zona: StringName, n: Node, senza: Array[Node] = []) -> void:
	_conti[zona] = Bilancio.misura(n, senza)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _json(percorso: String) -> Dictionary:
	var p := ProjectSettings.globalize_path("res://").path_join(percorso).simplify_path()
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else {}
	return d if d is Dictionary else {}


func _confronta() -> void:
	var base := _json(BASE)
	var rossi := 0
	var avvisi := 0
	print("CONTI zona           " + " ".join(PackedStringArray(Bilancio.VOCI.map(func(v): return v.rpad(20)))))
	for zona: StringName in _conti:
		var ora: Dictionary = _conti[zona]
		var prima: Dictionary = base.get(String(zona), {})
		var decisi: Dictionary = _json(BILANCI + String(zona) + ".json").get("tetti", {})
		print("CONTI %s" % String(zona).rpad(15) + " ".join(PackedStringArray(Bilancio.VOCI.map(func(v): return ("%s (%s)" % [_n(ora[v]), _n(prima.get(v, 0))]).rpad(20)))))
		for v: String in Bilancio.VOCI:
			var tetto := float(decisi[v]) if decisi.has(v) else maxf(float(prima.get(v, 0)) * MARGINE, float(prima.get(v, 0)) + float(MINIMI[v]))
			var valore := float(ora[v])
			if valore > tetto:
				rossi += 1
				printerr("  FALLITO %s: %s %s, tetto %s (0.6.1: %s). Si toglie qualcosa, o il tetto si decide in docs/visione/bilanci/%s.json" % [
						zona, v, _n(valore), _n(tetto), _n(prima.get(v, 0)), zona])
			elif decisi.has(v) and valore > tetto * 0.8:
				avvisi += 1
				print("  AVVISO %s: %s %s, oltre l'80%% del tetto %s" % [zona, v, _n(valore), _n(tetto)])
	print("RISULTATO: %d zone, %d avvisi, %d falliti" % [_conti.size(), avvisi, rossi])
	get_tree().quit(0 if rossi == 0 else 1)


func _n(x: Variant) -> String:
	var f := float(x)
	return "%.2fM" % (f / 1e6) if f >= 1e6 else ("%.0fk" % (f / 1000.0) if f >= 10000.0 else ("%d" % int(f) if f == floorf(f) else "%.1f" % f))
