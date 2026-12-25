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


## Le orme di [param piedi] ([[punto, verso, destro], ...], nel sistema di [param padre]): una mesh sola per lato, due disegni in tutto.
static func metti(padre: Node3D, piedi: Array) -> void:
	for destro: bool in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 0
		for o: Array in piedi:
			if bool(o[2]) != destro:
				continue
			n += 1
			var v := (o[1] as Vector3).normalized().rotated(Vector3.UP, -0.10 if destro else 0.10)
			var t := Transform3D(Basis(v.cross(Vector3.UP), v, Vector3.UP), (o[0] as Vector3) + Vector3.UP * 0.003)
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(t.basis.x, 1.0))
				st.set_uv(c)
				st.add_vertex(t * Vector3((c.x - 0.5) * LUNGA * 0.5, (0.5 - c.y) * LUNGA, 0.0))
		if n == 0:
			continue
		var q := MeshInstance3D.new()
		q.name = "OrmeBagnateDx" if destro else "OrmeBagnateSx"
		q.mesh = st.commit()
		q.material_override = _materiale("dx" if destro else "sx")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(q)


## Una camminata da [param da] ad [param a].
static func fila(padre: Node3D, da: Vector3, a: Vector3, falcata := 0.36) -> void:
	var verso := a - da
	var quante := maxi(1, int(verso.length() / falcata))
	var fianco := verso.normalized().cross(Vector3.UP) * 0.06
	var piedi := []
	for i in quante + 1:
		var destro := i % 2 == 1
		piedi.append([da.lerp(a, float(i) / quante) + (fianco if destro else -fianco), verso, destro])
	metti(padre, piedi)
