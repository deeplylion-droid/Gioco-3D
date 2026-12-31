extends Node
## Quanto costa ogni vista del gioco: lancia uno dei test degli scatti e, per ogni immagine che salva, misura il fotogramma
## appena disegnato. Le immagini sono le stesse di sempre (servono per il prima e dopo), le misure finiscono in
## <cartella>/misura.json, una voce per immagine:
##   visibile, ombre     disegni, primitive e oggetti (Viewport.get_render_info), media degli ultimi fotogrammi
##   sottoviste          lo stesso per ogni SubViewport che disegna
##   luci                nell'inquadratura: quante, con l'ombra, quali ombre si rifanno a ogni fotogramma e per colpa di chi
##   memoria             MB di texture e buffer sulla scheda, e del processo
##   materiali           nell'inquadratura: superfici, materiali e shader diversi, superfici con uno shader nostro
##   effetti             quelli accesi nell'ambiente, sonde, volumi, particelle, decal, SubViewport
##   pipeline            compilate dall'inizio, e quelle nate disegnando (gli scatti che si sentono giocando)
##   script              i nodi con _process e _physics_process accesi, per script
##   ms                  quanto dura il fotogramma sul renderer software: vale solo per confrontare due versioni
## Uso (una riga di tools/ci/scatti.txt, o a mano sotto il render.lock):
##   nome | MISURA=scatti_sala.gd | misura_costo.gd | {} sala a_ingresso alto_smaa 30
## Gli argomenti sono quelli del test degli scatti. MISURA_ACQUA=2: l'acqua alla qualità del preset alto, come nel gioco.
## MISURA_NAVE=1: la nave dondola, come nel gioco (le immagini allora cambiano da una corsa all'altra).
## MISURA_OMBRE_FERME=1: coi pezzi della sala montati da soli (parti_sala.gd) c'è anche OmbreFerme, che nel gioco sta nella sala.

const FOTOGRAMMI := 6
const TIPI := {"visibile": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, "ombre": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW}
const VOCI := {"oggetti": RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME, "primitive": RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME,
	"disegni": RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME}
const PIPELINE := {"canvas": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, "mesh": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	"superficie": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, "disegno": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	"specializzate": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION}

var cartella := ""
var viste := {}
var _noti := {}
var _giri: Array[Dictionary] = []   # gli ultimi fotogrammi disegnati
var _ultimo_us := 0
var _inizio := Time.get_ticks_msec()
var _pose := {}                     # nodo (id) -> trasformazione nell'ultimo fotogramma
var _mossi: Array = []              # geometrie e luci che si sono mosse nell'ultimo fotogramma
var _scheletri := {}                # scheletro (id) -> ultimo fotogramma in cui la posa è cambiata
var _anima := {}                    # shader (id) -> si muove da solo (il motore rifà le ombre che lo vedono)


func _ready() -> void:
	seed(1)
	var a := OS.get_cmdline_user_args()
	cartella = a[1].trim_prefix("cartella=")
	for x in a:
		if x.begins_with("cartella="):   # (scatti_luce.gd)
			cartella = x.trim_prefix("cartella=")
	DirAccess.make_dir_recursive_absolute(cartella)
	for f in DirAccess.get_files_at(cartella):
		_noti[f] = true
	process_priority = 1000000
	get_tree().node_added.connect(_su_nodo)
	RenderingServer.frame_post_draw.connect(_disegnato)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if OS.has_environment("MISURA_ACQUA"):
		WaterManager.quality_changed.connect(_acqua)
	# (la nave nei test è ferma: per contare quello che costa davvero va fatta dondolare)
	if OS.has_environment("MISURA_NAVE") and has_node(^"/root/Nave"):
		get_node(^"/root/Nave").set(&"attiva", true)
	# (le ombre ferme della sala cominciano dopo 2,5 s di gioco: qui subito, se no i primi scatti pagano quello che chi gioca non paga)
	if ResourceLoader.exists("res://scripts/game/ombre_ferme.gd"):
		(load("res://scripts/game/ombre_ferme.gd") as GDScript).set(&"attesa", 0.02)
	var s: GDScript = load("res://tests/" + OS.get_environment("MISURA"))
	var n: Node = s.new()
	n.name = "Scatti"
	add_child(n)


func _acqua(q: int) -> void:
	var voluta := int(OS.get_environment("MISURA_ACQUA"))
	if q != voluta:
		WaterManager.set_deferred(&"quality", voluta)


func _su_nodo(n: Node) -> void:
	if n is Skeleton3D:
		var id := n.get_instance_id()
		(n as Skeleton3D).skeleton_updated.connect(func() -> void: _scheletri[id] = Engine.get_frames_drawn())


## Dopo ogni disegno: i conti di questo fotogramma, e chi si è mosso da quello prima.
func _disegnato() -> void:
	var ora := Time.get_ticks_usec()
	var vp := get_viewport()
	var g := {"ms": (ora - _ultimo_us) / 1000.0, "cpu": RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()),
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), "conti": _conti(vp.get_viewport_rid()), "sotto": {}}
	for sv: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		var c := _conti(sv.get_viewport_rid())
		if c["visibile"]["disegni"] > 0:
			g["sotto"][String(sv.get_path()).trim_prefix("/root/")] = c
	var cam := vp.get_camera_3d()
	if cam:
		g["occhi"] = cam.get_global_transform_interpolated()
		g["piani"] = cam.get_frustum()
		g["camera"] = [cam.fov, cam.near, cam.far]
	_giri.append(g)
	if _giri.size() > FOTOGRAMMI:
		_giri.pop_front()
	_mossi.clear()
	for n: Node3D in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		if n.is_visible_in_tree():
			var id := n.get_instance_id()
			var t := n.global_transform
			if _pose.has(id) and _pose[id] != t:
				_mossi.append(n)
			_pose[id] = t
	_ultimo_us = Time.get_ticks_usec()


func _conti(v: RID) -> Dictionary:
	var d := {}
	for t: String in TIPI:
		d[t] = {}
		for k: String in VOCI:
			d[t][k] = RenderingServer.viewport_get_render_info(v, TIPI[t], VOCI[k])
	return d


## Un'immagine nuova nella cartella: il fotogramma misurato è l'ultimo disegnato.
func _process(_delta: float) -> void:
	if OS.has_environment("MISURA_OMBRE_FERME") and get_viewport().get_camera_3d() != null:
		OS.unset_environment("MISURA_OMBRE_FERME")
		var sala := get_tree().root.get_node_or_null(^"SalaAPezzi")
		if sala:
			sala.add_child((load("res://scripts/game/ombre_ferme.gd") as GDScript).new())
	for f in DirAccess.get_files_at(cartella):
		if _noti.has(f) or not (f.ends_with(".jpg") or f.ends_with(".png")):
			continue
		_noti[f] = true
		viste[f.get_basename()] = _vista()
		var out := FileAccess.open(cartella.path_join("misura.json"), FileAccess.WRITE)
		out.store_string(JSON.stringify(viste, "\t", false))
		out.close()
		var v: Dictionary = viste[f.get_basename()]
		print("MISURA %s: visibile %s, ombre %s, %.0f ms" % [f.get_basename(), v["visibile"], v["ombre"], v["ms"]])


func _vista() -> Dictionary:
	var v := {}
	for t: String in TIPI:
		v[t] = {}
		for k: String in VOCI:
			v[t][k] = _media(func(g: Dictionary) -> float: return g["conti"][t][k])
	v["ombre_massimo"] = 0
	for g in _giri:
		v["ombre_massimo"] = maxi(v["ombre_massimo"], g["conti"]["ombre"]["primitive"])
	v["sottoviste"] = _giri[-1]["sotto"]
	var ms: Array = _giri.map(func(g: Dictionary) -> float: return g["ms"])
	ms.sort()
	v["ms"] = ms[ms.size() / 2]
	v["cpu_ms"] = _media(func(g: Dictionary) -> float: return g["cpu"])
	v["gpu_ms"] = _media(func(g: Dictionary) -> float: return g["gpu"])
	v["processo_ms"] = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	v["fisica_ms"] = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	v["da_inizio_s"] = (Time.get_ticks_msec() - _inizio) / 1000.0
	v["memoria"] = {"texture": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576,
		"buffer": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576,
		"video": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576,
		"processo": _residente()}
	v["pipeline"] = {}
	for k: String in PIPELINE:
		v["pipeline"][k] = RenderingServer.get_rendering_info(PIPELINE[k])
	v["luci"] = _luci()
	v["materiali"] = _materiali()
	v["effetti"] = _effetti()
	v["script"] = _script()
	v["nodi"] = get_tree().get_node_count()
	return v


func _media(f: Callable) -> int:
	var s := 0.0
	for g in _giri:
		s += float(f.call(g))
	return roundi(s / maxi(_giri.size(), 1))


## Le luci che toccano l'inquadratura, e perché le loro ombre si rifanno: la luce si muove, qualcosa si muove o si anima nella
## sua portata, o un materiale si muove da solo (il motore le rifà a ogni fotogramma).
func _luci() -> Dictionary:
	var d := {"viste": 0, "con_ombra": 0, "spente_con_ombra": [], "rifatte": {}}
	var piani: Array = _giri[-1].get("piani", [])
	if piani.is_empty():
		return d
	var cause := []
	for n: Node3D in _mossi:
		if is_instance_valid(n) and n is GeometryInstance3D and (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			cause.append([_scatola(n), "mosso " + _nome(n)])
	for mi: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or mi.mesh == null:
			continue
		var sk: Skeleton3D = null
		if not mi.skeleton.is_empty():
			sk = mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if sk and int(_scheletri.get(sk.get_instance_id(), -9)) >= Engine.get_frames_drawn() - 2:
			cause.append([_scatola(mi), "scheletro " + _nome(mi)])
		if _si_anima(mi):
			cause.append([_scatola(mi), "materiale " + _nome(mi)])
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree():
			continue
		var b := _scatola(l)
		if not (l is DirectionalLight3D) and not _dentro(b, piani):
			continue
		d["viste"] += 1
		if not l.shadow_enabled:
			continue
		d["con_ombra"] += 1
		if l.light_energy < 0.001:
			d["spente_con_ombra"].append(_nome(l))
		var perche := {}
		if l is DirectionalLight3D:
			perche["direzionale"] = true
		if l in _mossi:
			perche["si muove la luce"] = true
		for c: Array in cause:
			if perche.size() < 6 and b.intersects(c[0]):
				perche[c[1]] = true
		if not perche.is_empty():
			d["rifatte"][_nome(l)] = perche.keys()
	return d


func _materiali() -> Dictionary:
	var d := {"superfici": 0, "con_shader": 0, "materiali": 0, "shader": 0}
	var piani: Array = _giri[-1].get("piani", [])
	var materiali := {}
	var shader := {}
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or not _dentro(_scatola(g), piani):
			continue
		var l: Array[Material] = []
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			for s in (g as MeshInstance3D).mesh.get_surface_count():
				l.append((g as MeshInstance3D).get_active_material(s))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
			var m := (g as MultiMeshInstance3D).multimesh.mesh
			for s in m.get_surface_count():
				l.append(g.material_override if g.material_override else m.surface_get_material(s))
		for m in l:
			d["superfici"] += 1
			while m:
				materiali[m] = true
				if m is ShaderMaterial and (m as ShaderMaterial).shader:
					shader[(m as ShaderMaterial).shader.resource_path] = int(shader.get((m as ShaderMaterial).shader.resource_path, 0)) + 1
					d["con_shader"] += 1
				m = m.next_pass
	d["materiali"] = materiali.size()
	d["shader"] = shader.size()
	d["quali"] = shader
	return d


func _effetti() -> Dictionary:
	var d := {"ambiente": [], "sonde": 0, "sonde_sempre": 0, "nebbie": 0, "particelle": 0, "quante_particelle": 0, "decal": 0, "sottoviste": []}
	var w := get_viewport().world_3d
	var e: Environment = w.environment if w and w.environment else (w.fallback_environment if w else null)
	var c := get_viewport().get_camera_3d()
	if c and c.environment:
		e = c.environment
	if e:
		for k in ["ssao", "ssil", "ssr", "sdfgi", "glow", "fog", "volumetric_fog", "adjustment"]:
			if e.get(k + "_enabled"):
				d["ambiente"].append(k)
	for n: Node3D in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		if n is ReflectionProbe:
			d["sonde"] += 1
			d["sonde_sempre"] += int((n as ReflectionProbe).update_mode == ReflectionProbe.UPDATE_ALWAYS)
		elif n is FogVolume:
			d["nebbie"] += 1
		elif n is Decal:
			d["decal"] += 1
		elif n is GPUParticles3D and (n as GPUParticles3D).emitting:
			d["particelle"] += 1
			d["quante_particelle"] += (n as GPUParticles3D).amount
	for sv: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		if sv.render_target_update_mode in [SubViewport.UPDATE_ALWAYS, SubViewport.UPDATE_WHEN_VISIBLE]:
			d["sottoviste"].append("%s %dx%d" % [_nome(sv), sv.size.x, sv.size.y])
	return d


func _scatola(n: VisualInstance3D) -> AABB:
	return n.global_transform * n.get_aabb()


static func _dentro(b: AABB, piani: Array) -> bool:
	for p: Plane in piani:
		if p.distance_to(b.get_support(-p.normal)) > 0.0:
			return false
	return true


func _nome(n: Node) -> String:
	return String(n.get_path()).trim_prefix("/root/")


## Come il motore (ShaderData::is_animated): il tempo nel vertice, o nel frammento insieme allo scarto dei pixel.
func _si_anima(mi: MeshInstance3D) -> bool:
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s) as ShaderMaterial
		if m == null or m.shader == null:
			continue
		var id := m.shader.get_instance_id()
		if not _anima.has(id):
			var c := m.shader.code
			var v := c.find("void vertex")
			var f := c.find("void fragment")
			var nel_vertice := v >= 0 and c.substr(v, (f - v) if f > v else -1).contains("TIME")
			_anima[id] = nel_vertice or (c.contains("TIME") and (c.contains("discard") or c.contains("ALPHA_SCISSOR")))
		if _anima[id]:
			return true
	return false


## I nodi che lavorano a ogni fotogramma, per script.
func _script() -> Dictionary:
	var d := {}
	for n in get_tree().root.find_children("*", "", true, false):
		var s := n.get_script() as Script
		if s == null or not n.can_process():
			continue
		var p := n.is_processing()
		var f := n.is_physics_processing()
		if p or f:
			var k := s.resource_path.get_file()
			d[k] = d.get(k, [0, 0])
			d[k][0] += int(p)
			d[k][1] += int(f)
	return d


func _residente() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f and not f.eof_reached():
		var riga := f.get_line()
		if riga.begins_with("VmHWM:"):
			return int(riga.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
	return 0
