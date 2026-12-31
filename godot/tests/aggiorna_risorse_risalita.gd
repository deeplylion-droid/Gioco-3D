extends Node
## Rifà i due file che servono a caricare le stanze della Risalita (fiume, infermeria e pozze) a gioco avviato senza fermi
## (risalita_gioco.gd):
## - scenes/risalita/risorse_stanze.json: i file che le stanze caricano mentre si costruiscono, che il thread carica prima;
## - scenes/risalita/materiali_campione.tres: un materiale (senza texture) per ogni shader delle stanze che la sala
##   all'avvio non ha; la sala li tiene da subito, così quegli shader non si compilano a gioco avviato.
## Da rilanciare quando le stanze cambiano modelli, texture o materiali (test_risalita_tardi lo segnala).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/aggiorna_risorse_risalita.gd

const ELENCO := "res://scenes/risalita/risorse_stanze.json"
const CAMPIONI := "res://scenes/risalita/materiali_campione.tres"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	await get_tree().process_frame
	var level := get_tree().current_scene
	var ris := level.get_node(^"Risalita")
	# gli shader della sala all'avvio, senza le stanze e senza i campioni di adesso
	ris.set(&"_campioni", [])
	var sala := {}
	RisorseNodi.materiali_per_shader(level, sala)
	ris.call(&"carica_subito")
	# (carica_subito aspetta a fotogrammi il thread, se sta ancora caricando: ea2e02ba)
	for i in 60 * 120:
		if ris.get(&"fiume") != null:
			break
		await get_tree().process_frame
	# (si guarda due volte, appena ci sono e dopo averci camminato: certe cose, come il cerotto dell'orsetto, ci sono solo all'inizio)
	var campioni := {}
	var prendi := func() -> void:
		for k: Array in shader_nuovi(ris, sala):
			if not campioni.has(str(k[0])):
				campioni[str(k[0])] = campione(k[1])
	prendi.call()
	await get_tree().process_frame
	# come test_risalita_tardi: il risveglio e il giocatore dentro, così ci sono anche i file che le stanze prendono
	# appena vive (i suoni in ciclo delle pozze e di lei, il cartello), che un fotogramma dopo non c'erano ancora
	GameState.imposta_luci(GameState.Luci.FLASH)
	await _secondi(1.2)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _secondi(1.0)
	GameState.player.teleport((ris.get_node(^"Fiume/Marker/Ingresso") as Node3D).global_position, 0.0, 0.0)
	await _secondi(1.5)
	var l := elenco(ris)
	# e quelli che c'erano già e ci sono ancora: l'elenco non perde file che le stanze usano solo in certi momenti
	if FileAccess.file_exists(ELENCO):
		var prima: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
		if prima is Array:
			for x in prima:
				if not String(x) in l and ResourceLoader.exists(String(x)):
					l.append(String(x))
			l.sort()
	var f := FileAccess.open(ELENCO, FileAccess.WRITE)
	f.store_string(JSON.stringify(Array(l), "\t") + "\n")
	f.close()
	print("%s: %d file" % [ELENCO, l.size()])
	prendi.call()
	var r := Resource.new()
	r.set_meta(&"materiali", Array(campioni.values(), TYPE_OBJECT, &"Material", null))
	ResourceSaver.save(r, CAMPIONI)
	print("%s: %d materiali" % [CAMPIONI, campioni.size()])
	Game.esci(0)


func _secondi(t: float) -> void:
	for i in int(t * 60.0):
		await get_tree().physics_frame


## I file usati dalle stanze costruite, in ordine (senza le tre scene, che si chiedono a parte).
static func elenco(ris: Node) -> PackedStringArray:
	var percorsi := {}
	for r in [ris.get(&"fiume"), ris.get(&"infermeria"), ris.get(&"pozze")]:
		if r:
			RisorseNodi.raccogli(r, percorsi)
	percorsi.erase(ris.get(&"SCENA_FIUME"))
	percorsi.erase(ris.get(&"SCENA_INFERMERIA"))
	percorsi.erase(ris.get(&"SCENA_POZZE"))
	var l := PackedStringArray(percorsi.keys())
	l.sort()
	return l


## Gli shader delle stanze che non sono fra quelli di [param sala] (chiave -> materiale): [chiave, materiale].
static func shader_nuovi(ris: Node, sala: Dictionary) -> Array:
	var stanze := {}
	for r in [ris.get(&"fiume"), ris.get(&"infermeria"), ris.get(&"pozze")]:
		if r:
			RisorseNodi.materiali_per_shader(r, stanze)
	var out := []
	for k in stanze:
		if not sala.has(k):
			out.append([k, stanze[k]])
	return out


## Una copia del materiale senza texture e senza passi dopo: lo stesso shader, quasi niente memoria.
static func campione(m: Material) -> Material:
	var c := m.duplicate() as Material
	c.next_pass = null
	c.resource_name = "campione"
	if c is ShaderMaterial:
		for u in (c as ShaderMaterial).shader.get_shader_uniform_list():
			if (c as ShaderMaterial).get_shader_parameter(u.name) is Texture:
				(c as ShaderMaterial).set_shader_parameter(u.name, null)
	else:
		for pr in c.get_property_list():
			if pr.type == TYPE_OBJECT and c.get(pr.name) is Texture:
				c.set(pr.name, null)
	return c
