extends Node
## Dal titolo vero a «Nuova partita», il vetro che si rompe, lo spot: si deve VEDERE. Dalla 0.7.0 alla 0.8.1 il velo nero del vetro rotto
## restava davanti allo spot fino alla fine (si sentiva e basta): ogni pezzo da solo era giusto, e nessuna prova guardava i due insieme.
## Poi lo spot si salta, e anche la schermata di caricamento si deve vedere.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_spot_si_vede.gd
## Col renderer vero (xvfb e Vulkan) controlla anche i pixel; con SCATTI=<cartella> li salva.

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const CARICAMENTO := "res://scenes/ui/caricamento.tscn"

var _ok := 0
var _ko := 0
var _scatti := OS.get_environment("SCATTI")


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
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	get_tree().change_scene_to_file(TITOLO)
	await _finche(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == TITOLO, 60.0)
	for i in 20:
		await get_tree().process_frame
	var menu := get_tree().current_scene
	menu.call(&"_avvia_nuova_partita")
	check(await _finche(func() -> bool: return _spot() != null, 40.0), "«Nuova partita» rompe il vetro e fa partire lo spot")
	var spot := _spot()
	if spot == null:
		return _fine()
	check(await _finche(func() -> bool: return Dissolvenza.schermo_libero(get_tree()), 1.5), "entro un secondo e mezzo il velo nero si toglie")
	check(_coperture(spot) == [], "e sopra lo spot non resta niente di pieno %s" % [_coperture(spot)])
	check((spot.get_node(^"Video") as VideoStreamPlayer).is_playing() and (spot.get_node(^"Video") as VideoStreamPlayer).visible, "il video gira")
	for s in [3.0, 9.0]:
		await _finche(func() -> bool: return _spot() == null or float(spot.get(&"_t")) >= s, 40.0)
		await _guarda("spot a %.0f s" % s, 0.06)
	spot.call(&"_fine")
	check(await _finche(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == CARICAMENTO, 30.0),
			"saltato lo spot, la schermata di caricamento")
	check(await _finche(func() -> bool: return Dissolvenza.schermo_libero(get_tree()), 3.0), "anche lei si vede: il velo si toglie")
	await _finche(func() -> bool: return false, 2.0)
	await _guarda("caricamento", 0.01)
	_fine()


func _spot() -> LettoreSpot:
	for n in get_tree().root.get_children():
		if n is LettoreSpot and not n.is_queued_for_deletion():
			return n
	return null


## I rettangoli pieni a tutto schermo negli strati sopra lo spot.
func _coperture(spot: CanvasLayer) -> Array:
	var out := []
	for l: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if l == spot or l.layer < spot.layer or not l.visible or l.is_queued_for_deletion() or (l.layer == spot.layer and l.get_index() < spot.get_index()):
			continue
		for c: ColorRect in l.find_children("*", "ColorRect", true, false):
			if c.is_visible_in_tree() and c.color.a * c.modulate.a * c.self_modulate.a > 0.5 and c.size.x > get_viewport().get_visible_rect().size.x * 0.8:
				out.append("%s/%s" % [l.name, c.name])
	return out


## Con lo schermo vero: quanto è chiaro in media quello che si vede.
func _guarda(cosa: String, minimo: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if _scatti != "":
		img.save_png("%s/%s.png" % [_scatti, cosa.replace(" ", "_")])
	img.resize(32, 18, Image.INTERPOLATE_LANCZOS)
	var somma := 0.0
	for x in 32:
		for y in 18:
			somma += img.get_pixel(x, y).get_luminance()
	check(somma / 576.0 >= minimo, "%s: si vede (luce media %.3f, almeno %.2f)" % [cosa, somma / 576.0, minimo])


func _finche(f: Callable, secondi: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < secondi:
		if f.call():
			return true
		await get_tree().process_frame
	return f.call()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
