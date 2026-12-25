extends Node
## L'occhio che fa preparare le pipeline fra il caricamento e la sala (OcchioVuoto, 0.8.2) non deve far scrivere errori al motore, con nessun
## preset: con 16 pixel di lato ne uscivano una ventina a ogni fotogramma, fino alla sala. E deve chiudersi da solo.
## Uso: xvfb-run -a -s "-screen 0 320x180x24" godot --path godot --rendering-driver vulkan --resolution 320x180 \
##        --script res://tests/run.gd -- res://tests/test_occhio_vuoto.gd


class Orecchio extends Logger:
	var errori: PackedStringArray = []
	var _porta := Mutex.new()

	func _log_error(_funzione: String, file: String, riga: int, codice: String, perche: String, _avvisa: bool, tipo: int, _da: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_WARNING:
			return
		_porta.lock()
		errori.append("%s (%s:%d)" % [perche if perche != "" else codice, file.get_file(), riga])
		_porta.unlock()


var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok   " if c else "FALLITO", cosa])


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	if RenderingServer.get_rendering_device() == null:
		check(OcchioVuoto.apri(get_tree()) == null, "senza schermo non si apre")
	else:
		var orecchio := Orecchio.new()
		OS.add_logger(orecchio)
		for nome in Grafica.PRESET_NOMI:
			Grafica.applica_preset(nome)
			var prima := orecchio.errori.size()
			var o := OcchioVuoto.apri(get_tree())
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			check(is_instance_valid(o) and o.is_inside_tree(), "preset %s: l'occhio è aperto" % nome)
			check(orecchio.errori.size() == prima, "preset %s: il motore non scrive errori (%d%s)" % [nome, orecchio.errori.size() - prima,
					": " + orecchio.errori[prima] if orecchio.errori.size() > prima else ""])
			if is_instance_valid(o):
				o.free()
		OS.remove_logger(orecchio)
		Grafica.applica_preset("basso")
		await _si_chiude("caricamento", "res://scenes/ui/caricamento.tscn", false)
		await _si_chiude("sala", "res://scenes/sala_principale.tscn", true)
		await _si_chiude("titolo", "res://scenes/ui/menu_principale.tscn", true)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


## Con la scena [param quale] davanti (finta: conta solo da che file viene) l'occhio si chiude, o resta.
func _si_chiude(quale: String, percorso: String, chiuso: bool) -> void:
	var finta := Node3D.new()
	finta.scene_file_path = percorso
	get_tree().root.add_child(finta)
	var vera := get_tree().current_scene
	get_tree().current_scene = finta
	var o := OcchioVuoto.apri(get_tree())
	for i in OcchioVuoto.RESTA + 6:
		await get_tree().process_frame
	check(is_instance_valid(o) != chiuso, "%s: %s" % [quale, "si chiude da solo" if chiuso else "resta aperto"])
	if is_instance_valid(o):
		o.free()
	get_tree().current_scene = vera
	finta.free()
