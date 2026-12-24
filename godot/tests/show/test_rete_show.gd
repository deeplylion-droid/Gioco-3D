extends Node
## La rete della vasca dello show senza grafica: tutti gli stati raggiungibili da un giocatore finto, le proprietà
## dell'enigma e la strada di lei sempre nell'acqua.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/show/test_rete_show.gd

const DT := 0.05
const LUOGHI := {
	"bordo": Vector3(-1, 0, 13.6), "c1": Vector3(-1, 0, 9.8), "c2": Vector3(1, 0, 5.1), "isola": Vector3(0, 0.33, 0),
	"c3": Vector3(1, 0, -5.1), "c4": Vector3(3, 0, -9.8), "palco": Vector3(3, 0.3, -13.6),
}
const FILA := ["bordo", "c1", "c2", "isola", "c3", "c4", "palco"]
var ok := 0
var no := 0
var fuori := 0


func _ready() -> void:
	_run.call_deferred()


func prova(nome: String, vero: bool) -> void:
	if vero:
		ok += 1
	else:
		no += 1
	print(("  ok   " if vero else "  NO   ") + nome)


func metti(r: ReteShow, luogo: String) -> void:
	r.giocatore = LUOGHI[luogo]
	r.posto = ReteShow.Posto.GOMMONE if luogo.begins_with("c") else ReteShow.Posto.SALVO


## Manda avanti; falso se lo prende. Controlla che lei sia sempre in acqua e mai oltre la grata chiusa di un salto.
func avanti(r: ReteShow, s: float) -> bool:
	for i in int(s / DT):
		var prima := r.pos
		var st := r.stato()
		r.passo(DT)
		if not ReteShow.in_acqua(r.pos):
			fuori += 1
			if fuori < 6:
				print("       fuori: %s fase %d meta %s" % [r.pos, r.fase, r._meta])
		if prima.distance_to(r.pos) > 1.2 and r.fase != ReteShow.Fase.CULLA:
			fuori += 1
			if fuori < 6:
				print("       salto: %s -> %s fase %d" % [prima, r.pos, r.fase])
		if prima.z < 0.0 and (prima.x < -9.0) != (r.pos.x < -9.0) and not r.grata_aperta:
			fuori += 1
			if fuori < 6:
				print("       grata: %s -> %s fase %d -> %d meta %s -> %s strada %s" % [prima, r.pos, st["fase"], r.fase, st["meta"], r._meta, st["strada"]])
		if r.preso_ora:
			return false
	return true


## Un salto da un appoggio al vicino: [param pausa] s fermo, poi il volo. Falso: morto; il luogo resta se il gommone manca.
func salta(r: ReteShow, luogo: String, verso: String, pausa: float) -> Array:
	if not avanti(r, pausa):
		return [false, luogo]
	if verso.begins_with("c") and r.canotti[int(verso[1])] != ReteShow.Canotto.ORMEGGIO:
		return [true, luogo]
	if verso == "palco" and not r.sipario_aperto:
		return [true, luogo]
	if not avanti(r, 0.9):
		return [false, luogo]
	if verso.begins_with("c") and r.canotti[int(verso[1])] != ReteShow.Canotto.ORMEGGIO:
		return [false, luogo]
	metti(r, verso)
	if verso == "c4":
		r.tocca_ultimo()
	if verso == "isola" and r.spina:
		r.riaccendi()
	return [true, verso]


func chiave(r: ReteShow, luogo: String) -> String:
	return "%s|%d|%s|%d|%s|%s|%s|%s|%d,%d" % [luogo, r.fase, r.cassa, int(r.musica_t / 2.0), r.grata_aperta, r.canotti, r.sipario_aperto,
			r.spina, int(r.pos.x / 3.0), int(r.pos.z / 3.0)]


## Visita tutti gli stati con le azioni permesse. Ritorna {stati, uscite, ciechi}.
func visita(senza: Array) -> Dictionary:
	var r := ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	var visti := {chiave(r, "bordo"): 0}
	var coda := [[r.stato(), "bordo"]]
	var indietro := {}
	var vinti := []
	var da_dove := {}
	var k := 0
	while k < coda.size() and coda.size() < 20000:
		var st: Dictionary = coda[k][0]
		var luogo: String = coda[k][1]
		var io := k
		k += 1
		if luogo == "palco":
			vinti.append(io)
			if vinti.size() == 1 and not senza.is_empty():
				var v := io
				var via := ""
				while v > 0:
					via = da_dove[v][1] + ", " + via
					v = da_dove[v][0]
				print("       passa con: ", via)
			continue
		var azioni := ["aspetta"]
		var i := FILA.find(luogo)
		if i > 0:
			azioni.append("vai " + FILA[i - 1])
		azioni.append("vai " + FILA[i + 1])
		if luogo == "bordo":
			azioni.append("A")
		if luogo == "isola":
			azioni.append_array(["B", "C", "disco", "argano"])
		for a: String in azioni:
			if a in senza:
				continue
			r.riprendi(st)
			var dove := luogo
			var vivo := true
			if a == "aspetta":
				vivo = avanti(r, 2.0)
			elif a.begins_with("vai"):
				var e := salta(r, luogo, a.substr(4), 0.4)
				vivo = e[0]
				dove = e[1]
			elif a == "disco":
				r.colpisci_disco()
				vivo = avanti(r, 1.0)
			elif a == "argano":
				if not r.gira_argano():
					continue
				avanti(r, 1.0)
				r.fine_argano()
			else:
				if not r.suona(a):
					continue
				vivo = avanti(r, 0.5)
			if not vivo:
				continue
			var c := chiave(r, dove)
			if not visti.has(c):
				visti[c] = coda.size()
				da_dove[coda.size()] = [io, a]
				coda.append([r.stato(), dove])
			var j: int = visti[c]
			if not indietro.has(j):
				indietro[j] = []
			indietro[j].append(io)
	# da ogni stato vivo si arriva ancora in fondo?
	var salvi := {}
	var pila := vinti.duplicate()
	while not pila.is_empty():
		var n: int = pila.pop_back()
		if salvi.has(n):
			continue
		salvi[n] = true
		pila.append_array(indietro.get(n, []))
	var ciechi := []
	for n in coda.size():
		# (chi è già sotto attacco muore e riparte dal checkpoint: non è un vicolo cieco)
		if not salvi.has(n) and int(coda[n][0]["fase"]) != ReteShow.Fase.ATTACCO:
			ciechi.append(chiave_da(coda[n]))
	return {"stati": coda.size(), "uscite": vinti.size(), "ciechi": ciechi}


func chiave_da(x: Array) -> String:
	var d: Dictionary = x[0]
	return "%s fase %d cassa '%s' canotti %s sipario %s spina %s" % [x[1], d["fase"], d["cassa"], d["canotti"], d["sipario"], d["spina"]]


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	# la strada: verso ogni cassa, sempre in acqua
	var r := ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	for c in ["A"]:
		r.suona(c)
		avanti(r, 14.0)
		prova("%s: lei ci arriva prima che la sigla finisca (%s)" % [c, r.pos], r.fase == ReteShow.Fase.ASCOLTA)
		avanti(r, 16.0)
		prova("%s: poi torna a cullare" % c, r.fase == ReteShow.Fase.CULLA and r.canotti[1] == ReteShow.Canotto.BRACCIO)
	r.suona("B")
	avanti(r, 6.5)
	prova("B con la grata chiusa: si ferma alle sbarre", r.fase == ReteShow.Fase.SBARRE)
	avanti(r, 10.0)
	prova("B con la grata chiusa: torna col gommone in braccio mentre la cassa suona per nessuno", r.canotti[1] == ReteShow.Canotto.BRACCIO and r.fase == ReteShow.Fase.CULLA)
	avanti(r, 6.0)
	r.colpisci_disco()
	r.suona("B")
	avanti(r, 11.0)
	r.colpisci_disco()
	prova("B con la grata aperta: è dentro", r.fase == ReteShow.Fase.ASCOLTA and r.pos.x < -11.0)
	avanti(r, 7.2)
	prova("chiusa dentro: batte", r.fase == ReteShow.Fase.CHIUSA)
	avanti(r, 11.5)
	prova("la grata regge quasi 12 s", r.fase == ReteShow.Fase.CHIUSA and not r.grata_aperta)
	avanti(r, 1.0)
	prova("poi resta piegata e aperta", r.grata_piegata and r.grata_aperta and not r.colpisci_disco())

	r = ReteShow.new()
	r.riparti(&"isola")
	metti(r, "isola")
	r.suona("C")
	avanti(r, 12.0)
	prova("C: si prende l'ultimo gommone per ballare", r.canotti[4] == ReteShow.Canotto.BRACCIO and r.canotti[3] == ReteShow.Canotto.ORMEGGIO)
	avanti(r, 12.0)
	prova("C: e se lo tiene", r.fase == ReteShow.Fase.CULLA and r.canotti[4] == ReteShow.Canotto.BRACCIO)

	# la prima traversata di chi esita 1,6 s a ogni salto
	r = ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	r.suona("A")
	avanti(r, 5.0)
	var vivo := true
	var luogo := "bordo"
	for q in ["c1", "c2", "isola"]:
		var e := salta(r, luogo, q, 1.6)
		vivo = vivo and e[0] and e[1] == q
		luogo = q
	prova("la prima traversata riesce esitando (restano %.1f s di musica)" % r.musica_t, vivo and r.musica_t > 3.0)
	# senza musica: niente
	r = ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	prova("senza musica il primo gommone non c'è", salta(r, "bordo", "c1", 0.4)[1] == "bordo")

	# la finestra dopo la spina
	for chiusa in [false, true]:
		r = ReteShow.new()
		r.riparti(&"isola")
		metti(r, "isola")
		r.colpisci_disco()
		r.suona("B")
		avanti(r, 9.0)
		if chiusa:
			r.colpisci_disco()
		salta(r, "isola", "c3", 0.4)
		salta(r, "c3", "c4", 0.8)
		prova("la spina si stacca sull'ultimo gommone", r.spina and r.cassa == "")
		var t := 0.0
		while t < 40.0 and avanti(r, DT * 1.01):
			t += DT
		print("       finestra per saltare con la grata %s: %.1f s" % ["chiusa" if chiusa else "aperta", t])
		prova("la finestra è giusta", t > (18.0 if chiusa else 6.5) and t < (24.0 if chiusa else 12.0))

	# tutto lo spazio degli stati
	var v := visita([])
	print("       stati %d, uscite %d, ciechi %d" % [v["stati"], v["uscite"], v["ciechi"].size()])
	for c in v["ciechi"].slice(0, 5):
		print("         cieco: ", c)
	prova("si esce", v["uscite"] > 0)
	prova("nessun vicolo cieco", v["ciechi"].is_empty() and v["stati"] < 20000)
	for m in [["A"], ["B"], ["disco"], ["argano"]]:
		prova("senza %s non si esce" % m[0], visita(m)["uscite"] == 0)
	prova("lei è sempre in acqua e non salta mai (%d passi fuori)" % fuori, fuori == 0)
	print("RISULTATO: %d ok, %d falliti (%.1f s)" % [ok, no, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit(1 if no else 0)
