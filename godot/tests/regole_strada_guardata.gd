extends "res://tests/test_strada_080.gd"
## La strada intera di test_strada_080, un tratto per volta, guardata o ascoltata da regole_guarda.gd.
## Uso: regole_strada_guardata.gd <cartella> tratto=2 modo=foto|suoni|righe [ogni=2.5]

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
	o.modo = a.get("modo", "foto")
	o.ogni = float(a.get("ogni", "2.5"))
	o.disegni = int(a.get("disegni", "2"))
	o.da = float(a.get("da", "0"))
	o.a = float(a.get("a", "1e9"))
	o.veri = a.get("veri", "0") == "1"
	o.tappa = "tratto " + String(a.get("tratto", "1"))
	if a.has("lingua"):
		get_node(^"/root/Lingua").call(&"imposta", a["lingua"])
	if a.get("joypad", "0") == "1":
		(load("res://scripts/ui/tasti.gd") as Script).set(&"_joypad", true)
	Grafica.salva_su_disco = false
	if o.modo == "foto":
		Grafica.applica_preset("alto" if o.veri else "basso")
	get_tree().root.add_child.call_deferred(o)
	super._ready()


func check(c: bool, cosa: String) -> void:
	super.check(c, cosa)
	o.vai(cosa.left(60))


func _salva(n: int) -> void:
	super._salva(n)
	o.finisci()
