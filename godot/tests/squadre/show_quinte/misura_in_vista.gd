extends Node
## Quanto si vede lei nel teatro, dal faro che si accende al palco, per chi gioca senza perdere tempo (non è un test).
## Le due paure della 0.8.0: lei che ti ruba l'ombra (segno B, una volta sola: dura il giusto, non ti prende, e alla fine è
## tutto al suo posto) e il riflesso che disobbedisce (prima non ci sei, poi ti copia, poi alza la mano e passa dai costumi).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/misura_in_vista.gd

var _ok := 0
var _no := 0
var zona: QuinteShow
var p: Player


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
	var r := Node3D.new()
	r.name = "ProvaPaure"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as QuinteShow
	zona.position = QuinteShow.ORIGINE
	r.add_child(zona)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var g := zona.regola
	zona.stato_recita = 2
	g.letale = false
	p.teleport(zona.to_global(Vector3(0, TeatroOmbre.PLATEA + 0.05, 11.5)))
	await fisica(5)
	g.due_ombre()
	await conta(60 * 9)
	g.comincia(0)
	p.teleport(zona.to_global(TeatroOmbre.passerella(0.75)) + Vector3(0, 0.05, 0))
	for s: int in [0, 1]:
		while g.stato != OmbraEsca.Stato.BUIO or g.segno != s:
			await conta(1)
		await cammina(OmbraEsca.SEGNI[s + 1])
	while g.stato != OmbraEsca.Stato.SFILATA:
		await conta(1)
	while g.stato == OmbraEsca.Stato.SFILATA:
		await cammina(g.passo_faro + 0.3, false, 0.2)
		await conta(6)
	await cammina(TeatroOmbre.LUNGA)
	for k in _tempi:
		print("  in vista %-22s %.1f s" % [k, _tempi[k] / 60.0])
	get_tree().quit()


var _tempi := {}


func conta(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		_segna()


func _segna() -> void:
	var g := zona.regola
	var st := String(OmbraEsca.Stato.keys()[g.stato])
	if g.lei.presenza > 0.15:
		_tempi["ombra " + st] = _tempi.get("ombra " + st, 0) + 1
	if g.acqua.fase in [AcquaDiLei.Fase.ESCE, AcquaDiLei.Fase.SU, AcquaDiLei.Fase.SCENDE]:
		_tempi["corpo " + st] = _tempi.get("corpo " + st, 0) + 1


## Cammina col giocatore vero lungo la passerella fino a [param s1], a passo (i comandi, non il teletrasporto).
func cammina(s1: float, corri := false, limite := 20.0) -> float:
	var t := 0.0
	while t < limite and not GameState.is_dying:
		var q: Array = TeatroOmbre.dove(zona.to_local(p.global_position))
		if q[0] >= s1 - 0.15:
			break
		var meta := zona.to_global(TeatroOmbre.passerella(minf(float(q[0]) + 0.9, TeatroOmbre.LUNGA)))
		verso(meta)
		Input.action_press(&"move_forward")
		if corri:
			Input.action_press(&"sprint")
		await conta(1)
		t += 1.0 / 60.0
	fermo()
	return t


func verso(meta: Vector3) -> void:
	var d := meta - p.global_position
	p.set_look(atan2(-d.x, -d.z), 0.0)


func fermo() -> void:
	Input.action_release(&"move_forward")
	if InputMap.has_action(&"sprint"):
		Input.action_release(&"sprint")
