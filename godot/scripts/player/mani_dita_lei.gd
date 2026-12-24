class_name DitaLei
extends SkeletonModifier3D
## Solleva di qualche grado un dito della destra di lei sopra la sua animazione (il toc sul vetro). Vuoto: non fa niente.

## dito -> gradi verso il dorso
var gradi := {}


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or gradi.is_empty():
		return
	for k in gradi:
		var g: float = gradi[k]
		if absf(g) < 0.05:
			continue
		for i in [1, 2]:
			var o := sk.find_bone("%s_%d.R" % [k, i])
			if o < 0:
				continue
			# si raddrizza verso il dorso: attorno all'asse per cui la falange dopo si piega
			var q := sk.get_bone_pose_rotation(o)
			sk.set_bone_pose_rotation(o, q * Quaternion(Vector3.RIGHT, deg_to_rad(g * (1.0 if i == 1 else 0.5))))
