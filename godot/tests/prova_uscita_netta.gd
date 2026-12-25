extends Node
## Un gioco che si chiude di netto (Game.uscita_netta) subito dopo aver cambiato volume, campo visivo e tempo di gioco. La
## lancia test_uscita_netta.gd, che poi guarda cosa è rimasto sul disco. Modi: netta, normale, riavvio (l'avvio sicuro
## vuole ripartire: la chiusura deve restare quella normale).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var modo := OS.get_cmdline_user_args()[1]
	Game.forza_uscita_netta = modo != "normale"
	AvvioSicuro.forza = true
	AvvioSicuro.all_avvio()
	print("segno: %s" % FileAccess.file_exists(AvvioSicuro.SEGNO))
	Audio.salva_su_disco = true
	Grafica.salva_su_disco = true
	GameState.save_to_disk = true
	GameState.snapshot = {"checkpoint": "prova", "objects": {}, "player": {}}
	GameState.tempo_gioco = 1234.0
	if modo == "riavvio":
		OS.set_restart_on_exit(true, ["--version"])
	for i in 5:
		await get_tree().process_frame
	Audio.imposta_volume("musica", 0.37)
	Grafica.imposta("fov", 97.0)
	print("USCITA")
	Game.esci()
