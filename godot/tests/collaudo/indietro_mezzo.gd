extends Node
## Si torna sui propri passi nelle zone di mezzo: da ogni partenza di prova si cammina all'indietro lungo la strada già fatta (indietro_mezzo.txt), e poi
## di nuovo avanti fino a dove si era partiti. Una porta chiusa va bene; cadere nel vuoto, morire da soli o non poter più tornare no.
## Uso: ... --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/indietro_mezzo.gd <cartella> [partenza=pozze,camerini] --senza-riscaldamento

const PASSI := preload("res://tests/strada_passi.gd")
var s: PASSI
var a := {}
var _ok := 0
var _ko := 0
var p: Player:
	get:
		return GameState.player if GameState.player and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() else null


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	_ok += int(c)
	_ko += int(not c)
	print("  ok    " if c else "  FALLITO ", cosa)


func _run() -> void:
	for x in OS.get_cmdline_user_args().slice(1):
		if "=" in x:
			a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	Game.pause_on_focus_loss = false
	Game.come_nel_gioco = true
	Regista.attivo = true
	Grafica.salva_su_disco = false
	s = PASSI.new(self, check)
	await get_tree().process_frame
	var quali := String(a.get("partenza", "")).split(",", false)
	for riga in FileAccess.get_file_as_string("res://tests/collaudo/indietro_mezzo.txt").split("\n", false):
		var c := riga.split(";")
		var id := c[0].strip_edges()
		if riga.begins_with("#") or (not quali.is_empty() and not id in quali):
			continue
		var punti: Array[Vector3] = []
		for q in c.slice(1):
			var f := q.split_floats(",")
			punti.append(Vector3(f[0], f[1], f[2]))
		await _torna(id, punti)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


func _torna(id: String, punti: Array[Vector3]) -> void:
	print("== ", id)
	check(MenuProva.parti(get_tree(), id), "%s: la partenza c'è" % id)
	if not MenuProva.PARTENZE.any(func(q: Dictionary) -> bool: return q["id"] == id):
		return
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
		var sc := get_tree().current_scene
		if p and not GameState.is_restoring() and sc and sc.scene_file_path.contains("sala_principale") and get_tree().root.get_node_or_null(^"SogliaCaricamento") == null:
			break
	if p == null:
		check(false, "%s: non si arriva" % id)
		return
	await s.finche(func() -> bool: return p != null and p.input_enabled, 20.0)
	await s.passi(90)
	var casa := p.global_position
	print("  si parte da ", casa.snappedf(0.01))
	var fatti := await _cammina(id, "indietro", punti)
	# e di nuovo avanti
	var avanti := punti.slice(0, fatti)
	avanti.reverse()
	avanti.append(casa)
	var n := await _cammina(id, "avanti", avanti)
	if p and not GameState.is_dying:
		check(p.global_position.distance_to(casa) < 1.5, "%s: si torna dove si era (%s, da lì %.1f m)" % [id, p.global_position.snappedf(0.01), p.global_position.distance_to(casa)])
	print("  %s: %d punti indietro su %d, %d avanti su %d" % [id, fatti, punti.size(), n, avanti.size()])


## I punti raggiunti. Si ferma alla prima cosa che non lascia passare, e dice che cos'è.
func _cammina(id: String, verso: String, punti: Array[Vector3]) -> int:
	for k in punti.size():
		if p == null or GameState.is_dying:
			check(false, "%s %s: si muore verso il punto %d (%s), causa %s" % [id, verso, k, punti[k].snappedf(0.1), GameState.last_death_cause])
			return k
		var arrivato := await s.cammina(punti[k], 6.0, 0.45)
		if p == null or GameState.is_dying:
			check(false, "%s %s: si muore verso il punto %d (%s), causa %s" % [id, verso, k, punti[k].snappedf(0.1), GameState.last_death_cause])
			return k
		if p.global_position.y < punti[k].y - 2.5:
			check(false, "%s %s: si cade, in %s verso il punto %d (%s)" % [id, verso, p.global_position.snappedf(0.1), k, punti[k].snappedf(0.1)])
			return k
		if not arrivato:
			print("  %s %s: fermo in %s verso il punto %d (%s)%s" % [id, verso, p.global_position.snappedf(0.01), k, punti[k].snappedf(0.1), s.contro_chi()])
			return k
	check(true, "%s %s: tutta la strada, fino a %s" % [id, verso, p.global_position.snappedf(0.1)])
	return punti.size()
