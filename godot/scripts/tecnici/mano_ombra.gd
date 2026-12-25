class_name ManoOmbra
extends Node3D
## La mano di lei che si chiude sulla luce (RegiaRisveglio): cinque dita troppo lunghe, un osso per falange (modello:
## tools/blender/tecnici_mano.py). Le pose si fanno qui, senza clip: [member apertura] 0 pugno, 1 aperta; [member ventaglio]
## quanto le dita si allargano; [member saluto] -1..1 il polso che fa ciao. Il braccio è lungo -X, le dita +X, il palmo in
## giù. Chi è sul bordo la vede: nera dentro il latte rosa. Il resto della stanza vede solo la sua ombra.

const MODELLO := "res://assets/tecnici/cuore/mano_ombra.glb"
## L'ordine in cui le dita si muovono: il mignolo per primo ad aprirsi, l'indice per ultimo.
const DITA := {"pollice": 0.30, "indice": 0.24, "medio": 0.16, "anulare": 0.08, "mignolo": 0.0}
const PIEGA := {"pollice": [24.0, 40.0, 52.0], "indice": [74.0, 92.0, 62.0], "medio": [78.0, 96.0, 64.0],
		"anulare": [78.0, 94.0, 62.0], "mignolo": [76.0, 90.0, 60.0]}
const APRI_LATO := {"pollice": 26.0, "indice": 9.0, "medio": 1.0, "anulare": -8.0, "mignolo": -19.0}

var apertura := 0.0
var ventaglio := 0.0
var saluto := 0.0
var _sk: Skeleton3D
var _riposo := {}
var _t := 0.0


func _ready() -> void:
	var n := (load(MODELLO) as PackedScene).instantiate()
	add_child(n)
	_sk = n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i in _sk.get_bone_count():
		_riposo[_sk.get_bone_name(i)] = [i, _sk.get_bone_rest(i).basis.get_rotation_quaternion()]
	var m := StandardMaterial3D.new()
	m.resource_name = "mano_nera"
	m.albedo_color = Color(0.012, 0.008, 0.012)
	m.roughness = 0.35
	m.metallic_specular = 0.4
	for g in n.find_children("*", "MeshInstance3D", true, false):
		(g as MeshInstance3D).material_override = m
		(g as MeshInstance3D).extra_cull_margin = 1.0
		(g as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


func mesh() -> MeshInstance3D:
	return find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		posa()


## Mette le ossa secondo le tre manopole. (Gli assi: piegarsi è girare attorno a Z di Godot, allargarsi attorno a Y.)
func posa() -> void:
	for d in DITA:
		# ogni dito parte un po' dopo l'altro
		var a := clampf((apertura * 1.30 - float(DITA[d])), 0.0, 1.0)
		a = a * a * (3.0 - 2.0 * a)
		for k in 3:
			# un tremito lento: sott'acqua niente sta fermo
			var vivo := sin(_t * (1.3 + 0.21 * k) + float(DITA[d]) * 23.0) * 1.6
			var piega := lerpf(float(PIEGA[d][k]), -4.0 if k == 0 else 5.0, a) + vivo
			var lato := float(APRI_LATO[d]) * ventaglio * a if k == 0 else 0.0
			_gira("%s_%d" % [d, k + 1], piega, lato)
	_gira("palmo", 0.0, saluto * 24.0)
	_gira("avambraccio", 0.0, -saluto * 9.0)


func _gira(osso: String, piega: float, lato: float) -> void:
	if not _riposo.has(osso):
		return
	var i: int = _riposo[osso][0]
	var rest: Quaternion = _riposo[osso][1]
	# l'asse nel sistema dell'osso: dal riposo globale (tutte le ossa a riposo stanno nel piano del palmo)
	var g := _sk.get_bone_global_rest(i).basis.orthonormalized()
	var q := Quaternion(g.inverse() * Vector3.UP, deg_to_rad(lato)) * Quaternion(g.inverse() * _asse_piega(g), deg_to_rad(piega))
	_sk.set_bone_pose_rotation(i, rest * q)


## L'asse attorno a cui il dito si chiude verso il palmo (in giù): perpendicolare al dito, nel piano del palmo.
static func _asse_piega(g: Basis) -> Vector3:
	return Vector3.UP.cross(g.y).normalized() * -1.0


## Le dita di [param d] secondi: da come sta a (apertura, ventaglio, saluto).
func vai(ap: float, ve: float, sa: float, d: float) -> Tween:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, ^"apertura", ap, d)
	tw.tween_property(self, ^"ventaglio", ve, d)
	tw.tween_property(self, ^"saluto", sa, d)
	return tw
