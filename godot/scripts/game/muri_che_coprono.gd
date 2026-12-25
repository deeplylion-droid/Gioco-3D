class_name MuriCheCoprono
extends OccluderInstance3D
## Quello che sta dietro un muro non si disegna. Il motore non lo sapeva: dal portone della sala disegnava anche gli spogliatoi, le
## cabine e la sala pompe sotto il pavimento, con le ombre di tutte le loro lampade (16 milioni di triangoli a fotogramma).
## Qui i muri, i pavimenti e i soffitti veri (gli stessi triangoli, coi loro buchi: porte, vasche, pozzo) diventano occlusori, e il
## motore salta oggetti e luci che ci stanno del tutto dietro. Niente si spegne a mano: chi si affaccia da una porta vede tutto.
## Solo il guscio della sala: le stanze degli interni e dei tecnici sono modelli fusi con gli arredi, e facevano sparire cose vere.
## Le porte e la serranda, che si muovono, non contano. Indietro: MuriCheCoprono.attivi = false.

const GUSCI: Array[NodePath] = [
	^"Sala/Architettura/sala_pareti_basse", ^"Sala/Architettura/sala_pareti_alte", ^"Sala/Architettura/sala_pavimento",
	^"Sala/Architettura/sala_soffitto", ^"Sala/Architettura/sala_torre_guscio", ^"Sala/Piscina/sala_piscina_onde",
	^"Sala/TorreScivoli/sala_vasca_arrivo_fondo", ^"Sala/AreaBimbi/sala_fossa_bimbi",
]
## I materiali che si vedono attraverso non coprono.
const BUCATI: Array[String] = ["lamiera_forata", "vetro", "rete"]

## Il muro che copre sta un po' dietro il muro che si vede (m): quello che gli è appoggiato o inchiodato non sparisce mai.
const DIETRO := 0.2

static var attivi := true


func _ready() -> void:
	if not attivi:
		return
	CodaSala.dopo(self, _costruisci)


func _exit_tree() -> void:
	if get_tree():
		get_tree().root.use_occlusion_culling = false


func _costruisci() -> void:
	var livello := owner if owner else get_parent()
	if livello == null or not is_inside_tree():
		return
	var punti := PackedVector3Array()
	var indici := PackedInt32Array()
	var qui := global_transform.affine_inverse()
	for via in GUSCI:
		var m := livello.get_node_or_null(via) as MeshInstance3D
		if m == null or m.mesh == null:
			push_warning("MuriCheCoprono: manca %s" % via)
			continue
		var t := qui * m.global_transform
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s)
			if mat and BUCATI.any(func(b: String) -> bool: return mat.resource_name.contains(b)):
				continue
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var base := punti.size()
			for i in v.size():
				punti.append(t * v[i] - ((t.basis * nn[i]).normalized() * DIETRO if i < nn.size() else Vector3.ZERO))
			for i in ii:
				indici.append(base + i)
	var o := ArrayOccluder3D.new()
	o.set_arrays(punti, indici)
	occluder = o
	get_tree().root.use_occlusion_culling = true
