class_name KitInterni
extends RefCounted
## Il kit «ferro, carta, stoffa» degli interni (docs/visione/reparti/interni.md, interventi 1 e 3): dà gli shader di
## addons/grafica/interni/ ai materiali pelle_* dei modelli fatti da tools/blender/interni_kit.py, e accende le luci del
## corridoio dello scafo: gli oblò sul mare, la conchiglia che muore, la lampada da cantiere dietro il cancelletto.

const G := "res://addons/grafica/interni/"
const TEXA := "res://assets/ambienti_interni/texture/"
const SHT := "res://assets/ambienti_interni/shader_tex/"
const TEXK := "res://assets/interni/texture/"

## nome del materiale -> [shader, parametri]
const PELLI := {
	"pelle_ferro": ["pelle_ferro", {"scrostato": 0.42}],
	"pelle_ferro_piatto": ["pelle_ferro", {"scrostato": 0.36, "vernice": Color(0.47, 0.50, 0.43)}],
	"pelle_cornice": ["pelle_ferro", {"scrostato": 0.34, "vernice": Color(0.60, 0.55, 0.44), "vernice_sotto": Color(0.30, 0.24, 0.17), "minio": Color(0.26, 0.19, 0.12), "bagnato": 0.1, "linea": false}],
	"pelle_ottone": ["pelle_ferro", {"scrostato": 0.16, "vernice": Color(0.78, 0.55, 0.24), "vernice_sotto": Color(0.20, 0.17, 0.10), "minio": Color(0.10, 0.20, 0.15), "lucido": 0.24, "metallo": 1.0, "bagnato": 0.3}],
	"pelle_rosso": ["pelle_ferro", {"scrostato": 0.36, "vernice": Color(0.42, 0.035, 0.022), "vernice_sotto": Color(0.22, 0.03, 0.02), "lucido": 0.30}],
	"pelle_carta": ["pelle_carta", {}],
	"pelle_legno": ["pelle_legno", {}],
	"oblo_mare": ["oblo_mare", {"luce": 0.42}],
}

static var _cache := {}


## Vero se la zona ha i muri del kit (e non quelli della 0.6.1).
static func c_e(radice: Node) -> bool:
	return radice.find_child("scafo_ferro", true, false) != null


static func applica(radice: Node, origine: Vector3) -> int:
	var n := 0
	for mi in radice.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for i in m3.mesh.get_surface_count():
			var m := m3.mesh.surface_get_material(i)
			if m == null:
				continue
			var nuovo := materiale(m.resource_name)
			if nuovo:
				m3.set_surface_override_material(i, nuovo)
				if nuovo is ShaderMaterial:
					(nuovo as ShaderMaterial).set_shader_parameter(&"origine", origine)
				n += 1
	return n


static func materiale(nome: String) -> Material:
	if _cache.has(nome):
		return _cache[nome]
	var mat: Material = null
	if PELLI.has(nome):
		var sm := ShaderMaterial.new()
		var sh: String = PELLI[nome][0]
		sm.shader = load(G + sh + ".gdshader")
		sm.set_shader_parameter(&"rumore", load(SHT + "rumore.png"))
		match sh:
			"pelle_ferro":
				sm.set_shader_parameter(&"colature", load(SHT + "colature.png"))
				sm.set_shader_parameter(&"ruggine_col", load(TEXK + "ruggine_col.jpg"))
				sm.set_shader_parameter(&"ruggine_rgh", load(TEXK + "ruggine_rgh.jpg"))
			"pelle_carta":
				sm.set_shader_parameter(&"colature", load(SHT + "colature.png"))
				sm.set_shader_parameter(&"disegno", load(TEXK + "carta_conchiglie_col.png"))
				sm.set_shader_parameter(&"goffratura", load(TEXK + "carta_conchiglie_alt.png"))
			"pelle_legno":
				sm.set_shader_parameter(&"vena", load(TEXA + "legno_panca_col.jpg"))
		var par: Dictionary = PELLI[nome][1]
		for k in par:
			sm.set_shader_parameter(k, par[k])
		mat = sm
	else:
		mat = _semplice(nome)
	_cache[nome] = mat
	return mat


static func _semplice(nome: String) -> Material:
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	match nome:
		"pelle_cavo":
			m.albedo_color = Color(0.022, 0.021, 0.020)
			m.roughness = 0.55
		"pelle_coibente":
			m.albedo_color = Color(0.40, 0.39, 0.36)
			m.albedo_texture = load(SHT + "rumore.png")
			m.uv1_scale = Vector3(2.2, 2.2, 1.0)
			m.metallic = 0.55
			m.roughness = 0.42
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"pelle_lana":
			m.albedo_color = Color(0.62, 0.40, 0.14)
			m.albedo_texture = load(SHT + "rumore.png")
			m.uv1_scale = Vector3(7.0, 7.0, 1.0)
			m.roughness = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"pelle_tela":
			m.albedo_color = Color(0.46, 0.41, 0.31)
			m.roughness = 0.95
		"pelle_vetro":
			m.albedo_color = Color(0.45, 0.52, 0.50, 0.22)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.08
			m.metallic_specular = 0.7
		"conchiglia_vetro", "conchiglia_vetro_spento":
			m.albedo_color = Color(0.80, 0.66, 0.42)
			m.roughness = 0.28
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if nome == "conchiglia_vetro":
				m.emission_enabled = true
				m.emission = Color(1.0, 0.56, 0.20)
				m.emission_energy_multiplier = 2.6
		_:
			return null
	return m


## Le luci del corridoio dello scafo (coordinate della zona, spazio di Godot).
static func accendi(interni: Node3D) -> void:
	if not c_e(interni):
		return
	var mare := ObloMare.new()
	mare.name = "ObloMare"
	mare.vetro = materiale("oblo_mare") as ShaderMaterial
	interni.add_child(mare)
	# il fascio attraversa il corridoio di sbieco e muore sull'acqua, ai piedi della boiserie
	for o in [[3.1, -1.5], [10.6, -1.3], [19.5, -1.1]]:
		mare.aggiungi(Vector3(o[0], 1.52, 0.17), Vector3(o[0] + o[1], 0.0, -2.1))
	# le tre lampade rosse sopra le porte stagne: la luce sta mezzo metro fuori dal muro, se no la cornice della porta
	# le fa un'ombra a triangolo che la mangia tutta
	for l in interni.find_children("luce_emergenza_*_rossa", "LuceEmergenza", true, false):
		var r := l as Node3D
		if String(r.name).begins_with("luce_emergenza_06"):
			r.position += Vector3(0.40, -0.10, 0)
		elif String(r.name).begins_with("luce_emergenza_04"):
			r.position += Vector3(0, -0.05, -0.30)
	var conchiglia := LuceConchiglia.new()
	conchiglia.name = "LuceConchiglia"
	conchiglia.vetro = materiale("conchiglia_vetro") as StandardMaterial3D
	interni.add_child(conchiglia)
	conchiglia.position = Vector3(12.6, 2.0, -2.40)
	# qualcuno, di là dal cancelletto, ti ha lasciato la luce accesa: le losanghe arrivano sul pavimento bagnato
	var cantiere := SpotLight3D.new()
	cantiere.name = "LampadaCantiere"
	cantiere.light_color = Color(1.0, 0.60, 0.25)
	cantiere.light_energy = 15.0
	cantiere.spot_range = 9.0
	cantiere.spot_angle = 44.0
	cantiere.spot_attenuation = 0.7
	cantiere.light_size = 0.0
	cantiere.shadow_enabled = true
	cantiere.shadow_blur = 0.6
	cantiere.light_volumetric_fog_energy = 1.5
	interni.add_child(cantiere)
	cantiere.position = Vector3(7.3, 2.1, -4.6)
	cantiere.look_at(interni.to_global(Vector3(6.7, 0.2, -1.6)))
