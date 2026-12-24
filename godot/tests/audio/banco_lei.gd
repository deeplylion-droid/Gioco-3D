extends "res://tests/audio/banco_suono.gd"
## Il banco di lei: la firma vera a 6 metri e a uno, il silenzio, il colpo; poi la sala con la pioggia, il mare che trattiene il
## fiato e la voce che c'era già. Registrato dal Master, lo giudica assets_src/audio/misura_banco.py --lei.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/audio/banco_lei.gd    (circa 45 s, SENZA --fixed-fps)


class LeiFinta extends Node3D:
	signal fase_cambiata(fase: int)
	enum Fase { LONTANA, ARRIVA, SPEGNE, SILENZIO, ESCE, SU, PRESA, SCENDE, CALMA }
	var fase := Fase.LONTANA
	var fase_canto: StringName = &"lontana"
	var vicinanza := 0.0
	var pelo := NAN
	var punto_luce := Vector3.ZERO
	var punti_uscita: Array[Node3D] = []
	var avviso := 3.5
	var spegnimento := 1.0
	var silenzio := 0.5

	func metti(f: Fase, c: StringName) -> void:
		fase = f
		fase_canto = c
		vicinanza = 0.0 if f in [Fase.LONTANA, Fase.CALMA] else 0.9
		fase_cambiata.emit(f)


func _run() -> void:
	AudioLoop.forza_riproduzione(true)
	Audio.salva_su_disco = false
	Audio.ripristina_volumi()
	Audio.corpo.fiati = false
	_costruisci()
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	Nave.attiva = true
	Nave.onde_grandi = false
	Audio.respiro.attivo = false
	Audio.eventi_casuali = false
	await _stanza("pozzo")
	var lei := LeiFinta.new()
	_mondo.add_child(lei)
	lei.add_to_group(&"lei_nell_acqua")
	lei.punti_uscita = [lei]
	await _aspetta(3.0)
	_rec = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, _rec)
	_rec.set_recording_active(true)
	_inizio = Time.get_ticks_usec()
	await _segna("fondo", 2.0)
	for d: Array in [["lontana", 6.0], ["vicina", 1.2]]:
		lei.global_position = _cam.global_position + Vector3(0, 0, -float(d[1]))
		lei.punto_luce = lei.global_position
		await _aspetta(0.3)
		lei.metti(LeiFinta.Fase.ARRIVA, &"arriva")
		await _segna("firma_" + String(d[0]), 2.0)
		lei.metti(LeiFinta.Fase.SPEGNE, &"spegne")
		await _segna("spegne_" + String(d[0]), 1.0)
		lei.metti(LeiFinta.Fase.SILENZIO, &"silenzio")
		await _aspetta(0.13)
		await _segna("silenzio_" + String(d[0]), 0.32)
		await _aspetta(0.05)
		lei.metti(LeiFinta.Fase.ESCE, &"fuori")
		Audio.suona(&"lei_mano", lei.global_position + Vector3(0, -0.5, 0.2))
		await _segna("mano_" + String(d[0]), 0.7)
		lei.metti(LeiFinta.Fase.CALMA, &"ferma")
		await _aspetta(3.0)
	lei.queue_free()
	await _stanza("sala")
	await _aspetta(3.0)
	await _segna("pioggia", 2.0)
	Nave.trattieni(4.6)
	await _aspetta(0.6)
	await _segna("niente", 0.35)
	await _aspetta(0.3)
	await _segna("voce", 3.1)
	await _aspetta(0.3)
	await _segna("ricade", 1.2)
	var durata := (Time.get_ticks_usec() - _inizio) / 1.0e6
	_rec.set_recording_active(false)
	_rec.get_recording().save_to_wav(CARTELLA + "/lei.wav")
	var f := FileAccess.open(CARTELLA + "/lei.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"segni": _segni, "durata": durata, "generale_db": AudioServer.get_bus_volume_db(0)}))
	f.close()
	print("BANCO DI LEI in ", durata, " s")
	Audio.ferma_tutto()
	await _aspetta(0.3)
	get_tree().quit()
