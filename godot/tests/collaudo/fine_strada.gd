extends "res://tests/test_strada_080.gd"
## La strada intera di test_strada_080, un tratto per volta, filmata da fine_guarda.gd col disegno vero vicino alla camera.
## Uso: fine_strada.gd <cartella> tratto=4 [modo=foto|righe] [ogni=2] [da=0 a=60: secondi di gioco del tratto] [vicino=34] [scala=0.6]
##      [disegni=3] [preset=alto] [svelto=1] [fitto=92.9:94.6:0.2,95.3:96.3:0.15: da, a, ogni quanto] --senza-riscaldamento

const GUARDA := preload("res://tests/collaudo/fine_guarda.gd")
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
	o.ogni = float(a.get("ogni", "2"))
	o.disegni = int(a.get("disegni", "3"))
	o.da = float(a.get("da", "0"))
	o.a = float(a.get("a", "1e9"))
	o.vicino = float(a.get("vicino", "34"))
	o.scala = float(a.get("scala", "0.6"))
	o.svelto = a.get("svelto", "0") == "1"
	for x in String(a.get("fitto", "")).split(",", false):
		o.fitto.append([float(x.get_slice(":", 0)), float(x.get_slice(":", 1)), float(x.get_slice(":", 2))])
	o.tappa = "tratto " + String(a.get("tratto", "1"))
	_grafica(o.modo, a.get("preset", "alto"), o.scala)
	get_tree().root.add_child.call_deferred(o)
	super._ready()


static func _grafica(modo: String, preset: String, scala: float) -> void:
	Grafica.salva_su_disco = false
	if modo != "foto":
		return
	Grafica.applica_preset(preset)
	Grafica.imposta("antialiasing", 2)
	if Grafica.valori.has("risoluzione_dinamica"):
		Grafica.imposta("risoluzione_dinamica", false)
	if Grafica.valori.has("qualita_provata"):      # (se no al primo ingresso la prova della qualità abbassa tutto)
		Grafica.valori["qualita_provata"] = true
	Grafica.imposta("scala_rendering", scala)


func check(c: bool, cosa: String) -> void:
	super.check(c, cosa)
	# (il nome della tappa finisce nel nome dei file: niente due punti, virgolette e simili, se no gli scatti non si possono scaricare)
	var nome := ""
	for x in cosa.left(48):
		nome += x if x.to_lower() != x.to_upper() or x.is_valid_int() or x in " -_" else ""
	o.vai(nome.strip_edges())


func _salva(n: int) -> void:
	super._salva(n)
	o.finisci()


## Come quella della strada, ma con più pazienza: su una macchina senza scheda video, con lo schermo finto, la sala arriva dopo quattro o cinque minuti.
func _aspetta_sala() -> bool:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	while Time.get_ticks_msec() - t0 < 1200000:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c and c.scene_file_path == LEVEL and p and p.is_inside_tree() and not GameState.is_restoring() and p.input_enabled:
			break
	level = get_tree().current_scene
	tec = level.get_node_or_null(^"Tecnici") as Node3D if level else null
	ris = level.get_node_or_null(^"Risalita") as Node3D if level else null
	check(p != null and p.input_enabled, "si gioca, in %s (%.0f s di attesa)" % [
			p.global_position.snapped(Vector3.ONE * 0.01) if p else "?", (Time.get_ticks_msec() - t0) / 1000.0])
	check(await s.finche(func() -> bool: return Dissolvenza.schermo_libero(get_tree()), 20.0), "e si vede: il velo nero si è tolto")
	return not _fermo
