extends Node
## CI: {"nome": "Camerini, teatro, deposito, vasca dello show, retro della giostra: le lampade seguono le regole del gioco di prima"}
## Le regole di luce delle zone di scena, contate sulle luci vere montate dal gioco:
## 1. ogni luce ha la meta «risveglio_ignora»: ripartendo da un checkpoint il blackout della sala non la spegne;
## 2. niente trucchi per restare fuori dal 40%: «jilly_» nel percorso solo sulle luci di lei, niente ruolo diverso da «pratica»;
## 3. niente luce larga: portata fino a 12 m (14 il lucernario della vasca, che è alta 12), attenuazione da 1 in su. I fasci stretti (il
##    seguipersona, la lavagna luminosa, i fari del palco: fino a 40 gradi) non contano: sono macchie, non riempimento;
## 4. niente rosa acceso senza di lei;
## 5. i neon restano accesi anche se il blackout della sala passa da loro;
## 6. la foresta dei costumi è accesa dovunque la si veda dal suo vano: non compare davanti agli occhi di chi entra.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/scena/test_luci_scena.gd

## Le luci di lei, coi loro nodi. (I fari colorati del palco si accendono solo nello spettacolo, con lei sotto; il lumino da notte lo
## accende la sua guida, scripts/luce, quando resti fermo al buio.)
const SUE := ["RosaSulViso", "RosaSottoIlPalco", "LeiDietroIlTelo", "LeiNellaFossa", "UnNastroNonEUnNastro", "FaroDelPalco", "LuceSottacqua", "Lumino"]

var _ok := 0
var _no := 0
var r: Node3D


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  %s %s" % ["OK " if v else "NO ", cosa])


func _ready() -> void:
	_run.call_deferred()


func fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	r = Node3D.new()
	r.name = "ProvaLuci"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.teleport(Vector3(0, 60, 0), 0.0, 0.0)

	var q := (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as Node3D
	q.position = QuinteShow.ORIGINE
	await _zona("camerini e teatro", q, 12.0)
	for d: Array in [[Vector3(-32.4, 0, 42.1), true], [Vector3(-33.0, 0, 42.2), true], [Vector3(-34.1, 0, 43.2), true], [Vector3(-35.0, 0, 41.4), true],
			[Vector3(-42.0, 0, 47.0), true], [Vector3(-30.0, 0, 42.1), false], [Vector3(-36.65, 0, 40.6), false], [Vector3(-38.5, 0, 42.5), false]]:
		check(QuinteShow.si_vede_la_foresta(d[0]) == d[1], "da %s la foresta dei costumi %s" % [d[0], "si vede, ed è accesa" if d[1] else "non si vede, ed è spenta"])
	var v := VascaShow.new()
	v.set(&"spettacolo", false)
	v.position = VascaShow.POSTO_NEL_MONDO
	await _zona("vasca dello show", v, 14.0)
	var l := LabirintoCieli.new()
	r.add_child(l)
	await l.costruisci()
	await _guarda("retro della giostra", l, 12.0)
	l.free()
	GameState.snapshot["order"] = 150
	var d := DepositoARichiesta.new()
	d.name = "Deposito"
	r.add_child(d)
	var da := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(DepositoARichiesta.ZONA) and Time.get_ticks_msec() - da < 60000:
		await get_tree().process_frame
	await _guarda("deposito dei premi", d, 12.0)
	d.queue_free()
	print("RISULTATO: %d ok, %d no" % [_ok, _no])
	get_tree().quit(1 if _no else 0)


func _zona(nome: String, n: Node3D, larga: float) -> void:
	r.add_child(n)
	await _guarda(nome, n, larga)
	n.queue_free()
	await fisica(4)


func _guarda(nome: String, n: Node3D, larga: float) -> void:
	await fisica(40)
	var luci := n.find_children("*", "Light3D", true, false)
	print(nome, ": ", luci.size(), " luci")
	check(luci.size() > 0, "le luci ci sono")
	var senza := PackedStringArray()
	var trucchi := PackedStringArray()
	var larghe := PackedStringArray()
	var rosa := PackedStringArray()
	for l: Light3D in luci:
		var via := String(n.get_path_to(l))
		if not l.has_meta(&"risveglio_ignora") and not LuciRisveglio._di_emergenza(l):
			senza.append(via)
		if ("jilly_" in via or l.get_meta(&"ruolo_luce", &"pratica") != &"pratica") and not _sua(via):
			trucchi.append(via)
		var portata := l.get_param(Light3D.PARAM_RANGE)
		var fascio := l is SpotLight3D and ((l as SpotLight3D).spot_angle <= 40.0 or l.light_cull_mask == TeloOmbre.STRATO_TELO) or _sua(via)
		if not l is DirectionalLight3D and not fascio and (portata > larga + 0.01 or (portata > 6.0 and l.get_param(Light3D.PARAM_ATTENUATION) < 0.99)):
			larghe.append("%s (%.1f m, attenuazione %.2f)" % [via, portata, l.get_param(Light3D.PARAM_ATTENUATION)])
		var c := l.light_color
		if l.is_visible_in_tree() and l.light_energy > 0.02 and c.r > 0.8 and c.b > 0.3 and c.g < 0.62 and c.b > c.g and not _sua(via):
			rosa.append("%s (%s, %.2f)" % [via, c.to_html(false), l.light_energy])
	check(senza.is_empty(), "il blackout della sala non ne spegne nessuna %s" % ", ".join(senza.slice(0, 8)))
	check(trucchi.is_empty(), "nessuna resta fuori dal 40%% con un trucco %s" % ", ".join(trucchi.slice(0, 8)))
	check(larghe.is_empty(), "nessuna luce di riempimento %s" % ", ".join(larghe.slice(0, 8)))
	check(rosa.is_empty(), "niente rosa senza di lei %s" % ", ".join(rosa.slice(0, 8)))
	var neon := n.find_children("*", "Neon", true, false)
	for x: Neon in neon:
		var prima := x.modalita
		x.spegni(true)
		check(x.modalita == prima or prima == Neon.Modalita.SPENTO, "il neon %s resta della sua zona" % x.name)


func _sua(via: String) -> bool:
	for s: String in SUE:
		if s in via:
			return true
	return false
