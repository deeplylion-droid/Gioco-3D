extends Node
## Dal caricamento alla sala non c'è mai uno schermo nero e fermo (SogliaCaricamento, 0.8.2): la schermata resta davanti finché la sala è
## pronta, la sala entra senza essere disegnata, e chi aspetta lo schermo libero (il risveglio) non parte sotto la schermata. Esc non apre
## niente finché la schermata è davanti, e quando se ne va è già di chi sta sotto.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_soglia_caricamento.gd

const CARICAMENTO := "res://scenes/ui/caricamento.tscn"
const ARRIVO := "res://tests/scene/prova_vuota.tscn"
const Schermata := preload("res://scripts/ui/menu/caricamento.gd")

var _ok := 0
var _ko := 0
var _sotto: Sotto


## Chi sta sotto la schermata: conta gli Esc che gli arrivano, e non li passa oltre.
class Sotto extends Node:
	var visti := 0

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed(&"ui_cancel"):
			visti += 1
			get_viewport().set_input_as_handled()


func _ready() -> void:
	_sotto = Sotto.new()
	add_child(_sotto)
	_run.call_deferred()


## Un Esc adesso: arriva a chi sta sotto?
func _esc_arriva() -> bool:
	var prima := _sotto.visti
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	get_tree().root.push_input(e)
	return _sotto.visti > prima


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok   " if c else "FALLITO", cosa])


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	await _giro("nuova partita")
	await _giro("un'altra volta")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


func _giro(nome: String) -> void:
	Schermata.soglia_sempre = true
	var c := (load(CARICAMENTO) as PackedScene).instantiate() as Schermata
	c.scena = ARRIVO
	c.tempo_minimo = 0.5
	c.frame_di_assestamento = 10
	get_tree().root.add_child(c)
	get_tree().current_scene = c
	var nero := 0.0
	var nero_di_fila := 0.0
	var libero_sotto := false
	var entrata_spenta := false
	var esc_davanti := -1      # (1 se è arrivato sotto, 0 se se l'è tenuto la schermata, -1 mai provato)
	var esc_via := -1
	var barra := 0.0           # (quanto diceva la barra quando la schermata se n'è andata)
	var indietro := false
	var t0 := Time.get_ticks_msec()
	var prima := t0
	var arrivata := false
	while Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
		var ora := Time.get_ticks_msec()
		var dt := (ora - prima) / 1000.0
		prima = ora
		var s := get_tree().root.get_node_or_null(^"SogliaCaricamento") as SogliaCaricamento
		var davanti: bool = is_instance_valid(c) and c.is_inside_tree() and c.modulate.a > 0.5
		if davanti:
			indietro = indietro or c.avanzamento < barra
			barra = c.avanzamento
		var libero := Dissolvenza.schermo_libero(get_tree())
		var scena := get_tree().current_scene
		arrivata = scena != null and scena.scene_file_path == ARRIVO
		if s and s.is_inside_tree():
			libero_sotto = libero_sotto or libero
			entrata_spenta = entrata_spenta or (arrivata and get_tree().root.disable_3d)
			if arrivata and not s._va and esc_davanti < 0:
				esc_davanti = int(_esc_arriva())
			elif s._va and esc_via < 0:
				esc_via = int(_esc_arriva())
		if not davanti and Dissolvenza.presente(get_tree()) and Dissolvenza.di(get_tree()).opacita() > 0.9:
			nero += dt
			nero_di_fila = maxf(nero_di_fila, nero)
		else:
			nero = 0.0
		if arrivata and libero and s == null:
			break
	check(arrivata and Dissolvenza.schermo_libero(get_tree()), "%s: si arriva, e si vede (%.1f s)" % [nome, (Time.get_ticks_msec() - t0) / 1000.0])
	check(nero_di_fila < 1.2, "%s: fra la schermata e la sala il nero dura %.2f s (al più 1,2)" % [nome, nero_di_fila])
	check(barra == 1.0 and not indietro, "%s: la barra arriva al 100%% senza tornare indietro (%.2f)" % [nome, barra])
	check(entrata_spenta, "%s: la sala entra col 3D spento" % nome)
	check(not get_tree().root.disable_3d, "%s: e poi il 3D si accende" % nome)
	check(not libero_sotto, "%s: finché c'è la schermata lo schermo non risulta libero" % nome)
	check(esc_davanti == 0, "%s: finché è davanti, Esc non arriva alla sala (%d)" % [nome, esc_davanti])
	check(esc_via == 1, "%s: quando se ne va, Esc è di chi sta sotto (%d)" % [nome, esc_via])
	await get_tree().process_frame
	check(not is_instance_valid(c) and get_tree().root.get_node_or_null(^"SogliaCaricamento") == null, "%s: della schermata non resta niente" % nome)
	var via := get_tree().current_scene
	get_tree().current_scene = null
	if via:
		via.queue_free()
	await get_tree().process_frame
