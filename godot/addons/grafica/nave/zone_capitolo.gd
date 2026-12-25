class_name ZoneCapitolo
extends Node3D
## La nave nelle zone che si costruiscono mentre si gioca: tempesta, aria, pioggia e muri che piangono di ognuna, e quello che
## pende dove la squadra della zona non l'ha già appeso. Sta nella sala (innesti/sala/20_atmosfera_zone.tscn): coordinate del mondo.
## Una zona che ha già la sua ZonaNave dentro (camerini, teatro) è più piccola, e vince lei.
## Indietro: godot -- --senza-innesti=20_atmosfera_zone

## [nome, volume nel mondo, tempesta, aria, pioggia, muri che piangono, fredda]
const ZONE := [
	[&"rapide", AABB(Vector3(9.4, -12.5, 41.0), Vector3(46.0, 17.0, 46.0)), 0.45, 0.6, 0.0, 0.35, false],
	[&"vasca_show", AABB(Vector3(-64.4, -7.0, -27.0), Vector3(28.8, 19.0, 48.6)), 0.4, 0.6, 0.0, 0.0, false],
	[&"deposito", AABB(Vector3(-43.6, -9.6, 20.2), Vector3(25.4, 9.6, 10.4)), 0.4, 0.85, 0.0, 0.0, false],
	[&"torre", AABB(Vector3(20.0, -21.0, -26.5), Vector3(20.5, 36.0, 23.0)), 0.8, 0.5, 0.6, 0.5, true],
	[&"condotte", AABB(Vector3(36.0, -33.5, -43.0), Vector3(48.0, 22.0, 52.0)), 0.85, 0.5, 0.0, 0.6, true],
]
## La stazione, nello spazio del tunnel (il tunnel intero si misura quando c'è).
const STAZIONE := AABB(Vector3(-8.4, -30.5, 53.5), Vector3(8.6, 6.5, 14.0))
const GIRO := 1.0
## Il deposito dei premi è l'unico posto asciutto e caldo del capitolo: polvere d'oro, aria ferma, niente pioggia.
const ORO := Color(1.0, 0.74, 0.36)

var _t := 0.0
var _fatti := {}
var _piangono: Array[WeakRef] = []
var _deposito: ZonaNave
static var _velo: ShaderMaterial


func _ready() -> void:
	for z: Array in ZONE:
		var b: AABB = z[1]
		var n := ZonaNave.crea(z[0], b.get_center(), b.size, z[2], z[3], z[4], z[5])
		n.fredda = z[6]
		if z[0] == &"deposito":
			n.tinta = ORO
			n.aria_ferma = true
			_deposito = n
		add_child(n)


## Una volta al secondo guarda se è nata una zona, e la veste una volta sola.
func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = GIRO
	_velo_dove_serve()
	var sala := get_parent()
	if sala == null:
		return
	var rapide := sala.get_node_or_null(^"60_rapide_innesto")   # (il nome lo dà Innesti: quello del file)
	if rapide == null:
		rapide = sala.get_node_or_null(^"Rapide")
	if rapide and AttesaZone.e_pronta(&"rapide"):
		_una_volta(&"rapide", rapide.get(&"rapide") as Node3D, _vesti_rapide)
	var torre: Variant = sala.get(&"sala_torre")
	if torre is Node3D and is_instance_valid(torre):
		_una_volta(&"torre", (torre as Node3D).get_node_or_null(^"TorreStruttura/torre_A") as Node3D, _vesti_torre)
		_una_volta(&"condotte", (torre as Node3D).get_node_or_null(^"SalaInseguimento/InseguimentoStruttura/ins_A_struttura") as Node3D, _piangi)
	var ris := sala.get_node_or_null(^"Risalita")
	var dep: Variant = ris.get(&"deposito") if ris else null
	if dep is Node and is_instance_valid(dep):
		_una_volta(&"deposito", (dep as Node).get(&"stanza") as Node3D, _vesti_deposito)
	var show: Variant = ris.get(&"vasca_show") if ris else null
	if show is Node and is_instance_valid(show) and AttesaZone.e_pronta(&"vasca_show"):
		var vasca: Variant = (show as Node).get(&"vasca")
		if vasca is Node and is_instance_valid(vasca):
			_una_volta(&"vasca_show", (vasca as Node).get(&"arredo") as Node3D, _vesti_show)
	if AttesaZone.e_pronta(&"tunnel"):
		_una_volta(&"tunnel", sala.get(&"sala_sottomarino") as Node3D, _vesti_tunnel)


## [param cosa] sulla zona [param n], una volta per ogni volta che nasce.
func _una_volta(nome: StringName, n: Node3D, cosa: Callable) -> void:
	if n == null or not is_instance_valid(n) or not n.is_inside_tree() or _fatti.get(nome, 0) == n.get_instance_id():
		return
	_fatti[nome] = n.get_instance_id()
	cosa.call(n)


## Le lucine in fila oscillano attorno alla linea dei loro due attacchi; le liane pendono dal loro.
func _vesti_rapide(n: Node3D) -> void:
	var guscio := n.get_node_or_null(^"Guscio")
	if guscio == null:
		return
	for c in guscio.get_children():
		if c is MeshInstance3D and String(c.name).begins_with("Lucine_corda"):
			_corda(c)
		elif c is Node3D and String(c.name).begins_with("liane"):
			Nave.appendi(c, (c as Node3D).global_position, 2.5, 7.0)


## I teli del palco pendono dalle loro aste. Le quinte vanno di lato col rollio, un grado: l'orlo si sposta di dodici centimetri e
## non tocca il palco. La mantovana è larga 18 m e va solo avanti e indietro. Le campane no, sono un enigma.
func _vesti_show(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", false, false):
		var b := m.global_transform.basis.orthonormalized()
		if String(m.name).begins_with("Quinta"):
			Nave.appendi(m, m.global_position + b.y * 3.425, 6.85, 1.0).asse = b.z
		elif m.name == &"Mantovana":
			Nave.appendi(m, m.global_position + b.y * 0.65, 1.3, 4.0).asse = b.x


## Le due lampade di smalto pendono con la nave, come tutto il resto (la storta aveva un seno suo), e quella storta ha il suo cono.
## Quando rubano la tessera l'oro si spegne, e si sente di nuovo piovere.
func _vesti_deposito(n: Node3D) -> void:
	n.set(&"lampada", null)
	for nome: String in ["LampadaStorta", "LampadaNord"]:
		var l := n.get_node_or_null(NodePath(nome)) as Node3D
		if l:
			Nave.appendi(l, l.global_position, 0.9, 11.0)
			var luce := l.get_node_or_null(^"Luce") as Light3D
			if luce and nome == "LampadaStorta":
				Fascio.metti(luce, 3.2, 1.7, 0.08)
	for t in n.get_parent().find_children("*", "TesseraRubata", true, false):
		if not t.is_connected(&"rubata", _spegni_l_oro):
			t.connect(&"rubata", _spegni_l_oro)


func _spegni_l_oro() -> void:
	if is_instance_valid(_deposito):
		_deposito.cambia_aria(1.0, Color(0.62, 0.68, 0.75), false)


## I muri della torre e delle condotte hanno i materiali del modello, che del velo non sanno niente: gli si stende sopra.
func _vesti_torre(muri: Node3D) -> void:
	_piangi(muri)
	_piangi(muri.get_node_or_null(^"torre_A_toppe") as Node3D)


## Il velo ridisegna tutta la mesh: si stende solo dove piange davvero (la zona è bagnata) e mai col preset basso.
func _velo_dove_serve() -> void:
	var serve := Nave.bagnato > 0.01 and int(Grafica.valore("particelle")) > 0
	for i in range(_piangono.size() - 1, -1, -1):
		var m: Variant = _piangono[i].get_ref()
		if m == null:
			_piangono.remove_at(i)
		else:
			(m as MeshInstance3D).material_overlay = _velo if serve else null


func _piangi(m: Node3D) -> void:
	if not m is MeshInstance3D or (m as MeshInstance3D).material_overlay:
		return
	if _velo == null:
		_velo = ShaderMaterial.new()
		_velo.shader = preload("res://addons/grafica/nave/velo_muro.gdshader")
	(m as MeshInstance3D).material_overlay = _velo
	_piangono.append(weakref(m))


## Una corda tesa fra due punti: gira attorno alla loro linea.
func _corda(m: MeshInstance3D) -> void:
	var v: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var b := m.get_aabb().size
	var lungo := 0 if b.x > b.z else 2
	var a := v[0]
	var z := v[0]
	for p in v:
		if p[lungo] < a[lungo]:
			a = p
		if p[lungo] > z[lungo]:
			z = p
	a = m.global_transform * a
	z = m.global_transform * z
	var ap := Nave.appendi(m, a, maxf(b.y, 0.5), 9.0)
	ap.asse = (z - a).normalized()


func _vesti_tunnel(n: Node3D) -> void:
	var tutto := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			var b := n.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			if b.size.length() < 400.0:   # (il mare e il buio lontano non contano)
				tutto = b if tutto.size == Vector3.ZERO else tutto.merge(b)
	if tutto.size == Vector3.ZERO:
		return
	n.add_child(ZonaNave.crea(&"tunnel", tutto.get_center(), tutto.size, 0.6, 0.4, 0.0, 0.2))
	if n.get_node_or_null(^"Stazione"):
		# (qui si muove una cosa sola, la barchetta nella vasca: niente granelli, rivoli o tempesta, e la lanterna sta ferma. Il cono
		# segue la luce, e si spegne con lei)
		n.add_child(ZonaNave.crea(&"stazione", STAZIONE.get_center(), STAZIONE.size, 0.0, 0.0, 0.0, 0.0))
		var luce := n.find_child("LanternaStazione", true, false)
		luce = luce.find_child("Luce", true, false) if luce else null
		if luce is Light3D:
			Fascio.metti(luce, 1.9, 0.8, 0.08)
