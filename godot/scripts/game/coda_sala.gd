class_name CodaSala
extends RefCounted
## I pezzi grossi della sala si costruiscono uno per fotogramma, a schermo ancora nero, e non tutti nel fotogramma in cui entra.
## Chi costruisce scrive CodaSala.fai(self, _costruisci) dentro il suo _ready. Senza schermata di caricamento (i test, F9) la coda è
## spenta e il pezzo si fa subito, dov'era prima. Caricamento la accende, entra, la svuota ([method svuota]) e solo dopo schiarisce.
## Mentre si svuota l'albero è in pausa: nessuno fa un passo su una sala a metà.

static var attiva := false
static var _fila: Array = []     # [chi, cosa]
static var _poi: Array = []


static func fai(chi: Object, cosa: Callable) -> void:
	if attiva:
		_fila.append([chi, cosa])
	else:
		cosa.call()


## Al posto di call_deferred, per chi aspettava la zona finita: con la coda accesa, dopo tutti i pezzi in fila.
static func dopo(chi: Object, cosa: Callable) -> void:
	if attiva:
		_poi.append([chi, cosa])
	else:
		cosa.call_deferred()


## La sala [param l] entra in scena un ramo per fotogramma, poi si fanno i pezzi in fila. La radice entra vuota: i suoi pezzi e quelli
## che aspettano la zona finita vengono dopo quelli dei rami, come quando entrava intera (prima i figli, poi lei).
static func entra(albero: SceneTree, l: Node, ms := 6.0) -> void:
	attiva = true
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
	albero.root.add_child(l)
	albero.current_scene = l
	var fila := _fila.duplicate()
	var poi := _poi.duplicate()
	_fila.clear()
	_poi.clear()
	await albero.process_frame
	var t0 := Time.get_ticks_usec()
	for e: Array in rami:
		var r: Node = e[1]
		var t := Time.get_ticks_usec()
		(e[0] as Node).add_child(r)
		for v: Array in di_chi[r]:
			if is_instance_valid(v[0]) and is_instance_valid(v[1]) and (v[0] as Node).owner == null:
				(v[0] as Node).owner = v[1]
		if OS.has_environment("CODA_TEMPI") and Time.get_ticks_usec() - t > 3000:
			print("  ramo: %s %.0f ms" % [r.name, (Time.get_ticks_usec() - t) / 1000.0])
		if Time.get_ticks_usec() - t0 > ms * 1000.0:
			await albero.process_frame
			t0 = Time.get_ticks_usec()
	_fila.append_array(fila)
	_poi.append_array(poi)
	await svuota(albero, ms)


## Fa la fila, nell'ordine in cui è arrivata: per fotogramma i pezzi che stanno in [param ms], almeno uno. I pezzi possono metterne altri.
static func svuota(albero: SceneTree, ms := 12.0) -> void:
	var misura := OS.has_environment("CODA_TEMPI")
	while not _fila.is_empty() or not _poi.is_empty():
		if _fila.is_empty():
			_fila.append(_poi.pop_front())
		var t0 := Time.get_ticks_usec()
		while not _fila.is_empty() and Time.get_ticks_usec() - t0 < ms * 1000.0:
			var e: Array = _fila.pop_front()
			if is_instance_valid(e[0]) and (e[1] as Callable).is_valid():
				var t := Time.get_ticks_usec()
				(e[1] as Callable).call()
				if misura and Time.get_ticks_usec() - t > 3000:
					print("  coda: %s %.0f ms" % [e[1], (Time.get_ticks_usec() - t) / 1000.0])
		await albero.process_frame
	attiva = false
