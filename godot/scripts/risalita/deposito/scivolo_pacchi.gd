class_name ScivoloPacchi
extends Node3D
## Lo scivolo dei pacchi: dalla bocca nel muro ovest del magazzino giù nel deposito, al buio. Si scende su un binario
## (BinarioTubo, come i tubi lunghi della torre): niente fisica contro la lamiera, non ci si incastra e non si torna su.
## Finché la tessera non è stata rubata le due ante della bocca sono chiuse.

signal partito
signal arrivato

## La bocca: il suo centro lungo il muro (z), la larghezza e l'altezza nel muro; il lato della canna.
const Z := 28.8
const LARGA := 1.3
const ALTA := 2.05
const LATO := 1.5
## Il buco nel solaio fra magazzino e deposito (x0, z0, x1, z1).
const VANO := [-22.5, 28.0, -18.6, 29.6]
## L'asse della canna (x, y): in piano, giù a 48 gradi, di nuovo in piano.
const ASSE := [Vector2(-17.95, 0.80), Vector2(-18.9, 0.78), Vector2(-23.0, -3.80), Vector2(-24.75, -3.82)]

var aperto := false: set = apri
var _ante: Array[Node3D] = []
var _corpi: Array[CollisionShape3D] = []
var _gira := 0.0
var _vel := 0.0
var _binario: BinarioTubo


func _ready() -> void:
	var linea := _linea()
	_canna(linea)
	_bocca()
	var a := Area3D.new()
	a.name = "Entrata"
	a.collision_layer = 0
	a.collision_mask = Layers.PLAYER
	a.position = Vector3(-18.85, 0.95, Z)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.5, 1.8, 1.4)
	f.shape = b
	a.add_child(f)
	add_child(a)
	a.body_entered.connect(_entra)


static func _linea() -> PackedVector3Array:
	var c := Curve3D.new()
	c.bake_interval = 0.05
	for i in ASSE.size():
		var p := Vector3(ASSE[i].x, ASSE[i].y, Z)
		# (i due gomiti sono raccordati in piano: la canna non scende mai sotto il pavimento)
		var v := Vector3(-0.8, 0, 0) if i > 0 and i < ASSE.size() - 1 else Vector3.ZERO
		c.add_point(p, -v, v)
	return BinarioTubo.ricampiona(c.get_baked_points())


## La canna di lamiera: quattro facce per ogni mezzo metro, viste da dentro.
func _canna(l: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := LATO * 0.5
	var giri := []
	# dal vestibolo alla lamiera della bocca di sotto, tagliata a filo
	l = l.duplicate()
	for bordo: float in [-18.64, -24.19]:
		for i in range(1, l.size()):
			if l[i].x < bordo and l[i - 1].x > bordo:
				l.insert(i, l[i - 1].lerp(l[i], (bordo - l[i - 1].x) / (l[i].x - l[i - 1].x)))
				break
	for i in l.size():
		if l[i].x > -18.635 or l[i].x < -24.195:
			continue
		var t := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var su := Vector3.BACK.cross(t).normalized()
		if su.y < 0.0:
			su = -su
		giri.append([l[i] - su * r + Vector3.FORWARD * r, l[i] - su * r + Vector3.BACK * r, l[i] + su * r + Vector3.BACK * r, l[i] + su * r + Vector3.FORWARD * r, l[i]])
	var u := 0.0
	for i in giri.size() - 1:
		var a: Array = giri[i]
		var b: Array = giri[i + 1]
		var lungo: float = (a[4] as Vector3).distance_to(b[4])
		for k in 4:
			var q := [a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]]
			var n := ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).normalized()
			if n.dot((a[4] as Vector3) - q[0]) < 0.0:
				n = -n
			var uv := [Vector2(u, k), Vector2(u, k + 1), Vector2(u + lungo / LATO, k + 1), Vector2(u + lungo / LATO, k)]
			var verso: bool = ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).dot(n) > 0.0
			for w in ([0, 2, 1, 0, 3, 2] if verso else [0, 1, 2, 0, 2, 3]):
				st.set_normal(n)
				st.set_uv(uv[w])
				st.add_vertex(q[w])
		u += lungo / LATO
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Canna"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.resource_name = "lamiera_scivolo"
	m.albedo_color = Color(0.40, 0.41, 0.40)
	m.metallic = 0.7
	m.roughness = 0.38
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


## La bocca nel muro del magazzino: il telaio, il primo tratto alto quanto la bocca e le due ante di gomma e lamiera.
func _bocca() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Bocca"
	add_child(corpo)
	var r := LARGA * 0.5
	var g := Superfici.materiale("vernice_gialla", "deposito")
	var f := Superfici.materiale("metallo_grezzo", "deposito")
	# lo spessore del muro e il vestibolo (x -18,0..-18,6): pavimento, fianchi e cielo
	for d in [[Vector3(-18.64, -0.06, Z - r), Vector3(-17.98, 0.02, Z + r), f], [Vector3(-18.6, ALTA, Z - r), Vector3(-17.98, ALTA + 0.06, Z + r), f],
			[Vector3(-18.6, -0.06, Z - r - 0.06), Vector3(-17.98, ALTA + 0.06, Z - r), f], [Vector3(-18.6, -0.06, Z + r), Vector3(-17.98, ALTA + 0.06, Z + r + 0.06), f]]:
		_box(corpo, d[0], d[1], d[2], true)
	# la cornice gialla sul muro
	for d in [[Vector3(-17.98, 0.01, Z - r - 0.14), Vector3(-17.94, ALTA + 0.14, Z - r)], [Vector3(-17.98, 0.01, Z + r), Vector3(-17.94, ALTA + 0.14, Z + r + 0.14)],
			[Vector3(-17.98, ALTA, Z - r), Vector3(-17.94, ALTA + 0.14, Z + r)]]:
		_box(corpo, d[0], d[1], g, false)
	# la lamiera che chiude fra il vestibolo e la canna, più bassa
	_box(corpo, Vector3(-18.66, 1.50, Z - 0.8), Vector3(-18.60, ALTA + 0.06, Z + 0.8), f, false)
	var gomma := Superfici.materiale("gomma_nera", "deposito")
	for s in [-1.0, 1.0]:
		var c := Node3D.new()
		c.name = "Anta%s" % ("N" if s < 0.0 else "S")
		c.position = Vector3(-18.10, 0.04, Z + s * r)
		add_child(c)
		var ab := AnimatableBody3D.new()
		ab.sync_to_physics = false
		c.add_child(ab)
		var mezza := r - 0.01
		_box(ab, Vector3(-0.02, 0.0, -mezza if s > 0.0 else 0.0), Vector3(0.02, ALTA - 0.06, 0.0 if s > 0.0 else mezza), gomma, true)
		_box(ab, Vector3(0.02, 0.75, -mezza + 0.08 if s > 0.0 else 0.08), Vector3(0.026, 1.15, -0.08 if s > 0.0 else mezza - 0.08), f, false)
		_ante.append(c)
		_corpi.append(ab.find_children("*", "CollisionShape3D", false, false)[0])


func _box(corpo: Node3D, lo: Vector3, hi: Vector3, m: Material, urto: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Superfici.scatola(hi - lo)
	mi.material_override = m
	mi.position = (lo + hi) * 0.5
	mi.name = "Pezzo_%d" % corpo.get_child_count()
	corpo.add_child(mi)
	if urto:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = hi - lo
		f.shape = b
		f.position = mi.position
		corpo.add_child(f)


## Aperta: le ante si spingono e non fermano più nessuno.
func apri(si: bool) -> void:
	aperto = si
	for c in _corpi:
		c.set_deferred(&"disabled", si)


## Qualcosa è passato fra le ante (l'agnellino, tu): sbattono verso dentro e tornano.
func sbatti(forza := 7.0) -> void:
	_vel = forza


func _process(delta: float) -> void:
	if absf(_gira) < 0.001 and absf(_vel) < 0.001:
		return
	_vel += (-26.0 * _gira - 2.4 * _vel) * delta
	_gira = clampf(_gira + _vel * delta, -0.25, 1.45)
	for i in 2:
		_ante[i].rotation.y = _gira * (1.0 if i == 0 else -1.0) * -1.0


func _entra(b: Node3D) -> void:
	var p := b as Player
	if p == null or not aperto or p.binario != null or GameState.is_dying:
		return
	sbatti(8.0)
	_binario = BinarioTubo.new()
	_binario.aggiungi(_linea())
	# (lamiera asciutta, piena di polvere: tre secondi al buio, non una corsa)
	_binario.tratti = [{"s0": 0.0, "s1": _binario.lunghezza, "attrito": 3.4, "corrente": 1.2}] as Array[Dictionary]
	_binario.v_uscita = 2.0
	_binario.bagnato = false
	_binario.parti(_binario.s_vicino(p.global_position + Vector3.UP * BinarioTubo.RAGGIO), maxf(2.0, p.velocity.length()))
	_binario.finito.connect(func() -> void: arrivato.emit(), CONNECT_ONE_SHOT)
	p.sali_sul_binario(_binario)
	Audio.suona(&"impatto_lamiera", p.global_position, -4.0)
	partito.emit()
