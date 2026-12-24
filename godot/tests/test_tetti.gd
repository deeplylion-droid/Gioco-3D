extends Node
## I tetti: niente spaventa due volte nello stesso modo (griglia, domanda 20). Conta il diario di regia di una partita
## camminata contro assets/regia/tetti.json. Rosso = una riga sopra il tetto.
## Il diario è un CSV col punto e virgola: t;zona;tipo;id;famiglia (t in secondi giocati). I tipi che si contano:
##   carica (famiglia = la mossa), pausa (dentro una fuga), fuga e fuga_fine (famiglia = il verbo), urlo, enigma (famiglia
##   con dentro «copiato» e «colore»), colpisci (famiglia = la famiglia di bersagli), nascondino, regola.
##   Gli altri tipi sono del Regista e qui non contano. Quello che non c'è nel diario non è provato: un tipo mai scritto fa
##   fallire il test se in «attesi» (così un diario vuoto non passa).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_tetti.gd <diario.csv>
##   Senza diario prova solo il conto, su due diari finti (uno buono e uno cattivo).

const TETTI := "res://assets/regia/tetti.json"
const ATTESI := ["carica", "fuga", "urlo", "enigma", "colpisci", "regola"]
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tetti: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TETTI))["tetti"]
	var a := OS.get_cmdline_user_args()
	if a.size() > 1:
		var f := FileAccess.open(a[1], FileAccess.READ)
		if f == null:
			_check(false, "il diario c'è: %s" % a[1])
		else:
			var righe := leggi(f.get_as_text())
			for tipo in ATTESI:
				_check(righe.any(func(r): return r["tipo"] == tipo), "nel diario c'è almeno un «%s»" % tipo)
			var n := conta(righe)
			for k in tetti:
				_check(n[k] <= float(tetti[k]["massimo"]), "%s: %s, tetto %s" % [tetti[k]["cosa"], n[k], tetti[k]["massimo"]])
	else:
		_prova_il_conto(tetti)
	print("RISULTATO: %d ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


static func leggi(testo: String) -> Array:
	var out := []
	for riga in testo.split("\n", false):
		var c := riga.split(";")
		if riga.begins_with("#") or c.size() < 5 or not c[0].is_valid_float():
			continue
		out.append({"t": float(c[0]), "zona": c[1], "tipo": c[2], "id": c[3], "famiglia": c[4]})
	out.sort_custom(func(x, y): return x["t"] < y["t"])
	return out


static func conta(righe: Array) -> Dictionary:
	var n := {"carica_di_fila": 0, "pausa_nella_fuga": 0.0, "fughe": 0, "fughe_stesso_verbo": 0, "urli": 0, "copiati": 0, "colore": 0, "colpisci": 0,
			"famiglie_colpisci": 0, "nascondino": 0, "regole_vicine": 0, "regole_stanza": 0}
	var fila := 0
	var mossa := ""
	var da := -1.0            # l'inizio del tratto di fuga senza pause
	var ultima_regola := -INF
	var famiglie := {}
	var verbi := {}
	var regole := {}
	var nascosti := {}
	for r in righe:
		match r["tipo"]:
			"carica":
				fila = fila + 1 if r["famiglia"] == mossa else 1
				mossa = r["famiglia"]
				n["carica_di_fila"] = maxi(n["carica_di_fila"], fila)
			"fuga":
				n["fughe"] += 1
				n["fughe_stesso_verbo"] += 1 if verbi.has(r["famiglia"]) else 0
				verbi[r["famiglia"]] = true
				da = r["t"]
				fila = 0
				mossa = ""
			"pausa", "fuga_fine":
				if da >= 0.0:
					n["pausa_nella_fuga"] = maxf(n["pausa_nella_fuga"], r["t"] - da)
				da = r["t"] if r["tipo"] == "pausa" and da >= 0.0 else -1.0
			"urlo":
				n["urli"] += 1 if r["zona"] != "tunnel" else 0
			"enigma":
				n["copiati"] += 1 if "copiato" in r["famiglia"] else 0
				n["colore"] += 1 if "colore" in r["famiglia"] else 0
			"colpisci":
				n["colpisci"] += 1
				famiglie[r["famiglia"]] = true
			"nascondino":
				nascosti[r["zona"]] = true
			"regola":
				if r["t"] - ultima_regola < 600.0:
					n["regole_vicine"] += 1
				ultima_regola = r["t"]
				regole[r["zona"]] = int(regole.get(r["zona"], 0)) + 1
				n["regole_stanza"] = maxi(n["regole_stanza"], regole[r["zona"]])
	n["famiglie_colpisci"] = famiglie.size()
	n["nascondino"] = nascosti.size()
	return n


func _prova_il_conto(tetti: Dictionary) -> void:
	var buono := conta(leggi("0;a;regola;r1;\n700;b;regola;r2;\n800;c;fuga;f;corri\n810;c;carica;1;dritta\n820;c;carica;2;dritta\n830;c;carica;3;doppia\n900;c;pausa;p;\n1000;c;fuga_fine;f;\n1100;d;enigma;e;forma"))
	for k in tetti:
		_check(buono[k] <= float(tetti[k]["massimo"]), "diario buono: %s %s" % [k, buono[k]])
	_check(buono["carica_di_fila"] == 2 and is_equal_approx(buono["pausa_nella_fuga"], 100.0), "due dritte di fila, 100 s senza pausa")
	var testo := "0;a;regola;r1;\n10;a;regola;r2;\n20;c;fuga;f;corri\n"
	for i in 9:
		testo += "%d;c;carica;%d;dritta\n%d;c;urlo;u;\n%d;x;colpisci;b;fam%d\n%d;x;enigma;e;copiato+colore\n%d;z%d;nascondino;n;\n" % [30 + i, i, 40 + i, 50 + i, i, 60 + i, 70 + i, i]
	testo += "300;c;fuga_fine;f;\n301;c;fuga;g;\n302;c;fuga;h;corri"
	var cattivo := conta(leggi(testo))
	for k in tetti:
		_check(cattivo[k] > float(tetti[k]["massimo"]), "diario cattivo: %s %s sopra il tetto" % [k, cattivo[k]])
	_check(conta([])["fughe"] == 0, "un diario vuoto non rompe il conto")


func _check(c: bool, cosa: String) -> void:
	if c: _ok += 1
	else: _no += 1
	print("  %s  %s" % ["ok     " if c else "FALLITO", cosa])
