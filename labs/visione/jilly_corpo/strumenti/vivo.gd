extends RefCounted
## Veste il modello con gli shader nuovi. Stati: statua finta curiosa tenera affamata furiosa.
const M := "res://assets/models/medusa/"
const STATI := {
	"statua":   {"bpm": 0.0, "forza": 0.0, "luce": 0.0, "crepe": 0.45, "bagnato": 0.0, "capillari": 0.0, "polvere": 0.95, "ditate": 1.0, "asciutto": 1.0, "pupilla": 0.9, "vene": 0.0, "denti_sotto": 0.0, "fame": 0.0},
	"finta":    {"bpm": 0.0, "forza": 0.0, "luce": 0.06, "crepe": 0.45, "bagnato": 0.18, "capillari": 0.0, "polvere": 0.7, "ditate": 1.0, "asciutto": 0.0, "pupilla": 0.9, "vene": 0.0, "denti_sotto": 0.0, "fame": 0.0},
	"curiosa":  {"bpm": 42.0, "forza": 1.0, "luce": 0.55, "crepe": 0.35, "bagnato": 0.85, "capillari": 0.35, "polvere": 0.0, "ditate": 0.6, "asciutto": 0.0, "pupilla": 1.15, "vene": 0.0, "denti_sotto": 0.0, "fame": 0.0},
	"tenera":   {"bpm": 34.0, "forza": 1.0, "luce": 0.85, "crepe": 0.25, "bagnato": 0.9, "capillari": 0.2, "polvere": 0.0, "ditate": 0.7, "asciutto": 0.0, "pupilla": 1.95, "vene": 0.0, "denti_sotto": 0.0, "fame": 0.0},
	"affamata": {"bpm": 84.0, "forza": 1.0, "luce": 0.9, "crepe": 0.65, "bagnato": 0.95, "capillari": 0.85, "polvere": 0.0, "ditate": 0.4, "asciutto": 0.0, "pupilla": 0.72, "vene": 0.5, "denti_sotto": 0.9, "fame": 0.7},
	"furiosa":  {"bpm": 150.0, "forza": 1.2, "luce": 1.3, "crepe": 1.0, "bagnato": 1.0, "capillari": 1.0, "polvere": 0.0, "ditate": 0.2, "asciutto": 0.0, "pupilla": 0.5, "vene": 1.0, "denti_sotto": 0.0, "fame": 1.0},
}

static func trama() -> Texture3D:
	var b := FileAccess.get_file_as_bytes("res://trama3d.bin")
	var n := 64
	var im: Array[Image] = []
	for z in n:
		im.append(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, b.slice(z * n * n * 4, (z + 1) * n * n * 4)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBA8, n, n, n, false, im)
	return t

static func _tex(p: String) -> Texture2D:
	if ResourceLoader.exists(p):
		return load(p)
	return ImageTexture.create_from_image(Image.load_from_file(p))

static func vesti(lei: Node3D, arg: Dictionary) -> void:
	var nome: String = arg.stato if arg.stato != "" else "curiosa"
	var s: Dictionary = STATI[nome].duplicate()
	for k in s:
		if arg.has("s_" + k):
			s[k] = float(arg["s_" + k])
	var tr := trama()
	var fase := float(arg.get("fase", "0.60"))       # dove sta il battito nello scatto
	var comune := func(m: ShaderMaterial):
		m.set_shader_parameter("trama", tr)
		m.set_shader_parameter("fase_battito", fase)
		m.set_shader_parameter("bpm", s.bpm)
		m.set_shader_parameter("forza_battito", s.forza)
		m.set_shader_parameter("tempo", float(arg.get("tempo", "3.0")))
	var sh := {}
	for k in ["pelle", "occhio", "cornea", "campana", "tentacoli", "capelli", "bocca"]:
		sh[k] = load("res://shaders/jilly_%s.gdshader" % k)
	var fai := func(k: String, p: Dictionary) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = sh[k]
		comune.call(m)
		for q in p:
			m.set_shader_parameter(q, p[q])
		return m
	var ditate := _tex("res://ditate.png")
	var pelle := {"crepe": s.crepe, "bagnato": s.bagnato, "luce_interna": s.luce, "capillari": s.capillari, "denti_sotto": s.denti_sotto,
		"polvere": s.polvere, "ditate": s.ditate, "tex_ditate": ditate}
	var testa: Dictionary = pelle.duplicate()
	testa.merge({"con_texture": true, "tex_colore": load(M + "medusa_colore_4k.jpg"), "tex_normal": load(M + "medusa_normal_4k.jpg")}, true)
	var senza: Dictionary = pelle.duplicate()
	senza.merge({"con_texture": false, "tinta": Color(0.60, 0.65, 0.93)}, true)
	var palp: Dictionary = pelle.duplicate()
	palp.merge({"con_texture": false, "tinta": Color(0.50, 0.56, 0.85)}, true)
	var mappa := {
		"M_pelle": fai.call("pelle", testa),
		"M_orbita": fai.call("pelle", testa),
		"M_mani": fai.call("pelle", senza),
		"M_palpebre": fai.call("pelle", palp),
		"M_occhio_bulbo": fai.call("occhio", {"tex_calmo": load(M + "occhio_bulbo_calmo.png"), "tex_venato": load(M + "occhio_bulbo_venato.png"), "asciutto": s.asciutto}),
		"M_occhio_cornea": fai.call("cornea", {"asciutto": s.asciutto}),
		"M_campana": fai.call("campana", {"luce_interna": s.luce, "luce_canali": 1.1 if s.luce > 0.1 else 0.10 + s.luce}),
		"M_tentacoli": fai.call("tentacoli", {"tex_colore": load(M + "tentacoli_base.jpg"), "tex_luce": load(M + "tentacoli_emissione.jpg"), "tex_normal": load(M + "tentacoli_normal.png"),
			"bagnato": s.bagnato, "fame": s.fame, "luce_vena": 1.5 if s.luce > 0.1 else 0.12}),
		"M_ciocche": fai.call("capelli", {"ciocche": true, "tex_colore": load(M + "ciocche_base.jpg"), "tex_normal": load(M + "ciocche_normal.png"), "bagnato": s.bagnato, "luce_interna": s.luce,
			"galleggia": float(arg.get("galleggia", "0")), "polvere": s.polvere}),
		"M_capelli": fai.call("capelli", {"ciocche": false, "tex_colore": load(M + "medusa_colore_4k.jpg"), "tex_normal": load(M + "medusa_normal_4k.jpg"), "bagnato": s.bagnato, "luce_interna": s.luce,
			"galleggia": float(arg.get("galleggia", "0")), "polvere": s.polvere}),
		"M_fauce_carne": fai.call("bocca", {"parte": 0}),
		"M_denti": fai.call("bocca", {"parte": 1}),
		"M_strappo": fai.call("bocca", {"parte": 2}),
	}
	for mi: MeshInstance3D in lei.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i).resource_name
			if mappa.has(n):
				mi.set_surface_override_material(i, mappa[n])
			elif n == "M_campana_interno":
				var m := (mi.mesh.surface_get_material(i) as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.emission_energy_multiplier = 0.28 * s.luce
				m.albedo_color = Color(0.5, 0.2, 0.3)
				mi.set_surface_override_material(i, m)
		if String(mi.name) in ["Medusa_Gola", "Medusa_Denti", "Medusa_Strappo"]:
			mi.visible = arg.scena == "presa" or arg.get("bocca", "0") == "1"
		if mi.name == "Medusa_Occhio":
			mi.set_instance_shader_parameter("pupilla", s.pupilla)
			mi.set_instance_shader_parameter("vene", s.vene)
			mi.set_instance_shader_parameter("sorriso", float(arg.get("sorriso", "0")))
	var palpebra := float(arg.get("palpebra", "0"))
	if palpebra > 0.0:
		var pm := lei.find_child("Medusa_Palpebre", true, false) as MeshInstance3D
		var x := palpebra * 10.0
		var k0 := int(floor(x))
		if k0 >= 1: pm.set_blend_shape_value(pm.find_blend_shape_by_name("palpebre_%d" % k0), 1.0 - (x - k0))
		if k0 < 10: pm.set_blend_shape_value(pm.find_blend_shape_by_name("palpebre_%d" % (k0 + 1)), x - k0)
