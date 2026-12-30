extends Node
## Chi costa in ogni vista: senza schermo, dai modelli e dalle luci della scena. Per ogni vista (gli occhi e il punto guardato
## degli stessi scatti di misura_costo.gd) prende quello che il motore disegnerebbe, cioè le scatole dentro l'inquadratura col
## livello di dettaglio che sceglierebbe lui, e scrive per gruppo e per oggetto triangoli e superfici; per ogni luce con l'ombra i
## triangoli che ridisegna quando la rifà. Non conosce i muri: quello che c'è dietro un muro il motore lo disegna, e qui si vede.
## Alla fine il tempo dei _process e _physics_process, per script (µs a fotogramma): sulla macchina delle prove, vale per confronto.
## Uso: prova.sh <squadra> <nome> 240 --fps 60 analisi_costo.gd <zona> [cartella] [quanti] [nave_ferma]
##   zone: interni, sala, buia, tecnici, infermeria, fiume, pozze, torre, condotte, tunnel. Scrive <cartella>/analisi_<zona>.json.

const SCHERMO := Vector2(1920, 1080)

var zona := ""
var quanti := 25
var radice: Node3D
var _mesh := {}      # mesh (id) -> [[indici, [[lato, indici], ...]], ...] per superficie
var gruppi_da: Node
var mossi := {}      # id di chi si è mosso negli ultimi 20 fotogrammi, con la camera nella vista -> in quali (un bit per fotogramma)
var _fot := 0
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	zona = a[1]
	var cartella := a[2] if a.size() > 2 else "user://"
	if a.size() > 3:
		quanti = int(a[3])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	seed(1)
	Grafica.applica_preset("alto")
	if has_node(^"/root/Nave"):
		get_node(^"/root/Nave").set(&"attiva", not a.has("nave_ferma"))   # (nei test è ferma, nel gioco no)
	if ResourceLoader.exists("res://scripts/game/ombre_ferme.gd"):
		(load("res://scripts/game/ombre_ferme.gd") as GDScript).set(&"attesa", 0.02)   # (nel gioco comincia dopo 2,5 s)
	var viste := await _monta()
	for i in 200:
		await get_tree().process_frame
	var out := {}
	for nome: String in viste:
		await _chi_si_muove(viste[nome])
		out[nome] = _vista(viste[nome])
		_scrivi(nome, out[nome])
	out["_scena"] = _scena()
	out["_script"] = await _tempi(viste)
	DirAccess.make_dir_recursive_absolute(cartella)
	var f := FileAccess.open(cartella.path_join("analisi_%s%s.json" % [zona, "_ferma" if a.has("nave_ferma") else ""]), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", false))
	f.close()
	print("ANALISI %s: finita, nodi %d, memoria %.2f GB" % [zona, get_tree().get_node_count(), OS.get_static_memory_usage() / 1e9])
	get_tree().quit()


## La zona montata e le sue viste: nome -> [occhi, punto guardato, campo visivo].
func _monta() -> Dictionary:
	match zona:
		"interni":
			get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
			await _fotogrammi(10)
			radice = get_tree().current_scene
			gruppi_da = radice
			return {"corridoio": _v(21.2, 1.6, -1.35, 9.0, 1.25, -1.05), "spogliatoi": _v(6.8, 1.6, -3.25, 6.3, 1.15, -12.0),
				"lavapiedi": _v(9.7, 1.6, -11.4, 9.9, 1.0, -20.0), "stanzino": _v(11.5, 1.6, -8.55, 14.5, 1.1, -8.75)}
		"sala", "buia":
			var level := (load("res://scenes/sala_principale.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(level)
			get_tree().current_scene = level
			radice = level
			gruppi_da = level
			await _fotogrammi(20)
			if zona == "buia":
				GameState.imposta_luci(GameState.Luci.BLACKOUT)
			return {"a_ingresso": _v(0, 1.7, 19.2, 0, 1.9, 10), "b_vasca_3m": _v(1.6, 1.7, 15.4, 0, 1.0, 10.8), "c_piscina_spiaggia": _v(2, 1.55, -11, -1, -1.6, 1.5),
				"d_area_bimbi": _v(-12.5, 1.7, -4.5, -12.3, 3.4, -15), "e_base_torre": _v(7.6, 1.7, -8.6, 13.5, 3.2, -17.5), "g_fossa_bimbi": _v(-16.2, 1.7, -5.6, -13.6, -1.0, -7.3),
				"j_portone_lontano": _v(8.5, 1.7, -6, 19.8, 2.4, -15), "n_scia_serranda": _v(-15, 1.7, 19, -18, 0.3, 9), "verso_ingresso": _v(0, 1.7, 2, 0, 1.5, 20),
				"dal_fondo_piscina": _v(0, -0.6, -2, 0, -1, 6)}
		"tecnici":
			get_tree().change_scene_to_file("res://scenes/tecnici/tecnici.tscn")
			await _fotogrammi(10)
			radice = get_tree().current_scene
			gruppi_da = radice
			return {"camera": _v(1.4, 1.6, 0.9, 20, 1.9, -0.4), "pompe": _v(40.5, 1.6, 3.2, 34, 1, -4.2), "vasca": _v(39.6, 1.6, 3.1, 36, -0.2, 0.4),
				"raccordo": _v(47, 1.6, 1.4, 52, 1.6, -0.6), "rampa": _v(51.7, 5.2, -7.8, 44, 8.3, -7.8)}
		"infermeria", "fiume", "pozze":
			_ambiente()
			var n: Node3D = (load("res://scenes/risalita/%s.tscn" % {"pozze": "stanza_pozze"}.get(zona, zona)) as PackedScene).instantiate()
			_metti(n)
			if zona == "infermeria":
				await _fotogrammi(5)
				(n.get_node("Interruttore") as WaterButton).powered = true
				return {"stanza": _v(1.6, 1.65, 3, -0.6, 1, -2)}
			if zona == "pozze":
				return {"ingresso": _v(0, 1.6, 4.5, 0, 0.8, -4), "da_nord": _v(0, 1.6, -4.5, 0, 0.8, 4)}
			var v := {}
			var F: GDScript = load("res://tests/scatti_fiume_gioco.gd")
			var tutte: Dictionary = F.call(&"camere")
			for k: String in ["piazza", "imbarco", "bivio1", "ramo", "bivio3", "approdo"]:
				v[k] = [tutte[k][0], tutte[k][1], 62.0]
			return v
		"torre":
			_ambiente()
			_metti((load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate())
			var v := {}
			var T: GDScript = load("res://tests/scatti_torre.gd")
			var s: Dictionary = T.get_script_constant_map()["SCATTI"]
			for k: String in ["p0_portone", "p1_ne3", "p2_se6", "p4_no12", "vista_giu", "o1_muro_est"]:
				v[k] = [_b(s[k][0]), _b(s[k][1]), s[k][2]]
			return v
		"condotte":
			_ambiente()
			_metti((load("res://scenes/sala/inseguimento/sala_inseguimento.tscn") as PackedScene).instantiate())
			return {"1_primo_bivio": [_b([50.9, 17.4, -20.55]), _b([56.5, 12.6, -22.6]), 78.0], "3_secondo_bivio": [_b([65.5, 29.6, -23.8]), _b([65.5, 25.0, -24.2]), 76.0],
				"4_grata": [_b([44.6, 4.6, -32.3]), _b([51.0, 6.5, -32.4]), 76.0], "6_sala_dall_alto": [_b([44.0, 30.0, -17.0]), _b([62.0, 12.0, -27.0]), 80.0]}
		"tunnel":
			_ambiente()
			var t: Node3D = (load("res://scripts/game/sala_sottomarino.gd") as GDScript).new()
			t.name = "SalaSottomarino"
			_metti(t)
			t.call(&"costruisci")
			var v := {}
			var banchina := float(t.get(&"canale")) + float(t.get(&"banchina")) * 0.5
			for k: Array in [["02_partenza", 4.0, -1, 20.0], ["06_curva_u", 125.0, 1, 145.0], ["10_gommoni", 60.0, -1, 72.0], ["30_palombaro", 184.0, 1, 190.0], ["17_vetrina", 476.0, -1, 484.5]]:
				var su := Vector3.UP * (float(t.get(&"piano")) - float(t.get(&"acqua")) + 1.6)
				v[k[0]] = [t.call(&"punto", k[1]) + t.call(&"destra", k[1]) * banchina * k[2] + su, t.call(&"punto", k[3]) + su, 75.0]
			return v
	return {}


func _v(x: float, y: float, z: float, gx: float, gy: float, gz: float) -> Array:
	return [Vector3(x, y, z), Vector3(gx, gy, gz), 62.0]


static func _b(v: Array) -> Vector3:
	return Vector3(v[0], v[2], -v[1])


func _ambiente() -> void:
	var env := WorldEnvironment.new()
	env.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	get_tree().root.add_child(env)


func _metti(n: Node3D) -> void:
	radice = n
	gruppi_da = n
	get_tree().root.add_child(n)


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## [indici, [[lato, indici] per livello di dettaglio]] per ogni superficie, come li tiene il motore.
func _superfici(m: Mesh) -> Array:
	var id := m.get_instance_id()
	if not _mesh.has(id):
		var l := []
		for s in m.get_surface_count():
			var d := RenderingServer.mesh_get_surface(m.get_rid(), s)
			var indici := int(d.get("index_count", 0))
			var vertici := int(d.get("vertex_count", 0))
			var livelli := []
			for q: Dictionary in d.get("lods", []):
				livelli.append([q["edge_length"], (q["index_data"] as PackedByteArray).size() / (2 if vertici <= 65536 else 4)])
			l.append([indici if indici > 0 else vertici, livelli, vertici])
		_mesh[id] = l
	return _mesh[id]


## I triangoli di una geometria vista da [param occhi], col livello di dettaglio del motore: [triangoli, triangoli pieni, superfici].
func _triangoli(g: GeometryInstance3D, occhi: Vector3, moltiplica: float) -> Array:
	var m: Mesh = null
	var copie := 1
	if g is MeshInstance3D:
		m = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		var mm := (g as MultiMeshInstance3D).multimesh
		m = mm.mesh
		copie = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	if m == null:
		return [0, 0, 0]
	var b := g.global_transform * g.get_aabb()
	var lontano := Vector3.ZERO.max(b.position - occhi).max(occhi - b.end).length()
	var soglia := 1.0 / SCHERMO.x
	var scala := g.global_basis.get_scale()
	var modello := maxf(scala.x, maxf(scala.y, scala.z)) * g.lod_bias
	var ora := 0
	var pieni := 0
	for s: Array in _superfici(m):
		var n: int = s[0]
		for q: Array in s[1]:
			if float(q[0]) * modello / maxf(lontano * moltiplica, 0.00001) > soglia:
				break
			n = q[1]
		ora += n / 3
		pieni += int(s[0]) / 3
	return [ora * copie, pieni * copie, m.get_surface_count()]


func _materiali(g: GeometryInstance3D) -> Array[Material]:
	var l: Array[Material] = []
	if g is MeshInstance3D and (g as MeshInstance3D).mesh:
		for s in (g as MeshInstance3D).mesh.get_surface_count():
			l.append((g as MeshInstance3D).get_active_material(s))
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
		var m := (g as MultiMeshInstance3D).multimesh.mesh
		for s in m.get_surface_count():
			l.append(g.material_override if g.material_override else m.surface_get_material(s))
	if g.material_overlay:
		l.append(g.material_overlay)
	return l


func _gruppo(n: Node) -> String:
	var p := String(gruppi_da.get_path_to(n))
	return "/".join(p.split("/").slice(0, 2))


## Con la camera nella vista [param q], quello che cambia posto in venti fotogrammi: chi fa ombra e si muove, le luci che si muovono.
func _chi_si_muove(q: Array) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		get_tree().root.add_child(_cam)
	_cam.global_transform = Transform3D(Basis.looking_at((q[1] as Vector3) - (q[0] as Vector3)), q[0])
	_cam.fov = q[2]
	_cam.make_current()
	mossi.clear()
	var pose := {}
	var posa := func(s: Skeleton3D) -> void:
		if _fot >= 20:
			mossi[s.get_instance_id()] = int(mossi.get(s.get_instance_id(), 0)) | (1 << (_fot - 20))
	var collegati: Array[Skeleton3D] = []
	for s: Skeleton3D in radice.find_children("*", "Skeleton3D", true, false):
		s.skeleton_updated.connect(posa.bind(s))
		collegati.append(s)
	for i in 40:
		_fot = i
		await get_tree().process_frame
		for n: Node3D in radice.find_children("*", "VisualInstance3D", true, false):
			var id := n.get_instance_id()
			var t := n.global_transform
			if i >= 20 and pose.has(id) and pose[id] != t:
				mossi[id] = int(mossi.get(id, 0)) | (1 << (i - 20))
			pose[id] = t
	for s in collegati:
		if is_instance_valid(s):
			s.skeleton_updated.disconnect(posa)


## In quali degli ultimi 20 fotogrammi [param g] ha fatto rifare le ombre (un bit l'uno).
func _si_muove(g: Node3D) -> int:
	if g is GPUParticles3D or g is CPUParticles3D or g is MeshInstance3D and _animata(g as MeshInstance3D):
		return (1 << 20) - 1
	var q := int(mossi.get(g.get_instance_id(), 0))
	if g is MeshInstance3D and not (g as MeshInstance3D).skeleton.is_empty():
		var s := g.get_node_or_null((g as MeshInstance3D).skeleton)
		if s:
			q |= int(mossi.get(s.get_instance_id(), 0))
	return q


## Un materiale che il motore considera animato (ShaderData::is_animated): il tempo letto dentro vertex(), o dentro fragment() con lo scarto.
var _anima := {}
func _animata(mi: MeshInstance3D) -> bool:
	for m in _materiali(mi):
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null:
			continue
		if not _anima.has(sm.shader):
			var c := sm.shader.code
			_anima[sm.shader] = _corpo(c, "vertex").contains("TIME") or _corpo(c, "fragment").contains("TIME") and c.contains("discard")
		if _anima[sm.shader]:
			return true
	return false


static func _corpo(c: String, nome: String) -> String:
	var da := c.find("void %s(" % nome)
	if da < 0:
		return ""
	var i := c.find("{", da)
	var n := 0
	var k := i
	while k < c.length():
		n += int(c[k] == "{") - int(c[k] == "}")
		k += 1
		if n == 0:
			break
	return c.substr(i, k - i)


## I sei piani dell'inquadratura, con le normali verso fuori.
func _tronco(t: Transform3D, fov: float) -> Array:
	var h := deg_to_rad(fov) * 0.5
	var w := atan(tan(h) * SCHERMO.x / SCHERMO.y)
	var o := t.origin
	var b := t.basis
	var l := [Plane(b.z, o - b.z * 0.05), Plane(-b.z, o - b.z * 200.0)]
	for n: Vector3 in [b.x * cos(w) + b.z * sin(w), -b.x * cos(w) + b.z * sin(w), b.y * cos(h) + b.z * sin(h), -b.y * cos(h) + b.z * sin(h)]:
		l.append(Plane(n.normalized(), o))
	return l


static func _dentro(b: AABB, piani: Array) -> bool:
	for p: Plane in piani:
		if p.distance_to(b.get_support(-p.normal)) > 0.0:
			return false
	return true


func _vista(q: Array) -> Dictionary:
	var occhi: Vector3 = q[0]
	var piani := _tronco(Transform3D(Basis.looking_at((q[1] as Vector3) - occhi), occhi), q[2])
	var moltiplica := 2.0 * tan(deg_to_rad(q[2]) * 0.5) * SCHERMO.x / SCHERMO.y
	var gruppi := {}
	var pezzi := []
	var tot := [0, 0, 0, 0]
	var tutte: Array = radice.find_children("*", "GeometryInstance3D", true, false)
	var ombre := []
	for g: GeometryInstance3D in tutte:
		if not g.is_visible_in_tree():
			continue
		var b := g.global_transform * g.get_aabb()
		var c := _triangoli(g, occhi, moltiplica)
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			ombre.append([b, c, g])
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or not _dentro(b, piani):
			continue
		if g.visibility_range_end > 0.0 and b.get_center().distance_to(occhi) > g.visibility_range_end + g.visibility_range_end_margin:
			continue
		var k := _gruppo(g)
		if not gruppi.has(k):
			gruppi[k] = [0, 0, 0, 0]
		for i in 3:
			gruppi[k][i] += c[i]
			tot[i] += c[i]
		gruppi[k][3] += 1
		tot[3] += 1
		pezzi.append([c[0], c[1], c[2], String(gruppi_da.get_path_to(g)), snappedf(Vector3.ZERO.max(b.position - occhi).max(occhi - b.end).length(), 0.1)])
	pezzi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var materiali := {}
	var shader := {}
	var con_shader := 0
	for g: GeometryInstance3D in tutte:
		if not g.is_visible_in_tree() or not _dentro(g.global_transform * g.get_aabb(), piani):
			continue
		for m in _materiali(g):
			while m:
				materiali[m] = true
				if m is ShaderMaterial and (m as ShaderMaterial).shader:
					con_shader += 1
					shader[(m as ShaderMaterial).shader] = int(shader.get((m as ShaderMaterial).shader, 0)) + 1
				m = m.next_pass
	var quali := {}
	for x: Shader in shader:
		quali[x.resource_path.get_file()] = shader[x]
	var luci := []
	var viste := 0
	var rifatte := [0.0, 0.0, 0.0]
	var per_chi := {}
	for l: Light3D in radice.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree():
			continue
		var b := l.global_transform * l.get_aabb()
		if not l is DirectionalLight3D and not _dentro(b, piani):
			continue
		viste += 1
		if not l.shadow_enabled:
			continue
		var t := 0
		var n := 0
		var grossi := []
		var colpevoli := []
		var quando := int(mossi.get(l.get_instance_id(), 0))
		if quando:
			colpevoli.append("si muove la luce")
		if l is DirectionalLight3D:
			colpevoli.append("direzionale")
			quando = (1 << 20) - 1
		for o: Array in ombre:
			if not ((o[2] as GeometryInstance3D).layers & l.shadow_caster_mask):
				continue
			if l is DirectionalLight3D or _tocca(l, b, o[0]):
				t += o[1][0]
				n += o[1][2]
				grossi.append([o[1][0], String(gruppi_da.get_path_to(o[2]))])
				var suoi := _si_muove(o[2])
				if suoi:
					quando |= suoi
					colpevoli.append(String(gruppi_da.get_path_to(o[2])))
		grossi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		if quando:
			# (quante volte per fotogramma, in media)
			var volte := 0.0
			for i in 20:
				volte += 0.05 if quando & (1 << i) else 0.0
			rifatte[0] += volte
			rifatte[1] += n * volte
			rifatte[2] += t * volte
			for x: String in colpevoli:
				per_chi[x] = [int(per_chi.get(x, [0, 0])[0]) + 1, int(per_chi.get(x, [0, 0])[1]) + t]
		luci.append([t, n, String(gruppi_da.get_path_to(l)), snappedf(l.light_energy, 0.01), grossi.slice(0, 5), colpevoli.slice(0, 6)])
	luci.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	return {"materiali": [materiali.size(), shader.size(), con_shader], "shader": quali, "rifatte": rifatte, "per_chi": per_chi, "totale": tot, "gruppi": gruppi, "pezzi": pezzi.slice(0, quanti), "luci_viste": viste, "luci_con_ombra": luci}


## La luce (faro o punto) prende la scatola [param b]? La sfera della portata, e per il faro anche il cono.
func _tocca(l: Light3D, sl: AABB, b: AABB) -> bool:
	if not sl.intersects(b):
		return false
	var o := l.global_position
	var raggio: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
	if Vector3.ZERO.max(b.position - o).max(o - b.end).length() > raggio:
		return false
	return true


func _scrivi(nome: String, v: Dictionary) -> void:
	print("\n=== %s %s: %d triangoli (pieni %d), %d superfici, %d oggetti; luci %d, con ombra %d" % [zona, nome, v["totale"][0], v["totale"][1], v["totale"][2],
			v["totale"][3], v["luci_viste"], (v["luci_con_ombra"] as Array).size()])
	print("  materiali %d, shader nostri %d su %d superfici; ombre da rifare a ogni fotogramma perché qualcosa si muove: %.1f luci, %d superfici, %d triangoli" % [
			v["materiali"][0], v["materiali"][1], v["materiali"][2], v["rifatte"][0], v["rifatte"][1], v["rifatte"][2]])
	var c: Array = v["per_chi"].keys()
	c.sort_custom(func(x: String, y: String) -> bool: return v["per_chi"][x][1] > v["per_chi"][y][1])
	for x: String in c.slice(0, 14):
		print("    si muove: %-60s %3d luci %8d tri" % [x, v["per_chi"][x][0], v["per_chi"][x][1]])
	var k: Array = v["gruppi"].keys()
	k.sort_custom(func(x: String, y: String) -> bool: return v["gruppi"][x][0] > v["gruppi"][y][0])
	for g: String in k.slice(0, 14):
		print("  gruppo %-46s %8d tri %8d pieni %5d sup %5d ogg" % [g, v["gruppi"][g][0], v["gruppi"][g][1], v["gruppi"][g][2], v["gruppi"][g][3]])
	for p: Array in (v["pezzi"] as Array).slice(0, quanti):
		print("    %8d di %8d, %2d sup, a %5.1f m  %s" % [p[0], p[1], p[2], p[4], p[3]])
	for l: Array in (v["luci_con_ombra"] as Array).slice(0, 24):
		print("    ombra %8d tri %4d sup, energia %5.2f  %s  %s" % [l[0], l[1], l[3], l[2], l[4].slice(0, 3)])


## Tutta la scena: quanto c'è, materiali doppi, superfici senza livelli di dettaglio, chi lavora a ogni fotogramma.
func _scena() -> Dictionary:
	var d := {"geometrie": 0, "superfici": 0, "luci": 0, "luci_ombra": 0, "senza_livelli": [], "script": {}, "effetti": _effetti()}
	var senza := {}
	for g: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
		d["geometrie"] += 1
		var m: Mesh = null
		if g is MeshInstance3D:
			m = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			m = (g as MultiMeshInstance3D).multimesh.mesh
		if m == null:
			continue
		d["superfici"] += m.get_surface_count()
		for s: Array in _superfici(m):
			if (s[1] as Array).is_empty() and int(s[0]) > 3000:
				var k := String(gruppi_da.get_path_to(g))
				senza[k] = int(senza.get(k, 0)) + int(s[0]) / 3
	for l: Light3D in radice.find_children("*", "Light3D", true, false):
		d["luci"] += 1
		d["luci_ombra"] += int(l.shadow_enabled)
	var nomi: Array = senza.keys()
	nomi.sort_custom(func(x: String, y: String) -> bool: return senza[x] > senza[y])
	for k: String in nomi.slice(0, 40):
		d["senza_livelli"].append([senza[k], k])
	print("\n=== %s, tutta la scena: %d geometrie, %d superfici, %d luci (%d con ombra). Senza livelli di dettaglio:" % [zona, d["geometrie"], d["superfici"], d["luci"], d["luci_ombra"]])
	for q: Array in (d["senza_livelli"] as Array).slice(0, 25):
		print("    %8d tri  %s" % q)
	return d


## Gli effetti accesi: ambiente, sonde, volumi, particelle, decal, viste a parte.
func _effetti() -> Dictionary:
	var d := {"ambiente": [], "sonde": 0, "sonde_sempre": 0, "nebbie": 0, "voxel": 0, "particelle": 0, "quante_particelle": 0, "decal": 0, "sottoviste": [], "luci_ad_area": 0,
		"nodi": get_tree().get_node_count()}
	var e := get_viewport().world_3d.environment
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
		elif n is VoxelGI:
			d["voxel"] += 1
		elif n is Decal:
			d["decal"] += 1
		elif n.get_class() == "AreaLight3D":
			d["luci_ad_area"] += 1
		elif n is GPUParticles3D and (n as GPUParticles3D).emitting:
			d["particelle"] += 1
			d["quante_particelle"] += (n as GPUParticles3D).amount
	for sv: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		if sv.render_target_update_mode in [SubViewport.UPDATE_ALWAYS, SubViewport.UPDATE_WHEN_VISIBLE]:
			d["sottoviste"].append("%s %dx%d" % [String(sv.get_path()).trim_prefix("/root/"), sv.size.x, sv.size.y])
	print("\n=== %s, effetti: %s" % [zona, d])
	return d


## Quanto lavora ogni script a ogni fotogramma: i nodi si fermano e si chiamano a mano, cronometrati, per qualche fotogramma.
func _tempi(viste: Dictionary) -> Dictionary:
	var p := GameState.player
	if p and is_instance_valid(p) and not viste.is_empty():
		var q: Array = viste.values()[0]
		p.teleport((q[0] as Vector3) - Vector3.UP * 1.7, 0.0, 0.0)
		p.look_at_point(q[1])
	var tutto := [0.0, 0.0]
	for i in 60:
		await get_tree().process_frame
		if i >= 30:
			tutto[0] += Performance.get_monitor(Performance.TIME_PROCESS) * 1e6 / 30.0
			tutto[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1e6 / 30.0
	var d := {"processo_us": roundi(tutto[0]), "fisica_us": roundi(tutto[1]), "process": {}, "physics": {}}
	for fase: String in ["process", "physics"]:
		var nodi: Array[Node] = []
		for n in get_tree().root.find_children("*", "", true, false):
			if n != self and n.get_script() and n.can_process() and (n.is_processing() if fase == "process" else n.is_physics_processing()):
				nodi.append(n)
		for n in nodi:
			n.call(StringName("set_%s" % {"process": "process", "physics": "physics_process"}[fase]), false)
		var conta := {}
		for giro in 12:
			await (get_tree().process_frame if fase == "process" else get_tree().physics_frame)
			for n in nodi:
				if not is_instance_valid(n) or not n.is_inside_tree():
					continue
				var k: String = (n.get_script() as Script).resource_path.get_file()
				var t := Time.get_ticks_usec()
				if fase == "process":
					n._process(1.0 / 60.0)
				else:
					n._physics_process(1.0 / 60.0)
				var dt := Time.get_ticks_usec() - t
				if giro >= 2:
					if not conta.has(k):
						conta[k] = [0.0, 0]
					conta[k][0] += dt / 10.0
					conta[k][1] += int(giro == 2)
		for n in nodi:
			if is_instance_valid(n):
				n.call(StringName("set_%s" % {"process": "process", "physics": "physics_process"}[fase]), true)
		if fase == "process":
			var t := Time.get_ticks_usec()
			for i in 10:
				LuciBianche.applica()
				LuciBianche.ripristina()
			conta["luci_bianche.gd (prima e dopo il disegno)"] = [(Time.get_ticks_usec() - t) / 10.0, 1]
		var nomi: Array = conta.keys()
		nomi.sort_custom(func(x: String, y: String) -> bool: return conta[x][0] > conta[y][0])
		var somma := 0.0
		for k: String in nomi:
			somma += conta[k][0]
			d[fase][k] = [roundi(conta[k][0]), conta[k][1]]
		print("\n=== %s, %s: motore %d us, script a mano %d us" % [zona, fase, d["processo_us" if fase == "process" else "fisica_us"], somma])
		for k: String in nomi.slice(0, 22):
			print("    %7.0f us  %3d nodi  %s" % [conta[k][0], conta[k][1], k])
	return d
