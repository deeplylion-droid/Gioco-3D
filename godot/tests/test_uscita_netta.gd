extends Node
## La chiusura di netto del gioco esportato (Game.uscita_netta): il processo finisce subito, senza la pulizia del motore, e
## sul disco c'è già tutto: il volume e il campo visivo cambiati un attimo prima, il salvataggio col tempo di gioco, e il
## segno della sessione aperta tolto (se no all'avvio dopo il gioco crede di essersi chiuso male). Con la chiusura
## normale, e quando il gioco deve ripartire da solo, si esce come sempre, con 0. Dati utente vuoti e a parte ogni volta.

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	check(not Game.call(&"_esce_di_netto", 0), "nei test si esce come sempre")
	var nome := String(ProjectSettings.get_setting("application/config/name"))
	for modo in ["netta", "normale", "riavvio"]:
		print(modo)
		var dati := OS.get_cache_dir().path_join("prova_uscita_netta_%d_%s" % [OS.get_process_id(), modo])
		DirAccess.make_dir_recursive_absolute(dati)
		var uscita := []
		var codice := OS.execute("env", ["XDG_DATA_HOME=" + dati, "timeout", "60", OS.get_executable_path(), "--headless", "--path",
				ProjectSettings.globalize_path("res://"), "--script", "res://tests/run.gd", "--", "res://tests/prova_uscita_netta.gd", modo], uscita, true)
		var testo := "".join(uscita)
		check(testo.contains("segno: true") and testo.contains("USCITA"), "il gioco è partito, col segno della sessione, ed è uscito")
		# (di netto su Linux è un SIGKILL, 137; su Windows TerminateProcess con 0)
		check(codice == (137 if modo == "netta" else 0), "codice d'uscita %d" % codice)
		var u := dati.path_join("godot/app_userdata").path_join(nome)
		var cfg := ConfigFile.new()
		check(cfg.load(u.path_join("settings.cfg")) == OK, "le impostazioni sono sul disco")
		check(is_equal_approx(float(cfg.get_value("audio", "musica", -1.0)), 0.37), "il volume cambiato un attimo prima (%s)" % cfg.get_value("audio", "musica", -1.0))
		check(is_equal_approx(float(cfg.get_value("grafica", "fov", -1.0)), 97.0), "il campo visivo cambiato un attimo prima (%s)" % cfg.get_value("grafica", "fov", -1.0))
		var salvato: Variant = JSON.parse_string(FileAccess.get_file_as_string(u.path_join("salvataggio.json")))
		check(salvato is Dictionary and is_equal_approx(float(salvato.get("tempo_gioco", 0.0)), 1234.0), "il salvataggio è intero, col tempo di gioco")
		check(not FileAccess.file_exists(u.path_join("sessione_aperta")), "all'avvio dopo non risulta chiuso male")
		if _ko > 0:
			print(testo.right(1500))
		OS.move_to_trash(dati) if OS.get_name() == "Windows" else OS.execute("rm", ["-r", dati])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
