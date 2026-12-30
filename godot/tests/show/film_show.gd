extends Node
## Un foglio di fotogrammi di una scena della vasca dello show giocata davvero (la regia, la rete, le animazioni, non pose
## messe a mano): fra uno scatto e l'altro la scena è nascosta, così una scena di un minuto si fa in poco.
## Uso (xvfb, vulkan): run.gd -- res://tests/show/film_show.gd <cartella> <spettacolo|argano|morte|note|spina> t1,t2,...

const PROVA := preload("res://tests/show/prova_show.gd")
var v: VascaShow
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _guarda(q: Vector3) -> void:
	var d := q - (v.to_local(p.global_position) + Vector3.UP * 1.6)
	p.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


## Accende e spegne il disegno, e con lui le increspature (sul Vulkan della CPU costano come un fotogramma).
func _disegna(su: bool) -> void:
	v.visible = su
	p.visible = su
	get_tree().root.scaling_3d_scale = 1.0 if su else 0.25
	var e: Environment = (v.get_parent().get_child(0) as WorldEnvironment).environment
	e.volumetric_fog_enabled = su
	e.ssr_enabled = su
	var pl = v.acque["Vasca"]._planar
	if pl:
		pl.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if su else SubViewport.UPDATE_DISABLED
	for w in v.acque.values():
		if su:
			# (gli schizzi messi in coda mentre l'acqua era ferma arriverebbero tutti insieme: un monte di schiuma)
			if w.ripple_sim:
				w.ripple_sim._pending.clear()
				w.ripple_sim._pending_count = 0
		(w as Node).set_process(su)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scena := a[2]
	var tempi := a[3].split_floats(",")
	get_tree().root.scaling_3d_scale = 1.0
	var tappa: StringName = {"spettacolo": &"tribuna", "argano": &"isola", "morte": &"isola", "note": &"palco", "spina": &"isola"}[scena]
	v = PROVA.crea(self, true, tappa, scena == "spettacolo")
	p = GameState.player
	var e: Environment = (v.get_parent().get_child(0) as WorldEnvironment).environment
	e.ssil_enabled = false
	e.ssao_enabled = false
	p.input_enabled = false
	var hud := get_tree().root.find_child("HUD", true, false)
	if hud:
		hud.set(&"visible", false)
	print("pronta a %d ms" % Time.get_ticks_msec())
	for i in 12:
		await get_tree().physics_frame
	match scena:
		"spettacolo":
			v.regia.siediti()
			await get_tree().physics_frame
		"argano":
			v.rete.riparti(&"bordo")
			v._apri_sipario(false)
			v.luci.riparti(&"bordo")
			v.gommoni[2].intero()
			v.tappa = &"bordo"
			v.argano.imposta(false)
			p.teleport(v.to_global(Vector3(0.3, 0.4, 0.4)), 0.0)
			v.argano.fatto = true
			v.argano.girato.emit()
		"morte":
			v.rete.canotti[4] = ReteShow.Canotto.ORMEGGIO
			v.gommoni[4].metti_subito(ReteShow.ORMEGGI[4])
			await get_tree().physics_frame
			p.teleport(v.to_global(ReteShow.ORMEGGI[4] + Vector3(0, 0.6, 0)), PI)
			v.con_spina = false
			for i in 4:
				await get_tree().process_frame   # (un fotogramma vero, per compilare)
			_disegna(false)
			while not GameState.is_dying:
				await get_tree().physics_frame
		"note":
			p.teleport(v.to_global(VascaShow.POSTO_NOTE), PI)
		"spina":
			v.gommoni[4].ormeggiato = true
			p.teleport(v.to_global(ReteShow.ORMEGGI[4] + Vector3(0, 0.6, 0)), 0.0)
	print("spengo a %d ms" % Time.get_ticks_msec())
	_disegna(false)
	var t := 0.0
	var k := 0
	while k < tempi.size():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if OS.has_environment("SHOW_TEMPI") and int(t * 60) % 30 == 0:
			print("  t %.1f a %d ms" % [t, Time.get_ticks_msec()])
		if scena in ["spettacolo", "argano", "note"]:
			var q := v.lei._pos + Vector3(0, 1.8, 0)
			_guarda(Vector3(0, 3.4, -14.3) * 0.35 + q * 0.65 if scena == "note" else q)
		if scena == "note" and v.campane.attive and int(t * 60) % 75 == 0:
			if v.campane.attesa() >= 0:
				v.campane.suona(v.campane.attesa())
			elif v.campane.coppia == 3 and v.regia.altezza_note == 4 and t > 14.0:
				v.campane.suona(CampaneShow.DO)
		if t < tempi[k]:
			continue
		_disegna(true)
		for i in 5:
			await get_tree().process_frame
		var im := get_viewport().get_texture().get_image()
		im.save_jpg("%s/film_%s_%02d.jpg" % [a[1], scena, k], 0.9)
		print("FOTOGRAMMA %d a %.2f s: scena %s fase %d lei %s modo %d clip %s" % [k, t, v.regia.scena, v.rete.fase, v.lei._pos, v.lei.modo, v.lei._clip])
		_disegna(false)
		k += 1
	_disegna(true)
	get_tree().quit()
