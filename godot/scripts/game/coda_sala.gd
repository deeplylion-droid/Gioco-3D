class_name CodaSala
extends RefCounted
## I pezzi grossi della sala si costruiscono uno per fotogramma, a schermo ancora nero, e non tutti nel fotogramma in cui entra.
## Chi costruisce scrive CodaSala.fai(self, _costruisci) dentro il suo _ready. Senza schermata di caricamento (i test, F9) la coda è
## spenta e il pezzo si fa subito, dov'era prima. Caricamento la accende, entra, la svuota ([method svuota]) e solo dopo schiarisce.
## Mentre si svuota l'albero è in pausa: nessuno fa un passo su una sala a metà.

static var attiva := false
## Anche per «Continua» e per la rinascita dopo la presa (0.8.1): lo stato salvato si rimette in fondo alla fila, a sala finita, con
## l'albero ancora in pausa. Falso: la sala entra tutta in un fotogramma, come nella 0.8.0.
static var anche_ripartenze := true
## Quanto lavoro (ms) in un fotogramma ripartendo: fotogrammi più pieni che nella partita nuova, perché il nero non si allunghi.
const MS_RIPARTENZA := 70.0
static var _fila: Array = []     # [chi, cosa]
static var _poi: Array = []
static var _testa: Array = []    # quelli del pezzo in corso, da mettere davanti
## Il posto di ogni voce, come se la sala entrasse tutta insieme: un numero per ogni chiamata, e quelle fatte da dentro un pezzo stanno
## sotto il numero del pezzo. Chi aspettava la fine ([method dopo]) va in quest'ordine: lo stato salvato torna dopo gli stessi e prima
## degli stessi di quando i pezzi si facevano subito.
static var _conta := 0
static var _qui: Array = []


## I pezzi fatti e i rami che mancano, per la barra della schermata di caricamento.
static var _fatti := 0
static var _rami := 0


## Quanto è avanti l'ingresso, 0-1. I pezzi ne mettono in fila altri: può tornare indietro di poco.
static func avanzamento() -> float:
	return float(_fatti) / (_fatti + _rami + _fila.size() + _poi.size() + 1)


static func _posto() -> Array:
	_conta += 1
	return _qui + [_conta]


static func _prima(a: Array, b: Array) -> bool:
	for i in mini(a[2].size(), b[2].size()):
		if a[2][i] != b[2][i]:
			return a[2][i] < b[2][i]
	return a[2].size() < b[2].size()


static func fai(chi: Object, cosa: Callable) -> void:
	if attiva:
		_fila.append([chi, cosa, _posto()])
	else:
		cosa.call()


## I passi [param cose] di chi si sta costruendo dentro un pezzo: con la coda accesa vengono subito dopo quel pezzo, prima di tutto il
## resto (e i passi che nascono da loro, subito dopo di loro): l'ordine è quello di una chiamata dentro l'altra.
static func in_testa(chi: Object, cose: Array) -> void:
	if not attiva:
		for c: Callable in cose:
			c.call()
		return
	for c: Callable in cose:
		_testa.append([chi, c, _posto()])


## Come [method in_testa], per una costruzione che dura più fotogrammi (una funzione con degli await): il resto della fila la aspetta.
## Solo con la coda accesa.
static func in_testa_lunga(chi: Object, cosa: Callable) -> void:
	_testa.append([chi, cosa, _posto(), true])


## Al posto di call_deferred, per chi aspettava la zona finita: con la coda accesa, dopo tutti i pezzi in fila.
static func dopo(chi: Object, cosa: Callable) -> void:
	if attiva:
		_poi.append([chi, cosa, _posto()])
	else:
		cosa.call_deferred()


## Il fotogramma dopo l'ingresso della sala: per chi rimanda di uno perché vuole trovare tutto a posto, lo stato salvato compreso. Con la
## coda accesa ne passano tanti prima che lo sia.
static func finita(albero: SceneTree) -> void:
	await albero.process_frame
	while attiva:
		await albero.process_frame


## La sala [param l] entra in scena un ramo per fotogramma, poi si fanno i pezzi in fila. La radice entra vuota: i suoi pezzi e quelli
## che aspettano la zona finita vengono dopo quelli dei rami, come quando entrava intera (prima i figli, poi lei).
static func entra(albero: SceneTree, l: Node, ms := 3.0) -> void:
	attiva = true
	if l.has_method(&"prima_di_entrare"):
		l.call(&"prima_di_entrare")
	var t_stacca := Time.get_ticks_usec()
	# [padre, ramo]: i figli della sala, e per i rami che sono solo un raccoglitore (Sala, Gioco) i figli loro
	var rami: Array = []
	for r in l.get_children():
		rami.append([l, r])
		if r.get_script() == null and r.get_child_count() > 6 and r.scene_file_path == "":
			for f in r.get_children():
				rami.append([r, f])
	# (staccato, un ramo perde il proprietario dei suoi nodi: si rimette, se no owner e i nomi unici non valgono più)
	var di_chi := {}
	for e: Array in rami:
		di_chi[e[1]] = []
	for i in range(rami.size() - 1, -1, -1):
		var r: Node = rami[i][1]
		for n: Node in [r] + r.find_children("*", "", true, false):
			if n.owner:
				di_chi[r].append([n, n.owner])
				if not r.is_ancestor_of(n.owner) and n.owner != r:
					n.owner = null
		(rami[i][0] as Node).remove_child(r)
	if OS.has_environment("CODA_TEMPI"):
		print("  staccare %d rami: %.0f ms" % [rami.size(), (Time.get_ticks_usec() - t_stacca) / 1000.0])
	albero.root.add_child(l)
	albero.current_scene = l
	var fila := _fila.duplicate()
	var poi := _poi.duplicate()
	_fila.clear()
	_poi.clear()
	await albero.process_frame
	var t0 := Time.get_ticks_usec()
	_fatti = 0
	_rami = rami.size()
	for e: Array in rami:
		var r: Node = e[1]
		_fatti += 1
		_rami -= 1
		var t := Time.get_ticks_usec()
		(e[0] as Node).add_child(r)
		for v: Array in di_chi[r]:
			if is_instance_valid(v[0]) and is_instance_valid(v[1]) and (v[0] as Node).owner == null:
				(v[0] as Node).owner = v[1]
		if OS.has_environment("CODA_TEMPI") and Time.get_ticks_usec() - t > 3000:
			print("  ramo: %s %.0f ms" % [r.name, (Time.get_ticks_usec() - t) / 1000.0])
		if Time.get_ticks_usec() - t0 > ms * 1000.0:
			await _fotogramma(albero, "ramo %s" % r.name)
			t0 = Time.get_ticks_usec()
	for e: Array in fila + poi:
		(e[2] as Array)[0] += 1000000      # (la radice è pronta per ultima)
	_fila.append_array(fila)
	_poi.append_array(poi)
	await svuota(albero, ms, l)


## Per chi disegna qualcosa una volta sola (riscaldamenti, cubemap dell'acqua): ripartendo, aspetta che lo stato salvato sia tornato. A
## fila ancora in corso la sala è a metà e con le luci di prima del risveglio. Fuori dalle ripartenze non aspetta niente.
static func stato_tornato(albero: SceneTree) -> void:
	while attiva and _riparte(albero):
		await albero.process_frame


static func _riparte(albero: SceneTree) -> bool:
	return bool(albero.root.get_node(^"GameState").call(&"is_restoring"))


## Le sonde dei riflessi si riprendono una volta sola, appena entrano: con la sala a pezzi, in una partita nuova come ripartendo, potevano
## riprenderla a metà. Spostate di un millimetro si rifanno, con tutto al suo posto e le luci giuste, a schermo ancora nero.
static func _rifai_sonde(l: Node) -> void:
	if not is_instance_valid(l):
		return
	for s: ReflectionProbe in l.find_children("*", "ReflectionProbe", true, false):
		if s.update_mode == ReflectionProbe.UPDATE_ONCE:
			s.position.y += 0.001


## Fa la fila, nell'ordine in cui è arrivata: per fotogramma i pezzi che stanno in [param ms], almeno uno. I pezzi possono metterne altri.
static func svuota(albero: SceneTree, ms := 12.0, sala: Node = null) -> void:
	var misura := OS.has_environment("CODA_TEMPI")
	var in_fondo := false
	while not _fila.is_empty() or not _poi.is_empty():
		var t0 := Time.get_ticks_usec()
		while not (_fila.is_empty() and _poi.is_empty()) and Time.get_ticks_usec() - t0 < ms * 1000.0:
			var e: Array
			if _fila.is_empty():
				if not in_fondo:
					in_fondo = true
					_poi.sort_custom(_prima)
				e = _poi.pop_front()
				_qui = []       # (quelli che nascono da adesso vanno in coda, come un call_deferred dentro l'altro)
			else:
				e = _fila.pop_front()
				_qui = [] if in_fondo else e[2]
			_fatti += 1
			if is_instance_valid(e[0]) and (e[1] as Callable).is_valid():
				var t := Time.get_ticks_usec()
				if e.size() > 3:
					await (e[1] as Callable).call()
					t0 = Time.get_ticks_usec()
				else:
					(e[1] as Callable).call()
				_qui = []
				if not _testa.is_empty():
					_fila = _testa + _fila
					_testa = []
				if misura and Time.get_ticks_usec() - t > 3000:
					print("  coda: %s %.0f ms" % [e[1], (Time.get_ticks_usec() - t) / 1000.0])
		await _fotogramma(albero, "coda")
	if sala:
		_rifai_sonde(sala)
	# (si finisce all'inizio di un passo di fisica: chi toglie la pausa da qui fa muovere prima i corpi e poi la camera, come in ogni
	# fotogramma. Da un fotogramma di disegno, il primo sguardo era ancora da dove il giocatore stava prima di tornare al suo checkpoint)
	await albero.physics_frame
	attiva = false


## Il fotogramma dopo. Con CODA_TEMPI dice quanto è durato il giro del motore, fuori dai pezzi: le chiamate rimandate, la fisica.
static func _fotogramma(albero: SceneTree, dopo_di: String) -> void:
	var t := Time.get_ticks_usec()
	await albero.process_frame
	if OS.has_environment("CODA_TEMPI") and Time.get_ticks_usec() - t > 3000:
		print("  giro del motore dopo %s: %.0f ms" % [dopo_di, (Time.get_ticks_usec() - t) / 1000.0])
