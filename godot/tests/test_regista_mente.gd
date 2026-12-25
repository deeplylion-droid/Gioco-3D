extends Node
## La mente del Regista in 200 partite finte da 110 minuti (più 100 seconde partite), senza scena: circa 30 s.
## Il giocatore finto attraversa le zone di assets/regia/curva.json; gli eventi di ogni zona ora sono pronti, ora no; la
## regola di lei prende la quota di tempo della zona.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_regista_mente.gd [quante partite]

const DT := 0.5
var _ok := 0
var _no := 0
var curva: Dictionary
var eventi: Dictionary
var per_zona := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	curva = JSON.parse_string(FileAccess.get_file_as_string("res://assets/regia/curva.json"))
	eventi = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/regia/eventi.json")) as Dictionary)["eventi"]
	for id in eventi:
		var z: String = eventi[id]["zona"]
		if not per_zona.has(z):
			per_zona[z] = []
		per_zona[z].append(StringName(id))
		if not curva["zone"].has(z):
			check(false, "%s: la zona %s non è nella curva" % [id, z])
	var arg := OS.get_cmdline_user_args()
	var quante := int(arg[1]) if arg.size() > 1 else 200
	var somma := {"eventi": 0.0, "colpi": 0.0, "vuoto": 0.0, "attese": 0.0, "scarto": 0.0, "nuovi": 0.0, "tace": 0.0}
	var ripetuti := 0
	var famiglie := 0
	var vicini := 0
	var in_blocco := 0
	var min_ev := 999
	var max_ev := 0
	var min_colpi := 99
	var dist_colpi := INF
	var diverse := {}
	var seconde := 0
	for s in quante:
		var r := _partita(s, {})
		diverse[str(r["ordine"])] = true
		ripetuti += r["ripetuti"]
		famiglie += r["famiglie"]
		vicini += r["vicini"]
		in_blocco += r["in_blocco"]
		min_ev = mini(min_ev, r["n"])
		max_ev = maxi(max_ev, r["n"])
		min_colpi = mini(min_colpi, r["colpi"])
		dist_colpi = minf(dist_colpi, r["dist_colpi"])
		somma["eventi"] += r["n"]
		somma["colpi"] += r["colpi"]
		somma["vuoto"] += r["vuoto"]
		somma["attese"] += r["attese"]
		somma["tace"] += r["tace"]
		somma["scarto"] += r["scarto"]
		if s % 2 == 0:
			var due := _partita(s + 100000, r["visti"])
			seconde += 1
			var nuovi: Array = due["ordine"].filter(func(x): return not r["visti"].has(x))
			somma["nuovi"] += float(nuovi.size()) / maxf(due["n"], 1)
	var n := float(quante)
	print("  medie: %.1f eventi (%d-%d), %.1f colpi, vuoto più lungo %.0f s, la nave tace %.0f min, scarto dalla curva %.2f, nuovi alla seconda %.0f%%"
			% [somma["eventi"] / n, min_ev, max_ev, somma["colpi"] / n, somma["vuoto"] / n, somma["tace"] / n / 60.0, somma["scarto"] / n, 100.0 * somma["nuovi"] / seconde])
	check(ripetuti == 0, "nessun evento di forza 2 o 3 si ripete (%d)" % ripetuti)
	check(famiglie == 0, "mai la stessa famiglia due volte di fila (%d)" % famiglie)
	check(vicini == 0, "mai un evento entro 90 s da un colpo né nei 40 s prima, mai due a meno di 28 s (%d)" % vicini)
	check(in_blocco == 0, "mai mentre comanda lei o una scena, mai nel riposo (%d)" % in_blocco)
	check(min_colpi == 10 and dist_colpi >= 90.0, "i dieci colpi ci stanno tutti, a non meno di 90 s (%.0f)" % dist_colpi)
	check(min_ev >= 14 and max_ev <= 34 and somma["eventi"] / n >= 16.0 and somma["eventi"] / n <= 31.0, "gli eventi restano pochi")
	check(somma["vuoto"] / n < 330.0, "il vuoto libero più lungo resta sotto i 5 minuti e mezzo in media")
	check(somma["tace"] / n >= 15.0 * 60.0, "la nave tace almeno 15 minuti")
	check(somma["scarto"] / n <= 1.5, "la tensione resta entro 1,5 punti dalla curva")
	check(diverse.size() == quante, "nessuna partita uguale a un'altra")
	var a := _partita(7, {})
	var b := _partita(7, {})
	check(a["ordine"] == b["ordine"], "lo stesso seme fa la stessa partita")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _partita(seme: int, prima: Dictionary) -> Dictionary:
	var m := MenteRegista.new(curva["tempi"], eventi, seme)
	m.visti_prima = prima
	var g := RandomNumberGenerator.new()          # il giocatore
	g.seed = seme * 7919 + 13
	var r := {"n": 0, "colpi": 0, "ripetuti": 0, "famiglie": 0, "vicini": 0, "in_blocco": 0, "vuoto": 0.0, "attese": 0,
			"tace": 0.0, "ordine": [], "visti": {}, "dist_colpi": INF}
	var scarti := 0.0
	var passi := 0
	var paura := 0.0
	var ultimo := -1000.0
	var ultimo_colpo := -1000.0
	var libero := 0.0
	var fam := ""
	for nome in curva["zone"]:
		var z: Dictionary = curva["zone"][nome]
		var durata: float = (z["minuti"][1] - z["minuti"][0]) * 60.0
		var t := 0.0
		var fine_blocco := 0.0
		var prossimo_blocco := g.randf_range(10.0, 40.0)
		var regola: float = z["regola"]
		if regola >= 1.0:
			fine_blocco = INF
		var colpo_a: float = durata * g.randf_range(0.5, 0.75) if String(z["colpo"]) != "" else INF
		var pronti: Array = []
		var cambia := 0.0
		while t < durata:
			t += DT
			paura *= 0.9862                         # si dimezza in 25 s
			if g.randf() < 0.006:
				paura = minf(1.0, paura + 0.25)
			if t >= prossimo_blocco and regola > 0.0 and t > fine_blocco:
				var lungo := g.randf_range(12.0, 30.0)
				fine_blocco = t + lungo
				prossimo_blocco = fine_blocco + lungo * (1.0 - regola) / regola
			var bloccato := t < fine_blocco
			if t >= cambia:
				cambia = t + g.randf_range(4.0, 15.0)
				pronti = per_zona.get(nome, []).filter(func(_x): return g.randf() < 0.5)
			var voluta := lerpf(z["tensione"][0], z["tensione"][1], t / durata)
			var vicino := t > colpo_a - 40.0 and t <= colpo_a
			var noia := clampf((m.tempo - ultimo - 60.0) / 120.0, 0.0, 1.0) * (1.0 - paura)
			for o in m.passo(DT, {"zona": nome, "voluta": voluta, "blocco": bloccato, "riposo": z["riposo"], "paura": paura,
					"noia": noia, "colpo_vicino": vicino, "pronti": pronti}):
				if o["cosa"] == &"attesa":
					r["attese"] += 1
				if o["cosa"] != &"evento":
					continue
				var id: StringName = o["id"]
				var e: Dictionary = eventi[String(id)]
				r["n"] += 1
				r["ordine"].append(id)
				if r["visti"].has(id) and int(e["forza"]) >= 2:
					r["ripetuti"] += 1
				r["visti"][id] = true
				if e["famiglia"] == fam:
					r["famiglie"] += 1
				fam = e["famiglia"]
				if m.tempo - ultimo_colpo < 90.0 or vicino or m.tempo - ultimo < 28.0:
					r["vicini"] += 1
				if bloccato or z["riposo"]:
					r["in_blocco"] += 1
				ultimo = m.tempo
				libero = 0.0
				m.successo(id)
				paura = minf(1.0, paura + 0.15 * float(e["forza"]))
			if t >= colpo_a and not bloccato and m.puo_colpire():
				colpo_a = INF
				r["dist_colpi"] = minf(r["dist_colpi"], m.tempo - ultimo_colpo)
				m.colpito(StringName(z["colpo"]))
				r["colpi"] += 1
				ultimo_colpo = m.tempo
				ultimo = m.tempo
				libero = 0.0
				fam = ""
				paura = minf(1.0, paura + 0.6)
			if bloccato or z["riposo"]:
				libero = 0.0
			else:
				libero += DT
				r["vuoto"] = maxf(r["vuoto"], libero)
			if m.stato != MenteRegista.Stato.QUIETE:
				r["tace"] += DT
			scarti += absf(m.tensione - voluta)
			passi += 1
	r["scarto"] = scarti / passi
	return r


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
