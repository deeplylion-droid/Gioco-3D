extends Node
## La lingua dell'acqua in una vasca vera della sala: prima e dopo, i cinque stati, dagli occhi del giocatore.
## La sala si carica per parti (CLAUDE.md, Memoria) e si accendono solo le mesh vicine alla camera.
## Uso: tools/scatto_sicuro.sh res://tests/collaudo/scatti_lingua_acqua.gd <cartella> [vista,...] [quali,...] [preset]

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Vasche", "Piscina/Pozza", "Piscina/AcquaPozza"]
const TECNICI := "res://scenes/tecnici/tecnici.tscn"
const VISTE := {
	"arrivo": [Vector3(-10.6, 1.6, 8.6), Vector3(-13.6, 0.1, 1.0)],
	"accucciato": [Vector3(-8.3, 1.0, 5.2), Vector3(-14.5, 0.2, 0.2)],
	"bordo": [Vector3(-11.4, 1.6, 7.5), Vector3(-12.6, -0.3, 4.6)],
	"piscina": [Vector3(1.5, 0.7, -8.6), Vector3(-0.6, -1.7, 0.5)],
	"riva_soglia": [Vector3(0.0, 1.6, 17.0), Vector3(0.0, -1.0, 0.0)],
	"riva_meta": [Vector3(2.4, 1.6, 7.2), Vector3(-0.3, -1.6, -2.2)],
	"riva_vicino": [Vector3(1.6, -0.1, -6.4), Vector3(-0.2, -1.6, -2.6)],
	"pompe": [Vector3(39.6, 1.6, 3.1), Vector3(36.0, -0.2, 0.4)],
	"soffitto": [Vector3(-8.6, 1.6, 6.8), Vector3(-15.5, 1.6, 0.0)],
}
const LEI := Vector3(-12.9, 0.0, 3.2)
var raggio := 10.0
const NOMI := {"piscina": &"AcquaPozza", "riva_soglia": &"AcquaPozza", "riva_meta": &"AcquaPozza", "riva_vicino": &"AcquaPozza", "pompe": &"AcquaVascaRaccolta"}

var _radice: Node3D
var _look: LookSala
var _prima := {}
var _accese := {}
var _luce: OmniLight3D
var _acqua: WaterBody
var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[1]
	var viste: PackedStringArray = a[2].split(",") if a.size() > 2 and a[2] else PackedStringArray(["arrivo"])
	var quali: PackedStringArray = a[3].split(",") if a.size() > 3 and a[3] \
			else PackedStringArray(["prima", "calma", "ce", "arriva", "specchio", "esce"])
	var preset := a[4] if a.size() > 4 else "alto"
	DirAccess.make_dir_recursive_absolute(_out)
	if viste[0].begins_with("riva"):      # la riva si guarda da lontano
		raggio = 26.0
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(preset)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO if viste[0] == "pompe" or viste[0].begins_with("riva") else GameState.Luci.BLACKOUT)
	_radice = Node3D.new()
	get_tree().node_added.connect(_aggiunto)
	# la vista "pompe" sta da sola nei tecnici: si carica quella scena al posto della sala
	var pompe := viste[0] == "pompe"
	var tutta := (load(TECNICI if pompe else SALA) as PackedScene).instantiate()
	if pompe:
		_radice.add_child(tutta)
	for percorso in ([] if pompe else PARTI):
		var n := tutta.get_node(NodePath(percorso)) as Node3D
		n.get_parent().remove_child(n)
		_radice.add_child(n)
		if n is LookSala:
			_look = n
	if not pompe:
		tutta.free()
	var we := WorldEnvironment.new()
	if _look:
		we.environment = _look.ambiente
		we.camera_attributes = _look.attributi_camera
	if not pompe:       # (i tecnici si fanno l'ambiente da sé: LookTecnici)
		_radice.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 60.0
	_radice.add_child(cam)
	# una cubemap sola, quella della vasca che si guarda (sei disegni della sala l'una)
	for w in _radice.find_children("*", "WaterBody", true, false):
		w.capture_env_cubemap = w.name == NOMI.get(viste[0], &"AcquaVascaArrivo")
	get_tree().root.add_child(_radice)
	cam.make_current()
	cam.global_position = VISTE[viste[0]][0]
	cam.look_at(VISTE[viste[0]][1])
	_acqua = _radice.find_child(NOMI.get(viste[0], "AcquaVascaArrivo"), true, false)
	_luce = OmniLight3D.new()
	_luce.light_color = AcquaDiLei.ROSA
	_luce.light_energy = AcquaDiLei.LUCE_SOTTO
	_luce.omni_range = AcquaDiLei.LUCE_SOTTO_PORTATA
	_luce.light_volumetric_fog_energy = 3.0
	_radice.add_child(_luce)
	_luce.global_position = Vector3(LEI.x, _acqua.level - 0.6, LEI.z) if viste[0] not in NOMI \
			else Vector3(_acqua.global_position.x, _acqua.level - 0.5, _acqua.global_position.z - 1.0)
	_luce.visible = false
	Nave.ferma_a(0.6)
	_accendi(VISTE[viste[0]][0], VISTE[viste[0]][1])
	for i in 3:
		await get_tree().process_frame
	# i riflessi di riserva devono esserci già (in gioco si fanno durante il caricamento)
	for i in 60:
		if _acqua.material.get_shader_parameter("env_cubemap_valid"):
			break
		await get_tree().process_frame
	print("cubemap a %d ms, luce media sul pelo %s" % [Time.get_ticks_msec(), _acqua.luce_media])
	if quali[0] == "misura":
		await _misura()
		OS.kill(OS.get_process_id())
	for nome in viste:
		cam.global_position = VISTE[nome][0]
		cam.look_at(VISTE[nome][1])
		_accendi(VISTE[nome][0], VISTE[nome][1])
		for q in quali:
			await _stato(q)
			await RenderingServer.frame_post_draw
			var f := _out.path_join("%s_%s_%s.jpg" % [nome, q, preset])
			get_viewport().get_texture().get_image().save_jpg(f, 0.92)
			var dd := WaterManager.lingua.doppio
			if dd and dd.in_corso:
				dd.viewport.get_texture().get_image().save_png(f.get_basename() + "_specchio.png")
				print("doppio %s copia %s visibile %s camera %s" % [_acqua.material.get_shader_parameter(&"doppio"),
						dd._copia.global_position, dd._copia.is_visible_in_tree(), dd.camera.global_position])
			print("salvato ", f, " a %d ms" % Time.get_ticks_msec())
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	# (di netto: col renderer software la chiusura normale a volte resta appesa)
	OS.kill(OS.get_process_id())


## Quanto pesa ogni pezzo dell'acqua nella vista: spento uno alla volta, tempo di disegno in media. Il renderer è software:
## contano i rapporti, non i millisecondi.
func _misura() -> void:
	await _stato("ce")
	var m: ShaderMaterial = _acqua.material
	var pelo: MeshInstance3D = _acqua.get_surface()
	var bagnati: Array[ShaderMaterial] = []
	for g in _radice.find_children("*", "MeshInstance3D", true, false):
		if not g.visible or g.mesh == null:
			continue
		for i in g.mesh.get_surface_count():
			var x: Material = g.get_active_material(i)
			if x is ShaderMaterial and x.shader and x.shader.resource_path.ends_with("wet_surface.gdshader") and not x in bagnati:
				bagnati.append(x)
	print("materiali bagnati in vista ", bagnati.size())
	var parti := [
		["tutto", func(_s): pass],
		["pelo nascosto", func(s): pelo.visible = not s],
		["senza SSR", func(s): m.set_shader_parameter(&"reflection_mode", 0 if s else 1)],
		["SSR a 24 passi", func(s): m.set_shader_parameter(&"ssr_steps", 24 if s else 40)],
		["senza dispersione", func(s): m.set_shader_parameter(&"refraction_dispersion", 0.0 if s else 0.02)],
		["muri senza vene", func(s): for x in bagnati: x.set_shader_parameter(&"rimbalzo", 0.0 if s else 6.0)],
		["qualita' media dell'acqua", func(s): RenderingServer.global_shader_parameter_set("water_quality", 1 if s else 2)],
		["qualita' bassa dell'acqua", func(s): RenderingServer.global_shader_parameter_set("water_quality", 0 if s else 2)],
		["tutto, di nuovo", func(_s): pass],
	]
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for p in parti:
		(p[1] as Callable).call(true)
		for i in 3:
			await RenderingServer.frame_post_draw
		var gpu := 0.0
		var t0 := Time.get_ticks_usec()
		for i in 6:
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		print("MISURA %-28s gpu %7.1f ms  fotogramma %7.1f ms" % [p[0], gpu / 6.0, (Time.get_ticks_usec() - t0) / 6000.0])
		(p[1] as Callable).call(false)
	print("salvato misura")


func _stato(q: String) -> void:
	# pende-1, pende0, pende1: calma, con la nave ferma a quel punto del rollio
	# (telo-1, telo1: com'era prima, col disco di mosaico ancora fra i trasparenti)
	if q.begins_with("pende") or q.begins_with("telo"):
		Nave.imposta_forza(0.6, 0.0)
		Nave.ferma_a(float(q.trim_prefix("pende").trim_prefix("telo")))
		var disco := _radice.find_child("sala_piscina_rosa_venti", true, false) as MeshInstance3D
		if _disco == null:
			_disco = disco.get_surface_override_material(0)
		disco.set_surface_override_material(0, null if q.begins_with("telo") else _disco)
	var dopo := not q.begins_with("prima")
	if _stile_dopo == null:
		_stile_dopo = _acqua.style
	_acqua.style = _stile_dopo if dopo else _di_prima(_stile_dopo)
	_acqua.bordo_libero = 0.12 if dopo else 0.0
	LinguaAcqua.attiva = dopo
	WaterManager.lingua.set_process(false)
	_luce.visible = not (q in ["calma", "prima", "esce"] or q.begins_with("ricordo") or q.begins_with("pende") or q.begins_with("telo"))
	if dopo and _luce.visible:
		WaterManager.lingua.registra_luce(_luce)
	else:
		WaterManager.lingua.lascia_luce(_luce)
	var p := _luce.global_position
	# (il ricordo di uno scatto prima non deve restare in quello dopo)
	var gia := _acqua.get_node_or_null(^"Ricordo")
	if gia:
		gia.free()
	LinguaAcqua.segno(LinguaAcqua.Stato.CALMA)
	_passa(9.0)
	match q:
		"ce":
			LinguaAcqua.segno(LinguaAcqua.Stato.CE, p)
			_passa(3.0)
		"arriva", "specchio", "esce":
			LinguaAcqua.segno(LinguaAcqua.Stato.ARRIVA, p)
			_passa(3.0)
			if q != "arriva":
				LinguaAcqua.segno(LinguaAcqua.Stato.SPECCHIO, p)
				_passa(0.4)
			if q == "esce":
				LinguaAcqua.segno(LinguaAcqua.Stato.ESCE, p)
				_passa(0.25)
	if q.begins_with("ricordo"):
		# ricordo30: la cresta al 30% della vasca (dal muro a sud verso la spiaggia)
		LinguaAcqua.segno(LinguaAcqua.Stato.CALMA)
		_passa(9.0)
		print("ricordo ", RicordoAcqua.passa(_acqua))
		var ric: RicordoAcqua = _acqua.get_node(^"Ricordo")
		ric.set_process(false)
		ric._fronte = lerpf(-ric._mezza, ric._mezza, float(q.substr(7)) / 100.0)
		ric._scrivi()
	if q in ["riflesso_arriva", "riflesso"]:
		# il doppio, con lei vera (nascosta) e i suoi materiali
		if _specchio == null:
			_specchio = AcquaDiLei.new()
			_radice.add_child(_specchio)
			_specchio.set_physics_process(false)
			_specchio._assicura_lei()
		var cam := get_viewport().get_camera_3d()
		var d := WaterManager.lingua.doppio
		if d == null:
			d = DoppioAcqua.new()
			WaterManager.lingua.doppio = d
			WaterManager.lingua.add_child(d)
		LinguaAcqua.segno(LinguaAcqua.Stato.ARRIVA, p)
		_passa(3.0)
		if q == "riflesso":
			LinguaAcqua.segno(LinguaAcqua.Stato.SPECCHIO, p)
			_passa(0.4)
		if not d.in_corso:
			d.comincia(_specchio._lei, _acqua, Vector3(p.x, _acqua.level, p.z), cam.global_position)
			for m in d._copia.find_children("*", "GeometryInstance3D", true, false):
				m.visible = not String(m.name).contains("Cornea") and not String(m.name) in ["Medusa_Denti", "Medusa_Gola", "Medusa_Strappo"]
			d._ap.advance(1.9)
			d._quanto = 1.0
	WaterManager.lingua._scrivi()
	for i in 2:
		await get_tree().process_frame


var _disco: Material
var _specchio: AcquaDiLei
var _stile_dopo: WaterStyle


## Lo stile della 0.6.1: quello scura è cambiato, gli altri non avevano le onde vive.
func _di_prima(st: WaterStyle) -> WaterStyle:
	if st.resource_path.ends_with("stile_3_scura.tres"):
		return load("res://proposte/acqua/stile_3_scura_prima.tres")
	if st.resource_path.ends_with("stile_2_torbida.tres"):
		return load("res://proposte/acqua/stile_2_torbida_prima.tres")
	var v := st.duplicate() as WaterStyle
	v.onde_forza = 0.0
	return v


func _passa(s: float) -> void:
	for i in int(s * 60.0):
		WaterManager.lingua.avanza(1.0 / 60.0)


func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and _radice and _radice.is_ancestor_of(n) and not _accese.has(n):
		if not _prima.has(n):
			_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func _accendi(da: Vector3, a: Vector3) -> void:
	_accese.clear()
	for n in _radice.find_children("*", "GeometryInstance3D", true, false) + _radice.find_children("Surface", "", true, false):
		var g := n as GeometryInstance3D
		if not _prima.has(g):
			_prima[g] = g.visible
		var b := g.global_transform * g.get_aabb()
		g.visible = bool(_prima[g]) and (da.clamp(b.position, b.end).distance_to(da) < raggio
				or a.clamp(b.position, b.end).distance_to(a) < raggio)
		if g.visible:
			_accese[g] = true
	# il pelo delle acque è un figlio interno: si riaccende da sé
	for w in _radice.find_children("*", "WaterBody", true, false):
		w._apply_level()
	print("mesh accese %d di %d, a %d ms" % [_accese.size(), _prima.size(), Time.get_ticks_msec()])
