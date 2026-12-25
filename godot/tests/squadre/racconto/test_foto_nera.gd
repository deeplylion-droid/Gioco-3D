extends Node
## La foto nera sale e non scende, rispetta il tetto della tappa, non lascia indietro chi si nasconde, si salva, e nel finale è finita.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_foto_nera.gd

var _male := 0


func _ok(cond: bool, cosa: String) -> void:
	if not cond:
		_male += 1
		printerr("NO  ", cosa)


func _ready() -> void:
	_run.call_deferred()


## Una partita: [param vicinanza] media nelle zone, 600 s l'una.
func _partita(vicinanza: float) -> Dictionary:
	FotoNera.ricomincia()
	var valori := {}
	var prima := 0.0
	for t: StringName in FotoNera.TETTI:
		FotoNera.tappa(t)
		for i in 600:
			FotoNera.esponi(vicinanza, 1.0)
			_ok(FotoNera.sviluppo() >= prima, "non scende mai")
			prima = FotoNera.sviluppo()
		_ok(prima <= maxf(0.14, FotoNera.TETTI[t]) + 0.0001, "%s: %.2f oltre il tetto" % [t, prima])
		valori[t] = prima
	return valori


func _run() -> void:
	# (mai il ricordo vero di chi gioca su questa macchina)
	FotoNera.ricordo = "user://foto_nera_prova.cfg"
	DirAccess.remove_absolute(FotoNera.ricordo)
	var vicino := _partita(0.9)
	var nascosto := _partita(0.2)
	print("chi le sta vicino: ", vicino)
	print("chi si nasconde:   ", nascosto)
	_ok(absf(vicino[&"fiume"] - 0.40) < 0.01, "al fiume la barca si vede")
	_ok(nascosto[&"show"] >= 0.40, "anche chi si nasconde ha la barca prima dello show")
	_ok(vicino[&"finale"] == 1.0 and nascosto[&"finale"] == 1.0, "nel finale è finita per tutti")
	FotoNera.ricomincia()
	var n := FotoNera.monta(self)
	n.load_state({"sviluppo": 0.37, "tetto": 0.5})
	_ok(is_equal_approx(FotoNera.sviluppo(), 0.37) and is_equal_approx(n.save_state().sviluppo, 0.37), "si salva e si riprende")
	_ok(n.is_in_group(&"persist"), "entra nei checkpoint")
	n.free()
	var o := FotoNera.oggetto()
	_ok((o.get_node(^"Immagine") as MeshInstance3D).material_override == FotoNera.materiale(), "la foto in mano è quella dell'album")
	for t: StringName in [&"allora", &"senza", &"soglie"]:
		_ok(FotoNera.materiale().get_shader_parameter(t) != null, "texture %s" % t)
	o.free()
	# la seconda partita: solo dopo il finale, solo da una partita nuova, e chi continua quella vecchia tiene la sua
	FotoNera.ricomincia()
	_ok(not FotoNera.seconda(), "la prima volta è la prima foto")
	var prima := FotoNera.monta(self)
	var salvata := prima.save_state()
	FotoNera.finita()
	_ok(not FotoNera.seconda(), "non cambia sotto gli occhi alla fine")
	var uguale: Texture2D = FotoNera.materiale().get_shader_parameter(&"allora")
	FotoNera.ricomincia()
	_ok(FotoNera.seconda() and FotoNera.finiti() == 1, "ricominciando è un'altra")
	_ok(FotoNera.materiale().get_shader_parameter(&"allora") != uguale, "e l'immagine cambia")
	_ok(bool(prima.save_state().seconda), "si salva quale è")
	prima.load_state(salvata)
	_ok(not FotoNera.seconda(), "chi continua la vecchia partita tiene la sua")
	prima.free()
	DirAccess.remove_absolute(FotoNera.ricordo)
	FotoNera.ricomincia()
	print("test_foto_nera: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)
