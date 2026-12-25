class_name Interfaccia
extends Node
## Quello che vale per ogni schermata: il suono quando la scelta si sposta (anche con le frecce e il joypad, che prima
## erano muti) e l'ottone che diventa rosso quando la nave perde la luce. Sta sotto Game (una riga in Game._ready).

## La scelta si è spostata (e ha suonato).
signal scelta_spostata

## Quello che l'interfaccia ricorda in questa partita: i gesti già imparati, «Rimani» già detto... Va nel salvataggio; una
## ripartenza non lo disimpara, una partita nuova lo azzera.
static var memoria := {}

const ATTESA_SUONO := 0.045

var _ultimo: Control
var _t := 0.0


func _ready() -> void:
	name = "Interfaccia"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"persist")
	Preferenze.segui(self, func():
		TreMani.aggiorna_testo()
		DisegnoPastello.fermi = bool(Preferenze.valore(&"meno_movimento"))
		Pausa.tranquilla = bool(Preferenze.valore(&"pausa_tranquilla")))
	TreMani.collega_progetto()
	get_viewport().gui_focus_changed.connect(_su_fuoco)
	GameState.luci_cambiate.connect(func(l): TreMani.rovina(l == GameState.Luci.BLACKOUT))
	TreMani.rovina(GameState.luci == GameState.Luci.BLACKOUT)
	add_child(FotoDelLuogo.new())
	add_child(Comodita.new())
	add_child(Didascalie.new())
	add_child(Diretta.new())
	add_child(Traguardi.new())
	add_child(Pagine.new())
	GameState.player_respawned.connect(func(): LuneSulMuro.rimetti(get_tree().current_scene))


func _process(delta: float) -> void:
	_t += delta


func _su_fuoco(c: Control) -> void:
	# (il primo fuoco di una schermata che si apre non suona: la schermata ha già il suo)
	var suona := is_instance_valid(_ultimo) and _ultimo.is_visible_in_tree() and _ultimo != c and _t >= ATTESA_SUONO and not c.has_meta(&"suono_suo")
	_ultimo = c
	if suona:
		_t = 0.0
		Audio.suona(&"ui_fuoco")
		scelta_spostata.emit()


## Quante volte è successa una cosa in questa partita, e segnarne una in più.
static func volte(chiave: StringName) -> int:
	return int(memoria.get(String(chiave), 0))


static func conta(chiave: StringName) -> void:
	memoria[String(chiave)] = volte(chiave) + 1


## I gesti imparati (Aiuti).
static func gesto_imparato(gesto: StringName) -> void:
	memoria["gesto_" + gesto] = true


static func gesto_fatto(gesto: StringName) -> bool:
	return bool(memoria.get("gesto_" + gesto, false))


## Il segno di questa partita: cambia solo con una partita nuova.
static func partita() -> String:
	if not memoria.has("partita"):
		memoria["partita"] = "%d" % Time.get_unix_time_from_system()
	return String(memoria["partita"])


func save_state() -> Dictionary:
	return memoria.duplicate(true)


func load_state(d: Dictionary) -> void:
	memoria.merge(d.duplicate(true), false)


## Partita nuova (lo chiama GameState.reset_progress).
func azzera() -> void:
	memoria.clear()


# --- Andarsene e tornare -----------------------------------------------------------------------

## Il gioco si chiude, o si torna al titolo: a schermo nero qualcuno ti fotografa dove dormirai (FotoDiChiDorme). Solo con
## un salvataggio vero, dentro il livello, e mai per più di un attimo.
static func congedo() -> void:
	var g := GameState.player
	var s := GameState.snapshot
	if not is_instance_valid(g) or not g.is_inside_tree() or DisplayServer.get_name() == "headless" \
			or String(s.get("checkpoint", "")) in ["", "inizio"] or s.has("partenza_prova") or not GameState.save_to_disk:
		return
	var pl: Dictionary = s.get("player", {})
	var p: Array = pl.get("position", [])
	if p.size() != 3:
		return
	Dissolvenza.di(g.get_tree()).nero()
	await g.get_tree().process_frame
	s["foto_dorme"] = await FotoDiChiDorme.scatta(g, Transform3D(Basis(Vector3.UP, float(pl.get("yaw", 0.0))), Vector3(p[0], p[1], p[2])))


## Chi continua si sveglia: gli occhi si aprono con un battito. Se è stato via, prima di aprirli ci sono le lune sul muro;
## fra le ciglia una macchia turchese scappa, sette passi scalzi, e un pastello rotola sul ferro.
static func svegliati(albero: SceneTree, prima := 0) -> void:
	for i in prima:
		await albero.process_frame
	var notti := int(GameState.riprende.get("notti", 0))
	var di_riserva := bool(GameState.riprende.get("di_riserva", false))
	GameState.riprende = {}
	var velo := Dissolvenza.di(albero)
	for i in 2:
		await albero.physics_frame
	var g := GameState.player
	if not is_instance_valid(g):
		velo.apri_occhi(0.9)
		return
	var lune: LuneSulMuro = null
	if notti > 0:
		memoria["notti"] = int(memoria.get("notti", 0)) + notti
		lune = LuneSulMuro.disegna(g, notti)
		Traguardi.dai(&"luna")
		if notti >= 7:
			Traguardi.dai(&"luna_sua")
		if notti >= 2:
			LuneSulMuro.asciugamano(g)
	g.input_enabled = false
	if lune:
		# (ti hanno girato verso il muro: le lune sono la prima cosa che vedi)
		g.look_at_point(lune.global_position + Vector3.UP * 0.12)
		await albero.process_frame
		velo.scappa(g, lune.to_global(lune.ultima()))
	await velo.apri_occhi(1.3 if notti > 0 else 0.9)
	if is_instance_valid(g) and g == GameState.player and not GameState.is_dying:
		g.input_enabled = true
	if di_riserva:
		Hud.guasto("Ho ripreso da un po' prima.")


## Si chiude il gioco: le funzioni tenute nelle variabili statiche vanno lasciate prima che il motore spenga gli script, se no
## la memoria si rompe in uscita («corrupted size vs. prev_size»).
func _exit_tree() -> void:
	Preferenze.lascia_tutti()
	Traguardi.adattatore = Callable()
