extends "res://tests/test_strada.gd"
## La strada della 0.6.1 (il suo test_strada, con le sue scorciatoie), guardata o ascoltata da regole_guarda.gd: serve per i livelli delle stanze dopo
## il blackout. Uso: regole_strada061.gd <cartella> modo=foto|suoni|righe

const GUARDA := preload("res://tests/regole_guarda.gd")
var o: Node


func _ready() -> void:
	var a := {}
	var args := OS.get_cmdline_user_args().slice(1)
	for x in args:
		if "=" in x:
			a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	o = GUARDA.new()
	o.cartella = args[0]
	o.modo = a.get("modo", "suoni")
	o.ogni = float(a.get("ogni", "2.5"))
	o.da = float(a.get("da", "0"))
	o.a = float(a.get("a", "1e9"))
	o.veri = a.get("veri", "0") == "1"
	o.tappa = "partenza"
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	if o.modo == "foto":
		Grafica.applica_preset("alto" if o.veri else "basso")
	get_tree().root.add_child.call_deferred(o)
	super._ready()


func check(c: bool, cosa: String) -> void:
	super.check(c, cosa)
	if not cosa.begins_with("checkpoint "):
		o.vai("dopo: " + cosa.left(60))


func _vai(nome: String, punti: Array, per_punto := 900) -> bool:
	o.vai(nome.left(66))
	return await super._vai(nome, punti, per_punto)


func _fine() -> void:
	o.finisci()
	super._fine()
