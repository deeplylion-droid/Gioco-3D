extends Node
## Chi dirige il volume di tutto: i bus, i quadri, il silenzio. Figlio dell'autoload Audio (Audio.missaggio).
##
##   Master <- Mondo <- Ambiente <- Fondo (pioggia, vento, tuono), Nave (scafo, gemiti)
##                   <- Effetti (le cose della stanza), Lei, Bimbi, Corpo, Zaino, Musica
##   Master <- Testa (quello che suona dentro la tua testa: cuore, fischio, morso), Interfaccia
##
## Ogni bus ha in coda un AudioEffectAmplify, l'unica manopola che si sfuma: il volume del bus è il cursore delle opzioni e si
## tocca solo quando lo tocca il giocatore (mosso a ogni fotogramma lascia gradini che si sentono).
## I livelli e i quadri sono righe di missaggio.json. Un quadro si chiede per nome: Audio.quadro(&"ascolto", 1.5), e si
## lascia con Audio.quadro(&"ascolto", 1.5, false). Più quadri insieme si sommano.
##
## Tornare al suono della 0.6.1: attivo = false prima che nasca (o --audio-vecchio sulla riga di comando).

const FILE := "res://addons/audio/missaggio.json"
## Bus nuovo -> dove manda.
const NUOVI := {&"Fondo": &"Ambiente", &"Nave": &"Ambiente", &"Lei": &"Mondo", &"Bimbi": &"Mondo", &"Corpo": &"Mondo",
	&"Zaino": &"Mondo", &"Testa": &"Master"}
## I bus nuovi che seguono il cursore «Effetti».
const COME_EFFETTI: Array[StringName] = [&"Lei", &"Bimbi", &"Corpo", &"Zaino", &"Testa"]
const MANOPOLE: Array[StringName] = [&"Fondo", &"Nave", &"Effetti", &"Lei", &"Bimbi", &"Corpo", &"Zaino", &"Musica",
	&"Testa", &"Interfaccia"]
## Con riverbero della stanza.
const CON_STANZA: Array[StringName] = [&"Effetti", &"Lei", &"Bimbi", &"Corpo"]
## Chi tace nel silenzio: tutto il mondo. (Testa e Interfaccia no: il cuore è tuo.)
const TACE: Array[StringName] = [&"Fondo", &"Nave", &"Effetti", &"Lei", &"Bimbi", &"Corpo", &"Zaino", &"Musica"]
## Un silenzio più lungo di così è un respiro, non un colpo in arrivo: il tuo corpo resta, se no sembra un guasto.
const SILENZIO_LUNGO := 1.2
const ATTACCO := 0.12
## Il fondo ritorna piano, il resto subito: il colpo che rompe il silenzio deve arrivare intero.
const RITORNO := {&"Fondo": 3.0, &"Nave": 4.0, &"Musica": 1.0}
## Chi non si ruba mai quando i lettori finiscono: più alto, più prezioso.
const PRIORITA := {&"Lei": 3, &"Bimbi": 3, &"Corpo": 3, &"Testa": 3, &"Zaino": 2, &"Musica": 2}

var dati := {}
var _manopola := {}        # bus -> AudioEffectAmplify
var _riverbero := {}       # bus -> AudioEffectReverb
var _quadri := {}          # nome -> [peso adesso, peso voluto, velocità]
## Di quanto il Regista vuole abbassati il fondo e la nave (dB): ci si arriva a 2 dB al secondo, senza accorgersene.
var fondi_voluti := 0.0
var _fondi := 0.0
var _sil := {}             # bus -> dB adesso
var _sil_t := 0.0
var _sil_db := 0.0
var _sil_attacco := ATTACCO
var _sil_salvo: Array = []
var _asciutto := {}        # bus -> dB del riverbero adesso
var _comp: AudioEffectCompressor
var _base := {}
var _valori := {}          # nome del quadro -> bus (o taglio, riverbero) -> valore
var _dove := {}            # nome del suono -> bus


func prepara(audio: Node) -> void:
	dati = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for b in MANOPOLE:
		_base[b] = float(dati["base"].get(String(b), 0.0))
	# (le chiavi già pronte: si leggono a ogni fotogramma)
	for n: String in dati["quadri"]:
		var q := {}
		for k: String in dati["quadri"][n]:
			q[StringName(k)] = float(dati["quadri"][n][k])
		_valori[StringName(n)] = q
	for b in NUOVI:
		audio.call(&"_assicura_bus", b, NUOVI[b])
	for b in MANOPOLE:
		var i := AudioServer.get_bus_index(b)
		if i < 0:
			continue
		if b in CON_STANZA:
			var r := audio.call(&"_effetto", i, "AudioEffectReverb") as AudioEffectReverb
			if r == null:
				r = AudioEffectReverb.new()
				AudioServer.add_bus_effect(i, r)
			r.spread = 0.85
			r.dry = 1.0
			r.predelay_msec = 24.0
			r.predelay_feedback = 0.0
			_riverbero[b] = r
		var a := audio.call(&"_effetto", i, "AudioEffectAmplify") as AudioEffectAmplify
		if a == null:
			a = AudioEffectAmplify.new()
			AudioServer.add_bus_effect(i, a)
		a.volume_db = base(b)
		_manopola[b] = a
		_sil[b] = 0.0
	_comp = AudioEffectCompressor.new()
	_comp.attack_us = 1500.0
	_comp.release_ms = 260.0
	var m := AudioServer.get_bus_index(&"Mondo")
	AudioServer.add_bus_effect(m, _comp)
	AudioServer.set_bus_effect_enabled(m, AudioServer.get_bus_effect_count(m) - 1, false)


func base(bus: StringName) -> float:
	return _base.get(bus, 0.0)


## Il bus di un suono: dal nome (il prefisso più lungo in dove_nome), dalla cartella, o quello che chiede chi lo suona.
func bus_di(nome: StringName, cartella: String, chiesto: StringName) -> StringName:
	if _dove.has(nome):
		return _dove[nome]
	var b := chiesto
	var lungo := 0
	for k: String in dati["dove_nome"]:
		if String(nome).begins_with(k) and k.length() > lungo:
			lungo = k.length()
			b = StringName(dati["dove_nome"][k])
	if lungo == 0 and dati["dove"].has(cartella):
		b = StringName(dati["dove"][cartella])
	_dove[nome] = b
	return b


# --- i quadri --------------------------------------------------------------------------------

func quadro(nome: StringName, secondi := 1.0, acceso := true) -> void:
	if not dati["quadri"].has(String(nome)):
		push_warning("Audio: quadro sconosciuto \"%s\"" % nome)
		return
	var q: Array = _quadri.get(nome, [0.0, 0.0, 1.0])
	q[1] = 1.0 if acceso else 0.0
	q[2] = 1.0 / maxf(secondi, 0.01)
	_quadri[nome] = q


## Un quadro a metà: [param quanto] da 0 a 1, per chi lo muove con una distanza (la bolla sorda di lei).
func quanto(nome: StringName, peso: float, secondi := 1.5) -> void:
	quadro(nome, secondi, true)
	_quadri[nome][1] = clampf(peso, 0.0, 1.0)


func ha_quadro(nome: StringName) -> bool:
	return _quadri.has(nome) and float(_quadri[nome][1]) > 0.0


## Il taglio (Hz) che chiedono i quadri adesso.
func taglio() -> float:
	var t := 20000.0
	for n in _quadri:
		var q: Dictionary = _valori[n]
		if q.has(&"taglio"):
			t = minf(t, exp(lerpf(log(20000.0), log(float(q[&"taglio"])), float(_quadri[n][0]))))
	return t


# --- il silenzio -----------------------------------------------------------------------------

func silenzio(secondi: float, db: float, salvo: Array, attacco := ATTACCO) -> void:
	_sil_attacco = attacco
	_sil_db = minf(_sil_db, db) if _sil_t > 0.0 else db
	_sil_t = maxf(_sil_t, secondi)
	_sil_salvo = salvo.duplicate()
	if secondi > SILENZIO_LUNGO:
		_sil_salvo.append_array([&"Corpo", &"Zaino"])


## Il silenzio finisce adesso (il colpo).
## Con [param tutto] torna subito anche il fondo (il mare che ricade).
func rompi(tutto := false) -> void:
	_sil_t = 0.0
	if tutto:
		for b in _sil:
			_sil[b] = 0.0


func in_silenzio() -> bool:
	return _sil_t > 0.0


## Quanto è sceso adesso un bus rispetto al suo livello, in dB (per i test e per chi vuole seguirlo).
func livello(bus: StringName) -> float:
	return (_manopola[bus] as AudioEffectAmplify).volume_db - base(bus) if _manopola.has(bus) else 0.0


func aggiorna(delta: float, in_pausa: bool) -> void:
	for n in _quadri.keys():
		var q: Array = _quadri[n]
		q[0] = move_toward(q[0], q[1], q[2] * delta)
		if q[0] <= 0.0 and q[1] <= 0.0:
			_quadri.erase(n)
	if not in_pausa:
		_sil_t = maxf(0.0, _sil_t - delta)
	if not in_pausa:
		_fondi = move_toward(_fondi, fondi_voluti, 2.0 * delta)
	for b: StringName in _manopola:
		var db := base(b) + (_fondi if b == &"Fondo" or b == &"Nave" else 0.0)
		for n in _quadri:
			db += float(_valori[n].get(b, 0.0)) * float(_quadri[n][0])
		if b in TACE:
			var meta := _sil_db if _sil_t > 0.0 and not b in _sil_salvo else 0.0
			var passo := absf(_sil_db) * delta / (_sil_attacco if meta < _sil[b] else float(RITORNO.get(b, 0.02)))
			_sil[b] = move_toward(_sil[b], meta, maxf(passo, 0.001))
			db += _sil[b]
		var a: AudioEffectAmplify = _manopola[b]
		db = clampf(db, -80.0, 12.0)
		if absf(a.volume_db - db) > 0.02:
			a.volume_db = db


# --- la stanza -------------------------------------------------------------------------------

## Quanti dB tolgono i quadri al riverbero (la bolla sorda, l'anello sul mare).
func asciutto() -> float:
	var d := 0.0
	for n in _quadri:
		d += float(_valori[n].get(&"riverbero", 0.0)) * float(_quadri[n][0])
	return d


## La stanza in cui è chi ascolta: coda e bagnato, a piccoli passi (chi la muove è Stanze, venti volte al secondo).
func stanza(coda: float, brillante: float, bagnato: float, per_bus: Dictionary) -> void:
	for b in _riverbero:
		var r: AudioEffectReverb = _riverbero[b]
		if absf(r.room_size - coda) > 0.004:
			r.room_size = coda
		if absf(r.damping - brillante) > 0.01:
			r.damping = brillante
		var w := clampf(bagnato * db_to_linear(asciutto() + float(per_bus.get(b, 0.0))), 0.0, 1.0)
		if absf(r.wet - w) > 0.002:
			r.wet = move_toward(r.wet, w, 0.02)


# --- come si ascolta -------------------------------------------------------------------------

## &"cuffie" tutta la dinamica, &"casse" il piano più su e il forte più giù, &"notte" quasi niente fra i due.
func ascolto(modo: StringName, colpi_attenuati: bool) -> void:
	quadro(&"casse", 0.5, modo == &"casse")
	quadro(&"notte", 0.5, modo == &"notte")
	var m := AudioServer.get_bus_index(&"Mondo")
	for k in AudioServer.get_bus_effect_count(m):
		if AudioServer.get_bus_effect(m, k) == _comp:
			AudioServer.set_bus_effect_enabled(m, k, modo != &"cuffie")
	_comp.threshold = -22.0 if modo == &"casse" else -34.0
	_comp.ratio = 2.0 if modo == &"casse" else 4.0
	_comp.gain = 0.0 if modo == &"casse" else 3.0
	for k in AudioServer.get_bus_effect_count(0):
		var l := AudioServer.get_bus_effect(0, k)
		if l.is_class("AudioEffectHardLimiter"):
			l.set(&"ceiling_db", -14.0 if colpi_attenuati else (-8.0 if modo == &"notte" else -0.5))
