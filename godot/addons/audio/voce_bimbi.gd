extends Node
## I bambini: non piangono, non gridano, non parlano, mai. Figlio di Audio (Audio.bimbi).
##
##   Audio.bimbi.nocche(dove)            tre colpetti su ceramica: «vieni». Dicono sempre il vero: solo dalla parte giusta.
##   Audio.bimbi.pastello(dove, 20.0)    dietro un muro un pastello gratta. Ti fermi, si ferma. Un passo, una riga.
##   Audio.bimbi.risatina(dove)          sotto il secondo, al massimo una ogni sei minuti (se no falso, e non parte)
##   Audio.bimbi.acqua_nel_cubo(testa)   quando il cubo inclina la testa
## E i quattro col costume fanno lo stesso passo nello stesso istante: quattro_passi([p1, p2, p3, p4]).

const RISATA_OGNI := 360.0

var _audio: Node
var _orologio := 0.0
var _risata := -INF
var _pastelli: Array = []       # [posto, secondi rimasti, prossima riga]
## Quante righe ha fatto il pastello (per i test).
var righe := 0


func prepara(audio: Node) -> void:
	_audio = audio


func nocche(dove: Variant) -> Node:
	return _audio.suona(&"bimbo_nocche", dove)


func risatina(dove: Variant) -> bool:
	if _orologio - _risata < RISATA_OGNI:
		return false
	_risata = _orologio
	_audio.suona(&"bimbo_risatina", dove)
	return true


func pastello(dove: Vector3, secondi := 20.0) -> void:
	_pastelli.append([dove, secondi, 0.4])


func acqua_nel_cubo(dove: Variant) -> Node:
	return _audio.suona_limitato("cubo", 0.8, &"cubo_acqua", dove)


func quattro_passi(piedi: Array) -> void:
	for p in piedi:
		_audio.suona(&"passo_scalzo", p, 0.0)


func aggiorna(delta: float) -> void:
	_orologio += delta
	var g: Variant = _audio._giocatore
	var v: Variant = (g as Node).get(&"velocity") if is_instance_valid(g) else null
	var cammina: bool = v is Vector3 and Vector2(v.x, v.z).length() > 0.5
	for i in range(_pastelli.size() - 1, -1, -1):
		var p: Array = _pastelli[i]
		p[1] -= delta
		if cammina:
			p[2] -= delta
			if p[2] <= 0.0:
				_audio.suona(&"bimbo_pastello", p[0])
				righe += 1
				p[2] = randf_range(1.5, 2.3)
		else:
			p[2] = randf_range(0.35, 0.7)      # (riparte un attimo dopo di te: è lui che ascolta)
		if p[1] <= 0.0:
			_pastelli.remove_at(i)
