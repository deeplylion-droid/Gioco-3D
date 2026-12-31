extends Node
## La rete della vasca dello show senza grafica: tutti gli stati raggiungibili da un giocatore finto, le proprietà
## dell'enigma e la strada di lei sempre nell'acqua.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/show-vasca/test_rete_show.gd

## Il passo del tempo (più largo nella visita di tutti gli stati, che ne fa milioni).
var DT := 0.05
const LUOGHI := {
	"bordo": Vector3(-1, 0, 13.6), "c1": Vector3(-1, 0, 9.8), "c2": Vector3(1, 0, 5.1), "isola": Vector3(0, 0.33, 0),
	"c3": Vector3(1, 0, -5.1), "c4": Vector3(3, 0, -9.8), "palco": Vector3(3, 0.3, -13.6),
}
## Il salto più lungo del gioco: di corsa, con la spinta del getto verso il basso, nel caso peggiore (m).
const SALTO_MAX := 10.3
const NUOTO := 2.0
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
		if prima.distance_to(r.pos) > 24.0 * DT and r.fase != ReteShow.Fase.CULLA:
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


## Dove sta davvero un appoggio adesso (un gommone può essere in culla), o null se non c'è.
func dove(r: ReteShow, l: String) -> Variant:
	if l.begins_with("c"):
		var i := int(l[1])
		return null if r.canotti[i] == ReteShow.Canotto.SCOPPIATO else r.posto_canotto(i)
	return LUOGHI[l]


## Il vuoto fra due appoggi, da bordo a bordo (m). INF se uno non c'è.
func vuoto(r: ReteShow, a: String, b: String) -> float:
	var pa: Variant = dove(r, a)
	var pb: Variant = dove(r, b)
	if pa == null or pb == null:
		return INF
	var raggio := func(l: String) -> float: return ReteShow.CANOTTO_R if l.begins_with("c") else (ReteShow.ISOLA_R if l == "isola" else 0.0)
	var d := ReteShow._pianta(pa, pb)
	for c in [[a, pb], [b, pa]]:
		if c[0] == "bordo":
			d = 13.0 - (c[1] as Vector3).z
		elif c[0] == "palco":
			d = (c[1] as Vector3).z + 13.0
	if (a == "bordo" and b == "palco") or (a == "palco" and b == "bordo"):
		d = 26.0
	return d - raggio.call(a) - raggio.call(b)


func arriva(r: ReteShow, verso: String) -> void:
	metti(r, verso)
	if (verso == "c4" or verso == "palco") and r.sipario_aperto:
		r.tocca_ultimo()
	if verso == "isola" and r.spina:
		r.riaccendi()


## Un salto, di qualunque lunghezza si possa fare ([param massimo]); poi, se [param nuota], l'ultimo pezzo a nuoto.
## Ritorna [vivo, luogo].
func salta(r: ReteShow, luogo: String, verso: String, pausa: float, massimo := SALTO_MAX, nuota := false) -> Array:
	if not avanti(r, pausa):
		return [false, luogo]
	if verso == "palco" and not r.sipario_aperto:
		return [true, luogo]
	var v := vuoto(r, luogo, verso)
	if v > massimo and not nuota:
		return [true, luogo]
	if v == INF:
		return [true, luogo]
	var volo := clampf(minf(v, massimo) / 8.0, 0.5, 1.4)
	if not avanti(r, volo):
		return [false, luogo]
	v = vuoto(r, luogo, verso)
	if v > massimo:
		if not nuota or v == INF or verso == "palco" or (verso == "bordo" and r.argano_girato) \
				or (verso.begins_with("c") and r.canotti[int(verso[1])] != ReteShow.Canotto.ORMEGGIO):
			return [false, luogo]
		# cade, torna a galla, nuota, risale: ed è acqua di lei
		r.posto = ReteShow.Posto.ACQUA
		# (chi cade va a fondo: a piedi sul fondo e su per i sei metri della scala dell'isola ci mette più di così; quella del bordo è una sola)
		var giro := 0.0
		if verso == "isola":
			giro = 7.0 if luogo in ["bordo", "c1", "c2"] else 2.0
		elif verso == "bordo":
			giro = 2.5
		if not avanti(r, 1.2 + (v - massimo + giro) / NUOTO + 0.8):
			return [false, luogo]
		if vuoto(r, luogo, verso) == INF:
			return [false, luogo]
	arriva(r, verso)
	return [true, verso]


func chiave(r: ReteShow, luogo: String) -> String:
	return "%s|%d|%s|%d|%s|%s|%s|%s|%d,%d" % [luogo, r.fase, r.cassa, int(r.musica_t / 1.9), r.grata_aperta, r.canotti, r.sipario_aperto,
			r.spina, int(r.pos.x / 5.0), int(r.pos.z / 5.0)]


## Visita tutti gli stati con le azioni permesse. Ritorna {stati, uscite, ciechi}.
func visita(senza: Array, acrobata := false) -> Dictionary:
	DT = 0.1
	var r := ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	var visti := {chiave(r, "bordo"): 0}
	var coda := [[r.stato(), "bordo"]]
	var indietro := {}
	var vinti := []
	var da_dove := {}
	var k := 0
	while k < coda.size() and coda.size() < 9000:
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
		for l in LUOGHI:
			if l != luogo:
				azioni.append("vai " + l)
				if acrobata:
					azioni.append("nuota " + l)
		if luogo == "bordo":
			azioni.append_array(["A", "C"])
		if luogo == "isola":
			azioni.append_array(["B", "C", "disco", "argano"])
		for a: String in azioni:
			if a in senza:
				continue
			r.riprendi(st)
			var qui := luogo
			var vivo := true
			if a == "aspetta":
				vivo = avanti(r, 2.0)
			elif a.begins_with("vai") or a.begins_with("nuota"):
				var e := salta(r, luogo, a.get_slice(" ", 1), 0.3, SALTO_MAX if acrobata else 5.4, a.begins_with("nuota"))
				vivo = e[0]
				qui = e[1]
				if qui == luogo:
					continue
			elif a == "disco":
				if not r.colpisci_disco():
					continue
				vivo = avanti(r, 1.0)
			elif a == "argano":
				if not r.gira_argano():
					continue
				avanti(r, 1.0)
				r.prendi_gli_ultimi()
				avanti(r, ReteShow.RIPRENDE_T + 0.2)
				r.fine_argano()
			else:
				if not r.suona(a):
					continue
				vivo = avanti(r, 0.5)
			if not vivo:
				continue
			var c := chiave(r, qui)
			if not visti.has(c):
				visti[c] = coda.size()
				da_dove[coda.size()] = [io, a]
				coda.append([r.stato(), qui])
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
	DT = 0.05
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
	prova("all'inizio i due gommoni sono in culla", r.canotti[1] == ReteShow.Canotto.CULLA and r.canotti[2] == ReteShow.Canotto.CULLA)
	r.suona("C")
	avanti(r, 8.0)
	prova("C: balla in vasca e i gommoni restano suoi", r.fase == ReteShow.Fase.BALLA and r.canotti[1] == ReteShow.Canotto.CULLA)
	avanti(r, 12.0)
	r.suona("A")
	avanti(r, 4.0)
	prova("A: li posa ai loro anelli prima di andare", r.pronto(1) and r.pronto(2))
	avanti(r, 9.0)
	prova("A: ci arriva prima che la sigla finisca (%s)" % r.pos, r.fase == ReteShow.Fase.ASCOLTA)
	avanti(r, 18.0)
	prova("A: poi torna e se li riprende", r.fase == ReteShow.Fase.CULLA and r.canotti[1] == ReteShow.Canotto.CULLA and r.canotti[2] == ReteShow.Canotto.CULLA)
	prova("prima dell'argano il disco è spento", not r.colpisci_disco())

	r = ReteShow.new()
	r.riparti(&"isola")
	metti(r, "isola")
	r.suona("B")
	avanti(r, 5.0)
	prova("B con la grata chiusa: si ferma alle sbarre, i gommoni restano in culla", r.fase == ReteShow.Fase.SBARRE and r.canotti[3] == ReteShow.Canotto.CULLA)
	avanti(r, 14.0)
	r.colpisci_disco()
	r.suona("B")
	avanti(r, 10.0)
	r.colpisci_disco()
	prova("B con la grata aperta: è dentro, e la strada è fatta", r.fase == ReteShow.Fase.ASCOLTA and r.pos.x < -11.0 and r.pronto(3) and r.pronto(4))
	avanti(r, 8.2)
	prova("chiusa dentro: batte", r.fase == ReteShow.Fase.CHIUSA)
	avanti(r, 11.5)
	prova("la grata regge quasi 12 s", r.fase == ReteShow.Fase.CHIUSA and not r.grata_aperta)
	avanti(r, 1.0)
	prova("poi resta piegata e aperta", r.grata_piegata and r.grata_aperta and not r.colpisci_disco())

	# in acqua con lei in vasca: tre secondi, anche con la musica
	r = ReteShow.new()
	r.riparti(&"isola")
	r.posto = ReteShow.Posto.ACQUA
	r.suona("C")
	prova("in acqua, con lei che balla: preso in 3 s", avanti(r, 2.8) and not avanti(r, 0.4) and r.preso_in_acqua)

	# a metà strada la musica finisce: C la richiama
	r = ReteShow.new()
	r.riparti(&"isola")
	r.colpisci_disco()
	r.suona("B")
	avanti(r, 17.6)
	metti(r, "c3")
	avanti(r, 4.0)
	prova("a metà strada la musica finisce e lei lo punta", r.fase == ReteShow.Fase.ATTACCO)
	prova("sparare a C la fa tornare a ballare", r.suona("C") and avanti(r, 6.0) and r.fase == ReteShow.Fase.BALLA)

	# la prima traversata di chi esita 1,6 s a ogni salto
	r = ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	r.suona("A")
	avanti(r, 5.0)
	var vivo := true
	var luogo := "bordo"
	for q in ["c1", "c2", "isola"]:
		var e := salta(r, luogo, q, 1.6, 3.1)
		vivo = vivo and e[0] and e[1] == q
		luogo = q
	prova("la prima traversata riesce di passo, esitando (restano %.1f s di musica)" % r.musica_t, vivo and r.musica_t > 3.0)
	# senza musica: niente
	r = ReteShow.new()
	r.riparti(&"bordo")
	metti(r, "bordo")
	for q in ["c1", "c2", "isola", "palco"]:
		prova("dal bordo, con le culle piene, %s è a %.1f m: non ci si arriva" % [q, vuoto(r, "bordo", q)], vuoto(r, "bordo", q) > SALTO_MAX)
	r.riparti(&"isola")
	for q in ["bordo", "palco"]:
		prova("dall'isola, %s è a %.1f m: non ci si arriva" % [q, vuoto(r, "isola", q)], vuoto(r, "isola", q) > SALTO_MAX)
	for q in ["c3", "c4"]:
		prova("dalla culla %s il palco è a %.1f m" % [q, vuoto(r, q, "palco")], vuoto(r, q, "palco") > SALTO_MAX)

	# la finestra dopo la spina
	for chiusa in [false, true]:
		r = ReteShow.new()
		r.riparti(&"isola")
		metti(r, "isola")
		r.colpisci_disco()
		r.suona("B")
		avanti(r, 9.5)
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
	prova("nessun vicolo cieco", v["ciechi"].is_empty() and v["stati"] < 9000)
	for m in ["A", "B", "disco", "argano"]:
		prova("senza %s non si esce" % m, visita([m])["uscite"] == 0)
	# l'acrobata: ogni salto fino a 10,3 m, e l'ultimo pezzo a nuoto
	var w := visita([], true)
	print("       acrobata: stati %d, uscite %d, ciechi %d" % [w["stati"], w["uscite"], w["ciechi"].size()])
	prova("l'acrobata non trova vicoli ciechi", w["ciechi"].is_empty() and w["stati"] < 9000)
	for m in ["A", "B", "disco", "argano"]:
		prova("nemmeno l'acrobata esce senza %s" % m, visita([m], true)["uscite"] == 0)
	prova("lei è sempre in acqua e non salta mai (%d passi fuori)" % fuori, fuori == 0)
	print("RISULTATO: %d ok, %d falliti (%.1f s)" % [ok, no, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit(1 if no else 0)
