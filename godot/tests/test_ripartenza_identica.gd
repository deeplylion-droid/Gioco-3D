extends Node
## La sala che entra a pezzi ripartendo (CodaSala.anche_ripartenze, 0.8.1) dev'essere la stessa di quella che entrava tutta in un
## fotogramma. Per ogni partenza del menu di prova: «Continua» e una morte, tre volte: intera, intera, a pezzi. Si confrontano i nodi
## (percorso, tipo, visibile, process_mode, posto), lo stato di ogni oggetto persist, il giocatore, le luci. Quello che cambia già fra le
## due intere (animazioni, sorte) non conta.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_ripartenza_identica.gd [id,id]

## Voci che cambiano da sole, col tempo o a sorte, o che la sala a pezzi fa diverse apposta.
const A_PARTE := {
	"SorgenteBava2": "la sala intera ne metteva due per la stessa bava; a pezzi una sola",
	"Serpentone/": "le copie d'ombra: a pezzi si fanno prima che arrivi la torre, come nella partita nuova",
	"FascioRosso": "gira", "RestoRosso": "gira", "LuceLampo": "il temporale", "Gommoni/": "galleggiano",
	"Presenza_agnellino": "il posto fra i peluche si estrae", "paperella_fermacarte": "si sposta da sola quando non la guardi (RitorniSala)",
	"Stanza/Sala/Parete/Lui": "lo stesso posto estratto", "persist Risalita/Deposito/Zona/Stanza/Sala": "lo stesso posto estratto",
	"Scia/@Node3D/@": "le gocce che cadono", "Scia/Gocciolatoio/@": "le gocce che cadono", "GocceNellaPozza/@": "le gocce che cadono", "LuciSala/@Node3D/@": "le gocce che cadono",
	"@AudioStreamPlayer3D": "Stanze sposta il lettore verso il varco più vicino a chi ascolta",
	"Rapide/Giro/": "le copie d'ombra, come per il Serpentone",
	"BambinoDelNo/Cera/Testa": "segue la testa solo quando si vede: la zona lontana è nascosta", "Vetrata/LuceNeon": "aggiornate solo quando la stanza si vede",
	"Player/HUD/": "gli aiuti compaiono dopo qualche secondo fermi", "persist /root/Game/Interfaccia": "li conta", "Monitor/Telecamera/": "«REC» lampeggia",
	"Punto_fiume_teste": "a pezzi è in mezzo ai sei pupazzi; intera si calcolava prima che fossero al loro posto, 2 m più in là",
	"persist /root/Regista": "orologio", "persist /root/Lei": "orologio",
	"persist Interni/PorteMare": "conta i respiri col tempo", "porta_cabina_": "si muovono col respiro della nave",
}
const PARTENZE := "sala_pompe,risalita,rapide,fiume,pozze,camerini,vasca_show,deposito,sala_buio,torre,inseguimento,tunnel,stazione,portello"

var _ok := 0
var _ko := 0


func _ready() -> void:
	if get_script() == preload("res://tests/test_ripartenza_identica.gd") and name != "Solo":
		_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok    " if c else "  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	for id: String in (a[1] if a.size() > 1 else PARTENZE).split(","):
		var foto := []
		for a_pezzi: bool in [false, false, true]:
			var due := []
			for volta in 3:
				_a_nan = false
				due = await _coppia(id, a_pezzi)
				# (il renderer finto ogni tanto fa nascere una mesh vuota, docs/tecnico/crash_renderer_finto.md: le ciambelle del fiume si
				# posano sui loro vertici e finivano a nan. Un nan che torna tre volte è un difetto del gioco, e si vede)
				if not _a_nan:
					break
				print("  (%s: posizioni a nan, si rifà)" % id)
			if due.is_empty():
				break
			foto.append(due)
		if foto.size() < 3:
			check(false, "%s: la partenza c'è" % id)
			continue
		for k in 2:
			var come: String = ["con Continua", "dopo una morte"][k]
			var d := _diversi(foto[0][k], foto[1][k], foto[2][k])
			check(d.is_empty(), "%s, %s: %d voci uguali%s" % [id, come, foto[2][k].size(), "" if d.is_empty() else "; %d diverse" % d.size()])
			for v: String in d.slice(0, 25):
				print("      ", v)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


var _a_nan := false


## Le due foto di una partenza: con «Continua» e dopo una morte (vuoto se la partenza non c'è).
func _coppia(id: String, a_pezzi: bool) -> Array:
	CodaSala.anche_ripartenze = a_pezzi
	seed(7)
	GameState.reset_progress()
	if not MenuProva.parti(get_tree(), id):
		return []
	var due := [await _pronto()]
	GameState.kill_player(&"prova")
	for i in 5:
		await get_tree().process_frame
	var seq: Node = GameState.get(&"_death_sequence")
	if is_instance_valid(seq):
		seq.emit_signal(&"finished", true)
	due.append(await _pronto())
	return due


## Aspetta che si giochi e che sia tutto fermo (caricamenti e costruzioni finiti), poi fotografa.
func _pronto() -> Dictionary:
	var quieto := 0
	for i in 60 * 240:
		await get_tree().process_frame
		var sc := get_tree().current_scene
		var p := GameState.player
		var fermo := sc != null and sc.scene_file_path == GameState.SCENA_SALA and is_instance_valid(p) and not GameState.is_dying and not GameState.is_restoring() \
				and not CodaSala.attiva and not Game.caricamenti_in_corso() and not (sc.has_method(&"lavori_in_corso") and bool(sc.call(&"lavori_in_corso")))
		quieto = quieto + 1 if fermo else 0
		if quieto > 150:
			break
	return _fotografa()


func _nome(n: Node, sala: Node) -> String:
	var pezzi := PackedStringArray()
	for x in String(sala.get_path_to(n)).split("/"):
		pezzi.append("@" + x.split("@")[1] if x.begins_with("@") else ("@" + x.get_slice("_", 1) if x.begins_with("_") else x))
	return "/".join(pezzi)


func _fotografa() -> Dictionary:
	var f := {}
	var sala := get_tree().current_scene
	for n: Node in sala.find_children("*", "", true, false):
		var k := _nome(n, sala)
		# (le luci di un Neon si accendono e si spengono a caso mentre sfarfalla: di loro contano il posto e l'ombra)
		var vis: Variant = "sfarfalla" if n is Light3D and n.get_parent() is Neon else n.get(&"visible")
		var v := "%s vis=%s proc=%d" % [n.get_class(), vis, n.process_mode]
		if n is Node3D:
			_a_nan = _a_nan or not (n as Node3D).global_position.is_finite()
			v += " %s" % (n as Node3D).global_position.snapped(Vector3.ONE * 0.05)
		if n is Light3D:
			# (l'energia no: neon, candele e fari lontani sfarfallano ognuno col suo tempo)
			v += " ombra=%s" % (n as Light3D).shadow_enabled
		if n is CollisionObject3D:
			v += " strato=%d" % (n as CollisionObject3D).collision_layer
		# (i nodi senza nome proprio stanno in una voce sola, in ordine alfabetico: il loro ordine non conta)
		if not f.has(k):
			f[k] = PackedStringArray()
		f[k].append(v)
	for k: String in f:
		f[k].sort()
		f[k] = "; ".join(f[k])
	for n: Node in get_tree().get_nodes_in_group(&"persist"):
		if n.has_method(&"save_state"):
			f["persist " + GameState.persist_key(n)] = JSON.stringify(n.call(&"save_state"))
	for k: String in GameState._parcheggiati:
		f["parcheggiato " + k] = JSON.stringify(GameState._parcheggiati[k])
	var p := GameState.player
	f["giocatore"] = "%s %s %s litri %.1f comandi %s luci %d" % [p.global_position.snapped(Vector3.ONE * 0.05), p.inventory, p.water_pack.equipped, p.water_pack.tank_amount, p.input_enabled, GameState.luci]
	return f


func _diversi(a: Dictionary, b: Dictionary, c: Dictionary) -> Array:
	var d := []
	var chiavi := {}
	for x: Dictionary in [a, b, c]:
		for k: String in x:
			chiavi[k] = true
	for k: String in chiavi:
		if A_PARTE.keys().any(func(x: String) -> bool: return k.contains(x)):
			continue
		if _uguali(a.get(k), b.get(k)) and not _uguali(a.get(k), c.get(k)):
			d.append("%s\n         prima %s\n         ora   %s" % [k, String(str(a.get(k))).left(300), String(str(c.get(k))).left(300)])
	return d


## Uguali a meno di 35 cm: chi galleggia o dondola non è mai nello stesso punto. I nodi senza nome proprio stanno in una voce sola, in
## ordine alfabetico: un gommone più alto di 5 cm cambia l'ordine delle sue forme, quindi ognuna cerca la sua più vicina.
func _uguali(a: Variant, b: Variant) -> bool:
	if a == b:
		return true
	if a == null or b == null:
		return false
	var x := _pezzi(a)
	var y := _pezzi(b)
	if x.size() != y.size():
		return false
	for v: Array in x:
		var meglio := -1
		var quanto := 0.35
		for j in y.size():
			var d := _distanza(v, y[j])
			if d <= quanto:
				meglio = j
				quanto = d
		if meglio < 0:
			return false
		y.remove_at(meglio)
	return true


var _numeri := RegEx.create_from_string("-?\\d+\\.?\\d*")


## Una voce nei suoi nodi: di ognuno il testo senza numeri, e i numeri.
func _pezzi(voce: String) -> Array:
	var out := []
	for v in voce.split("; "):
		var n := PackedFloat64Array()
		for m in _numeri.search_all(v):
			n.append(float(m.get_string()))
		out.append([_numeri.sub(v, "#", true), n])
	return out


func _distanza(a: Array, b: Array) -> float:
	if a[0] != b[0]:
		return INF
	var d := 0.0
	for i in (a[1] as PackedFloat64Array).size():
		d = maxf(d, absf(a[1][i] - b[1][i]))
	return d
