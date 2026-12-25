extends Node
## Godot 4.7.2 si ferma per sempre se tutti i thread del pool sono caricamenti che aspettano lo stesso shader ancora da compilare
## (docs/tecnico/thread/LEGGIMI.md, quinta regola): Game.carica_in_thread ne dà al thread al più «insieme» per volta e tiene in fila gli
## altri. Qui: il limite, l'ordine, lo stato di chi aspetta, le richieste doppie, i file che non passano dalla fila.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_caricamenti_insieme.gd

const SCENE: Array[String] = ["res://assets/ambiente/sala/sala_area_bimbi.glb", "res://scenes/show/vasca_show.tscn", "res://scenes/player/lance/lancia_c1.tscn",
	"res://scenes/ui/album_polaroid.tscn", "res://scenes/ui/comandi.tscn", "res://scenes/ui/death_sequence.tscn", "res://scenes/ui/hud.tscn"]

var _ok := 0
var _ko := 0


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok    " if c else "  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	check(Game.insieme >= 1 and Game.insieme <= maxi(1, Game._thread_del_pool() - 2),
			"di serie restano liberi due thread del pool (%d scene insieme, %d thread)" % [Game.insieme, Game._thread_del_pool()])
	while Game.caricamenti_in_corso():
		await get_tree().process_frame
	Game.insieme = 2
	var scene: Array[String] = []
	for s in SCENE:
		if ResourceLoader.exists(s) and not ResourceLoader.has_cached(s):
			scene.append(s)
	check(scene.size() >= 5, "scene non ancora in memoria per la prova: %d" % scene.size())
	for s in scene:
		Game.carica_in_thread(s)
	Game.carica_in_thread(scene[-1])          # (chiesta due volte: si ritira due volte)
	check(_dati_al_thread(scene) <= 2, "subito al thread ne arrivano al più 2")
	check(scene.all(func(s: String) -> bool: return Game.stato_thread(s) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE), "chi è in fila risulta in corso")
	check(ResourceLoader.load_threaded_get_status(scene[-1]) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "e il thread non ne sa ancora niente")
	check(Game.caricamenti_in_corso(), "con la fila piena il gioco sta caricando")
	# un'immagine non passa dalla fila
	var foto := "res://assets/models/polaroid/texture/P01.jpg"
	if ResourceLoader.exists(foto) and not ResourceLoader.has_cached(foto):
		Game.carica_in_thread(foto)
		check(ResourceLoader.load_threaded_get_status(foto) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "un'immagine va subito al thread")
	var piu := 0
	var finite: Array[String] = []
	var t0 := Time.get_ticks_msec()
	while finite.size() < scene.size() and Time.get_ticks_msec() - t0 < 60000:
		piu = maxi(piu, _dati_al_thread(scene))
		for s in scene:
			if not s in finite and Game.stato_thread(s) == ResourceLoader.THREAD_LOAD_LOADED:
				finite.append(s)
		await get_tree().process_frame
	check(finite.size() == scene.size(), "arrivano tutte (%d su %d, %.1f s)" % [finite.size(), scene.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	check(piu <= 2, "mai più di 2 insieme (al massimo %d)" % piu)
	check(ResourceLoader.load_threaded_get(scene[-1]) != null and ResourceLoader.load_threaded_get(scene[-1]) != null, "quella chiesta due volte si ritira due volte")
	for s in scene.slice(0, -1):
		check(ResourceLoader.load_threaded_get(s) != null, "si ritira %s" % s.get_file())
	Game.carica_in_thread(scene[0])
	check(Game.stato_thread(scene[0]) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "richiesta di nuovo, ha di nuovo uno stato")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko else 0)


func _dati_al_thread(scene: Array[String]) -> int:
	return scene.filter(func(s: String) -> bool: return ResourceLoader.load_threaded_get_status(s) == ResourceLoader.THREAD_LOAD_IN_PROGRESS).size()
