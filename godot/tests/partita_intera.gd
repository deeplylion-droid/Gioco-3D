extends Node
## La partita intera, minuto per minuto: quante volte la si vede, quanto si aspetta, quando si respira. Tre giocatori
## finti, cento partite l'uno, coi minuti e la tensione voluta di assets/regia/curva.json, la mente vera (CervelloLei) nelle
## zone dove comanda lei e gli incontri scritti da assets/lei/incontri.json (i secondi in cui la si vede sono stime delle
## squadre: cambiarli lì). Scrive un CSV per il grafico (tools/mente/grafico_tensione.py) e controlla i tetti.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/partita_intera.gd [uscita.csv] [partite]

const BANCO := preload("res://tests/test_mente_lei.gd")
const DT := 0.2
const PASSO := 10.0            # secondi per riga del CSV
var _curva := {}
var _incontri: Array = []
var _specchi := {"specchi": []}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var fuori := a[1] if a.size() > 1 else "user://tensione.csv"
	var quante := int(a[2]) if a.size() > 2 else 100
	_curva = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/regia/curva.json")) as Dictionary).zone
	var inc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lei/incontri.json"))
	_incontri = inc.incontri
	var mente: Dictionary = inc.zone_della_mente
	var x0 := 0.0
	for z: String in mente:
		x0 += 200.0
		for i in 6:
			_specchi.specchi.append({"id": "%s_%d" % [z, i], "zona": z, "tipo": mente[z].tipo, "posto": [x0 + 6.0 * i, 0.0, 0.0],
					"vicini": {"%s_%d" % [z, i + 1]: 6.5} if i < 5 else {}, "ripari": [[x0 + 6.0 * i, 0.0, 4.5], [x0 + 6.0 * i, 0.0, -4.5]]})
	var tipi: Array = BANCO.GIOCATORI.keys()
	var esiti: Array = []
	esiti.resize(quante * 3)
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void:
		esiti[i] = _partita(tipi[i % 3], i, mente), quante * 3)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var righe := int(110.0 * 60.0 / PASSO)
	var f := FileAccess.open(fuori, FileAccess.WRITE)
	f.store_csv_line(PackedStringArray(["tipo", "minuto", "media", "p10", "p90", "voluta"]))
	print("tipo        vista (s)  prima dell'atto IV (s)  di cui intera (s)  comparse  attesa mediana / massima (s)  respiri ≥45 s  minuti sotto 3")
	for t: String in tipi:
		var suoi := esiti.filter(func(e: Dictionary) -> bool: return e.tipo == t)
		for r in righe:
			var v: Array = suoi.map(func(e: Dictionary) -> float: return e.curva[r])
			v.sort()
			var somma := 0.0
			for q: float in v:
				somma += q
			f.store_csv_line(PackedStringArray([t, "%.2f" % (r * PASSO / 60.0), "%.2f" % (somma / v.size()), "%.2f" % v[int(v.size() * 0.1)],
					"%.2f" % v[int(v.size() * 0.9)], "%.2f" % _voluta(r * PASSO / 60.0)]))
		var attese: Array = []
		for e in suoi:
			attese.append_array(e.attese)
		attese.sort()
		var m := func(k: String) -> float: return suoi.reduce(func(s: float, e: Dictionary) -> float: return s + float(e[k]), 0.0) / suoi.size()
		print("%-10s %8.0f %18.0f %18.0f %15.1f %17.0f / %.0f %18.1f %12.0f" % [t, m.call("vista"), m.call("prima"), m.call("intera"), m.call("comparse"),
				attese[attese.size() / 2], attese[-1], m.call("respiri"), m.call("calma") / 60.0])
	f.close()
	print("scritto ", ProjectSettings.globalize_path(fuori))
	get_tree().quit()


func _zona(minuto: float) -> String:
	for z: String in _curva:
		if minuto >= _curva[z].minuti[0] and minuto < _curva[z].minuti[1]:
			return z
	return "bambini"


func _voluta(minuto: float) -> float:
	var z: Dictionary = _curva[_zona(minuto)]
	return lerpf(z.tensione[0], z.tensione[1], inverse_lerp(z.minuti[0], z.minuti[1], minuto))


func _partita(tipo: String, seme: int, mente: Dictionary) -> Dictionary:
	var c := CervelloLei.new()
	c.carica_dati(_specchi, {}, {"scene": [{"id": "il_sorriso", "zone": ["rapide", "fiume"], "durata": 14.0}, {"id": "io_e_te", "zone": ["acquari"], "durata": 20.0}]})
	c.semina(seme)
	c.umore = CervelloLei.Umore.CURIOSA
	var r := RandomNumberGenerator.new()
	r.seed = seme * 104729 + 7
	var p: Array = BANCO.GIOCATORI[tipo]
	var l := CervelloLei.Lettura.new()
	var e := {"tipo": tipo, "curva": PackedFloat32Array(), "vista": 0.0, "prima": 0.0, "intera": 0.0, "comparse": 0, "attese": [], "respiri": 0, "calma": 0.0}
	var t := 0.0
	var tens := 3.0
	var cambio := 0.0
	var vista_fino := -1.0
	var intera := false
	var ultima := 0.0
	var paura_fino := -1.0
	var fuori_fine := -1.0
	var calma := 0.0
	var i_inc := 0
	var prossimo := 0.0
	var z := ""
	var voluta := 3.0
	while t < 110.0 * 60.0:
		t += DT
		var minuto := t / 60.0
		# (zona e curva una volta al secondo: basta e avanza)
		if t >= prossimo:
			prossimo = t + 1.0
			z = _zona(minuto)
			voluta = _voluta(minuto)
		var meta := voluta
		# gli incontri scritti, in ordine
		while i_inc < _incontri.size() and minuto >= float(_incontri[i_inc].minuto):
			if true:
				var x: Dictionary = _incontri[i_inc]
				i_inc += 1
				vista_fino = t + float(x.vista)
				intera = bool(x.get("intera", true))
				paura_fino = maxf(paura_fino, vista_fino + 2.0)
				if float(x.vista) > 0.0:
					e.comparse += 1
					e.attese.append(t - ultima)
		if mente.has(z):
			if l.zona != StringName(z):
				l.zona = StringName(z)
				c.umore = CervelloLei.UMORI[mente[z].umore]
			if t >= cambio:
				cambio = t + r.randf_range(1.5, 4.0)
				var id: StringName = c.di_zona(l.zona)[r.randi() % 6]
				l.giocatore = (c.specchi[id].ripari[0] as Vector3) + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3))
				var bagnato := r.randf() < float(p[1])
				var forza: float = (0.7 if bagnato else 0.45) if r.randf() < float(p[0]) else (0.05 if r.randf() < float(p[4]) else (0.3 if bagnato else 0.15))
				if r.randf() < float(p[2]):
					forza = maxf(forza, 0.5)
				l.lanterna_coperta = r.randf() < float(p[5])
				if r.randf() < 0.15 + float(p[4]):
					forza = 0.0
					l.lanterna_coperta = true
					cambio += 12.0 * r.randf()
				l.forza = forza
				l.dove = l.giocatore
				l.causa = &"passo"
				l.la_vede = r.randf() < 0.8
			l.bloccata = vista_fino > t
			l.solo_sole = z == "acquari"
			l.esito = &"tornata" if fuori_fine > 0.0 and t >= fuori_fine else &""
			if l.esito != &"":
				fuori_fine = -1.0
			for o: Dictionary in c.passo(DT, l):
				match o.verbo:
					&"avvisa":
						paura_fino = t + 8.0
					&"esce":
						fuori_fine = t + 4.0
						vista_fino = t + 4.0
						intera = mente[z].tipo == "intera"
						e.comparse += 1
						e.attese.append(t - ultima)
					&"sola":
						vista_fino = t + float(o.durata) * (1.0 if l.la_vede else 0.0)
						intera = true
						e.comparse += 1
						e.attese.append(t - ultima)
					&"vattene":
						paura_fino = minf(paura_fino, t + 1.0)
		if t < vista_fino:
			e.vista += DT
			if minuto < 90.5:
				e.prima += DT
				e.intera += DT if intera else 0.0
			ultima = t
		if t < paura_fino:
			meta = maxf(meta, 8.0)
		elif t - ultima < 45.0 and ultima > 0.0 and minuto < 90.0:
			meta = minf(meta, 3.0)          # (il respiro del Regista dopo un incontro)
		tens = lerpf(tens, meta, 1.0 - exp(-DT / (4.0 if meta > tens else 12.0)))
		if tens < 3.5:
			calma += DT
			e.calma += DT
			if calma >= 45.0 and calma - DT < 45.0:
				e.respiri += 1
		else:
			calma = 0.0
		if e.curva.size() < int(t / PASSO):
			e.curva.append(tens)
	while e.curva.size() < int(110.0 * 60.0 / PASSO):
		e.curva.append(tens)
	return e
