extends Node
## CI: {"nome": "Mai uno scatto: ogni shader che il codice usa a gioco avviato è nel riscaldamento o nella sua zona"}
## Con più di venti squadre un elenco a mano non basta. Qui si trova da soli quello che il gioco può disegnare:
## 1. si leggono gli script e gli shader, i materiali e le scene che caricano (i percorsi res:// scritti dentro);
## 2. si costruiscono la sala, la Risalita, la torre con le condotte e il tunnel, come nel gioco: quello che c'è già lì
##    lo scalda la zona (dietro il caricamento, o disegnata fuori vista prima di mostrarla);
## 3. quello che resta, e non è nel riscaldamento (RiscaldamentoShader, res://riscaldamento/<squadra>/), alla prima volta
##    ferma il gioco: rosso, con lo script che lo usa.
## I casi ammessi, col motivo: res://tests/squadre/tecnica/scatti_ammessi.txt
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/tecnica/test_mai_uno_scatto.gd

const AMMESSI := "res://tests/squadre/tecnica/scatti_ammessi.txt"
const CARTELLE := ["res://scripts", "res://addons", "res://scenes"]
## Cose che non si disegnano durante la partita (il titolo, lo spot e gli strumenti hanno i loro caricamenti).
const FUORI := ["res://scripts/ui/menu/", "res://scripts/spot/", "res://addons/esportazione/", "res://scenes/spot/", "res://scenes/ui/",
		"res://scenes/test/", "res://scenes/sala_principale.tscn", "res://scripts/game/riscaldamento_shader.gd"]

var _caldi := {}      # chiave dello shader -> dove
var _ammessi := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	for r in FileAccess.get_file_as_string(AMMESSI).split("\n"):
		if r.strip_edges() != "" and not r.begins_with("#"):
			_ammessi[r.get_slice("|", 0).strip_edges()] = r.get_slice("|", 1).strip_edges()
	await _scalda()
	print("shader già caldi: %d" % _caldi.size())
	var usi := _usi_negli_script()
	print("risorse nominate negli script: %d" % usi.size())
	var mancano := 0
	var visti := {}
	var percorsi := usi.keys()
	percorsi.sort()
	for p: String in percorsi:
		var materiali := _materiali_di(p)
		for k: String in materiali:
			if _caldi.has(k) or visti.has(k):
				continue
			visti[k] = true
			if _ammessi.has(p):
				print("  ammesso  %s: %s" % [p, _ammessi[p]])
				continue
			mancano += 1
			printerr("  FALLITO %s (%s) non è nel riscaldamento; lo usa %s. Rimedio: godot --headless --path godot --script res://tests/run.gd -- res://tests/aggiorna_campioni.gd <squadra> %s" % [
					p, k.left(60), usi[p], p])
	for p: String in _ammessi:
		if not usi.has(p):
			print("  (ammesso ma non più usato: %s)" % p)
	print("RISULTATO: %d risorse controllate, %d falliti" % [usi.size(), mancano])
	get_tree().quit(0 if mancano == 0 else 1)


## Quello che è già caldo: il riscaldamento e le zone costruite per intero.
func _scalda() -> void:
	for m in RiscaldamentoShader.materiali():
		_caldi[MaterialiUsati.chiave(m)] = "riscaldamento"
	for p in RiscaldamentoShader.campioni(".tres"):
		_caldi[MaterialiUsati.chiave(load(p) as Material)] = "riscaldamento"
	for p in RiscaldamentoShader.campioni(".tscn"):
		_da_nodo((load(p) as PackedScene).instantiate(), p, true)
	for n in RiscaldamentoShader.effetti_campione():
		_da_nodo(n, "effetti", true)
	for p in ["res://assets/models/medusa/medusa.glb", RiscaldamentoShader.LANCIA]:
		_da_nodo((load(p) as PackedScene).instantiate(), p, true)
	for sh: Shader in [RisveglioSqualo.SHADER_GOCCIA, JumpscareGlitch.SHADER]:
		_caldi["sh:" + sh.resource_path] = "riscaldamento"
	Engine.set_meta(&"risalita_subito", true)
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	await _frames(20)
	var sala := get_tree().current_scene
	_da_nodo(get_tree().root, "sala")
	var ris := sala.get_node(^"Risalita")
	ris.call(&"carica_subito")
	for i in 60 * 60:
		await get_tree().process_frame
		if ris.get(&"fiume") and ris.get(&"infermeria") and ris.get(&"pozze"):
			break
	await _frames(5)
	_da_nodo(ris, "risalita")
	sala.queue_free()
	await _frames(2)
	var torre := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(torre)
	await _frames(5)
	_da_nodo(torre, "torre")
	torre.queue_free()
	var tunnel := SalaSottomarino.new()
	get_tree().root.add_child(tunnel)
	tunnel.costruisci()
	await _frames(5)
	_da_nodo(tunnel, "tunnel")
	tunnel.queue_free()


func _da_nodo(n: Node, dove: String, libera := false) -> void:
	for k in MaterialiUsati.di(n):
		if not _caldi.has(k):
			_caldi[k] = dove
	if libera:
		n.free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## I percorsi di shader, materiali e scene scritti negli script (le righe di commento no): percorso -> "script:riga".
func _usi_negli_script() -> Dictionary:
	var out := {}
	var cerca := RegEx.create_from_string("\"(res://[^\"%]+\\.(?:gdshader|tres|material|tscn|glb))\"")
	for cartella in CARTELLE:
		for f in _script(cartella):
			if FUORI.any(func(x): return f.begins_with(x)):
				continue
			var righe := FileAccess.get_file_as_string(f).split("\n")
			for i in righe.size():
				if righe[i].strip_edges().begins_with("#"):
					continue
				for m in cerca.search_all(righe[i]):
					var p := m.get_string(1)
					if not out.has(p) and ResourceLoader.exists(p) and not FUORI.any(func(x): return p.begins_with(x)):
						out[p] = "%s:%d" % [f.trim_prefix("res://"), i + 1]
	return out


func _script(cartella: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(cartella):
		if f.ends_with(".gd"):
			out.append(cartella + "/" + f)
	for d in DirAccess.get_directories_at(cartella):
		if d != "proposte" and d != "scartati":
			out.append_array(_script(cartella + "/" + d))
	return out


## Gli shader (chiave -> vero) che una risorsa può disegnare. Una scena si guarda da ferma, senza metterla nell'albero.
func _materiali_di(p: String) -> Dictionary:
	var r := load(p)
	if r is Shader:
		if (r as Shader).get_mode() == Shader.MODE_PARTICLES:
			return {}
		return {"sh:" + p: true}
	if r is Material:
		var k := MaterialiUsati.chiave(r)
		return {k: true} if k != "" else {}
	if r is PackedScene:
		var n := (r as PackedScene).instantiate()
		var out := MaterialiUsati.di(n)
		n.free()
		return out
	return {}
