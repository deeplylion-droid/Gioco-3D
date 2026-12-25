extends Node
## Test di quello che accompagna la sala pompe (build di stupore, tecnici 5 e 6), senza la sala:
## - le vene: cominciano dopo dodici passi, stanno di fianco (mai avanti, mai più indietro di 2 m) a passo, da fermi e
##   di corsa; alla porta di servizio se ne vanno e non tornano;
## - i passi sulla griglia: partono da soli dopo la prima pompa, una volta sola, si fermano sopra la vasca, finiscono;
## - la mano nel monitor: una volta sola, solo nella neve, solo da vicino.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/tecnici/test_vene_passi.gd

const SCENA := "res://tests/tecnici/tecnici_gioco.tscn"
const PLAYER := preload("res://scenes/player/player.tscn")
var _ok := 0
var _ko := 0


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


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"risalita_subito", true)
	var scena := (load(SCENA) as PackedScene).instantiate()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var tec := scena.get_node(^"Tecnici") as Node3D
	var p := PLAYER.instantiate() as Player
	p.position = tec.transform * Vector3(43.0, 0.05, 0.6)
	scena.add_child(p)
	await _frames(10)
	# (si muove a mano, lungo la strada: qui si prova la luce, non le gambe)
	p.process_mode = Node.PROCESS_MODE_DISABLED

	print("I passi sulla griglia")
	var ris := tec.find_child("Risveglio", true, false) as RisveglioSalaPompe
	var passi := tec.get(&"passi") as PassiSullaGriglia
	var volte := [0, 0]
	passi.cominciati.connect(func(): volte[0] += 1)
	passi.finiti.connect(func(): volte[1] += 1)
	ris._turbina_accesa(0)
	var fermo := 0
	var piu_basso := INF
	var prima := Vector3.ZERO
	for i in 60 * 16:
		await get_tree().process_frame
		if passi.in_corso and passi._corpo:
			var c := passi._corpo.position
			fermo = fermo + 1 if c.is_equal_approx(prima) else maxi(fermo, 0)
			prima = c
			for g in passi._gambe:
				piu_basso = minf(piu_basso, g.position.y)
		if volte[1] > 0:
			break
	check(volte[0] == 1 and volte[1] == 1, "dopo la prima pompa qualcuno cammina sulla griglia, e se ne va")
	check(piu_basso >= PassiSullaGriglia.GRIGLIA - 0.001, "i piedi stanno sulla griglia, mai dentro")
	check(fermo > 120, "si ferma sopra la vasca (%.1f s)" % (fermo / 60.0))
	check(not passi.avvia(), "una volta sola")

	print("Le vene")
	var vene := (tec.get_node(^"RaccordoARichiesta") as RaccordoARichiesta).vene
	check(vene != null, "i manicotti ci sono")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var andata := [0, 0]
	vene.si_accende.connect(func(): andata[0] += 1)
	vene.se_ne_va.connect(func(): andata[1] += 1)
	var s := 0.0
	var peggio := {}
	var avanti := 0.0
	# a passo, fermo, di corsa
	for tratto in [["a passo", 3.2, 3.0], ["fermo", 0.0, 1.5], ["di corsa", 5.8, 1.4]]:
		peggio[tratto[0]] = 0.0
		for i in int(float(tratto[2]) * 60.0):
			s += float(tratto[1]) / 60.0
			p.global_position = tec.global_transform * _punto(vene, s)
			await get_tree().process_frame
			if vene.attiva and vene.forza > 0.6:
				peggio[tratto[0]] = maxf(peggio[tratto[0]], s - vene.testa)
				avanti = maxf(avanti, vene.testa - s)
		check(peggio[tratto[0]] < 2.0, "%s ti sta accanto (al più %.1f m dietro)" % [tratto[0], peggio[tratto[0]]])
	check(andata[0] == 1 and avanti < 0.05, "si accende una volta, mai davanti a te")
	check(vene._luce.visible and vene._luce.light_energy <= 1.71, "con una luce sola")
	while s < vene.lunghezza():
		s += 3.2 / 60.0
		p.global_position = tec.global_transform * _punto(vene, s)
		await get_tree().process_frame
	await _frames(90)
	check(andata[1] == 1 and vene.forza == 0.0 and not vene._luce.visible, "in cima se ne va")
	p.global_position = tec.global_transform * _punto(vene, 5.0)
	await _frames(60)
	check(andata[0] == 1, "e non torna")

	print("La mano nel monitor")
	var mon := ris.monitor
	var cam := p.camera
	p.process_mode = Node.PROCESS_MODE_INHERIT
	p.teleport(tec.global_transform * Vector3(41.45, 0.02, 1.5), 0.0, 0.0)
	await _frames(3)
	check(mon.mostra_neve_attiva() and not mon.mano_fatta, "c'è la neve e basta")
	p.look_at_point(mon._luce.global_position)
	await _frames(60)
	check(not mon.mano_fatta, "guardarla un attimo non fa niente")
	await _frames(90)
	check(mon.mano_fatta, "restare lì sì")
	await _frames(120)
	check(is_zero_approx(float(mon._materiale.get_shader_parameter(&"mano"))), "poi se ne va")
	check(mon.save_state()["mano"] == true and cam != null, "e resta fatto")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


func _punto(v: Vene, s: float) -> Vector3:
	for i in range(1, Vene.STRADA.size()):
		if s <= v._lung[i]:
			return (Vene.STRADA[i - 1] as Vector3).lerp(Vene.STRADA[i], (s - v._lung[i - 1]) / (v._lung[i] - v._lung[i - 1]))
	return Vene.STRADA[-1]
