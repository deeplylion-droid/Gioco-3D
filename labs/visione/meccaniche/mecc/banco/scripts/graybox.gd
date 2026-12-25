class_name Graybox
static var FLOOR := StandardMaterial3D.new()
static var WALL := StandardMaterial3D.new()
static var WATER := StandardMaterial3D.new()
static func box(_p: Node, _s: Vector3, _pos := Vector3.ZERO, _m: Material = null, _n := "") -> MeshInstance3D:
	return null
static func box_shape(_p: Node, _s: Vector3, _pos := Vector3.ZERO) -> CollisionShape3D:
	return null
