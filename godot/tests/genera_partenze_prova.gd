extends Node
## Scrive le partenze del menu di prova nascosto (MenuProva, F9 nel titolo) in res://assets/prova/<id>.json: per ogni
## partenza apre la sala, porta il mondo come se il giocatore avesse fatto tutto quello che viene prima (gli oggetti
## "persist" fatti, aperti o risolti; gli oggetti raccolti tolti; lo zaino e le Polaroid fino a lì; le luci del
## blackout), poi mette il giocatore dentro l'area del checkpoint della partenza: l'istantanea la salva il gioco, come
## quando ci si arriva giocando, e si scrive com'è.
## Da rilanciare quando cambia lo stato di un oggetto persist, o un checkpoint, di quelle parti.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/genera_partenze_prova.gd [id,id]

const SCENA := "res://scenes/sala_principale.tscn"
const CARTELLA := "res://assets/prova/"

## Gli oggetti persist fatti, per parte del capitolo: chiave (o inizio della chiave) -> stato. In ordine: ogni
## partenza ha fatto le parti fino alla sua.
const FATTI := {
	"interni": {
		"SogliaApertura": {"fatta": true},
		"Interni": {"armadietto": true, "docce": true, "tornello": true},
		"Interni/DocceNote": {"fatto": true},
		"Interni/CorridoioVivo": {"fatte": 1},
		"Interni/Meccanismi/PulsanteTornello": {"powered": true},
		"Interni/Meccanismi/Saracinesca": {"latched": true, "open": 1.0},
	},
	"piscina": {
		"Gioco/SogliaSala": {"fatta": true},
		"Piscina/Pozza": {"fill": 0.0, "mix": {}},
		"Piscina/PulsantePortello": {"powered": true},
		"Piscina/SvuotaPiscina": {"attivo": true},
		"Piscina/Portello": {"open": true},
		"Piscina/EnigmaGiocattoli": {"risolto": true},
	},
	# i tecnici prima delle pompe (dal pozzo al checkpoint della sala pompe): niente di persist, solo la P06
	"tecnici": {},
	# la sala pompe: pompe, leva, risveglio (la lezione della 0.4.0 compresa), e quello che viene col blackout
	"pompe": {
		"Tecnici/AgnellinoScala": {"fatto": true},
		"Tecnici/Logica/SalaPompe/Pompa1": {"stato": 99},
		"Tecnici/Logica/SalaPompe/Pompa2": {"stato": 99},
		"Tecnici/Logica/SalaPompe/Pompa3": {"stato": 99},
		"Tecnici/Logica/SalaPompe/Leva": {"abbassata": true},
		"Tecnici/Logica/SalaPompe/Paratia1": {"aperta": true, "chiusa": false},
		"Tecnici/Logica/SalaPompe/Paratia2": {"aperta": true, "chiusa": false},
		"Tecnici/Logica/SalaPompe/Maniglione": {"aperta": true, "bloccata": false},
		"Tecnici/Logica/SalaPompe/Risveglio": {"avviate": 3, "finito": true},
		"Gioco/PortaSalaPompeInterni": {"aperta": true, "bloccata": false},
	},
	"risalita": {
		# (0.8.0) le rapide finite: le due porte restano chiuse alle spalle
		"60_rapide_innesto/PortaRapide/Porta": {"aperta": false, "bloccata": true},
		"60_rapide_innesto/PortaUscita/Porta": {"aperta": false, "bloccata": true},
		"Risalita/Fiume/FiumeLento": {"arrivato": true},
		"Risalita/Infermeria/Negatoscopio": {"con_radiografia": true},
		"Risalita/Infermeria/Interruttore": {"powered": true},
		"Risalita/Infermeria/Cassetto14": {"aperto": true},
		"Risalita/Infermeria/Cassaforte": {"aperta": true},
	},
	"pozze": {
		# la stanza delle pozze colorate risolta: tolti i tre colori del cartello, la porta stagna aperta (EnigmaPozze)
		"Risalita/StanzaPozze/EnigmaPozze": {"stato": 2, "tolti": ["turchese", "viola", "arancione"], "svuotando": []},
	},
	# su per la scala di servizio, il magazzino, il lettore della tessera e la serranda verso la sala
	"magazzino": {
		"Tecnici/Logica/LettoreTessera": {"aperto": true},
		"Tecnici/Logica/SerrandaMagazzino": {"aperta": true, "latched": true, "open": 1.0},
		# (0.8.0) la tessera rubata e già ripresa nel deposito dei premi (TesseraRubata.Stato.RIPRESA)
		"Risalita/Deposito/Tessera": {"stato": 2},
	},
	"sala_buio": {
		"Gioco/LeiSbuca": {"finita": true},
		"Gioco/EnigmaAcquari": {"stato": 99},
		"Gioco/PortoneTorre": {"aperto": true, "chiuso_dietro": false},
	},
}
## Gli oggetti raccolti, per parte (chiavi persist): tolti dal livello.
const RACCOLTI := {
	"interni": ["Interni/Zaino/Prendi"],
	"risalita": ["Risalita/Infermeria/Cassetto14/Frontale/Radiografia", "Risalita/Infermeria/Keycard"],
}
## Le Polaroid raccolte, per parte (P12-P16 le nuove del 28 ottobre: P13 sotto l'oblò, P15 nella zona del personale e
## P16 all'approdo nella risalita, P14 agli acquari, P12 in cima alla torre).
const POLAROID := {
	"interni": ["p01", "p02", "p03"],
	"piscina": ["p04", "p05", "p08", "p09"],
	"tecnici": ["p06"],
	"pompe": ["p07"],
	"risalita": ["PolaroidPecora", "p13", "p15", "p16"],
	"sala_buio": ["p14"],
	"torre": ["Polaroid10", "p12"],
}
## Gli oggetti che entrano nel livello solo quando ci si avvicina.
const ARRIVANO_DOPO := ["Tecnici/AgnellinoScala"]
const PARTI := ["interni", "piscina", "tecnici", "pompe", "risalita", "pozze", "magazzino", "sala_buio", "torre"]

## Le partenze: le parti fatte prima (quante di [constant PARTI]), il checkpoint (percorso dalla scena del livello), se
## serve la torre, le Polaroid raccolte in più (quelle della parte della partenza che stanno prima del suo checkpoint),
## se le pompe sono ancora da riavviare (luci di prima del risveglio: "prima_del_risveglio").
const PARTENZE := {
	# (0.4.0) la sala pompe con le pompe da riavviare: si vede la lezione dopo la leva
	"sala_pompe": {"fatte": 3, "checkpoint": "Tecnici/Logica/Checkpoint/CheckpointSalaPompe", "prima_del_risveglio": true},
	"risalita": {"fatte": 4, "checkpoint": "Tecnici/Logica/Checkpoint/CheckpointT7Inizio"},
	# (0.8.0) appena oltre la porta di L1; la zona la monta l'innesto
	"rapide": {"fatte": 4, "checkpoint": "60_rapide_innesto/Rapide/Ripartenza81", "rapide": true},
	# (la P13 sta nel corridoio della scala verso il fiume, prima del capannone: chi parte dal fiume ci è già passato)
	"fiume": {"fatte": 4, "checkpoint": "Risalita/Fiume/Checkpoint/CheckpointIngresso", "polaroid": ["p13"]},
	# (0.4.0) all'ingresso della stanza delle pozze, con fiume e infermeria fatti e l'enigma da fare
	"pozze": {"fatte": 5, "checkpoint": "Risalita/StanzaPozze/Checkpoint/CheckpointIngresso"},
	# (0.4.0) alla serranda del magazzino, con la risalita fatta e lei non ancora sbucata: il giro della luce nelle vasche,
	# poi la fossa
	"sala_buio": {"fatte": 7, "checkpoint": "Tecnici/Logica/Checkpoint/CheckpointSerranda"},
	"torre": {"fatte": 8, "checkpoint": "SalaTorre/Checkpoint_portone", "torre": true},
	"inseguimento": {"fatte": 9, "checkpoint": "SalaTorre/Checkpoint_fondo", "torre": true},
	"tunnel": {"fatte": 9, "checkpoint": "SalaSottomarino/Checkpoint_6", "torre": true, "tunnel": true},
}

## (0.8.0) Le partenze dentro zone che si costruiscono solo arrivandoci: lo stato di un'altra partenza ("da"), con gli oggetti che
## cambiano, e il checkpoint, l'ordine e il posto che il gioco salva lì.
const DERIVATE := {
	# in cima alla tribuna, appena usciti dal teatro d'ombre (VascaShow, tappa tribuna)
	"vasca_show": {"da": "passerella", "checkpoint": "show_tribuna", "ordine": 156, "posto": Vector3(-48.0, 2.62, 20.2), "giro": 0.0,
		"oggetti": {"Risalita/ZonaVasca/VascaShow": {"tappa": "tribuna"}}},
	# giù dallo scivolo dei pacchi: il bambino ha la tessera, il lettore e la serranda aspettano
	"deposito": {"da": "sala_buio", "checkpoint": "Risalita/Deposito/Zona/Stanza/Checkpoint/CheckpointCanyon", "ordine": 162,
		"posto": Vector3(-26.1, -4.58, 28.8), "giro": 0.0,
		"oggetti": {
			"Tecnici/Logica/LettoreTessera": {"aperto": false},
			"Tecnici/Logica/SerrandaMagazzino": {"aperta": false, "latched": false, "open": 0.0},
			"Risalita/Deposito/Tessera": {"stato": 1},
		},
		# (la stanza si costruisce nuova; lui si sposta fra i peluche da solo)
		"senza": "Risalita/Deposito/Zona/"},
}

var level: Node
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var solo := PackedStringArray()
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		solo = args[1].split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARTELLA))
	for id: String in PARTENZE:
		if not solo.is_empty() and not id in solo:
			continue
		print("== ", id)
		await _partenza(id, PARTENZE[id])
	for id: String in DERIVATE:
		if solo.is_empty() or id in solo:
			print("== ", id)
			_derivata(id, DERIVATE[id])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _partenza(id: String, p: Dictionary) -> void:
	if p.get("tunnel", false) and not ResourceLoader.exists("res://scripts/game/sala_sottomarino.gd"):
		print("  (niente tunnel in questo ramo: salto)")
		return
	GameState.reset_progress()
	# le stanze della Risalita subito (se no si caricano solo vicino) e niente precarica a parte della torre
	Engine.set_meta(&"risalita_subito", true)
	if p.get("rapide", false):
		Engine.set_meta(&"rapide_subito", true)
	else:
		Engine.remove_meta(&"rapide_subito")
	get_tree().change_scene_to_file(SCENA)
	await _aspetta_livello()
	var fatte: int = p["fatte"]
	# le parti fatte: gli oggetti persist, i raccolti, le Polaroid
	var stati := {}
	var raccolti: Array = []
	for k in fatte:
		var parte: String = PARTI[k]
		stati.merge(FATTI.get(parte, {}), true)
		raccolti.append_array(RACCOLTI.get(parte, []))
		for e in POLAROID.get(parte, []):
			GameState.collect(&"polaroid", StringName(e))
	for e in p.get("polaroid", []):
		GameState.collect(&"polaroid", StringName(e))
	var applicati := {}
	for n in get_tree().get_nodes_in_group(&"persist"):
		var key := GameState.persist_key(n)
		if key in raccolti:
			GameState.mark_removed(n)
			n.queue_free()
			continue
		if stati.has(key) and n.has_method(&"load_state"):
			var d: Dictionary = n.call(&"save_state") if n.has_method(&"save_state") else {}
			d.merge(stati[key], true)
			n.call(&"load_state", d)
			applicati[key] = true
	# (l'agnellino della scala arriva dopo, col raccordo a richiesta: il suo stato si scrive nell'istantanea)
	var dopo: Array = stati.keys().filter(func(k): return not applicati.has(k))
	_check(dopo.all(func(k): return k in ARRIVANO_DOPO), "%s: %d oggetti persist fatti su %d (dopo: %s)" % [id, applicati.size(), stati.size(), dopo])
	var pl := GameState.player
	pl.inventory[&"zaino_pompa"] = 1
	if pl.water_pack:
		pl.water_pack.set_equipped(true, false)
		pl.water_pack.set_tank_amount(pl.water_pack.tank_capacity)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO if p.get("prima_del_risveglio", false) else GameState.Luci.BLACKOUT)
	for i in 10:
		await get_tree().physics_frame
	if p.get("torre", false):
		await _aspetta_torre(p.get("tunnel", false))
	var cp := level.get_node_or_null(NodePath(String(p["checkpoint"]))) as Checkpoint
	_check(cp != null, "%s: il checkpoint %s c'è" % [id, p["checkpoint"]])
	if cp == null:
		return
	# il giocatore dentro l'area del checkpoint: l'istantanea la salva il gioco
	var f := -cp.get_spawn_transform().basis.z
	pl.teleport(cp.global_position, atan2(-f.x, -f.z), 0.0)
	var key := GameState.persist_key(cp)
	for i in 120:
		await get_tree().physics_frame
		if String(GameState.snapshot.get("checkpoint", "")) == key:
			break
	_check(String(GameState.snapshot.get("checkpoint", "")) == key, "%s: istantanea al checkpoint (%s)" % [id, GameState.snapshot.get("checkpoint", "")])
	var s := GameState.snapshot.duplicate(true)
	s["partenza_prova"] = id
	for k in dopo:
		s["objects"][k] = stati[k]
	# (il Regista, la mente di lei e gli aiuti ricominciano da capo a ogni partenza: col seme scritto qui sarebbe sempre la
	# stessa partita)
	for k: String in (s["objects"] as Dictionary).keys():
		if k.begins_with("/root/"):
			(s["objects"] as Dictionary).erase(k)
	var file := FileAccess.open(CARTELLA + id + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(s, " ", false))
	file.close()
	print("  scritto %s%s.json (%d oggetti, %d raccolti, Polaroid %d)" % [CARTELLA, id, (s["objects"] as Dictionary).size(),
		(s["removed"] as Array).size(), GameState.get_collected_count(&"polaroid")])


## Un'istantanea fatta da un'altra già scritta (vedi [constant DERIVATE]).
func _derivata(id: String, p: Dictionary) -> void:
	var s := MenuProva.istantanea(p["da"])
	_check(not s.is_empty(), "%s: si parte da %s" % [id, p["da"]])
	if s.is_empty():
		return
	(s["objects"] as Dictionary).merge(p["oggetti"], true)
	for k: String in (s["objects"] as Dictionary).keys():
		if p.has("senza") and k.begins_with(p["senza"]):
			(s["objects"] as Dictionary).erase(k)
	var g: Dictionary = s["player"]
	var q: Vector3 = p["posto"]
	g["position"] = [q.x, q.y, q.z]
	g["yaw"] = p["giro"]
	s["checkpoint"] = p["checkpoint"]
	s["order"] = p["ordine"]
	s["partenza_prova"] = id
	var file := FileAccess.open(CARTELLA + id + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(s, " ", false))
	file.close()
	print("  scritto %s%s.json (da %s, ordine %d)" % [CARTELLA, id, p["da"], p["ordine"]])


func _aspetta_livello() -> void:
	for i in 1800:
		await get_tree().process_frame
		level = get_tree().current_scene
		if level and GameState.player and is_instance_valid(GameState.player) and GameState.player.is_inside_tree():
			break
	for i in 30:
		await get_tree().process_frame


## La torre (e con lei le condotte) dentro la sala, costruita: come quando si apre il portone.
func _aspetta_torre(tunnel: bool) -> void:
	if level.has_method(&"_carica_torre"):
		level.call(&"_carica_torre")
	for i in 60 * 120:
		await get_tree().process_frame
		var t = level.get(&"sala_torre")
		if t is Node and bool((t as Node).get(&"costruita")) \
				and (not tunnel or (level.get(&"sala_sottomarino") is Node and bool((level.get(&"sala_sottomarino") as Node).get(&"costruita")))):
			break
	_check(level.get(&"sala_torre") is Node, "la torre è nella sala")
