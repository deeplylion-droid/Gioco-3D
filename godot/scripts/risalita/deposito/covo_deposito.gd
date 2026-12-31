class_name CovoDeposito
extends Node3D
## La tana dell'agnellino (tecnici_tessera.md, 10): a un filo sono appese ventuno tessere come la tua, con una faccia a
## pastello al posto della foto; il ventiduesimo gancio è vuoto. Per terra le prove dove ha disegnato te, sempre di spalle. La
## tua tessera è in una cassetta in cima a una rulliera, dentro una gabbia: un getto sulla paletta a strisce apre il fermo e la
## cassetta scende da sola, facendo un chiasso tremendo.

signal scesa

const D := "res://assets/tecnici/deposito/"
const F := DepositoPremi.PIANO
const MURO := -43.2
## Il filo delle tessere, sul muro ovest: z del primo gancio, passo, quota.
const FILO_Z := 24.75
const FILO_PASSO := 0.24
const FILO_Y := F + 1.62
const GRANDE := 2.0
## La rulliera: da (alto, nella gabbia) a (basso).
const ALTO_R := Vector3(-42.65, F + 1.46, 23.2)
const BASSO_R := Vector3(-39.55, F + 0.90, 23.2)
const LARGA := 0.44
const DISCESA := 2.4

var aperta := false
var cassetta: Node3D
var ghirlanda: FiloLampadine
var paletta: WaterHitbox
var _fermo: Node3D
var _k := 0.0
var _parte := false
var _spenta := 0.0
var _voce := 0.0


func _ready() -> void:
	add_to_group(&"persist")
	_tessere()
	_rulliera()
	_per_terra()
	_foglio()
	_ghirlanda()
	_scatole()


func _tessere() -> void:
	var filo := MeshInstance3D.new()
	filo.name = "Filo"
	var c := CylinderMesh.new()
	c.top_radius = 0.003
	c.bottom_radius = 0.003
	c.height = 23 * FILO_PASSO + 0.004
	c.radial_segments = 5
	filo.mesh = c
	filo.material_override = Superfici.nudo("gomma_nera")
	filo.rotation_degrees.x = 90.0
	filo.position = Vector3(MURO + 0.03, FILO_Y, FILO_Z + 10.5 * FILO_PASSO)
	add_child(filo)
	# i ganci: chiodi nel muro che reggono il filo, uno per tessera (ventidue)
	var chiodo := BoxMesh.new()
	chiodo.size = Vector3(0.045, 0.007, 0.007)
	var posti: Array[Transform3D] = []
	for i in 22:
		posti.append(Transform3D(Basis.IDENTITY, Vector3(MURO + 0.0215, FILO_Y + 0.004, FILO_Z + i * FILO_PASSO)))
	for q in [-1, 22]:
		posti.append(Transform3D(Basis.IDENTITY, Vector3(MURO + 0.0215, FILO_Y + 0.004, FILO_Z + q * FILO_PASSO)))
	_multi("Ganci", chiodo, posti, Superfici.nudo("metallo_grezzo"))
	var m := StandardMaterial3D.new()
	m.resource_name = "tessere_covo"
	m.albedo_texture = load(D + "tessere_covo.png")
	m.roughness = 0.42
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.08
	var rng := RandomNumberGenerator.new()
	rng.seed = 1976
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.0856 * GRANDE
	var h := 0.054 * GRANDE
	for i in 21:
		var u := Rect2((i % 7) / 7.0, (i / 7) / 3.0, 1.0 / 7.0, 1.0 / 3.0).grow(-0.002)
		# appese per l'angolo alto al filo, ognuna un po' storta
		var g := deg_to_rad(rng.randf_range(-7.0, 7.0))
		var b := Basis(Vector3.RIGHT, g)
		var alto := Vector3(MURO + 0.0345, FILO_Y + 0.002, FILO_Z + i * FILO_PASSO)
		var a := func(y: float, z: float) -> Vector3: return alto + b * Vector3(0, y, z)
		# (guarda verso +x: la destra di chi legge è -z)
		var q := [a.call(0.0, w * 0.5), a.call(0.0, -w * 0.5), a.call(-h, -w * 0.5), a.call(-h, w * 0.5)]
		var uv := [u.position, Vector2(u.end.x, u.position.y), u.end, Vector2(u.position.x, u.end.y)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.RIGHT)
			st.set_uv(uv[k])
			st.add_vertex(q[k])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Tessere"
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)


func _multi(nome: String, mesh: Mesh, posti: Array[Transform3D], m: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = posti.size()
	for i in posti.size():
		mm.set_instance_transform(i, posti[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.material_override = m
	mi.set_meta(&"trasformazioni", posti)
	add_child(mi)


func _box(nome: String, size: Vector3, pos: Vector3, m: Material, corpo: Node3D = null, padre: Node3D = self, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = Superfici.scatola(size)
	mi.material_override = m
	mi.position = pos
	mi.rotation = giro
	padre.add_child(mi)
	if corpo:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		f.shape = b
		f.position = pos
		f.rotation = giro
		corpo.add_child(f)
	return mi


func _rulliera() -> void:
	var ferro := Superfici.materiale("metallo_grezzo", DepositoPremi.ZONA)
	var rosso := Superfici.materiale("vernice_rossa", DepositoPremi.ZONA)
	var corpo := StaticBody3D.new()
	corpo.name = "Rulliera"
	add_child(corpo)
	var via := BASSO_R - ALTO_R
	var lungo := via.length()
	var giu := Vector3(0, 0, atan2(via.y, via.x))
	var mezzo := (ALTO_R + BASSO_R) * 0.5
	for s in [-1.0, 1.0]:
		_box("Sponda%d" % int(s), Vector3(lungo, 0.09, 0.02), mezzo + Vector3(0, 0, s * LARGA * 0.5), rosso, corpo, self, giu)
	# i rulli, ogni 9 cm, fra le due sponde
	var r := CylinderMesh.new()
	r.top_radius = 0.021
	r.bottom_radius = 0.021
	r.height = LARGA - 0.02
	r.radial_segments = 10
	r.rings = 0
	var posti: Array[Transform3D] = []
	var n := int(lungo / 0.09)
	for i in n:
		posti.append(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ALTO_R + via * ((i + 0.5) / n)))
	_multi("Rulli", r, posti, Superfici.nudo("metallo_grezzo"))
	# le gambe, a coppie, da terra alla sponda
	for t in [0.06, 0.5, 0.95]:
		var q: Vector3 = ALTO_R + via * float(t)
		for s in [-1.0, 1.0]:
			var y: float = q.y - 0.02
			_box("Gamba", Vector3(0.04, y - F, 0.03), Vector3(q.x, (y + F) * 0.5, q.z + s * (LARGA * 0.5 + 0.025)), ferro, corpo)
		_box("Traversa", Vector3(0.03, 0.03, LARGA + 0.03), Vector3(q.x, F + 0.25, q.z), ferro)
	# sotto, i pacchi che nessuno ha più messo sui rulli: fra le gambe non ci si infila, nemmeno accovacciati
	var cartone := Superfici.materiale("cartone", DepositoPremi.ZONA, {"tinta": Color(0.25, 0.19, 0.14)})
	for q: Array in [[Vector3(0.62, 0.40, 0.38), -41.60, 0.0, 2.0], [Vector3(0.50, 0.32, 0.34), -41.63, 0.40, -5.0],
			[Vector3(0.70, 0.42, 0.38), -40.45, 0.0, -2.0], [Vector3(0.44, 0.30, 0.32), -40.53, 0.42, 6.0]]:
		var m: Vector3 = q[0]
		_box("Pacco", m, Vector3(q[1], F + float(q[2]) + m.y * 0.5, ALTO_R.z), cartone, null, self, Vector3(0, deg_to_rad(q[3]), 0))
	var sotto := StaticBody3D.new()
	sotto.name = "SottoLaRulliera"
	sotto.collision_layer = Layers.BARRIERS      # (ferma chi cammina; il getto e gli sguardi passano)
	sotto.collision_mask = 0
	add_child(sotto)
	var fs := CollisionShape3D.new()
	var bs2 := BoxShape3D.new()
	bs2.size = Vector3(BASSO_R.x + 42.05, 0.9, LARGA + 0.08)
	fs.shape = bs2
	fs.position = Vector3((BASSO_R.x - 42.05) * 0.5, F + 0.45, ALTO_R.z)
	sotto.add_child(fs)
	# il fermo in fondo
	_box("Battuta", Vector3(0.02, 0.10, LARGA), BASSO_R + Vector3(0.0, 0.06, 0), rosso, corpo)
	# la gabbia: sbarre dal pavimento a 2,3 m attorno alla testa della rulliera, col varco da cui esce la cassetta
	var gx0 := MURO
	var gx1 := -42.05
	var gz := 0.62
	var alta := 2.3
	var barre: Array[Transform3D] = []
	var x := gx0 + 0.05
	while x < gx1 + 0.01:
		for s in [-1.0, 1.0]:
			barre.append(Transform3D(Basis.IDENTITY, Vector3(x, F + alta * 0.5, ALTO_R.z + s * gz)))
		x += 0.11
	var z := -gz + 0.11
	while z < gz - 0.05:
		if absf(z) > LARGA * 0.5 + 0.05:
			barre.append(Transform3D(Basis.IDENTITY, Vector3(gx1, F + alta * 0.5, ALTO_R.z + z)))
		z += 0.11
	var barra := BoxMesh.new()
	barra.size = Vector3(0.012, alta, 0.012)
	_multi("Sbarre", barra, barre, Superfici.nudo("metallo_grezzo"))
	for y in [F + 0.02, F + alta - 0.02]:
		for s in [-1.0, 1.0]:
			_box("Telaio", Vector3(gx1 - gx0, 0.04, 0.03), Vector3((gx0 + gx1) * 0.5, y, ALTO_R.z + s * gz), ferro)
		_box("Telaio", Vector3(0.03, 0.04, gz * 2.0 + 0.03), Vector3(gx1, y, ALTO_R.z), ferro)
	for f in [[Vector3(gx1 - gx0, alta, 0.05), Vector3((gx0 + gx1) * 0.5, F + alta * 0.5, ALTO_R.z - gz)], [Vector3(gx1 - gx0, alta, 0.05), Vector3((gx0 + gx1) * 0.5, F + alta * 0.5, ALTO_R.z + gz)],
			[Vector3(0.05, alta, gz * 2.0), Vector3(gx1, F + alta * 0.5, ALTO_R.z)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = f[0]
		cs.shape = bs
		cs.position = f[1]
		corpo.add_child(cs)
	# la cassetta, sui rulli
	cassetta = Node3D.new()
	cassetta.name = "Cassetta"
	add_child(cassetta)
	var legno := Superfici.materiale("legno_panca", DepositoPremi.ZONA)
	_box("Fondo", Vector3(0.34, 0.02, 0.30), Vector3(0, 0.01, 0), legno, null, cassetta)
	for s in [-1.0, 1.0]:
		_box("Lato", Vector3(0.34, 0.09, 0.015), Vector3(0, 0.065, s * 0.1425), legno, null, cassetta)
		_box("Testa", Vector3(0.015, 0.09, 0.27), Vector3(s * 0.1625, 0.065, 0), legno, null, cassetta)
	# il fermo sotto la cassetta, e la paletta a strisce che lo alza: un braccio nel muro sopra la gabbia
	_fermo = _box("Fermo", Vector3(0.02, 0.13, LARGA - 0.04), Vector3.ZERO, rosso)
	paletta = WaterHitbox.new()
	paletta.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	paletta.name = "Paletta"
	paletta.classe = WaterHitbox.Classe.TOCCO
	add_child(paletta)
	paletta.position = Vector3(MURO + 0.22, F + alta + 0.42, ALTO_R.z)
	var fp := CollisionShape3D.new()
	var bp := BoxShape3D.new()
	bp.size = Vector3(0.16, 0.46, 0.46)
	fp.shape = bp
	paletta.add_child(fp)
	var strisce := StandardMaterial3D.new()
	strisce.resource_name = "strisce_paletta"
	strisce.albedo_texture = _strisce()
	strisce.roughness = 0.5
	strisce.emission_enabled = true
	strisce.emission_texture = strisce.albedo_texture
	strisce.emission_energy_multiplier = 0.10
	var pm := MeshInstance3D.new()
	pm.name = "Piatto"
	var pb := BoxMesh.new()
	pb.size = Vector3(0.02, 0.40, 0.40)
	pm.mesh = pb
	pm.material_override = strisce
	paletta.add_child(pm)
	_box("Braccio", Vector3(0.215, 0.03, 0.03), Vector3(-0.1125, 0, 0), ferro, null, paletta)
	paletta.riuscito.connect(apri)
	_metti()


func _strisce() -> ImageTexture:
	var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			im.set_pixel(x, y, Color(0.86, 0.66, 0.10) if posmod(x + y, 22) < 11 else Color(0.06, 0.055, 0.05))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Dov'è la tessera adesso: sul fondo della cassetta.
func porta(presa: Node3D) -> void:
	if presa.get_parent():
		presa.get_parent().remove_child(presa)
	cassetta.add_child(presa)
	presa.position = Vector3(0, 0.024, 0)


func _metti() -> void:
	var via := BASSO_R - ALTO_R
	var su := Vector3(-via.y, via.x, 0).normalized()
	if su.y < 0.0:
		su = -su
	var u := lerpf(0.10, 0.93, _k)
	cassetta.position = ALTO_R + via * u + su * 0.021
	cassetta.rotation.z = atan2(via.y, via.x)
	_fermo.position = ALTO_R + via * 0.165 + su * (0.045 + 0.30 * float(aperta))
	_fermo.rotation.z = cassetta.rotation.z


func apri() -> void:
	if aperta:
		return
	aperta = true
	_parte = true
	paletta.attivo = false
	Audio.suona(&"disco_lamiera_colpo", paletta.global_position, 0.0)


func _process(delta: float) -> void:
	if _parte:
		_k = minf(1.0, _k + delta / DISCESA * lerpf(0.6, 1.4, _k))
		_metti()
		_voce -= delta
		if _voce <= 0.0:
			_voce = 0.11
			Audio.suona(&"impatto_lamiera", cassetta.global_position, -7.0, 1.3)
		if _k >= 1.0:
			_parte = false
			Audio.suona(&"cancello_fine", cassetta.global_position, 2.0)
			scesa.emit()
	if _spenta > 0.0:
		# la ghirlanda muore piano, con qualche ripensamento
		_spenta = maxf(0.0, _spenta - delta / 3.2)
		var tremola := 0.55 + 0.45 * signf(sin(_spenta * 71.0) + 0.7)
		_forza(_spenta * tremola)


func e_scesa() -> bool:
	return aperta and _k >= 1.0


func spegni() -> void:
	if _spenta <= 0.0 and ghirlanda and not _al_buio:
		_al_buio = true
		_spenta = 1.0


var _al_buio := false
var _piene := {}               # nome della luce -> quanto è forte accesa


func _forza(k: float) -> void:
	for nome in [&"a", &"b"]:
		ghirlanda.fisso(nome, k * SalaPremi.LUCINA)
	var s := get_parent()
	for nome in ["LuceCovo", "LuceBuco", "LamaDalBuco", "LuceCassa"]:
		var l := s.get_node_or_null(NodePath(nome)) as Light3D
		if l:
			if not _piene.has(nome):
				_piene[nome] = l.light_energy
			l.light_energy = _piene[nome] * k


func _ghirlanda() -> void:
	ghirlanda = FiloLampadine.new()
	ghirlanda.name = "Ghirlanda"
	add_child(ghirlanda)
	var y := F + 2.75
	ghirlanda.aggiungi_filo(&"a", [[Vector3(MURO + 0.05, y, 24.3), 0.0], [Vector3(MURO + 0.05, y + 0.1, 27.2), 2.9], [Vector3(MURO + 0.05, y, 30.0), 5.7]], 0.12, 0.5)
	ghirlanda.aggiungi_filo(&"b", [[Vector3(MURO + 0.05, y, 24.3), 0.0], [Vector3(-36.96, y + 0.15, 27.6), 7.06]], 0.45, 0.5)
	ghirlanda.chiudi()
	for nome in [&"a", &"b"]:
		ghirlanda.fisso(nome, SalaPremi.LUCINA)
	# gli occhielli nei muri
	var o := BoxMesh.new()
	o.size = Vector3(0.06, 0.012, 0.012)
	var posti: Array[Transform3D] = []
	for q in [Vector3(MURO + 0.028, y, 24.3), Vector3(MURO + 0.028, y + 0.1, 27.2), Vector3(MURO + 0.028, y, 30.0), Vector3(-36.97, y + 0.15, 27.6)]:
		posti.append(Transform3D(Basis.IDENTITY, q))
	_multi("Occhielli", o, posti, Superfici.nudo("metallo_grezzo"))


## Per terra: le otto prove, i pastelli, due coperte arrotolate a fare un nido.
func _per_terra() -> void:
	var m := StandardMaterial3D.new()
	m.resource_name = "prove_covo"
	m.albedo_texture = load(D + "prove_covo.png")
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posti := [[-41.6, 27.0, 12.0], [-41.2, 27.45, -20.0], [-40.7, 26.9, 41.0], [-41.75, 27.75, 74.0], [-40.55, 27.55, -8.0], [-41.15, 28.15, 25.0], [-40.1, 27.1, -35.0], [-41.55, 26.35, -14.0]]
	for i in posti.size():
		var p: Array = posti[i]
		var b := Basis(Vector3.UP, deg_to_rad(p[2]) + PI * 0.5)
		var u := Rect2((i % 4) / 4.0, (i / 4) / 2.0, 0.25, 0.5).grow(-0.003)
		var q := [Vector3(-0.15, 0, -0.15), Vector3(0.15, 0, -0.15), Vector3(0.15, 0, 0.15), Vector3(-0.15, 0, 0.15)]
		var uv := [u.position, Vector2(u.end.x, u.position.y), u.end, Vector2(u.position.x, u.end.y)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[k])
			st.add_vertex(Vector3(p[0], F + 0.001 + 0.0003 * i, p[1]) + b * (q[k] as Vector3))
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Prove"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var past := (load("res://assets/storia_disegni/pastello.glb") as PackedScene)
	var cera := StandardMaterial3D.new()
	cera.albedo_color = Color(0.92, 0.38, 0.07)
	cera.roughness = 0.6
	var n := past.instantiate() as Node3D
	n.name = "PastelloArancione"
	n.position = Vector3(-40.9, F + 0.003, 27.2)
	n.rotation_degrees.y = 34.0
	add_child(n)
	for x: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		x.set_surface_override_material(0, cera)
	var lana := StandardMaterial3D.new()
	lana.resource_name = "lana_covo"
	lana.albedo_color = Color(0.34, 0.13, 0.12)
	lana.roughness = 0.95
	lana.metallic_specular = 0.15
	lana.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cop := (load("res://assets/models/dorme/coperta.glb") as PackedScene)
	for q in [[Vector3(-42.35, F, 28.9), 20.0], [Vector3(-42.1, F, 29.55), 205.0]]:
		var c := cop.instantiate() as Node3D
		c.name = "Coperta"
		add_child(c, true)
		c.rotation_degrees.y = q[1]
		c.position = q[0] - Vector3.UP * 0.012
		c.scale.y = 0.86      # (fradicie, si sono schiacciate)
		for x: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			x.material_override = lana


## Il foglio del bambino col cubo, accanto alla porta nord: lei si copre l'occhio, corri; lei guarda, stai dietro una cassa.
func _foglio() -> void:
	var m := StandardMaterial3D.new()
	m.resource_name = "conta_disegno"
	m.albedo_texture = load(D + "conta_disegno.png")
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.10
	var q := QuadMesh.new()
	q.size = Vector2(0.56, 0.28)
	var mi := MeshInstance3D.new()
	mi.name = "FoglioConta"
	mi.mesh = q
	mi.material_override = m
	mi.position = Vector3(-36.952, F + 1.42, 22.75)
	mi.rotation_degrees.y = -90.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Otto scatole da regalo su uno scaffale basso, una per bambino, col suo contrassegno (racconto). Cinque aperte e vuote; due mai
## aperte, col nastro intatto; l'ultima non c'è: resta il suo quadrato pulito nella polvere, e la balena sul bordo.
func _scatole() -> void:
	const LATO := 0.17
	const PASSO := 0.27
	var x0 := -41.6
	var y := F + 0.52
	var z := DepositoPremi.Z1 - 0.16
	var legno := DepositoPremi.pelle("legno_panca")
	var corpo := StaticBody3D.new()
	corpo.name = "ScaffaleScatole"
	add_child(corpo)
	var largo := PASSO * 8.0
	_box("RipianoScatole", Vector3(largo, 0.03, 0.32), Vector3(x0 + largo * 0.5, y - 0.015, z), legno, corpo)
	for q in [0.02, largo * 0.5, largo - 0.02]:
		_box("FiancoScatole", Vector3(0.03, 0.49, 0.30), Vector3(x0 + q, F + 0.245, z), legno, corpo)
	var polvere := StandardMaterial3D.new()
	polvere.resource_name = "polvere_scaffale"
	polvere.albedo_color = Color(0.42, 0.38, 0.32)
	polvere.roughness = 1.0
	var carta := [Color(0.62, 0.20, 0.16), Color(0.16, 0.36, 0.46), Color(0.58, 0.46, 0.16), Color(0.28, 0.42, 0.24)]
	var ids: Array[StringName] = [&"margherita", &"berretto", &"squalo", &"aquilone", &"ape", &"treccia", &"fiocco", &"balena"]
	for i in 8:
		var c := Vector3(x0 + PASSO * (i + 0.5), y, z)
		var segno := Contrassegni.segno(ids[i], 0.06)
		if i == 7:
			# il velo di polvere tutt'attorno al posto vuoto
			for d in [[Vector3(PASSO - 0.02, 0.002, 0.05), Vector3(0, 0.001, -0.125)], [Vector3(PASSO - 0.02, 0.002, 0.05), Vector3(0, 0.001, 0.125)], [Vector3(0.04, 0.002, 0.2), Vector3(-0.105, 0.001, 0)], [Vector3(0.04, 0.002, 0.2), Vector3(0.105, 0.001, 0)]]:
				_box("Polvere", d[0], c + d[1], polvere)
			add_child(segno)
			segno.scale = Vector3.ONE * 0.45
			segno.position = Vector3(c.x, y - 0.015, z - 0.1612)
			segno.rotation_degrees.y = 180.0
			continue
		var m := StandardMaterial3D.new()
		m.resource_name = "carta_regalo_%d" % (i % 4)
		m.albedo_color = (carta[i % 4] as Color).lerp(Color(0.42, 0.38, 0.32), 0.35 if i >= 5 else 0.15)
		m.roughness = 0.8
		var s := Node3D.new()
		s.name = "Scatola_%s" % ids[i]
		s.position = c
		s.rotation.y = deg_to_rad([4, -6, 3, 8, -3, 0, 0][i])
		add_child(s)
		if i < 5:
			# aperta: fondo, quattro lati, il coperchio appoggiato di sbieco dietro
			_box("Fondo", Vector3(LATO, 0.006, LATO), Vector3(0, 0.003, 0), m, null, s)
			for k in 4:
				var g := Basis(Vector3.UP, PI * 0.5 * k)
				var w := _box("Lato%d" % k, Vector3(LATO if k % 2 == 0 else LATO - 0.012, 0.13, 0.006), g * Vector3(0, 0.068, LATO * 0.5 - 0.003), m, null, s)
				w.rotation.y = PI * 0.5 * k
			_box("Coperchio", Vector3(LATO + 0.008, 0.02, LATO + 0.008), Vector3(0.012, 0.140, 0.035), m, null, s, Vector3(0, 0.35, 0))
		else:
			var nastro := StandardMaterial3D.new()
			nastro.resource_name = "nastro_regalo"
			nastro.albedo_color = Color(0.62, 0.56, 0.44)
			nastro.roughness = 0.6
			_box("Chiusa", Vector3(LATO, 0.15, LATO), Vector3(0, 0.075, 0), m, null, s)
			for k in 2:
				_box("Nastro%d" % k, Vector3(0.022, 0.154, LATO + 0.004) if k == 0 else Vector3(LATO + 0.004, 0.154, 0.022), Vector3(0, 0.077, 0), nastro, null, s)
			_box("Fiocco", Vector3(0.07, 0.018, 0.035), Vector3(0, 0.163, 0), nastro, null, s, Vector3(0, 0.6, 0))
			_box("PolvereSopra", Vector3(LATO - 0.03, 0.0015, 0.05), Vector3(0, 0.1507, 0.045), polvere, null, s)
		s.add_child(segno)
		segno.position = Vector3(0.045 if i >= 5 else 0.0, 0.07, -LATO * 0.5 - 0.0015)
		segno.rotation_degrees.y = 180.0


func save_state() -> Dictionary:
	return {"aperta": aperta}


func load_state(s: Dictionary) -> void:
	aperta = bool(s.get("aperta", false))
	_parte = false
	_k = 1.0 if aperta else 0.0
	paletta.attivo = not aperta
	_metti()
	if aperta:
		scesa.emit()
