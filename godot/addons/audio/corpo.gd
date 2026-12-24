extends Node
## Il tuo corpo: i passi che dicono su cosa cammini, l'acqua che ti asciuga addosso, il fiato. Figlio di Audio (Audio.corpo).
##
## I passi: la suola di gomma scelta il 30 ottobre, sotto il corpo del pavimento (metallo, grata, moquette, legno, vetroresina,
## gomma) e sopra l'acqua che hai sulle scarpe, che se ne va in 45 secondi. Il pavimento lo dice il segnale footstep del
## giocatore, o la meta «passo»/«superficie» sul pavimento, o la stanza (stanze.json).
## Il fiato: solo aria, mai voce, mai due uguali di fila. Fermo, dopo qualche secondo ti accorgi che c'è una persona che
## respira. Quando lei canta la firma lo trattieni, e finché non è finita non torna.
##
## La squadra mani può comandarlo: Audio.corpo.stato = &"calmo" | &"corsa" | &"paura" | &"trattiene" (&"" decide da sé), e
## Audio.corpo.bagnato = 1.0 quando ti bagni. Indietro: pavimenti = false, fiati = false.

## Un respiro è partito: dentro o fuori, e quanto dura (la nuvoletta nell'aria fredda).
signal fiato(fuori: bool, secondi: float)

const ASCIUGA := 45.0
const PAVIMENTI: Array[StringName] = [&"metallo", &"grata", &"moquette", &"legno", &"vetroresina", &"gomma"]
const PAUSE := {&"calmo": Vector2(0.25, 0.9), &"corsa": Vector2(0.02, 0.1), &"paura": Vector2(0.05, 0.3)}

var pavimenti := true
var fiati := true
var stato: StringName = &""
## Quanto sei bagnato (0-1).
var bagnato := 0.0
var _audio: Node
var _fatica := 0.0
var _fermo := 0.0
var _prossimo := 3.0
var _fuori := false
var _trattiene := false


func prepara(audio: Node) -> void:
	_audio = audio


func _g() -> Node3D:
	var g: Variant = _audio._giocatore
	return g as Node3D if is_instance_valid(g) and (g as Node3D).is_inside_tree() else null


## Un passo. Restituisce il nome del suono di base.
func passo(superficie: StringName, sul_bagnato: bool, forza: float) -> void:
	var db := linear_to_db(forza)
	var base := base_di(superficie, sul_bagnato)
	if superficie == &"acqua" or sul_bagnato:
		bagnato = maxf(bagnato, 1.0 if superficie == &"acqua" else 0.75)
	_audio.suona(base, null, db)
	var p := pavimento(superficie)
	if pavimenti and p != &"" and base != &"passo_acqua" and base != &"passo_scala":
		_audio.suona(StringName("pavimento_" + String(p)), null, db)
	if bagnato > 0.08 and base != &"passo_bagnato" and base != &"passo_acqua":
		_audio.suona(&"suola_bagnata", null, db + linear_to_db(bagnato))


## La suola: quella di sempre.
func base_di(superficie: StringName, sul_bagnato: bool) -> StringName:
	match superficie:
		&"acqua":
			return &"passo_acqua"
		&"scala":
			return &"passo_scala"
		&"metallo", &"lamiera", &"grata":
			return &"passo_metallo"
	if sul_bagnato or _audio.pavimento_bagnato or bool(_audio.stanze.stanza.get("acqua", false)) \
			or (_audio.stanze.nome == &"" and _audio._bagnato_scena):
		return &"passo_bagnato"
	return &"passo_piastrelle"


## Che cosa c'è sotto la suola (vuoto: piastrella, che è già dentro alla suola).
func pavimento(superficie: StringName) -> StringName:
	for s: StringName in [superficie, _audio.stanze.pavimento]:
		if s == &"lamiera":
			return &"metallo"
		if s == &"scivolo":
			return &"vetroresina"
		if s in PAVIMENTI:
			return s
	return &""


func aggiorna(delta: float) -> void:
	var g := _g()
	if g == null:
		return
	var suo: Variant = g.get(&"bagnato")
	if suo is float:
		bagnato = maxf(bagnato, suo)
	if _audio.sott_acqua:
		bagnato = 1.0
	bagnato = maxf(bagnato - delta / ASCIUGA, 0.0)
	var v: Variant = g.get(&"velocity")
	var corre: float = Vector2((v as Vector3).x, (v as Vector3).z).length() if v is Vector3 else 0.0
	_fatica = clampf(_fatica + (delta / 7.0 if corre > 4.4 else -delta / 14.0), 0.0, 1.0)
	_fermo = _fermo + delta if corre < 0.3 else 0.0
	if fiati:
		_respira(delta)


func _come() -> StringName:
	if stato != &"":
		return stato
	var r := get_node_or_null(^"/root/Regista")
	if r and float(r.get(&"paura")) > 0.6:
		return &"paura"
	return &"corsa" if _fatica > 0.45 else &"calmo"


func _respira(delta: float) -> void:
	var a: Node = _audio.acqua
	var zitto: bool = _audio.sott_acqua or _audio._morte or a.canta_la_firma() or _audio.in_silenzio() or stato == &"trattiene"
	if zitto:
		if not _trattiene and a.canta_la_firma():
			_audio.suona(&"fiato_trattiene")
		_trattiene = _trattiene or a.canta_la_firma() or stato == &"trattiene"
		_prossimo = 1.6
		return
	_prossimo -= delta
	if _prossimo > 0.0:
		return
	if _trattiene:
		_trattiene = false
		_audio.suona(&"fiato_lascia")
		fiato.emit(true, 1.7)
		_prossimo = 2.2
		_fuori = false
		return
	var come := _come()
	var nome := StringName("fiato_%s_%s" % [come, "fuori" if _fuori else "dentro"])
	# camminando non si sente: è fermandosi che ci trovi dentro una persona
	var db := lerpf(-14.0, 0.0, clampf(_fermo / 2.5, 0.0, 1.0)) if come == &"calmo" else lerpf(-7.0, 0.0, maxf(_fatica, 0.5 if come == &"paura" else 0.0))
	var p: Node = _audio.suona(nome, null, db)
	var dura := 1.5
	if p and p.get(&"stream"):
		dura = maxf((p.get(&"stream") as AudioStream).get_length(), 0.5) if not p.get(&"stream") is AudioStreamRandomizer \
				else {&"calmo": 1.8, &"corsa": 0.62, &"paura": 0.7}[come]
	fiato.emit(_fuori, dura)
	var pausa: Vector2 = PAUSE[come]
	_prossimo = dura + (randf_range(pausa.x, pausa.y) if _fuori else 0.05)
	_fuori = not _fuori
