class_name KitInterni
extends RefCounted
## Il kit «ferro, carta, stoffa» del corridoio dello scafo e delle cabine (docs/visione/reparti/interni.md, interventi 1 e 3): dà
## gli shader di addons/grafica/interni/ ai materiali pelle_* dei modelli fatti da tools/blender/interni_kit.py, e accende le
## luci del corridoio: gli oblò sul mare e la conchiglia che muore. Le cabine arrivano quando si apre la porta stagna
## ([CabineARichiesta]). Spogliatoi, lava-piedi e stanzino sono quelli della 0.6.1: qui non c'è niente di loro.

const MuroCorridoio := preload("res://scripts/interni/muro_corridoio.gd")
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
	"pelle_moquette": ["pelle_moquette", {}],
	"stoffa_spugna": ["pelle_stoffa", {}],
	# gli asciugamani per terra sotto il neon: la spugna delle cabine, sporca (bianca bruciava)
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
	for f in mare.fari:
		ombra_da_vicino(f)
	# le tre lampade rosse sopra le porte stagne: la luce sta mezzo metro fuori dal muro, se no la cornice della porta
	# le fa un'ombra a triangolo che la mangia tutta
	for l in interni.find_children("luce_emergenza_*_rossa", "LuceEmergenza", true, false):
		var r := l as Node3D
		if String(r.name).begins_with("luce_emergenza_06"):
			r.position += Vector3(0.40, -0.10, 0)
			# sopra il volantino il rosso non deve mangiarsi l'ottone e la carta: più raccolto
			r.set_meta(&"kit_energia", 2.6)
			r.set_meta(&"kit_portata", 3.0)
		elif String(r.name).begins_with("luce_emergenza_04"):
			r.position += Vector3(0, -0.05, -0.30)
		else:
			continue
		for o in r.find_children("*", "OmniLight3D", false, false):
			ombra_da_vicino(o as Light3D)
	var conchiglia := LuceConchiglia.new()
	conchiglia.name = "LuceConchiglia"
	conchiglia.vetro = materiale("conchiglia_vetro") as StandardMaterial3D
	interni.add_child(conchiglia)
	conchiglia.position = Vector3(12.6, 2.0, -2.40)
	ombra_da_vicino(conchiglia)
	# (e di là dal muro, negli spogliatoi, quelle luci non devono arrivare)
	var muro := MuroCorridoio.new()
	muro.name = "MuroCorridoio"
	interni.add_child(muro)
	muro.prepara(interni)


## Le lampade nuove del corridoio fanno ombra solo da vicino, la luce resta: in tutto il corridoio non se ne vedono mai più di tredici con
## l'ombra, com'era nella 0.6.1. (Da lontano si spengono come le altre delle stanze: OmbreFerme.)
static func ombra_da_vicino(l: Light3D, metri := 7.5) -> void:
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 3.0
	# (oltre questa distanza l'ombra sfuma, nella stessa lunghezza, e poi non si disegna più)
	l.distance_fade_shadow = metri - l.distance_fade_length


## Le luci delle cabine (le chiama [CabineARichiesta], che le tiene sotto [param casa]): ambra che muore nel corridoio, la
## lampada sul comodino dei grandi.
static func accendi_cabine(casa: Node3D) -> void:
	# (30 dicembre: al buio del corridoio, un terzo di prima; fra pareti chiare e strette sono la sola luce, e lo stesso bastano)
	for l in [["LuceCabineA", Vector3(-1.40, 1.98, -4.2), 1.35, 6.0], ["LuceCabineB", Vector3(-0.50, 1.98, -11.05), 0.9, 5.0],
			["LuceCabinaGrandi", Vector3(0.24, 1.96, -8.75), 0.75, 4.5]]:
		var c := LuceConchiglia.new()
		c.name = l[0]
		c.piena = l[2]
		casa.add_child(c)
		c.omni_range = l[3]
		c.position = l[1]
	var comodino := OmniLight3D.new()
	comodino.name = "LuceComodino"
	comodino.light_color = Color(1.0, 0.62, 0.30)
	comodino.light_energy = 1.2
	comodino.omni_range = 5.0
	comodino.omni_attenuation = 1.2
	comodino.light_size = 0.09
	comodino.shadow_enabled = true
	comodino.light_volumetric_fog_energy = 0.6
	casa.add_child(comodino)
	# (sopra il paralume, che non deve spegnere la sua lampada)
	comodino.position = Vector3(2.63, 1.02, -10.025)


## Le cose che si muovono nel corridoio: la porta stagna, la stoffa, il fondo che si torce.
static func meccanismi(interni: Node3D, ambienti: Node3D) -> void:
	if not c_e(interni):
		return
	_cancelletto(ambienti)
	_cucitura(interni)
	var stoffa := StoffaInterni.new()
	stoffa.name = "Stoffa"
	interni.add_child(stoffa)
	stoffa.prepara(ambienti)
	var anta := ambienti.find_child("porta_stagna_ovest", true, false) as Node3D
	if anta:
		var cabine := CabineARichiesta.new()
		cabine.name = "CabineARichiesta"
		interni.add_child(cabine)
		var ps := PortaStagnaInterni.new()
		ps.name = "PortaStagnaOvest"
		ps.dietro = cabine
		interni.add_child(ps)
		ps.prepara(anta)
		ps.gira.connect(stoffa.sul_volantino)
		cabine.prepara(interni, ambienti, stoffa)
	var vivo := CorridoioVivo.new()
	vivo.name = "CorridoioVivo"
	interni.add_child(vivo)
	vivo.prepara(interni, ambienti, interni.global_position)
	var tocca := ToccaInterni.new()
	tocca.name = "Tocca"
	interni.add_child(tocca)
	tocca.prepara(ambienti)


## I due sorrisi a pastello sulle teste di spugna: decal figlie della testa, così girano con lei.
static func facce(ambienti: Node3D) -> void:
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


## Il cancelletto a pantografo fra lo scafo e gli spogliatoi è aperto, raccolto contro lo stipite ovest: si passa di lì.
static func _cancelletto(ambienti: Node3D) -> void:
	var c := ambienti.find_child("cancelletto", true, false) as MeshInstance3D
	if c:
		c.scale = Vector3(0.10, 1.0, 1.0)


## Dove il corridoio nuovo incontra gli spogliatoi della 0.6.1 (il passaggio a x 6,0-7,6, alto 2,20): lo spessore del muro vecchio, venti
## centimetri di vernice liscia fra il cancelletto e la cornice di ferro degli spogliatoi, prende la lamiera del cancelletto, e a terra una
## soglia copre la riga dove cambia il pavimento. Non sporge: ci si passa come prima. (Non sta in nessuna delle due stanze: la scatola di ogni
## stanza è quella con cui è stato cotto il suo rimbalzo.)
static func _cucitura(interni: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const DA := -3.002
	const A := -2.765
	for b: AABB in [AABB(Vector3(5.99, 0.0, DA), Vector3(0.016, 2.2, A - DA)), AABB(Vector3(7.594, 0.0, DA), Vector3(0.016, 2.2, A - DA)),
			AABB(Vector3(5.99, 2.194, DA), Vector3(1.62, 0.016, A - DA)), AABB(Vector3(6.006, -0.01, -3.03), Vector3(1.588, 0.017, A + 3.03))]:
		_scatola(st, b)
	var m := MeshInstance3D.new()
	m.name = "CucituraSpogliatoi"
	m.mesh = st.commit()
	m.material_override = materiale("pelle_ferro_piatto")
	(m.material_override as ShaderMaterial).set_shader_parameter(&"origine", interni.global_position)
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	interni.add_child(m)


## Una scatola con quello che serve agli shader del kit: le uv in metri, e nel colore dei vertici muffa e ruggine, di più in basso.
static func _scatola(st: SurfaceTool, b: AABB) -> void:
	for asse in 3:
		var u := (asse + 1) % 3
		var v := (asse + 2) % 3
		if u == 1:
			u = v
			v = 1
		for lato in 2:
			var n := Vector3.ZERO
			n[asse] = 1.0 if lato == 1 else -1.0
			var q: Array[Vector3] = []
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := b.position
				p[asse] += b.size[asse] * lato
				p[u] += b.size[u] * k.x
				p[v] += b.size[v] * k.y
				q.append(p)
			var ordine := [0, 1, 2, 0, 2, 3]
			if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0.0:
				ordine = [0, 2, 1, 0, 3, 2]
			for i: int in ordine:
				var p := q[i]
				st.set_normal(n)
				st.set_uv(Vector2(p[u], p[v]))
				st.set_color(Color(0.1, 0.25, 0.30 + 0.25 * clampf(1.0 - p.y / 0.35, 0.0, 1.0), 0.0))
				st.add_vertex(p)
