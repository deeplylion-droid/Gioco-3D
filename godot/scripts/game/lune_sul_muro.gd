class_name LuneSulMuro
extends MeshInstance3D
## Una luna per ogni notte vera in cui sei stato via (build di stupore, interfaccia, sezione 4). Continui la partita, e sul
## muro accanto a dove hai dormito qualcuno ha disegnato quattro lune in fila col pastello turchese. L'ultima perde ancora le
## briciole. Dalla settima ce n'è una rosa, il doppio delle altre, al contrario, fatta con un dito bagnato: è lei che imita i
## bambini, e sbaglia. Dove l'acqua non arriva a quattro metri la rosa non c'è.
##
## Una mesh sola, un materiale solo. Il posto si trova da sé: il muro libero e piatto più vicino a dove ti svegli, dalla
## parte dove guardi. Una zona che ne vuole uno preciso mette un Marker3D nel gruppo «posto_lune» (il suo -Z entra nel muro).
## Restano lì per tutta la partita (Interfaccia.memoria). Interruttore: LuneSulMuro.attive.

const GRUPPO := &"posto_lune"
const LARGO := 1.4
const ALTO := 0.8
const DAL_MURO := 0.003
## Il centro del disegno: all'altezza di un bambino in piedi, o in punta di piedi, o seduto.
const ALTEZZE := [0.80, 1.15, 0.55]
const RIGA_ALTA := 0.145
const ACQUA := 4.0
const RAGGIO := 4.5
## Il muro si guarda di fronte: il coseno più piccolo ammesso (circa 50 gradi). E quanto conta che sia illuminato.
const DRITTO := 0.64
const LUCE_CONTA := 2.2
const FOGLIO := "res://assets/ui/lune/lune.png"          # 4 x 3: otto lune turchesi, poi la rosa grande

static var attive := true
## Che cosa occupava l'ultimo muro scartato (per tests/diagnosi_lune.gd).
static var ultimo_ingombro := ""

var quante := 0
var con_rosa := false


## Disegna le lune vicino a [param g] dopo [param notti] notti via. Null se non c'è un muro adatto.
static func disegna(g: Player, notti: int) -> LuneSulMuro:
	if not attive or notti <= 0 or g == null:
		return null
	var trovato := cerca_posto(g, notti)
	if trovato.is_empty():
		return null
	var posto: Transform3D = trovato["posto"]
	var l := metti(g.get_tree().current_scene, posto, notti, Assenza.rosa(notti) and acqua_vicina(g, posto.origin), trovato["per_riga"])
	l._briciole()
	var tutte: Array = Interfaccia.memoria.get("lune", [])
	tutte.append({"scena": g.get_tree().current_scene.scene_file_path, "notti": notti, "rosa": l.con_rosa,
			"posto": var_to_str(posto), "per_riga": trovato["per_riga"]})
	Interfaccia.memoria["lune"] = tutte
	return l


## Le lune delle altre volte tornano sui loro muri (lo chiama Interfaccia quando il livello è pronto).
static func rimetti(scena: Node) -> void:
	if scena == null or not attive:
		return
	for l in Interfaccia.memoria.get("lune", []):
		if String(l.get("scena", "")) == scena.scene_file_path:
			metti(scena, str_to_var(String(l["posto"])), int(l["notti"]), bool(l["rosa"]), int(l.get("per_riga", 0)))


static func metti(scena: Node, posto: Transform3D, notti: int, rosa: bool, per_riga := 0) -> LuneSulMuro:
	var l := LuneSulMuro.new()
	l.name = "Lune"
	l.quante = clampi(notti, 1, Assenza.TETTO)
	l.con_rosa = rosa
	l.mesh = _fila(l.quante, rosa, per_riga if per_riga > 0 else forme(l.quante)[0])
	l.material_override = _materiale()
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	scena.add_child(l)
	l.global_transform = posto
	return l


## Dalla seconda notte ti avevano coperto: l'asciugamano a righe è lì per terra, dove ti sei alzato.
static func asciugamano(g: Player) -> Node3D:
	var scena := load("res://assets/models/dorme/asciugamano.glb") as PackedScene
	if scena == null:
		return null
	var avanti := -Basis(Vector3.UP, g.yaw).z
	var spazio := g.get_world_3d().direct_space_state
	for a in [2.5, -2.5, 1.9, -1.9, PI]:
		var p := g.global_position + avanti.rotated(Vector3.UP, a) * 0.95
		# (steso davvero per terra: nove punti alla stessa altezza)
		var alto := INF
		var piano := true
		for ix in [-1, 0, 1]:
			for iz in [-1, 0, 1]:
				var q := p + Vector3(ix * 0.5, 0, iz * 0.5)
				var h := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 0.3, Layers.WORLD | Layers.PROPS, [g.get_rid()]))
				if h.is_empty() or h.normal.y < 0.99 or alto != INF and absf(h.position.y - alto) > 0.01:
					piano = false
					break
				alto = h.position.y
			if not piano:
				break
		if not piano or ingombro(g, Transform3D(Basis.IDENTITY, Vector3(p.x, alto + 0.35, p.z)), Vector3(1.0, 0.6, 1.0)):
			continue
		var n := scena.instantiate() as Node3D
		n.name = "AsciugamanoDeiBambini"
		g.get_tree().current_scene.add_child(n)
		n.global_transform = Transform3D(Basis(Vector3.UP, a * 1.7), Vector3(p.x, alto, p.z))
		for m in n.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).material_override = spugna()
			(m as GeometryInstance3D).visibility_range_end = 18.0
		return n
	return null


## La spugna a righe, una per tutti gli asciugamani.
static func spugna() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/models/dorme/asciugamano_righe.jpg")
	m.roughness = 0.95
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# --- Il disegno --------------------------------------------------------------------------------

## Una fila storta da bambino; oltre dodici si va a capo, oltre trenta è un cielo.
static func _fila(n: int, rosa: bool, per_riga: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 1997 + n
	var righe := ceili(float(n) / per_riga)
	var passo := passo_di(per_riga)
	var lato := 0.105 if n <= 14 else 0.088
	# (oltre due settimane non è più una fila: è un cielo)
	var storto := 0.016 if n <= 14 else 0.045
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quale_rosa := mini(n - 2, 5) if rosa else -1
	for i in n:
		var c := i % per_riga
		var in_riga := mini(per_riga, n - (i / per_riga) * per_riga)
		var x := (c - (mini(per_riga, n) - 1) * 0.5) * passo + r.randf_range(-storto, storto)
		var y := ((righe - 1) * 0.5 - i / per_riga) * RIGA_ALTA + r.randf_range(-storto, storto) * 1.1 - 0.012 * sin(c * 1.3)
		if in_riga < 0:
			continue
		if i == quale_rosa:
			_quadro(st, Vector2(x, y + 0.01), lato * 2.0, r.randf_range(-0.12, 0.12), Rect2(0.0, 2.0 / 3.0, 0.25, 1.0 / 3.0), true)
		else:
			var k := r.randi_range(0, 7)
			_quadro(st, Vector2(x, y), lato * r.randf_range(0.9, 1.1), r.randf_range(-0.3, 0.3), Rect2((k % 4) * 0.25, (k / 4) / 3.0, 0.25, 1.0 / 3.0), false)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _quadro(st: SurfaceTool, c: Vector2, lato: float, ang: float, uv: Rect2, specchio: bool) -> void:
	var m := lato * 0.5
	var v := []
	for q in [Vector2(-m, m), Vector2(m, m), Vector2(m, -m), Vector2(-m, -m)]:
		var p: Vector2 = q.rotated(ang) + c
		v.append(Vector3(p.x, p.y, 0.0))
	var u := [uv.position, uv.position + Vector2(uv.size.x, 0), uv.end, uv.position + Vector2(0, uv.size.y)]
	if specchio:
		u = [u[1], u[0], u[3], u[2]]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(u[i])
		st.add_vertex(v[i])


static func _materiale() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t := load(FOGLIO) as Texture2D
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.62
	m.metallic_specular = 0.35
	# (la cera si legge anche sotto il rosso d'emergenza, dove il turchese sarebbe nero: un filo di luce sua)
	m.emission_enabled = true
	m.emission_texture = t
	m.emission = Color.BLACK
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_energy_multiplier = 0.20
	m.render_priority = 1
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 14.0
	m.distance_fade_max_distance = 10.0
	return m


## L'ultima è appena finita: le briciole di cera scendono ancora lungo il muro.
func _briciole() -> void:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 1.6
	p.explosiveness = 0.0
	p.direction = Vector3(0, -1, 0.25)
	p.spread = 25.0
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.10
	p.gravity = Vector3(0, -1.6, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.035
	var q := BoxMesh.new()
	q.size = Vector3(0.004, 0.003, 0.003)
	var m := StandardMaterial3D.new()
	m.albedo_color = TreMani.TURCHESE
	m.emission_enabled = true
	m.emission = TreMani.TURCHESE
	m.emission_energy_multiplier = 0.12
	q.material = m
	p.mesh = q
	add_child(p)
	p.position = ultima() + Vector3(0, -0.03, 0.01)
	p.emitting = true
	var t := get_tree().create_timer(7.0, false)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false)


## Il centro dell'ultima luna, nelle coordinate di questo nodo.
func ultima() -> Vector3:
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var c := Vector3.ZERO
	for i in range(v.size() - 6, v.size()):
		c += v[i] / 6.0
	return c


# --- Il posto ----------------------------------------------------------------------------------

## Le lune si mettono come c'è posto, un bambino fa così: una fila lunga, se il muro è libero; se no a capo, o in colonna.
static func forme(notti: int) -> Array[int]:
	var p: Array[int] = []
	for x: int in ([12, 7, 5, 4, 3] if notti > 14 else [7, 5, 4, 3, 2]):
		var y := mini(x, notti)
		if not p.has(y) and ceili(float(notti) / y) * RIGA_ALTA <= 1.2:
			p.append(y)
	return p


static func passo_di(per_riga: int) -> float:
	return LARGO / 12.0 if per_riga > 7 else 0.19


## Quanto muro ci vuole per tante lune, messe così.
static func foglio(notti: int, per_riga: int) -> Vector2:
	return Vector2(passo_di(per_riga) * per_riga + 0.10, RIGA_ALTA * ceili(float(notti) / per_riga) + 0.14)


## Il muro dove stanno: quello scelto a mano, se c'è entro 3 m, o quello libero e piatto che si vede meglio da dove ti
## svegli, entro 4,5 m (più è lontano, più sono grandi). «posto» ha +Z che esce dal muro. Vuoto se non c'è posto.
static func cerca_posto(g: Player, notti := 30) -> Dictionary:
	var piedi := g.global_position
	for m in g.get_tree().get_nodes_in_group(GRUPPO):
		if m is Node3D and (m as Node3D).global_position.distance_to(piedi) < 3.0:
			var t := (m as Node3D).global_transform.orthonormalized()
			return {"posto": Transform3D(t.basis, t.origin), "per_riga": forme(notti)[0]}
	var luci := _luci_vicine(g)
	for per_riga in forme(notti):
		var t := _il_meglio(g, foglio(notti, per_riga), luci)
		if t != Transform3D():
			return {"posto": t, "per_riga": per_riga}
	return {}


static func _il_meglio(g: Player, misura: Vector2, luci: Array[Light3D]) -> Transform3D:
	var piedi := g.global_position
	var spazio := g.get_world_3d().direct_space_state
	var meglio := Transform3D()
	var voto := INF
	# (a ventaglio da dove guardi: a destra e a sinistra prima, dietro per ultimo)
	for i in 24:
		var a := (i + 1) / 2 * (TAU / 24.0) * (1.0 if i % 2 == 0 else -1.0)
		var dir := Vector3(-sin(g.yaw + a), 0.0, -cos(g.yaw + a))
		for alto: float in ALTEZZE:
			if alto - misura.y * 0.5 < 0.15:
				continue
			var da := piedi + Vector3.UP * alto
			var h := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + dir * RAGGIO, Layers.WORLD, [g.get_rid()]))
			if h.is_empty() or absf(h.normal.y) > 0.05 or not h.collider is StaticBody3D or h.collider is AnimatableBody3D:
				continue
			var n: Vector3 = h.normal
			var lato := Vector3.UP.cross(n).normalized()
			for sposta: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.2, -1.2]:
				var c: Vector3 = h.position + lato * sposta
				var dritto := Vector2(n.x, n.z).dot(Vector2(piedi.x - c.x, piedi.z - c.z).normalized())
				var lontano := piedi.distance_to(Vector3(c.x, piedi.y, c.z))
				# (mai di taglio, mai col naso sul muro)
				if dritto < DRITTO or lontano < 0.8:
					continue
				var cresce := clampf(lontano / 1.8, 1.0, 2.0)
				var v := absf(a) * 0.35 + absf(lontano - 1.6) * 0.3 + (1.0 - dritto) * 1.6 + absf(alto - ALTEZZE[0]) * 0.6 - LUCE_CONTA
				if v >= voto:
					continue
				v += LUCE_CONTA * (1.0 - _luce(spazio, luci, c + n * 0.03, n))
				if v < voto and _libero(spazio, c, n, lato, g, misura * cresce) and si_vede(spazio, g, c + n * 0.02, lato, misura.x * cresce):
					voto = v
					meglio = Transform3D(Basis(lato * cresce, Vector3.UP * cresce, n), c + n * DAL_MURO)
	return meglio


## Le luci accese che possono arrivare fin qui. Si cercano una volta, al risveglio.
static func _luci_vicine(g: Player) -> Array[Light3D]:
	var p: Array[Light3D] = []
	for n in g.get_tree().current_scene.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l is DirectionalLight3D or not l.is_visible_in_tree() or l.light_energy < 0.05 or g.is_ancestor_of(l):
			continue
		var portata: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		if l.global_position.distance_to(g.global_position) < portata + 3.0:
			p.append(l)
	return p


## Quanta luce cade su quel punto di muro, da 0 (buio) a 1.
static func _luce(spazio: PhysicsDirectSpaceState3D, luci: Array[Light3D], c: Vector3, n: Vector3) -> float:
	var tot := 0.0
	for l in luci:
		var v := l.global_position - c
		var d := v.length()
		var portata: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		if d > portata or v.dot(n) <= 0.0:
			continue
		if l is SpotLight3D and rad_to_deg((-l.global_basis.z).angle_to(-v)) > (l as SpotLight3D).spot_angle:
			continue
		if not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(c, l.global_position, Layers.WORLD)).is_empty():
			continue
		tot += l.light_energy * l.light_color.get_luminance() * v.normalized().dot(n) * pow(1.0 - d / portata, 1.0)
	return 1.0 - exp(-tot)


## Quindici raggi sul foglio: il muro è tutto alla stessa distanza, e davanti non c'è niente.
static func _libero(spazio: PhysicsDirectSpaceState3D, c: Vector3, n: Vector3, lato: Vector3, g: Player, misura := Vector2(LARGO, ALTO)) -> bool:
	for ix in 5:
		for iy in 3:
			var p := c + lato * (ix - 2) * misura.x * 0.25 + Vector3.UP * (iy - 1) * misura.y * 0.5
			var q := PhysicsRayQueryParameters3D.create(p + n * 0.6, p - n * 0.05, Layers.WORLD | Layers.PROPS, [g.get_rid()])
			var h := spazio.intersect_ray(q)
			if h.is_empty() or absf((h.position - p).dot(n)) > 0.006 or h.normal.dot(n) < 0.999:
				return false
	# (e gli arredi senza collisioni: quello che si disegna davanti al foglio, o appeso lì)
	return not ingombro(g, Transform3D(Basis(lato, Vector3.UP, n), c + n * 0.21), Vector3(misura.x, misura.y, 0.38))


## Da dove ti svegli, in piedi e da terra, si vedono il centro e i lati del foglio.
static func si_vede(spazio: PhysicsDirectSpaceState3D, g: Player, c: Vector3, lato: Vector3, largo := LARGO) -> bool:
	for alto: float in [0.45, 1.6]:
		var occhio: Vector3 = g.global_position + Vector3.UP * alto
		for x: float in [-0.42, 0.0, 0.42]:
			var h := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, c + lato * x * largo, Layers.WORLD | Layers.PROPS, [g.get_rid()]))
			if not h.is_empty():
				return false
	return true


## C'è una mesh (non un muro, non una stanza intera) dentro questa scatola?
static func ingombro(g: Player, dove: Transform3D, misure: Vector3) -> bool:
	var scatola := dove * AABB(-misure * 0.5, misure)
	for id in RenderingServer.instances_cull_aabb(scatola, g.get_world_3d().scenario):
		var m := instance_from_id(id) as GeometryInstance3D
		if m == null or not m.is_visible_in_tree() or m is GPUParticles3D or m is CPUParticles3D or g.is_ancestor_of(m) or m is LuneSulMuro:
			continue
		# (le pile di casse sono istanze: sui listelli il disegno starebbe sospeso)
		if m is MultiMeshInstance3D:
			if _istanza_dentro(m, dove * AABB(-misure * 0.5 - Vector3(0, 0, 0.1), misure + Vector3(0, 0, 0.1))):
				ultimo_ingombro = "istanze di %s" % m.name
				return true
			continue
		var b := m.global_transform * m.get_aabb()
		if b.get_longest_axis_size() > 3.5 or b.get_shortest_axis_size() < 0.004:
			continue
		if b.intersects(scatola):
			ultimo_ingombro = "%s %s" % [m.name, b]
			return true
	return false


static func _istanza_dentro(m: MultiMeshInstance3D, scatola: AABB) -> bool:
	var mm := m.multimesh
	if mm == null or mm.mesh == null or mm.instance_count > 6000:
		return false
	var base := mm.mesh.get_aabb()
	# (briciole, goccioline, erba: troppo piccole per contare)
	if base.get_longest_axis_size() < 0.15:
		return false
	var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	for i in n:
		if (m.global_transform * mm.get_instance_transform(i) * base).intersects(scatola):
			return true
	return false


## L'acqua arriva a quattro metri da qui? (La regola dell'asciutto vale anche quando non giochi.)
static func acqua_vicina(g: Player, da: Vector3) -> bool:
	for s in g.get_tree().get_nodes_in_group(&"water_sources"):
		if s is Node3D and (s as Node3D).global_position.distance_to(da) < ACQUA:
			return true
	var q := PhysicsShapeQueryParameters3D.new()
	var sfera := SphereShape3D.new()
	sfera.radius = ACQUA
	q.shape = sfera
	q.transform = Transform3D(Basis.IDENTITY, da)
	q.collision_mask = Layers.WATER_VOLUMES
	q.collide_with_areas = true
	return not g.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
