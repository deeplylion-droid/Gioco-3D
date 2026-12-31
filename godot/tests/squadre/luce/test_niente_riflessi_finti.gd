extends Node
## CI: {"nome": "Niente riflessi d'acqua finti dove l'acqua non c'è"}
## L'autore, 31 dicembre: «sui bordi delle piscine e anche sul bordo dello scivolo si vede un riflesso rossiccio che non ha senso di esserci, come se fosse una
## superficie acquosa»; «levali e basta». Erano due cose: i riflessi a schermo (SSR), che facevano macchie rosse per terra, sui bordi e sui paletti, e le vene di
## luce dell'acqua disegnate su bordi, muri e scivoli. Questa prova controlla che non tornino. Le pozze colorate le loro vene le tengono («in quel caso ha senso»).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/luce/test_niente_riflessi_finti.gd

const AMBIENTI := ["res://addons/grafica/sala/ambiente_sala.tres", "res://addons/grafica/interni/ambiente_interni.tres"]
## Chi disegna superfici asciutte: niente vene (acqua_rimbalzo era la funzione della 0.7.0).
const ASCIUTTI := ["res://addons/acqua/shaders/wet_surface.gdshader", "res://addons/superfici/superficie_vasca.gdshader", "res://addons/superfici/superficie.gdshader",
		"res://addons/acqua/shaders/water_receiver.gdshaderinc", "res://addons/acqua/shaders/acqua_ottica.gdshaderinc"]

var _bene := 0
var _male := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cosa: String, si: bool) -> void:
	print("  ok  " if si else "  FALLITO  ", cosa)
	if si:
		_bene += 1
	else:
		_male += 1


func _run() -> void:
	Grafica.salva_su_disco = false
	Grafica.applica_preset("ultra")
	for f: String in AMBIENTI:
		_ok("%s: niente riflessi a schermo" % f.get_file(), not (load(f) as Environment).ssr_enabled)
	_ok("nemmeno nell'ambiente di tecnici, corridoio e zone nuove", not AmbienteHorror.crea().ssr_enabled and not AmbienteHorror.crea(false).ssr_enabled)
	# un ambiente della sala messo in scena, al preset più alto, resta senza
	var we := WorldEnvironment.new()
	we.environment = (load(AMBIENTI[0]) as Environment).duplicate()
	add_child(we)
	await get_tree().process_frame
	Grafica.aggiorna_environment()
	await get_tree().process_frame
	_ok("e il preset ultra non li riaccende", not we.environment.ssr_enabled)
	for f: String in ASCIUTTI:
		var testo := FileAccess.get_file_as_string(f)
		var codice := ""
		for riga in testo.split("\n"):
			codice += riga.get_slice("//", 0) + "\n"
		_ok("%s: niente vene di luce sull'asciutto" % f.get_file(), testo != "" and not "acqua_rimbalzo" in codice and not "vene_fuori" in codice)
	var w := WaterBody.new()
	_ok("le vasche non mandano più vene sui muri", not &"rimbalzo" in w)
	w.free()
	# le luci che avevano il disegno delle onde: adesso una macchia piena
	var im := SagomeLuce.dai(&"tondo").get_image()
	var c := im.get_width() / 2
	var piatta := true
	for y in range(c - 12, c + 12):
		for x in range(c - 12, c + 12):
			piatta = piatta and im.get_pixel(x, y).r > 0.99
	_ok("la macchia di luce è piena in mezzo e nera sul bordo", piatta and im.get_pixel(0, c).r < 0.02)
	for f in ["res://scripts/game/vetrate.gd", "res://scripts/tecnici/regia_risveglio.gd"]:
		_ok("%s usa la macchia piena" % f.get_file(), "SagomeLuce.dai(&\"tondo\")" in FileAccess.get_file_as_string(f))
	print("RISULTATO: %d controlli ok, %d falliti" % [_bene, _male])
	get_tree().quit(1 if _male else 0)
