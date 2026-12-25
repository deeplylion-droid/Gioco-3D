extends Node
## Test della regia del risveglio (RegiaRisveglio) e del fosfene, senza la sala (tecnici_gioco.tscn):
## - l'orologio: ogni riga della tabella a più o meno un fotogramma, la porta libera entro 1-2 s;
## - tre giocatori finti: chi resta, chi esce a 2 s, chi esce a 10 s: il risveglio finisce sempre, il salvataggio c'è;
## - gli stivaletti si muovono solo a luce spenta; il nero è nero davvero e dura meno di quattro secondi di fila;
## - ripartendo dopo, niente replica; con «riduci i lampi» i banchi salgono piano e il fosfene non si rovescia;
## - il fosfene: la curva si inverte fra 0,5 e 2,0 s, l'agnellino è l'ultimo e si volta.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/tecnici/test_regia_risveglio.gd

const SCENA := "res://tests/tecnici/tecnici_gioco.tscn"
const PLAYER := preload("res://scenes/player/player.tscn")
var _ok := 0
var _ko := 0
var scena: Node
var tec: Node3D
var p: Player
var ris: RisveglioSalaPompe


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok  " if cond else "FALLITO", msg])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _monta() -> void:
	if scena:
		GameState.player = null
		scena.free()
		await _frames(2)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	GameState.snapshot = {}
	scena = (load(SCENA) as PackedScene).instantiate()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	tec = scena.get_node(^"Tecnici")
	p = PLAYER.instantiate()
	p.position = tec.transform * Vector3(43.6, 0.05, -1.4)
	scena.add_child(p)
	await _frames(5)
	ris = tec.find_child("Risveglio", true, false) as RisveglioSalaPompe


## La luce che arriva davvero nella sala adesso (somma delle energie accese).
func _luce() -> float:
	var e := 0.0
	for l in tec.find_children("*", "Light3D", true, false):
		var q := l as Light3D
		if q.is_visible_in_tree() and q.light_energy > 0.0 and tec.to_local(q.global_position).x > 27.0 \
				and tec.to_local(q.global_position).x < 46.6:
			e += q.light_energy
	return e


func _run() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false

	print("La curva del fosfene")
	var c1 := Fosfene.curva(0.5)
	var c2 := Fosfene.curva(2.0)
	check(c1["positivo"] > 0.1 and c1["loro"] < 0.01, "a 0,5 s la stanza è chiara e loro sono neri")
	check(c2["positivo"] < 0.01 and c2["loro"] > 0.1, "a 2,0 s si è rovesciato: chiari sono loro")
	var ultimo := true
	for s in [2.5, 2.7, 2.85]:
		var v: Array = Fosfene.curva(s)["vivi"]
		for i in 6:
			ultimo = ultimo and (v[1] >= v[i])
	check(ultimo and Fosfene.curva(2.8)["vivi"][1] > 0.9 and Fosfene.curva(2.8)["vivi"][0] < 0.1, "l'agnellino è l'ultimo a spegnersi")
	check(Fosfene.curva(2.8)["si_volta"] == 1.0 and Fosfene.curva(2.6)["si_volta"] == 0.0, "e un istante prima si volta")
	check(Fosfene.curva(1.5, true)["negativo"] == 0.0, "con «riduci i lampi» niente inversione")

	print("Chi resta")
	await _monta()
	var cuore := tec.get(&"cuore") as CuorePompe
	check(cuore != null, "il cuore della nave c'è")
	for i in 3:
		ris._turbina_accesa(i)
	await _frames(90)
	check(cuore.quante_accese() == 3 and cuore.insegne["cuore"]["accesa"] > 0.9, "avviate le pompe, le tre insegne sono accese")
	var finito := [0]
	ris.risveglio_finito.connect(func(): finito[0] += 1)
	var lezione := [-1.0]
	ris.lezione_finita.connect(func(): lezione[0] = ris.regia.t)
	var porta := [-1.0]
	ris.porta_sbloccata.connect(func(): porta[0] = ris.regia.t)
	ris._risveglio()
	var ritardi := 0.0
	var visti := {}
	ris.regia.passato.connect(func(nome: StringName, quando: float): visti[nome] = quando)
	var prima := cuore.posti_delle_paia()
	var mosse_viste := 0
	var buio := 0.0
	var buio_max := 0.0
	var festa_max := 0.0
	var luce_prima := 0.0
	var f := 0
	while ris.regia.in_corso and f < 60 * 40:
		await get_tree().process_frame
		f += 1
		var l := _luce()
		if ris.regia.t < 6.0:
			festa_max = maxf(festa_max, l)
		if ris.regia.t > 6.0 and ris.regia.t < 28.0:
			buio = buio + 1.0 / 60.0 if l < 0.05 else 0.0
			buio_max = maxf(buio_max, buio)
		var ora := cuore.posti_delle_paia()
		for i in 6:
			if not ora[i].is_equal_approx(prima[i]):
				if l > 0.05 and luce_prima > 0.05:
					mosse_viste += 1
				break
		prima = ora
		luce_prima = l
	for r in ris.regia.tabella():
		if visti.has(r[1]):
			ritardi = maxf(ritardi, float(visti[r[1]]) - float(r[0]))
	check(visti.size() >= ris.regia.tabella().size() - 1, "tutte le righe della tabella sono passate (%d)" % visti.size())
	check(ritardi <= 0.018, "ognuna al suo secondo, a un fotogramma (al più %.0f ms dopo)" % (ritardi * 1000.0))
	check(porta[0] >= 0.0 and porta[0] < 1.5, "la porta è libera a %.1f s" % porta[0])
	check(absf(lezione[0] - 26.75) < 0.05, "la lezione finisce a %.2f s" % lezione[0])
	check(mosse_viste == 0, "gli stivaletti non si muovono mai alla luce (%d)" % mosse_viste)
	check(festa_max > 15.0, "la festa è piena luce (%.0f)" % festa_max)
	check(buio_max > 3.0 and buio_max < 4.0, "il nero vero dura %.1f s di fila" % buio_max)
	check(finito[0] == 1 and ris.finito, "il risveglio finisce, una volta sola")
	check(ris.paratie.all(func(x): return bool(x.save_state().get("chiusa", false))), "le paratie sono giù")
	check(ris.pompe.all(func(x): return x.stato == Pompa.Stato.FERMA) and cuore.quante_accese() == 0, "il cuore si è fermato")
	check(ris.regia.paperella != null and absf(tec.to_local(ris.regia.paperella.global_position).y - 0.16) < 0.01, "la paperella è appoggiata sul bordo")
	check(is_equal_approx(LuciBianche.fattore, 0.4), "le luci bianche sono tornate al loro 40%%")
	check(not ris.lezione_in_corso, "e lei è libera di andare altrove")

	print("Ripartendo dopo")
	var dati := ris.save_state()
	await _monta()
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	ris.load_state(dati)
	await _frames(30)
	check(ris.finito and ris.regia == null and not ris.porta.bloccata, "niente replica, la porta è libera")
	ris._risveglio()
	check(ris.regia == null, "e la leva non lo rifà")

	print("Chi esce")
	for quando in [2.0, 10.0]:
		await _monta()
		finito[0] = 0
		ris.risveglio_finito.connect(func(): finito[0] += 1)
		ris._risveglio()
		while ris.regia.t < quando:
			await get_tree().process_frame
		ris.porta.apri()
		p.teleport(tec.global_transform * Vector3(49.0, 0.05, 1.4), 0.0, 0.0)
		p.process_mode = Node.PROCESS_MODE_DISABLED     # (qui il raccordo non c'è: non deve cadere)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await _frames(2)
		check(ris.finito and finito[0] == 1, "uscito a %.0f s: il risveglio è fatto e salvato" % quando)
		while ris.regia.t < 22.0:
			await get_tree().process_frame
		check(ris.regia.versione == &"corridoio" and ris.regia._porta.visible, "e la mano lo raggiunge nel corridoio")
		while ris.regia.in_corso:
			await get_tree().process_frame
		check(finito[0] == 1, "finito una volta sola")

	print("Riduci i lampi")
	Grafica.valori["riduci_lampi"] = true
	await _monta()
	ris._risveglio()
	while ris.regia.t < 1.1:
		await get_tree().process_frame
	var l1: float = ((tec.get_node(^"LuciTecnici") as LookTecnici).buio.luci["festa_1"] as Light3D).light_energy
	while ris.regia.t < 1.45:
		await get_tree().process_frame
	var l2: float = ((tec.get_node(^"LuciTecnici") as LookTecnici).buio.luci["festa_1"] as Light3D).light_energy
	check(l1 < l2 * 0.5 and l2 > 0.0, "i banchi salgono in 0,4 s (%.1f -> %.1f)" % [l1, l2])
	Grafica.valori["riduci_lampi"] = false
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
