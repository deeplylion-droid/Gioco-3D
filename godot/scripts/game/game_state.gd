extends Node
## Autoload "GameState": checkpoint, salvataggio, collezionabili e morte del giocatore.
##
## Checkpoint: aree invisibili (Checkpoint) lungo il percorso. Entrandoci si salva
## un'istantanea: punto di ripartenza, inventario, acqua nello zaino, collezionabili e lo stato
## degli oggetti del gruppo "persist" (vasche, pulsanti, porte, oggetti raccolti...).
## Un oggetto "persist" implementa save_state() -> Dictionary e load_state(data).
## Gli oggetti raccolti (Pickup) vengono segnati con mark_removed() e non ricompaiono.
##
## Morte: GameState.kill_player(&"causa") da qualsiasi script (nemici, zone mortali, IA...).
## Parte la sequenza di morte (saltabile tenendo premuto Spazio, E o Invio), poi il livello
## viene ricaricato e si riparte dall'ultimo checkpoint.

signal checkpoint_reached(checkpoint_id: String)
signal player_died(cause: StringName)
signal player_respawned
signal collectible_collected(collection: StringName, entry: StringName, count: int, total: int)
## Le luci dell'acquapark sono cambiate (vedi [member luci]).
signal luci_cambiate(fase: Luci)

## Le luci di tutto l'acquapark (tappa 6, il risveglio): prima del risveglio; il flash, un
## secondo con tutte le luci accese quando ripartono le pompe; il blackout, con le sole luci
## rosse d'emergenza. È il punto unico a cui si agganciano le luci (LookSala, LookTecnici,
## LookInterni dell'addon grafica, LuciRisveglio): leggono [member luci] e ascoltano
## [signal luci_cambiate]. Si salva con i checkpoint.
enum Luci { PRIMA_DEL_RISVEGLIO, FLASH, BLACKOUT }

const SAVE_PATH := "user://salvataggio.json"
## 2 (build di stupore): gli ordini dei checkpoint sono per 10 (Checkpoint.PASSO). I salvataggi della versione 1 si
## convertono da soli leggendoli ([method converti]).
const SAVE_VERSION := 2
## Gli ordini che nella versione 1 erano uguali a quelli di un altro checkpoint (la fine della chiave -> l'ordine nuovo).
const ORDINI_CAMBIATI := {"StanzaPozze/Checkpoint/CheckpointIngresso": 145, "StanzaPozze/Checkpoint/CheckpointRisolto": 148}
## La sala (si apre passando dalla schermata di caricamento) e la schermata di caricamento.
const SCENA_SALA := "res://scenes/sala_principale.tscn"
const SCENA_CARICAMENTO := "res://scenes/ui/caricamento.tscn"
const DEATH_SEQUENCE_SCENE := "res://scenes/ui/death_sequence.tscn"
## L'ordine dell'istantanea "inizio" di un livello nuovo: sotto tutti i checkpoint, anche quelli degli interni (da -100 a
## -50, prima della sala). Era -1, e dal 15 ottobre i checkpoint degli interni non contavano (collaudo di Continua).
const ORDINE_INIZIO := -1000
## Secondi massimi che la ripartenza aspetta i caricamenti nel thread (se un caricamento non finisce mai).
const ATTESA_RIPARTENZA := 60.0

## Scrive l'ultimo checkpoint su disco (per un futuro "Continua" nel menu).
@export var save_to_disk := true
## I collezionabili restano anche se si muore prima del checkpoint successivo.
@export var keep_collectibles_on_death := true

## Il giocatore del livello attuale.
var player: Player = null
var is_dying := false
## Ultima istantanea salvata (vuota = nessuna).
var snapshot: Dictionary = {}
## Causa dell'ultima morte.
var last_death_cause: StringName = &""
## Le luci dell'acquapark adesso (vedi [enum Luci]).
var luci: Luci = Luci.PRIMA_DEL_RISVEGLIO
## I contatori della partita per il riepilogo di fine capitolo (build 0.5.0): i secondi di gioco vero (non il titolo,
## la pausa, i caricamenti: si contano solo col giocatore nel livello e l'albero non in pausa) e le morti. Restano dopo
## una morte, si salvano nel salvataggio, Continua li ritrova ([method prepara_ripresa]); la partita nuova li azzera.
var tempo_gioco := 0.0
var morti_totali := 0
## Vero dalla fine del capitolo: il tempo non conta più (il riepilogo mostra quello della fine).
var tempo_fermo := false

var _removed: Dictionary = {}       # chiave persist -> true
# Lo stato degli oggetti "persist" delle parti del livello scaricate per la memoria (le stanze della
# Risalita lontane): chiave persist -> save_state(). Entra nelle istantanee e torna agli oggetti quando la
# parte si ricarica ([method parcheggia], [method ripristina]).
var _parcheggiati: Dictionary = {}
# Le parti che si stanno costruendo (a pezzi, a gioco avviato): i loro oggetti non hanno ancora lo stato giusto e
# non entrano nelle istantanee finché [method ripristina] non glielo rende.
var _in_costruzione: Array[Node] = []
var _collected: Dictionary = {}     # collezione -> { voce: true }
var _registry: Dictionary = {}      # collezione -> { voce: true }, tutte quelle viste
var _restore_pending := false
## Si sta continuando una partita dal disco: {"notti": passate da quando si è chiusa, "dorme": c'è la foto di chi dorme}.
## Vuoto nelle altre ripartenze. Lo azzera chi ti sveglia (Interfaccia).
var riprende := {}
var _death_sequence: Node = null
## Le morti di fila dall'ultimo checkpoint ([member _morti_dove]: scena e checkpoint). Dalla seconda la scena della
## presa dura 1 s (ripartenze, parte B: scelta C = A+B dell'utente, GDD "Dopo la 0.3.20").
var morti_al_checkpoint := 0
var _morti_dove := ""
var _ripartenza_in_corso := false
## Secondi che l'ultima ripartenza ha aspettato i caricamenti nel thread (Game.aspetta_caricamenti).
var attesa_ripartenza := 0.0
## La ripartenza ricarica il livello in due tempi (Game.cambia_scena_in_due_tempi); falso solo per misurare la differenza.
var ricarica_in_due_tempi := true
## Il PackedScene del livello, tenuto per la ricarica in due tempi.
var _pacchetto_livello: PackedScene
## Le zone caricate nel thread durante il gioco (la torre e i file dell'inseguimento), tenute fra una ripartenza e
## l'altra: percorso -> risorsa. Così la sala nuova le trova in cache e non le ricarica nel thread mentre si costruisce
## (in 2 ripartenze su 15 il renderer finto dava "Initializing already initialized RID" in acquario_vetro.gd e
## "Parameter t is null" in water_particles.gd, collaudo del 28 ottobre). Non costano memoria in più: dopo la tappa 8 la
## sala le ricarica comunque subito. Si lasciano col ritorno al titolo o con un altro livello.
var _tenute := {}


## Tiene [param risorsa] (caricata da [param percorso]) fra le ripartenze (vedi [member _tenute]).
func tieni(percorso: String, risorsa: Resource) -> void:
	if risorsa:
		_tenute[percorso] = risorsa


## Lascia andare le risorse tenute per [param percorsi] (la torre e l'inseguimento, entrando nel tunnel).
func lascia(percorsi: Array) -> void:
	for p in percorsi:
		_tenute.erase(String(p))


## La risorsa tenuta per [param percorso], o null.
func tenuta(percorso: String) -> Resource:
	return _tenute.get(percorso)


# --- Livello e giocatore ------------------------------------------------------------------

## Chiamato dal giocatore quando entra in scena.
func register_player(p: Player) -> void:
	player = p
	# (alla fine del fotogramma o, se la sala entra a pezzi, quando è entrata tutta: qui si fotografa lo stato «inizio»)
	CodaSala.dopo(self, _on_level_ready)


func _on_level_ready() -> void:
	if player == null or not is_instance_valid(player):
		return
	var scene := _scene_path()
	# (il PackedScene del livello resta qui per la ricarica in due tempi, se è ancora in cache: niente da rileggere; quello
	# di un altro livello si lascia andare)
	if _pacchetto_livello and _pacchetto_livello.resource_path != scene:
		_pacchetto_livello = null
		_tenute.clear()
	if _pacchetto_livello == null and scene != "" and ResourceLoader.has_cached(scene):
		_pacchetto_livello = load(scene) as PackedScene
	if _restore_pending and snapshot.get("scene", "") == scene:
		_restore_pending = false
		_apply_snapshot(snapshot)
		is_dying = false
		player_respawned.emit()
		if is_instance_valid(_death_sequence) and _death_sequence.has_method(&"fade_in"):
			# (se la sala è entrata a pezzi si schiarisce dopo l'ultimo, il tunnel compreso)
			if CodaSala.attiva:
				CodaSala.dopo(_death_sequence, _death_sequence.fade_in)
			else:
				_death_sequence.call(&"fade_in")
	elif snapshot.get("scene", "") != scene:
		# Livello nuovo: il primo checkpoint è il punto di partenza.
		_removed.clear()
		_parcheggiati.clear()
		imposta_luci(Luci.PRIMA_DEL_RISVEGLIO)
		capture_snapshot("inizio", ORDINE_INIZIO, player.global_transform)


## Cambia le luci dell'acquapark (vedi [enum Luci]) e lo dice a chi ascolta.
func imposta_luci(fase: Luci) -> void:
	if fase == luci:
		return
	luci = fase
	luci_cambiate.emit(fase)


## Vero mentre il livello si sta caricando per ripartire da un checkpoint o da un salvataggio.
func is_restoring() -> bool:
	return _restore_pending


func _scene_path() -> String:
	var s := get_tree().current_scene
	return s.scene_file_path if s else ""


## Chiave stabile di un nodo "persist": il percorso dentro la scena del livello.
func persist_key(node: Node) -> String:
	var scene := get_tree().current_scene
	if scene and (scene == node or scene.is_ancestor_of(node)):
		return String(scene.get_path_to(node))
	return String(node.get_path())


## Un oggetto tolto dal livello (per esempio raccolto) non ricompare dopo un checkpoint.
func mark_removed(node: Node) -> void:
	_removed[persist_key(node)] = true


func is_removed(node: Node) -> bool:
	return _removed.has(persist_key(node))


# --- Checkpoint ----------------------------------------------------------------------------

## Chiamato da un'area Checkpoint quando il giocatore ci entra.
func reach_checkpoint(cp: Checkpoint) -> void:
	if is_dying or player == null or not is_instance_valid(player):
		return
	var key := persist_key(cp)
	if snapshot.get("checkpoint", "") == key and snapshot.get("scene", "") == _scene_path():
		return
	if cp.order < int(snapshot.get("order", ORDINE_INIZIO)) and snapshot.get("scene", "") == _scene_path():
		return
	capture_snapshot(key, cp.order, cp.get_spawn_transform())
	checkpoint_reached.emit(key)


## Salva lo stato attuale. [param spawn] è dove (e verso dove) riparte il giocatore.
func capture_snapshot(checkpoint_id: String, order: int, spawn: Transform3D) -> void:
	var objects := _parcheggiati.duplicate()
	_in_costruzione.assign(_in_costruzione.filter(func(r): return is_instance_valid(r) and r.is_inside_tree()))
	for n in get_tree().get_nodes_in_group(&"persist"):
		if n.has_method("save_state") and not n.is_queued_for_deletion() \
				and not _in_costruzione.any(func(r): return r == n or r.is_ancestor_of(n)):
			objects[persist_key(n)] = n.save_state()
	var f := -spawn.basis.z
	var inventory := {}
	for k in player.inventory:
		inventory[String(k)] = player.inventory[k]
	snapshot = {
		"version": SAVE_VERSION,
		"scene": _scene_path(),
		"checkpoint": checkpoint_id,
		"order": order,
		"player": {
			"position": [spawn.origin.x, spawn.origin.y, spawn.origin.z],
			"yaw": atan2(-f.x, -f.z),
			"inventory": inventory,
			"water": player.water_pack.tank_amount if player.water_pack else 0.0,
			"water_mix": player.water_pack.water_mix.duplicate() if player.water_pack else {},
		},
		"objects": objects,
		"removed": _removed.keys(),
		"collectibles": _collected_to_lists(),
		# Il flash dura un secondo: chi riparte da lì lo ritrova già finito.
		"luci": int(Luci.BLACKOUT if luci == Luci.FLASH else luci),
		"time": Time.get_unix_time_from_system(),
		"tempo_gioco": tempo_gioco,
		"morti_totali": morti_totali,
	}
	# su disco solo dal primo checkpoint vero: l'istantanea "inizio" di un livello nuovo (una nuova partita, anche solo
	# per guardare lo spot) resta in memoria e non cancella il salvataggio di prima
	if save_to_disk and checkpoint_id != "inizio":
		_write_disk()


func _apply_snapshot(s: Dictionary) -> void:
	imposta_luci(clampi(int(s.get("luci", 0)), 0, Luci.BLACKOUT) as Luci)
	_removed.clear()
	for k in s.get("removed", []):
		_removed[String(k)] = true
	var objects: Dictionary = s.get("objects", {})
	# quelli che non ci sono (una parte scaricata) li riprende la parte quando si ricarica
	_parcheggiati = objects.duplicate()
	for n in get_tree().get_nodes_in_group(&"persist"):
		var key := persist_key(n)
		_parcheggiati.erase(key)
		if _removed.has(key):
			n.queue_free()
		elif objects.has(key) and n.has_method("load_state"):
			n.load_state(objects[key])
	var ps: Dictionary = s.get("player", {})
	if player and not ps.is_empty():
		var p: Array = ps.get("position", [0, 0, 0])
		player.teleport(Vector3(p[0], p[1], p[2]), float(ps.get("yaw", 0.0)), 0.0)
		player.inventory.clear()
		var inv: Dictionary = ps.get("inventory", {})
		for k in inv:
			player.inventory[StringName(k)] = int(inv[k])
		if player.water_pack:
			var pack := player.water_pack
			pack.set_equipped(pack.start_equipped or player.has_item(&"zaino_pompa"), false)
			pack.set_tank_amount(float(ps.get("water", pack.tank_amount)))
			pack.set_water_mix(ps.get("water_mix", {}))
		player.input_enabled = true


## Una parte del livello sta per essere scaricata (per la memoria): lo stato dei suoi oggetti "persist" resta
## qui, entra nelle istantanee e torna agli oggetti con [method ripristina] quando la parte si ricarica.
func parcheggia(radice: Node) -> void:
	for n in get_tree().get_nodes_in_group(&"persist"):
		if (n == radice or radice.is_ancestor_of(n)) and n.has_method("save_state") and not n.is_queued_for_deletion():
			_parcheggiati[persist_key(n)] = n.save_state()


## Una parte del livello che entra nella scena e si costruisce a pezzi: fino a [method ripristina] i suoi oggetti
## non entrano nelle istantanee (resta lo stato parcheggiato).
func in_costruzione(radice: Node) -> void:
	if not radice in _in_costruzione:
		_in_costruzione.append(radice)


## Una parte del livello caricata di nuovo (o per la prima volta dopo una ripartenza): i suoi oggetti
## "persist" riprendono lo stato parcheggiato o quello dell'istantanea, e quelli tolti non ricompaiono.
func ripristina(radice: Node) -> void:
	_in_costruzione.erase(radice)
	if not is_instance_valid(radice) or not radice.is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(&"persist"):
		if n != radice and not radice.is_ancestor_of(n):
			continue
		var key := persist_key(n)
		if _removed.has(key):
			n.queue_free()
		elif _parcheggiati.has(key) and n.has_method("load_state"):
			n.load_state(_parcheggiati[key])
		_parcheggiati.erase(key)


# --- Morte e ripartenza --------------------------------------------------------------------

## Uccide il giocatore: si può chiamare da qualsiasi script. [param cause] serve per scegliere
## in futuro la scena di morte giusta (per esempio &"medusa", &"caduta").
func kill_player(cause: StringName = &"generico") -> void:
	if is_dying or player == null or not is_instance_valid(player):
		return
	is_dying = true
	last_death_cause = cause
	morti_totali += 1
	salva_contatori()
	player.input_enabled = false
	var dove := "%s|%s" % [snapshot.get("scene", _scene_path()), snapshot.get("checkpoint", "")]
	morti_al_checkpoint = morti_al_checkpoint + 1 if dove == _morti_dove else 1
	_morti_dove = dove
	player_died.emit(cause)
	var seq: Node = load(DEATH_SEQUENCE_SCENE).instantiate()
	seq.set(&"cause", cause)
	seq.set(&"breve", morti_al_checkpoint >= 2)
	add_child(seq)
	_death_sequence = seq
	seq.connect(&"finished", _on_death_sequence_finished, CONNECT_ONE_SHOT)


func _on_death_sequence_finished(_skipped: bool) -> void:
	respawn()


## Ricarica il livello e riparte dall'ultimo checkpoint. Non mentre si esce dal gioco (Game.esci): la sala
## ricaricata richiederebbe di nuovo la torre nel thread, e l'uscita la troverebbe a metà.
## Prima, a schermo nero, la sala si ferma (non comincia altro) e si aspetta che i caricamenti nel thread e i suoi lavori
## a metà siano finiti, più due fotogrammi disegnati (Game.aspetta_caricamenti; crash della v0.3.14 dopo il primo spavento).
func respawn() -> void:
	if Game.uscendo or _ripartenza_in_corso:
		return
	_ripartenza_in_corso = true
	# (il giocatore della sala vecchia non vale più già adesso, come prima dell'attesa: chi aspetta il livello nuovo
	# aspetta il giocatore nuovo)
	player = null
	var sala := get_tree().current_scene
	attesa_ripartenza = await Game.aspetta_caricamenti(sala, ATTESA_RIPARTENZA)
	_ripartenza_in_corso = false
	if attesa_ripartenza > 0.05:
		print("Ripartenza: aspettati i caricamenti nel thread per %.1f s" % attesa_ripartenza)
	# (intanto si è usciti dal gioco o si è tornati al titolo: non si riparte)
	if Game.uscendo or Game.tornando_al_titolo or not is_instance_valid(sala) or get_tree().current_scene != sala:
		return
	if not keep_collectibles_on_death:
		_collected = _lists_to_collected(snapshot.get("collectibles", {}))
	# Gli oggetti raccolti dopo il checkpoint tornano al loro posto.
	_removed.clear()
	for k in snapshot.get("removed", []):
		_removed[String(k)] = true
	var scene: String = sala.scene_file_path
	if snapshot.is_empty():
		is_dying = false
	else:
		_restore_pending = true
		scene = snapshot.get("scene", "")
	if not ricarica_in_due_tempi:
		if sala.scene_file_path == scene:
			get_tree().reload_current_scene()
		else:
			get_tree().change_scene_to_file(scene)
		return
	await _cambia_in_due_tempi(scene)


## La ricarica in due tempi (Game.cambia_scena_in_due_tempi), dal PackedScene del livello tenuto qui: le risorse restano
## in cache e la ripartenza non si allunga.
func _cambia_in_due_tempi(scene: String) -> void:
	if _pacchetto_livello == null or _pacchetto_livello.resource_path != scene:
		_pacchetto_livello = load(scene) as PackedScene
	if _pacchetto_livello == null:
		get_tree().change_scene_to_file(scene)
		return
	await Game.cambia_scena_in_due_tempi(_pacchetto_livello)


# --- Collezionabili (per esempio le Polaroid) ----------------------------------------------

## Ogni collezionabile si registra quando entra in scena: così si conosce il totale.
func register_collectible(collection: StringName, entry: StringName) -> void:
	if not _registry.has(collection):
		_registry[collection] = {}
	_registry[collection][entry] = true


func has_collectible(collection: StringName, entry: StringName) -> bool:
	return _collected.has(collection) and _collected[collection].has(entry)


func collect(collection: StringName, entry: StringName) -> void:
	if has_collectible(collection, entry):
		return
	register_collectible(collection, entry)
	if not _collected.has(collection):
		_collected[collection] = {}
	_collected[collection][entry] = true
	if keep_collectibles_on_death and not snapshot.is_empty():
		snapshot["collectibles"] = _collected_to_lists()
		if save_to_disk and String(snapshot.get("checkpoint", "")) != "inizio":
			_write_disk()
	collectible_collected.emit(collection, entry, get_collected_count(collection), get_total(collection))


func get_collected_count(collection: StringName) -> int:
	return _collected[collection].size() if _collected.has(collection) else 0


## Totale conosciuto della collezione (quelle registrate nei livelli visti finora).
func get_total(collection: StringName) -> int:
	return _registry[collection].size() if _registry.has(collection) else 0


func _collected_to_lists() -> Dictionary:
	var out := {}
	for c in _collected:
		out[String(c)] = (_collected[c] as Dictionary).keys().map(func(e): return String(e))
	return out


func _lists_to_collected(data: Dictionary) -> Dictionary:
	var out := {}
	for c in data:
		var d := {}
		for e in data[c]:
			d[StringName(e)] = true
		out[StringName(c)] = d
	return out


# --- Contatori della partita (riepilogo di fine capitolo) ------------------------------------

func _process(delta: float) -> void:
	# (l'autoload si ferma con la pausa; nel titolo e nei caricamenti il giocatore non c'è)
	if tempo_fermo or player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	if get_tree().paused or _restore_pending:
		return
	tempo_gioco += delta


## Il tempo di gioco come lo legge il giocatore: «12:05», o «1:02:05» sopra l'ora.
static func tempo_leggibile(secondi: float) -> String:
	var s := int(secondi)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


## Scrive i contatori nell'ultima istantanea e, se c'è un salvataggio vero, su disco: alla morte, tornando al titolo e
## uscendo dal gioco (così Continua li ritrova anche senza un checkpoint dopo).
func salva_contatori() -> void:
	if snapshot.is_empty():
		return
	snapshot["tempo_gioco"] = tempo_gioco
	snapshot["morti_totali"] = morti_totali
	snapshot["visto"] = Time.get_unix_time_from_system()     # (le notti in cui non giochi: Assenza)
	if save_to_disk and String(snapshot.get("checkpoint", "")) not in ["", "inizio"] and not snapshot.has("partenza_prova"):
		_write_disk()


# --- Disco ---------------------------------------------------------------------------------

## La copia di riserva: il salvataggio del checkpoint prima. Se quello buono si rompe (disco pieno, corrente che salta) si
## riprende da lì, e il gioco lo dice («Ho ripreso da un po' prima»).
const RISERVA := SAVE_PATH + ".prima"
var _scritto := ""


func _write_disk() -> void:
	var adesso := String(snapshot.get("checkpoint", ""))
	if adesso != _scritto:
		_scritto = adesso
		var vecchio := _leggi_salvataggio(SAVE_PATH)
		if not vecchio.is_empty() and String(vecchio["checkpoint"]) != adesso:
			DirAccess.copy_absolute(SAVE_PATH, RISERVA)
	# prima su un file a parte, poi lo si rinomina: un crash a metà scrittura non lascia un salvataggio rotto
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Salvataggio non riuscito: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(snapshot, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(tmp, SAVE_PATH)
	if err != OK:
		push_warning("Salvataggio non riuscito: %s" % error_string(err))


## Vero se su disco c'è un salvataggio da cui si può ripartire (vedi [method salvataggio]).
func has_save() -> bool:
	return not salvataggio().is_empty()


## Il salvataggio su disco, se è valido: della versione giusta, con la scena che esiste, un checkpoint e il posto del
## giocatore. Altrimenti un dizionario vuoto. Se manca o è guasto ma c'è il file temporaneo, completo e valido, vale
## quello e diventa il salvataggio: su Windows DirAccess.rename prima cancella il file di destinazione e poi rinomina, e
## un crash fra le due cose lascia solo il temporaneo (collaudo di Continua di ambienti-1).
func salvataggio() -> Dictionary:
	var data := _leggi_salvataggio(SAVE_PATH)
	if data.is_empty():
		var tmp := SAVE_PATH + ".tmp"
		data = _leggi_salvataggio(tmp)
		if not data.is_empty():
			var err := DirAccess.rename_absolute(tmp, SAVE_PATH)
			if err != OK:
				push_warning("Salvataggio ripreso dal file temporaneo, ma non rinominato: %s" % error_string(err))
	# (la riserva vale solo se il salvataggio c'è ma non si legge: senza file, non c'è una partita)
	if data.is_empty() and FileAccess.file_exists(SAVE_PATH):
		data = _leggi_salvataggio(RISERVA)
		if not data.is_empty():
			data["di_riserva"] = true
	return data


func _leggi_salvataggio(percorso: String) -> Dictionary:
	if not FileAccess.file_exists(percorso):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	data = converti(data)
	if int(data.get("version", 0)) != SAVE_VERSION:
		return {}
	var scena := String(data.get("scene", ""))
	if scena == "" or not ResourceLoader.exists(scena) or String(data.get("checkpoint", "")) == "":
		return {}
	var pl = data.get("player", {})
	if typeof(pl) != TYPE_DICTIONARY or not (pl as Dictionary).has("position"):
		return {}
	return data


## Un'istantanea di una versione vecchia portata a [constant SAVE_VERSION] (una copia: l'originale non cambia). Quelle già
## a posto, più nuove o senza versione tornano com'erano. Dalla 1 (0.6.1 e prima): gli ordini dei checkpoint per 10.
static func converti(data: Dictionary) -> Dictionary:
	data = _senza_acqua_viva(data)
	if int(data.get("version", 0)) != 1:
		return data
	var d := data.duplicate()
	d["version"] = 2
	var ordine := int(d.get("order", ORDINE_INIZIO))
	d["order"] = ordine if ordine <= ORDINE_INIZIO else ordine * Checkpoint.PASSO
	for fine in ORDINI_CAMBIATI:
		if String(d.get("checkpoint", "")).ends_with(fine):
			d["order"] = ORDINI_CAMBIATI[fine]
	return d


## L'acqua di lei, che dalla 0.7 alla 0.8.2 faceva luce nella tanica (il pigmento «lei»), adesso è acqua chiara.
static func _senza_acqua_viva(data: Dictionary) -> Dictionary:
	var miscugli := func(d: Dictionary) -> Array:
		var m := [(d.get("player", {}) as Dictionary).get("water_mix", {})]
		for o: Variant in (d.get("objects", {}) as Dictionary).values():
			if o is Dictionary and (o as Dictionary).get("mix") is Dictionary:
				m.append(o["mix"])
		return m
	if not (miscugli.call(data) as Array).any(func(m: Dictionary) -> bool: return m.has("lei")):
		return data
	var d := data.duplicate(true)
	for m: Dictionary in miscugli.call(d):
		m.erase("lei")
	return d


## Continua dal salvataggio su disco (la voce Continua del titolo): si riparte dall'ultimo checkpoint salvato, con lo
## stato, lo zaino, le Polaroid e le luci di quel momento; la sala passa dalla schermata di caricamento, come le
## partenze del menu di prova. Falso se non c'è un salvataggio valido.
## Le notti e la foto valgono per il prossimo risveglio ([member riprende], lo legge Interfaccia).
func continue_from_disk() -> bool:
	var data := salvataggio()
	if data.is_empty():
		return false
	var di_riserva := data.has("di_riserva")
	data.erase("di_riserva")
	prepara_ripresa(data)
	riprende = {"di_riserva": di_riserva, "notti": Assenza.di(data), "dorme": bool(data.get("foto_dorme", false))}
	if String(data["scene"]) == SCENA_SALA:
		get_tree().change_scene_to_file(SCENA_CARICAMENTO)
	else:
		riprende = {}
		get_tree().change_scene_to_file(String(data["scene"]))
		# (caricato qui e non nominato: questo è un autoload, e il velo si porta dietro mezzo gioco)
		load("res://scripts/ui/menu/dissolvenza.gd").apri_dopo_il_cambio(get_tree())
	return true


## Prepara la ripresa da un'istantanea [param data] (un salvataggio, o una partenza del menu di prova): come dopo una
## morte, al prossimo livello che si apre con la sua scena si riparte dal suo checkpoint, con lo stato, l'inventario,
## le luci e i collezionabili dell'istantanea. Chi la chiama poi apre la scena (direttamente o col caricamento).
func prepara_ripresa(data: Dictionary) -> void:
	reset_progress()
	data = converti(data)
	# (i contatori della partita: azzerati da reset_progress e poi ripresi dall'istantanea, se li ha)
	tempo_gioco = float(data.get("tempo_gioco", 0.0))
	morti_totali = int(data.get("morti_totali", 0))
	snapshot = data
	_collected = _lists_to_collected(snapshot.get("collectibles", {}))
	_removed.clear()
	for k in snapshot.get("removed", []):
		_removed[String(k)] = true
	_restore_pending = true


## Azzera i progressi in memoria (nuova partita). Il file su disco viene sovrascritto
## al primo checkpoint.
func reset_progress() -> void:
	snapshot = {}
	_pacchetto_livello = null
	_tenute.clear()
	# (senza nominare FormeTunnel: vedi forme_tenute.gd)
	preload("res://scripts/environment/forme_tenute.gd").lascia()
	preload("res://scripts/game/stato_tunnel.gd").azzera()
	# (le uscite dimostrative di lei: una volta per partita, di nuovo con la partita nuova; vedi stato_lei.gd)
	preload("res://scripts/game/stato_lei.gd").azzera()
	# (quello che la storia fa una volta per partita, build 0.5.0: l'agnellino nelle pozze; vedi stato_storia.gd)
	preload("res://scripts/game/stato_storia.gd").azzera()
	# (il seme e la memoria del Regista: autoload dopo questo, si cerca per nome)
	var regista := get_node_or_null(^"/root/Regista")
	if regista:
		regista.call(&"azzera")
	# (quello che l'interfaccia ricorda in una partita: i gesti imparati, «Rimani»)
	var interfaccia := get_node_or_null(^"/root/Game/Interfaccia")
	if interfaccia:
		interfaccia.call(&"azzera")
	# (la mente di lei: autoload dopo questo)
	var lei := get_node_or_null(^"/root/Lei")
	if lei:
		lei.call(&"azzera")
	_removed.clear()
	_parcheggiati.clear()
	_collected.clear()
	_restore_pending = false
	riprende = {}
	is_dying = false
	morti_al_checkpoint = 0
	_morti_dove = ""
	tempo_gioco = 0.0
	morti_totali = 0
	tempo_fermo = false
	imposta_luci(Luci.PRIMA_DEL_RISVEGLIO)
