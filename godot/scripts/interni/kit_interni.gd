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
	"pelle_ottone": ["pelle_ferro", {"scrostato": 0.16, "vernice": Color(0.78, 0.55, 0.24), "vernice_sotto": Color(0.20, 0.17, 0.10), "minio": Color(0.10, 0.20, 0.15), "lucido": 0.36, "metallo": 1.0, "bagnato": 0.3}],
	"pelle_rosso": ["pelle_ferro", {"scrostato": 0.36, "vernice": Color(0.42, 0.035, 0.022), "vernice_sotto": Color(0.22, 0.03, 0.02), "lucido": 0.30}],
	# le tre unghiate dello squalo, fra x 16 e 17,5: metri lungo il muro e in altezza
	"pelle_carta": ["pelle_carta", {"tesa": Vector4(8.10, 1.00, 9.10, 1.75), "unghia": [Vector4(16.02, 1.98, 17.10, 1.50), Vector4(16.20, 1.83, 17.34, 1.33), Vector4(16.46, 1.70, 17.46, 1.20)]}],
	# nelle cabine la stessa carta, più scaldata dalla lampada: ambra
	"pelle_carta_cabine": ["pelle_carta", {"ingiallita": 0.95}],
	"pelle_soffitto": ["pelle_ferro", {"scrostato": 0.20, "vernice": Color(0.62, 0.58, 0.48), "vernice_sotto": Color(0.36, 0.28, 0.17), "minio": Color(0.24, 0.15, 0.08), "bagnato": 0.22, "lucido": 0.5, "linea": false}],
	# gli spogliatoi, verde acqua; lo stanzino, crema e ocra
	"pelle_verde": ["pelle_ferro", {"scrostato": 0.34, "vernice": Color(0.090, 0.290, 0.270), "vernice_sotto": Color(0.30, 0.34, 0.28), "lucido": 0.28}],
	"pelle_verde_chiaro": ["pelle_ferro", {"scrostato": 0.36, "vernice": Color(0.40, 0.56, 0.50), "vernice_sotto": Color(0.42, 0.40, 0.31)}],
	"pelle_crema": ["pelle_ferro", {"scrostato": 0.32, "vernice": Color(0.62, 0.53, 0.36), "vernice_sotto": Color(0.30, 0.32, 0.25), "bagnato": 0.1}],
	"pelle_ocra": ["pelle_ferro", {"scrostato": 0.34, "vernice": Color(0.36, 0.20, 0.075), "vernice_sotto": Color(0.22, 0.24, 0.18), "bagnato": 0.1}],
	"vetrocemento": ["vetrocemento", {}],
	"specchio_appannato": ["specchio_appannato", {"forza": 1.35}],
	"pelle_moquette": ["pelle_moquette", {}],
	"stoffa_spugna": ["pelle_stoffa", {}],
	# gli asciugamani per terra sotto il neon: la stessa spugna, sporca (bianca bruciava)
	"stoffa_terra": ["pelle_stoffa", {"colore": Color(0.36, 0.345, 0.31), "riga": Color(0.13, 0.26, 0.38)}],
	"stoffa_coperta": ["pelle_stoffa", {"colore": Color(0.14, 0.27, 0.30), "riccio": 0.5, "disegno": true}],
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
				# la carta sta a 8 mm dal ferro: la mesh semplificata a distanza le finisce dietro e la carta sparisce a chiazze
				if m.resource_name.begins_with("pelle_carta"):
					m3.lod_bias = 100.0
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
			"pelle_stoffa":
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
		"tenda_doccia":
			m.albedo_color = Color(0.43, 0.49, 0.45, 0.93)      # plastica ingrigita: chiara faceva strisce bianche dure
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.roughness = 0.58
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.28, 0.34, 0.31)
		"plastica_rossa", "plastica_gialla", "plastica_arancio", "tazza_turchese", "tazza_rossa", "tazza_verde", "tazza_viola", "tazza_blu":
			m.albedo_color = {"plastica_rossa": Color(0.55, 0.045, 0.035), "plastica_gialla": Color(0.72, 0.46, 0.05), "plastica_arancio": Color(0.75, 0.24, 0.03),
				"tazza_turchese": Color(0.08, 0.50, 0.47), "tazza_rossa": Color(0.52, 0.05, 0.04), "tazza_verde": Color(0.13, 0.38, 0.12),
				"tazza_viola": Color(0.30, 0.12, 0.44), "tazza_blu": Color(0.07, 0.15, 0.48)}[nome]
			m.roughness = 0.34
		"latta_lanterna":
			m.albedo_color = Color(0.42, 0.34, 0.22)
			m.metallic = 0.7
			m.roughness = 0.42
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"lampadina_lanterna":
			m.albedo_color = Color(1.0, 0.85, 0.6)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.66, 0.30)
			m.emission_energy_multiplier = 5.0
		"pelle_nero":
			m.albedo_color = Color(0.004, 0.004, 0.005)
			m.roughness = 1.0
			m.metallic_specular = 0.0
		"paralume":
			m.albedo_color = Color(0.80, 0.62, 0.38)
			m.roughness = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.emission_enabled = true
			m.emission = Color(1.0, 0.60, 0.26)
			m.emission_energy_multiplier = 1.6
		"ceramica":
			m.albedo_color = Color(0.72, 0.71, 0.66)
			m.roughness = 0.18
		"pelle_specchio":
			m.albedo_color = Color(0.55, 0.56, 0.52)
			m.metallic = 1.0
			m.roughness = 0.16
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
	for o in [[3.1, 0.3], [10.6, -1.3], [19.5, -2.7]]:
		# (quello a est striscia sulla carta e accende le unghiate dello squalo)
		var basso := 1.25 if o[0] > 19.0 else 0.0
		mare.aggiungi(Vector3(o[0], 1.52, 0.17), Vector3(o[0] + o[1], basso, -2.1 - basso * 0.4))
	# le tre lampade rosse sopra le porte stagne: la luce sta mezzo metro fuori dal muro, se no la cornice della porta
	# le fa un'ombra a triangolo che la mangia tutta
	for l in interni.find_children("luce_emergenza_*_rossa", "LuceEmergenza", true, false):
		var r := l as Node3D
		if String(r.name).begins_with("luce_emergenza_06"):
			r.position += Vector3(0.40, -0.10, 0)
			# sopra il volantino il rosso non deve mangiarsi l'ottone e la carta: più raccolto
			r.set_meta(&"kit_energia", 1.25)
			r.set_meta(&"kit_portata", 3.0)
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
	cantiere.light_specular = 0.25
	interni.add_child(cantiere)
	cantiere.position = Vector3(7.3, 2.1, -4.6)
	cantiere.look_at(interni.to_global(Vector3(6.7, 0.2, -1.6)))
	# il blu della sala sotto la saracinesca: entra solo quando sale, dal basso
	var sala := SpotLight3D.new()
	sala.name = "LuceSottoSerranda"
	sala.light_color = Color(0.40, 0.62, 1.0)
	sala.light_energy = 14.0
	sala.spot_range = 7.0
	sala.spot_angle = 48.0
	sala.spot_attenuation = 0.7
	sala.light_size = 0.2
	sala.shadow_enabled = true
	sala.light_volumetric_fog_energy = 3.0
	sala.light_specular = 0.4
	interni.add_child(sala)
	sala.position = Vector3(9.7, 0.75, -22.0)
	sala.look_at(interni.to_global(Vector3(9.7, 0.35, -18.0)))
	_cabine(interni)


## Le luci delle cabine: ambra che muore nel corridoio, la lampada sul comodino dei grandi, il filo di latte che arriva in
## biancheria dalle docce.
static func _cabine(interni: Node3D) -> void:
	if interni.find_child("cabine_corridoio", true, false) == null:
		return
	for l in [["LuceCabineA", Vector3(-1.40, 1.98, -4.2), 6.0, 6.0], ["LuceCabineB", Vector3(-0.50, 1.98, -11.05), 4.0, 5.0],
			["LuceCabinaGrandi", Vector3(0.24, 1.96, -8.75), 2.6, 4.5]]:
		var c := LuceConchiglia.new()
		c.name = l[0]
		c.piena = l[2]
		interni.add_child(c)
		c.omni_range = l[3]
		c.position = l[1]
	var comodino := OmniLight3D.new()
	comodino.name = "LuceComodino"
	comodino.light_color = Color(1.0, 0.62, 0.30)
	comodino.light_energy = 4.5
	comodino.omni_range = 5.0
	comodino.omni_attenuation = 1.2
	comodino.light_size = 0.09
	comodino.shadow_enabled = true
	comodino.light_volumetric_fog_energy = 0.6
	interni.add_child(comodino)
	comodino.position = Vector3(2.63, 0.80, -10.025)
	# (il paralume non deve spegnere la sua lampada)
	var letto := interni.find_child("cabina_grandi", true, false) as GeometryInstance3D
	if letto:
		comodino.position.y = 1.02
	# il latte: la lampada dei tornelli attraverso il vetrocemento. Riempie il vapore delle docce, passa la porta della
	# biancheria e arriva fioca fino in fondo al corridoio delle cabine
	var latte := SpotLight3D.new()
	latte.name = "LuceLatte"
	latte.light_color = Color(0.80, 0.92, 1.0)
	latte.light_energy = 11.0
	latte.spot_range = 11.0
	latte.spot_angle = 58.0
	latte.spot_angle_attenuation = 0.5
	latte.spot_attenuation = 0.8
	latte.light_size = 0.5
	latte.shadow_enabled = true
	latte.shadow_blur = 2.0
	latte.light_volumetric_fog_energy = 1.6
	latte.light_specular = 0.0      # (la sorgente vera è la finestra, che si riflette da sola)
	interni.add_child(latte)
	latte.position = Vector3(8.12, 1.35, -13.1)
	latte.look_at(interni.to_global(Vector3(3.0, 0.95, -12.35)))
	var torn := interni.get_node_or_null(^"LampadaTornelli/Luce") as Light3D
	if torn:
		torn.light_specular = 0.12     # (passa dal vetro e faceva uno specchio bianco sul pavimento delle docce)
	for v in interni.find_children("vetrocemento_*", "GeometryInstance3D", true, false):
		(v as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Le cose che si muovono nel corridoio e nelle cabine: la porta stagna, le porte che seguono il mare, la stoffa.
static func meccanismi(interni: Node3D, ambienti: Node3D) -> void:
	if not c_e(interni):
		return
	_cancelletto(ambienti, bool(interni.get(&"strada_vecchia")))
	var stoffa := StoffaInterni.new()
	stoffa.name = "Stoffa"
	interni.add_child(stoffa)
	stoffa.prepara(ambienti)
	var anta := ambienti.find_child("porta_stagna_ovest", true, false) as Node3D
	if anta:
		var ps := PortaStagnaInterni.new()
		ps.name = "PortaStagnaOvest"
		interni.add_child(ps)
		ps.prepara(anta)
		ps.gira.connect(stoffa.sul_volantino)
	if ambienti.find_child("porta_storta", true, false):
		var pm := PorteMare.new()
		pm.name = "PorteMare"
		interni.add_child(pm)
		pm.prepara(ambienti)
	var note := DocceNote.new()
	note.name = "DocceNote"
	interni.add_child(note)
	note.prepara(interni, ambienti)
	var vetro := ambienti.find_child("specchio_spogliatoi", true, false) as MeshInstance3D
	if vetro:
		var sp := SpecchioAppannato.new()
		sp.name = "Specchio"
		interni.add_child(sp)
		sp.prepara(vetro, materiale("specchio_appannato") as ShaderMaterial)
	var lan := LanternaPesci.new()
	lan.name = "Lanterna"
	interni.add_child(lan)
	lan.prepara(ambienti)
	# nello stanzino comanda la lanterna: il neon è morto (le ombre dei pesci non reggono un'altra luce)
	var neon := interni.find_child("neon_stanzino_neon", true, false)
	if neon and neon.has_method(&"spegni"):
		neon.call(&"spegni", false)
	var regalo := RegaloZaino.new()
	regalo.name = "Regalo"
	regalo.attivo = bool(interni.get(&"regalo_attivo"))
	interni.add_child(regalo)
	regalo.prepara(ambienti, interni.get_node_or_null(^"Zaino") as Node3D)
	var vas := VaschettaLuce.new()
	vas.name = "VaschettaLuce"
	vas.muore = bool(interni.get(&"vaschetta_muore"))
	var serranda := interni.get_node_or_null(^"Meccanismi/Saracinesca") as Saracinesca
	if serranda:
		serranda.cade = bool(interni.get(&"serranda_cade"))
	interni.add_child(vas)
	vas.prepara(interni, materiale("vetrocemento") as ShaderMaterial, interni.get_node_or_null(^"LuceLatte") as SpotLight3D)
	var vivo := CorridoioVivo.new()
	vivo.name = "CorridoioVivo"
	interni.add_child(vivo)
	vivo.prepara(interni, ambienti, interni.global_position)
	var tocca := ToccaInterni.new()
	tocca.name = "Tocca"
	interni.add_child(tocca)
	tocca.prepara(interni, ambienti)
	var semi := SemiRacconto.new()
	semi.name = "SemiRacconto"
	interni.add_child(semi)
	semi.prepara(ambienti)
	if ambienti.find_child("specchio_spogliatoi", true, false):
		var sei := SeiSullaPanca.new()
		sei.name = "SeiSullaPanca"
		interni.add_child(sei)
		sei.monta(ambienti, materiale("stoffa_spugna") as ShaderMaterial)
	_facce(ambienti)


## I due sorrisi a pastello sulle teste di spugna: decal figlie della testa, così girano con lei.
static func _facce(ambienti: Node3D) -> void:
	for f in [["testa_lui", "faccia_lui.png"], ["testa_lei", "faccia_lei.png"]]:
		var t := ambienti.find_child(f[0], true, false) as Node3D
		var file: String = TEXK + f[1]
		if t == null or not ResourceLoader.exists(file):
			continue
		var d := Decal.new()
		d.name = "Faccia"
		d.texture_albedo = load(file)
		d.size = Vector3(0.215, 0.18, 0.215)
		d.upper_fade = 0.0
		d.lower_fade = 0.0
		d.normal_fade = 0.15
		t.add_child(d)
		# la decal proietta lungo il suo -Y: sul davanti della testa, che nel letto guarda in su; la cima del disegno verso +x
		d.global_basis = t.global_basis * Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
		# (un po' verso la fronte: il centro della testa comprende il nodo del collo)
		d.position = Vector3(0.028, 0.09, 0)


## Il cancelletto a pantografo: aperto è raccolto contro lo stipite ovest; chiuso ferma chi gioca.
static func _cancelletto(ambienti: Node3D, aperto: bool) -> void:
	var c := ambienti.find_child("cancelletto", true, false) as MeshInstance3D
	if c == null:
		return
	if aperto:
		c.scale = Vector3(0.10, 1.0, 1.0)
		return
	var bb := c.get_aabb()
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(bb.size.x, bb.size.y, 0.08)
	cs.shape = b
	cs.position = bb.get_center()
	corpo.add_child(cs)
	c.add_child(corpo)
