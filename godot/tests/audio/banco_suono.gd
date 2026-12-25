extends Node
## Il banco del suono: l'audio vero del gioco in stanze finte (una scatola col nome del pavimento vero basta: Stanze guarda
## quello), registrato dal Master in tempo reale, senza schermo e senza casse. Scrive user://banco/<nome>.wav e segni.json, che
## assets_src/audio/misura_banco.py misura e giudica.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/audio/banco_suono.gd    (circa 55 s, SENZA --fixed-fps)
##      python assets_src/audio/misura_banco.py

const CARTELLA := "user://banco"
const POSTI := {"sala": "Sala/pavimento", "pompe": "SalaPompe/pavimento", "docce": "Docce/pavimento",
	"infermeria": "Risalita/Infermeria/Collisioni", "pozzo": "CameraOnde/pavimento", "stanzino": "Ambienti/Stanzino/pav"}

var _mondo: Node3D
var _g: Node3D
var _cam: Camera3D
var _rec: AudioEffectRecord
var _inizio := 0
var _segni := []
var _posto := {}


func _ready() -> void:
	_run.call_deferred()


func _aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _segna(nome: String, secondi: float) -> void:
	var t := (Time.get_ticks_usec() - _inizio) / 1.0e6
	await _aspetta(secondi)
	_segni.append([nome, t, (Time.get_ticks_usec() - _inizio) / 1.0e6])


func _stanza(nome: String) -> void:
	_g.global_position = _posto[nome]
	_cam.global_position = _posto[nome] + Vector3.UP * 1.65
	await _aspetta(0.3)
	Audio.stanze.entra(StringName(nome))


func _costruisci() -> void:
	_mondo = Node3D.new()
	_mondo.name = "Mondo"
	get_tree().root.add_child(_mondo)
	get_tree().current_scene = _mondo
	var k := 0
	for nome: String in POSTI:
		var n: Node = _mondo
		for pezzo in String(POSTI[nome]).get_base_dir().split("/"):
			var f := n.get_node_or_null(NodePath(pezzo))
			if f == null:
				f = Node3D.new()
				f.name = pezzo
				n.add_child(f)
			n = f
		var corpo := StaticBody3D.new()
		corpo.name = String(POSTI[nome]).get_file()
		var dove := Vector3(k * 60.0, 0, 0)
		# pavimento, soffitto e quattro pareti, a 6 m
		for l: Array in [[Vector3(0, -0.1, 0), Vector3(12, 0.2, 12)], [Vector3(0, 4.1, 0), Vector3(12, 0.2, 12)],
				[Vector3(6.1, 2, 0), Vector3(0.2, 4, 12)], [Vector3(-6.1, 2, 0), Vector3(0.2, 4, 12)],
				[Vector3(0, 2, 6.1), Vector3(12, 4, 0.2)], [Vector3(0, 2, -6.1), Vector3(12, 4, 0.2)]]:
			var c := CollisionShape3D.new()
			c.shape = BoxShape3D.new()
			c.shape.size = l[1]
			c.position = l[0]
			corpo.add_child(c)
		n.add_child(corpo)
		corpo.global_position = dove
		_posto[nome] = dove
		k += 1
	_g = Node3D.new()
	_mondo.add_child(_g)
	_cam = Camera3D.new()
	_mondo.add_child(_cam)
	_cam.make_current()
	Audio._giocatore = _g
	var t := Tempesta.new()
	_mondo.add_child(t)
	t.set_process(false)       # (niente tuoni a caso nella misura)


func _run() -> void:
	AudioLoop.forza_riproduzione(true)
	Audio.salva_su_disco = false
	Audio.ripristina_volumi()
	Audio.corpo.fiati = false      # (qui si misurano le stanze: il fiato riempirebbe le code)
	_costruisci()
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	_rec = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, _rec)
	Nave.attiva = false
	await _stanza("pozzo")
	await _aspetta(4.0)
	_rec.set_recording_active(true)
	_inizio = Time.get_ticks_usec()
	await _segna("fermo", 6.0)
	for i in 10:
		Audio.suona(&"passo_metallo", null, linear_to_db(0.85))
		await _segna("passi", 0.42)
	Audio.suona(&"lei_canto_prima_lontano")
	await _segna("lei_lontana", 6.0)
	Audio.silenzio(0.5)
	await _aspetta(0.13)
	await _segna("silenzio", 0.3)
	await _aspetta(0.05)
	Audio.rompi_silenzio()
	Audio.suona(&"lei_insegue_grata", _cam.global_position + Vector3(0, -1, -1.4))
	await _segna("mano", 0.7)
	Audio.ferma_tutto()
	await _stanza("sala")
	await _aspetta(3.0)
	await _segna("sala", 6.0)
	await _stanza("infermeria")
	await _aspetta(3.0)
	await _segna("infermeria", 4.0)
	# le stanze, a fondi spenti: lo stesso colpo secco (una variante sola)
	Audio._stream_cache[&"neon_clic"] = load("res://audio/effetti/neon_clic_01.ogg")
	for l in Audio._fondi.values():
		l.volume_db_base = -80.0
	for nome in ["sala", "pompe", "docce", "infermeria", "stanzino"]:
		await _stanza(nome)
		await _aspetta(1.2)
		Audio.suona(&"neon_clic", _cam.global_position + Vector3(0, 0, -1.2), 24.0)
		await _segna("coda_" + nome, 3.4)
	# lo stesso colpo davanti, alle spalle, dietro un muro
	await _stanza("stanzino")
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	var b := PackedByteArray()
	b.resize(26000 * 2)
	for i in 26000:
		b.encode_s16(i * 2, randi_range(-9000, 9000))
	w.data = b
	Audio._stream_cache[&"neon_clic"] = w
	await _aspetta(0.7)
	for c: Array in [["davanti", Vector3(0, 0, -4)], ["spalle", Vector3(0, 0, 4)], ["muro", Vector3(0, 0, -8)]]:
		Audio.suona(&"neon_clic", _cam.global_position + c[1], 10.0)
		await _segna("lato_" + String(c[0]), 0.8)
	var durata := (Time.get_ticks_usec() - _inizio) / 1.0e6
	_rec.set_recording_active(false)
	_rec.get_recording().save_to_wav(CARTELLA + "/banco.wav")
	var f := FileAccess.open(CARTELLA + "/segni.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"segni": _segni, "durata": durata, "generale_db": AudioServer.get_bus_volume_db(0)}))
	f.close()
	print("BANCO ", ProjectSettings.globalize_path(CARTELLA), " in ", _segni[-1][2], " s")
	Audio.ferma_tutto()
	await _aspetta(0.3)
	get_tree().quit()
