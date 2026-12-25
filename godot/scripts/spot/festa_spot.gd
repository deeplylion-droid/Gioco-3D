extends Node3D
## I semi dello spot (docs/visione/reparti/apertura.md, 3.5): solo le figure, senza la sala. tools/spot/semi_spot.py le disegna su
## sfondo trasparente con la camera e il sole dello spot (regia_semi.gd) e le monta sopra le riprese approvate.
## - 41, il bagnino: un uomo in un costume da squalo coi calzoncini rossi preme tre volte sul petto di un pupazzo.
## - 5, la festa: sei cappellini di spalle davanti a Jilly, e in mezzo una sedia da adulto, vuota.
## - 71, quattro fotogrammi nel guasto: sono tutti voltati verso di te.
## Con [member settima] la sedia è occupata (sezione 4).

const SQUALO := "res://assets/models/mascotte/mostro_squalo_A_rig.glb"
const POSTI := 7
const SEDIA := 4
## La fila è alta 80 cm da terra (il pavimento non si vede mai): se no la camera dello spot, a 2,8 m, taglia le teste.
const FILA_Z := 14.4
const ALZATA := 0.80
const PASSO := 0.56
## I colori della festa, da nuovi: il cubo è il cubo e l'agnello è l'agnello, gli altri quattro hanno la tuta del loro colore.
const TUTE := [Color.WHITE, Color.WHITE, Color(0.86, 0.14, 0.10), Color(0.16, 0.62, 0.24), Color(0.50, 0.26, 0.72), Color(0.14, 0.34, 0.82)]
const CONI := [Color(1.0, 0.82, 0.15), Color(1.0, 0.42, 0.70), Color(0.20, 0.78, 0.86), Color(1.0, 0.55, 0.14), Color(0.55, 0.88, 0.30), Color(0.98, 0.90, 0.86), Color(0.92, 0.22, 0.24)]
const BAGNINO_DA := 2.62
const BAGNINO_POSTO := Vector3(8.7, 0.0, 2.2)

var settima := false
var _bimbi: Array[Node3D] = []
var _squalo: Node3D
var _anim: AnimationPlayer
var _pupazzo: CorpoOmbra
var _ombra: MeshInstance3D
var _settimo: Node3D


func _ready() -> void:
	var k := 0
	for i in POSTI:
		var x := (i - (POSTI - 1) * 0.5) * PASSO
		if i == SEDIA:
			_sedia(Vector3(x, ALZATA, FILA_Z))
			continue
		_bimbo(k, Vector3(x, ALZATA, FILA_Z + 0.10 * sin(i * 2.3)))
		k += 1
	_bagnino()


func _bimbo(k: int, dove: Vector3) -> void:
	var agnello := k == 1
	var b := (load("res://assets/models/bambini/bambino_%s_calmo.glb" % ("agnello" if agnello else "cubo")) as PackedScene).instantiate() as Node3D
	add_child(b)
	b.global_position = dove
	b.rotation.y = PI
	b.scale = Vector3.ONE * [1.0, 0.96, 1.05, 0.93, 1.02, 0.90][k]
	if k > 1:
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s) as BaseMaterial3D
				if m:
					m = m.duplicate() as BaseMaterial3D
					m.albedo_texture = null
					m.albedo_color = TUTE[k]
					m.roughness = 0.7
					mi.set_surface_override_material(s, m)
	var ap := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clip := &"batte_le_zampe" if agnello else &"fermo_vivo"
	if ap and ap.has_animation(clip):
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip)
		ap.seek(0.37 * k, true)
	var sk := b.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var a := BoneAttachment3D.new()
	a.bone_name = "head_end" if sk.find_bone("head_end") >= 0 else "Head"
	sk.add_child(a)
	var c := _cono(CONI[k])
	a.add_child(c)
	c.set_meta(&"sopra", a)
	_bimbi.append(b)
	_raddrizza.call_deferred(b, c)


## Il cappellino sta dritto in cima alla testa, qualunque asse abbia l'osso.
func _raddrizza(b: Node3D, c: Node3D) -> void:
	await get_tree().process_frame
	var a := c.get_parent() as Node3D
	c.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.10 * sin(b.global_position.x * 9.0))), a.global_position + Vector3(0.0, 0.055, 0.0))


func _cono(colore: Color) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.004
	cm.bottom_radius = 0.085
	cm.height = 0.23
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = 0.5
	mi.material_override = m
	n.add_child(mi)
	for h in 2:       # due strisce bianche e il pompon
		var st := MeshInstance3D.new()
		var t := CylinderMesh.new()
		t.top_radius = [0.060, 0.034][h] + 0.001
		t.bottom_radius = t.top_radius + 0.010
		t.height = 0.028
		st.mesh = t
		st.position.y = [-0.045, 0.028][h]
		var mb := StandardMaterial3D.new()
		mb.albedo_color = Color(0.97, 0.96, 0.92)
		st.material_override = mb
		n.add_child(st)
	var p := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.024
	s.height = 0.048
	p.mesh = s
	p.position.y = 0.12
	p.material_override = m
	n.add_child(p)
	return n


func _sedia(dove: Vector3) -> void:
	var g := (load("res://assets/infermeria/sedia_A.glb") as PackedScene).instantiate() as Node3D
	add_child(g)
	var alto := 0.01
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		alto = maxf(alto, (mi.transform * mi.get_aabb()).end.y)
	g.scale = Vector3.ONE * (0.98 / alto)
	g.global_position = dove
	g.rotation.y = PI
	g.name = "SettimaSedia"
	if not settima:
		return
	# qualcuno l'ha riempita: giubbotto arancione, zaino, un cappellino troppo piccolo. Dentro il cappuccio non c'è niente.
	var o := CorpoOmbra.new()
	o.solo_ombra = false
	add_child(o)
	o.global_position = dove
	o.posa(&"seduto")
	_settimo = o
	var c := _cono(CONI[6])
	add_child(c)
	c.global_position = dove + Vector3(0.02, 1.29, 0.05)
	c.rotation.z = 0.16
	c.name = "CappellinoTroppoPiccolo"


func _bagnino() -> void:
	_squalo = (load(SQUALO) as PackedScene).instantiate() as Node3D
	add_child(_squalo)
	_squalo.global_position = BAGNINO_POSTO
	_anim = _squalo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_anim.play(&"risveglio" if _anim.has_animation(&"risveglio") else _anim.get_animation_list()[0])
	_squalo.visible = false
	# il costume da nuovo: colori pieni, e un'ombra morbida per terra (la sala qui non c'è)
	for mi: MeshInstance3D in _squalo.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var c := mi.get_active_material(i) as BaseMaterial3D
			if c:
				c = c.duplicate() as BaseMaterial3D
				if c.albedo_texture and c.albedo_texture.resource_path.contains("squalo_colore"):
					var pulito := Image.load_from_file(ProjectSettings.globalize_path("res://") + "../assets_src/spot/semi/costume_pulito.jpg")
					pulito.generate_mipmaps()
					c.albedo_texture = ImageTexture.create_from_image(pulito)
				c.emission_enabled = true
				c.emission = Color(0.62, 0.62, 0.62)
				c.emission_texture = c.albedo_texture
				c.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				mi.set_surface_override_material(i, c)
	_ombra = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2.3, 3.6)
	_ombra.mesh = q
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0, 0, 0, 0.72))
	g.gradient.set_color(1, Color(0, 0, 0, 0.0))
	var mo := StandardMaterial3D.new()
	mo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mo.albedo_texture = g
	_ombra.material_override = mo
	add_child(_ombra)
	_ombra.global_position = BAGNINO_POSTO + Vector3(0.1, 0.01, 0.8)
	_ombra.visible = false
	# il pupazzo per le prove di soccorso: un manichino color crema
	_pupazzo = CorpoOmbra.new()
	_pupazzo.solo_ombra = false
	add_child(_pupazzo)
	_pupazzo.posa(&"fermo")
	_pupazzo.global_transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), BAGNINO_POSTO + Vector3(0.0, 0.13, 0.35))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.80, 0.62)
	m.roughness = 0.35
	for mi: MeshInstance3D in _pupazzo.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
	_pupazzo.visible = false


## La chiama la regia a ogni fotogramma: [param t] nell'inquadratura [param n].
func a_tempo(t: float, n: int) -> void:
	var soccorso := n == 41
	_squalo.visible = soccorso
	_pupazzo.visible = soccorso
	_ombra.visible = soccorso
	if soccorso and _anim:
		_anim.seek(BAGNINO_DA + t, true)
	if _settimo and n == 71:
		_settimo.rotation.y = PI       # anche lui
	for i in _bimbi.size():
		_bimbi[i].visible = n in [5, 71]
		if n == 71:
			_bimbi[i].rotation.y = 0.10 * sin(i * 2.0)
	for nome in ["SettimaSedia", "CappellinoTroppoPiccolo"]:
		var x := get_node_or_null(nome) as Node3D
		if x:
			x.visible = n in [5, 71]
	if _settimo:
		_settimo.visible = n in [5, 71]
