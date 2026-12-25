class_name DietaSala
extends RefCounted
## La dieta della sala: gli oggetti ripetuti (sdrai, paperelle, orsacchiotti, funghi, panche...) prendono la mesh leggera di
## tools/blender/sala_leggera.py, con le stesse UV, gli stessi materiali e le stesse collisioni. Da due metri non si vede.
## I GLB della sala restano com'erano: li usa anche lo spot. Indietro: DietaSala.attiva = false, o un tipo in [member escluse].

const LEGGERE := preload("res://assets/ambiente/sala/oggetti_leggeri.glb")

static var attiva := true
static var escluse: Array[String] = []


## Scambia le mesh sotto [param radice]. Torna [quante, triangoli tolti].
static func applica(radice: Node) -> Array:
	if not attiva or radice == null:
		return [0, 0]
	var g := LEGGERE.instantiate()
	var nuove := {}
	for n in g.find_children("leggero_*", "MeshInstance3D", true, false):
		nuove[String(n.name).trim_prefix("leggero_")] = (n as MeshInstance3D).mesh
	g.free()
	var quante := 0
	var tolti := 0
	var conto := {}
	for n in radice.find_children("ogg_*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var tipo := String(mi.name).trim_prefix("ogg_")
		tipo = tipo.substr(0, tipo.rfind("_"))
		if mi.mesh == null or not nuove.has(tipo) or tipo in escluse:
			continue
		var m := mi.get_active_material(0)
		if not conto.has(mi.mesh):
			conto[mi.mesh] = _triangoli(mi.mesh)
		tolti += int(conto[mi.mesh]) - _triangoli(nuove[tipo])
		mi.mesh = nuove[tipo]
		mi.set_surface_override_material(0, m)
		quante += 1
	return [quante, tolti]


static func _triangoli(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		if m is ArrayMesh:
			var i := (m as ArrayMesh).surface_get_array_index_len(s)
			t += (i if i > 0 else (m as ArrayMesh).surface_get_array_len(s)) / 3
	return t
