class_name Superfici
extends RefCounted
## La pelle della nave: una biblioteca sola di superfici per tutto il gioco. Guida: addons/superfici/LEGGIMI.md
##
##   muro.material_override = Superfici.materiale("cemento", "tecnici")
##   Superfici.applica(radice, "interni")              # tutti i materiali importati di cui c'e' la ricetta
##   Superfici.piani(mesh, [-9.05, -5.425, -1.80, 0])  # i pavimenti sotto quella mesh
##   Superfici.marea("infermeria", [0.95, 0.82, 0.55, 0.30])
##   Superfici.presenza("pozze", 0.35)                 # quanto e' arrivata lei

## Spento: materiale() e applica() non danno niente e ogni zona tiene i suoi materiali di prima.
static var NUOVE := true

const CARTELLA := "res://addons/superfici/strati/"
const MURO := preload("res://addons/superfici/superficie.gdshader")
const MAZZO := preload("res://addons/superfici/superficie_mattonelle.gdshader")
## Con l'acqua dell'addon (caustiche, riva, pozzanghere): solo dove ci sono vasche, chiave "vasca": true.
const VASCA := "res://addons/superfici/superficie_vasca.gdshader"

## L'ordine e' quello di assets_src/superfici/genera_biblioteca.py.
const OGGETTO := "res://addons/superfici/superficie_oggetto.gdshader"
const STRATI: Array[String] = ["vernice", "ruggine", "antiruggine", "cemento", "intonaco", "malta", "zinco", "ottone",
		"vetroresina", "plastica", "gomma", "moquette", "legno", "roccia", "carta", "cartone", "tela",
		"mattonelle_12", "mattonelle_25", "mosaico"]

## Lo strato: lato in metri, quanto beve, che cosa suona sotto i piedi e sotto il getto, che cosa c'e' sotto quando si consuma.
const BASE := {
	"vernice": {"metri": 1.0, "poroso": 0.2, "passo": &"metallo"},
	"ruggine": {"metri": 1.0, "poroso": 0.7, "passo": &"metallo", "usura": 0.0},
	"antiruggine": {"metri": 1.0, "poroso": 0.6, "passo": &"metallo"},
	"cemento": {"metri": 2.0, "poroso": 1.0, "passo": &"cemento", "sotto": "malta"},
	"intonaco": {"metri": 2.0, "poroso": 1.0, "passo": &"cemento", "sotto": "malta"},
	"malta": {"metri": 1.0, "poroso": 1.0, "passo": &"cemento", "usura": 0.0},
	"zinco": {"metri": 0.5, "poroso": 0.0, "passo": &"metallo", "metallo": 0.75},
	"ottone": {"metri": 0.5, "poroso": 0.0, "passo": &"metallo", "metallo": 0.9, "usura": 0.0},
	"vetroresina": {"metri": 1.0, "poroso": 0.0, "passo": &"plastica", "usura": 0.0},
	"plastica": {"metri": 0.5, "poroso": 0.0, "passo": &"plastica", "usura": 0.0},
	"gomma": {"metri": 0.5, "poroso": 0.1, "passo": &"gomma", "usura": 0.0},
	"moquette": {"metri": 1.0, "poroso": 1.0, "passo": &"moquette", "usura": 0.0},
	"legno": {"metri": 1.0, "poroso": 0.7, "passo": &"legno", "usura": 0.0},
	"roccia": {"metri": 3.0, "poroso": 0.7, "passo": &"cemento", "usura": 0.0},
	"carta": {"metri": 1.0, "poroso": 0.9, "passo": &"carta", "usura": 0.0},
	"cartone": {"metri": 0.9, "poroso": 1.0, "passo": &"carta", "usura": 0.0},
	"tela": {"metri": 0.5, "poroso": 1.0, "passo": &"tessuto", "usura": 0.0},
	"mattonelle_12": {"metri": 1.0, "poroso": 0.1, "passo": &"piastrella", "per_lato": 8, "fuga_meta": 0.012, "sotto": "malta"},
	"mattonelle_25": {"metri": 1.0, "poroso": 0.35, "passo": &"piastrella", "per_lato": 4, "fuga_meta": 0.008, "sotto": "malta"},
	"mosaico": {"metri": 0.4, "poroso": 0.1, "passo": &"piastrella", "per_lato": 16, "fuga_meta": 0.032, "sotto": "malta"},
}
const TINTA := {
	"vernice": Color(0.55, 0.52, 0.44), "ruggine": Color(0.30, 0.17, 0.10), "antiruggine": Color(0.36, 0.31, 0.27),
	"cemento": Color(0.35, 0.34, 0.32), "intonaco": Color(0.55, 0.53, 0.48), "malta": Color(0.42, 0.40, 0.37),
	"zinco": Color(0.60, 0.62, 0.62), "ottone": Color(0.72, 0.56, 0.32), "vetroresina": Color(0.62, 0.62, 0.58),
	"plastica": Color(0.62, 0.60, 0.54), "gomma": Color(0.14, 0.14, 0.15), "moquette": Color(0.20, 0.24, 0.27),
	"legno": Color(0.34, 0.22, 0.14), "roccia": Color(0.40, 0.37, 0.32), "carta": Color(0.55, 0.52, 0.44),
	"cartone": Color(0.52, 0.40, 0.27), "tela": Color(0.50, 0.47, 0.40), "mattonelle_12": Color(0.52, 0.55, 0.53),
	"mattonelle_25": Color(0.40, 0.40, 0.38), "mosaico": Color(0.36, 0.48, 0.47),
}

## nome del materiale importato (o chiesto da uno script) -> ricetta. Chi non e' qui ma e' il nome di uno strato va bene lo stesso.
## Colori dei muri: quelli approvati il 23 ottobre.
const RICETTE := {
	# interni
	"lamiera_crema": {"strato": "vernice", "tinta": Color(0.55, 0.52, 0.44), "lucido": -0.04, "pannelli": true},
	"lamiera_petrolio": {"strato": "vernice", "tinta": Color(0.13, 0.24, 0.23), "lucido": -0.08, "pannelli": true},
	"soffitto_lamiera": {"strato": "vernice", "tinta": Color(0.40, 0.39, 0.36), "lucido": 0.12},
	"porta_lamiera": {"strato": "vernice", "tinta": Color(0.32, 0.31, 0.29), "lucido": -0.04, "usura": 0.010, "proiezione": 1},
	"battiscopa": {"strato": "vernice", "tinta": Color(0.12, 0.15, 0.15), "lucido": -0.06, "usura": 0.004},
	"piastrelle_pavimento": {"strato": "mattonelle_25", "tinta": Color(0.40, 0.40, 0.38), "fuga": Color(0.20, 0.19, 0.17), "rotte": 0.05, "mancanti": 0.006, "rimesse": 0.14, "tinta_rimesse": Color(0.29, 0.30, 0.28)},
	"piastrelle_doccia": {"strato": "mattonelle_12", "tinta": Color(0.46, 0.50, 0.49), "fuga": Color(0.27, 0.27, 0.24)},
	"piastrelle_verdi": {"strato": "mattonelle_12", "tinta": Color(0.13, 0.26, 0.18), "fuga": Color(0.21, 0.21, 0.18)},
	"vernice_rossa": {"strato": "vernice", "tinta": Color(0.50, 0.15, 0.14), "lucido": -0.06, "usura": 0.004},
	"vernice_gialla": {"strato": "vernice", "tinta": Color(0.46, 0.38, 0.14), "lucido": -0.04, "usura": 0.004},
	"metallo_grezzo": {"strato": "zinco", "tinta": Color(0.42, 0.42, 0.41), "metallo": 0.55, "lucido": 0.10},
	"gomma_nera": {"strato": "plastica", "tinta": Color(0.12, 0.12, 0.12), "lucido": 0.15},
	"legno_panca": {"strato": "legno", "tinta": Color(0.24, 0.17, 0.12), "lucido": 0.1},
	# tecnici
	"lamiere_rivettate": {"strato": "vernice", "tinta": Color(0.34, 0.33, 0.32), "lucido": 0.04, "pannelli": true, "ferro_sparso": 0.75},
	"cemento_bagnato": {"strato": "cemento", "tinta": Color(0.29, 0.28, 0.27), "lucido": -0.42, "ferro_sparso": 0.62, "strato_ferro": 1, "tinta_ferro": Color(0.42, 0.22, 0.12)},
	"piastrelle_muro": {"strato": "mattonelle_12", "tinta": Color(0.40, 0.40, 0.32), "fuga": Color(0.15, 0.15, 0.13), "rotte": 0.08,
			"mancanti": 0.006, "rimesse": 0.34, "tinta_rimesse": Color(0.17, 0.18, 0.15), "inclina": 0.032},
	"pavimento_bagnato": {"strato": "mattonelle_12", "tinta": Color(0.27, 0.29, 0.28), "fuga": Color(0.13, 0.13, 0.12), "lucido": 0.02, "rotte": 0.09,
			"mancanti": 0.012, "rimesse": 0.26, "tinta_rimesse": Color(0.17, 0.18, 0.17), "inclina": 0.040},
	# la vasca dello show (nomi di StrutturaShow): acqua dell'addon, pareti in metri del mondo
	"show_piastrelle": {"strato": "mattonelle_12", "tinta": Color(0.30, 0.43, 0.46), "vasca": true, "fuga": Color(0.30, 0.32, 0.30), "rotte": 0.06, "mancanti": 0.008, "rimesse": 0.12, "tinta_rimesse": Color(0.17, 0.24, 0.25), "inclina": 0.024},
	"show_pavimento": {"strato": "mattonelle_25", "tinta": Color(0.34, 0.36, 0.385), "vasca": true, "fuga": Color(0.14, 0.15, 0.15), "umidita": 0.85, "pozzanghere": 0.45, "scala_pozze": 0.09, "rotte": 0.05, "mancanti": 0.004, "rimesse": 0.10, "tinta_rimesse": Color(0.26, 0.27, 0.27), "inclina": 0.020},
	"show_cemento": {"strato": "cemento", "tinta": Color(0.21, 0.22, 0.245), "vasca": true, "umidita": 0.75, "pozzanghere": 0.35, "scala_pozze": 0.12, "lucido": -0.20, "usura": 0.0},
	"show_scuro": {"strato": "cemento", "tinta": Color(0.13, 0.145, 0.175), "vasca": true, "umidita": 0.70, "lucido": -0.26, "pannelli": true, "passo_pannelli": 2.4, "quota_giunto": 2.6, "bombatura": 0.004, "ferro_sparso": 0.55, "tinta_sotto": Color(0.12, 0.125, 0.13), "usura": 0.0},
	"show_metallo": {"strato": "vernice", "tinta": Color(0.20, 0.225, 0.24), "vasca": true, "umidita": 0.40, "usura": 0.0, "lucido": 0.05, "ferro_sparso": 0.35},
	"show_assi": {"strato": "legno", "tinta": Color(0.26, 0.19, 0.14), "vasca": true, "umidita": 0.50, "pozzanghere": 0.25, "scala_pozze": 0.09, "usura": 0.0},
	# la sala (nomi dei materiali dei GLB). Le UV di quei modelli sono in ripetizioni: uv_metri
	"M_amb_pavimento": {"strato": "mattonelle_25", "tinta": Color(0.43, 0.45, 0.44), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.27, 0.28, 0.27), "umidita": 0.65, "pozzanghere": 0.6, "scala_pozze": 0.18, "rotte": 0.04, "mancanti": 0.004},
	"M_amb_parete": {"strato": "mattonelle_12", "tinta": Color(0.8, 0.81, 0.78), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37)},
	"M_amb_zoccolo": {"strato": "mattonelle_12", "tinta": Color(0.16, 0.42, 0.43), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37)},
	"M_amb_fascia": {"strato": "mattonelle_12", "tinta": Color(0.55, 0.2, 0.17), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37)},
	"M_amb_bordo": {"strato": "mattonelle_12", "tinta": Color(0.78, 0.78, 0.73), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37)},
	"M_amb_vasca": {"strato": "mattonelle_12", "tinta": Color(0.2, 0.62, 0.65), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.5, 0.52, 0.5), "rotte": 0.07, "mancanti": 0.01},
	"M_amb_vasca_bimbi": {"strato": "mattonelle_12", "tinta": Color(0.3, 0.72, 0.75), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.5, 0.52, 0.5), "rotte": 0.06, "mancanti": 0.01},
	"M_amb_vasca_alta": {"strato": "mattonelle_12", "tinta": Color(0.82, 0.77, 0.66), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37), "scacchi": true, "tinta_due": Color(0.1, 0.14, 0.33)},
	"M_amb_vasca_alta_bordo": {"strato": "mattonelle_12", "tinta": Color(0.82, 0.77, 0.66), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37), "scacchi": true, "tinta_due": Color(0.1, 0.14, 0.33)},
	"M_amb_scacchi": {"strato": "mattonelle_12", "tinta": Color(0.85, 0.86, 0.83), "vasca": true, "proiezione": 2, "uv_metri": 1.5, "usa_vertici": true, "usura": 0.0, "fuga": Color(0.4, 0.4, 0.37), "scacchi": true, "tinta_due": Color(0.09, 0.27, 0.6)},
	"M_amb_intonaco": {"strato": "intonaco", "tinta": Color(0.64, 0.69, 0.64), "vasca": true, "proiezione": 2, "uv_metri": 2.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_intonaco_alto": {"strato": "intonaco", "tinta": Color(0.49, 0.54, 0.51), "vasca": true, "proiezione": 2, "uv_metri": 2.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_cemento": {"strato": "cemento", "tinta": Color(0.35, 0.36, 0.34), "vasca": true, "proiezione": 2, "uv_metri": 2.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_malta": {"strato": "malta", "tinta": Color(0.63, 0.62, 0.6), "vasca": true, "proiezione": 2, "uv_metri": 0.48, "usa_vertici": true, "usura": 0.0},
	"M_amb_metallo": {"strato": "vernice", "tinta": Color(0.36, 0.42, 0.41), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_torre": {"strato": "vernice", "tinta": Color(0.52, 0.21, 0.15), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_ferro_cupola": {"strato": "vernice", "tinta": Color(0.26, 0.27, 0.26), "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0, "lucido": 0.08},
	"M_amb_plastica": {"strato": "vetroresina", "tinta": Color(0.92, 0.91, 0.9), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_inox": {"strato": "zinco", "tinta": Color(0.8, 0.81, 0.8), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0, "metallo": 0.9, "lucido": -0.08},
	"M_amb_cornice_oblo": {"strato": "ottone", "tinta": Color(0.8, 0.66, 0.4), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_gioco_rosso": {"strato": "plastica", "tinta": Color(0.7, 0.16, 0.13), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_gioco_giallo": {"strato": "plastica", "tinta": Color(0.85, 0.66, 0.14), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_gioco_blu": {"strato": "plastica", "tinta": Color(0.13, 0.33, 0.66), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	"M_amb_gioco_arancio": {"strato": "plastica", "tinta": Color(0.86, 0.42, 0.12), "vasca": true, "proiezione": 2, "uv_metri": 1.0, "usa_vertici": true, "usura": 0.0},
	# pronte per le zone nuove
	"vernice_navale": {"strato": "vernice", "tinta": Color(0.62, 0.64, 0.62), "pannelli": true},
	"infermeria_muro": {"strato": "mattonelle_12", "tinta": Color(0.60, 0.66, 0.62), "fuga": Color(0.36, 0.36, 0.32)},
	"scivolo": {"strato": "vetroresina", "tinta": Color(0.60, 0.45, 0.14), "proiezione": 2},
	"tubo": {"strato": "vernice", "tinta": Color(0.38, 0.38, 0.36), "proiezione": 2, "usura": 0.0},
}

static var _bib_a: Texture2DArray
static var _bib_b: Texture2DArray
static var _maschere := {}
static var _cache := {}          # "nome|zona" -> ShaderMaterial
static var _oggetti: Array[WeakRef] = []
static var _zone := {"sala_spot": {&"umidita": 0.0, &"pozzanghere": 0.0, &"rotte": 0.0, &"mancanti": 0.0, &"usa_vertici": false}}           # zona -> {parametro: valore}


## Il materiale di una ricetta (o di uno strato) in una zona. Lo stesso nome nella stessa zona e' lo stesso oggetto:
## non cambiarne i parametri a mano, per una variante passa `extra` (chiavi della ricetta: tinta, lucido, metri, pannelli,
## passo_pannelli, quota_giunto, proiezione, usura, fuga, rotte, mancanti, inclina, forza_rilievo, origine...).
## null se NUOVE e' spento o il nome non si conosce.
static func materiale(nome: String, zona := "", extra := {}) -> ShaderMaterial:
	if not NUOVE:
		return null
	var ric := ricetta(nome)
	if ric.is_empty():
		return null
	var chiave := nome + "|" + zona + ("" if extra.is_empty() else "|" + var_to_str(extra))
	if _cache.has(chiave):
		return _cache[chiave]
	ric.merge(extra, true)
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = MAZZO if ric.has("per_lato") else MURO
	if ric.get("vasca", false):
		m.shader = load(VASCA)
		m.set_shader_parameter(&"mazzo", ric.has("per_lato"))
	_biblioteca()
	m.set_shader_parameter(&"bib_a", _bib_a)
	m.set_shader_parameter(&"bib_b", _bib_b)
	for k in _maschere:
		m.set_shader_parameter(k, _maschere[k])
	m.set_shader_parameter(&"strato", STRATI.find(ric["strato"]))
	var sotto: String = ric.get("sotto", "antiruggine")
	m.set_shader_parameter(&"strato_sotto", STRATI.find(sotto))
	m.set_shader_parameter(&"tinta_sotto", TINTA[sotto])
	if sotto == "malta":        # niente ferro dentro cemento e mattonelle: resta la malta, piu' scura
		m.set_shader_parameter(&"strato_ferro", STRATI.find("malta"))
		m.set_shader_parameter(&"tinta_ferro", Color(0.27, 0.25, 0.22))
	for k in ric:
		if not k in ["strato", "sotto", "passo", "vasca"]:
			m.set_shader_parameter(k, ric[k])
	for z in _madri(zona):
		for k in _zone.get(z, {}):
			m.set_shader_parameter(k, _zone[z][k])
	m.set_meta(&"zona", zona)
	m.set_meta(&"superficie", ric["passo"])
	_cache[chiave] = m
	return m


## La ricetta completa di un nome ({} se non c'e'): strato, tinta, passo e il resto.
static func ricetta(nome: String) -> Dictionary:
	var r: Dictionary = RICETTE.get(nome, {})
	var strato: String = r.get("strato", nome)
	if not BASE.has(strato):
		return {}
	var d: Dictionary = {"strato": strato, "tinta": TINTA[strato]}
	d.merge(BASE[strato], true)
	d.merge(r, true)
	return d


## Che cosa suona questa superficie (&"metallo", &"piastrella", &"cemento"...); &"" se il nome non si conosce.
static func passo(nome: String) -> StringName:
	return ricetta(nome).get("passo", &"")


## Il colore medio vero della superficie: per la cottura della luce, le particelle, le schegge.
static func colore_medio(nome: String) -> Color:
	return ricetta(nome).get("tinta", Color(0.5, 0.5, 0.5))


## Un materiale semplice col colore medio e la ruvidita' della ricetta, senza texture: quello che resta nei modelli importati e
## quello che si cuoce nella luce.
static func nudo(nome: String) -> StandardMaterial3D:
	var r := ricetta(nome)
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	m.albedo_color = r["tinta"]
	m.metallic = r.get("metallo", 0.0)
	m.roughness = 0.6
	return m


## VoxelGI legge solo i BaseMaterial3D: uno ShaderMaterial entra BIANCO. Prima di cuocere: var c = Superfici.per_cottura(radice);
## dopo: Superfici.fine_cottura(c).
static func per_cottura(radice: Node) -> Array:
	var tolti := []
	var nudi := {}
	for x in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null:
			continue
		if _nostro(mi.material_override):
			tolti.append([mi, -1, mi.material_override])
			mi.material_override = _nudo_di(mi.material_override, nudi)
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if _nostro(m):
				tolti.append([mi, i, m])
				mi.set_surface_override_material(i, _nudo_di(m, nudi))
	return tolti


static func fine_cottura(tolti: Array) -> void:
	for t in tolti:
		if t[1] < 0:
			t[0].material_override = t[2]
		else:
			t[0].set_surface_override_material(t[1], t[2])


static func _nostro(m: Material) -> bool:
	return m is ShaderMaterial and m.has_meta(&"zona")


static func _nudo_di(m: ShaderMaterial, nudi: Dictionary) -> BaseMaterial3D:
	if m.has_meta(&"originale"):
		return m.get_meta(&"originale")
	if not nudi.has(m):
		nudi[m] = nudo(m.resource_name)
		nudi[m].albedo_color = m.get_shader_parameter(&"tinta")
	return nudi[m]


## Mette le superfici nuove su tutte le mesh sotto `radice` il cui materiale importato ha una ricetta. `salta`: nomi da lasciare.
## `quote`: i pavimenti sotto queste mesh. Restituisce quante superfici ha cambiato.
static func applica(radice: Node, zona := "", quote := [], salta: Array[String] = []) -> int:
	var n := 0
	if not NUOVE:
		return n
	for x in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null:
			continue
		var toccata := false
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m == null or not RICETTE.has(m.resource_name) and not BASE.has(m.resource_name) or m.resource_name in salta:
				continue
			# lampade, neon e grate non sono mai state "bagnabili": con lo shader delle vasche perderebbero l'ombra e cambierebbe la luce
			var asciutta: bool = ricetta(m.resource_name).get("vasca", false) and ASCIUTTE.any(func(p: String) -> bool: return String(mi.name).to_lower().contains(p))
			mi.set_surface_override_material(i, materiale(m.resource_name, zona, {"vasca": false} if asciutta else {}))
			toccata = true
			n += 1
		if toccata and not quote.is_empty():
			piani(mi, quote)
	return n


## Gli oggetti prendono la riga del mare, le colature e la polvere della loro stanza: ai materiali importati il cui nome comincia con
## uno di `prefissi` si mette superficie_oggetto con le stesse texture. Fuori: vetri, trasparenze, cose che fanno luce, i personaggi, i
## disegni (SALTA) e i nomi in `salta`. Restituisce quante superfici ha cambiato.
static func converti(radice: Node, zona := "", salta: Array[String] = [], prefissi: Array[String] = ["hq_", "meshy_", "M_prop_"]) -> int:
	var n := 0
	var fatti := {}
	if not NUOVE:
		return n
	for x in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null or mi.material_override:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.emission_enabled or m.cull_mode != BaseMaterial3D.CULL_BACK:
				continue
			var nome := m.resource_name
			if nome in salta or not prefissi.any(func(p: String) -> bool: return nome.begins_with(p)) \
					or SALTA.any(func(p: String) -> bool: return nome.contains(p)):
				continue
			if not fatti.has(m):
				fatti[m] = _oggetto(m, zona)
			mi.set_surface_override_material(i, fatti[m])
			n += 1
	return n


## Le mesh che il convertitore dell'acqua ha sempre lasciato fuori (sala_principale.tscn, PavimentiBagnati e SuperficiBagnate).
const ASCIUTTE: Array[String] = ["vetro", "glass", "griglia", "grata", "neon", "luce", "insegna", "lampad", "cartellone", "colature"]

## Pezzi di nome che restano come sono: i personaggi e le carte disegnate.
const SALTA: Array[String] = ["mascotte", "bambin", "jilly", "medusa", "squalo", "agnellin", "cubo", "polaroid", "poster", "cartell", "disegn"]


static func _oggetto(b: BaseMaterial3D, zona: String) -> ShaderMaterial:
	_biblioteca()
	var m := ShaderMaterial.new()
	m.resource_name = b.resource_name
	m.shader = load(OGGETTO)
	m.set_shader_parameter(&"bib_a", _bib_a)
	m.set_shader_parameter(&"bib_b", _bib_b)
	for k in _maschere:
		m.set_shader_parameter(k, _maschere[k])
	m.set_shader_parameter(&"col_tex", b.albedo_texture)
	m.set_shader_parameter(&"colore", b.albedo_color)
	m.set_shader_parameter(&"usa_vertici", b.vertex_color_use_as_albedo)
	if b.normal_enabled and b.normal_texture:
		m.set_shader_parameter(&"nrm_tex", b.normal_texture)
		m.set_shader_parameter(&"rilievo", b.normal_scale)
	m.set_shader_parameter(&"orm_tex", b.roughness_texture if b.roughness_texture else b.metallic_texture)
	m.set_shader_parameter(&"con_occlusione", b.ao_enabled and b.ao_texture != null)
	m.set_shader_parameter(&"ruvido", b.roughness)
	m.set_shader_parameter(&"ferroso", b.metallic)
	m.set_shader_parameter(&"poroso", 0.4)
	for z in _madri(zona):
		for k in _zone.get(z, {}):
			m.set_shader_parameter(k, _zone[z][k])
	m.set_meta(&"zona", zona)
	m.set_meta(&"originale", b)          # per la cottura della luce
	_oggetti.append(weakref(m))          # non in _cache: le texture degli oggetti se ne vanno con la loro zona
	return m


## Le quote dei pavimenti (m, mondo) sotto questa mesh, da una a quattro: l'altezza del muro si misura dal piano piu' alto
## sotto ogni punto. Senza, il pavimento e' a quota 0.
static func piani(mi: GeometryInstance3D, quote: Array) -> void:
	mi.set_instance_shader_parameter(&"piani", _quattro(quote))


## La riga del mare in una zona: da una a quattro quote nel mondo (m), la prima e' quella viva. [] la toglie. Se la nave si e'
## allagata storta: `pende` = metri di salita per metro lungo x e z, misurati da `da`.
static func marea(zona: String, quote: Array, forza := 1.0, pende := Vector2.ZERO, da := Vector3.ZERO) -> void:
	var v := Vector4(-1000, -1000, -1000, -1000)
	for i in mini(quote.size(), 4):
		v[i] = quote[i] - pende.dot(Vector2(da.x, da.z))
	zona_imposta(zona, {&"marea": v, &"marea_forza": forza, &"marea_pende": pende})


## Quanto e' arrivata lei in una zona, 0..1. Falla salire solo quando il giocatore non guarda.
static func presenza(zona: String, valore: float) -> void:
	zona_imposta(zona, {&"presenza": clampf(valore, 0.0, 1.0)})


## La memoria cotta di una zona (addons/superfici/memorie/<zona>.tres). `dove` = la trasformazione nel mondo della
## radice della zona (anche girata, come i tecnici).
static func memoria_di(zona: String, dove := Transform3D.IDENTITY) -> bool:
	var f := "res://addons/superfici/memorie/%s.tres" % zona.replace("/", "_")
	if not NUOVE or not ResourceLoader.exists(f):
		return false
	var m: MemoriaZona = load(f)
	memoria(zona, volume_di(m), AABB(m.minimo, m.misura), dove)
	return true


## La memoria di una zona: volume 3D e la scatola che copre, nello spazio di `dove`.
static func memoria(zona: String, volume: Texture3D, copre: AABB, dove := Transform3D.IDENTITY) -> void:
	var xf := Transform3D(Basis.from_scale(Vector3.ONE / copre.size), -copre.position / copre.size) * dove.affine_inverse()
	zona_imposta(zona, {&"memoria": volume, &"mem_da_mondo": xf})


## "interni/corridoio" -> ["interni", "interni/corridoio"]: una stanza prende quello della sua zona, poi il suo.
static func _madri(zona: String) -> PackedStringArray:
	var v := PackedStringArray()
	var pezzi := zona.split("/")
	for i in pezzi.size():
		v.append("/".join(pezzi.slice(0, i + 1)))
	return v


## Un parametro qualunque a tutti i materiali di una zona, anche a quelli che nasceranno dopo.
static func zona_imposta(zona: String, parametri: Dictionary) -> void:
	if not _zone.has(zona):
		_zone[zona] = {}
	(_zone[zona] as Dictionary).merge(parametri, true)
	_oggetti = _oggetti.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	for m: ShaderMaterial in _cache.values() + _oggetti.map(func(w: WeakRef) -> ShaderMaterial: return w.get_ref()):
		if zona in _madri(m.get_meta(&"zona")):
			for k in parametri:
				m.set_shader_parameter(k, parametri[k])


## 0 basso, 1 medio, 2 alto, 3 ultra.
static func qualita(livello: int) -> void:
	RenderingServer.global_shader_parameter_set(&"sup_qualita", livello)


static func _quattro(q: Array) -> Vector4:
	var v := Vector4.ZERO
	for i in 4:
		v[i] = q[mini(i, q.size() - 1)]
	return v


# --- La biblioteca ----------------------------------------------------------------------------

## Carica la biblioteca (56 MB in memoria video, una volta sola): chiamala durante un caricamento per non farlo al primo muro.
static func precarica() -> void:
	_biblioteca()


## Una maschera della biblioteca: rumore, colature, fili.
static func maschera(nome: StringName) -> Texture2D:
	_biblioteca()
	return _maschere[nome]


static func _biblioteca() -> void:
	if _bib_a:
		return
	_bib_a = _vettore("a")
	_bib_b = _vettore("b")
	for m in ["colature", "rumore", "fili"]:
		_maschere[StringName(m)] = ImageTexture.create_from_image(load(CARTELLA + m + ".res"))


static func _vettore(quale: String) -> Texture2DArray:
	var im: Array[Image] = []
	for i in STRATI.size():
		im.append(load("%s%s_%02d.res" % [CARTELLA, quale, i]))
	var t := Texture2DArray.new()
	t.create_from_images(im)
	return t


# --- Spigoli veri -----------------------------------------------------------------------------

## Una scatola con gli spigoli che si consumano, al posto di BoxMesh (centrata, UV in metri).
static func scatola(misure: Vector3) -> ArrayMesh:
	var b := BoxMesh.new()
	b.size = misure
	# (gli array dalla BoxMesh, senza passare da una mesh già consegnata al renderer: riletta da lì, ogni tanto tornava vuota e
	# la costruzione della stanza si fermava a metà)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bordi(b.get_mesh_arrays()), [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


## La mesh coi triangoli separati e, in CUSTOM0, la distanza di ogni punto dai tre lati del triangolo (m): positiva se il lato
## e' uno spigolo vivo, negativa se e' un angolo rientrante, 9 se e' in piano; w = 1. Solo per l'architettura: 16 byte a vertice.
static func conbordi(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bordi(mesh.surface_get_arrays(s)), [], {},
				Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


## Gli array di una superficie coi triangoli separati e CUSTOM0 (vedi con_bordi).
static func bordi(a: Array) -> Array:
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var I := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] == null or (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		I = PackedInt32Array(range(V.size()))
	else:
		I = a[Mesh.ARRAY_INDEX]
	var nt := I.size() / 3
	var fn := PackedVector3Array()
	fn.resize(nt)
	var lati := {}
	for t in nt:
		# (in Godot la faccia davanti gira in senso orario: il verso e' quello delle normali dei vertici)
		fn[t] = (N[I[t * 3]] + N[I[t * 3 + 1]] + N[I[t * 3 + 2]]).normalized()
		for k in 3:
			var ch := _lato(V[I[t * 3 + (k + 1) % 3]], V[I[t * 3 + (k + 2) % 3]])
			if not lati.has(ch):
				lati[ch] = PackedInt32Array()
			lati[ch].append(t * 3 + k)
	var c := PackedFloat32Array()
	c.resize(nt * 12)
	for t in nt:
		var segno := [0.0, 0.0, 0.0]
		var alt := [9.0, 9.0, 9.0]
		for k in 3:
			var e0 := V[I[t * 3 + (k + 1) % 3]]
			var e1 := V[I[t * 3 + (k + 2) % 3]]
			var L := e0.distance_to(e1)
			if L < 1e-5:
				continue
			for o in lati[_lato(e0, e1)]:
				var t2: int = o / 3
				if t2 == t or fn[t].dot(fn[t2]) > 0.86:
					continue
				var fuori := (V[I[o]] - e0).dot(fn[t])
				if absf(fuori) > 1e-4:
					segno[k] = -signf(fuori)
					alt[k] = (V[I[t * 3 + k]] - e0).cross(e1 - e0).length() / L
				break
		for k in 3:
			var i := (t * 3 + k) * 4
			for j in 3:
				if segno[j] == 0.0:
					c[i + j] = 9.0
				elif j == k:
					c[i + j] = segno[j] * alt[j]
				else:
					c[i + j] = 0.0 if segno[j] > 0.0 else -1e-6
			c[i + 3] = 1.0
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_CUSTOM0] = c
	for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		if a[q] == null or a[q].is_empty():
			continue
		var da: Variant = a[q]
		var va: Variant = da.duplicate()
		va.resize(I.size())
		for i in I.size():
			va[i] = da[I[i]]
		out[q] = va
	if a[Mesh.ARRAY_TANGENT] != null and not a[Mesh.ARRAY_TANGENT].is_empty():
		var da: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var ta := PackedFloat32Array()
		ta.resize(I.size() * 4)
		for i in I.size():
			for j in 4:
				ta[i * 4 + j] = da[I[i] * 4 + j]
		out[Mesh.ARRAY_TANGENT] = ta
	# (gli indici ci sono sempre, anche se sono in fila: chi taglia i muri li legge)
	var fila := PackedInt32Array()
	fila.resize(I.size())
	for i in I.size():
		fila[i] = i
	out[Mesh.ARRAY_INDEX] = fila
	return out


static func _lato(a: Vector3, b: Vector3) -> Array:
	var p := Vector3i((a * 2000.0).round())
	var q := Vector3i((b * 2000.0).round())
	return [p, q] if p < q else [q, p]


static var _volumi := {}           # MemoriaZona -> ImageTexture3D


## Il volume di una memoria di zona: le fette dell'immagine, una sopra l'altra (si fa una volta, sul thread principale).
static func volume_di(m: MemoriaZona) -> ImageTexture3D:
	if not _volumi.has(m):
		var im: Array[Image] = []
		for z in m.dimensioni.z:
			im.append(m.fette.get_region(Rect2i(0, z * m.dimensioni.y, m.dimensioni.x, m.dimensioni.y)))
		var v := ImageTexture3D.new()
		v.create(Image.FORMAT_RGBA8, m.dimensioni.x, m.dimensioni.y, m.dimensioni.z, false, im)
		_volumi[m] = v
	return _volumi[m]
