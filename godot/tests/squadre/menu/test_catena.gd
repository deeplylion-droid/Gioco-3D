extends Node
## CI: {"nome": "Il titolo: ogni voce il suo suono, la sala che si carica dal vetro rotto", "limite_minuti": 8}
## Le voci suonano d'acqua (una goccia diversa ciascuna, mai il clic), e «Nuova partita» comincia a caricare la sala quando il
## vetro si rompe: quando arriva la schermata di caricamento è già in mano, e poi la memoria si lascia.

const TITOLO := "res://scenes/ui/menu_principale.tscn"
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	(load("res://scripts/ui/menu/menu_principale.gd") as GDScript).set(&"visita_forzata", &"normale")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	get_tree().change_scene_to_file(TITOLO)
	await _frames(200)
	var m := get_tree().current_scene
	var voci: Array = m.call(&"voci")
	var c: Dictionary = Audio.conteggio
	var clic := int(c.get(&"ui_clic", 0)) + int(c.get(&"ui_fuoco", 0))
	var visti := {}
	for v: Button in voci:
		visti[MenuScena.suono_della_voce(v.name)[0]] = true
		var prima := int(c.get(MenuScena.suono_della_voce(v.name)[0], 0))
		voci[(voci.find(v) + 1) % voci.size()].grab_focus()
		await _frames(12)
		v.grab_focus()
		await _frames(12)
		check(int(c.get(MenuScena.suono_della_voce(v.name)[0], 0)) > prima, "%s ha la sua goccia" % v.name)
	check(visti.size() == voci.size(), "sono tutte diverse")
	check(int(c.get(&"ui_clic", 0)) + int(c.get(&"ui_fuoco", 0)) == clic, "nessun clic")
	print("Nuova partita")
	var affondo := AffondoNero.prepara(get_tree())
	check(affondo._p.stream != null and affondo._p.stream.get_length() > 15.0 and not affondo.suona, "il suono che copre il nero è pronto, e tace")
	(voci[0] as Button).pressed.emit()
	var p: PrecaricaSala = null
	for i in 60:
		await get_tree().process_frame
		p = get_tree().root.get_node_or_null(^"PrecaricaSala")
		if p:
			break
	check(p != null and p.quante > 2, "la sala si carica dal colpo sul vetro")
	var t0 := Time.get_ticks_msec()
	while p and p.quante_pronte() < p.quante and Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
	print("  (pronta in %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check(p != null and p.quante_pronte() == p.quante, "spot, sala e innesti pronti")
	print("RISULTATO: %d ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(ok: bool, cosa: String) -> void:
	_ok += int(ok)
	_no += int(not ok)
	print("  ok  " if ok else "  FALLITO  ", cosa)
