extends Node
## Il giro degli inviti nelle zone vere: carica le zone con oggetti da usare, aspetta che i loro script le abbiano montate (_ready, gli
## oggetti fatti da codice) e per OGNI Interactable abilitato con un testo vuole che l'interfaccia lo scriva a parole, «[E]  testo», e
## che il testo ci sia anche in inglese.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_inviti_zone.gd [zona]

const ZONE := {
	"interni": "res://scenes/interni/interni.tscn",
	"tecnici": "res://scenes/tecnici/tecnici.tscn",
	"infermeria": "res://scenes/risalita/infermeria.tscn",
	"risalita": "res://scenes/risalita/risalita.tscn",
	"pozze": "res://scenes/risalita/stanza_pozze.tscn",
	"fiume": "res://scenes/risalita/fiume.tscn",
	"torre": "res://scenes/sala/torre/sala_torre.tscn",
	"tunnel": "res://scenes/sala/inseguimento/sala_inseguimento.tscn",
	"sottomarino": "res://scenes/sala/sottomarino/sala_sottomarino.tscn",
	"sala": "res://scenes/sala_principale.tscn",
	"rapide": "res://scenes/rapide/rapide.tscn",
	"camerini": "res://scenes/show_quinte/quinte_show.tscn",
	"spettacolo": "res://scenes/show/vasca_show.tscn",
	"deposito": "res://scripts/risalita/deposito/deposito_a_richiesta.gd",
}
## Le zone nuove della 0.7 e della 0.8: le loro cose si accendono a metà di una scena, e qui si leggono anche da spente. (La stazione sta nel
## sottomarino, il labirinto nel fiume, il fonendoscopio e la sedia del turno nell'infermeria.)
const ANCHE_SPENTE := ["rapide", "camerini", "spettacolo", "deposito", "sottomarino", "infermeria"]
## Quello che nelle zone nuove si deve poter leggere, con le parole della 0.6.1.
const ATTESI := {
	"rapide": ["Slaccia"], "camerini": ["Siediti"], "spettacolo": ["Gira l'argano", "Siediti"], "deposito": ["Gira l'argano (tieni premuto)"],
	"sottomarino": ["Gira"], "infermeria": ["Ascolta (tieni premuto)", "Siediti"], "fiume": ["Sali"],
}

## Le zone che da sole non hanno oggetti da usare.
const SENZA := ["tecnici", "pozze", "tunnel"]

var _passed := 0
var _failed := 0


## Chi usa le cose, senza niente in tasca (la keycard che manca ha il suo testo).
class Usatore extends Node:
	func has_item(_id: StringName) -> bool:
		return false


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, what: String, extra: Variant = null) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		printerr("  FALLITO ", what, "" if extra == null else "  " + str(extra))


func _run() -> void:
	Game.pause_on_focus_loss = false
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if ZONE.has(a):
			solo = a
	var chi := Usatore.new()
	add_child(chi)
	Tasti.nota(InputEventKey.new())
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame
	for z: String in ZONE:
		if solo != "" and z != solo:
			continue
		print("%s (%s)" % [z, ZONE[z]])
		# (il deposito si costruisce solo quando ci si va: così subito)
		if z == "deposito":
			Engine.set_meta(&"risalita_subito", true)
		var scena: Node = (load(ZONE[z]) as PackedScene).instantiate() if String(ZONE[z]).ends_with(".tscn") else (load(ZONE[z]) as GDScript).new()
		add_child(scena)
		# (il sottomarino si costruisce quando ci si arriva: qui subito, come nelle sue scene di prova)
		if scena.has_method(&"costruisci") and not scena.get(&"costruita"):
			scena.call(&"costruisci")
		# (le zone che si montano a passi, come il sottomarino, creano i loro oggetti dopo: si aspetta che compaiano)
		for i in 3000:
			await get_tree().process_frame
			if i >= 30 and (z in SENZA or not scena.find_children("*", "Interactable", true, false).is_empty()):
				break
		for i in 30:
			await get_tree().process_frame
		var visti := 0
		var letti := {}
		for n in scena.find_children("*", "Interactable", true, false):
			var it := n as Interactable
			if OS.has_environment("INVITI_ELENCO"):
				print("    %s enabled=%s prompt=«%s»" % [scena.get_path_to(it), it.enabled, it.get_prompt(chi)])
			if not (it.enabled or z in ANCHE_SPENTE) or not it.is_inside_tree():
				continue
			var testo := it.get_prompt(chi)
			var letto := it
			if testo == "" and z in ANCHE_SPENTE and it.prompt != "":
				# (l'argano parla solo col giocatore vero, e quando la cabina è su: si legge lo stesso testo da una cosa qualunque)
				testo = it.prompt
				letto = Interactable.new()
				letto.prompt = testo
				add_child(letto)
			if testo == "":
				continue
			visti += 1
			letti[testo] = true
			hud.call(&"_on_target_changed", letto)
			var scritto := hud.invito()
			# (l'invito lo chiede chi gioca, col giocatore vero: qui l'interfaccia non ne ha uno, e il testo può essere un altro, come per la keycard)
			check(scritto.begins_with("[E]  ") and scritto.length() > 5, "%s: %s «%s»" % [z, scena.get_path_to(it), scritto])
			# (molti testi si compongono mentre si gioca, «Raccogli» più il nome: si rilegge l'invito con l'altra lingua)
			TranslationServer.set_locale("en")
			hud.call(&"_scrivi_invito")
			check(hud.invito().begins_with("[E]  ") and hud.invito() != scritto, "%s: in inglese «%s»" % [z, hud.invito()])
			TranslationServer.set_locale("it")
			hud.call(&"_on_target_changed", null)
			if letto != it:
				letto.queue_free()
		# (la stanza delle pozze e il tunnel non hanno niente da usare con E; i tecnici da soli nemmeno: le loro porte
		# sono nella sala)
		check(visti > 0 or z in SENZA, "%s: oggetti da usare trovati: %d" % [z, visti])
		for t: String in ATTESI.get(z, []):
			check(letti.has(t), "%s: c'è «%s»" % [z, t])
		scena.queue_free()
		if z == "deposito":
			Engine.remove_meta(&"risalita_subito")
		for i in 10:
			await get_tree().process_frame
	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)
