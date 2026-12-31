class_name GommoneShow
extends Node3D
## Un gommone della vasca dello show (gli stessi delle rapide): galleggia al suo ormeggio, legato con una corda, o sta in
## braccio a lei e la segue. ReteShow dice dove; qui si muove, dondola e porta chi ci sta sopra. Scoppiato (il numero 2, una
## volta sola) resta la pelle sgonfia sull'acqua.

const R := 1.15
const T := 0.32
const SOTTO := 0.15
const SPICCHI := 24
const LATI := 12

var indice := 1
var colore := Color(0.95, 0.42, 0.12)
## L'anello al muro o all'isola a cui è legato (locale alla zona).
var anello := Vector3.ZERO
## Dove deve stare il centro (locale alla zona, y = pelo).
var dove := Vector3.ZERO
var ormeggiato := true
var scoppiato := false
## Quanto pende verso un lato (rad) e da che parte: lei che ci si appoggia.
var pende := 0.0
var pende_verso := Vector3.RIGHT
## Quanto è stretto (0-1): la gomma si gonfia sopra e sotto le braccia di lei.
var stretta := 0.0

var corpo: AnimatableBody3D
var _q := Vector3.ZERO     # (con sync_to_physics la posizione del corpo arriva un passo dopo: il conto si tiene qui)
var _t := 0.0
var _corda: MeshInstance3D
var _matassa: MeshInstance3D
var _arrotolata := true
## Quanto pende dall'anello la corda slegata, piegata in due coi capi all'anello (m).
const CORDA_PENDE := 0.45
var _fuori := Vector3.BACK      # (dal muro verso l'acqua, all'anello)
var _maniglia := Vector3.ZERO
var _tubo: MeshInstance3D
var _pende := 0.0
var _giro := 0.0
var _scappa_t := 0.0
var _vel := Vector3.ZERO
var _forme: Array[CollisionShape3D] = []
var _parti: Array[Node3D] = []
var _pelle: MeshInstance3D


func _ready() -> void:
	_t = float(indice) * 1.7
	_giro = float(indice) * 0.9
	corpo = AnimatableBody3D.new()
	corpo.name = "Gommone"
	corpo.set_meta(&"passo", &"gomma")
	corpo.set_meta(&"bagnato", true)
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	corpo.sync_to_physics = true
	corpo.set_meta(&"superficie", &"gomma")
	corpo.position = dove + Vector3.DOWN * SOTTO
	add_child(corpo)
	_collisione()
	_disegna()
	metti_subito(dove)


## Senza scivolare: alla ripartenza e nelle prove.
func metti_subito(q: Vector3) -> void:
	dove = q
	_q = q
	_vel = Vector3.ZERO
	if corpo:
		corpo.transform = _posa(q)
		_aggiorna_corda()


func posizione() -> Vector3:
	return _q


func scoppia() -> void:
	if scoppiato:
		return
	scoppiato = true
	for f in _forme:
		f.set_deferred(&"disabled", true)
	for p in _parti:
		p.visible = false
	_corda.visible = false
	_pelle.visible = true


## Le scappa di mano: parte sull'acqua girando, e quando arriva è una pelle.
func scappa(fino: Vector3) -> void:
	if scoppiato or _scappa_t > 0.0:
		return
	dove = fino
	_scappa_t = 2.6


func intero() -> void:
	_scappa_t = 0.0
	scoppiato = false
	for f in _forme:
		f.set_deferred(&"disabled", false)
	for p in _parti:
		p.visible = true
	_pelle.visible = false


func _physics_process(delta: float) -> void:
	_t += delta
	var q := posizione()
	q.y = dove.y
	var via := dove - q
	# segue senza strappi, come una cosa che galleggia
	_vel = _vel.lerp((via * 4.0).limit_length(5.0), 1.0 - exp(-6.0 * delta))
	q += _vel * delta
	_q = q
	if _scappa_t > 0.0:
		_scappa_t -= delta
		_giro += delta * 6.0
		_tubo.scale = Vector3(1.0, clampf(_scappa_t / 2.6, 0.25, 1.0), 1.0)
		if _scappa_t <= 0.0:
			_tubo.scale = Vector3.ONE
			scoppia()
	_pende = lerpf(_pende, pende, 1.0 - exp(-3.0 * delta))
	corpo.transform = _posa(q)
	if _scappa_t <= 0.0 and (stretta > 0.0 or _tubo.scale != Vector3.ONE):
		var k := stretta
		_tubo.scale = Vector3(1.0 - 0.16 * k, 1.0 + 0.45 * k, 1.0 - 0.10 * k)
	_aggiorna_corda()


func _posa(q: Vector3) -> Transform3D:
	var su := 0.02 * sin(_t * 1.3)
	var b := Basis(Vector3.UP, _giro + 0.025 * sin(_t * 0.7)) * Basis(Vector3.RIGHT, deg_to_rad(1.2) * sin(_t * 0.9))
	if absf(_pende) > 0.0005 and pende_verso.length() > 0.1:
		b = Basis(Vector3.UP.cross(pende_verso.normalized()), _pende) * b
	return Transform3D(b, q + Vector3.UP * (su - SOTTO))


func _collisione() -> void:
	var rr := T / cos(PI / LATI)
	for k in SPICCHI:
		var punti := PackedVector3Array()
		for a: float in [TAU * k / SPICCHI, TAU * (k + 1) / SPICCHI]:
			var m := Vector3(cos(a), 0.0, sin(a))
			for j in LATI:
				var b := TAU * (j + 0.5) / LATI
				punti.append(m * (R + rr * cos(b)) + Vector3.UP * (T + rr * sin(b)))
		var forma := ConvexPolygonShape3D.new()
		forma.points = punti
		_forma(forma, Transform3D.IDENTITY)
	var fondo := CylinderShape3D.new()
	fondo.radius = R - T * 0.5
	fondo.height = 0.06
	_forma(fondo, Transform3D(Basis(), Vector3.UP * 0.03))
	for k in 6:
		var a := TAU * float(k) / 6.0
		var sb := BoxShape3D.new()
		sb.size = Vector3(0.84, 0.36, 0.26)
		_forma(sb, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.55 + Vector3.UP * 0.22))


func _forma(s: Shape3D, t: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.transform = t
	corpo.add_child(cs)
	_forme.append(cs)


func _disegna() -> void:
	var gomma := StandardMaterial3D.new()
	gomma.albedo_color = colore
	gomma.roughness = 0.38
	gomma.clearcoat_enabled = true
	gomma.clearcoat = 0.35
	gomma.clearcoat_roughness = 0.25
	var nera := StandardMaterial3D.new()
	nera.albedo_color = Color(0.06, 0.06, 0.07)
	nera.roughness = 0.6
	_tubo = MeshInstance3D.new()
	_tubo.name = "Tubolare"
	var tm := TorusMesh.new()
	tm.inner_radius = R - T
	tm.outer_radius = R + T
	tm.rings = 48
	tm.ring_segments = 16
	_tubo.mesh = tm
	_tubo.material_override = gomma
	_tubo.position = Vector3.UP * T
	_pezzo(_tubo)
	var disco := PezziVasca.cylinder(corpo, R, 0.06, Vector3.UP * 0.03, nera, "Fondo")
	_parti.append(disco)
	for k in 6:
		var a := TAU * float(k) / 6.0
		var s := PezziVasca.box(corpo, Vector3(0.84, 0.36, 0.26), Vector3.ZERO, gomma, "Sedile")
		s.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.55 + Vector3.UP * 0.22)
		_parti.append(s)
	for k in 6:
		var a := TAU * float(k) / 6.0 + PI / 6.0
		var m := Vector3(cos(a), 0.0, sin(a))
		var q := m * (R + T * 0.9) + Vector3.UP * T * 1.2
		var man := MeshInstance3D.new()
		man.name = "Maniglia"
		var mm := TorusMesh.new()
		mm.inner_radius = 0.045
		mm.outer_radius = 0.07
		mm.rings = 12
		mm.ring_segments = 6
		man.mesh = mm
		man.material_override = nera
		man.transform = Transform3D(Basis(m, Vector3.UP, m.cross(Vector3.UP)) * Basis(Vector3.RIGHT, PI * 0.5), q + m * 0.075)
		_pezzo(man)
	# (sedili, fondo e maniglie: una mesh per gomma)
	PezziVasca.unisci(corpo, ["Fondo", "Sedile", "Maniglia"], 60.0)
	_parti.clear()
	for c in corpo.get_children():
		if c is MeshInstance3D:
			_parti.append(c)
	# la pelle sgonfia: un disco molle a pieghe, a pelo d'acqua
	_pelle = MeshInstance3D.new()
	_pelle.name = "PelleSgonfia"
	_pelle.mesh = _mesh_pelle()
	var molle := gomma.duplicate() as StandardMaterial3D
	molle.cull_mode = BaseMaterial3D.CULL_DISABLED
	molle.roughness = 0.5
	_pelle.material_override = molle
	_pelle.position = Vector3.UP * (SOTTO + 0.015)
	_pelle.visible = false
	corpo.add_child(_pelle)
	_corda = MeshInstance3D.new()
	_corda.name = "Corda"
	_corda.mesh = ImmediateMesh.new()
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.5, 0.42, 0.3)
	mc.roughness = 0.9
	_corda.material_override = mc
	_corda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_corda)
	# slegato, la corda sta arrotolata sul suo anello
	_matassa = MeshInstance3D.new()
	_matassa.name = "Matassa"
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 0.07
	tm2.outer_radius = 0.125
	tm2.rings = 24
	tm2.ring_segments = 8
	_matassa.mesh = tm2
	_matassa.material_override = mc
	var fuori := Vector3(anello.x if indice in [2, 3] else 0.0, 0.0, anello.z).normalized() * (1.0 if indice in [2, 3] else -1.0)
	_fuori = fuori
	_matassa.transform = Transform3D(Basis(fuori.cross(Vector3.UP), fuori, Vector3.UP), anello + fuori * 0.0275)
	add_child(_matassa)


func _pezzo(m: MeshInstance3D) -> void:
	corpo.add_child(m, true)
	_parti.append(m)


## Gomma vuota: raggi irregolari, pieghe che partono dal centro, un lembo rialzato dove è scoppiata.
func _mesh_pelle() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var anelli := 10
	var raggi := 48
	var punto := func(i: int, k: int) -> Vector3:
		var a := TAU * k / raggi
		var f := float(i) / anelli
		var bordo := 1.35 + 0.16 * sin(a * 3.0 + 1.0) + 0.09 * sin(a * 7.0)
		if absf(wrapf(a - 0.8, -PI, PI)) < 0.35:
			bordo *= 0.62
		var h := 0.05 * f * sin(a * 11.0 + f * 3.0) + 0.035 * sin(a * 5.0 - f * 6.0) * f
		h += 0.13 * exp(-pow(wrapf(a - 0.8, -PI, PI) * 2.6, 2.0)) * f
		return Vector3(cos(a) * bordo * f, h + 0.03, sin(a) * bordo * f)
	for i in anelli:
		for k in raggi:
			var a: Vector3 = punto.call(i, k)
			var b: Vector3 = punto.call(i + 1, k)
			var c: Vector3 = punto.call(i + 1, k + 1)
			var d: Vector3 = punto.call(i, k + 1)
			for v in ([a, b, c, a, c, d] if i > 0 else [a, b, c]):
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()


## L'anello è davanti a chi guarda, abbastanza vicino da vedere che cosa c'è appeso.
func _guardata() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var p := to_global(anello)
	return cam != null and cam.global_position.distance_to(p) < 22.0 and cam.is_position_in_frustum(p)


## La corda: dalla maniglia più vicina all'anello, quando è all'ormeggio. Appena slegata pende dall'anello piegata in due, davanti alla
## piastra; arrotolata la si ritrova quando non la si stava guardando (prima la matassa compariva davanti agli occhi, collaudo del 31 dicembre).
func _aggiorna_corda() -> void:
	if scoppiato:
		return
	var im := _corda.mesh as ImmediateMesh
	im.clear_surfaces()
	var da := anello
	var a := anello
	var vicino := ormeggiato and Vector2(_q.x - dove.x, _q.z - dove.z).length() < 0.4
	if vicino:
		_arrotolata = false
	elif not _arrotolata:
		_arrotolata = not _guardata()
	_corda.visible = not _arrotolata
	_matassa.visible = _arrotolata
	if _arrotolata:
		return
	if vicino:
		var meglio := INF
		for k in 6:
			var g := TAU * float(k) / 6.0 + PI / 6.0
			var m := Vector3(cos(g), 0.0, sin(g))
			var q := corpo.transform * (m * (R + T * 0.9 + 0.12) + Vector3.UP * T * 1.2)
			if q.distance_to(anello) < meglio:
				meglio = q.distance_to(anello)
				a = q
	var n := 8 if vicino else 18
	var r := 0.016
	var punto := func(f: float) -> Vector3:
		if vicino:
			return da.lerp(a, f) + Vector3.DOWN * 0.10 * 4.0 * f * (1.0 - f)
		var giu := sin(PI * f)
		return anello + _fuori * (r + 0.001) + _fuori.cross(Vector3.UP) * -cos(PI * f) * (0.02 + 0.12 * giu) + Vector3.DOWN * CORDA_PENDE * pow(giu, 0.8)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var prima: Vector3 = punto.call(0.0)
	for i in range(1, n + 1):
		var q: Vector3 = punto.call(float(i) / n)
		var dir := (q - prima).normalized()
		var u := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized() * r
		var v := dir.cross(u).normalized() * r
		for s: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			for p: Vector3 in [prima + s[0], q + s[0], q + s[1], prima + s[0], q + s[1], prima + s[1]]:
				im.surface_set_normal((s[0] + s[1]).normalized())
				im.surface_add_vertex(p)
		prima = q
	im.surface_end()
