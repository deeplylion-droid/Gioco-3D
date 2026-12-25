class_name OrmeBagnate
extends RefCounted
## Le orme piccole dell'apertura, che si devono leggere al primo sguardo: quelle di Contrassegni.orme (Decal scure) sul
## pavimento scuro sparivano. Qui sono un velo d'acqua: liscio, coi bordi gonfi, e con un filo di luce fredda sua.

const LUNGA := 0.21
const LUCE := 0.17

static var _mat := {}


static func _materiale(lato: String) -> StandardMaterial3D:
	if not _mat.has(lato):
		var tex: Texture2D = load("%sorma_piccola_%s.png" % [Contrassegni.CARTELLA, lato])
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.albedo_color = Color(0.20, 0.26, 0.28, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.04
		m.metallic_specular = 0.9
		m.normal_enabled = true
		m.normal_texture = load("%sorma_piccola_%s_nrm.png" % [Contrassegni.CARTELLA, lato])
		m.emission_enabled = true
		m.emission = Color(0.55, 0.85, 0.95)
		m.emission_texture = tex
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier = LUCE
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mat[lato] = m
	return _mat[lato]


## Un piede a terra in [param punto] (sistema di [param padre]), le dita nel verso [param verso].
static func una(padre: Node3D, punto: Vector3, verso: Vector3, destro: bool) -> MeshInstance3D:
	var lato := "dx" if destro else "sx"
	var m := _materiale(lato)
	var q := Contrassegni.quadro(m.albedo_texture, Vector2(LUNGA * 0.5, LUNGA), Rect2(0, 0, 1, 1), "OrmaBagnata")
	q.material_override = m
	padre.add_child(q, true)
	var v := verso.normalized().rotated(Vector3.UP, -0.10 if destro else 0.10)
	q.transform = Transform3D(Basis(v.cross(Vector3.UP), v, Vector3.UP), punto + Vector3.UP * 0.003)
	return q


## Una camminata da [param da] ad [param a].
static func fila(padre: Node3D, da: Vector3, a: Vector3, falcata := 0.36) -> void:
	var verso := a - da
	var quante := maxi(1, int(verso.length() / falcata))
	var fianco := verso.normalized().cross(Vector3.UP) * 0.06
	for i in quante + 1:
		var destro := i % 2 == 1
		una(padre, da.lerp(a, float(i) / quante) + (fianco if destro else -fianco), verso, destro)
