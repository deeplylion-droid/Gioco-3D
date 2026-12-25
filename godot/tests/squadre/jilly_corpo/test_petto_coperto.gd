extends Node
## Il petto di lei è coperto in ogni posa (regola del regista, 0.8.0): apre tutte le animazioni che esistono (inseguimento, gesti, show, ombra, spot,
## tunnel, infermeria, quelle del modello), muove a mano i vertici con le ossa e controlla il corpetto (tools/blender/medusa_corpetto.py):
## 1. sotto, davanti, la pelle non c'è proprio; 2. quella che resta agli orli sta dietro la stoffa; 3. la stoffa non si apre e non si tira.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/jilly_corpo/test_petto_coperto.gd
const LIBRERIE := ["res://assets/models/medusa/medusa_inseguimento.res", "res://assets/models/medusa/medusa_gesti.res",
	"res://assets/models/medusa/medusa_infermeria.res", "res://assets/models/medusa/medusa_spot.res", "res://assets/models/medusa/medusa_tunnel.res",
	"res://assets/show/medusa_show.res", "res://assets/show_quinte/lei_ombra.res"]
const ISTANTI := 7
const CENTRO_Z := 0.05

var _ok := 0
var _ko := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok" if cond else "KO", msg])


func _ready() -> void:
	_run.call_deferred()


## Vertici, ossa e pesi di una superficie, solo per gli indici chiesti.
class Pezzo:
	var p: PackedVector3Array
	var ossa: PackedInt32Array
	var pesi: PackedFloat32Array
	var tri: PackedInt32Array
	var skin: Skin
	var sk: Skeleton3D

	func _init(mi: MeshInstance3D, s: int) -> void:
		var a := mi.mesh.surface_get_arrays(s)
		p = a[Mesh.ARRAY_VERTEX]
		ossa = a[Mesh.ARRAY_BONES]
		pesi = a[Mesh.ARRAY_WEIGHTS]
		tri = a[Mesh.ARRAY_INDEX]
		skin = mi.skin
		sk = mi.get_node(mi.skeleton) as Skeleton3D

	func matrici() -> Array[Transform3D]:
		var out: Array[Transform3D] = []
		for i in skin.get_bind_count():
			var o := skin.get_bind_bone(i)
			if o < 0:
				o = sk.find_bone(skin.get_bind_name(i))
			out.append(sk.get_bone_global_pose(o) * skin.get_bind_pose(i))
		return out

	func muovi(quali: PackedInt32Array, m: Array[Transform3D]) -> PackedVector3Array:
		var out := PackedVector3Array()
		out.resize(quali.size())
		var k := ossa.size() / p.size()
		for i in quali.size():
			var v := quali[i]
			var q := Vector3.ZERO
			for j in k:
				var w := pesi[v * k + j]
				if w > 0.0:
					q += (m[ossa[v * k + j]] * p[v]) * w
			out[i] = q
		return out


func _run() -> void:
	var lei := (load("res://assets/models/medusa/medusa.glb") as PackedScene).instantiate() as Node3D
	add_child(lei)
	await get_tree().process_frame
	var mc := lei.find_child("Medusa_Corpetto", true, false) as MeshInstance3D
	_check(mc != null, "il corpetto è un pezzo del modello")
	if mc == null:
		_fine()
		return
	var stoffa := Pezzo.new(mc, 0)
	var pelle: Pezzo
	for mi: MeshInstance3D in lei.find_children("Medusa", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(s).resource_name == "M_pelle":
				pelle = Pezzo.new(mi, s)
	# 1. davanti, dal seno alla vita, la pelle non c'è
	var nuda := 0
	for t in range(0, pelle.tri.size(), 3):
		var c := (pelle.p[pelle.tri[t]] + pelle.p[pelle.tri[t + 1]] + pelle.p[pelle.tri[t + 2]]) / 3.0
		if c.y > 3.0 and c.y < 3.29 and absf(c.x) < 0.17 and c.z > CENTRO_Z + 0.03 and c.z < 0.27:
			nuda += 1
			print("    pelle a ", c)
	_check(nuda == 0, "davanti, sotto la stoffa, non c'è pelle da scoprire (%d triangoli)" % nuda)
	# gli orli: per ogni vertice di pelle rimasto sotto la stoffa, il triangolo di stoffa che lo copre a riposo
	var usati := {}
	for i in pelle.tri:
		usati[i] = true
	var orlo := PackedInt32Array()
	var sopra := []
	for i: int in usati:
		var v := pelle.p[i]
		if v.y < 2.86 or v.y > 3.40 or absf(v.x) > 0.17 or v.z < CENTRO_Z + 0.03:    # (davanti: ai lati c'è l'attaccatura del braccio)
			continue
		var fuori := Vector3(v.x, 0, v.z - CENTRO_Z).normalized()
		for t in range(0, stoffa.tri.size(), 3):
			var a := stoffa.p[stoffa.tri[t]]
			if a.distance_squared_to(v) > 0.0064:
				continue
			var h: Variant = Geometry3D.ray_intersects_triangle(v - fuori * 0.004, fuori, a, stoffa.p[stoffa.tri[t + 1]], stoffa.p[stoffa.tri[t + 2]])
			if h != null and (h as Vector3).distance_to(v) < 0.05:
				var n := (stoffa.p[stoffa.tri[t + 1]] - a).cross(stoffa.p[stoffa.tri[t + 2]] - a)
				orlo.append(i)
				sopra.append([t, signf(n.dot(fuori))])
				break
	_check(orlo.size() > 40, "la pelle degli orli sotto la stoffa: %d vertici" % orlo.size())
	# 2 e 3 in tutte le pose
	var tutti := PackedInt32Array(range(stoffa.p.size()))
	var lati := PackedFloat32Array()
	for t in range(0, stoffa.tri.size(), 3):
		for k in 3:
			lati.append(stoffa.p[stoffa.tri[t + k]].distance_to(stoffa.p[stoffa.tri[t + (k + 1) % 3]]))
	var ap := lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for l in LIBRERIE.size():
		ap.add_animation_library(StringName("l%d" % l), load(LIBRERIE[l]) as AnimationLibrary)
	var esce := 0.0
	var dove := ""
	var tira := 0.0
	var dove_t := ""
	var pose := 0
	for nome: StringName in ap.get_animation_list():
		var an := ap.get_animation(nome)
		ap.play(nome)
		for k in ISTANTI:
			ap.seek(an.length * k / (ISTANTI - 1.0) * 0.9999, true)
			ap.advance(0.0)
			pose += 1
			var ms := stoffa.matrici()
			var s := stoffa.muovi(tutti, ms)
			var q := pelle.muovi(orlo, pelle.matrici())
			for i in orlo.size():
				var t: int = sopra[i][0]
				var a := s[stoffa.tri[t]]
				var n: Vector3 = (s[stoffa.tri[t + 1]] - a).cross(s[stoffa.tri[t + 2]] - a).normalized() * sopra[i][1]
				var f := n.dot(q[i] - a)
				if f > esce:
					esce = f
					dove = "%s a %.2f s, riposo %s" % [nome, an.length * k / (ISTANTI - 1.0), pelle.p[orlo[i]]]
			for i in lati.size():
				if lati[i] < 0.006:
					continue
				var t := i / 3 * 3
				var f := s[stoffa.tri[i]].distance_to(s[stoffa.tri[t + (i + 1) % 3]]) - lati[i]
				if f > tira:
					tira = f
					dove_t = "%s a %.2f s, riposo %s" % [nome, an.length * k / (ISTANTI - 1.0), stoffa.p[stoffa.tri[i]]]
	print("  pose: %d di %d animazioni" % [pose, ap.get_animation_list().size()])
	_check(pose > 500, "ha aperto tutte le pose")
	_check(esce < 0.004, "la pelle degli orli resta sotto la stoffa (al massimo esce di %.1f mm: %s)" % [esce * 1000.0, dove])
	_check(tira < 0.03, "la stoffa non si strappa: nessun lato si allunga più di %.1f mm (%s)" % [tira * 1000.0, dove_t])
	_fine()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
