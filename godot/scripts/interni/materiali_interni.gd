class_name MaterialiInterni
extends RefCounted
## Materiali degli interni: sostituisce i materiali importati dai glTF (stessi nomi dei materiali
## di Blender) con gli shader che non fanno vedere la ripetizione delle texture:
## shaders/interni/parete.gdshader (vernice intera, scrostata solo in punti precisi) e
## shaders/interni/piastrelle.gdshader (variazione per piastrella, fughe in rilievo, chiazze bagnate).
## Mette anche i decal (macchie, colature di ruggine, crepe) nei punti scelti.

const TEX := "res://assets/ambienti_interni/texture/"
const SHT := "res://assets/ambienti_interni/shader_tex/"
const PARETE := preload("res://shaders/interni/parete.gdshader")
const PIASTRELLE := preload("res://shaders/interni/piastrelle.gdshader")

## nome del materiale importato -> [shader, parametri]
const PARETI := {
	"lamiera_crema": {"colore": Color(0.55, 0.52, 0.44), "scrostata": "lamiera_crema", "scrostatura": 0.22, "lucido": 0.42},
	"lamiera_petrolio": {"colore": Color(0.13, 0.24, 0.23), "scrostata": "lamiera_petrolio", "scrostatura": 0.3, "lucido": 0.4, "fascia": 0.6},
	"soffitto_lamiera": {"colore": Color(0.40, 0.39, 0.36), "scrostata": "soffitto_lamiera", "scrostatura": 0.3, "lucido": 0.55, "tubi": 99.0},
}
const PIASTRELLE_MAT := {
	"piastrelle_pavimento": {"per_lato": 8.0, "bagnato": 0.5, "alt": "piastrelle_pavimento"},
	"piastrelle_doccia": {"per_lato": 0.0, "bagnato": 0.35, "alt": "piastrelle_doccia"},
	"piastrelle_verdi": {"per_lato": 0.0, "bagnato": 0.2, "alt": "piastrelle_verdi"},
}

static var _cache := {}


## Le stanze: il corridoio dello scafo ha la pelle della nave (addons/superfici); spogliatoi, lava-piedi e stanzino hanno gli
## shader della 0.6.1.
static func applica(radice: Node) -> int:
	var n := 0
	for stanza in radice.get_children():
		if stanza.name == &"Corridoio" and Superfici.NUOVE:
			Superfici.memoria_di("interni/corridoio", (radice as Node3D).global_transform)
			n += Superfici.applica(stanza, "interni/corridoio")
			n += Superfici.converti(stanza, "interni/corridoio")
		else:
			n += _di_prima(stanza)
			if stanza.name == &"Spogliatoi":
				_lavapiedi(stanza as Node3D)
	return n


## Le cabine, quando arrivano ([CabineARichiesta]).
static func vesti_cabine(cabine: Node3D, ambienti: Node3D) -> void:
	if Superfici.NUOVE:
		Superfici.memoria_di("interni/spogliatoi", ambienti.global_transform)
		Superfici.applica(cabine, "interni/spogliatoi")
		Superfici.converti(cabine, "interni/spogliatoi")


static func _di_prima(radice: Node) -> int:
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
				n += 1
	return n


static func materiale(nome: String) -> Material:
	if _cache.has(nome):
		return _cache[nome]
	var sm: ShaderMaterial = null
	if PARETI.has(nome):
		var d: Dictionary = PARETI[nome]
		sm = ShaderMaterial.new()
		sm.shader = PARETE
		sm.set_shader_parameter("colore_vernice", d["colore"])
		sm.set_shader_parameter("lucidita_vernice", d["lucido"])
		sm.set_shader_parameter("scrostatura", d["scrostatura"])
		sm.set_shader_parameter("fascia_bassa", d.get("fascia", 0.45))
		sm.set_shader_parameter("quota_tubi", d.get("tubi", 2.25))
		sm.set_shader_parameter("scrostata_albedo", load(TEX + d["scrostata"] + "_col.jpg"))
		sm.set_shader_parameter("scrostata_normal", load(TEX + d["scrostata"] + "_nrm.jpg"))
		sm.set_shader_parameter("scrostata_rough", load(TEX + d["scrostata"] + "_met-" + d["scrostata"] + "_rgh.jpg"))
		sm.set_shader_parameter("lamiera_normal", load(SHT + "lamiera_nrm.jpg"))
		sm.set_shader_parameter("colature", load(SHT + "colature.png"))
		sm.set_shader_parameter("rumore", load(SHT + "rumore.png"))
	elif PIASTRELLE_MAT.has(nome):
		sm = _piastrelle(nome, PIASTRELLE)
	_cache[nome] = sm
	return sm


static func _piastrelle(nome: String, shader: Shader) -> ShaderMaterial:
	var d: Dictionary = PIASTRELLE_MAT[nome]
	var sm := ShaderMaterial.new()
	sm.shader = shader
	sm.set_shader_parameter("albedo_tex", load(TEX + nome + "_col.jpg"))
	sm.set_shader_parameter("normal_tex", load(TEX + nome + "_nrm.jpg"))
	sm.set_shader_parameter("rough_tex", load(TEX + nome + "_met-" + nome + "_rgh.jpg"))
	sm.set_shader_parameter("altezza_tex", load(SHT + d["alt"] + "_alt.png"))
	sm.set_shader_parameter("rumore", load(SHT + "rumore.png"))
	sm.set_shader_parameter("piastrelle_per_lato", d["per_lato"])
	sm.set_shader_parameter("bagnato", d["bagnato"])
	return sm


# --- Il lava-piedi e i tornelli ----------------------------------------------------------------

## Superfici più vere (l'autore, 30 dicembre): texture, colori e luce sono quelli della 0.6.1; la ceramica però è bagnata e posata a mano,
## e l'acciaio dei tornelli ha quarant'anni. I muri sono una mesh sola con le docce, che restano com'erano: lo shader guarda la zona.
const BAGNATE := preload("res://shaders/interni/lavapiedi_piastrelle.gdshader")
const METALLO := preload("res://shaders/interni/metallo_vissuto.gdshader")
const LAVAPIEDI := AABB(Vector3(8.5, -0.6, -20.75), Vector3(2.4, 3.3, 9.7))
const VASCA := AABB(Vector3(8.6, -0.2, -14.4), Vector3(2.2, 0.2, 2.0))
## In una ripetizione della texture: piastrelle per lungo e per alto, e di quanto è sfalsata una fila dall'altra.
const GRIGLIE := {"piastrelle_doccia": [Vector2(10, 10), 0.0], "piastrelle_verdi": [Vector2(4, 12), 0.5], "piastrelle_pavimento": [Vector2(8, 8), 0.0]}


static func _lavapiedi(spogliatoi: Node3D) -> void:
	var muri := spogliatoi.find_child("spogliatoi_statico", true, false) as MeshInstance3D
	if muri == null:
		return
	var qui := spogliatoi.global_transform * LAVAPIEDI
	var vasca := spogliatoi.global_transform * VASCA
	for i in muri.mesh.get_surface_count():
		var m := muri.mesh.surface_get_material(i)
		if m == null or not GRIGLIE.has(m.resource_name):
			continue
		var g: Array = GRIGLIE[m.resource_name]
		var sm := _piastrelle(m.resource_name, BAGNATE)
		sm.set_shader_parameter("colature", load(SHT + "colature.png"))
		sm.set_shader_parameter("zona", Vector4(qui.position.x, qui.position.z, qui.end.x, qui.end.z))
		sm.set_shader_parameter("vasca", Vector4(vasca.position.x, vasca.position.z, vasca.end.x, vasca.end.z))
		sm.set_shader_parameter("quota", spogliatoi.global_position.y)
		sm.set_shader_parameter("griglia", g[0])
		sm.set_shader_parameter("sfalsa", g[1])
		muri.set_surface_override_material(i, sm)
	for t in [["tornello_rotore", 1.0], ["tornello_telaio", 0.3]]:
		var n := spogliatoi.find_child(t[0], true, false) as MeshInstance3D
		var b := n.mesh.surface_get_material(0) as BaseMaterial3D if n else null
		if b == null:
			continue
		var sm := ShaderMaterial.new()
		sm.shader = METALLO
		sm.set_shader_parameter("albedo_tex", b.albedo_texture)
		sm.set_shader_parameter("normal_tex", b.normal_texture)
		sm.set_shader_parameter("orm_tex", b.roughness_texture)
		sm.set_shader_parameter("rumore", load(SHT + "rumore.png"))
		sm.set_shader_parameter("colature", load(SHT + "colature.png"))
		sm.set_shader_parameter("quanto_mani", t[1])
		n.set_surface_override_material(0, sm)


## Quante colature di ruggine si sono chieste dall'inizio della scena (si mette una su due).
static var ruggine_contate := 0


## Decal in coordinate locali della scena degli interni (come i glTF). normale = verso la stanza.
static func decal(radice: Node3D, tipo: String, pos: Vector3, normale: Vector3, w: float, h: float, alfa := 0.85, rot := 0.0) -> Decal:
	if tipo == "ruggine":
		# una colatura di ruggine su due (muri più calmi, proposta texture_muri del 23 ottobre); il conto riparte con
		# ogni scena (metti_decal, tecnici._decal)
		ruggine_contate += 1
		if ruggine_contate % 2 == 0:
			return null
	var d := Decal.new()
	d.texture_albedo = load(SHT + "decal_" + tipo + ".png")
	d.size = Vector3(w, 0.3, h)
	d.albedo_mix = alfa
	d.cull_mask = 1
	radice.add_child(d)
	d.position = pos
	# il decal proietta lungo il suo -Y: Y del decal = normale della superficie
	d.basis = _base(normale, rot)
	return d


static func _base(su: Vector3, rot: float) -> Basis:
	# Y del decal = normale della superficie; per le pareti la X resta orizzontale
	var y := su.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.9 else Vector3(0, 0, -1)
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z).rotated(y, rot)


## I decal di lava-piedi, gabbiotto e stanzino (posizioni scelte a mano). Nel corridoio dello scafo ruggine, muffa e crepe stanno
## negli shader del kit e nella memoria della zona.
static func metti_decal(radice: Node3D) -> void:
	ruggine_contate = 0
	# corridoio lava-piedi e gabbiotto
	for z in [-12.2, -15.0, -18.6]:
		decal(radice, "ruggine", Vector3(8.62, 1.9, z), Vector3(1, 0, 0), 0.5, 1.0, 0.6)
	decal(radice, "crepa", Vector3(10.78, 0.6, -17.8), Vector3(-1, 0, 0), 0.8, 0.8, 0.9, 1.2)
	decal(radice, "macchia", Vector3(9.6, 2.68, -17.0), Vector3.DOWN, 1.4, 1.4, 0.7)
	# stanzino
	decal(radice, "ruggine", Vector3(15.18, 1.6, -7.0), Vector3(-1, 0, 0), 0.5, 1.2, 0.6)
	decal(radice, "macchia", Vector3(13.0, 2.58, -9.4), Vector3.DOWN, 1.5, 1.5, 0.75)
	decal(radice, "crepa", Vector3(11.9, 0.5, -10.58), Vector3(0, 0, 1), 0.7, 0.7, 0.9, 2.0)
