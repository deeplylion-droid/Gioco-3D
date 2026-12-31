class_name GuscioRapide
extends Node3D
## La scenografia delle rapide: roccia, tela, acqua, pedana, giungla di plastica, torce. Nessuna logica: la monta RapideGioco.

const RES := "res://assets/rapide/"
const GIUNGLA := "res://assets/fiume_lento/"
const TEX := "res://assets/fiume_lento/texture/roccia_ocra_"
const S := "res://assets/rapide/shader/"

var m_roccia: ShaderMaterial
var m_tela: ShaderMaterial
var m_acqua: ShaderMaterial
var corpo: StaticBody3D
## Dodici torce finte: posizione della fiamma (R). Ne bruciano ancora quattro ([constant TORCE_VIVE]); delle altre resta il palo col braciere, e
## la seta che pende.
var torce: Array[Vector3] = []
## Le fiamme vive: tre lembi per torcia.
var fiamme: Array[MeshInstance3D] = []
var _legno: StandardMaterial3D
var _ferro: StandardMaterial3D
var _gomma := {}

var zona: RapideGioco


func materiali_cielo() -> Array[ShaderMaterial]:
	return [m_tela, m_roccia, m_acqua]


## Le stesse pozze per il disegno e per la presa: [param attive] le pozze con l'acqua.
func aggiorna_pozze(attive: Dictionary = {}) -> void:
	var p := PiantaRapide.pozze()
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for k in p:
		var q: Dictionary = p[k]
		a.append(Vector4(q["centro"].x, q["centro"].z, q["semi"].x, q["semi"].y))
		b.append(Vector4(q["centro"].y, 1.0 if q["quadrata"] else 0.0, float(attive.get(k, 1.0)), 0.0))
	m_roccia.set_shader_parameter(&"pozze", a)
	m_roccia.set_shader_parameter(&"pozze_dati", b)
	m_roccia.set_shader_parameter(&"n_pozze", a.size())


func _materiali() -> void:
	m_roccia = ShaderMaterial.new()
	m_roccia.shader = load(S + "roccia_rapide.gdshader")
	for k in ["col", "nrm", "orh"]:
		m_roccia.set_shader_parameter(StringName(k + "_tex"), load(TEX + k + ".jpg"))
	m_roccia.set_shader_parameter(&"bagnato_fin", float(PiantaRapide.dati()["BAGNATO"]))
	m_tela = ShaderMaterial.new()
	m_tela.shader = load(S + "tela_rapide.gdshader")
	m_acqua = ShaderMaterial.new()
	m_acqua.shader = load(S + "pozza_rapide.gdshader")
	m_acqua.set_shader_parameter(&"alture", load(RES + "alture.png"))
	for m in materiali_cielo():
		m.set_shader_parameter(&"rap_origine", global_position)
	aggiorna_pozze()
	_legno = StandardMaterial3D.new()
	# (assi sbiancate dal sale: la gabbia sopra la galleria le accende, e chi esce vede dove mette i piedi)
	_legno.albedo_color = Color(0.41, 0.35, 0.29)
	_legno.roughness = 0.55
	_legno.normal_enabled = true
	_legno.normal_texture = load("res://assets/fiume_lento/texture/cemento_nrm.jpg")
	_legno.uv1_triplanar = true
	_legno.uv1_scale = Vector3(0.6, 4.0, 4.0)
	_ferro = StandardMaterial3D.new()
	_ferro.albedo_color = Color(0.02, 0.019, 0.02)
	_ferro.roughness = 0.7
	_ferro.metallic = 0.0


func _roccia() -> void:
	var s := (load(RES + "roccia_rapide.glb") as PackedScene).instantiate() as Node3D
	s.name = "Roccia"
	add_child(s)
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.material_override = m_roccia
		if String(m.name).begins_with("roccia_dentro"):
			_dentro = m
	_occlusore_del_vulcano()
	vulcano_da_vicino(false)


## L'interno del vulcano (sessantacinquemila triangoli) si disegna fine solo nel giro: di giorno da fuori se ne vede appena il buio delle due
## bocche. E il cono, visto da fuori, copre quello che gli sta dietro: chi è dentro invece deve vedere fuori dalle bocche.
var _dentro: MeshInstance3D
var _occlusore: OccluderInstance3D


func vulcano_da_vicino(si: bool) -> void:
	if _dentro:
		_dentro.lod_bias = 1.0 if si else 0.15
	_occlusore.visible = not si


## Un cono di dodici lati, un metro più piccolo della roccia: comincia sopra le bocche e finisce sotto l'orlo.
func _occlusore_del_vulcano() -> void:
	var punti := PackedVector3Array()
	var indici := PackedInt32Array()
	const N := 12
	for q: Vector2 in [Vector2(6.1, 0.7), Vector2(1.7, 6.2)]:
		for i in N:
			punti.append(PiantaRapide.pol(360.0 * i / N, q.x, q.y))
	for i in N:
		var j := (i + 1) % N
		indici.append_array([i, j, N + i, j, N + j, N + i])
	var o := ArrayOccluder3D.new()
	o.set_arrays(punti, indici)
	_occlusore = OccluderInstance3D.new()
	_occlusore.name = "Occlusore"
	_occlusore.occluder = o
	add_child(_occlusore)


## Il foglio accanto all'uscita: due omini attaccati alla stessa catena, uno ha la testa quadrata, l'altro è arancione.
func _foglio() -> void:
	var f := DisegnoBambino.new()
	f.name = "FoglioUscita"
	f.disegno = load("res://assets/storia_disegni/disegno_r2.jpg")
	f.altezza = 1.15
	f.position = Vector3(0.05, 3.62 + 1.15, -6.0)
	f.rotation_degrees.y = 90.0
	add_child(f)


func _corpo() -> void:
	# la collisione è la roccia che si vede (gli oggetti ci poggiano davvero). Le forme sono già pronte in un file, fatto da
	# tests/rapide_collisioni.gd insieme alla roccia: farle qui costava fino a 100 ms l'una.
	corpo = (load(RES + "collisioni_rapide.scn") as PackedScene).instantiate() as StaticBody3D
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	corpo.set_meta(&"superficie", &"roccia")
	var forme := corpo.get_children()
	for f in forme:
		corpo.remove_child(f)
	add_child(corpo)
	for f in forme:
		f.owner = null
		corpo.add_child(f)
		await zona.respiro()


func _griglia(nu: int, nv: int, f: Callable, gira := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			st.set_uv(Vector2(float(i) / nu, float(j) / nv))
			st.add_vertex(f.call(float(i) / nu, float(j) / nv))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var c := a + nu + 1
			for k in ([a, c, a + 1, a + 1, c, c + 1] if gira else [a, a + 1, c, a + 1, c + 1, c]):
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _mesh(m: Mesh, mat: Material, pos := Vector3.ZERO, ombra := true, padre: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


## Più pezzi in una mesh sola: [[mesh, trasformazione]]. Meno chiamate, e nel mondo è una cosa sola.
func unisci(pezzi: Array, mat: Material, nome: String, ombra := true, padre: Node = self) -> MeshInstance3D:
	var st := SurfaceTool.new()
	for q in pezzi:
		st.append_from(q[0], 0, q[1])
	var mi := _mesh(st.commit(), mat, Vector3.ZERO, ombra, padre)
	mi.name = nome
	return mi


## La tela: 250 gradi, dal muro nord fino dietro la gola, da sotto la roccia fin quasi al soffitto.
func _tela() -> void:
	var t := _mesh(_griglia(180, 10, func(u: float, w: float) -> Vector3:
		return PiantaRapide.pol(lerpf(-60.5, 189.0, u), 21.5, lerpf(-4.0, 9.4, w))), m_tela, Vector3.ZERO, false)
	t.name = "Tela"


func _acqua() -> void:
	# il velo del bacino nord (due quote, la soglia a R5), le due pozze della spiaggia
	for q in [["Acqua_velo_a", -164.0, -91.0, -0.95], ["Acqua_velo_b", -91.0, -40.0, -1.15]]:
		var y: float = q[3]
		_mesh(_griglia(36, 20, func(u: float, w: float) -> Vector3:
			return PiantaRapide.pol(lerpf(q[1], q[2], u), lerpf(8.2, 21.2, w), y), true), m_acqua, Vector3.ZERO, false).name = q[0]
	var p := PiantaRapide.pozze()
	for k in p:
		var c: Vector3 = p[k]["centro"]
		var s: Vector2 = p[k]["semi"]
		var m: Mesh
		if p[k]["quadrata"]:
			var pm := PlaneMesh.new()
			pm.size = s * 2.0 + Vector2(0.12, 0.12)
			m = pm
		else:
			m = _griglia(40, 5, func(u: float, w: float) -> Vector3: return Vector3(cos(u * TAU) * s.x * w * 1.12, 0, sin(u * TAU) * s.y * w * 1.12), true)
		_mesh(m, m_acqua, c, false).name = "Acqua_%s" % k


func _pedana() -> void:
	var d: Dictionary = PiantaRapide.dati()["PEDANA"]
	var g := Node3D.new()
	g.name = "Pedana"
	add_child(g)
	var x0: float = d["x"][0]
	var x1: float = d["x"][1]
	var z0: float = d["z"][0]
	var z1: float = d["z"][1]
	var y: float = d["y"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var pezzi := []
	for i in int((x1 - x0) / 0.2):
		var b := BoxMesh.new()
		b.size = Vector3(0.186, 0.05, z1 - z0 + rng.randf_range(-0.10, 0.10))
		var giro := Basis.from_euler(Vector3(rng.randf_range(-0.001, 0.001), rng.randf_range(-0.004, 0.004), rng.randf_range(-0.012, 0.012)))
		pezzi.append([b, Transform3D(giro, Vector3(x0 + 0.1 + i * 0.2, y - 0.025 + rng.randf_range(-0.004, 0.004), (z0 + z1) * 0.5 + rng.randf_range(-0.04, 0.04)))])
	for z in [z0 + 0.4, 0.2, 1.9, z1 - 0.4]:
		var b := BoxMesh.new()
		b.size = Vector3(x1 - x0, 0.40, 0.12)
		pezzi.append([b, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, y - 0.24, z))])
	# il gradino dell'ingresso: la gola di roccia arriva a 0,21, la pedana sta a 0,60
	for q in [[Vector3(0.20, 0.05, 1.86), Vector3(x0 - 0.33, y - 0.215, 3.25)], [Vector3(0.20, 0.05, 1.86), Vector3(x0 - 0.12, y - 0.215, 3.25)],
			[Vector3(0.04, 0.30, 1.80), Vector3(x0 - 0.40, y - 0.39, 3.25)], [Vector3(0.36, 0.30, 0.05), Vector3(x0 - 0.21, y - 0.39, 2.40)], [Vector3(0.36, 0.30, 0.05), Vector3(x0 - 0.21, y - 0.39, 4.10)]]:
		var b := BoxMesh.new()
		b.size = q[0]
		pezzi.append([b, Transform3D(Basis.IDENTITY, q[1])])
	unisci(pezzi, _legno, "Pavimento_pedana", true, g)
	scatola(Vector3(0.43, 0.34, 1.86), Vector3(x0 - 0.215, y - 0.36, 3.25), &"legno")
	# (la roccia a sinistra sporge all'altezza della testa e sul gradino ci si incastrava: una guida invisibile, a filo della parete)
	scatola(Vector3(1.7, 2.6, 0.1), Vector3(x0 - 0.85, 1.45, 2.36), &"roccia").rotation.y = -0.12
	scatola(Vector3(x1 - x0, 0.3, z1 - z0), Vector3((x0 + x1) * 0.5, y - 0.15, (z0 + z1) * 0.5), &"legno")
	# il corrimano di bambù: aperto davanti al primo scoglio
	for q in [[Vector3(x1 - 0.08, y, z0 + 1.0), 90.0], [Vector3(x1 - 0.08, y, 2.45), 90.0], [Vector3(x1 - 0.08, y, 3.9), 90.0],
			[Vector3(x1 - 1.1, y, z0 + 0.08), 0.0], [Vector3(x1 - 3.1, y, z0 + 0.08), 0.0], [Vector3(x1 - 1.1, y, z1 - 0.08), 0.0], [Vector3(x1 - 3.1, y, z1 - 0.08), 0.0]]:
		if q[0].z > 3.0 and q[1] == 90.0:
			modello("corrimano_bambu", q[0], q[1], 0.97, Vector3(0.9, 1, 1))
		else:
			modello("corrimano_bambu", q[0], q[1], 0.97)
		scatola(Vector3(2.0, 1.0, 0.1) if q[1] == 0.0 else Vector3(0.1, 1.0, 2.0), q[0] + Vector3.UP * 0.5, &"legno")


func scatola(misura: Vector3, pos: Vector3, superficie := &"roccia") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	b.collision_mask = 0
	b.set_meta(&"superficie", superficie)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = misura
	f.shape = s
	b.add_child(f)
	b.position = pos
	add_child(b)
	return b


static var _alti := {}


## Un modello della giungla finta, alto [param alto] m, coi piedi in [param pos].
func modello(nome: String, pos: Vector3, yaw := 0.0, alto := 0.0, k := Vector3.ONE) -> Node3D:
	var n := (load(GIUNGLA + nome + ".glb") as PackedScene).instantiate() as Node3D
	add_child(n)
	if not _alti.has(nome):
		var h := 0.0
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (m as MeshInstance3D).mesh.get_aabb()
			h = maxf(h, b.size.y)
		_alti[nome] = h
	var s: float = alto / float(_alti[nome]) if alto > 0.0 else 1.0
	n.scale = k * s
	n.position = pos
	n.rotation_degrees.y = yaw
	n.set_meta(&"modello", nome)
	return n


## La quota della roccia sotto (x, z), con un raggio (la fisica dev'essere già attiva).
func a_terra(x: float, z: float, da := 8.0) -> float:
	var sp := get_world_3d().direct_space_state
	var o := global_position
	var q := PhysicsRayQueryParameters3D.create(o + Vector3(x, da, z), o + Vector3(x, -6.0, z), Layers.WORLD)
	var h := sp.intersect_ray(q)
	return h["position"].y - o.y if not h.is_empty() else -1.0


func _torce() -> void:
	var fm := _griglia(4, 12, func(u: float, w: float) -> Vector3:
		return Vector3((u - 0.5) * 0.27, w * 0.60, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = load(S + "seta.gdshader")
	var v := PackedVector4Array()
	# a nord della pozza A, attorno a B, sulla spiaggia, nella gola (labs/visione/rapide/rapide_lav/torce.py)
	for q in [[15.6, -6.0], [18.4, -6.1], [23.6, -5.9], [32.9, -3.4], [36.6, 0.2], [38.9, 1.2], [41.6, 13.4], [37.4, 14.6], [30.6, 22.4], [24.0, 24.6], [13.4, 4.9], [20.7, 24.9]]:
		var y := a_terra(q[0], q[1])
		# (piantata nell'acqua: la fiamma sta sempre a un metro e mezzo dal pelo)
		var pelo := PiantaRapide.pelo_laguna(Vector3(q[0], 0, q[1]))
		var h := maxf(1.55, (pelo if not is_nan(pelo) else -9.0) + 1.45 - y)
		var c := CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.045
		# (piantato per quattro centimetri: su una roccia in pendenza il piede, da una parte, restava staccato)
		c.height = h + 0.04
		c.radial_segments = 12
		_mesh(c, _legno, Vector3(q[0], y + h * 0.5 - 0.02, q[1])).name = "Paletto"
		var t := CylinderMesh.new()
		t.top_radius = 0.13
		t.bottom_radius = 0.06
		t.height = 0.20
		t.radial_segments = 16
		t.rings = 0
		_mesh(t, _ferro, Vector3(q[0], y + h + 0.08, q[1])).name = "Braciere"
		var viva := torce.size() in TORCE_VIVE
		for g in 3:
			var f := _mesh(fm, mat, Vector3(q[0], y + h + 0.16, q[1]), false)
			f.name = "Fiamma" if viva else "FiammaSpenta"
			f.rotation.y = g * PI / 3.0 + q[0]
			f.set_instance_shader_parameter(&"fase", fmod(q[0] * 0.37 + g * 0.21, 1.0))
			if viva:
				fiamme.append(f)
			else:
				f.set_instance_shader_parameter(&"aria", 0.0)
		torce.append(Vector3(q[0], y + h + 0.40, q[1]))
		# quelle vive fanno una pozza di luce di quattro metri, e basta: la strada la dice la torcia dopo, col suo riflesso
		if viva:
			var o := OmniLight3D.new()
			o.name = "LuceTorcia"
			o.light_color = Color(1.0, 0.36, 0.10)
			o.light_energy = LUCE_TORCIA
			o.omni_range = 6.5
			o.omni_attenuation = 1.3
			o.light_volumetric_fog_energy = 1.5
			o.position = torce[-1] + Vector3.UP * 0.15
			o.distance_fade_enabled = true
			o.distance_fade_begin = 26.0
			o.set_meta(&"risveglio_ignora", true)
			add_child(o)
			_luci_torce.append(o)
			# (nel riflesso dell'acqua ce ne stanno dodici: ci vanno solo quelle vive)
			v.append(Vector4(q[0], y + h + 0.40, q[1], 1.0))
	while v.size() < 12:
		v.append(Vector4.ZERO)
	_v_torce = v
	# l'ingresso: il riverbero della brace dietro la curva, basso e radente. È la riga rossa che si vedeva sotto la porta
	var o := OmniLight3D.new()
	o.name = "RiverberoIngresso"
	o.light_color = Color(1.0, 0.24, 0.05)
	o.light_energy = RIVERBERO
	o.omni_range = 5.5
	o.omni_attenuation = 1.2
	o.position = Vector3(3.3, 0.55, 3.1)
	# la polvere dove passa quel filo di luce
	var pv := Pulviscolo.new()
	pv.name = "PulviscoloIngresso"
	pv.volume = Vector3(4.6, 1.9, 2.0)
	pv.densita = 1.8
	add_child(pv)
	pv.position = Vector3(3.8, 1.1, 3.1)
	o.distance_fade_enabled = true
	o.distance_fade_begin = 16.0
	o.set_meta(&"risveglio_ignora", true)
	add_child(o)
	_riverbero = o
	m_acqua.set_shader_parameter(&"torce", v)


func _giungla() -> void:
	# [modello, x, z, gradi, altezza, inclinazione, quanto è piantato]. Il posto e l'affondo sono calcolati una volta sulla roccia: il piede poggia
	# tutto, e i vasi non restano sollevati dalla parte a valle
	# (la prima è sul pendio: il vaso sta tutto sotto, dalla roccia esce solo il tronco)
	for q: Array in [["palma_finta", 12.7, -6.3, 20, 5.8, 0.10, 1.25], ["palma_finta", 25.6, -5.5, 200, 6.2, -0.06], ["palma_finta", 28.4, -6.2, 80, 4.6, 0.12], ["palma_finta", 34.4, -4.4, 130, 6.6, 0.10],
			["palma_finta", 36.3, -2.75, 40, 5.0, -0.16, 0.19], ["palma_finta", 40.3, 3.6, 300, 6.0, 0.12, 0.49], ["palma_finta", 39.6, 17.0, 10, 5.6, -0.14, 0.10], ["palma_finta", 38.3, 19.9, 160, 4.8, 0.10, 0.08],
			["palma_finta", 8.4, 7.3, 60, 5.4, 0.12, 0.12], ["totem_tiki", 19.9, -6.2, 170, 3.3, 0.05], ["totem_tiki", 35.95, -0.65, 235, 2.9, -0.06, 0.07],
			["fiori", 14.4, -6.4, 0, 0.9, 0.0], ["fiori", 34.9, 0.6, 90, 0.8, 0.0], ["fiori", 41.4, 9.8, 30, 0.9, 0.0], ["fiori", 23.2, -6.1, 200, 0.8, 0.0], ["corallo", 39.9, 6.4, 0, 1.1, 0.0],
			["scimmia", 29.6, 2.1, -60, 1.25, 0.0], ["pappagallo", 36.9, 16.3, 210, 0.9, 0.0], ["tartaruga", 37.6, 13.35, 120, 0.7, 0.0, 0.03], ["capanna_tiki", 13.3, 8.5, 120, 2.6, 0.0]]:
		var y := a_terra(q[1], q[2])
		var n := modello(q[0], Vector3(q[1], y - (q[6] if q.size() > 6 else 0.05), q[2]), q[3], q[4])
		n.rotation.z = q[5]
		await zona.respiro()
	# le liane dall'alto, solo dove non si passa
	for q in [[16.8, -6.3, 6.2, 3.4], [26.6, -6.4, 6.4, 3.8], [31.0, -6.1, 6.2, 3.0], [6.9, -1.9, 4.9, 2.4], [6.8, 5.0, 4.6, 2.2]]:
		# (attaccate alla roccia: un raggio trova la parete)
		var sp := get_world_3d().direct_space_state
		var verso := Vector3(0, 0, -1) if q[1] < -5.0 else Vector3(-1, 0, 0)
		var da := global_position + Vector3(q[0], q[2] - 0.25, q[1]) - verso * 3.0
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + verso * 6.0, Layers.WORLD))
		if not h.is_empty():
			modello("liane", h["position"] - global_position + Vector3.UP * 0.25 - verso * 0.15, q[0] * 40.0, q[3])
			await zona.respiro()
	# le barche in secca
	gommone(Vector3(14.3, -0.95 - GommoneRapide.PESCA, -3.9), Color(0.88, 0.62, 0.10), Vector3(0.02, 1.4, 0.03))
	await _in_secca(Vector2(40.4, 14.9), Color(0.75, 0.16, 0.08))


## Un gommone delle rapide a sei posti (quello del tunnel, qui da solo). Origine sotto il fondo.
## Un gommone arenato: cerca lì attorno il posto più piano fuori dalla strada e ce lo posa, inclinato come la roccia che ha sotto.
func _in_secca(dove: Vector2, colore: Color) -> void:
	var strada := PackedVector3Array()
	for n: String in ["ALTA", "BASSA", "GOLA"]:
		strada.append_array(PiantaRapide.strada(n))
	var meglio := INF
	var piano := Plane()
	var centro := Vector3.ZERO
	for i in 25:
		await zona.respiro()
		for j in 25:
			var c := dove + Vector2(i - 12, j - 12) * 0.35
			if PiantaRapide.pol(0.0, 0.0, 0.0).distance_to(Vector3(c.x, 0, c.y)) > 19.6:
				continue
			var libero := true
			for q in strada:
				libero = libero and Vector2(q.x - c.x, q.z - c.y).length() > 2.0
			for t in torce:
				libero = libero and Vector2(t.x - c.x, t.z - c.y).length() > 1.65
			for f in get_children():
				if f is Node3D and f.has_meta(&"modello") and Vector2(f.position.x - c.x, f.position.z - c.y).length() < 2.1:
					libero = false
			if not libero:
				continue
			# dodici punti sotto il tubolare: il piano che li segue, e quanto se ne scostano
			var p := PackedVector3Array()
			var m := Vector3.ZERO
			for k in 12:
				var x := c.x + cos(TAU * k / 12.0) * 1.15
				var z := c.y + sin(TAU * k / 12.0) * 1.15
				p.append(Vector3(x, a_terra(x, z, 3.0), z))
				m += p[k] / 12.0
			if not libero:
				continue
			var sx := 0.0
			var sz := 0.0
			for q in p:
				sx += (q.y - m.y) * (q.x - m.x)
				sz += (q.y - m.y) * (q.z - m.z)
			var n := Vector3(-sx / (6.0 * 1.15 * 1.15), 1.0, -sz / (6.0 * 1.15 * 1.15)).normalized()
			var alto := 0.0
			for q in p:
				alto = maxf(alto, absf((q - m).dot(n)))
			# (tutto sulla roccia: mai a cavallo di una pozza)
			if alto > 0.06 or n.y < 0.90:
				continue
			var voto := alto * 3.0 + 0.15 * (1.0 - n.y) + 0.004 * c.distance_to(dove)
			if voto < meglio:
				meglio = voto
				piano = Plane(n, m)
				centro = m
	if meglio == INF:
		push_warning("rapide: nessun posto piano per il gommone arenato")
		return
	var g := gommone(centro - piano.normal * 0.012, colore)
	g.name = "GommoneArenato"
	g.basis = Basis(Quaternion(Vector3.UP, piano.normal)) * Basis(Vector3.UP, 0.7)
	g.set_meta(&"scarto", meglio)


func gommone(pos: Vector3, colore: Color, giro := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation = giro
	add_child(n)
	if not _gomma.has(colore):
		var g := ShaderMaterial.new()
		g.shader = load(S + "gomma_vecchia.gdshader")
		g.set_shader_parameter(&"colore", colore)
		_gomma[colore] = g
	var gom: Material = _gomma[colore]
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.44
	t.rings = 56
	t.ring_segments = 20
	for y in [0.27, 0.58]:
		_mesh(t, gom, Vector3.UP * y, true, n).scale = Vector3.ONE * (1.0 if y < 0.4 else 0.97)
	var c := CylinderMesh.new()
	c.top_radius = 1.1
	c.bottom_radius = 1.1
	c.height = 0.05
	_mesh(c, _ferro, Vector3.UP * 0.16, true, n)
	for k in 6:
		var a := TAU * k / 6.0
		var m := CapsuleMesh.new()
		m.radius = 0.17
		m.height = 0.78
		var s := _mesh(m, gom, Vector3(cos(a) * 0.72, 0.42, sin(a) * 0.72), true, n)
		s.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5)
		var h := TorusMesh.new()
		h.inner_radius = 0.05
		h.outer_radius = 0.08
		h.rings = 12
		h.ring_segments = 6
		var b := a + PI / 6.0
		var u := _mesh(h, _ferro, Vector3(cos(b) * 1.40, 0.55, sin(b) * 1.40), false, n)
		u.basis = Basis(Vector3.UP, -b) * Basis(Vector3.BACK, PI * 0.5)
	return n


## Il soffitto: lamiera nera, travi che scendono a raggiera verso la tela, due altoparlanti spenti.
func _soffitto() -> void:
	var nero := StandardMaterial3D.new()
	nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nero.albedo_color = Color(0.003, 0.0035, 0.005)
	nero.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b := BoxMesh.new()
	# (copre anche la galleria del nastro e la terrazza, fino al muro di fuori)
	b.size = Vector3(46.0, 0.2, 46.0)
	_mesh(b, nero, Vector3(22.5, 9.45, 10.5), false).name = "Soffitto"
	var trave := nero.duplicate() as StandardMaterial3D
	trave.albedo_color = Color(0.010, 0.0075, 0.006)
	var q := BoxMesh.new()
	# (comincia dopo la terrazza: davanti all'uscita si passa, e di lì si rivede tutto)
	q.size = Vector3(26.3, 4.6, 0.2)
	_mesh(q, nero, Vector3(20.15, 7.05, -8.02), false).name = "Muro_fondo_nord"
	var travi := []
	for k in 9:
		var t := BoxMesh.new()
		t.size = Vector3(0.16, 0.34, 41.6)
		travi.append([t, Transform3D(Basis.IDENTITY, Vector3(3.0 + k * 4.9, 9.19, 12.5))])
	unisci(travi, trave, "Soffitto_travi", false)


## Le lucine dell'attrazione: fili di lampadine sopra il canale d'uscita e la spiaggia, bruciate da trent'anni. Ne restano tre che si
## accendono ancora ([constant LUCINE_VIVE]), ognuna col suo colore e un metro di luce attorno.
var _lucine: Array[OmniLight3D] = []
var _m_lucine: Array[StandardMaterial3D] = []


func lucine() -> void:
	var colori := [Color(1.0, 0.62, 0.20), Color(0.95, 0.20, 0.06), Color(0.25, 0.85, 0.55), Color(1.0, 0.85, 0.35)]
	var morte: Array[StandardMaterial3D] = []
	for c: Color in colori:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c.r, c.g, c.b).lerp(Color(0.20, 0.19, 0.17), 0.65) * 0.22
		m.albedo_color.a = 1.0
		m.roughness = 0.35
		morte.append(m)
	for q: Array in LUCINE_VIVE:
		var m := StandardMaterial3D.new()
		m.resource_name = "lucina_%s" % q[3]
		m.albedo_color = (q[2] as Color) * 0.25
		m.albedo_color.a = 1.0
		m.emission_enabled = true
		m.emission = q[2]
		m.emission_energy_multiplier = 0.0
		m.roughness = 0.3
		_m_lucine.append(m)
	var sfera := SphereMesh.new()
	sfera.radius = 0.07
	sfera.height = 0.16
	sfera.radial_segments = 10
	sfera.rings = 6
	_lucine.resize(LUCINE_VIVE.size())
	# i pali: uno in mezzo, fra il vulcano e la cengia, e due piantati nella laguna (le palme lì accanto sono più basse delle corde)
	for q: Vector3 in [PALO_MEZZO, PALO_A, PALO_B]:
		var palo := CylinderMesh.new()
		palo.top_radius = 0.05
		palo.bottom_radius = 0.07
		var y0 := a_terra(q.x, q.z) - 0.02
		palo.height = q.y + 0.12 - y0
		_mesh(palo, _legno, Vector3(q.x, (q.y + 0.12 + y0) * 0.5, q.z)).name = "Palo"
	# [da, a, cala]: da una palma all'altra, da una torcia al muro; mai sotto i 2,3 m sulla strada
	var filo_n := -1
	for q in [[PALO_A, PALO_B, 0.7], [PALO_B, PALO_MEZZO, 0.9], [PALO_MEZZO, PALMA_FILI[0], 0.9], [PALO_B, PALMA_FILI[1], 0.7]]:
		filo_n += 1
		var n := int(q[0].distance_to(q[1]) / 0.55)
		var filo := []
		var bulbi := [[], [], [], []]
		var vive := []
		for i in n + 1:
			var k := float(i) / n
			var p: Vector3 = q[0].lerp(q[1], k) + Vector3.DOWN * q[2] * sin(k * PI)
			# (niente lampadina sui due attacchi: finirebbe dentro il palo)
			var viva := _lucina_viva(filo_n, i, n)
			if viva >= 0:
				vive.append([viva, p])
			elif i > 0 and i < n:
				bulbi[i % 4].append([sfera, Transform3D(Basis.IDENTITY, p)])
			if i < n:
				var k2 := float(i + 1) / n
				var p2: Vector3 = q[0].lerp(q[1], k2) + Vector3.DOWN * q[2] * sin(k2 * PI)
				var c := CylinderMesh.new()
				c.top_radius = 0.008
				c.bottom_radius = 0.008
				c.height = p.distance_to(p2)
				c.radial_segments = 4
				filo.append([c, Transform3D(Basis(Quaternion(Vector3.UP, (p2 - p).normalized())), (p + p2) * 0.5 + Vector3.UP * 0.075)])
		# (le lampadine sono figlie della loro corda: quando la nave la dondola vanno con lei)
		var corda := unisci(filo, _ferro, "Lucine_corda", false)
		for k in 4:
			unisci(bulbi[k], morte[k], "Lucine_%d" % k, false, corda)
		for w: Array in vive:
			var b := _mesh(sfera, _m_lucine[w[0]], w[1], false, corda)
			b.name = "LucinaViva_%d" % w[0]
			var o := OmniLight3D.new()
			o.name = "Luce"
			o.light_color = LUCINE_VIVE[w[0]][2]
			o.omni_range = 3.0
			o.omni_attenuation = 1.4
			o.light_energy = 0.0
			o.visible = false
			o.set_meta(&"risveglio_ignora", true)
			b.add_child(o)
			o.position = Vector3.DOWN * 0.14
			_lucine[w[0]] = o


## Quale lucina viva è la [param i]-esima del filo [param filo] (lungo [param n]), o -1.
static func _lucina_viva(filo: int, i: int, n: int) -> int:
	for k in LUCINE_VIVE.size():
		if LUCINE_VIVE[k][0] == filo and roundi(float(LUCINE_VIVE[k][1]) * n) == i:
			return k
	return -1


## Quanto sono accese le lucine (0-1).
func accendi_lucine(k: float) -> void:
	for i in _m_lucine.size():
		lucina(i, k)


## Una sola delle tre.
func lucina(i: int, k: float) -> void:
	_m_lucine[i].emission_energy_multiplier = 3.0 * k
	_lucine[i].light_energy = 1.2 * k
	_lucine[i].visible = k > 0.01


func posto_lucine(i: int) -> Node3D:
	return _lucine[i]


## Le tre vive: filo, a che punto del filo, colore, nome (rosse e ambra: mai rosa, che è di lei).
const LUCINE_VIVE := [[0, 0.62, Color(1.0, 0.50, 0.16), "ambra"], [1, 0.38, Color(1.0, 0.10, 0.04), "rossa"], [2, 0.55, Color(1.0, 0.50, 0.16), "ambra_b"]]


## Dove si attaccano le lucine.
const PALO_MEZZO := Vector3(29.9, 4.0, 5.6)
const PALO_A := Vector3(24.8, 3.6, -5.9)
const PALO_B := Vector3(33.6, 4.2, -5.0)
## I capi dei due fili che arrivano alla palma piantata in (40,3; 3,6): un centimetro dentro la corteccia, dalla parte da cui vengono. (Il tronco è
## storto, a tre metri d'altezza sta lì: i fili finivano nel vuoto a mezzo metro)
const PALMA_FILI: Array[Vector3] = [Vector3(39.987, 3.075, 3.093), Vector3(40.037, 3.087, 2.959)]
## Le lampade d'emergenza, le stesse della sala: una ogni dodici-quindici metri, sul punto dove si va. Una gabbia sopra la bocca della galleria,
## alle spalle di chi esce sulla pedana; una rossa sul palo in mezzo (la si vede già dalla curva: di lì passa la strada alta); una sul muro in
## faccia alla bocca della gola; una in fondo, sopra l'imbarco; e una alla prima curva della galleria, in faccia alla porta. Il faro cadendo se
## le porta via: le rosse tornano con la corrente del cratere (GiroRapide), le due dell'ingresso no.
var _rosse: Array[OmniLight3D] = []
var _gabbia: SpotLight3D
var _curva: OmniLight3D
var _globo: StandardMaterial3D
## Quanto è acceso il vetro di una lampada a gabbia.
const GLOBO := 2.2
## (si vede il 40%, come tutte le bianco-calde)
const GABBIA := 5.0


func _lampade() -> void:
	# sopra l'arco della galleria, verso la pedana (qui la roccia è quasi piana: la gobba più alta sporge di otto centimetri)
	var h := _muro(Vector3(9.4, 3.2, 3.2), Vector3(-1, 0, 0), 4.0)
	if not h.is_empty():
		var l := gabbia_a_muro(self, "LampadaGabbiaPedana", h[0] + (h[1] as Vector3) * 0.09, h[1])
		_piazzola(l.transform, Vector3(0.40, 0.50, 0.24))
		_globo = (l.find_child("globo", true, false) as MeshInstance3D).material_override
		# (un cono e non una sfera: dietro c'è la galleria, e senza ombre la luce passava la roccia)
		_gabbia = SpotLight3D.new()
		_gabbia.name = "LuceGabbia"
		_gabbia.light_color = Color(1.0, 0.76, 0.50)
		_gabbia.light_energy = GABBIA
		_gabbia.spot_range = 12.0
		_gabbia.spot_attenuation = 1.3
		_gabbia.spot_angle = 78.0
		_gabbia.spot_angle_attenuation = 0.5
		_gabbia.light_volumetric_fog_energy = 1.2
		_gabbia.position = l.position + (h[1] as Vector3) * 0.62 + Vector3.DOWN * 0.12
		_gabbia.basis = Basis.looking_at(Vector3(3.4, -2.5, -2.6), Vector3.UP)
		_gabbia.set_meta(&"risveglio_ignora", true)
		add_child(_gabbia)
	# alla prima curva della galleria, in faccia a chi apre la porta: è il punto a cui andare. Lì le pareti sono a un metro: metà luce
	# (non fa ombra: arriva poco, se no passava la roccia fin sul pianerottolo e sulla terrazza. E muore col sole, come la gabbia)
	_curva = _rossa_a_muro("LampadaRossaCurva", Vector3(2.4, 2.2, 1.9), Vector3(1, 0, 0), 0.5, 0.045)
	if _curva:
		_curva.omni_range = 4.2
	# sul palo di mezzo, dalla parte della strada
	var q := PALO_MEZZO + Vector3.DOWN * 1.15
	var lp := LampadaMuro.monta(self, q, Vector3(1.0, -0.35, 0.55), true, 0.056)
	lp.name = "LampadaRossaPalo"
	# (il collare stringe la staffa al palo: due millimetri più largo)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.058
	cm.bottom_radius = 0.058
	cm.height = 0.06
	cm.radial_segments = 24
	_mesh(cm, _ferro, Vector3(q.x, float(lp.get_meta(&"y_contatto")), q.z), false).name = "Collare"
	_rosse.append(_rossa(lp.position + Vector3(0.30, -0.12, 0.17)))
	# in faccia alla bocca della gola: si vede dalla spiaggia e dalla cengia, è lì che si va (mezzo metro sopra il tubo di bambù)
	_rossa_a_muro("LampadaRossaBocca", Vector3(33.0, 1.6, 21.8), Vector3(0.77, 0, 0.635))
	# in fondo alla gola: la parete di fuori, sopra la testa e sopra il tubo, dove si vede dall'imbarco
	_rossa_a_muro("LampadaRossaGola", Vector3(19.2, 0.2, 25.6), Vector3(0.3, 0, 1))


## Una rossa sulla roccia che si incontra da [param da] verso [param verso]. La roccia è a gobbe: la piastra sta su una piazzola di cemento, che
## sporge di [param sporge] m sul punto e copre i vuoti.
func _rossa_a_muro(nome: String, da: Vector3, verso: Vector3, quanto := 1.0, sporge := 0.025) -> OmniLight3D:
	var h := _muro(da, verso, 6.0)
	if h.is_empty():
		return null
	var n: Vector3 = h[1]
	var p: Vector3 = h[0] + n * sporge
	var l := LampadaMuro.monta(self, p, n + Vector3.DOWN * 0.35)
	l.name = nome
	_piazzola(l.transform * (l.get_node(^"Piastra") as Node3D).transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -LampadaMuro.PIASTRA.z * 0.5)), Vector3(0.36, 0.19, 0.20))
	_rosse.append(_rossa(p + n * 0.40 + Vector3.DOWN * 0.12, quanto))
	return _rosse[-1]


## Una piazzola di cemento gettata sulla roccia: [param dove] è il centro della sua faccia davanti, un millimetro dietro quello che regge, e guarda
## verso +Z. È un pezzo della roccia, non della lampada: ci sta dentro per metà apposta.
func _piazzola(dove: Transform3D, misura: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = misura
	var m := _mesh(b, _cemento(), Vector3.ZERO, false, get_node(^"Roccia"))
	m.transform = dove * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -misura.z * 0.5 - 0.001))
	m.name = "Piazzola"


var _m_cemento: StandardMaterial3D


func _cemento() -> StandardMaterial3D:
	if _m_cemento == null:
		_m_cemento = StandardMaterial3D.new()
		_m_cemento.resource_name = "piazzola_cemento"
		_m_cemento.albedo_color = Color(0.33, 0.32, 0.30)
		_m_cemento.roughness = 0.95
		_m_cemento.normal_enabled = true
		_m_cemento.normal_texture = load("res://assets/fiume_lento/texture/cemento_nrm.jpg")
	return _m_cemento


## La lampada a gabbia della sala su un muro: [param p] un punto del muro, [param fuori] verso la stanza.
func gabbia_a_muro(padre: Node3D, nome: String, p: Vector3, fuori: Vector3) -> Node3D:
	var n := Vector3(fuori.x, 0.0, fuori.z).normalized()
	var l := (load("res://assets/enigma_acquari/lampada_gabbia.glb") as PackedScene).instantiate() as Node3D
	l.name = nome
	l.transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p + n * 0.001)
	padre.add_child(l)
	for g: GeometryInstance3D in l.find_children("*", "GeometryInstance3D", true, false):
		g.lod_bias = 0.5
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vetro := StandardMaterial3D.new()
	vetro.resource_name = "globo_gabbia"
	vetro.albedo_color = Color(0.30, 0.24, 0.17)
	vetro.roughness = 0.35
	vetro.emission_enabled = true
	vetro.emission = Color(1.0, 0.76, 0.50)
	vetro.emission_energy_multiplier = GLOBO
	(l.find_child("globo", true, false) as MeshInstance3D).material_override = vetro
	return l


## Il muro di roccia da [param da] verso [param verso], entro [param quanto] metri: [punto (R), verso fuori (in piano)], o niente.
func _muro(da: Vector3, verso: Vector3, quanto: float) -> Array:
	var o := global_position
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o + da, o + da + verso.normalized() * quanto, Layers.WORLD))
	if h.is_empty():
		return []
	var n: Vector3 = h["normal"]
	return [h["position"] - o, Vector3(n.x, 0.0, n.z).normalized()]


func _rossa(dove: Vector3, quanto := 1.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.name = "LuceRossa"
	o.light_color = Color(1.0, 0.035, 0.02)
	o.omni_range = 7.0
	o.omni_attenuation = 1.8
	o.light_volumetric_fog_energy = 2.2
	o.position = dove
	o.set_meta(&"risveglio_ignora", true)
	o.set_meta(&"quanto", quanto)
	add_child(o)
	return o


## Quanto sono accese le rosse (0-1), e le due lampade dell'ingresso, la gabbia della pedana e la rossa della curva ([param ingresso], di serie
## uguale).
func rosse(k: float, ingresso := -1.0) -> void:
	var g := k if ingresso < 0.0 else ingresso
	for o in _rosse:
		var q := g if o == _curva else k
		o.light_energy = GiroRapide.ROSSA * q * float(o.get_meta(&"quanto"))
		o.visible = q > 0.01
	if _gabbia:
		_gabbia.light_energy = GABBIA * g
		_gabbia.visible = g > 0.01
		_globo.emission_energy_multiplier = GLOBO * g


## Quanto illumina una torcia: la parete accanto si deve accendere quanto la fiamma. E quanto il riverbero nella galleria d'ingresso.
const LUCE_TORCIA := 2.2
const RIVERBERO := 1.8
## Una torcia su tre brucia ancora: dietro R4, sulla spiaggia, al gomito della gola, all'imbarco.
const TORCE_VIVE := [1, 4, 8, 11]
var _luci_torce: Array[OmniLight3D] = []
var _riverbero: OmniLight3D
var _v_torce := PackedVector4Array()


## Quanto fuoco si specchia nell'acqua (0-1).
func fuoco(k: float) -> void:
	var v := _v_torce.duplicate()
	for i in v.size():
		v[i].w *= k
	m_acqua.set_shader_parameter(&"torce", v)
	for o in _luci_torce:
		o.light_energy = LUCE_TORCIA * k
		o.visible = k > 0.01
	_riverbero.light_energy = RIVERBERO * k
	_riverbero.visible = k > 0.01
