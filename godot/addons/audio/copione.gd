extends Node
## I momenti chiave al decimo di secondo: un copione è una lista di istanti e azioni (copioni.json), con un orologio solo.
## Figlio di Audio. Si comincia insieme alla scena:
##
##   Audio.copione(&"pompe", {"altoparlanti": [a, b, c, d], "vasca": punto})     # i posti li dà chi fa la scena
##   Audio.copione(&"pompe", {}, 12.9)      # da metà (per i test, o se il giocatore salta)
##   Audio.ferma_copione(&"pompe")
##
## Le azioni: suona, sigla (da un secondo all'altro, da più altoparlanti: 3 ms di ritardo ogni metro), quadro, silenzio, rompi,
## pioggia, taglio (Hz, in tot secondi), scafo (l'accordo della nave), segna (solo un segnale, per la luce).
## Fermo in pausa. Un copione nuovo con lo stesso nome ricomincia.

const FILE := "res://addons/audio/copioni.json"
const SUONO_AL_SECONDO := 343.0
const Spartito := preload("res://addons/audio/spartito.gd")

## Ogni riga eseguita: il copione, l'azione (o il nome dato con «segna») e il suo istante.
signal istante(copione: StringName, cosa: StringName, t: float)
signal finito(copione: StringName)

var dati := {}
var in_corso := {}          # nome -> [tempo, indice, posti, lettori]
var _audio: Node
var _scafo: Array = []      # tre AudioLoop
var _taglio := 20000.0
var _taglio_tw: Tween


func prepara(audio: Node) -> void:
	_audio = audio
	process_mode = Node.PROCESS_MODE_PAUSABLE
	dati = JSON.parse_string(FileAccess.get_file_as_string(FILE))


func comincia(nome: StringName, posti := {}, da := 0.0) -> void:
	if not dati.has(String(nome)):
		push_warning("Audio: copione sconosciuto \"%s\"" % nome)
		return
	ferma(nome)
	var righe: Array = dati[String(nome)]
	var i := 0
	# (partendo da metà: valgono i quadri già accesi, non i suoni già passati)
	while i < righe.size() and float(righe[i]["t"]) < da:
		if righe[i]["fai"] in ["quadro", "pioggia", "taglio", "scafo"]:
			_fai(nome, righe[i], posti)
		i += 1
	in_corso[nome] = [da, i, posti, []]


func ferma(nome: StringName, dissolvenza := 0.4) -> void:
	if not in_corso.has(nome):
		return
	for p in in_corso[nome][3]:
		_audio.dissolvi(p, dissolvenza)
	in_corso.erase(nome)


func _process(delta: float) -> void:
	for nome: StringName in in_corso.keys():
		var c: Array = in_corso[nome]
		c[0] += delta
		var righe: Array = dati[String(nome)]
		while in_corso.has(nome) and c[1] < righe.size() and float(righe[c[1]]["t"]) <= c[0]:
			var r: Dictionary = righe[c[1]]
			c[1] += 1
			_fai(nome, r, c[2])
		if in_corso.has(nome) and c[1] >= righe.size() and c[0] > float(righe[-1]["t"]) + 0.1:
			in_corso.erase(nome)
			finito.emit(nome)


## Il posto con quel nome fra quelli dati da chi fa la scena: un Vector3, un Node3D, una lista; null se non c'è.
func _posto(r: Dictionary, posti: Dictionary) -> Variant:
	var d: Variant = posti.get(r.get("dove", ""))
	if d is Array:
		return d[0] if not (d as Array).is_empty() else null
	return d


func _fai(nome: StringName, r: Dictionary, posti: Dictionary) -> void:
	match r["fai"]:
		"suona":
			var tono := float(r.get("tono", 1.0))
			if r.has("nota"):
				tono = Spartito.tono(float(r["nota"]), int(r.get("campione", Spartito.CAMPIONE)))
			var p: Node = _audio.suona(StringName(r["nome"]), _posto(r, posti), float(r.get("db", 0.0)), tono)
			_tieni(nome, p)
			if r.has("bus") and p:
				p.set(&"bus", StringName(r["bus"]))
		"sigla":
			_sigla(nome, r, posti)
		"quadro":
			_audio.quadro(StringName(r["nome"]), float(r.get("in", 1.0)), bool(r.get("acceso", true)))
		"silenzio":
			_audio.silenzio(float(r["per"]), float(r.get("db", -70.0)), (r.get("salvo", []) as Array).map(func(b): return StringName(b)))
		"rompi":
			_audio.rompi_silenzio()
		"pioggia":
			_audio.nascosta.pioggia(float(r["db"]), float(r.get("in", 1.0)))
		"taglio":
			taglia(float(r["hz"]), float(r.get("in", 0.35)))
		"scafo":
			scafo(StringName(r["come"]), float(r.get("in", 3.0)))
	istante.emit(nome, StringName(r.get("nome", r["fai"])), float(r["t"]))


func _tieni(nome: StringName, p: Node) -> void:
	if p and in_corso.has(nome):
		in_corso[nome][3].append(p)


## La sigla dal secondo «da» al secondo «a» (32,98: strappata al posto del do), da ogni altoparlante, ognuno in ritardo di
## quanto è lontano.
func _sigla(nome: StringName, r: Dictionary, posti: Dictionary) -> void:
	var casse: Variant = posti.get(r.get("dove", "altoparlanti"))
	var lista: Array = casse if casse is Array else ([casse] if casse != null else [null])
	var da := float(r.get("da", 0.0))
	var a := float(r.get("a", 32.98))
	var orecchio: Vector3 = _audio.ascoltatore()
	for c: Variant in lista:
		var p: Node
		if c == null:
			p = _audio._prendi_2d(false, 3)
			p.set(&"volume_db", float(r.get("db", 0.0)))
		else:
			p = _audio._prendi_3d(3)
			p.set(&"global_position", c if c is Vector3 else (c as Node3D).global_position)
			p.set(&"unit_size", 9.0)
			p.set(&"max_distance", 90.0)
			p.set(&"volume_db", float(r.get("db", 0.0)) - 3.0 * log(lista.size()) / log(2.0))
		p.set(&"bus", &"Musica")
		p.set(&"stream", _audio.stream_di(StringName(r.get("quale", "sigla_pulita"))))
		p.set(&"pitch_scale", 1.0)
		var ritardo: float = orecchio.distance_to(p.get(&"global_position")) / SUONO_AL_SECONDO if c != null else 0.0
		_tieni(nome, p)
		var gettone: float = p.get_meta(&"partito", 0.0)
		var vivo := func() -> bool: return is_instance_valid(p) and float(p.get_meta(&"partito", -1.0)) == gettone
		get_tree().create_timer(maxf(ritardo, 0.001), false).timeout.connect(func() -> void:
			if vivo.call():
				_audio._avvia(p)
				if p.get(&"playing"):
					p.call(&"seek", da))
		get_tree().create_timer(ritardo + a - da, false).timeout.connect(func() -> void:
			if vivo.call():
				_audio.dissolvi(p, 0.03 if bool(r.get("strappata", false)) else 0.25))


## Il passa-basso del mondo (Hz): 600 sott'acqua, 20.000 aperto.
func taglia(hz: float, secondi := 0.35) -> void:
	if _taglio_tw:
		_taglio_tw.kill()
	_taglio_tw = create_tween()
	_taglio_tw.tween_method(func(x: float) -> void: _taglio = exp(x), log(_taglio), log(hz), maxf(secondi, 0.01))


func taglio() -> float:
	return _taglio


## Lo scafo intonato: &"appeso" (sol si re, da quando ripartono le pompe), &"risolto" (sol do mi, quando nello show suona il do),
## &"zitto". Il si sale al do e il re al mi scivolando.
func scafo(come: StringName, secondi := 3.0) -> void:
	if _scafo.is_empty() and come != &"zitto":
		for m in [43, 47, 50]:
			var l: AudioLoop = _audio.crea_loop_2d(&"nave_nota_loop", self, -4.0)
			if l == null:
				return
			l.salta(0.0, Spartito.tono(m, 43))
			_scafo.append(l)
	var note: Array = [43, 48, 52] if come == &"risolto" else [43, 47, 50]
	for i in _scafo.size():
		var l: AudioLoop = _scafo[i]
		l.rapidita_volume = 1.0 / maxf(secondi, 0.1)
		l.rapidita_tono = 3.0 / maxf(secondi, 0.1)
		l.volume = 0.0 if come == &"zitto" else 1.0
		l.tono = Spartito.tono(note[i], 43)
