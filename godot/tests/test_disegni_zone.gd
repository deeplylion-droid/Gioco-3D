extends Node
## Il giro dei disegni dei comandi nelle zone vere (collaudo della 0.6.0: le rotelle della cassaforte dell'infermeria
## non avevano né disegno né tasto, perché stanno sotto lo Sportello e il test le costruiva figlie dirette). Carica le
## zone con oggetti da usare, aspetta che i loro script le abbiano montate (_ready, gli oggetti fatti da codice) e per
## OGNI Interactable abilitato con un testo non vuoto vuole un disegno non vuoto (DisegniComandi.disegno).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_disegni_zone.gd [zona]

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
}

## Le zone che da sole non hanno oggetti da usare (lì si controlla solo che non ci sia niente senza disegno).
const SENZA := ["tecnici", "pozze", "tunnel"]

var _passed := 0
var _failed := 0


## Chi usa le cose, senza niente in tasca (la keycard che manca ha il suo disegno).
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
	for z: String in ZONE:
		if solo != "" and z != solo:
			continue
		print("%s (%s)" % [z, ZONE[z]])
		var scena := (load(ZONE[z]) as PackedScene).instantiate()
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
		for n in scena.find_children("*", "Interactable", true, false):
			var it := n as Interactable
			if OS.has_environment("DISEGNI_ELENCO"):
				print("    %s enabled=%s prompt=«%s»" % [scena.get_path_to(it), it.enabled, it.get_prompt(chi)])
			if not it.enabled or not it.is_inside_tree():
				continue
			var testo := it.get_prompt(chi)
			if testo == "":
				continue
			visti += 1
			var d := DisegniComandi.disegno(it, chi)
			# (per i testi di GRUPPI il disegno dev'essere proprio il loro, non uno qualunque)
			var chiave := String(it.get(&"prompt"))
			var giusto: bool = d != "" and DisegniComandi.texture(d) != null
			if DisegniComandi.GRUPPI.has(chiave) and not (it is LettoreTessera):
				giusto = giusto and d == DisegniComandi.GRUPPI[chiave]
			check(giusto, "%s: %s «%s» → %s" % [z, scena.get_path_to(it), testo, d if d != "" else "NIENTE"])
		# (la stanza delle pozze e il tunnel non hanno niente da usare con E; i tecnici da soli nemmeno: le loro porte
		# sono nella sala)
		check(visti > 0 or z in SENZA, "%s: oggetti da usare trovati: %d" % [z, visti])
		scena.queue_free()
		for i in 10:
			await get_tree().process_frame
	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)
